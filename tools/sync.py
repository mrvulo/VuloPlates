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
    "Own/Locales.lua": "Locales/ptBR.lua",
    "Own/Host.lua": "UI/OptionsBuilder/Page.lua",
    "Own/Takeover.lua": "Modules/Profiles.lua",
    "Own/Settings.lua": "Modules/Profiles.lua",
    "Own/Init.lua": None,
}
# art of this addon alone (tools/gen_logo.js): never taken for a leftover copy
OWN_ART = {"Media/Icons/vuloplates.tga"}
# the nameplates come first: the window opens on the first module there is
FIRST = re.compile(r"^Modules/Nameplates/")

read = lambda p: open(p, encoding="utf8").read()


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
        text = rename(text)
        used.update(STRING.findall(text))
        out["Shared/" + f] = NOTE + text
    for f in sorted(os.listdir(f"{ROOT}/Own")):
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
