-- VuloPlates / Own / Classic
--
-- What Classic Era (Season of Discovery included), The Burning Crusade
-- Anniversary and Titan Reforged need on top. They run the same nameplate code as Forever, with a
-- few things missing or answered elsewhere. On Forever this file ends at the
-- next line, and nothing it defines exists there: the copied code asks for
-- each of these names and goes its own way without them (CLASSIC in
-- tools/sync.py lists every place).
local _, ns = ...
if not ns.isClassic then return end

-- VuloClassicUI has nameplates of its own for these clients. Two sets on one
-- enemy help nobody: while its plates are switched on, ours stay off. It is an
-- optional dependency, so it is loaded and has its settings by now.
local suite = _G.VuloClassicUI
if C_AddOns.IsAddOnLoaded("VuloClassicUI") == true and type(suite) == "table"
    and suite.IsModuleEnabled and suite:IsModuleEnabled("nameplates") then
    ns.besideClassicUI = true
    ns.disabled = true
end

-- ---------------------------------------------------------------------------
-- Spells, highest rank first. The ranks of The Burning Crusade and of Wrath of
-- the Lich King are in the same lists: one the character does not have is
-- passed over.
-- ---------------------------------------------------------------------------
ns.ClassicSpells = {
    kick = {
        38768, 1769, 1768, 1767, 1766,                          -- Kick
        6554, 6552,                                             -- Pummel (see orderKicks)
        29704, 1672, 1671, 72,                                  -- Shield Bash
        2139,                                                   -- Counterspell
        25454, 10414, 10413, 10412, 8046, 8045, 8044, 8042,     -- Earth Shock
        15487,                                                  -- Silence
        34490,                                                  -- Silencing Shot
        410176,                                                 -- Skull Bash (Season of Discovery)
        16979,                                                  -- Feral Charge
        425609,                                                 -- Rebuke (Season of Discovery)
        57994,                                                  -- Wind Shear
        47528, 47476,                                           -- Mind Freeze, Strangulate
    },
    magic    = { 370, 8012, 527, 988, 30449 },                  -- Purge, Dispel Magic, Spellsteal
    magicPet = { 19505, 19731, 19734, 19736, 27276, 27277, 48011 },    -- Devour Magic
    shield   = { 23922, 23923, 23924, 23925, 25258, 30356, 47487, 47488 },    -- Shield Slam
    rip      = { 49800, 49799, 27008, 9896, 9894, 9752, 9493, 9492, 1079 },
    eviscerate = { 48668, 48667, 26865, 31016, 11300, 11299, 8624, 8623, 6762, 6761, 6760, 2098 },
}

-- In Wrath of the Lich King Earth Shock interrupts nothing, Wind Shear does.
if ns.isTitan then
    local shock = { [25454] = true, [10414] = true, [10413] = true, [10412] = true,
        [8046] = true, [8045] = true, [8044] = true, [8042] = true }
    local list = ns.ClassicSpells.kick
    for i = #list, 1, -1 do if shock[list[i]] then table.remove(list, i) end end
end

-- A warrior may know Pummel and Shield Bash. With a shield in hand it is the
-- bash that can be used, without one it is not.
local PUMMEL, BASH = { 6554, 6552 }, { 29704, 1672, 1671, 72 }
local function orderKicks()
    local id = GetInventoryItemID("player", INVSLOT_OFFHAND or 17)
    local class, sub
    if id then class, sub = select(6, C_Item.GetItemInfoInstant(id)) end
    local shield = class == Enum.ItemClass.Armor and sub == Enum.ItemArmorSubclass.Shield
    local list, at = ns.ClassicSpells.kick, 5
    for _, ranks in ipairs(shield and { BASH, PUMMEL } or { PUMMEL, BASH }) do
        for _, rank in ipairs(ranks) do at = at + 1; list[at] = rank end
    end
    if ns.NP and ns.NP.mod.active then ns.NP.Kick.Resolve() end
end
if UnitClassBase("player") == "WARRIOR" then
    local hand = CreateFrame("Frame")
    hand:RegisterEvent("PLAYER_LOGIN")
    hand:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    hand:SetScript("OnEvent", orderKicks)
end

-- Without the group finder's roles a raid names its tanks "main tank".
function ns.ClassicMainTank(unit)
    return GetPartyAssignment("MAINTANK", unit) == true
end

-- ---------------------------------------------------------------------------
-- Beside VuloClassicUI's nameplates none of our start runs, so client values we
-- changed earlier are handed back here. The three scales stay noted: that addon
-- holds them at the same value for its own plates.
-- ---------------------------------------------------------------------------
local THEIRS = { nameplateMinScale = true, nameplateMaxScale = true, nameplateSelectedScale = true }

function ns.ClassicGiveBack()
    if InCombatLockdown() then return end           -- the next login then
    for _, root in ipairs({ type(VuloPlatesDB) == "table" and VuloPlatesDB.global or false, VuloPlatesCharDB or false }) do
        local all = type(root) == "table" and root.heldCVars
        local held = type(all) == "table" and all.nameplates
        for name, value in pairs(type(held) == "table" and held or {}) do
            if not THEIRS[name] then
                if name == "nameplateStackingTypes" then
                    if Enum.NamePlateStackType then
                        pcall(C_CVar.SetCVarBitfield, name, Enum.NamePlateStackType.Enemy, value and true or false)
                    end
                else
                    pcall(C_CVar.SetCVar, name, value)
                end
                held[name] = nil
            end
        end
    end
end

-- Since patch 2.4 mechanical creatures bleed like any other.
ns.MechanicalsBleed = select(4, GetBuildInfo()) >= 20000

-- ---------------------------------------------------------------------------
-- Combo points sit on the target here, and the client has a function of its
-- own for them. Its power event does not name them either, so the count is
-- compared whenever something may have moved it.
-- ---------------------------------------------------------------------------
local COMBO = Enum.PowerType.ComboPoints

function ns.ClassicPower(unit, powerType, ...)
    if unit == "player" and powerType == COMBO then return GetComboPoints("player", "target") end
    return UnitPower(unit, powerType, ...)
end

local points = 0
local combo = CreateFrame("Frame")
combo:RegisterUnitEvent("UNIT_POWER_FREQUENT", "player")
combo:RegisterEvent("PLAYER_TARGET_CHANGED")
pcall(combo.RegisterEvent, combo, "COMBO_TARGET_CHANGED")
combo:SetScript("OnEvent", function(_, event)
    local NP = ns.NP
    if not (NP and NP.mod.active) then return end
    local now = ns.Num(GetComboPoints("player", "target"), 0)
    if now == points then return end
    local more = now > points
    points = now
    NP.Extras.UpdateCombos()
    -- back at an enemy that still has points from before: nobody dodged just now
    if more and event == "PLAYER_TARGET_CHANGED" then return end
    NP.Extras.OnComboPoint()
end)

-- ---------------------------------------------------------------------------
-- Quest mobs. These clients do not hand out a tooltip's lines as data, so the
-- answer is put together here in the same shape: the open objectives this
-- unit's tooltip shows, and where it shows none, the enemies to kill from the
-- quest log, by name.
-- ---------------------------------------------------------------------------
local OBJECTIVE = Enum.TooltipDataLineType and Enum.TooltipDataLineType.QuestObjective

-- "%s slain: %d/%d", in the client's language, as a pattern that gives the name.
local function killPattern()
    local text = _G.QUEST_MONSTERS_KILLED
    if type(text) ~= "string" then return nil end
    text = text:gsub("%%%d?%$?s", "\1"):gsub("%%%d?%$?d", "\2"):gsub("%p", "%%%0")
    return "^" .. text:gsub("\1", "(.-)"):gsub("\2", "%%d+") .. "$"
end

local kills     -- [enemy's name] = the objective's text; nil = the log changed
local asked = {}    -- [GUID] = true: had its second look
local questLog = CreateFrame("Frame")
questLog:RegisterEvent("QUEST_LOG_UPDATE")
questLog:SetScript("OnEvent", function() kills = nil; wipe(asked) end)

local function openKills()
    if kills then return kills end
    kills = {}
    local pattern = killPattern()
    for i = 1, pattern and GetNumQuestLogEntries() or 0 do
        local _, _, _, isHeader, _, _, _, questID = GetQuestLogTitle(i)
        if not isHeader and questID then
            for _, goal in ipairs(C_QuestLog.GetQuestObjectives(questID) or {}) do
                if goal.type == "monster" and not goal.finished and type(goal.text) == "string" then
                    local name = goal.text:match(pattern)
                    if name and name ~= "" then kills[name] = goal.text end
                end
            end
        end
    end
    return kills
end

local SCAN = "VuloPlatesScanTooltip"
local scan

-- The names of the others in the group: their progress stands under them.
local function groupNames()
    local names = {}
    for i = 1, IsInGroup() and GetNumGroupMembers() or 0 do
        local unit = (IsInRaid() and "raid" or "party") .. i
        if UnitExists(unit) and not UnitIsUnit(unit, "player") then names[UnitName(unit) or ""] = true end
    end
    return names
end

local function add(lines, text)
    local have, need = text:match("(%d+)%s*/%s*(%d+)")
    have, need = tonumber(have), tonumber(need)
    if have and have < need then
        lines[#lines + 1] = { type = OBJECTIVE, completed = false, leftText = text, numFulfilled = have, numRequired = need }
    end
end

-- A tooltip can be bare on an enemy's first moment, and no event says when it
-- has filled: one without a quest is looked at once more, a second later.
local waiting
local function lookAgain(unit)
    local guid = UnitGUID(unit)
    if not guid or asked[guid] then return end
    asked[guid] = true
    if waiting then return end
    waiting = true
    C_Timer.After(1, function()
        waiting = false
        if ns.NP.mod.active then ns.NP.Extras.OnTooltipData(nil) end
    end)
end

ns.ClassicTooltipInfo = {
    GetUnit = function(unit)
        local lines = {}
        scan = scan or CreateFrame("GameTooltip", SCAN, nil, "GameTooltipTemplate")
        scan:SetOwner(UIParent, "ANCHOR_NONE")
        scan:SetUnit(unit)
        local others, mine, me = groupNames(), true, UnitName("player")
        for i = 2, scan:NumLines() or 0 do
            local line = _G[SCAN .. "TextLeft" .. i]
            local text = line and line:GetText()
            if type(text) == "string" then
                if others[text] then mine = false elseif text == me then mine = true end
                if mine then add(lines, text) end
            end
        end
        scan:Hide()
        if #lines == 0 then
            local goal = openKills()[UnitName(unit) or ""]
            if goal then add(lines, goal) end
        end
        if #lines == 0 then lookAgain(unit) end
        return { lines = lines, dataInstanceID = 0 }
    end,
}
