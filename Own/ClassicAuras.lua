-- VuloPlates / Own / ClassicAuras
--
-- The icon rows on the Classic versions. Forever's
-- client builds them itself: Auras.lua makes an "AuraContainer", tells it what
-- to show and how, and never reads an aura. That frame does not exist here, but
-- auras can be read, so this is a frame with the same methods that does the
-- work in Lua. Auras.lua and the buttons' look (AuraStyle.lua) stay as they are.
local _, ns = ...
if not ns.isClassic then return end

-- The client's own "crowd control" mark is thin on old spells; these count too.
local CC = {}
for _, id in ipairs({
    118, 12824, 12825, 12826, 28271, 28272, 61305, 61721, 61780,    -- Polymorph
    122, 865, 6131, 10230, 27088, 33395,                            -- Frost Nova, Freeze
    31661, 33041, 33042, 33043, 12355,                              -- Dragon's Breath, Impact
    5782, 6213, 6215, 6789, 17925, 17926, 27223, 5484, 17928,       -- Fear, Death Coil, Howl of Terror
    6358, 710, 18647, 30283, 30413, 30414,                          -- Seduction, Banish, Shadowfury
    8122, 8124, 10888, 10890, 9484, 9485, 10955, 605, 10911, 10912, -- Psychic Scream, Shackle, Mind Control
    6770, 2070, 11297, 2094, 1776, 1777, 8629, 11285, 11286, 38764, -- Sap, Blind, Gouge
    408, 8643, 1833,                                                -- Kidney Shot, Cheap Shot
    33786, 2637, 18657, 18658, 339, 1062, 5195, 5196, 9852, 9853, 26989,    -- Cyclone, Hibernate, Roots
    19970, 19971, 19972, 19973, 19974, 19975,                       -- Nature's Grasp
    5211, 6798, 8983, 9005, 9823, 9827, 27006, 22570,               -- Bash, Pounce, Maim
    3355, 14308, 14309, 19386, 24132, 24133, 27068, 19503, 24394,   -- Freezing Trap, Wyvern Sting, Scatter Shot
    1513, 14326, 14327,                                             -- Scare Beast
    853, 5588, 5589, 10308, 20066, 10326,                           -- Hammer of Justice, Repentance, Turn Evil
    5246, 12809, 7922, 20253, 20614, 20615, 25274,                  -- Intimidating Shout, Concussion Blow, Charge
    20549, 1098, 11725, 11726,                                      -- War Stomp, Enslave Demon
    -- Wrath of the Lich King
    42917, 42949, 42950, 44572, 51514, 53308,       -- Frost Nova, Dragon's Breath, Deep Freeze, Hex, Roots
    47859, 47860, 47846, 47847, 64044,              -- Death Coil, Shadowfury, Psychic Horror
    51724, 49802, 49803, 49011, 49012, 60210,       -- Sap, Maim, Pounce, Wyvern Sting, Freezing Arrow
    46968, 49203, 47481,                            -- Shockwave, Hungering Cold, Gnaw
}) do CC[id] = true end

local function isCC(id)
    return CC[id] or C_Spell.IsSpellCrowdControl(id) == true
end

-- ---------------------------------------------------------------------------
-- What a row shows: the filter string Auras.lua writes, taken apart
-- ---------------------------------------------------------------------------
local function parse(filter)
    local has = {}
    for token in filter:gmatch("[^|]+") do has[token] = true end
    local rule = { harmful = has.HARMFUL == true, own = has.PLAYER, important = has.IMPORTANT, enrage = has.RAID_PLAYER_DISPELLABLE }
    if has.CROWD_CONTROL then rule.cc = true elseif has["!CROWD_CONTROL"] then rule.cc = false end
    rule.query = (rule.harmful and "HARMFUL" or "HELPFUL") .. "|INCLUDE_NAME_PLATE_ONLY" .. (has.PLAYER and "|PLAYER" or "")
    return rule
end

local function wanted(rule, only, aura)
    local id, kind = aura.spellId, aura.dispelName
    if rule.cc ~= nil and (isCC(id) and true or false) ~= rule.cc then return false end
    -- as on the client's own plates: what you can take off counts as important
    if rule.important and not (aura.isStealable or C_Spell.IsSpellImportant(id) == true) then return false end
    -- an enrage has an empty type, a buff nobody can take off has none
    if rule.enrage and kind ~= "" then return false end
    if only.includeDispelTypes and not (kind and only.includeDispelTypes[kind]) then return false end
    if only.excludeDispelTypes and kind and only.excludeDispelTypes[kind] then return false end
    if only.nameplateShowPersonal and not aura.nameplateShowPersonal then return false end
    return true
end

-- Yours first, then in the order they were put on: an icon keeps its place.
local function before(a, b)
    local mineA, mineB = a.sourceUnit == "player", b.sourceUnit == "player"
    if mineA ~= mineB then return mineA end
    return a.auraInstanceID < b.auraInstanceID
end

-- ---------------------------------------------------------------------------
-- One icon. AuraStyle.Initializer makes the regions and hands them over
-- through these four methods, as it does to the client's buttons.
-- ---------------------------------------------------------------------------
local Button = {}
function Button:SetIcon(texture) self.icon = texture end
function Button:SetDurationCooldown(cooldown) self.cooldown = cooldown end
function Button:SetApplicationCount(text) self.count = text end
function Button:SetDurationText(text) self.time = text end

local timed, ticker = {}, nil       -- the icons whose time is counting

local function writeTime(button)
    local left = button.ends - GetTime()
    local form, n = "", nil
    if left > 0 then form, n = ns.AuraDurationWords(left) end
    if form == button.form and n == button.n then return end
    button.form, button.n = form, n
    if n then button.time:SetFormattedText(form, n) else button.time:SetText("") end
end

local function tick()
    for button in pairs(timed) do writeTime(button) end
    if next(timed) == nil then
        ns:CancelTicker(ticker)
        ticker = nil
    end
end

local function clear(button)
    timed[button] = nil
    button.id, button.ends = nil, nil
    button:Hide()
end

local function fill(button, aura)
    button.icon:SetTexture(aura.icon)
    if button.count then
        button.count:SetText((aura.applications or 0) > 1 and aura.applications or "")
    end
    local duration, ends = aura.duration or 0, aura.expirationTime or 0
    if button.id ~= aura.auraInstanceID or button.ends ~= ends then
        button.id, button.ends, button.form = aura.auraInstanceID, ends, nil
        local runs = duration > 0 and ends > 0
        if runs then button.cooldown:SetCooldown(ends - duration, duration) else button.cooldown:Clear() end
        if button.time then
            timed[button] = runs or nil
            if runs then
                writeTime(button)
                ticker = ticker or ns:AddTicker(0.1, tick, nil, "nameplates")
            else
                button.time:SetText("")
            end
        end
    end
    button:Show()
end

-- ---------------------------------------------------------------------------
-- The row
-- ---------------------------------------------------------------------------
local Row = {}

local function buttonAt(row, i)
    local button = row.buttons[i]
    if not button then
        button = Mixin(CreateFrame("Frame", nil, row), Button)
        row.opts.initializeFrame(button)
        row.buttons[i] = button
    end
    return button
end

-- From the corner outwards, line by line. The row is as large as what it
-- shows, so one pinned by its middle stays centred.
local function arrange(row, shown)
    local l, corner = row.layout, row.corner
    local w, h = l.elementWidth + l.elementSpacing, l.elementHeight + l.lineSpacing
    local perLine = math.max(1, math.floor((row.lineSize or math.huge) / w + 0.5))
    local sx, sy = corner:find("RIGHT") and -1 or 1, corner:find("TOP") and -1 or 1
    for i = 1, shown do
        local button = row.buttons[i]
        button:ClearAllPoints()
        button:SetPoint(corner, row, corner, sx * ((i - 1) % perLine) * w, sy * math.floor((i - 1) / perLine) * h)
    end
    local lines = math.ceil(shown / perLine)
    row:SetSize(math.max(1, math.min(shown, perLine) * w - l.elementSpacing), math.max(1, lines * h - l.lineSpacing))
end

local function update(row)
    local unit, rule = row.unit, row.rule
    wipe(row.seen)
    wipe(row.list)
    if unit and row.max > 0 and not ns.AurasRestricted() then
        for _, aura in ipairs(C_UnitAuras.GetUnitAuras(unit, rule.query)) do
            if wanted(rule, row.only, aura) then
                row.list[#row.list + 1] = aura
                row.seen[aura.auraInstanceID] = true
            end
        end
        table.sort(row.list, before)
    end
    local shown = math.min(#row.list, row.max)
    for i = 1, shown do fill(buttonAt(row, i), row.list[i]) end
    for i = shown + 1, #row.buttons do clear(row.buttons[i]) end
    arrange(row, shown)
end

-- An aura event can come several times a frame: the rows are only marked, and
-- each marked one is drawn once.
local dirty = {}
local driver = CreateFrame("Frame")
driver:Hide()
driver:SetScript("OnUpdate", function(self)
    self:Hide()
    for row in pairs(dirty) do
        dirty[row] = nil
        xpcall(update, geterrorhandler(), row)
    end
end)

local function mark(row)
    if not row.unit then return end
    dirty[row] = true
    driver:Show()
end

local MINE = { player = true, pet = true, vehicle = true }

-- Does this change concern the row at all? In a raid most of them do not.
local function concerns(row, info)
    if type(info) ~= "table" or info.isFullUpdate or ns.AurasRestricted() then return true end
    for _, aura in ipairs(info.addedAuras or {}) do
        local from = aura.sourceUnit
        if (aura.isHarmful and true or false) == row.rule.harmful
            and not (row.rule.own and from and not MINE[from])
            and wanted(row.rule, row.only, aura) then return true end
    end
    for _, list in ipairs({ info.updatedAuraInstanceIDs or {}, info.removedAuraInstanceIDs or {} }) do
        for _, id in ipairs(list) do
            if row.seen[id] then return true end
        end
    end
    return false
end

function Row:AddAuraGroup(_, filter, opts)
    self.opts, self.rule = opts, parse(filter)
    self.max, self.only, self.layout = opts.maxFrameCount, opts.candidateFilters or {}, opts.layout
end

function Row:SetUnit(unit)
    if unit == "none" then unit = nil end
    self.unit = unit
    self:UnregisterAllEvents()
    dirty[self] = nil
    if unit then self:RegisterUnitEvent("UNIT_AURA", unit) end
    update(self)
end

function Row:SetAuraGroupMaxFrameCount(_, n) self.max = n; mark(self) end
function Row:SetAuraGroupFilterString(_, filter) self.rule = parse(filter); mark(self) end
function Row:SetAuraGroupCandidateFilters(_, only) self.only = only or {}; mark(self) end
function Row:SetAuraGroupLayout(_, layout) self.layout = layout; mark(self) end
function Row:SetFlowLayoutAnchorPoint(corner) self.corner = corner; mark(self) end
function Row:SetFlowLayoutMaximumLineSize(size) self.lineSize = size; mark(self) end
function Row:SetAuraGroupSortMethod() end       -- one order here, see before()

-- Called in CreateFrame's place, with its arguments.
function ns.NewAuraContainer(_, name, parent)
    local row = Mixin(CreateFrame("Frame", name, parent), Row)
    row.buttons, row.list, row.seen = {}, {}, {}
    row.max, row.only, row.corner = 0, {}, "BOTTOMLEFT"
    row:SetSize(1, 1)
    row:SetScript("OnEvent", function(self, _, _, info)
        if concerns(self, info) then mark(self) end
    end)
    return row
end
