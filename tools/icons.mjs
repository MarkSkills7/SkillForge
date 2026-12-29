// SkillForge icon set. Every icon is original and drawn from code on a 256x256 canvas.
// Run: node tools/icons.mjs   (writes icons/svg/*.svg)
import { mkdirSync, writeFileSync, rmSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const ROOT = join(dirname(fileURLToPath(import.meta.url)), "..");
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

const sword = (blade, guard, grip) => [
	P("M128 18L152 48V152H104V48Z", blade), L("M128 44V146", 8, "#ffffffaa"),
	R(76, 148, 104, 26, 13, guard), R(114, 174, 28, 38, 8, grip), C(128, 218, 15, guard),
];
const note = "M96 186V66L196 44V160";

const clover = (f, vein) => [
	S("M128 132c4 40 20 66 44 92", 16, f),
	...[-45, 45, 135, 225].flatMap((a) => rot(a, [P("M128 124C92 104 70 82 76 54c6-26 38-30 52-8 14-22 46-18 52 8 6 28-16 50-52 70Z", f), L("M128 112V74", 7, vein)], 128, 126)),
];
const gear = (n, r1, r2) => {
	const pts = [];
	for (let i = 0; i < n; i++) for (const [o, r] of [[-0.3, r2], [-0.2, r1], [0.2, r1], [0.3, r2]]) {
		const a = ((i + o) / n) * Math.PI * 2 - Math.PI / 2;
		pts.push(`${(128 + r * Math.cos(a)).toFixed(1)} ${(128 + r * Math.sin(a)).toFixed(1)}`);
	}
	return `M${pts.join("L")}Z`;
};

export const ICONS = {
	// ── currency & rewards ─────────────────────────────
	Heart: [P("M128 216C62 170 28 130 28 88c0-32 24-54 53-54 21 0 38 11 47 28 9-17 26-28 47-28 29 0 53 22 53 54 0 42-34 82-100 128Z", "red"), spark(182, 78, 15)],
	Star: [P("M128 24l30 64 70 8-52 48 14 70-62-35-62 35 14-70-52-48 70-8Z", "gold", { j: 1 }), spark(150, 112, 13)],
	Coin: [C(128, 128, 96, "gold"), C(128, 128, 68, "orange"), P(poly(5, 46, 21, 128, 130), "gold", { gloss: false })],
	Coins: [E(92, 186, 62, 28, "gold"), E(92, 160, 62, 28, "gold"), E(92, 134, 62, 28, "gold"), C(168, 96, 58, "gold"), C(168, 96, 38, "orange"), P(poly(5, 26, 12, 168, 98), "gold", { gloss: false })],
	Gem: [P("M74 40H182L230 100 128 222 26 100Z", "purple"), P("M74 40L92 100H26Z", "#e6c8ff", flat), P("M92 100H164L128 222Z", "#c084ff", flat), P("M182 40L164 100H230Z", "#7a33e0", flat), P("M92 100L128 40 164 100Z", "#f3e2ff", flat), L("M26 100H230M74 40L92 100 128 222 164 100 182 40M92 100L128 42 164 100", 6)],
	Diamond: [P("M128 20L206 128 128 236 50 128Z", "cyan"), P("M128 20L128 236 50 128Z", "#d9fdff88", flat), P("M128 20L100 128 128 236 156 128Z", "#ffffff55", flat), L("M50 128H206M128 20L100 128 128 236 156 128Z", 6)],
	Cash: [...rot(-10, [R(28, 84, 200, 104, 16, "green"), R(28, 62, 200, 104, 16, "green"), C(128, 114, 32, "mint"), L("M140 100c-6-6-24-6-24 5 0 12 25 6 25 19 0 11-20 11-27 4M128 90v48", 8)])],
	Trophy: [S("M72 60H40c0 44 16 62 44 64M184 60h32c0 44-16 62-44 64", 16, "orange"), P("M66 34H190V88c0 40-24 66-62 66S66 128 66 88Z", "gold"), R(112, 150, 32, 34, 4, "orange"), R(76, 180, 104, 34, 10, "purple"), P(poly(5, 28, 13, 128, 90), "#fff8d0", flat)],
	Medal: [P("M70 22H118L140 104H100Z", "blue"), P("M186 22H138L116 104H156Z", "red"), C(128, 154, 64, "gold"), C(128, 154, 42, "orange"), P(poly(5, 28, 13, 128, 156), "gold", { gloss: false })],
	Crown: [P("M34 76L82 118 128 44 174 118 222 76 204 196H52Z", "gold", { j: 1 }), R(50, 176, 156, 32, 10, "orange"), C(34, 72, 14, "red"), C(222, 72, 14, "red"), C(128, 42, 16, "cyan"), P("M128 116L146 142 128 168 110 142Z", "purple")],
	Gift: [R(40, 104, 176, 112, 14, "pink"), R(112, 104, 32, 112, 2, "gold"), R(28, 72, 200, 44, 14, "pink"), R(110, 72, 36, 44, 2, "gold"), P("M128 72C96 72 66 56 74 36s44-8 54 36Z", "gold"), P("M128 72c32 0 62-16 54-36s-44-8-54 36Z", "gold")],
	Chest: [P("M34 112c0-46 26-72 60-72h68c34 0 60 26 60 72Z", "wood"), R(34, 108, 188, 100, 12, "brown"), R(58, 42, 24, 166, 4, "gold"), R(174, 42, 24, 166, 4, "gold"), L("M34 110H222", 12), R(104, 92, 48, 54, 12, "gold"), C(128, 114, 9, INK, flat), L("M128 116V130", 9)],
	Ticket: [...rot(-14, [P("M26 76H230V108a20 20 0 0 0 0 40V180H26V148a20 20 0 0 0 0-40Z", "orange"), L("M170 84V172", 7, "#ffffffcc", { dash: "10 10" }), P(poly(5, 32, 15, 98, 130), "#fff6cf", flat)])],
	Egg: [P("M128 22c46 0 80 66 80 118s-34 92-80 92-80-40-80-92S82 22 128 22Z", "mint"), P("M50 122l26-22 26 22 26-22 26 22 26-22 26 22c4 22 2 32-2 44l-24-22-26 22-26-22-26 22-26-22-22 22c-6-18-6-28-2-44Z", "#ff6cc4", flat), C(100, 74, 10, "#ffffffcc", flat), C(150, 202, 11, "#ffffff88", flat), spark(160, 70, 14)],
	// ── combat & tools ─────────────────────────────────
	Sword: T("translate(128 128) scale(1.22) translate(-128 -122)", rot(45, sword("steel", "gold", "purple"))),
	Swords: [...T("translate(128 128) rotate(-45) scale(1.1) translate(-128 -122)", sword("cyan", "gold", "blue")), ...T("translate(128 128) rotate(45) scale(1.1) translate(-128 -122)", sword("steel", "orange", "red"))],
	Shield: [P("M128 22c30 20 58 26 88 26 4 92-24 150-88 186C64 198 36 140 40 48c30 0 58-6 88-26Z", "steel"), P("M128 54c20 12 38 18 58 20 0 62-18 98-58 124-40-26-58-62-58-124 20-2 38-8 58-20Z", "blue"), P(poly(4, 42, 16, 128, 126), "gold")],
	Bow: rot(-45, [L("M92 22L50 128 92 234", 8, "#ffffff", { out: 1 }), S("M92 22C186 58 186 198 92 234", 20, "wood"), R(34, 119, 166, 18, 5, "red"), P("M190 92L246 128 190 164Z", "steel"), P("M20 100H50L66 128 50 156H20L36 128Z", "cyan")]),
	Axe: rot(28, [R(116, 40, 26, 184, 10, "wood"), P("M136 40c44-18 76 0 84 14-10 30-10 54 0 82-12 10-44 26-84 6Z", "steel"), L("M196 64c-4 22-4 42 0 62", 8, "#fff"), R(108, 56, 42, 70, 8, "red")]),
	Pickaxe: rot(40, [R(115, 60, 26, 172, 10, "wood"), P("M22 116C48 42 208 42 234 116 190 82 66 82 22 116Z", "cyan"), R(104, 56, 48, 42, 9, "gold")]),
	Hammer: rot(35, [R(114, 92, 28, 140, 10, "wood"), R(52, 30, 152, 74, 16, "steel"), R(52, 30, 34, 74, 12, "red"), R(170, 30, 34, 74, 12, "red")]),
	Bomb: [S("M160 74c10-34 34-40 50-24", 13, "wood"), C(114, 150, 80, "dark"), ...rot(38, [R(134, 58, 44, 34, 7, "steel")], 156, 75), P(poly(8, 30, 13, 214, 46), "gold"), E(84, 116, 22, 14, "#ffffff77", { ...flat, t: "rotate(-40 84 116)" })],
	Target: [C(128, 128, 100, "red"), C(128, 128, 72, "white"), C(128, 128, 44, "red"), C(128, 128, 18, "gold"), ...rot(45, [R(120, 14, 16, 104, 5, "purple"), P("M128 0L156 24V50L128 34 100 50V24Z", "cyan")])],
	Wand: rot(40, [R(115, 92, 26, 140, 10, "purple"), R(115, 92, 26, 28, 6, "gold"), P(poly(5, 62, 28, 128, 66), "gold", { j: 1 })]).concat([spark(64, 60, 22, "#ff8fe0"), spark(210, 170, 20, "#7ff0ff")]),
	Potion: [R(98, 24, 60, 30, 9, "wood"), P("M104 52H152V96c42 18 60 48 60 78 0 40-36 58-84 58s-84-18-84-58c0-30 18-60 60-78Z", "white"), P("M58 158c24-14 44 12 72 0s46-10 68-2c12 48-24 62-70 62s-78-18-70-60Z", "pink"), C(100, 184, 11, "#ffffffaa", flat), C(146, 194, 8, "#ffffffaa", flat), C(128, 142, 9, "pink")],
	Bolt: [P("M150 18L48 142H112L92 238 208 104H140Z", "gold", { j: 1 }), P("M140 48L82 126H108Z", "#ffffff88", flat)],
	Flame: [P("M132 18c8 42 78 66 78 134 0 48-36 82-82 82s-82-34-82-80c0-36 22-56 34-84 10 12 16 22 18 34 22-20 36-48 34-86Z", "orange"), P("M130 108c6 26 40 40 40 74 0 26-18 44-42 44s-42-18-42-42c0-20 12-32 20-48 8 6 12 12 14 20 8-12 12-28 10-48Z", "gold"), E(128, 200, 18, 20, "#fff6c9", flat)],
	Skull: [P("M128 26c58 0 96 38 96 88 0 34-18 54-34 64v38c0 8-6 14-14 14H80c-8 0-14-6-14-14v-38c-16-10-34-30-34-64 0-50 38-88 96-88Z", "white"), E(88, 122, 25, 28, INK, flat), E(168, 122, 25, 28, INK, flat), C(94, 116, 8, "#ff5fbf", flat), C(174, 116, 8, "#ff5fbf", flat), P("M128 150L142 176H114Z", INK, flat), L("M104 200V228M128 200V228M152 200V228", 9)],
	// ── pets & nature ──────────────────────────────────
	Paw: [P("M128 116c34 0 66 38 66 68 0 24-18 36-36 34-12-1-20-6-30-6s-18 5-30 6c-18 2-36-10-36-34 0-30 32-68 66-68Z", "pink"), E(50, 122, 23, 30, "pink", { t: "rotate(-24 50 122)" }), E(98, 66, 24, 33, "pink", { t: "rotate(-8 98 66)" }), E(158, 66, 24, 33, "pink", { t: "rotate(8 158 66)" }), E(206, 122, 23, 30, "pink", { t: "rotate(24 206 122)" })],
	Fox: [P("M44 26L104 74H152L212 26 224 118c-10 60-52 96-96 114-44-18-86-54-96-114Z", "orange", { j: 1 }), P("M56 54L84 84 58 104ZM200 54L172 84 198 104Z", "#5a1f3d", flat), P("M34 124c30-6 58 14 70 44l24 14 24-14c12-30 40-50 70-44-10 54-50 88-94 106-44-18-84-52-94-106Z", "#fff", flat), P("M80 128l34 10-6 14c-14 2-24-8-28-24ZM176 128l-34 10 6 14c14 2 24-8 28-24Z", INK, flat), E(128, 188, 17, 12, INK, flat), P("M128 70L138 92 128 110 118 92Z", "#f5304f", flat)],
	Cat: [P("M42 34L98 62c20-6 40-6 60 0L214 34 224 132c0 54-42 90-96 90s-96-36-96-90Z", "purple", { j: 1 }), P("M58 60L82 74 60 96ZM198 60L174 74 196 96Z", "#ffb0e4", flat), ...eyes(86, 170, 132, 16), P("M116 158H140L128 172Z", "#ff8fd2", flat), L("M128 172c-2 14-22 14-26 4M128 172c2 14 22 14 26 4", 7), L("M26 150L58 154M30 180L60 170M230 150L198 154M226 180L196 170", 6, "#fff")],
	Dragon: [P("M72 98C36 82 34 48 48 22 60 50 84 60 104 66ZM184 98c36-16 38-50 24-76-12 28-36 38-56 44Z", "gold"), P("M128 52c54 0 82 34 82 78 0 24-10 34-14 52-6 30-32 50-68 50s-62-20-68-50c-4-18-14-28-14-52 0-44 28-78 82-78Z", "green"), P("M74 176c20-18 88-18 108 0 0 32-24 48-54 48s-54-16-54-48Z", "mint"), P("M80 116l38 16-10 18c-18 0-28-14-28-34ZM176 116l-38 16 10 18c18 0 28-14 28-34Z", "#fff36b", flat), P("M98 124l10 6-4 16ZM158 124l-10 6 4 16Z", INK, flat), E(108, 184, 7, 9, INK, flat), E(148, 184, 7, 9, INK, flat), P("M128 60L140 84 128 104 116 84Z", "#0f9158", flat)],
	Bunny: [E(92, 72, 24, 54, "white", { t: "rotate(-10 92 72)" }), E(164, 72, 24, 54, "white", { t: "rotate(10 164 72)" }), E(92, 74, 11, 36, "#ff9fd6", { ...flat, t: "rotate(-10 92 74)" }), E(164, 74, 11, 36, "#ff9fd6", { ...flat, t: "rotate(10 164 74)" }), E(128, 164, 84, 68, "white"), ...eyes(92, 164, 154, 13), P("M118 174H138L128 186Z", "#ff5fbf", flat), L("M128 186c-2 12-18 12-22 4M128 186c2 12 18 12 22 4", 7), E(70, 182, 13, 8, "#ffb0dc", flat), E(186, 182, 13, 8, "#ffb0dc", flat)],
	Bone: rot(-35, [P("M74 104H182c-10-34 38-46 44-14 28 6 22 44-2 38 24-6 30 32 2 38-6 32-54 20-44-14H74c10 34-38 46-44 14-28-6-22-44 2-38-24 6-30-32-2-38 6-32 54-20 44 14Z", "cream")]),
	Leaf: [P("M216 30C96 22 34 78 40 156c2 30 18 52 40 62 90 4 142-58 136-188Z", "green"), L("M178 72C120 108 78 156 52 232", 10), L("M120 122L118 84M94 152L142 154", 8)],
	Clover: clover("green", "#d9ffb8"),
	Tree: [R(106, 156, 44, 74, 8, "brown"), P("M128 20c36 0 58 24 58 50 26 6 42 26 42 50 0 34-28 56-60 56H88c-32 0-60-22-60-56 0-24 16-44 42-50 0-26 22-50 58-50Z", "green"), C(92, 104, 13, "#d9ffb888", flat), C(150, 74, 16, "#d9ffb888", flat), C(166, 134, 11, "#0f915888", flat)],
	Flower: [S("M128 150V228", 16, "green"), P("M128 214c10-32 38-38 58-34-4 26-26 40-58 34Z", "green"), ...[0, 72, 144, 216, 288].flatMap((a) => rot(a, [E(128, 50, 27, 34, "pink")], 128, 98)), C(128, 98, 28, "gold")],
	Mushroom: [P("M96 140h64c-4 30 0 50 12 72 4 10-4 18-14 18H98c-10 0-18-8-14-18 12-22 16-42 12-72Z", "cream"), P("M128 26c64 0 102 46 102 92 0 26-20 36-44 36H70c-24 0-44-10-44-36 0-46 38-92 102-92Z", "purple"), C(88, 84, 18, "#ffd9f6", flat), C(152, 66, 15, "#ffd9f6", flat), C(182, 118, 14, "#ffd9f6", flat), C(122, 124, 11, "#ffd9f6", flat)],
	Sun: [P(poly(12, 112, 78, 128, 128), "orange", { j: 1 }), C(128, 128, 64, "gold"), ...eyes(106, 150, 122, 9), L("M108 144c10 14 30 14 40 0", 8)],
	Moon: [P("M150 24C92 36 66 82 74 130s52 86 108 74c-24 24-60 32-94 20C42 208 20 160 34 112 48 60 98 24 150 24Z", "gold"), P(poly(5, 30, 13, 180, 82), "cyan", { j: 1 }), C(66, 148, 10, "#f08a0088", flat), C(98, 188, 8, "#f08a0088", flat)],
	Cloud: [P("M78 206c-32 0-54-22-54-50s22-46 46-48c4-38 32-62 66-62 32 0 56 20 64 48 24 2 38 24 38 50 0 36-24 62-56 62Z", "white"), P("M42 170c8 18 22 24 40 24h100c20 0 34-10 42-26-2 26-20 38-42 38H78c-20 0-34-14-36-36Z", "#b9c6ff", flat)],
	Snowflake: [...[0, 60, 120].flatMap((a) => rot(a, [S("M128 26V230M98 48L128 76 158 48M98 208L128 180 158 208", 17, "cyan")])), P(poly(6, 30, 26, 128, 128), "white")],
	Drop: [P("M128 20c40 56 76 90 76 134 0 44-34 78-76 78s-76-34-76-78c0-44 36-78 76-134Z", "blue"), L("M80 158c2 26 18 42 40 46", 13, "#ffffffbb")],
	Rainbow: [S("M34 188a94 94 0 0 1 188 0", 24, "red"), S("M58 188a70 70 0 0 1 140 0", 22, "gold", { inner: 1 }), S("M80 188a48 48 0 0 1 96 0", 20, "cyan", { inner: 1 }), P("M40 218c-32 0-32-38-6-42 8-22 42-18 46 4 24 2 22 38-2 38ZM178 218c-32 0-32-38-6-42 8-22 42-18 46 4 24 2 22 38-2 38Z", "white")],
	Planet: [C(128, 128, 72, "purple"), P("M66 106c30 14 84 4 116-24 10 8 14 20 16 32-40 32-98 38-140 26 0-12 2-24 8-34Z", "#ff8fe0aa", flat), P("M196 84c36-8 54 2 44 24-16 34-86 74-144 88-54 12-84 0-72-26 6-14 18-24 34-36-8 14-4 24 24 20 60-8 110-38 118-52 4-8 2-14-4-18Z", "gold"), spark(54, 50, 16), spark(212, 206, 13, "#7ff0ff")],
	// ── travel & world ─────────────────────────────────
	Rocket: rot(42, [P("M128 200c-22 0-32 10-32 14 10 2 22 20 32 32 10-12 22-30 32-32 0-4-10-14-32-14Z", "orange"), P("M88 130L52 172V212L96 192ZM168 130L204 172V212L160 192Z", "red"), P("M128 8c36 28 48 72 48 116 0 32-8 58-18 76H98c-10-18-18-44-18-76 0-44 12-88 48-116Z", "white"), P("M128 8c18 14 30 32 38 52H90c8-20 20-38 38-52Z", "red"), C(128, 104, 24, "cyan")]),
	Map: [P("M30 66L94 42 162 66 226 42V190L162 214 94 190 30 214Z", "cream", { j: 1 }), P("M94 42L162 66V214L94 190Z", "#e9b87a88", flat), L("M94 46V188M162 68V210", 6), L("M52 176C70 130 98 160 118 126", 9, "#3d7bff", { dash: "14 12" }), L("M178 92L206 120M206 92L178 120", 13, "#f5304f"), P("M112 96l18-26 18 26Z", "#3fd65b", flat)],
	Compass: [C(128, 128, 102, "gold"), C(128, 128, 76, "white"), ...rot(38, [P("M128 62L150 128H106Z", "red"), P("M128 194L150 128H106Z", "blue")]), C(128, 128, 11, "gold")],
	Pin: [P("M128 22c46 0 80 34 80 78 0 50-46 88-80 134-34-46-80-84-80-134 0-44 34-78 80-78Z", "red"), C(128, 100, 34, "white")],
	Flag: [R(48, 24, 22, 208, 9, "wood"), P("M70 40c40-22 78 22 142-4-20 36-20 58 0 94-64 26-102-18-142 4Z", "green"), P(poly(5, 28, 13, 132, 84), "#fff8d0", flat)],
	Home: [R(56, 110, 144, 114, 12, "cream"), P("M128 26L236 122 214 144 128 72 42 144 20 122Z", "red", { j: 1 }), P("M106 224V172c0-14 10-22 22-22s22 8 22 22v52Z", "purple"), C(138, 188, 5, "gold", flat)],
	Shop: [R(42, 104, 172, 116, 10, "cream"), R(62, 140, 50, 80, 8, "blue"), R(130, 140, 66, 46, 8, "cyan"), P("M50 36H206L232 96a26 26 0 0 1-52 4 26 26 0 0 1-52 0 26 26 0 0 1-52 0 26 26 0 0 1-52-4Z", "red"), P("M94 36H128V100a26 26 0 0 1-52 0ZM162 36H206L232 96a26 26 0 0 1-52 4Z", "#fff", flat), L("M50 36H206L232 96a26 26 0 0 1-52 4 26 26 0 0 1-52 0 26 26 0 0 1-52 0 26 26 0 0 1-52-4Z", 7)],
	Cart: [S("M26 50H58L86 158H196", 17, "steel"), P("M66 74H230L208 142H84Z", "orange"), L("M104 78L112 138M142 78V138M182 78L174 138", 7), C(102, 200, 21, "purple"), C(182, 200, 21, "purple")],
	Backpack: [S("M98 52c0-34 60-34 60 0", 15, "brown"), R(26, 122, 40, 76, 16, "blue"), R(190, 122, 40, 76, 16, "blue"), P("M52 108c0-40 32-64 76-64s76 24 76 64v92c0 16-10 26-26 26H78c-16 0-26-10-26-26Z", "purple"), R(78, 140, 100, 64, 16, "pink"), L("M78 164H178", 7), R(116, 154, 24, 24, 6, "gold"), L("M88 92H168", 10)],
	Shoe: [P("M44 70c26 18 48 16 66-4l74 62c30 8 46 22 48 48H38c-10-34-8-68 6-106Z", "cyan"), P("M34 170H236c2 22-6 34-24 34H52c-14 0-20-14-18-34Z", "white"), L("M126 88L106 108M146 106L126 126M166 122L148 142", 9, "#fff"), L("M6 96H30M0 126H26M8 154H26", 10, "#ffc928", { out: 1 })],
	Car: [P("M62 108L84 62c4-10 12-16 24-16h42c12 0 20 6 26 16l22 46Z", "cyan"), P("M30 128c0-16 12-24 30-24H198c18 0 30 8 30 24v56H30Z", "red"), R(42, 176, 40, 40, 10, "dark"), R(174, 176, 40, 40, 10, "dark"), R(24, 166, 208, 24, 10, "steel"), C(64, 140, 15, "gold"), C(192, 140, 15, "gold"), L("M106 142H150M106 156H150", 7)],
	// ── system & UI ────────────────────────────────────
	Settings: [P(gear(8, 108, 80), "steel", { j: 1 }), C(128, 128, 46, "purple"), C(128, 128, 21, INK, flat)],
	Search: [S("M170 170L216 216", 34, "wood"), C(108, 108, 82, "gold"), C(108, 108, 56, "cyan"), L("M76 102c4-18 16-28 32-30", 12, "#fff")],
	Lock: [S("M80 116V86a48 48 0 0 1 96 0V116", 25, "steel"), R(44, 106, 168, 122, 26, "gold"), C(128, 156, 17, INK, flat), L("M128 160V194", 15)],
	Unlock: [S("M80 116V74a48 48 0 0 1 94-14", 25, "steel"), R(44, 106, 168, 122, 26, "green"), C(128, 156, 17, INK, flat), L("M128 160V194", 15)],
	Key: rot(-45, [R(116, 112, 26, 122, 8, "gold"), R(136, 184, 40, 20, 5, "gold"), R(136, 212, 32, 20, 5, "gold"), P("M128 14c36 0 60 24 60 56s-24 56-60 56-60-24-60-56 24-56 60-56Z", "gold"), C(128, 66, 22, "purple")]),
	Bell: [C(128, 208, 24, "orange"), P("M128 30c42 0 66 32 66 74 0 38 10 54 28 72 6 12 0 22-12 22H46c-12 0-18-10-12-22 18-18 28-34 28-72 0-42 24-74 66-74Z", "gold"), C(128, 28, 14, "orange"), C(196, 58, 32, "red"), L("M196 44V72", 11, "#fff")],
	Mail: [R(26, 56, 204, 150, 22, "blue"), P("M36 66L128 146 220 66c-4-6-8-10-16-10H52c-8 0-12 4-16 10Z", "cyan"), L("M36 196L98 134M220 196L158 134", 8), C(208, 62, 26, "red")],
	Chat: [P("M60 40H196c22 0 36 14 36 36v72c0 22-14 36-36 36H126L78 226V184H60c-22 0-36-14-36-36V76c0-22 14-36 36-36Z", "mint"), C(82, 112, 13, INK, flat), C(128, 112, 13, INK, flat), C(174, 112, 13, INK, flat)],
	Megaphone: rot(-14, [R(70, 150, 40, 74, 12, "purple"), P("M84 78L206 28V200L84 156Z", "red"), R(30, 78, 64, 80, 20, "white"), E(206, 114, 20, 86, "gold")]),
	Music: [S(note, 22, "purple"), P("M96 66L196 44V82L96 104Z", "purple"), E(74, 192, 34, 27, "purple", { t: "rotate(-14 74 192)" }), E(174, 166, 34, 27, "purple", { t: "rotate(-14 174 166)" })],
	Sound: [R(26, 94, 58, 68, 12, "steel"), P("M70 98L138 40V216L70 158Z", "steel", { j: 1 }), S("M170 94c18 18 18 50 0 68M200 68c34 34 34 86 0 120", 17, "cyan")],
	Mute: [R(26, 94, 58, 68, 12, "steel"), P("M70 98L138 40V216L70 158Z", "steel", { j: 1 }), S("M172 102L222 154M222 102L172 154", 20, "red")],
	Calendar: [R(34, 46, 188, 178, 24, "white"), P("M58 46H198c14 0 24 10 24 24v36H34V70c0-14 10-24 24-24Z", "red"), S("M84 28V66M172 28V66", 15, "steel"), ...[0, 1, 2].flatMap((i) => [0, 1].map((j) => R(62 + i * 48, 126 + j * 42, 32, 28, 7, i === 1 && j === 0 ? "#f5304f" : "#aab4e4", flat)))],
	Clock: [C(76, 48, 26, "gold"), C(180, 48, 26, "gold"), S("M72 208L56 230M184 208L200 230", 16, "purple"), C(128, 134, 92, "purple"), C(128, 134, 68, "white"), L("M128 92V136L156 154", 13), C(128, 136, 9, "#f5304f", flat)],
	Hourglass: [P("M68 44H188c0 48-34 60-40 84 6 24 40 36 40 84H68c0-48 34-60 40-84-6-24-40-36-40-84Z", "cyan"), P("M88 78H168c-10 22-28 30-40 46-12-16-30-24-40-46ZM84 204c4-26 28-30 44-46 16 16 40 20 44 46Z", "#ffc928", flat), R(52, 24, 152, 30, 12, "wood"), R(52, 202, 152, 30, 12, "wood")],
	Trash: [P("M56 82H200L186 212c-2 12-8 18-20 18H90c-12 0-18-6-20-18Z", "steel"), L("M100 110L106 200M128 110V200M156 110L150 200", 10), S("M102 46c0-22 52-22 52 0", 14, "steel"), R(36, 46, 184, 38, 14, "red")],
	Pencil: rot(45, [R(100, 22, 56, 40, 14, "pink"), R(100, 48, 56, 20, 2, "steel"), P("M100 66H156V180L128 236 100 180Z", "gold"), P("M100 180H156L128 236Z", "cream"), P("M118 216H138L128 236Z", INK, flat), L("M128 70V176", 7, "#f08a00")]),
	Palette: [P("M128 32c62 0 106 38 106 88 0 40-30 58-60 54-22-2-32 8-26 26 6 20-8 28-24 26C66 222 22 182 22 126c0-52 44-94 106-94Z", "wood"), C(78, 122, 18, "red"), C(110, 78, 18, "gold"), C(160, 78, 18, "green"), C(194, 120, 18, "blue"), C(88, 174, 16, "purple")],
	Camera: [P("M84 70L98 40H158L172 70Z", "dark"), R(24, 66, 208, 146, 28, "dark"), R(24, 100, 208, 26, 2, "pink"), C(128, 142, 54, "steel"), C(128, 142, 36, "blue"), C(116, 130, 11, "#fff", flat), C(202, 88, 9, "#ffc928", flat)],
	Gamepad: [P("M76 72H180c40 0 58 62 56 106-2 34-34 38-52 12l-16-24H88l-16 24c-18 26-50 22-52-12-2-44 16-106 56-106Z", "purple"), S("M84 98V138M64 118H104", 15, "white", { inner: 1 }), C(172, 102, 12, "red"), C(196, 124, 12, "gold"), C(150, 126, 12, "green")],
	User: [P("M38 226c0-52 38-78 90-78s90 26 90 78Z", "blue"), C(128, 92, 62, "skin"), ...eyes(106, 150, 94, 8), L("M110 112c8 10 28 10 36 0", 7)],
	Friends: [P("M126 218c0-40 24-62 58-62s54 22 54 62Z", "green"), C(184, 112, 42, "skin"), P("M18 226c0-46 30-70 74-70s74 24 74 70Z", "pink"), C(92, 100, 54, "skin"), ...eyes(74, 110, 100, 7), L("M80 116c6 8 18 8 24 0", 6)],
	Smile: [C(128, 128, 102, "gold"), ...eyes(92, 164, 108, 14), P("M74 142H182c-4 34-26 52-54 52s-50-18-54-52Z", INK, flat), P("M98 176c16-12 44-12 60 0-8 12-18 18-30 18s-22-6-30-18Z", "#ff5f7e", flat)],
	Bulb: [R(98, 176, 60, 50, 14, "steel"), L("M100 196H156M102 210H154", 7), P("M128 22c46 0 76 32 76 72 0 40-34 52-38 86H90c-4-34-38-46-38-86 0-40 30-72 76-72Z", "gold"), L("M104 116L118 134 128 114 138 134 152 116M118 134V172M138 134V172", 7, "#d94a0b")],
	Link: rot(-45, [S("M112 84H72a44 44 0 0 0 0 88H112", 25, "cyan"), S("M144 84H184a44 44 0 0 1 0 88H144", 25, "blue"), S("M96 128H160", 25, "white")]),
	Save: [P("M50 30H178L226 78V206c0 12-8 20-20 20H50c-12 0-20-8-20-20V50c0-12 8-20 20-20Z", "purple"), R(76, 30, 92, 66, 6, "steel"), R(132, 42, 22, 42, 4, INK, flat), R(62, 126, 132, 100, 10, "white"), L("M84 158H172M84 190H150", 9, "#9a8fd0")],
	Refresh: [S("M206 104A84 84 0 0 0 58 82M50 152a84 84 0 0 0 148 22", 26, "cyan"), P("M34 30L104 92 28 108Z", "cyan", { j: 1 }), P("M222 226L152 164 228 148Z", "cyan", { j: 1 })],
	Check: [P("M34 134L68 98 106 136 190 42 226 76 108 208Z", "green", { j: 1 })],
	Close: [P("M68 32L128 92 188 32 224 68 164 128 224 188 188 224 128 164 68 224 32 188 92 128 32 68Z", "red", { j: 1 })],
	Plus: [P("M100 32H156V100H224V156H156V224H100V156H32V100H100Z", "green", { j: 1 })],
	Minus: [R(30, 98, 196, 60, 16, "red")],
	Info: [C(128, 128, 102, "blue"), C(128, 78, 17, "#fff", flat), L("M108 116H132V182M106 184H158", 21, "#fff")],
	Warning: [P("M128 26c10 0 16 6 22 16l82 146c10 20 0 36-20 36H44c-20 0-30-16-20-36L106 42c6-10 12-16 22-16Z", "gold"), L("M128 88V144", 23), C(128, 184, 14, INK, flat)],
	Question: [C(128, 128, 102, "purple"), L("M94 98c2-46 72-42 68 2-2 24-34 24-34 52", 23, "#fff"), C(128, 190, 14, "#fff", flat)],
	ArrowUp: [P("M128 28L226 130H168V222H88V130H30Z", "green", { j: 1 })],
	ArrowDown: [P("M128 228L30 126H88V34H168V126H226Z", "red", { j: 1 })],
	ArrowLeft: [P("M28 128L130 30V88H222V168H130V226Z", "cyan", { j: 1 })],
	ArrowRight: [P("M228 128L126 226V168H34V88H126V30Z", "cyan", { j: 1 })],
	Play: [P("M66 34c0-12 12-18 24-11L220 112c12 8 12 24 0 32L90 233c-12 7-24 1-24-11Z", "green")],
	Menu: [R(30, 42, 196, 42, 18, "white"), R(30, 107, 196, 42, 18, "white"), R(30, 172, 196, 42, 18, "white")],
	// ── boosts ─────────────────────────────────────────
	Luck: [...clover("gold", "#fff8d0"), spark(44, 128, 20, "#fff"), spark(214, 214, 18, "#7ff0ff"), spark(214, 40, 14, "#ff8fe0")],
	Double: [P("M128 18L232 78V178L128 238 24 178V78Z", "orange"), L("M60 106L104 156M104 106L60 156", 19, "#fff"), L("M132 112c0-32 54-30 54 2 0 20-54 26-54 46H190", 19, "#fff")],
	Speed: [P("M22 48L118 128 22 208Z", "cyan", { j: 1 }), P("M124 48L236 128 124 208Z", "blue", { j: 1 })],
	Magnet: rot(35, [P("M36 118a92 92 0 0 1 184 0V206H164V118a36 36 0 0 0-72 0V206H36Z", "red"), P("M36 168H92V206H36ZM164 168H220V206H164Z", "white")]),
	Vip: [P("M128 22L156 50 196 44 204 84 236 110 214 142 220 182 180 190 156 224 122 206 84 218 66 182 28 168 38 128 20 92 56 74 66 34 106 44Z", "purple", { j: 1 }), L("M62 100L82 156 102 100M122 100V156M146 156V102h20c22 0 22 32 0 32h-18", 15, "#ffe27a")],
	Trade: [P("M26 88L86 34V66H214V110H86V142Z", "green", { j: 1 }), P("M230 170L170 224V192H42V148H170V116Z", "pink", { j: 1 })],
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

const out = join(ROOT, "icons", "svg");
rmSync(out, { recursive: true, force: true });
mkdirSync(out, { recursive: true });
for (const [name, shapes] of Object.entries(ICONS)) writeFileSync(join(out, `${name}.svg`), render(shapes));
writeFileSync(join(ROOT, "icons", "names.json"), JSON.stringify(Object.keys(ICONS)));
console.log(`${Object.keys(ICONS).length} icons`);
