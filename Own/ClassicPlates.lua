-- VuloPlates / Own / ClassicPlates
--
-- The client scales a nameplate by itself: one that comes up starts tiny and
-- grows. Bars follow that, text does not always: a plate could keep smaller
-- letters than the one beside it, in a bar of the same size (the player's
-- screenshot, 2027-01-02). So our plate does not take part in the client's
-- scale at all: it has the interface's, which is what the client's comes to
-- rest at, times our own (target, cast).
local _, ns = ...
if not ns.isClassic then return end
local NP = ns.NP
local Plate = NP.Plate

local setScale = UIParent.SetScale

-- Plate.lua and Target.lua set the scale through here. The flag is set again
-- every time: the plate has just been given a new parent when it is called.
function Plate:SetScale(s)
    if self.isPreview then return setScale(self, s) end     -- a frame in our window
    self:SetIgnoreParentScale(true)
    local ui = ns.Num(UIParent:GetEffectiveScale(), 1)
    setScale(self, (ui > 0 and ui or 1) * s)
end

local TEXTS = { "castName", "castTarget", "castTargetMe", "castTimer", "questText", "focusLetter" }

-- Letters are laid out anew only when their size changes, so it does, and back.
local function relay(fs)
    local file, size, flags = fs:GetFont()
    if not file then return end
    fs:SetFont(file, size + 1, flags)
    fs:SetFont(file, size, flags)
end

local setUnit = Plate.SetUnit
function Plate:SetUnit(unit, nameplate)
    setUnit(self, unit, nameplate)
    C_Timer.After(0, function()
        if self.unit ~= unit then return end
        for _, fs in pairs(self.texts) do relay(fs) end
        for _, key in ipairs(TEXTS) do relay(self[key]) end
    end)
end

local screen = CreateFrame("Frame")
screen:RegisterEvent("UI_SCALE_CHANGED")
screen:RegisterEvent("DISPLAY_SIZE_CHANGED")
screen:SetScript("OnEvent", function()
    for _, plate in pairs(NP.plates) do plate:SetScale(plate.scaleCur or 1) end
end)
