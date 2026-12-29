// SVG -> 256px PNG. Needs @resvg/resvg-js (npm install).
const { Resvg } = require("@resvg/resvg-js");
const fs = require("fs");
const path = require("path");
const root = path.join(__dirname, "..", "icons");
const names = JSON.parse(fs.readFileSync(path.join(root, "names.json"), "utf8"));
const out = path.join(root, "png");
fs.rmSync(out, { recursive: true, force: true });
fs.mkdirSync(out, { recursive: true });
for (const n of names) {
	const svg = fs.readFileSync(path.join(root, "svg", `${n}.svg`), "utf8");
	fs.writeFileSync(path.join(out, `${n}.png`), new Resvg(svg, { fitTo: { mode: "width", value: 256 } }).render().asPng());
}
console.log(`rendered ${names.length}`);
