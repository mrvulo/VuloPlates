-- VuloPlates / Own / Boot
--
-- The nameplates of VuloForeverUI as an addon of their own. Everything in
-- Shared/ is a copy (tools/sync.py); the files in Own/ are what this addon has
-- of its own: this one, the fonts (Host), the settings page and the start.
--
-- VuloForeverUI has the same nameplates built in and always comes first: beside
-- it nothing of ours starts. The TOC names it as an optional dependency, so it
-- has been loaded by now if it is going to be. ns.disabled is what the start
-- (Init.lua) asks before it touches a setting, a client value or a plate.
local _, ns = ...

local SUITE = "VuloForeverUI"

function ns.Resting()
    return C_AddOns.IsAddOnLoaded(SUITE) == true and type(_G[SUITE]) == "table"
end

if ns.Resting() then ns.disabled = true end
