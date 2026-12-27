// Draws docs/logo.svg as docs/logo.png (512 px, project page) and
// Media/Icons/vuloplates.tga (128 px, addon list and window).
// Needs @resvg/resvg-js:  NODE_PATH=<node_modules> node tools/gen_logo.js
const { Resvg } = require("@resvg/resvg-js");
const fs = require("fs"), path = require("path");
const ROOT = process.argv[2] || path.join(__dirname, "..");
const SIZE = 128, SUB = 8;
const svg = fs.readFileSync(path.join(ROOT, "docs", "logo.svg"), "utf8");
const render = n => new Resvg(svg, { fitTo: { mode: "width", value: n } }).render();
fs.writeFileSync(path.join(ROOT, "docs", "logo.png"), render(512).asPng());
// Averaged down from a large picture: sharper than drawing it small. The
// renderer's colours are premultiplied, the client wants them plain.
const big = render(SIZE * SUB).pixels, W = SIZE * SUB;
const out = Buffer.alloc(18 + SIZE * SIZE * 4);
out[2] = 2; out.writeUInt16LE(SIZE, 12); out.writeUInt16LE(SIZE, 14); out[16] = 32; out[17] = 0x28;
for (let y = 0; y < SIZE; y++) for (let x = 0; x < SIZE; x++) {
  const sum = [0, 0, 0, 0];
  for (let j = 0; j < SUB; j++) for (let i = 0; i < SUB; i++) {
    const o = ((y * SUB + j) * W + x * SUB + i) * 4;
    for (let k = 0; k < 4; k++) sum[k] += big[o + k];
  }
  const a = sum[3], at = 18 + (y * SIZE + x) * 4, c = v => a ? Math.min(255, Math.round(v * 255 / a)) : 0;
  out[at] = c(sum[2]); out[at + 1] = c(sum[1]); out[at + 2] = c(sum[0]); out[at + 3] = Math.round(a / (SUB * SUB));
}
fs.writeFileSync(path.join(ROOT, "Media", "Icons", "vuloplates.tga"), out);
