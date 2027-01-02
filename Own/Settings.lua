-- VuloPlates / Own / Settings
--
-- The second entry of the settings window: the font of the plates, the language
-- and the profiles. The nameplates have their own page, copied with them.
--
-- The key is the one the shared code looks under for the window's look
-- (ns.ApplyThemeColor); the two defaults below are that look.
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

-- The profile picked in the takeover row; a view, not a setting.
local picked

local function takeOver(name)
    if ns.Takeover.Copy(name) then StaticPopup_Show("VPLATES_RELOAD") end
end

ns.OnLocaleReady(function()
    StaticPopupDialogs["VPLATES_TAKEOVER"] = {
        text = L["There is a profile '%s' here already. Replace its nameplate settings with the ones from VuloForeverUI?"],
        button1 = L["Take over"],
        button2 = CANCEL,
        OnAccept = function(_, name) takeOver(name) end,
        timeout = 0, whileDead = 1, hideOnEscape = 1, preferredIndex = 3,
    }
end)

local function takeoverSection()
    local names, at, active = ns.Takeover.Names()
    local items = {}
    if #names == 0 then
        items[1] = { type = "desc", text = L["|cffaaaaaaLog in once with VuloForeverUI and VuloPlates both switched on, then your profiles from there are listed here. A profile string from VuloForeverUI works at any time: see the Profile tab.|r"] }
    else
        picked = picked or active or names[1]
        local values = {}
        for i, name in ipairs(names) do values[i] = { value = name, text = name } end
        items[1] = { type = "dropdown", label = L["Profile"], width = 220, values = values, noOverride = true,
            _vcRecentWrapped = true,        -- a choice for the button, not a setting
            get = function() return picked end,
            set = function(_, v) picked = v end }
        items[2] = { type = "button", label = L["Take over"], width = 180,
            tooltip = L["Copies the nameplate settings of this profile to a profile of the same name here and switches to it."],
            onClick = function()
                if ns:ProfileExists(picked) then
                    StaticPopup_Show("VPLATES_TAKEOVER", picked, nil, picked)
                else
                    takeOver(picked)
                end
            end }
        items[3] = { type = "desc", text = L["|cffaaaaaaAs they were on %s. They are renewed whenever both addons are switched on.|r"]:format(date("%d.%m.%Y %H:%M", at or 0)) }
    end
    return { type = "section", title = L["Profiles from VuloForeverUI"], items = items }
end

local function general()
    local page = {
        takeoverSection(),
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
    -- VuloForeverUI is for Forever alone: on the Classic versions nothing of it
    if ns.isClassic then return { page[2] } end
    return page
end

function mod:GetOptions(tabId)
    if tabId == "profile" then return ns.modules.profiles:GetOptions() end
    return general()
end
