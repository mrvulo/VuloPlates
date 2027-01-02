-- VuloPlates / Own / ClassicMenu
--
-- Our button on the game menu, beside VuloClassicUI. That addon can give the
-- menu a dark look; the client's red button would be the odd one out, so ours
-- is dressed like its neighbours then. Without VuloClassicUI, or with its menu
-- look switched off, the button stays as the client draws it.
local _, ns = ...
if not ns.isClassic then return end

local function menuSkinned()
    local suite = _G.VuloClassicUI
    if C_AddOns.IsAddOnLoaded("VuloClassicUI") ~= true or type(suite) ~= "table" then return nil end
    local qol = type(suite.modules) == "table" and suite.modules.miscqol
    if qol and qol.active and qol.db and qol.db.skinGameMenu then return suite end
end

local dressed
local function dress(button)
    local suite = not dressed and menuSkinned()
    if not suite then return end
    dressed = true
    button:SetHeight(button:GetHeight() + 4)        -- as the others there
    for _, region in ipairs({ button:GetRegions() }) do
        if region:IsObjectType("Texture") then region:SetAlpha(0) end
    end
    -- the client sets the alpha of these three again when the button changes
    for _, key in ipairs({ "Left", "Middle", "Right" }) do
        local part = button[key]
        if part then
            part:SetAlpha(0)
            hooksecurefunc(part, "SetAlpha", function(self, a) if a > 0 then self:SetAlpha(0) end end)
        end
    end
    local face = CreateFrame("Frame", nil, button)
    face:SetPoint("TOPLEFT", 2, -2)
    face:SetPoint("BOTTOMRIGHT", -2, 2)
    face:SetFrameLevel(button:GetFrameLevel())
    local bg = face:CreateTexture(nil, "BACKGROUND", nil, -6)
    bg:SetAllPoints()
    bg:SetColorTexture(0.1, 0.1, 0.13, 0.9)
    local colors = suite.COLORS or {}
    local c = colors.borderDark or colors.border or { r = 0.15, g = 0.15, b = 0.18 }
    local edges = ns.MakeEdges(face, "OVERLAY")
    ns.LayoutEdgesAt(edges, face, 1, c.r, c.g, c.b, 1, -1)
    local light = button:CreateTexture(nil, "HIGHLIGHT")
    light:SetAllPoints(face)
    light:SetColorTexture(1, 1, 1, 0.08)
end

-- Size, font and colour of the text come from a button beside ours: whatever
-- is set over there, the two are alike.
local function match(menu, button)
    dress(button)       -- the look may have been switched on since
    if not (dressed and menu.buttonPool) then return end
    for other in menu.buttonPool:EnumerateActive() do
        if other:GetText() == _G.MACROS then
            local theirs, ours = other:GetFontString(), button:GetFontString()
            if theirs and ours then
                local file, size, flags = theirs:GetFont()
                if file then ours:SetFont(file, size, flags) end
                ours:SetTextColor(theirs:GetTextColor())
            end
            return
        end
    end
end

local add = ns.UI.AddGameMenuButton
function ns.UI:AddGameMenuButton()
    add(self)
    EventUtil.ContinueOnAddOnLoaded("Blizzard_GameMenu", function()
        local button, menu = ns.gameMenuButton, _G.GameMenuFrame
        if not (button and menu) then return end
        dress(button)
        hooksecurefunc(menu, "Layout", function(laid) match(laid, button) end)
    end)
end
