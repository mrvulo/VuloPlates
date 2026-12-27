-- VuloPlates / Own / Init
--
-- Loaded last: the saved settings, the modules, the command. Beside
-- VuloForeverUI (Boot.lua) none of it runs.
local addonName, ns = ...
local L = ns.L

-- The player's own values of the client settings the plates change are kept to
-- be given back. When VuloForeverUI takes over, it finds OUR values in the
-- client and would keep those as the player's; so the real ones go to it, once.
local function handOver()
    local suite = _G.VuloForeverUI
    local kept = type(VuloPlatesDB) == "table" and type(VuloPlatesDB.global) == "table"
        and VuloPlatesDB.global.heldCVars
    local mine = type(kept) == "table" and kept.nameplates
    local perChar = type(VuloPlatesCharDB) == "table" and VuloPlatesCharDB.heldCVars
    local own = type(perChar) == "table" and perChar.nameplates
    if not (suite and suite.HeldCVars and suite.db) then return end
    local theirs = suite.HeldCVars("nameplates")
    for _, store in ipairs({ mine or {}, own or {} }) do
        for name, value in pairs(store) do theirs:Set(name, value) end
        wipe(store)
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("PLAYER_LOGOUT")
frame:SetScript("OnEvent", function(_, event, name)
    if event == "ADDON_LOADED" then
        if name ~= addonName or ns.disabled then return end
        ns.Takeover.FirstStart()
        ns:InitDB()
        ns.Takeover.Finish()
        ns:RefreshLocale()
        ns:RunLocaleReadyCallbacks()
        ns:EnableModules()
    elseif ns.disabled then
        if ns.Resting() then
            if event == "PLAYER_LOGIN" then handOver() end
            ns.Takeover.Capture()       -- at logout again: what was changed since
        end
    elseif event == "PLAYER_LOGOUT" then
        return                          -- Storage.lua saves on its own
    else
        ns.isInitialised = true
        ns.RestoreOrphanCVars()
        if ns.RestoreProfileKeybinds then ns:RestoreProfileKeybinds() end
        for _, n in ipairs(ns.migrationNotes or {}) do ns:Print(unpack(n)) end
        ns.migrationNotes = nil
        ns.Takeover.Report()
    end
end)

SLASH_VULOPLATES1 = "/vuloplates"
SlashCmdList.VULOPLATES = function()
    if ns.Resting() then
        ns:Print(L["VuloForeverUI is active and shows the nameplates. Its settings: /vfui nameplates"])
        ns:Print(L["Your nameplate profiles are kept for VuloPlates: switch VuloForeverUI off and they are there."])
    elseif not ns.disabled then
        ns.UI:ToggleMainFrame()
    end
end
