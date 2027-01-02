-- VuloPlates / Own / ClassicWindow
--
-- The settings window on Classic Era and The Burning Crusade Anniversary. Their
-- window frame and close button are other art than Forever's: the button is 32
-- wide with an empty rim and belongs where the client's own windows have it.
-- Also here: the window can be folded up to a small bar and drawn larger or
-- smaller at its lower right corner. Create.lua and Window.lua ask for the
-- names below (CLASSIC in tools/sync.py); on Forever they do not exist.
local _, ns = ...
if not ns.isClassic then return end
local L = ns.L

local MIN_W, MIN_H, MARGIN = 820, 400, 60       -- as in Window.lua
local RELAYOUT = 0.15                           -- how often the page follows the mouse

local function saved() return ns.db and ns.db.profile and ns.db.profile.ui end

-- The size the player drew, before Window.lua fits it to the screen.
function ns.ClassicWindowSize(w, h)
    local size = saved() and saved().mainFrameSize
    if type(size) ~= "table" then return w, h end
    return math.max(MIN_W, ns.Num(size.w, w)), math.max(MIN_H, ns.Num(size.h, h))
end

local function keepPlace(f)
    local point, _, relPoint, x, y = f:GetPoint(1)
    if saved() and point then saved().mainFramePos = { point = point, relPoint = relPoint, x = x, y = y } end
end

local function relayout()
    ns.UI:UpdateTabScroll()
    ns.UI:RebuildCurrentPage()
end

-- One of the client's own red title bar buttons: "Minimize" (the X), "Smaller", "Bigger".
local function redButton(parent, art, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(32, 32)
    b:SetHitRectInsets(5, 5, 5, 5)
    b:SetNormalTexture("Interface\\Buttons\\UI-Panel-" .. art .. "Button-Up")
    b:SetPushedTexture("Interface\\Buttons\\UI-Panel-" .. art .. "Button-Down")
    b:SetHighlightTexture("Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight", "ADD")
    b:SetScript("OnClick", onClick)
    return b
end

local function tip(b, text)
    b:SetScript("OnEnter", function(self) ns.UI:ShowTooltip(self, { title = text }) end)
    b:SetScript("OnLeave", function() ns.UI:HideTooltip() end)
end

-- ---------------------------------------------------------------------------
-- Folded up: a bar with the title, where the window's own title was
-- ---------------------------------------------------------------------------
local function buildBar(f)
    local UI = ns.UI
    local bar = CreateFrame("Frame", "VuloPlatesMainFrameBar", UIParent)
    bar:SetSize(190, 26)
    bar:SetFrameStrata("HIGH")
    bar:SetClampedToScreen(true)
    bar:SetMovable(true)
    bar:EnableMouse(true)
    bar:RegisterForDrag("LeftButton")
    bar:Hide()
    UI:StyleBackdrop(bar, { bg = ns.COLORS.bg, border = ns.COLORS.borderDark, edge = ns.theme.edge })

    local icon = bar:CreateTexture(nil, "OVERLAY")
    icon:SetTexture("Interface\\AddOns\\VuloPlates\\Media\\Icons\\ui\\vui4")
    icon:SetSize(17, 17)
    icon:SetPoint("LEFT", bar, "LEFT", 10, 0)
    local title = bar:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetFont(ns.theme.titleFont or UI.FONT_PATH, 13, "")
    title:SetPoint("LEFT", icon, "RIGHT", 1, 0)
    title:SetText(ns.C.accent .. "uloPlates|r")

    local function open()
        UI:HideTooltip()
        if not f:IsShown() then UI:ToggleMainFrame() end
    end
    local close = redButton(bar, "Minimize", function() bar:Hide() end)
    close:SetPoint("RIGHT", bar, "RIGHT", 3, 0)
    local bigger = redButton(bar, "Bigger", open)
    bigger:SetPoint("RIGHT", close, "LEFT", 10, 0)
    tip(bigger, L["Open the window again"])

    bar:SetScript("OnDragStart", function() bar.moved = true; bar:StartMoving() end)
    bar:SetScript("OnDragStop", function() bar:StopMovingOrSizing() end)
    bar:SetScript("OnMouseUp", function(_, button)
        local now = GetTime()
        if button == "LeftButton" and now - (bar.clicked or 0) < 0.35 then open() end
        bar.clicked = now
    end)
    return bar
end

local function foldUp(f)
    ns.UI:HideTooltip()
    local bar = f.foldedBar
    if not bar then bar = buildBar(f); f.foldedBar = bar end
    bar.moved = false
    bar:SetScale(f:GetScale())
    bar:ClearAllPoints()
    bar:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", f:GetRight(), f:GetTop())
    f:Hide()
    bar:Show()
end

-- The window opens, whichever way: where the bar was dragged to, and without it.
local function unfold(f)
    local bar = f.foldedBar
    if not (bar and bar:IsShown()) then return end
    if bar.moved then
        f:ClearAllPoints()
        f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", bar:GetRight(), bar:GetTop())
        keepPlace(f)
    end
    bar:Hide()
end

-- ---------------------------------------------------------------------------
-- The corner to draw at
-- ---------------------------------------------------------------------------
local function buildGrip(f)
    local UI = ns.UI
    f:SetResizable(true)
    local grip = CreateFrame("Button", nil, f)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -5, 5)
    grip:SetFrameLevel(f:GetFrameLevel() + 36)          -- above the window's metal
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight", "ADD")
    tip(grip, L["Drag to change the size. Right-click: the usual size."])

    local sizing, width, wait
    local function follow(_, elapsed)
        wait = wait - elapsed
        if wait > 0 or f:GetWidth() == width then return end
        wait, width = RELAYOUT, f:GetWidth()
        relayout()
    end
    local function stop()
        if not sizing then return end
        sizing = false
        grip:SetScript("OnUpdate", nil)
        f:StopMovingOrSizing()
        if saved() then
            saved().mainFrameSize = { w = math.floor(f:GetWidth() + 0.5), h = math.floor(f:GetHeight() + 0.5) }
        end
        keepPlace(f)
    end
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or sizing then return end
        UI:HideTooltip()
        UI.CloseDropdownPopup()
        UI:CloseRowPopup()
        local s = f:GetScale()
        f:SetResizeBounds(MIN_W, MIN_H, math.max(MIN_W, (UIParent:GetWidth() - MARGIN) / s),
            math.max(MIN_H, (UIParent:GetHeight() - MARGIN) / s))
        sizing, width, wait = true, f:GetWidth(), RELAYOUT
        f:StartSizing("BOTTOMRIGHT")
        grip:SetScript("OnUpdate", follow)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if sizing and button == "LeftButton" then
            stop()
            relayout()
        elseif button == "RightButton" and not sizing and saved() then
            saved().mainFrameSize = nil
            if UI:FitMainFrame() then relayout() end
        end
    end)
    f:HookScript("OnHide", stop)        -- Escape with the button still down
end

-- ---------------------------------------------------------------------------
-- The metal. Its outer side lies OUT units inside the art's own edge, so the
-- art reaches out that far: what fills the window then ends under the metal
-- and not beside it. The soft shadow behind the window fits a flat border, not
-- this one, and is left out.
-- ---------------------------------------------------------------------------
local OUT = 2

-- The layout hangs the right edge eight units off its corners, one way at the
-- top and the other at the bottom, and the client makes a step of it. Edge and
-- corners are cut so that they meet without any offset (measured in the game,
-- 2027-01-02), so that is how it hangs here.
local function straighten(art)
    local edge, top, bottom = art.RightEdge, art.TopRightCorner, art.BottomRightCorner
    if not (edge and top and bottom) then return end
    edge:ClearAllPoints()
    edge:SetPoint("TOPRIGHT", top, "BOTTOMRIGHT", 0, 0)
    edge:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT", 0, 0)
end

local function metal(f)
    for _, t in ipairs(f._vcShadow or {}) do t:Hide() end
    local art = f._vfWindowArt
    if type(art) ~= "table" then return end
    art:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", OUT, -OUT)
    straighten(art)
end

-- Called once per window, when Create.lua has made the close button.
function ns.ClassicDressWindow(f, titleBar, close)
    -- where the client's own windows have it: in the corner's notch
    close:ClearAllPoints()
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 4 + OUT, 5)
    local fold = redButton(titleBar, "Smaller", function() foldUp(f) end)
    fold:SetPoint("RIGHT", close, "LEFT", 10, 0)
    tip(fold, L["Minimize"])
    buildGrip(f)
    f:HookScript("OnShow", unfold)
    -- a new interface scale while it is open: back onto the screen
    local screen = CreateFrame("Frame", nil, f)
    screen:RegisterEvent("UI_SCALE_CHANGED")
    screen:RegisterEvent("DISPLAY_SIZE_CHANGED")
    screen:SetScript("OnEvent", function()
        if f:IsShown() and ns.UI:FitMainFrame() then relayout() end
    end)
    metal(f)
    local bg = f._vcBG
    if bg then
        bg:ClearAllPoints()
        bg:SetPoint("TOPLEFT", f, "TOPLEFT", -9, -2)
        bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", 0, 0)
    end
end
