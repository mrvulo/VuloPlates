-- VuloPlates / Own / Host
--
-- What the copied code expects of the suite around it and does not find here:
-- the font of the plates and the class colours. In VuloForeverUI both belong to
-- the global settings page, which this addon does not have -- it must not touch
-- the game's own fonts, so only the plates' font can be chosen.
local _, ns = ...

-- The profile page shares this one module and asks no questions about it.
ns.SINGLE_MODULE = "nameplates"

-- db: the saved table itself, for a look before it is loaded into ns.db
local function saved(db)
    local global = (db or ns.db or {}).global
    local fonts = type(global) == "table" and type(global.fonts) == "table" and global.fonts
    return fonts and type(fonts.modules) == "table" and fonts.modules.nameplates
end

function ns.ModuleFontPath()
    local o = saved()
    return (o and o.font and ns.MediaFont(o.font)) or ns.UI.FONT_PATH
end

function ns.ModuleFontFlags()
    return ns.UI.FONT_FLAGS
end

function ns.ClassColor(token)
    return token and RAID_CLASS_COLORS and RAID_CLASS_COLORS[token] or nil
end

function ns.SetPlateFont(name)
    local fonts = ns.db.global.fonts
    if type(fonts) ~= "table" then fonts = {}; ns.db.global.fonts = fonts end
    if type(fonts.modules) ~= "table" then fonts.modules = {} end
    fonts.modules.nameplates = name and { font = name } or nil
end

function ns.GetPlateFont(db)
    local o = saved(db)
    return o and o.font or ""
end
