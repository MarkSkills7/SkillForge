--[[
	Things pets wear and hold: gold rings, chains, gems, shoulder armour, cloth and weapons.
	Every function adds triangles to `g`; `gl` is the same but for the glowing part of the pet.
]]

local G = require(script.Parent.PetGeo)

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local V = Vector3.new
local rad, cos, sin = math.rad, math.cos, math.sin
local tri, sheet, tuft, prism, blob = G.tri, G.sheet, G.tuft, G.prism, G.blob

local Gear = {}

-- A ring of short bars around `c`: r along u, r2 along v.
function Gear.hoop(g: any, c: Vector3, u: Vector3, v: Vector3, r: number, r2: number, thick: number, color: string, n: number?)
	local count = n or 10
	for i = 0, count - 1 do
		local a0, a1 = i * 2 * math.pi / count, (i + 1) * 2 * math.pi / count
		prism(g, c + u * cos(a0) * r + v * sin(a0) * r2, c + u * cos(a1) * r + v * sin(a1) * r2, thick, thick, 4, color)
	end
end

-- Gold links through a list of points.
function Gear.chain(g: any, points: { Vector3 }, thick: number)
	for i = 1, #points - 1 do
		local p, q = points[i], points[i + 1]
		local fat = i % 2 == 1
		prism(g, p:Lerp(q, -0.06), p:Lerp(q, 1.06), thick * (if fat then 1.2 else 0.7), thick * (if fat then 1.2 else 0.7), 5, if fat then "gold" else "goldDark")
	end
end

-- A chain that hangs around a neck or chest. `front` is how far the chest sticks out.
function Gear.necklace(g: any, gl: any, c: Vector3, width: number, back: number, front: number, sag: number, thick: number, gemSize: number?)
	local points = {}
	for i = 0, 18 do
		local a = i * math.pi / 9
		local f = math.max(0, -sin(a))
		points[i + 1] = c + V(cos(a) * width, -sag * f ^ 1.6, if sin(a) > 0 then sin(a) * back else sin(a) * front)
	end
	Gear.chain(g, points, thick)
	if gemSize then
		Gear.gem(g, gl, c + V(0, -sag - gemSize * 0.7, -front - 0.02), -Z, gemSize)
	end
end

-- A diamond-shaped gem in a gold frame, facing `out`.
function Gear.gem(g: any, gl: any, c: Vector3, out: Vector3, size: number)
	local dir = out.Unit
	prism(g, c - dir * size * 0.3, c + dir * size * 0.22, size * 1.3, size * 1.12, 4, "gold")
	prism(gl, c + dir * size * 0.2, c + dir * size * 0.55, size * 0.86, size * 0.34, 4, "glow")
end

-- A flat faceted blade: corners `points` around `c`, thickest in the middle.
function Gear.blade(g: any, c: Vector3, points: { Vector3 }, thick: number, color: string)
	for i, p in points do
		local q = points[i % #points + 1]
		tri(g, c + Z * thick, p, q, color, c)
		tri(g, c - Z * thick, p, q, color, c)
	end
end

-- A curved blade in the XY plane that gets thinner towards both ends, or only the second one.
function Gear.crescent(g: any, c: Vector3, radius: number, width: number, a0: number, a1: number, thick: number, color: string, oneEnd: boolean?)
	local n = 8
	local rows = {}
	for i = 0, n do
		local f = i / n
		local a = rad(a0 + (a1 - a0) * f)
		local k = if oneEnd then cos(f * math.pi / 2) ^ 0.7 else sin(f * math.pi) ^ 0.7
		k = math.max(k, 0.03)
		local d = V(cos(a), sin(a), 0)
		rows[i] = { c + d * radius, c + d * (radius - width * k), c + d * (radius - width * k * 0.45), thick * k }
	end
	for i = 0, n - 1 do
		local a, b = rows[i], rows[i + 1]
		local mid = (a[3] + b[3]) / 2
		for _, m in { 1, -1 } do
			local ra, rb = a[3] + Z * m * a[4], b[3] + Z * m * b[4]
			for e = 1, 2 do
				tri(g, a[e], b[e], rb, color, mid)
				tri(g, a[e], rb, ra, color, mid)
			end
		end
	end
end

-- Three layers of rounded plates with gold edges and something on top.
function Gear.pauldron(g: any, gl: any, c: Vector3, m: number, size: number, top: string?)
	for k = 2, 0, -1 do
		local at = c + V(m * k * 0.15, -k * 0.27, 0) * size
		blob(g, at - Y * 0.09 * size, (0.66 + k * 0.05) * size, 0.27 * size, (0.74 + k * 0.05) * size, 8, "gold")
		blob(g, at + Y * 0.03 * size, (0.6 + k * 0.05) * size, 0.32 * size, (0.67 + k * 0.05) * size, 8, if k == 1 then "accent2" else "accent")
	end
	local function p(x: number, y: number, z: number): Vector3
		return c + V(m * x, y, z) * size
	end
	if top == "crystal" then
		for i, e in { { 0.1, 0.05, 0.95, 0.15 }, { 0.32, -0.32, 0.65, 0.4 }, { 0.28, 0.38, 0.72, 0.36 }, { -0.16, 0.2, 0.5, -0.1 } } do
			local base = p(e[1], 0.2, e[2])
			local tip = base + V(m * e[4], 1, e[2] * 0.8).Unit * e[3] * size
			prism(gl, base, base:Lerp(tip, 0.7), 0.15 * size, 0.13 * size, 5, "glow")
			prism(gl, base:Lerp(tip, 0.7), tip, 0.13 * size, 0.01, 5, if i % 2 == 0 then "glow" else "white")
		end
	elseif top == "coral" then
		for _, z in { -0.34, 0, 0.34 } do
			local a, b = p(0.08, 0.2, z), p(0.2, 0.66, z * 1.3)
			prism(g, a, b, 0.12 * size, 0.1 * size, 5, "deco")
			for _, t in { V(m * 0.3, 0.42, z * 0.6), V(-m * 0.22, 0.38, z), V(m * 0.05, 0.5, -0.2) } do
				prism(g, b, b + t * size, 0.09 * size, 0.045 * size, 5, "deco")
				blob(g, b + t * size, 0.08 * size, 0.08 * size, 0.08 * size, 5, "deco")
			end
		end
	elseif top == "flame" then
		for i, z in { -0.36, 0, 0.36, 0.14, -0.16 } do
			tuft(if i > 3 then gl else g, p(0.1, 0.16, z), V(m * 0.4, 1, 0.5), Z, 0.2 * size, 0.16 * size, (if i == 2 then 1.15 else 0.8) * size, if i > 3 then "glow" else "deco")
		end
	elseif top == "feather" then
		for i = 0, 6 do
			local a = rad(-50 + i * 24)
			tuft(g, p(0.2, 0.1, sin(a) * 0.4), V(m * 0.9, 0.42 - math.abs(i - 3) * 0.1, sin(a) + 0.4), Y, 0.17 * size, 0.07 * size, (1.15 - math.abs(i - 3) * 0.1) * size, if i % 2 == 0 then "deco" else "accent")
		end
	else
		for _, z in { -0.36, 0, 0.36 } do
			tuft(g, p(0.14, 0.2, z), V(m * 0.45, 1, z * 0.5), Z, 0.13 * size, 0.13 * size, (if z == 0 then 0.85 else 0.6) * size, "gold")
		end
	end
end

-- Hanging cloth with gold edges and a ragged end. Its top middle is the origin; it faces -Z.
function Gear.cloth(g: any, width: number, len: number, o: any)
	local cols, rows = o.cols or 4, 4
	local function at(i: number, j: number): Vector3
		local r, x = j / rows, i / cols - 0.5
		local rag = if j == rows then (if i % 2 == 1 then 0.16 else -0.04) * len * (o.rag or 1) else 0
		return V(x * width * (1 + ((o.taper or 1) - 1) * r), -len * r - rag, (o.bow or 0) * sin(r * 2.2) + (o.wrap or 0) * x * x * 4)
	end
	for i = 0, cols - 1 do
		for j = 0, rows - 1 do
			local a, b, c, d = at(i, j), at(i + 1, j), at(i, j + 1), at(i + 1, j + 1)
			local color = if i % 2 == 0 then (o.color or "accent") else (o.color2 or o.color or "accent") -- folds
			sheet(g, a, b, d, color)
			sheet(g, a, d, c, color)
		end
	end
	if o.trim ~= false then
		for j = 0, rows - 1 do
			for _, i in { 0, cols } do
				prism(g, at(i, j), at(i, j + 1), 0.045, 0.045, 4, "gold")
			end
		end
		for i = 0, cols - 1 do
			prism(g, at(i, rows), at(i + 1, rows), 0.04, 0.04, 4, "gold")
		end
	end
end

-- A flat gold sign on the front of a cloth or a shield.
function Gear.emblem(g: any, kind: string, c: Vector3, size: number)
	local function p(x: number, y: number): Vector3
		return c + V(x, y, 0) * size
	end
	local function bar(a: Vector3, b: Vector3, r: number)
		prism(g, a, b, r * size, r * size, 4, "gold")
	end
	local function spike(a: Vector3, dir: Vector3, len: number)
		tuft(g, a, dir, X, 0.12 * size, 0.07 * size, len * size, "gold")
	end
	if kind == "trident" then
		bar(p(0, -0.95), p(0, 0.3), 0.08)
		bar(p(-0.42, 0.18), p(0.42, 0.18), 0.08)
		spike(p(0, 0.3), Y, 0.75)
		spike(p(-0.42, 0.2), Y, 0.6)
		spike(p(0.42, 0.2), Y, 0.6)
	elseif kind == "sun" then
		prism(g, c + Z * 0.02, c - Z * 0.07, 0.34 * size, 0.28 * size, 8, "gold")
		for i = 0, 7 do
			local a = i * math.pi / 4
			spike(p(cos(a) * 0.42, sin(a) * 0.42), V(cos(a), sin(a), 0.001), 0.42)
		end
	elseif kind == "moon" then
		Gear.crescent(g, c, 0.62 * size, 0.42 * size, 60, 300, 0.07, "gold")
		blob(g, p(0.22, 0), 0.13 * size, 0.13 * size, 0.1 * size, 5, "gold")
	elseif kind == "flame" then
		spike(p(0, -0.35), Y, 1.15)
		spike(p(-0.28, -0.35), V(-0.3, 1, 0), 0.8)
		spike(p(0.28, -0.35), V(0.3, 1, 0), 0.8)
	else -- fangs
		bar(p(-0.5, 0.4), p(0.5, 0.4), 0.09)
		spike(p(-0.34, 0.36), V(0.12, -1, 0), 0.95)
		spike(p(0.34, 0.36), V(-0.12, -1, 0), 0.95)
		spike(p(0, 0.36), -Y, 0.55)
	end
end

Gear.Weapons = { "trident", "hammer", "axe", "scythe", "staff", "sword" }

-- Weapons stand upright with the grip at the origin and their flat side towards -Z.
function Gear.weapon(kind: string, g: any, gl: any, s: number)
	local function p(x: number, y: number, z: number?): Vector3
		return V(x, y, z or 0) * s
	end
	local function shaft(y0: number, y1: number)
		prism(g, p(0, y0), p(0, y1), 0.1 * s, 0.1 * s, 6, "dark")
		for _, y in { y0, -0.42, 0.42, y1 } do
			prism(g, p(0, y - 0.07), p(0, y + 0.07), 0.17 * s, 0.17 * s, 6, "gold")
		end
		tuft(g, p(0, y0), -Y, X, 0.13 * s, 0.13 * s, 0.45 * s, "gold")
	end
	local function boss(y: number, r: number)
		blob(g, p(0, y), r * s, r * s, r * s, 6, "gold")
		for _, m in { 1, -1 } do
			prism(gl, p(0, y, -m * r * 0.8), p(0, y, -m * (r + 0.12)), r * 0.62 * s, r * 0.25 * s, 4, "glow")
		end
	end
	if kind == "trident" then
		shaft(-1.35, 2.5)
		boss(2.7, 0.3)
		tuft(gl, p(0, 3.1), Y, X, 0.22 * s, 0.11 * s, 1.75 * s, "glow")
		for _, m in { 1, -1 } do
			prism(g, p(0, 2.72), p(m * 0.62, 2.86), 0.14 * s, 0.12 * s, 6, "gold")
			prism(g, p(m * 0.62, 2.8), p(m * 0.76, 3.25), 0.13 * s, 0.1 * s, 6, "gold")
			tuft(gl, p(m * 0.76, 3.25), V(m * 0.06, 1, 0), X, 0.18 * s, 0.1 * s, 1.25 * s, "glow")
			tuft(gl, p(m * 0.84, 3.7), V(m * 0.75, -0.75, 0), Z, 0.06 * s, 0.12 * s, 0.5 * s, "glow")
			tuft(g, p(m * 0.55, 2.8), V(m * 0.7, -0.7, 0), Z, 0.08 * s, 0.13 * s, 0.6 * s, "gold")
		end
	elseif kind == "hammer" then
		shaft(-1.1, 2.0)
		prism(g, p(-1.05, 2.5), p(1.05, 2.5), 0.6 * s, 0.6 * s, 8, "steel")
		prism(gl, p(-0.2, 2.5), p(0.2, 2.5), 0.64 * s, 0.64 * s, 8, "glow")
		for _, m in { 1, -1 } do
			for _, x in { 0.3, 1.0 } do
				prism(g, p(m * (x - 0.09), 2.5), p(m * (x + 0.09), 2.5), 0.72 * s, 0.72 * s, 8, "gold")
			end
			prism(g, p(m * 1.08, 2.5), p(m * 1.4, 2.5), 0.52 * s, 0.2 * s, 8, "goldDark")
			for i = 0, 2 do
				local a = rad(90 + i * 120)
				tuft(gl, p(m * 0.65, 2.5) + V(0, sin(a), cos(a)) * 0.52 * s, V(0, sin(a), cos(a)), X, 0.14 * s, 0.1 * s, 0.3 * s, "glow")
			end
		end
		tuft(g, p(0, 3.05), Y, X, 0.2 * s, 0.2 * s, 0.7 * s, "gold")
	elseif kind == "axe" then
		shaft(-1.15, 3.1)
		for _, m in { 1, -1 } do
			Gear.blade(g, p(m * 0.7, 2.45), { p(m * 0.08, 2.05), p(m * 0.5, 1.9), p(m * 1.12, 1.42), p(m * 1.42, 2.0), p(m * 1.5, 2.45), p(m * 1.42, 2.9), p(m * 1.12, 3.48), p(m * 0.5, 3.0), p(m * 0.08, 2.85) }, 0.15 * s, "steel")
			Gear.crescent(gl, p(m * 0.1, 2.45), 1.58 * s, 0.2 * s, if m == 1 then -42 else 138, if m == 1 then 42 else 222, 0.1 * s, "glow")
			prism(g, p(m * 0.1, 2.45), p(m * 0.45, 2.45), 0.3 * s, 0.2 * s, 6, "gold")
		end
		boss(2.45, 0.32)
		tuft(g, p(0, 3.2), Y, X, 0.14 * s, 0.14 * s, 0.7 * s, "gold")
	elseif kind == "scythe" then
		shaft(-1.2, 3.0)
		Gear.crescent(g, p(-0.15, 1.35), 2.05 * s, 0.72 * s, 96, 2, 0.13 * s, "steel", true)
		Gear.crescent(gl, p(-0.15, 1.35), 2.14 * s, 0.2 * s, 90, 0, 0.09 * s, "glow", true)
		boss(3.0, 0.32)
		tuft(g, p(-0.1, 3.05), V(-1, 0.5, 0), Z, 0.1 * s, 0.2 * s, 0.95 * s, "gold")
		tuft(g, p(0, 3.2), Y, X, 0.12 * s, 0.12 * s, 0.6 * s, "gold")
	elseif kind == "staff" then
		shaft(-1.45, 2.3)
		Gear.hoop(g, p(0, 3.2), X, Y, 0.66 * s, 0.66 * s, 0.13 * s, "gold", 12)
		blob(gl, p(0, 3.2), 0.4 * s, 0.4 * s, 0.4 * s, 8, "glow")
		for i = 0, 7 do
			local a = i * math.pi / 4 + math.pi / 8
			local d = V(cos(a), sin(a), 0)
			tuft(g, p(0, 3.2) + d * 0.74 * s, d, Z, 0.08 * s, 0.13 * s, (if i % 2 == 0 then 0.62 else 0.42) * s, if i % 2 == 0 then "gold" else "goldDark")
		end
		for _, m in { 1, -1 } do
			for k = 0, 2 do
				tuft(g, p(m * 0.1, 2.35 - k * 0.12), V(m, 0.45 - k * 0.4, 0), Z, 0.05 * s, 0.13 * s, (1.0 - k * 0.2) * s, if k == 1 then "accent2" else "accent")
			end
		end
	else -- sword
		shaft(-1.0, 0.45)
		Gear.blade(g, p(0, 2.3), { p(-0.3, 0.7), p(-0.44, 1.2), p(-0.3, 1.55), p(-0.4, 3.3), p(0, 4.5), p(0.4, 3.3), p(0.3, 1.55), p(0.44, 1.2), p(0.3, 0.7) }, 0.14 * s, "steel")
		Gear.blade(gl, p(0, 2.2), { p(-0.1, 0.8), p(-0.12, 3.1), p(0, 3.9), p(0.12, 3.1), p(0.1, 0.8) }, 0.17 * s, "glow")
		for _, m in { 1, -1 } do
			prism(g, p(0, 0.6), p(m * 0.75, 0.72), 0.17 * s, 0.12 * s, 6, "gold")
			tuft(g, p(m * 0.72, 0.72), V(m * 0.5, 0.8, 0), Z, 0.1 * s, 0.14 * s, 0.5 * s, "gold")
		end
		boss(0.62, 0.28)
	end
end

return Gear
