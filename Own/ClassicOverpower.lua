-- VuloPlates / Own / ClassicOverpower
--
-- When a warrior may use Overpower on Classic Era and The Burning Crusade
-- Anniversary. On Forever a dodge gives the warrior a combo point, in every
-- stance, and Extras.lua reads the chance off that. Here there is no such
-- point, and outside Battle Stance the client only says "not usable": the icon
-- never came. But here the combat log can be read, and it names the enemy that
-- dodged. Extras.lua asks ns.ClassicDodged in place of its own window (CLASSIC
-- in tools/sync.py).
local _, ns = ...
if not ns.isClassic or UnitClassBase("player") ~= "WARRIOR" then return end
local NP = ns.NP

local WINDOW = 5                -- seconds the chance lasts
local OVERPOWER = 7384          -- matched by name: every rank
-- Taste for Blood, a rune in Season of Discovery and a talent in Titan Reforged:
-- a Rend that ticks allows Overpower without a dodge, on any enemy, while this
-- buff is up.
local TASTE_FOR_BLOOD = ns.isTitan and 60503 or 426969

local dodger, ends = nil, 0     -- GUID of the enemy that dodged, and until when

local function runeBuff()
    return not ns.AurasRestricted() and C_UnitAuras.GetPlayerAuraBySpellID(TASTE_FOR_BLOOD) ~= nil
end

function ns.ClassicDodged(plate)
    if dodger and GetTime() < ends and UnitGUID(plate.unit) == dodger then return true end
    return runeBuff()
end

local read = C_CombatLog and C_CombatLog.GetCurrentEventInfo or CombatLogGetCurrentEventInfo

-- The busiest event there is: out again at the first thing that does not fit.
local log = CreateFrame("Frame")
log:SetScript("OnEvent", function()
    local _, event, _, source, _, _, _, target, _, _, _, a, b, _, d = read()
    if event == "SWING_MISSED" then
        if a ~= "DODGE" then return end
    elseif event == "SPELL_MISSED" then
        if d ~= "DODGE" then return end
    elseif event ~= "SPELL_CAST_SUCCESS" then
        return
    end
    if source ~= UnitGUID("player") then return end
    if event ~= "SPELL_CAST_SUCCESS" then
        dodger, ends = target, GetTime() + WINDOW
    elseif b == C_Spell.GetSpellName(OVERPOWER) then
        dodger = nil            -- used up
    end
end)

-- Listened to only while the cue can be shown at all. Extras.lua calls this
-- whenever the settings, the spell book or the module's state change.
local watch = NP.Extras.WatchAlert
function NP.Extras.WatchAlert()
    watch()
    local db = NP.db()
    local want = NP.mod.active and db.overpowerEnabled and db.overpowerAnyStance
        and not (C_CombatLog and C_CombatLog.IsCombatLogRestricted and C_CombatLog.IsCombatLogRestricted())
    if want then
        log:RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
    else
        log:UnregisterAllEvents()
        dodger = nil
    end
end
