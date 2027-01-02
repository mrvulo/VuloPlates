#!/usr/bin/env python3
"""Pack the addon as ../_release/VuloPlates-<version>.zip, ready to upload."""
import os, re, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIP_DIRS = {"tools", "tests", "docs", ".git", ".github", ".claude"}
SKIP = {"CLAUDE.md", "README.md", ".pkgmeta", ".stignore", ".gitignore"}
version = re.search(r"^## Version: (.+)$", open(f"{ROOT}/VuloPlates.toc", encoding="utf8").read(), re.M)[1].strip()
out = os.path.join(os.path.dirname(ROOT), "_release", f"VuloPlates-{version}.zip")
os.makedirs(os.path.dirname(out), exist_ok=True)
with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for d, ds, fs in os.walk(ROOT):
        ds[:] = sorted(x for x in ds if x not in SKIP_DIRS)
        for f in sorted(fs):
            if f not in SKIP:
                z.write(os.path.join(d, f), os.path.join("VuloPlates", os.path.relpath(os.path.join(d, f), ROOT)))
print(out, os.path.getsize(out))
