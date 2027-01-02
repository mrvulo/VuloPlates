#!/usr/bin/env python3
"""Copy the nameplates and the framework under them from VuloForeverUI.

VuloForeverUI is where all of it is written: change it there, then run

    python3 tools/sync.py            # copy
    python3 tools/sync.py --check    # only say whether the copies are current

A commit in VuloForeverUI runs it by itself (tools/hooks/post-commit there).

What goes over: the nameplate module, the profiles page, and all of Core/ and
UI/ except EXCLUDE (the edit mode, the overview, the diagnostics). A new file
there comes along on its own. Every name that belongs to one addon -- saved
variables, frames, popups, paths -- is rewritten, so both can be installed.
Locale files are cut down to the strings the copies and Own/ really use, and
the shipped look to the nameplates' part. The load list in the TOC is written
from the order over there, with our own files at the places OWN_AT names.
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(os.path.dirname(ROOT), "VuloForeverUI")
LOCALES = ["deDE", "frFR", "esES", "ruRU", "ptBR"]
NOTE = "-- COPY from VuloForeverUI (tools/sync.py). Change it there, not here.\n"

INCLUDE = re.compile(r"^(Libs|Core|UI|Locales)/|^Modules/Nameplates/|^Modules/Profiles\.lua$")
EXCLUDE = re.compile(
    r"^Core/(Mover/|EditModeMover|Init|Diag|DiagDump|SecretReport|TaintTrace|Profiler|WeaponEnchant|PopupMenu)"
    r"|^UI/(EditMode/|Setup|Dashboard)"
    r"|^Modules/Nameplates/(FlashProbe|TargetProbe)")
# our own files: name -> the copied file it is loaded after (None = last)
OWN_AT = {
    "Own/Boot.lua": "Core/Namespace.lua",
    "Own/Classic.lua": "Core/Namespace.lua",
    "Own/ClassicAuras.lua": "Core/Namespace.lua",
    "Own/ClassicWindow.lua": "UI/MainFrame/Tabs.lua",
    "Own/ClassicMenu.lua": "UI/GameMenuButton.lua",
    "Own/ClassicOverpower.lua": "Modules/Nameplates/Extras.lua",
    "Own/ClassicPlates.lua": "Modules/Nameplates/Plate.lua",
    "Own/ClassicBleeds.lua": "Modules/Nameplates/Extras.lua",
    "Own/Locales.lua": "Locales/ptBR.lua",
    "Own/LocalesZh.lua": "Locales/ptBR.lua",
    "Own/Host.lua": "UI/OptionsBuilder/Page.lua",
    "Own/Takeover.lua": "Modules/Profiles.lua",
    "Own/Settings.lua": "Modules/Profiles.lua",
    "Own/Init.lua": None,
}
# art of this addon alone (tools/gen_logo.js): never taken for a leftover copy
OWN_ART = {"Media/Icons/vuloplates.tga"}
# the nameplates come first: the window opens on the first module there is
FIRST = re.compile(r"^Modules/Nameplates/")

# VuloForeverUI is for one client; this addon also runs on Classic Era, The
# Burning Crusade Anniversary and Titan Reforged. What those need is in Own/Classic*.lua, and these
# are the only places of the copies that know of it. Every one falls through to
# the original line on Forever, where ns.isClassic is false and no ns.Classic*
# exists. file -> (original, copy, how often it is there); any other count stops
# the sync, so a change over there cannot drop one in silence.
CLASSIC = {
    "Core/Namespace.lua": [
        ("if not ns.isForever then\n",
         "-- Classic Era with its seasons, The Burning Crusade Anniversary, and Titan\n"
         "-- Reforged (Wrath of the Lich King, 3.80).\n"
         "ns.isTitan = _iface >= 38000 and _iface < 39000\n"
         "ns.isClassic = (_iface >= 11500 and _iface < 12000) or (_iface >= 20500 and _iface < 30000) or ns.isTitan\n\n"
         "if not (ns.isForever or ns.isClassic) then\n", 1),
        ("this addon is for World of Warcraft: Forever\"\n        .. \" (interface 16001) and does",
         "this addon is for World of Warcraft: Forever,\"\n        .. \" Classic Era, Burning Crusade Anniversary and Titan Reforged and does", 1),
    ],
    # there the client fades all but the target by itself, on top of our own fading
    "Modules/Nameplates/Nameplates.lua": [
        ("    nameplateShowClassColor = \"1\",\n}\n",
         "    nameplateShowClassColor = \"1\",\n}\n"
         "if ns.isClassic then CVARS.nameplateNotSelectedAlpha = \"1\" end\n", 1)],
    "Modules/Nameplates/Colors.lua": [
        ("UnitGroupRolesAssigned(\"player\") == \"TANK\"\n",
         "UnitGroupRolesAssigned(\"player\") == \"TANK\"\n"
         "        or (ns.ClassicMainTank and ns.ClassicMainTank(\"player\")) or false\n", 1),
        ("            if ns.CanRead(role) and role == \"TANK\" then return db.offTankAggro end\n",
         "            if ns.CanRead(role) and role == \"TANK\" then return db.offTankAggro end\n"
         "            if ns.ClassicMainTank and ns.ClassicMainTank(unit .. \"target\") then return db.offTankAggro end\n", 1)],
    "Modules/Nameplates/Kick.lua": [
        ("local PLAYER_SPELLS = {", "local PLAYER_SPELLS = ns.ClassicSpells and ns.ClassicSpells.kick or {", 1)],
    "Modules/Nameplates/AuraStyle.lua": [
        ("local MAGIC_SPELLS = {", "local MAGIC_SPELLS = ns.ClassicSpells and ns.ClassicSpells.magic or {", 1),
        ("local MAGIC_PET_SPELLS = {", "local MAGIC_PET_SPELLS = ns.ClassicSpells and ns.ClassicSpells.magicPet or {", 1),
        ("local SHIELD_SPELLS = {", "local SHIELD_SPELLS = ns.ClassicSpells and ns.ClassicSpells.shield or {", 1)],
    "Modules/Nameplates/Auras.lua": [
        ("pcall(CreateFrame, \"AuraContainer\"", "pcall(ns.NewAuraContainer or CreateFrame, \"AuraContainer\"", 2)],
    "Modules/Nameplates/Extras.lua": [
        ("local NP = ns.NP\n", "local NP = ns.NP\nlocal C_TooltipInfo = ns.ClassicTooltipInfo or C_TooltipInfo\n"
         "local UnitPower = ns.ClassicPower or UnitPower\n", 1),
        ("local function windowOn(plate)\n",
         "local function windowOn(plate)\n"
         "    if ns.ClassicDodged then return ns.ClassicDodged(plate) end\n", 1),
        # a rune may allow it in another stance: then the client's yes counts
        ("or form == BATTLE_STANCE\n",
         "or form == BATTLE_STANCE\n"
         "        or (ns.isClassic and C_Spell.IsSpellUsable(overpower) == true)\n", 1),
        # the chance is open and the client still says no (no rage): pale, not gone
        ("    if battle then\n",
         "    local short = ns.isClassic and open and C_Spell.IsSpellUsable(overpower) ~= true\n"
         "    if battle and not short then\n", 1),
        ("ranks = { 9896,", "ranks = ns.ClassicSpells and ns.ClassicSpells.rip or { 9896,", 1),
        ("ranks = { 31016,", "ranks = ns.ClassicSpells and ns.ClassicSpells.eviscerate or { 31016,", 1)],
    # clients whose characters the font of the addon does not have (Own/Boot.lua)
    "UI/Widgets/Base.lua": [
        ("local FONT_PATH = \"", "local FONT_PATH = ns.CJK_FONT or \"", 1)],
    # the settings window: other art there, and it folds up and changes its size
    "UI/MainFrame/Window.lua": [
        ("    local w, h = FRAME_WIDTH, FRAME_HEIGHT\n",
         "    local w, h = FRAME_WIDTH, FRAME_HEIGHT\n"
         "    if ns.ClassicWindowSize then w, h = ns.ClassicWindowSize(w, h) end\n", 1)],
    "UI/MainFrame/Create.lua": [
        ("        blizzClose:SetScript(\"OnClick\", function() f:Hide() end)\n",
         "        blizzClose:SetScript(\"OnClick\", function() f:Hide() end)\n"
         "        if ns.ClassicDressWindow then ns.ClassicDressWindow(f, titleBar, blizzClose) end\n", 1)],
    "UI/MainFrame/Bars.lua": [
        ("    doneBtn:SetPoint(\"RIGHT\", bottomBar, \"RIGHT\", -10, 0)\n",
         "    doneBtn:SetPoint(\"RIGHT\", bottomBar, \"RIGHT\", ns.isClassic and -24 or -10, 0)\n", 1)],
    "UI/Widgets/Dropdown.lua": [
        ("    arrow:SetTexCoord(0.25, 0.75, 0.30, 0.80)\n",
         "    arrow:SetTexCoord(0.25, 0.75, 0.30, 0.80)\n"
         "    if ns.isClassic then\n"
         "        arrow:SetTexture(\"Interface\\\\AddOns\\\\VuloPlates\\\\Media\\\\Icons\\\\ui\\\\arrow_down.tga\")\n"
         "        arrow:SetTexCoord(0, 1, 0, 1)\n"
         "    end\n", 1)],
    # a player has one name there, and a creature's would be cut at its first word
    "Modules/Nameplates/CastBar.lua": [
        ("    if not ns.CanRead(name) then return name end\n",
         "    if ns.isClassic or not ns.CanRead(name) then return name end\n", 1)],
    "Modules/Nameplates/Plate.lua": [
        ("    rare      = \"", "    rare      = ns.isClassic and \"nameplates-icon-elite-silver\" or \"", 1)],
}

read = lambda p: open(p, encoding="utf8").read()


def classic(f, text):
    for old, new, n in CLASSIC.get(f, ()):
        if text.count(old) != n:
            sys.exit(f"{f}: {n} x {old!r} expected, {text.count(old)} found -- see CLASSIC")
        text = text.replace(old, new)
    return text


def rename(s):
    s = s.replace("uloForeverUI", "uloPlates")
    s = re.sub(r"(?<![A-Za-z])/vfui\b", "/vuloplates", s)
    # "!VFUI1" / "!VFUI2" start a profile string: one format, so a string from
    # either addon can be imported in the other
    s = s.replace("!VFUI", "\0")
    s = s.replace("VFUI", "VPLATES").replace("vfui", "vplates").replace("Vfui", "Vplates")
    s = s.replace("VCDropdownPopup", "VuloPlatesDropdownPopup").replace("VuloOptionsRowPopup", "VuloPlatesRowPopup")
    return s.replace("\0", "!VFUI")


def shipped(text):
    """The nameplates' block of the shipped look, and nothing of the rest."""
    block = re.search(r"^        nameplates = \{\n.*?^        \},\n", text, re.M | re.S)
    foot = text.index("local function overlay")
    if not block:
        sys.exit("Shipped.lua: no nameplates block")
    return "local _, ns = ...\n\nlocal SHIPPED = {\n    modules = {\n" + block[0] + "    },\n}\n\n" + text[foot:]


ENTRY = re.compile(r'^\s*\["((?:[^"\\]|\\.)*)"\]\s*=\s*"((?:[^"\\]|\\.)*)",', re.M)
STRING = re.compile(r'"((?:[^"\\\n]|\\.)*)"')


def build():
    toc = [l.strip().replace("\\", "/") for l in read(f"{SRC}/VuloForeverUI.toc").splitlines()]
    files = [f for f in toc if f.endswith(".lua") and INCLUDE.search(f) and not EXCLUDE.search(f)]
    plates = [f for f in files if FIRST.search(f)]
    rest = [f for f in files if not FIRST.search(f)]
    at = rest.index("Modules/Profiles.lua")
    files = rest[:at] + plates + rest[at:]

    out, used = {}, set()
    for f in files:
        if f.startswith("Locales/"):
            continue
        text = read(f"{SRC}/{f}")
        if f.startswith("Libs/"):
            out["Shared/" + f] = text
            continue
        if f == "Core/Database/Shipped.lua":
            text = shipped(text)
        text = classic(f, rename(text))
        used.update(STRING.findall(text))
        out["Shared/" + f] = NOTE + text
    for f in sorted(os.listdir(f"{ROOT}/Own")):
        if f == "LocalesZh.lua":        # names every string itself
            continue
        used.update(STRING.findall(read(f"{ROOT}/Own/{f}")))
    own = {code: set() for code in LOCALES}
    code = None
    for line in read(f"{ROOT}/Own/Locales.lua").splitlines():
        m = re.match(r'ns:RegisterLocale\("(\w+)"', line)
        if m:
            code = m[1]
        m = ENTRY.match(line)
        if m and code:
            own[code].add(m[1])
    for code in LOCALES:
        rows = []
        for k, v in ENTRY.findall(rename(read(f"{SRC}/Locales/{code}.lua"))):
            if k in used and k not in own[code]:
                rows.append(f'    ["{k}"] = "{v}",\n')
        out[f"Shared/Locales/{code}.lua"] = (NOTE + "local _, ns = ...\n\nns:RegisterLocale(\"%s\", function() return {\n" % code
                                             + "".join(rows) + "} end)\n")

    order = []
    for f in files:
        order.append("Shared/" + f)
        order += [o for o, after in OWN_AT.items() if after == f]
    order += [o for o, after in OWN_AT.items() if after is None]
    gone = [f for f in CLASSIC if f not in files]
    if gone:
        sys.exit("CLASSIC names files that are not copied: " + ", ".join(gone))
    missing = [o for o in OWN_AT if o not in order]
    if missing:
        sys.exit("no place in the load list for " + ", ".join(missing))
    head = "".join(l for l in open(f"{ROOT}/VuloPlates.toc", encoding="utf8") if l.startswith("##"))
    out["VuloPlates.toc"] = head + "\n" + "\n".join(f.replace("/", "\\") for f in order) + "\n"
    return out


def media():
    """Art the copies name, by path; whole folders where the name is built."""
    text = "".join(t for f, t in build().items() if f.endswith(".lua")) + "".join(
        read(f"{ROOT}/Own/{f}") for f in os.listdir(f"{ROOT}/Own"))
    names = set(re.findall(r"VuloPlates\\\\Media\\\\([\w.\\-]+)", text))
    out = {}
    for d, _, fs in os.walk(f"{SRC}/Media"):
        for f in fs:
            rel = os.path.relpath(os.path.join(d, f), f"{SRC}/Media").replace(os.sep, "/")
            stem = re.sub(r"\.(tga|blp|ttf)$", "", rel, flags=re.I)
            for n in names:
                n = n.replace("\\\\", "/")
                hit = n in (rel, stem) or (n.endswith("_") and stem.startswith(n))
                if hit:
                    out["Media/" + rel] = open(os.path.join(d, f), "rb").read()
            # bar textures and window glyphs: the code puts their names together
            if rel.endswith(".tga") and rel.startswith(("textures/", "Icons/ui/")):
                out["Media/" + rel] = open(os.path.join(d, f), "rb").read()
    for n in ("nameplates", "globalsettings", "profiles", "_fallback"):
        out[f"Media/Icons/modules/{n}.tga"] = open(f"{SRC}/Media/Icons/modules/{n}.tga", "rb").read()
    out["Media/Icons/modules/LICENSE.txt"] = open(f"{SRC}/Media/Icons/modules/LICENSE.txt", "rb").read()
    return out


def main():
    check, stale = "--check" in sys.argv, []
    files = {k: v.encode("utf8") for k, v in build().items()}
    files.update(media())
    for rel, data in files.items():
        path = os.path.join(ROOT, rel)
        if os.path.exists(path) and open(path, "rb").read() == data:
            continue
        stale.append(rel)
        if not check:
            os.makedirs(os.path.dirname(path), exist_ok=True)
            open(path, "wb").write(data)
    for top in ("Shared", "Media"):
        for d, _, fs in os.walk(os.path.join(ROOT, top)):
            for f in fs:
                rel = os.path.relpath(os.path.join(d, f), ROOT).replace(os.sep, "/")
                if rel not in files and rel not in OWN_ART:
                    stale.append("gone: " + rel)
                    if not check:
                        os.remove(os.path.join(d, f))
    print(("stale: " if check else "written: ") + ", ".join(stale[:12]) + (f" and {len(stale) - 12} more" if len(stale) > 12 else "")
          if stale else "up to date")
    sys.exit(1 if check and stale else 0)


if __name__ == "__main__":
    main()
