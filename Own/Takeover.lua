-- VuloPlates / Own / Takeover
--
-- The nameplate settings a player already has in VuloForeverUI, taken over.
--
-- An addon that is switched off is not loaded, and neither are its settings.
-- So the one moment both are there is used: while VuloForeverUI is active and
-- this addon rests (Boot.lua), a copy of the plates' part of every profile is
-- kept in our own saved settings, renewed at each login and logout. Started
-- alone, there are two ways on:
--   * the first start ever finds no profiles of our own and takes all of them,
--     with the class each belongs to
--   * later, one by one, from the settings page (Settings.lua)
-- A profile string works without any of this: both addons read the same format,
-- and only the plates' part of a string is let in here.
--
-- Only values that differ from the defaults are saved over there, and both
-- addons ship the same defaults, so what is missing in a copy fills itself.
local _, ns = ...
local L = ns.L

local Take = {}
ns.Takeover = Take

local PLATES = "nameplates"
local SUITE_FONT = "Expressway"     -- what both use without a choice

local function tableOr(v) return type(v) == "table" and v or {} end

-- One profile's plate settings, or an empty table: "at the defaults" is an
-- answer too.
local function platesOf(profile)
    local own = ns:DeepCopy(tableOr(tableOr(tableOr(profile).modules)[PLATES]))
    own.enabled = nil               -- switched off over there is no wish for here
    own.savedCVars = nil            -- the client values an old version kept in the profile
    return own
end

-- The font the plates wear over there: their own, or the one for everything.
local function plateFont(fonts)
    fonts = tableOr(fonts)
    local own = tableOr(tableOr(fonts.modules)[PLATES]).font
    local font = type(own) == "string" and own ~= "" and own or fonts.font
    if type(font) == "string" and font ~= "" and font ~= SUITE_FONT then return font end
end

-- -------------------------------------------------- beside VuloForeverUI --

function Take.Capture()
    local db = _G.VuloForeverUIDB
    if type(db) ~= "table" or type(db.profiles) ~= "table" then return end
    local out = { at = time(), profiles = {}, classes = {}, font = plateFont(tableOr(db.global).fonts) }
    for name, profile in pairs(db.profiles) do
        if type(name) == "string" then out.profiles[name] = platesOf(profile) end
    end
    for class, name in pairs(tableOr(db.classAssignments)) do
        if out.profiles[name] then out.classes[class] = name end
    end
    -- the shape the values are in: a later start may have to convert them
    out.schema = tonumber(tableOr(db.global).schema)
    out.active = out.profiles[db.activeProfile] and db.activeProfile or nil
    if type(VuloPlatesDB) ~= "table" then VuloPlatesDB = {} end
    VuloPlatesDB.fromSuite = out
    if type(VuloPlatesCharDB) ~= "table" then VuloPlatesCharDB = {} end
    VuloPlatesCharDB.suiteProfile = tableOr(_G.VuloForeverUICharDB).profileOverride
    return out
end

-- ------------------------------------------------------------------ alone --

local function copy() return type(VuloPlatesDB) == "table" and tableOr(VuloPlatesDB.fromSuite).profiles and VuloPlatesDB.fromSuite end

-- Before InitDB. Nothing of our own yet: everything comes along, and InitDB
-- finds the profiles where it looks for them.
function Take.FirstStart()
    local from = copy()
    if not from then return end
    if type(VuloPlatesDB.profiles) ~= "table" then
        VuloPlatesDB.profiles, VuloPlatesDB.classAssignments = {}, {}
        local n = 0
        for name, plates in pairs(from.profiles) do
            VuloPlatesDB.profiles[name] = { modules = { [PLATES] = ns:DeepCopy(plates) } }
            n = n + 1
        end
        for class, name in pairs(tableOr(from.classes)) do VuloPlatesDB.classAssignments[class] = name end
        VuloPlatesDB.activeProfile = from.active
        VuloPlatesDB.global = tableOr(VuloPlatesDB.global)
        VuloPlatesDB.global.schema = VuloPlatesDB.global.schema or from.schema
        Take.pendingFont = from.font
        Take.taken = n
    end
    -- Pinned to a profile over there: each character brings its own, once.
    local char = VuloPlatesCharDB
    if type(char) == "table" and char.suiteProfile then
        if char.profileOverride == nil and VuloPlatesDB.profiles[char.suiteProfile] then
            char.profileOverride = char.suiteProfile
        end
        char.suiteProfile = nil
    end
end

-- After InitDB, where the font has a place to go.
function Take.Finish()
    if Take.pendingFont then ns.SetPlateFont(Take.pendingFont) end
    Take.pendingFont = nil
end

function Take.Report()
    if Take.taken then ns:Print(L["%d nameplate profiles taken over from VuloForeverUI."], Take.taken) end
    Take.taken = nil
end

-- For the settings page: the profiles there are, sorted, and when they were kept.
function Take.Names()
    local list = {}
    local from = copy()
    for name in pairs(from and from.profiles or {}) do list[#list + 1] = name end
    table.sort(list)
    return list, from and from.at, from and from.active
end

-- One profile, under its own name. One that exists here is overwritten: the
-- caller has asked. Returns true when it is the profile in use.
function Take.Copy(name)
    local from = copy()
    local plates = from and from.profiles[name]
    if not plates then return end
    local mine = VuloPlatesDB.profiles[name]
    if type(mine) ~= "table" then mine = {}; VuloPlatesDB.profiles[name] = mine end
    if type(mine.modules) ~= "table" then mine.modules = {} end
    mine.modules[PLATES] = ns:DeepCopy(plates)
    if from.font then ns.SetPlateFont(from.font) end
    if name == ns:GetActiveProfileName() then ns:LoadProfile(name) else ns:SwitchProfile(name) end
    -- kept the way the profile page keeps a switch
    if ns:GetCharAssignment() then ns:AssignCharToProfile(name) else ns:AssignClassToProfile(ns:GetMyClassKey(), name) end
    return true
end

-- --------------------------------------------------------- profile strings --

-- A string from VuloForeverUI may carry the whole suite. Only the plates come
-- in, and the font they wear there.
local decode = ns.DecodeProfileString
function ns:DecodeProfileString(text)
    local payload, summary = decode(self, text)
    if not payload then return nil, summary end
    local mods = tableOr(payload.d.modules)
    if payload.p and type(mods[PLATES]) ~= "table" then
        return nil, L["This string has no nameplate settings in it."]
    end
    local font = plateFont(tableOr(payload.g).fonts)
    payload.d = { modules = { [PLATES] = platesOf(payload.d) } }
    payload.g = font and { fonts = { modules = { [PLATES] = { font = font } } } } or nil
    summary.moduleKeys = { PLATES }
    summary.hasLayout, summary.hasOverrides, summary.hasLook = false, false, font ~= nil
    return payload, summary
end
