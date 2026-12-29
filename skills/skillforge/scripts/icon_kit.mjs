/*
Draws game icons with a thick dark outline, a gradient, a rim light and a small 3D edge.

    node icon_kit.mjs my_icons.mjs out_folder

my_icons.mjs lists the icons. Every shape is on a canvas of 256 x 256, later shapes lie on top:

    export default ({ P, C, E, R, S, L, T, rot, poly, spark, eyes, gear, flat }) => ({
        Shell: [ P("M128 40C200 40 226 120 214 190L42 190C30 120 56 40 128 40Z", "pink"), L("M128 52V186M84 66L66 184M172 66L190 184", 8) ],
    });

    P(path, color, options)          a filled SVG path
    C(x, y, r, color)                circle            E(x, y, rx, ry, color)        ellipse
    R(x, y, w, h, corner, color)     box               S(path, width, color)         a thick outlined line
    L(path, width, color)            a thin plain line, dark if you give no color
    T(transform, shapes)             moves shapes      rot(degrees, shapes, x, y)    turns them
    poly(points, r1, r2, x, y)       the path of a star or polygon          gear(teeth, r1, r2)
    spark(x, y, r, color)            a sparkle         eyes(x1, x2, y, r)            two shiny eyes
    options: flat (a detail without outline and light), { j: 1 } rounder corners, { gloss: false }, { t: "transform" }

Colors with a gradient: red orange gold green mint cyan blue purple pink brown wood steel dark white
cream skin. Details marked flat can use any "#rrggbb".

It writes an .svg per icon and preview.html. With @resvg/resvg-js installed in the current folder
(npm install @resvg/resvg-js) it also writes the .png files that Roblox needs.
*/
import { mkdirSync, realpathSync, writeFileSync } from "node:fs";
import { createRequire } from "node:module";
import { join, resolve } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const INK = "#1c1140";
const EXTRUDE = "#0e0726";

// name: [light, base, deep]
const COLORS = {
	red: ["#ff8a8f", "#f5304f", "#b30d44"],
	orange: ["#ffc46b", "#ff8a1f", "#d94a0b"],
	gold: ["#fff3a0", "#ffc928", "#f08a00"],
	green: ["#b6ff8a", "#3fd65b", "#0f9158"],
	mint: ["#c9fff0", "#3fe6c0", "#0b9a9a"],
	cyan: ["#c4fbff", "#35cfff", "#1187e0"],
	blue: ["#9cc8ff", "#3d7bff", "#2440c9"],
	purple: ["#dcb0ff", "#9a4bff", "#5a1fc4"],
	pink: ["#ffc4ea", "#ff5fbf", "#cc1f92"],
	brown: ["#e3a873", "#a9623a", "#6b3326"],
	wood: ["#f0c08a", "#c98249", "#8d4b2c"],
	steel: ["#f4f8ff", "#b4c3e0", "#6f7fae"],
	dark: ["#75749c", "#454369", "#2a2549"],
	white: ["#ffffff", "#f1f3ff", "#c3caee"],
	cream: ["#fffbe9", "#ffe9bf", "#efc183"],
	skin: ["#ffe2c2", "#ffc08f", "#e58d62"],
};

const P = (d, f, o = {}) => ({ k: "p", d, f, ...o });
const C = (x, y, r, f, o = {}) => P(`M${x - r} ${y}a${r} ${r} 0 1 0 ${r * 2} 0a${r} ${r} 0 1 0 ${-r * 2} 0Z`, f, o);
const E = (x, y, a, b, f, o = {}) => P(`M${x - a} ${y}a${a} ${b} 0 1 0 ${a * 2} 0a${a} ${b} 0 1 0 ${-a * 2} 0Z`, f, o);
const R = (x, y, w, h, r, f, o = {}) =>
	P(`M${x + r} ${y}h${w - 2 * r}a${r} ${r} 0 0 1 ${r} ${r}v${h - 2 * r}a${r} ${r} 0 0 1 ${-r} ${r}h${-(w - 2 * r)}a${r} ${r} 0 0 1 ${-r} ${-r}v${-(h - 2 * r)}a${r} ${r} 0 0 1 ${r} ${-r}Z`, f, o);
const S = (d, w, f, o = {}) => ({ k: "s", d, w, f, ...o }); // thick outlined stroke
const L = (d, w = 9, c = INK, o = {}) => ({ k: "l", d, w, c, ...o }); // plain detail line
const T = (t, shapes) => shapes.map((s) => ({ ...s, t: s.t ? `${t} ${s.t}` : t }));
const flat = { flat: true }; // detail fill: no outline, no gloss
const rot = (a, shapes, x = 128, y = 128) => T(`rotate(${a} ${x} ${y})`, shapes);
const poly = (n, r1, r2, x, y, a0 = -90) => {
	let d = "";
	for (let i = 0; i < n * 2; i++) {
		const r = i % 2 ? r2 : r1;
		const a = ((a0 + (i * 180) / n) * Math.PI) / 180;
		d += `${i ? "L" : "M"}${(x + r * Math.cos(a)).toFixed(1)} ${(y + r * Math.sin(a)).toFixed(1)}`;
	}
	return d + "Z";
};
const spark = (x, y, r, c = "#fff") => P(`M${x} ${y - r}Q${x + r * 0.18} ${y - r * 0.18} ${x + r} ${y}Q${x + r * 0.18} ${y + r * 0.18} ${x} ${y + r}Q${x - r * 0.18} ${y + r * 0.18} ${x - r} ${y}Q${x - r * 0.18} ${y - r * 0.18} ${x} ${y - r}Z`, c, flat);
const eyes = (x1, x2, y, r = 11) => [C(x1, y, r, INK, flat), C(x2, y, r, INK, flat), C(x1 + r * 0.35, y - r * 0.35, r * 0.36, "#fff", flat), C(x2 + r * 0.35, y - r * 0.35, r * 0.36, "#fff", flat)];

const gear = (n, r1, r2) => {
	const pts = [];
	for (let i = 0; i < n; i++) for (const [o, r] of [[-0.3, r2], [-0.2, r1], [0.2, r1], [0.3, r2]]) {
		const a = ((i + o) / n) * Math.PI * 2 - Math.PI / 2;
		pts.push(`${(128 + r * Math.cos(a)).toFixed(1)} ${(128 + r * Math.sin(a)).toFixed(1)}`);
	}
	return `M${pts.join("L")}Z`;
};

let uid = 0;
function defs(used) {
	return [...used].map((n) => {
		const [a, b, c] = COLORS[n];
		return `<linearGradient id="b-${n}" x1="0" y1="0" x2=".25" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".48" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient><linearGradient id="u-${n}" gradientUnits="userSpaceOnUse" x1="40" y1="20" x2="90" y2="236"><stop offset="0" stop-color="${a}"/><stop offset=".48" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient>`;
	}).join("");
}

export function render(shapes) {
	const used = new Set();
	let clips = "", sil = "", ext = "", body = "";
	for (const s of shapes) {
		const tr = s.t ? ` transform="${s.t}"` : "";
		const named = COLORS[s.f];
		if (named) used.add(s.f);
		if (s.k === "p") {
			const join = `stroke-linejoin="round"`;
			if (s.flat) { body += `<path d="${s.d}" fill="${named ? `url(#b-${s.f})` : s.f}"${tr}/>`; continue; }
			const fat = s.fat ?? (s.j ? 8 : 0);
			const paint = `url(#b-${s.f})`;
			sil += `<path d="${s.d}" ${join} stroke-width="${26 + fat}"${tr}/>`;
			body += `<path d="${s.d}" fill="${INK}" stroke="${INK}" stroke-width="${8 + fat}" ${join}${tr}/>`;
			body += `<path d="${s.d}" fill="${paint}" stroke="${paint}" stroke-width="${fat || 0.01}" ${join}${tr}/>`;
			if (s.gloss !== false) {
				const id = `c${uid++}`;
				clips += `<clipPath id="${id}"><path d="${s.d}"${tr}/></clipPath>`;
				// top-left rim light and bottom shade, both clipped to the shape
				body += `<g clip-path="url(#${id})"><path d="${s.d}"${tr} fill="none" stroke="#fff" stroke-opacity=".5" stroke-width="11" stroke-linejoin="round"/><g transform="translate(5 7)"><path d="${s.d}"${tr} fill="${named ? `url(#b-${s.f})` : s.f}"/></g></g>`;
			}
		} else if (s.k === "s") {
			const cap = `fill="none" stroke-linecap="round" stroke-linejoin="round"`;
			if (!s.inner) sil += `<path d="${s.d}" ${cap} stroke-width="${s.w + 26}"${tr}/>`;
			body += `<path d="${s.d}" ${cap} stroke="${INK}" stroke-width="${s.w + 10}"${tr}/><path d="${s.d}" ${cap} stroke="url(#u-${s.f})" stroke-width="${s.w}"${tr}/>`;
			body += `<g transform="translate(-2 -3)"><path d="${s.d}" ${cap} stroke="#fff" stroke-opacity=".38" stroke-width="${Math.max(3, s.w * 0.22)}"${tr}/></g>`;
		} else {
			const cap = `fill="none" stroke-linecap="round" stroke-linejoin="round"`;
			if (s.out) sil += `<path d="${s.d}" ${cap} stroke-width="${s.w + 18}"${tr}/>`;
			body += `<path d="${s.d}" ${cap} stroke="${s.c}" stroke-width="${s.w}"${s.dash ? ` stroke-dasharray="${s.dash}"` : ""}${tr}/>`;
		}
	}
	ext = `<g transform="translate(0 11)" fill="${EXTRUDE}" stroke="${EXTRUDE}">${sil}</g>`;
	return `<svg xmlns="http://www.w3.org/2000/svg" viewBox="-14 -12 284 288" width="256" height="256"><defs>${defs(used)}${clips}</defs>${ext}<g fill="${INK}" stroke="${INK}">${sil}</g>${body}</svg>`;
}

export const tools = { P, C, E, R, S, L, T, flat, rot, poly, spark, eyes, gear, INK };

export function save(out, icons) {
	mkdirSync(out, { recursive: true });
	let Resvg;
	try {
		({ Resvg } = createRequire(join(process.cwd(), "x.js"))("@resvg/resvg-js"));
	} catch {
		console.log("no .png files: run  npm install @resvg/resvg-js  in this folder and start again");
	}
	const cards = [];
	for (const [name, shapes] of Object.entries(icons)) {
		for (const s of shapes) if (!s || (!s.k && !s.d)) throw new Error(`${name}: every entry has to come from P, C, E, R, S, L or a list spread with ...`);
		const svg = render(shapes);
		writeFileSync(join(out, `${name}.svg`), svg);
		if (Resvg) writeFileSync(join(out, `${name}.png`), new Resvg(svg, { fitTo: { mode: "width", value: 256 } }).render().asPng());
		cards.push(`<figure>${svg}<figcaption>${name}</figcaption></figure>`);
	}
	writeFileSync(join(out, "preview.html"), `<!doctype html><meta charset="utf-8"><title>Icons</title><style>body{background:#e9ecf8;font:600 16px system-ui;display:flex;flex-wrap:wrap;gap:18px;padding:20px}figure{margin:0;text-align:center}svg{width:140px;height:140px;display:block}</style>${cards.join("")}`);
	console.log(`${cards.length} icons in ${out}`);
}

if (process.argv[1] && realpathSync(process.argv[1]) === realpathSync(fileURLToPath(import.meta.url))) {
	const [file, out] = process.argv.slice(2);
	if (!file || !out) {
		console.log("node icon_kit.mjs my_icons.mjs out_folder");
		process.exit(1);
	}
	const { default: draw } = await import(pathToFileURL(resolve(file)));
	save(resolve(out), draw(tools));
}
