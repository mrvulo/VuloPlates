-- VuloPlates / Own / ClassicBleeds
--
-- Which creatures bleed, learned from the combat log of the Classic versions:
-- every bleed of anybody around tells, not only our own Rip. For druids, whose
-- Rip icon asks for it (Extras.lua, LearnBleed).
local _, ns = ...
if not ns.isClassic or UnitClassBase("player") ~= "DRUID" then return end
local NP = ns.NP

-- Bleeds by one of their ranks; the log is matched by name, which fits them all.
local BLEEDS = { 1079, 1822, 9007, 772, 1943, 703, 12162 }  -- Rip, Rake, Pounce Bleed, Rend, Rupture, Garrote, Deep Wounds
local names

local function isBleed(name)
    if not names then
        names = {}
        for _, id in ipairs(BLEEDS) do
            local n = C_Spell.GetSpellName(id)
            if n then names[n] = true end
        end
    end
    return names[name]
end

local read = C_CombatLog and C_CombatLog.GetCurrentEventInfo or CombatLogGetCurrentEventInfo

local log = CreateFrame("Frame")
log:SetScript("OnEvent", function()
    local _, event, _, _, _, _, _, target, _, _, _, _, name, _, d = read()
    local immune
    if event == "SPELL_MISSED" then
        if d ~= "IMMUNE" then return end
        immune = true
    elseif event == "SPELL_PERIODIC_DAMAGE" then
        immune = false
    else
        return
    end
    if not isBleed(name) then return end
    local id = type(target) == "string" and tonumber(target:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    if not id then return end
    local known = ns.db.global.bleedless
    local was = known and known[id]
    -- that one bleeds is only worth a note against an earlier "immune"
    if was == immune or (not immune and was == nil) then return end
    NP.Extras.LearnBleed(id, immune)
end)

local watch = NP.Extras.WatchAlert
function NP.Extras.WatchAlert()
    watch()
    if NP.mod.active and NP.db().finisherEnabled
        and not (C_CombatLog and C_CombatLog.IsCombatLogRestricted and C_CombatLog.IsCombatLogRestricted()) then
        log:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else
        log:UnregisterAllEvents()
    end
end
