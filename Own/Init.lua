-- VuloPlates / Own / Init
--
-- Loaded last: the saved settings, the modules, the command. Beside
-- VuloForeverUI (Boot.lua) none of it runs.
local addonName, ns = ...
local L = ns.L

-- Beside VuloClassicUI's own nameplates (Classic.lua) nothing of ours shows.
local function sayBeside()
    ns:Print(L["VuloClassicUI shows its own nameplates, so VuloPlates stays off. To use VuloPlates, switch the nameplates off there and reload."])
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
            if event == "PLAYER_LOGIN" then ns.Takeover.HandOver() end
            ns.Takeover.Capture()       -- at logout again: what was changed since
        elseif ns.besideClassicUI and event == "PLAYER_LOGIN" then
            -- said once per character, or a fresh install looks broken
            ns.ClassicGiveBack()
            if type(VuloPlatesCharDB) ~= "table" then VuloPlatesCharDB = {} end
            if not VuloPlatesCharDB.besideSaid then
                VuloPlatesCharDB.besideSaid = true
                sayBeside()
            end
        end
    elseif event == "PLAYER_LOGOUT" then
        return                          -- Storage.lua saves on its own
    else
        ns.isInitialised = true
        ns.UI:AddGameMenuButton()
        ns.UI:RegisterGameOptions()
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
        if _G.VuloForeverUI:IsModuleEnabled("nameplates") then
            ns:Print(L["VuloForeverUI is active and shows the nameplates. Its settings: /vfui nameplates"])
        else
            ns:Print(L["VuloForeverUI is active with its nameplates switched off, and VuloPlates stays off beside it. Switch them on there: /vfui nameplates"])
        end
        if ns.Takeover.Follows() then
            ns:Print(L["Your nameplate profiles are kept for VuloPlates: switch VuloForeverUI off and they are there."])
        else
            ns:Print(L["Your nameplate profiles are kept for VuloPlates: switch VuloForeverUI off and take them over under Settings."])
        end
    elseif ns.besideClassicUI then
        sayBeside()
    elseif not ns.disabled then
        ns.UI:ToggleMainFrame()
    end
end
