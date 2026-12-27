-- VuloPlates / Own / Settings
--
-- The second entry of the settings window: the font of the plates, the language
-- and the profiles. The nameplates have their own page, copied with them.
--
-- The key is the one the shared code looks under for the window's look
-- (ns.ApplyThemeColor), so the window style is a setting here as well.
local _, ns = ...
local L = ns.L

local mod = ns:RegisterModule("globalsettings", {
    name        = "Settings",
    group       = "Global",
    description = "Font, language and profiles.",
    noToggle    = true,
    optionsGrid = { general = true, profile = true },
    defaults    = {
        enabled    = true,
        themeColor = { r = 0.608, g = 0.424, b = 1.000 },
        uiStyle    = "blizzard",
    },
})

mod.tabs = {
    { id = "general", label = "General" },
    { id = "profile", label = "Profile" },
}

function mod:OnEnable() end

ns.OnLocaleReady(function()
    StaticPopupDialogs["VPLATES_RELOAD"] = {
        text = L["The change shows after a reload. Reload the UI now?"],
        button1 = L["Reload now"],
        button2 = L["Later"],
        OnAccept = function() ReloadUI() end,
        timeout = 0, whileDead = 1, hideOnEscape = 1, preferredIndex = 3,
    }
end)

local function general()
    return {
        { type = "section", title = L["General"], items = {
            { type = "dropdown", label = L["Font"], width = 220, noOverride = true,
              tooltip = L["Name, level, health, cast and aura text on nameplates."],
              values = ns.MediaFontValues({ value = "", text = L["Default"] }),
              get = function() return ns.GetPlateFont() end,
              set = function(_, v)
                  ns.SetPlateFont(v ~= "" and v or nil)
                  StaticPopup_Show("VPLATES_RELOAD")
              end },
            { type = "dropdown", label = L["UI Language"], width = 220, noOverride = true,
              tooltip = L["'Auto' follows your game client. Everything else overrides it for this addon only.\n\n|cffaaaaaaTakes full effect after a /reload.|r"],
              values = ns.SUPPORTED_LOCALES,
              get = function() return ns:GetLocaleOverride() end,
              set = function(_, v)
                  ns:SetLocaleOverride(v)
                  StaticPopup_Show("VPLATES_RELOAD")
              end },
        } },
        { type = "desc", text = L["|cffaaaaaaVuloForeverUI has the same nameplates built in. With both installed it takes over and VuloPlates does nothing.|r"] },
    }
end

function mod:GetOptions(tabId)
    if tabId == "profile" then return ns.modules.profiles:GetOptions() end
    return general()
end
