// node tools/check.js -- syntax, load list against disk, stray globals, names
// that still belong to VuloForeverUI, art, strings in all languages, copies
// current. Needs VuloForeverUI next to this folder.
const fs = require("fs"), path = require("path"), cp = require("child_process");
const root = path.join(__dirname, "..");
const lp = require(path.join(root, "..", "VuloForeverUI", "tools", "node_modules", "luaparse"));
const read = f => fs.readFileSync(path.join(root, f), "utf8");
const errors = [];
const walkDir = d => fs.readdirSync(path.join(root, d), { withFileTypes: true })
  .flatMap(e => e.isDirectory() ? walkDir(d + "/" + e.name) : [d + "/" + e.name]);
const listed = read("VuloPlates.toc").split(/\r?\n/).filter(l => l && !l.startsWith("#")).map(l => l.replace(/\\/g, "/"));
const onDisk = [...walkDir("Shared"), ...walkDir("Own")].filter(f => f.endsWith(".lua"));
for (const f of listed) if (!onDisk.includes(f)) errors.push("in the TOC, not on disk: " + f);
for (const f of onDisk) if (!listed.includes(f)) errors.push("on disk, not in the TOC: " + f);

// The copies must carry no name of the suite: two frames, popups or saved
// tables of one name in one client. Own/ names the suite on purpose.
const OWN = new Set(["VuloPlatesDB", "VuloPlatesCharDB", "SLASH_VULOPLATES1"]);
const keys = new Set();
for (const f of onDisk) {
  const text = read(f), ours = !f.startsWith("Shared/Libs/");
  if (f.startsWith("Shared/") && ours && /VuloForeverUI|VFUI|vfui/.test(text.split("\n").slice(1).join("\n").replace(/!VFUI/g, "")))
    errors.push(f + ": still names VuloForeverUI");
  let ast;
  try { ast = lp.parse(text, { luaVersion: "5.1", scope: true }); } catch (e) { errors.push(f + ": " + e.message); continue; }
  if (!ours) continue;
  (function walk(n) {
    if (!n || typeof n !== "object") return;
    if (Array.isArray(n)) return n.forEach(walk);
    if (n.type === "AssignmentStatement") for (const v of n.variables)
      if (v.type === "Identifier" && !v.isLocal && !OWN.has(v.name)) errors.push(f + ": writes the global " + v.name);
    if (n.type === "IndexExpression" && n.base.name === "L" && n.index.type === "StringLiteral") keys.add(n.index.raw.slice(1, -1));
    if (n.type === "CallExpression" && n.base.name === "CreateFrame" && n.arguments[1] && n.arguments[1].type === "StringLiteral"
      && !/VuloPlates|VPLATES/.test(n.arguments[1].raw)) errors.push(f + ": frame name " + n.arguments[1].raw);
    for (const k in n) walk(n[k]);
  })(ast.body);
  for (const m of text.matchAll(/VuloPlates\\\\Media\\\\([\w\\.-]+)"/g)) {
    const art = "Media/" + m[1].replace(/\\\\/g, "/");
    if (/[/_]$/.test(art)) continue;                       // a folder or a stem the code completes
    if (!["", ".tga", ".blp"].some(x => fs.existsSync(path.join(root, art + x)))) errors.push(f + ": no art " + art);
  }
}
const zh = read("Own/LocalesZh.lua");
for (const k of keys) if (!zh.includes(`["${k}"] =`)) errors.push("zhCN lacks " + k);
for (const code of ["deDE", "frFR", "esES", "ruRU", "ptBR"]) {
  const own = read("Own/Locales.lua").split('ns:RegisterLocale("').filter(b => b.startsWith(code)).join("");
  const have = read(`Shared/Locales/${code}.lua`) + own;
  for (const k of keys) if (!have.includes(`["${k}"] =`)) errors.push(code + " lacks " + k);
}
const sync = cp.spawnSync("python3", [path.join(__dirname, "sync.py"), "--check"], { encoding: "utf8" });
if (sync.status) errors.push("copies: " + (sync.stdout + sync.stderr).trim());
errors.forEach(e => console.log("  " + e));
console.log(errors.length ? "RESULT: FAIL" : `RESULT: OK (${onDisk.length} files, ${keys.size} strings)`);
process.exit(errors.length ? 1 : 0);
