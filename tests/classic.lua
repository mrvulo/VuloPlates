-- lua5.1 tests/classic.lua -- what Own/Classic.lua and Own/ClassicAuras.lua
-- decide, without the game: which auras a row shows, where its icons stand,
-- which enemies are quest mobs, and that none of it exists on Forever.
local root = (arg and arg[0] or ""):match("^(.*)tests/") or "./"
local failed, count = 0, 0
local function is(got, want, what)
    count = count + 1
    if got ~= want then failed = failed + 1; print(("FAIL %s: got %s, want %s"):format(what, tostring(got), tostring(want))) end
end

-- a small client -------------------------------------------------------------
local now, auras, combo, inGroup = 100, {}, 0, false
local tip, objectives = {}, {}
local frames = {}
local function widget()
    local w = { shown = true, events = {}, scripts = {} }
    function w:Show() self.shown = true end
    function w:Hide() self.shown = false end
    function w:SetScript(k, f) self.scripts[k] = f end
    function w:RegisterEvent(e) self.events[e] = true end
    function w:RegisterUnitEvent(e, u) self.events[e] = u end
    function w:UnregisterAllEvents() self.events = {} end
    function w:SetSize(a, b) self.w, self.h = a, b end
    function w:ClearAllPoints() self.point = nil end
    function w:SetPoint(...) self.point = { ... } end
    function w:SetText(t) self.text = tostring(t) end
    function w:SetFormattedText(f, ...) self.text = f:format(...) end
    function w:SetTexture(t) self.texture = t end
    function w:SetCooldown(s, d) self.start, self.duration = s, d end
    function w:Clear() self.start = nil end
    function w:SetOwner() end
    function w:SetUnit() end
    function w:NumLines() return #tip + 1 end
    frames[#frames + 1] = w
    return w
end
UIParent = widget()
function CreateFrame() return widget() end
function Mixin(o, m) for k, v in pairs(m) do o[k] = v end; return o end
function wipe(t) for k in pairs(t) do t[k] = nil end; return t end
function GetTime() return now end
local plain = xpcall        -- the client's hands the arguments on, Lua 5.1's own does not
function xpcall(f, h, ...) local a, n = { ... }, select("#", ...); return plain(function() return f(unpack(a, 1, n)) end, h) end
function geterrorhandler() return function(e) failed = failed + 1; print("FAIL error: " .. tostring(e)) end end
Enum = { PowerType = { ComboPoints = 4, Mana = 0 }, TooltipDataLineType = { QuestObjective = 8 } }
C_AddOns = { IsAddOnLoaded = function(n) return n == "VuloClassicUI" and VuloClassicUI ~= nil end }
C_Spell = { IsSpellCrowdControl = function(id) return id == 7000 end, IsSpellImportant = function(id) return id == 7001 end }
C_UnitAuras = { GetUnitAuras = function(_, query)
    local out = {}
    for _, a in ipairs(auras) do
        if (query:find("HARMFUL") ~= nil) == a.isHarmful and (not query:find("PLAYER") or a.sourceUnit == "player") then out[#out + 1] = a end
    end
    return out
end }
C_QuestLog = { GetQuestObjectives = function() return objectives end }
QUEST_MONSTERS_KILLED = "%s slain: %d/%d"
function GetNumQuestLogEntries() return 2 end
function GetQuestLogTitle(i) return "t", 1, nil, i == 1, false, nil, nil, i == 2 and 55 or 0 end
function UnitClassBase() return "MAGE" end
function GetBuildInfo() return "1.15.9", "1", "", 11509 end
function UnitGUID(u) return "guid-" .. u end
local later = {}
C_Timer = { After = function(_, f) later[#later + 1] = f end }
function GetComboPoints() return combo end
function UnitPower() return 77 end
function UnitName(u) return ({ player = "Vulo", mob = "Kobold Worker", party1 = "Anna" })[u] end
function UnitExists(u) return u == "party1" end
function UnitIsUnit(a, b) return a == b end
function IsInGroup() return inGroup end
function IsInRaid() return false end
function GetNumGroupMembers() return 2 end
setmetatable(_G, { __index = function(_, k)
    local i = type(k) == "string" and k:match("^VuloPlatesScanTooltipTextLeft(%d+)$")
    if i then return { GetText = function() return tip[tonumber(i) - 1] end } end
end })

local function load(isClassic)
    local ns = { isClassic = isClassic, Num = function(v, d) return type(v) == "number" and v or d end, AurasRestricted = function() return false end,
        AddTicker = function(_, _, fn) return { fn = fn } end, CancelTicker = function() end,
        AuraDurationWords = function(s) return "%d", math.ceil(s) end }
    for _, f in ipairs({ "Classic", "ClassicAuras" }) do assert(loadfile(root .. "Own/" .. f .. ".lua"))("VuloPlates", ns) end
    return ns
end

-- Forever: nothing may exist -------------------------------------------------
do
    local ns, n = load(false), 0
    for k in pairs(ns) do if k:lower():find("classic") and k ~= "isClassic" or k == "NewAuraContainer" then n = n + 1 end end
    is(n, 0, "names defined on Forever")
    is(ns.disabled, nil, "not switched off on Forever")
end

-- beside VuloClassicUI --------------------------------------------------------
VuloClassicUI = { IsModuleEnabled = function() return true end }
is(load(true).disabled, true, "off beside VuloClassicUI's plates")
VuloClassicUI = { IsModuleEnabled = function() return false end }
is(load(true).disabled, nil, "on when those are switched off")
VuloClassicUI = nil

local ns = load(true)

-- rows -------------------------------------------------------------------------
local function aura(id, spell, t)
    local a = { auraInstanceID = id, spellId = spell, isHarmful = true, sourceUnit = "player", icon = spell, duration = 10, expirationTime = 110, applications = 1 }
    for k, v in pairs(t or {}) do a[k] = v end
    return a
end
local function row(filter, max, only, corner, perLine)
    local r = ns.NewAuraContainer("AuraContainer", nil, UIParent, "x")
    r:AddAuraGroup("main", filter, { maxFrameCount = max, candidateFilters = only or {},
        layout = { elementWidth = 20, elementHeight = 20, elementSpacing = 2, lineSpacing = 2 },
        initializeFrame = function(b) b:SetIcon(widget()); b:SetDurationCooldown(widget()); b:SetApplicationCount(widget()); b:SetDurationText(widget()) end })
    r:SetFlowLayoutAnchorPoint(corner or "BOTTOMLEFT")
    r:SetFlowLayoutMaximumLineSize((perLine or max) * 22)
    r:SetUnit("mob")
    return r
end
local function shown(r)
    local out = {}
    for _, b in ipairs(r.buttons) do if b.shown then out[#out + 1] = b.icon.texture end end
    return table.concat(out, ",")
end
local function frame() for _, f in ipairs(frames) do if f.shown and f.scripts.OnUpdate then f.scripts.OnUpdate(f, 0.1) end end end

local OWN = "HARMFUL|INCLUDE_NAME_PLATE_ONLY|PLAYER|!CROWD_CONTROL"
auras = { aura(3, 300, { sourceUnit = "party1" }), aura(2, 200, { applications = 5 }), aura(1, 118), aura(4, 7000) }
is(shown(row(OWN, 5)), "200", "own debuffs, no crowd control")
is(shown(row("HARMFUL|INCLUDE_NAME_PLATE_ONLY|!CROWD_CONTROL", 5)), "200,300", "everybody's, mine first")
is(shown(row("HARMFUL|INCLUDE_NAME_PLATE_ONLY|CROWD_CONTROL", 2)), "118,7000", "crowd control: our list and the client's mark")
is(shown(row(OWN, 0)), "", "a row of none")
is(shown(row(OWN, 5, { nameplateShowPersonal = true })), "", "only marked for plates")
local r = row(OWN, 5)
is(r.buttons[1].count.text, "5", "stacks"); is(r.buttons[1].time.text, "10", "time"); is(r.buttons[1].cooldown.start, 100, "swipe")

auras = { aura(1, 1, { isHarmful = false, dispelName = "Magic" }), aura(2, 7001, { isHarmful = false }), aura(3, 3, { isHarmful = false, dispelName = "", sourceUnit = "mob" }), aura(4, 4, { isHarmful = false, isStealable = true, dispelName = "Magic" }) }
is(shown(row("HELPFUL|INCLUDE_NAME_PLATE_ONLY|IMPORTANT", 4)), "7001,4", "important buffs")
is(shown(row("HELPFUL|INCLUDE_NAME_PLATE_ONLY|DISPELLABLE", 4, { includeDispelTypes = { Magic = true } })), "1,4", "magic to take off")
is(shown(row("HELPFUL|INCLUDE_NAME_PLATE_ONLY|RAID_PLAYER_DISPELLABLE", 4, { excludeDispelTypes = { Magic = true } })), "3", "enrage")

auras = { aura(1, 11), aura(2, 12), aura(3, 13) }
r = row(OWN, 3, nil, "BOTTOMRIGHT")
is(r.w, 64, "row width"); is(r.h, 20, "row height"); is(r.buttons[3].point[4], -44, "grows left")
r = row(OWN, 3, nil, "TOPLEFT", 1)
is(r.w, 20, "column width"); is(r.h, 64, "column height"); is(r.buttons[3].point[5], -44, "grows down")

-- changes: only those that concern the row, drawn once a frame
r = row(OWN, 3)
auras = { aura(2, 12) }
r.scripts.OnEvent(r, "UNIT_AURA", "mob", { removedAuraInstanceIDs = { 99 } }); frame()
is(shown(r), "11,12,13", "a stranger's aura ended")
r.scripts.OnEvent(r, "UNIT_AURA", "mob", { removedAuraInstanceIDs = { 1, 3 } }); frame()
is(shown(r), "12", "ours ended")
auras = { aura(2, 12), aura(5, 15) }
r.scripts.OnEvent(r, "UNIT_AURA", "mob", { addedAuras = { aura(9, 19, { sourceUnit = "party1" }) } }); frame()
is(shown(r), "12", "a friend's debuff redraws nothing of ours")
r.scripts.OnEvent(r, "UNIT_AURA", "mob", { addedAuras = { auras[2] } }); frame()
is(shown(r), "12,15", "a new one")
r:SetUnit("none")
is(shown(r), "", "off the unit"); is(next(r.events), nil, "no events without a unit")

-- combo points -----------------------------------------------------------------
combo = 3
is(ns.ClassicPower("player", 4), 3, "combo points"); is(ns.ClassicPower("player", 0), 77, "other power")

local gains, drawn = 0, 0
local looks = 0
ns.NP = { mod = { active = true }, Extras = { UpdateCombos = function() drawn = drawn + 1 end,
    OnComboPoint = function() gains = gains + 1 end, OnTooltipData = function() looks = looks + 1 end } }
local function power(event) for _, f in ipairs(frames) do if f.events[event] then f.scripts.OnEvent(f, event) end end end
combo = 0; power("PLAYER_TARGET_CHANGED"); gains, drawn = 0, 0
combo = 1; power("UNIT_POWER_FREQUENT"); is(gains, 1, "a new point")
combo = 0; power("PLAYER_TARGET_CHANGED"); is(gains, 2, "another enemy has none")
combo = 1; power("PLAYER_TARGET_CHANGED"); is(gains, 2, "back again is no new point"); is(drawn, 3, "but the points are drawn")

-- plates: the interface's scale, whatever the client does with its own -------------
do
    local ui, after = 0.65, {}
    local was = C_Timer
    C_Timer = { After = function(_, f) after[#after + 1] = f end }
    UIParent.SetScale = function(self, v) self.scale = v end
    UIParent.GetEffectiveScale = function() return ui end
    local function text() return { size = 13, sets = 0, GetFont = function(t) return "f", t.size, "" end, SetFont = function(t, _, n) t.size = n; t.sets = t.sets + 1 end } end
    local P = { SetUnit = function(self, unit) self.unit = unit; self:SetScale(1) end }
    local t = { isClassic = true, Num = function(v, d) return type(v) == "number" and v or d end, NP = { Plate = P, plates = {} } }
    assert(loadfile(root .. "Own/ClassicPlates.lua"))("VuloPlates", t)
    local screen = frames[#frames]
    local plate = { texts = { Left = text() }, SetIgnoreParentScale = function(self, on) self.free = on end }
    for _, k in ipairs({ "castName", "castTarget", "castTargetMe", "castTimer", "questText", "focusLetter" }) do plate[k] = text() end
    for k, v in pairs(P) do plate[k] = v end
    plate:SetUnit("mob"); is(plate.free, true, "out of the client's scale"); is(plate.scale, 0.65, "the interface's instead")
    after[1](); is(plate.texts.Left.sets, 2, "letters laid out again"); is(plate.texts.Left.size, 13, "in the same size"); is(plate.castName.sets, 2, "the cast bar's too")
    plate:SetUnit("mob"); plate.unit = "other"; after[2](); is(plate.texts.Left.sets, 2, "not on another unit")
    plate:SetScale(1.2); is(plate.scale, 0.65 * 1.2, "our own scale on top")
    t.NP.plates.mob = plate; plate.scaleCur = 1; ui = 1; screen.scripts.OnEvent(screen); is(plate.scale, 1, "a new interface scale")
    plate.isPreview = true; plate.free = nil; plate:SetScale(0.8); is(plate.scale, 0.8, "the preview is left alone"); is(plate.free, nil, "and stays in its window")
    C_Timer = was
end

-- interrupts, main tank, values given back ------------------------------------------
do
    local off, class = nil, "WARRIOR"
    function UnitClassBase() return class end
    function GetInventoryItemID() return off end
    C_Item = { GetItemInfoInstant = function() return 1, "", "", "", 0, 4, 6 end }
    Enum.ItemClass, Enum.ItemArmorSubclass = { Armor = 4 }, { Shield = 6 }
    Enum.NamePlateStackType = { Enemy = 1 }
    local t, hand = load(true)
    for _, f in ipairs(frames) do if f.events.PLAYER_EQUIPMENT_CHANGED then hand = f end end
    local function order()
        hand.scripts.OnEvent(hand)
        local at, list = {}, t.ClassicSpells.kick
        for i, id in ipairs(list) do is(at[id], nil, "no id twice"); at[id] = i end
        return at, #list
    end
    local at, n = order(); is(at[6554] < at[72], true, "no shield: Pummel")
    off = 1; local with, m = order(); is(with[72] < with[6554], true, "shield: Shield Bash"); is(m, n, "none lost")
    local function has(titan, id)
        local x = { isClassic = true, isTitan = titan, AurasRestricted = function() return false end }
        assert(loadfile(root .. "Own/Classic.lua"))("VuloPlates", x)
        for _, k in ipairs(x.ClassicSpells.kick) do if k == id then return true end end
        return false
    end
    is(has(false, 8042), true, "Earth Shock interrupts"); is(has(true, 8042), false, "not on Titan Reforged"); is(has(true, 57994), true, "Wind Shear does")
    GetPartyAssignment = function(what, unit) return what == "MAINTANK" and unit == "raid1" end
    is(t.ClassicMainTank("raid1"), true, "main tank"); is(t.ClassicMainTank("raid2"), false, "not one")
    local set, fight = {}, true
    function InCombatLockdown() return fight end
    C_CVar = { SetCVar = function(k, v) set[k] = v end, SetCVarBitfield = function(k, _, v) set[k] = v end }
    VuloPlatesDB = { global = { heldCVars = { nameplates = { nameplateOverlapH = "0.8", nameplateStackingTypes = true, nameplateMinScale = "0.8" } } } }
    VuloPlatesCharDB = { heldCVars = { nameplates = { nameplateShowEnemyPets = "1" } } }
    t.ClassicGiveBack(); is(next(set), nil, "not in a fight"); fight = false
    t.ClassicGiveBack()
    is(set.nameplateOverlapH, "0.8", "account value"); is(set.nameplateShowEnemyPets, "1", "character value"); is(set.nameplateStackingTypes, true, "the bit")
    is(set.nameplateMinScale, nil, "a scale stays"); is(next(VuloPlatesCharDB.heldCVars.nameplates), nil, "given back once")
    VuloPlatesDB, VuloPlatesCharDB = nil, nil; t.ClassicGiveBack()
end

-- Overpower ---------------------------------------------------------------------
do
    local entry, buff, class, on = {}, nil, "WARRIOR", true
    function UnitClassBase() return class end
    C_CombatLog = { GetCurrentEventInfo = function() return unpack(entry, 1, 15) end, IsCombatLogRestricted = function() return false end }
    C_UnitAuras.GetPlayerAuraBySpellID = function(id) return id == 426969 and buff or nil end
    C_Spell.GetSpellName = function(id) return id == 7384 and "Overpower" or "Other" end
    local function make(isClassic)
        local t = { isClassic = isClassic, AurasRestricted = function() return false end,
            NP = { mod = { active = true }, db = function() return { overpowerEnabled = on, overpowerAnyStance = true } end, Extras = { WatchAlert = function() end } } }
        local first = #frames
        assert(loadfile(root .. "Own/ClassicOverpower.lua"))("VuloPlates", t)
        t.NP.Extras.WatchAlert()
        return t, frames[first + 1]
    end
    local t, f = make(true)
    local function say(...) entry = { now, ... }; f.scripts.OnEvent(f) end
    local me, mob, other = "guid-player", "guid-mob", "guid-other"
    local function open(unit) return t.ClassicDodged({ unit = unit or "mob" }) end
    is(f.events.COMBAT_LOG_EVENT_UNFILTERED, true, "listens"); is(open(), false, "no dodge yet")
    say("SWING_MISSED", false, me, "", 0, 0, mob, "", 0, 0, "MISS"); is(open(), false, "a miss is no dodge")
    say("SWING_MISSED", false, other, "", 0, 0, mob, "", 0, 0, "DODGE"); is(open(), false, "a friend's hit was dodged")
    say("SWING_MISSED", false, me, "", 0, 0, mob, "", 0, 0, "DODGE"); is(open(), true, "my hit was dodged"); is(open("other"), false, "not by this one")
    now = now + 6; is(open(), false, "over after five seconds")
    say("SPELL_MISSED", false, me, "", 0, 0, mob, "", 0, 0, 78, "Heroic Strike", 1, "DODGE"); is(open(), true, "an ability was dodged")
    say("SPELL_CAST_SUCCESS", false, me, "", 0, 0, mob, "", 0, 0, 78, "Other", 1); is(open(), true, "another spell leaves it")
    say("SPELL_CAST_SUCCESS", false, me, "", 0, 0, mob, "", 0, 0, 11585, "Overpower", 1); is(open(), false, "used up, any rank")
    buff = {}; is(open("other"), true, "the rune's buff, any enemy"); buff = nil
    on = false; t.NP.Extras.WatchAlert(); is(next(f.events), nil, "switched off: no listening"); on = true
    class = "MAGE"; is(make(true).ClassicDodged, nil, "warriors only"); class = "WARRIOR"
    is(make(false).ClassicDodged, nil, "not on Forever")
    now = 100
end

-- bleeds ------------------------------------------------------------------------------
do
    local entry, learned = {}, {}
    function UnitClassBase() return "DRUID" end
    C_CombatLog = { GetCurrentEventInfo = function() return unpack(entry, 1, 15) end, IsCombatLogRestricted = function() return false end }
    C_Spell.GetSpellName = function(id) return ({ [1079] = "Rip", [1822] = "Rake" })[id] end
    local known = {}
    local t = { isClassic = true, db = { global = { bleedless = known } }, NP = { mod = { active = true }, db = function() return { finisherEnabled = true } end,
        Extras = { WatchAlert = function() end, LearnBleed = function(id, v) known[id] = v; learned[#learned + 1] = id .. "=" .. tostring(v) end } } }
    local first = #frames
    assert(loadfile(root .. "Own/ClassicBleeds.lua"))("VuloPlates", t); t.NP.Extras.WatchAlert()
    local f = frames[first + 1]
    local function say(event, target, name, d) entry = { 0, event, false, "x", "", 0, 0, target, "", 0, 0, 1, name, 1, d }; f.scripts.OnEvent(f) end
    local ghost, ghoul = "Creature-0-1-0-5-8540-0000AB", "Creature-0-1-0-5-8531-0000CD"
    say("SPELL_MISSED", ghost, "Rip", "DODGE"); is(#learned, 0, "a dodge tells nothing")
    say("SPELL_MISSED", ghost, "Moonfire", "IMMUNE"); is(#learned, 0, "nor another spell")
    say("SPELL_MISSED", "Player-1-ABC", "Rip", "IMMUNE"); is(#learned, 0, "nor a player")
    say("SPELL_MISSED", ghost, "Rip", "IMMUNE"); say("SPELL_MISSED", ghost, "Rake", "IMMUNE"); is(table.concat(learned, " "), "8540=true", "immune, noted once")
    say("SPELL_PERIODIC_DAMAGE", ghoul, "Rip", 50); is(#learned, 1, "one that bleeds needs no note")
    say("SPELL_PERIODIC_DAMAGE", ghost, "Rake", 50); is(learned[2], "8540=false", "but it takes a wrong one back")
end

-- quest mobs --------------------------------------------------------------------
local function ask()
    for _, f in ipairs(frames) do if f.events.QUEST_LOG_UPDATE then f.scripts.OnEvent(f) end end
    local l = ns.ClassicTooltipInfo.GetUnit("mob").lines[1]
    return l and l.numFulfilled .. "/" .. l.numRequired
end
is(ask(), nil, "no quest")
is(#later, 1, "a second look"); later[1](); is(looks, 1, "taken")
ns.ClassicTooltipInfo.GetUnit("mob"); is(#later, 1, "only one per enemy")
objectives = { { type = "monster", text = "Kobold Worker slain: 3/8", finished = false } }
is(ask(), "3/8", "from the quest log")
objectives[1].text = "Kobold Worker Boss slain: 3/8"; is(ask(), nil, "another enemy with a longer name")
objectives[1].text, objectives[1].finished = "Kobold Worker slain: 8/8", true; is(ask(), nil, "finished")
QUEST_MONSTERS_KILLED = "%1$s getötet: %2$d/%3$d"
objectives = { { type = "monster", text = "Kobold Worker getötet: 1/2", finished = false } }
is(ask(), "1/2", "another language")
objectives = {}
tip = { "Level 5", "Candles", " - Large Candle: 2/8" }; is(ask(), "2/8", "from the tooltip")
inGroup = true
tip = { "Candles", "Anna", " - Large Candle: 2/8", "Vulo", " - Large Candle: 8/8" }; is(ask(), nil, "only the other one still needs it")

print(failed == 0 and ("RESULT: OK (%d checks)"):format(count) or ("RESULT: FAIL (%d of %d)"):format(failed, count))
os.exit(failed == 0 and 0 or 1)
