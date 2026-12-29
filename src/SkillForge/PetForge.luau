--[[
	PetForge - builds low-poly pets from a table of numbers and colours.

		local PetForge = require(path.PetForge)
		local pet = PetForge.build("Kitsune")                       -- a preset
		local pet = PetForge.build("Kitsune", { variant = "Golden" })
		local pet = PetForge.build({ base = "Kitsune", tail = { count = 5 } })  -- your own

	The result is an anchored Model. Each MeshPart belongs to a joint, and PetAnimator
	moves those joints. The meshes are made with EditableMesh, so nothing is uploaded.
	Pets face -Z (Roblox forward) and stand on Y = 0 of the model's pivot.
]]

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local Species = require(script.Parent.PetSpecies)

local PetForge = {}

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local V = Vector3.new
local rad, cos, sin = math.rad, math.cos, math.sin

-- ───────────────────────── geometry ─────────────────────────

type Tri = { any }
type Geo = { tris: { Tri } }

local function geo(): Geo
	return { tris = {} }
end

-- `inside` is any point behind the triangle; it decides which way the face points.
local function tri(g: Geo, a: Vector3, b: Vector3, c: Vector3, color: string, inside: Vector3)
	local n = (b - a):Cross(c - a)
	if n.Magnitude < 1e-5 then
		return
	end
	if n:Dot((a + b + c) / 3 - inside) < 0 then
		b, c = c, b
	end
	table.insert(g.tris, { a, b, c, color })
end

local function sheet(g: Geo, a: Vector3, b: Vector3, c: Vector3, color: string)
	local n = (b - a):Cross(c - a)
	if n.Magnitude < 1e-5 then
		return
	end
	n = n.Unit * 0.02
	tri(g, a + n, b + n, c + n, color, a - n)
	tri(g, a - n, b - n, c - n, color, a + n)
end

-- A tube through rings { pos, rx, ry }. The path must stay in a plane that contains no X
-- movement; rotate the finished joint for anything else.
-- color(segment, side, half) picks the colour, half is 1 (near ring i) or 2 (near ring i+1).
local function tube(g: Geo, rings: { any }, n: number, color: any, phase: number?)
	local ph = phase or math.pi / n
	local pts = {}
	for i, r in rings do
		local prev, nxt = rings[math.max(1, i - 1)][1], rings[math.min(#rings, i + 1)][1]
		local up = X:Cross((nxt - prev).Unit)
		pts[i] = {}
		for s = 0, n - 1 do
			local a = ph + s * 2 * math.pi / n
			pts[i][s] = r[1] + X * cos(a) * r[2] + up * sin(a) * r[3]
		end
	end
	local pick = if type(color) == "function" then color else function() return color end
	for i = 1, #rings - 1 do
		local mid = (rings[i][1] + rings[i + 1][1]) / 2
		for s = 0, n - 1 do
			local s1 = (s + 1) % n
			local p0, p1, q0, q1 = pts[i][s], pts[i][s1], pts[i + 1][s], pts[i + 1][s1]
			if s % 2 == 0 then
				tri(g, p0, p1, q1, pick(i, s, 1), mid)
				tri(g, p0, q1, q0, pick(i, s, 2), mid)
			else
				tri(g, p0, p1, q0, pick(i, s, 1), mid)
				tri(g, p1, q1, q0, pick(i, s, 2), mid)
			end
		end
	end
	for _, e in { { 1, 2 }, { #rings, #rings - 1 } } do
		local c, inner = rings[e[1]][1], rings[e[2]][1]
		for s = 0, n - 1 do
			tri(g, c, pts[e[1]][s], pts[e[1]][(s + 1) % n], pick(if e[1] == 1 then 1 else #rings - 1, s, if e[1] == 1 then 1 else 2), inner)
		end
	end
	-- maps (ring position, angle in degrees) to a point on the surface
	return function(u: number, deg: number, lift: number): (Vector3, Vector3)
		u = math.clamp(u, 1, #rings)
		local i = math.min(#rings - 1, math.floor(u))
		local f = u - i
		local sf = ((rad(deg) - ph) / (2 * math.pi / n)) % n
		local s = math.floor(sf)
		local t, s1 = sf - s, (s + 1) % n
		s %= n
		local p = pts[i][s]:Lerp(pts[i][s1], t):Lerp(pts[i + 1][s]:Lerp(pts[i + 1][s1], t), f)
		local axis = rings[i][1]:Lerp(rings[i + 1][1], f)
		return p + (p - axis).Unit * lift, axis
	end
end

-- Paints a polygon of { ring position, angle } points onto a tube.
local function patch(g: Geo, surface: any, poly: { any }, color: string, lift: number?)
	local h = lift or 0.045
	local cu, ca = 0, 0
	for _, p in poly do
		cu += p[1] / #poly
		ca += p[2] / #poly
	end
	local center, axis = surface(cu, ca, h)
	local STEPS = 4
	for i, p in poly do
		local q = poly[i % #poly + 1]
		local last = surface(p[1], p[2], h)
		for k = 1, STEPS do
			local f = k / STEPS
			local now = surface(p[1] + (q[1] - p[1]) * f, p[2] + (q[2] - p[2]) * f, h)
			local midA, midB = surface((cu + p[1] + (q[1] - p[1]) * (f - 1 / STEPS)) / 2, (ca + p[2] + (q[2] - p[2]) * (f - 1 / STEPS)) / 2, h), surface((cu + p[1] + (q[1] - p[1]) * f) / 2, (ca + p[2] + (q[2] - p[2]) * f) / 2, h)
			tri(g, center, midA, midB, color, axis)
			tri(g, midA, last, now, color, axis)
			tri(g, midA, now, midB, color, axis)
			last = now
		end
	end
end

local function mirror(poly: { any }): { any }
	local out = {}
	for i, p in poly do
		out[i] = { p[1], 180 - p[2] }
	end
	return out
end

-- A leaf-shaped tuft: fur, feathers, claws, spines.
local function tuft(g: Geo, base: Vector3, dir: Vector3, side: Vector3, w: number, th: number, len: number, top: string, under: string?)
	dir = dir.Unit
	side = (side - dir * side:Dot(dir)).Unit
	local up = side:Cross(dir)
	local root, mid, tip = base - dir * len * 0.12, base + dir * len * 0.34, base + dir * len
	local l, r, u, d = mid - side * w, mid + side * w, mid + up * th, mid - up * th
	local low = under or top
	for _, e in { root, tip } do
		tri(g, e, l, u, top, mid)
		tri(g, e, u, r, top, mid)
		tri(g, e, r, d, low, mid)
		tri(g, e, d, l, low, mid)
	end
end

local function prism(g: Geo, a: Vector3, b: Vector3, ra: number, rb: number, n: number, color: string)
	local dir = (b - a).Unit
	local s = dir:Cross(if math.abs(dir.Y) > 0.9 then X else Y).Unit
	local t = s:Cross(dir)
	local mid = (a + b) / 2
	for i = 0, n - 1 do
		local a0, a1 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
		local d0, d1 = s * cos(a0) + t * sin(a0), s * cos(a1) + t * sin(a1)
		tri(g, a + d0 * ra, a + d1 * ra, b + d1 * rb, color, mid)
		tri(g, a + d0 * ra, b + d1 * rb, b + d0 * rb, color, mid)
		tri(g, a, a + d0 * ra, a + d1 * ra, color, mid)
		tri(g, b, b + d0 * rb, b + d1 * rb, color, mid)
	end
end

local function blob(g: Geo, c: Vector3, rx: number, ry: number, rz: number, n: number, color: any)
	tube(g, {
		{ c + Z * rz, rx * 0.12, ry * 0.12 },
		{ c + Z * rz * 0.72, rx * 0.7, ry * 0.7 },
		{ c, rx, ry },
		{ c - Z * rz * 0.72, rx * 0.7, ry * 0.7 },
		{ c - Z * rz, rx * 0.12, ry * 0.12 },
	}, n, color)
end

-- ───────────────────────── creature ─────────────────────────

local function assemble(c: any)
	local parts: { any }, joints: { any } = {}, {}

	local function joint(name: string, parent: string?, rest: CFrame)
		table.insert(joints, { name = name, parent = parent, rest = rest })
	end
	local function part(name: string, jointName: string, g: Geo, neon: boolean?, share: string?)
		if #g.tris > 0 then
			table.insert(parts, { name = name, joint = jointName, geo = g, neon = neon, share = share })
		end
	end

	local L, W, H = c.body.len, c.body.width, c.body.height
	local chest, waist = c.body.chest or 1.08, c.body.waist or 0.86
	local legLen = c.legs.len
	local axisY = legLen + H * 0.4

	joint("Body", nil, CFrame.new(0, axisY, 0))

	-- body ------------------------------------------------------
	local body, glow = geo(), geo()
	local bodyRings = {
		{ V(0, 0.12 * H, 0.56 * L), 0.12 * W, 0.12 * H },
		{ V(0, 0.08 * H, 0.47 * L), 0.7 * W, 0.68 * H },
		{ V(0, 0.05 * H, 0.27 * L), 0.94 * W, 0.94 * H },
		{ V(0, 0, 0), 0.84 * W * waist, 0.84 * H * waist },
		{ V(0, 0.03 * H, -0.25 * L), W * chest, 1.02 * H * chest },
		{ V(0, 0.16 * H, -0.42 * L), 0.86 * W * chest, 0.86 * H * chest },
		{ V(0, 0.42 * H, -0.54 * L), 0.5 * W, 0.5 * H },
	}
	local skin = tube(body, bodyRings, 10, function(_, s)
		-- sides 6-8 of 10 face the ground
		return if s >= 6 and s <= 8 then "belly" elseif s == 2 and c.backStripe then "accent" else "main"
	end)
	for _, m in c.bodyMarks or {} do
		patch(if m.glow then glow else body, skin, m.points, m.color or "accent")
		patch(if m.glow then glow else body, skin, mirror(m.points), m.color or "accent")
	end
	if c.spines then
		for i = 0, c.spines.count - 1 do
			local f = i / math.max(1, c.spines.count - 1)
			local p = skin(1.9 + f * 4.4, 90, -0.05)
			local size = c.spines.size * (0.65 + 0.6 * sin(f * math.pi))
			tuft(body, p, V(0, 0.9, 0.55), X, size * 0.2, size * 0.42, size, c.spines.color or "accent")
		end
	end
	if c.saddleGlow then
		for i = 1, c.saddleGlow do
			local p = skin(2 + i * 0.62, 90 + (if i % 2 == 0 then 34 else -34), 0.02)
			blob(glow, p, 0.09, 0.09, 0.09, 5, "glow")
		end
	end

	-- neck and head ----------------------------------------------
	local hs = c.head.size
	local neckUp, neckFwd = c.neck.up, c.neck.fwd
	joint("Head", "Body", CFrame.new(0, 0.36 * H, -0.44 * L))
	local head, eyes = geo(), geo()
	local hc = V(0, neckUp, -neckFwd)
	tube(head, {
		{ V(0, -0.2 * H, 0.22 * L * 0.5), 0.62 * W, 0.62 * H },
		{ hc * 0.45, 0.56 * W * (c.neck.thick or 1), 0.56 * W * (c.neck.thick or 1) },
		{ hc + V(0, 0, 0.1 * hs), 0.44 * hs, 0.44 * hs },
	}, 8, "main")

	local sn, sw, jaw = c.head.snout, c.head.snoutWidth or 1, c.head.round or 1
	local function hp(y: number, z: number): Vector3
		return hc + V(0, y, z) * hs
	end
	local headRings = {
		{ hp(0.02, 0.56), 0.26 * hs, 0.26 * hs },
		{ hp(0.05, 0.36), 0.62 * hs * jaw, 0.56 * hs * jaw },
		{ hp(0.06, -0.04), 0.76 * hs * jaw, 0.68 * hs * jaw },
		{ hp(0, -0.44), 0.62 * hs * jaw, 0.52 * hs * jaw },
		{ hp(-0.13, -0.74), 0.36 * hs * sw, 0.3 * hs * sw },
		{ hp(-0.2, -0.78 - 0.46 * sn), 0.23 * hs * sw, 0.19 * hs * sw },
		{ hp(-0.17, -0.84 - 0.52 * sn), 0.11 * hs * sw, 0.1 * hs * sw },
	}
	local face = tube(head, headRings, 8, function(i, s)
		if i == 6 and not c.beak and not c.head.nose then
			return "dark"
		elseif c.beak and i >= 5 then
			return "gold"
		elseif s >= 4 and s <= 6 and i >= 3 then
			return "belly"
		end
		return "main"
	end)
	if c.head.nose then
		-- small separate nose for round faces and dragons
		blob(head, hp(-0.1, -0.84 - 0.5 * sn), 0.12 * hs, 0.085 * hs, 0.08 * hs, 6, c.head.nose)
	end
	for _, m in c.faceMarks or {} do
		patch(if m.glow then eyes else head, face, m.points, m.color or "accent")
		if not m.center then
			patch(if m.glow then eyes else head, face, mirror(m.points), m.color or "accent")
		end
	end

	if c.eyes == "cute" then
		local iris = { { 3.38, 30 }, { 3.55, 14 }, { 3.95, 8 }, { 4.28, 16 }, { 4.36, 32 }, { 4.1, 46 }, { 3.68, 46 } }
		local shine = { { 3.95, 32 }, { 4.12, 28 }, { 4.18, 38 }, { 4.0, 42 } }
		for _, f in { function(p) return p end, mirror } do
			patch(head, face, f(iris), "dark", 0.035 * hs)
			patch(eyes, face, f(shine), "white", 0.06 * hs)
		end
	else
		local rim = { { 3.3, 54 }, { 3.55, 16 }, { 4.72, 26 }, { 4.6, 48 } }
		local iris = { { 3.52, 45 }, { 3.7, 23 }, { 4.55, 31 }, { 4.4, 42 } }
		local pupil = { { 3.98, 42 }, { 4.0, 27 }, { 4.16, 28 }, { 4.14, 41 } }
		for _, f in { function(p) return p end, mirror } do
			patch(head, face, f(rim), c.eyeRim or "dark", 0.025 * hs)
			patch(eyes, face, f(iris), "glow", 0.05 * hs)
			patch(head, face, f(pupil), "dark", 0.075 * hs)
		end
	end

	-- ears ---------------------------------------------------------
	local ear = c.ears
	if ear and ear.style == "point" then
		for _, m in { 1, -1 } do
			local e = ear.size * hs
			local base = hc + V(m * 0.4, 0.46, 0.08) * hs
			local tip = base + V(m * (ear.splay or 0.2), 1, 0.12) * e
			local out, inn = base + V(m * 0.36 * e, -0.14 * e, 0.02 * e), base + V(-m * 0.3 * e, 0.04 * e, 0)
			local back, front = base + V(0, -0.02 * e, 0.42 * e), base + V(0, 0, -0.16 * e)
			local core = base + V(0, 0.2 * e, 0.06 * e)
			tri(head, out, tip, front, "main", core)
			tri(head, inn, tip, front, "main", core)
			tri(head, out, tip, back, "main", core)
			tri(head, inn, tip, back, "main", core)
			-- coloured tip on the back, inner ear on the front
			local lift = V(0, 0, -0.03 * e)
			local mid = (out + inn) / 2 + V(0, 0.08 * e, -0.1 * e)
			local top = base:Lerp(tip, 0.82)
			tri(head, out:Lerp(mid, 0.3) + lift, top + lift, mid + lift * 2, "inner", core)
			tri(head, inn:Lerp(mid, 0.3) + lift, top + lift, mid + lift * 2, "inner", core)
		end
	elseif ear and (ear.style == "long" or ear.style == "floppy") then
		for _, m in { 1, -1 } do
			local g = geo()
			local e = ear.size * hs
			local wide = ear.width or 0.24
			local s = tube(g, {
				{ V(0, -0.1, 0) * e, wide * 0.5 * e, 0.1 * e },
				{ V(0, 0.35, 0.02) * e, wide * e, 0.12 * e },
				{ V(0, 0.8, 0.08) * e, wide * 0.92 * e, 0.1 * e },
				{ V(0, 1.12, 0.18) * e, wide * 0.2 * e, 0.04 * e },
			}, 6, "main", 0)
			patch(g, s, { { 1.7, 62 }, { 1.7, 118 }, { 3.2, 114 }, { 3.6, 90 }, { 3.2, 66 } }, "inner", 0.02 * e)
			-- the front of an upright tube is the side facing -Z
			local cf = CFrame.new(hc + V(m * 0.34, 0.5, 0.1) * hs) * CFrame.Angles(0, 0, -m * rad(if ear.style == "floppy" then 128 else 12)) * CFrame.Angles(if ear.style == "floppy" then 0 else rad(6), 0, 0)
			local name = if m == 1 then "EarR" else "EarL"
			joint(name, "Head", cf)
			part(name, name, g, false, "Ear")
		end
	end

	-- horns ----------------------------------------------------------
	local horn = c.horns
	if horn and horn.style == "dragon" then
		for _, m in { 1, -1 } do
			local e = horn.size * hs
			local p0 = hc + V(m * 0.34, 0.5, 0.12) * hs
			local p1, p2, p3 = p0 + V(m * 0.22, 0.42, 0.3) * e, p0 + V(m * 0.36, 0.66, 0.78) * e, p0 + V(m * 0.3, 1.06, 1.1) * e
			prism(head, p0, p1, 0.19 * e, 0.16 * e, 6, "gold")
			prism(head, p1, p2, 0.16 * e, 0.1 * e, 6, "gold")
			prism(head, p2, p3, 0.1 * e, 0.01, 6, "gold")
		end
	elseif horn and horn.style == "unicorn" then
		local g = geo()
		local e = horn.size * hs
		local base = hc + V(0, 0.52, -0.42) * hs
		local rings = {}
		for i = 0, 7 do
			table.insert(rings, { base + V(0, 0.88, -0.48) * (e * i / 7), 0.17 * e * (1 - i / 7) + 0.004, 0.17 * e * (1 - i / 7) + 0.004 })
		end
		tube(g, rings, 6, function(i, s)
			return if (i + s) % 3 == 0 then "gold" else "glow"
		end)
		part("Horn", "Head", g, true)
	elseif horn and horn.style == "antler" then
		for _, m in { 1, -1 } do
			local e = horn.size * hs
			local p0 = hc + V(m * 0.24, 0.55, 0.1) * hs
			local p1 = p0 + V(m * 0.42, 0.6, 0.18) * e
			local p2 = p1 + V(m * 0.34, 0.72, -0.05) * e
			local p3 = p2 + V(-m * 0.12, 0.66, -0.2) * e
			prism(head, p0, p1, 0.12 * e, 0.1 * e, 5, "gold")
			prism(head, p1, p2, 0.1 * e, 0.075 * e, 5, "gold")
			prism(head, p2, p3, 0.075 * e, 0.015, 5, "gold")
			for _, b in { { p1, V(-m * 0.05, 0.6, -0.42) }, { p1, V(m * 0.6, 0.28, 0.2) }, { p2, V(m * 0.52, 0.42, 0.1) } } do
				local tip = b[1] + b[2] * e
				prism(head, b[1], tip, 0.075 * e, 0.02, 5, "gold")
				blob(head, tip, 0.17 * e, 0.17 * e, 0.17 * e, 6, "accent")
			end
			blob(head, p3, 0.2 * e, 0.2 * e, 0.2 * e, 6, "accent")
			blob(head, p2, 0.15 * e, 0.15 * e, 0.15 * e, 6, "accent2")
		end
	end

	-- cheeks, mane, crest ----------------------------------------------
	if c.cheeks then
		for _, m in { 1, -1 } do
			for k = 0, 2 do
				tuft(head, hc + V(m * 0.6, 0.02 - k * 0.2, 0.06 - k * 0.04) * hs, V(m * 0.75, -0.18 - k * 0.32, 0.62), Y, (0.2 - k * 0.02) * hs, 0.09 * hs, (0.78 - k * 0.12) * c.cheeks * hs, if k == 1 then "shade" else "main")
			end
		end
	end
	local neckDir = hc.Unit
	local nape = V(0, -neckDir.Z, neckDir.Y) -- square to the neck, towards the back
	if c.mane then
		-- shingled fur: every tuft points down the neck, upper rows cover lower ones
		local layers, ms = c.mane.layers or 3, c.mane.size
		for layer = 0, layers - 1 do
			local f = if layers == 1 then 0.5 else layer / (layers - 1)
			local n = 9 + layer
			local center = neckDir * (hc.Magnitude * (0.92 - f * 1.0)) + nape * 0.06 * hs
			local radius = (0.42 + f * 0.3) * ms
			for i = 0, n - 1 do
				local a = rad(-90 + (i + (layer % 2) * 0.5) * 360 / n)
				local out = X * cos(a) + nape * sin(a)
				local front = math.max(0, -sin(a))
				local dir = -neckDir * (1 - front * 0.35) + out * (0.5 - front * 0.16) - Y * (0.12 + front * 0.5)
				local w = (0.3 + f * 0.06) * ms
				tuft(head, center + out * radius, dir, out:Cross(neckDir), w, 0.15 * ms, (0.95 + f * 0.3 + front * 0.25) * ms, if (i + layer) % 3 == 0 then "shade" else (c.mane.color or "main"), "shade")
			end
		end
	end
	if c.crest then
		for i = 0, c.crest.count - 1 do
			local f = i / math.max(1, c.crest.count - 1)
			tuft(head, hc + V(0, 0.6 - f * 0.34, -0.34 + f * 0.86) * hs, V(0, 1 - f * 0.65, 0.35 + f * 0.8), X, 0.13 * c.crest.size * hs, 0.26 * c.crest.size * hs, c.crest.size * hs * (1 - f * 0.25), if i % 2 == 0 then "accent" else (c.crest.color2 or "accent2"))
		end
	end

	-- collar with bell -------------------------------------------------
	if c.collar then
		local n, r = 14, (c.collar.size or 1) * 0.72 * W
		local cc = neckDir * hc.Magnitude * 0.2
		local tilt = CFrame.Angles(-math.atan2(neckFwd, neckUp), 0, 0)		for i = 0, n - 1 do
			local a0, a1 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
			local p0 = cc + tilt * V(cos(a0) * r, 0, sin(a0) * r)
			local p1 = cc + tilt * V(cos(a1) * r, 0, sin(a1) * r)
			prism(head, p0, p1, 0.15, 0.15, 5, "accent")
		end
		local bell = cc + tilt * V(0, -0.06, -r - 0.2) + V(0, -0.26, if c.mane then -0.34 else -0.06)
		blob(head, bell, 0.25, 0.27, 0.25, 8, "gold")
		prism(head, bell + V(0, -0.02, 0), bell + V(0, -0.09, 0), 0.27, 0.27, 8, "goldDark")
		blob(head, bell + V(0, -0.27, 0), 0.07, 0.07, 0.07, 5, "dark")
	end
	part("Head", "Head", head)
	part("Eyes", "Head", eyes, true)

	-- legs ----------------------------------------------------------------
	local r = c.legs.radius
	local h = axisY - 0.1 * H
	local two = c.legs.count == 2
	local function leg(name: string, m: number, front: boolean)
		local g = geo()
		local rings
		if front then
			rings = {
				{ V(0, 0.24 * H, 0), 0.5 * r, 0.6 * r }, { V(0, -0.1 * h, 0.02), 0.98 * r, 1.2 * r },
				{ V(0, -0.4 * h, 0.06 * r), 0.68 * r, 0.76 * r }, { V(0, -0.6 * h, 0.04 * r), 0.54 * r, 0.58 * r },
				{ V(0, -0.86 * h, 0), 0.54 * r, 0.56 * r }, { V(0, -0.93 * h, -0.16 * r), 0.74 * r, 0.9 * r }, { V(0, -h, -0.22 * r), 0.8 * r, 1.06 * r },
			}
		else
			rings = {
				{ V(0, 0.28 * H, 0), 0.55 * r, 0.9 * r }, { V(0, -0.08 * h, 0), 1.1 * r, 1.62 * r },
				{ V(0, -0.38 * h, 0.1 * r), 0.78 * r, 1.02 * r }, { V(0, -0.6 * h, 0.62 * r), 0.52 * r, 0.56 * r },
				{ V(0, -0.85 * h, 0.3 * r), 0.5 * r, 0.52 * r }, { V(0, -0.93 * h, 0.12 * r), 0.72 * r, 0.88 * r }, { V(0, -h, 0.04 * r), 0.78 * r, 1.04 * r },
			}
		end
		local sock = c.legs.sock or 4
		tube(g, rings, 8, function(i, _, half)
			if i > sock or (i == sock and half == 2) then
				return c.legs.sockColor or "accent"
			end
			return "main"
		end)
		if c.legs.claws ~= false and not c.legs.hoof then
			local paw = rings[#rings][1]
			for k = -1, 1 do
				tuft(g, paw + V(k * 0.44 * r, 0.16 * r, -(0.8 - math.abs(k) * 0.14) * r), V(k * 0.12, -0.2, -1), X, 0.17 * r, 0.17 * r, 0.58 * r, "dark")
			end
		end
		if c.legs.fringe then
			for k = 0, 3 do
				local a = rad(20 + k * 47)
				tuft(g, rings[4][1] + V(cos(a) * 0.4 * r, 0, sin(a) * 0.45 * r), V(cos(a) * 0.5, -0.9, sin(a) * 0.6), V(-sin(a), 0, cos(a)), 0.3 * r, 0.12 * r, 1.05 * r, "main", "shade")
			end
		end
		local z = if two then 0.08 * L elseif front then -0.29 * L else 0.31 * L
		joint(name, "Body", CFrame.new(m * W * (if front then 0.68 else 0.66), -0.1 * H, z))
		part(name, name, g, false, if front then "LegFront" else "LegBack")
	end
	leg("LegFR", 1, true)
	leg("LegFL", -1, true)
	if not two then
		leg("LegBR", 1, false)
		leg("LegBL", -1, false)
	end

	-- tails -------------------------------------------------------------------
	local t = c.tail
	if t then
		local g, tg = geo(), geo()
		local len, w = t.len, t.width
		if t.style == "puff" then
			blob(g, V(0, 0.05, 0.14), w, w, w, 8, "belly")
		else
			-- profile along the tail: { position, width, thickness, rise }
			local prof = if t.style == "whip"
				then { { 0, 0.62, 0.62, 0 }, { 0.22, 0.6, 0.6, -0.06 }, { 0.48, 0.5, 0.5, 0.02 }, { 0.72, 0.4, 0.4, 0.2 }, { 0.9, 0.3, 0.3, 0.44 }, { 1, 0.05, 0.05, 0.6 } }
				else { { 0, 0.26, 0.24, 0 }, { 0.16, 0.42, 0.34, -0.02 }, { 0.4, 0.8, 0.56, 0 }, { 0.6, 1, 0.66, 0.05 }, { 0.74, 0.94, 0.6, 0.12 }, { 0.88, 0.58, 0.38, 0.23 }, { 1, 0.02, 0.02, 0.38 } }
			local rings = {}
			for i, p in prof do
				rings[i] = { V(0, p[4] * len, p[1] * len), p[2] * w, p[3] * w }
			end
			local tipAt = t.tip or 4
			tube(g, rings, 6, function(i, s, half)
				if i > tipAt or (i == tipAt and half == 2) then
					return t.tipColor or "accent"
				end
				return if s % 3 == 1 then "shade" else "main"
			end)
			if t.blade then
				local tip = rings[#rings][1]
				for _, d in { V(0.9, 0.3, 0.2), V(-0.9, 0.3, 0.2), V(0, 0.75, 0.75) } do
					tuft(g, tip - V(0, 0.1, 0.12), d, V(0, 1, -1), 0.24 * w * 2, 0.12, 0.95 * w * 2, "accent")
				end
			end
			if t.glowTip then
				blob(tg, rings[#rings][1], t.glowTip, t.glowTip * 1.25, t.glowTip, 6, "glow")
			end
		end
		local n = t.count or 1
		for i = 1, n do
			local f = if n == 1 then 0.5 else (i - 1) / (n - 1)
			local spread = (f - 0.5) * (t.spread or 0)
			local lift = (t.lift or 35) + (if n > 1 and i % 2 == 0 then (t.stagger or 0) else 0)
			local name = `Tail{i}`
			joint(name, "Body", CFrame.new(0, 0.2 * H, 0.47 * L) * CFrame.Angles(0, 0, -rad(spread)) * CFrame.Angles(-rad(lift), 0, 0))
			part(name, name, g, false, "Tail")
			part(name .. "Glow", name, tg, true, "TailGlow")
		end
	end

	-- wings ---------------------------------------------------------------------
	local wing = c.wings
	if wing then
		for _, m in { 1, -1 } do
			local g = geo()
			local e = wing.size
			local function at(x: number, y: number, z: number): Vector3
				return V(m * x, y, z) * e
			end
			if wing.style == "dragon" then
				local s, w0 = at(0, 0, 0), at(1.15, 1.0, -0.25)
				local tips = { at(3.1, 1.15, 0.35), at(2.75, 0.1, 1.15), at(1.85, -0.45, 1.6) }
				local root = at(0.05, -0.15, 1.25)
				prism(g, s, w0, 0.15 * e, 0.12 * e, 6, "main")
				for _, tip in tips do
					prism(g, w0, tip, 0.09 * e, 0.02 * e, 5, "main")
				end
				tuft(g, w0, at(0.1, 1, -0.4), Z, 0.08 * e, 0.08 * e, 0.5 * e, "gold")
				local chain = { tips[1], tips[2], tips[3], root }
				for i = 1, 3 do
					local a, b = chain[i], chain[i + 1]
					local dip = (a + b) / 2 + (w0 - (a + b) / 2) * 0.24
					sheet(g, w0, a, dip, "accent")
					sheet(g, w0, dip, b, "accent2")
				end
				sheet(g, s, w0, root, "accent")
			else
				local w0, w1 = at(0.75, 0.62, -0.18), at(1.65, 1.0, -0.05)
				prism(g, at(0, 0, 0), w0, 0.2 * e, 0.17 * e, 6, "main")
				prism(g, w0, w1, 0.17 * e, 0.08 * e, 6, "main")
				for i = 0, 6 do
					local f = i / 6
					local a = rad(28 - f * 88)
					tuft(g, w1:Lerp(w0, f * 0.75) + V(0, 0, 0.05 * e), V(m * cos(a), sin(a) + 0.1, 0.42 + f * 0.3), Z, 0.05 * e, 0.24 * e, (1.75 - f * 0.55) * e, if i % 2 == 0 then "accent" else "accent2")
				end
				for i = 0, 5 do
					local f = i / 5
					local a = rad(12 - f * 78)
					tuft(g, w1:Lerp(at(0.1, 0.05, 0), 0.12 + f * 0.8) + V(m * 0.05 * e, 0, 0), V(m * cos(a), sin(a) + 0.1, 0.5), Z, 0.07 * e, 0.22 * e, (1.0 - f * 0.2) * e, if i % 2 == 0 then "main" else "shade")
				end
			end
			local name = if m == 1 then "WingR" else "WingL"
			joint(name, "Body", CFrame.new(m * 0.5 * W, 0.62 * H, -0.2 * L))
			part(name, name, g)
		end
	end

	part("Body", "Body", body)
	part("BodyGlow", "Body", glow, true)
	return parts, joints
end

-- Squid-like creature: a mantle over a ring of two-segment tentacles.
local function assembleKraken(c: any)
	local parts: { any }, joints: { any } = {}, {}
	local s = c.head.size
	local n = c.tentacles.count
	local ground = c.tentacles.len * 0.62
	table.insert(joints, { name = "Body", rest = CFrame.new(0, ground, 0) })

	local body, glow, eyes = geo(), geo(), geo()
	-- the mantle leans back so the face points forward
	local rings = {
		{ V(0, -0.35, -0.95) * s, 0.2 * s, 0.2 * s },
		{ V(0, -0.2, -0.82) * s, 0.66 * s, 0.5 * s },
		{ V(0, 0.08, -0.42) * s, 0.98 * s, 0.86 * s },
		{ V(0, 0.52, 0.12) * s, 0.92 * s, 0.96 * s },
		{ V(0, 1.05, 0.66) * s, 0.72 * s, 0.76 * s },
		{ V(0, 1.6, 1.12) * s, 0.4 * s, 0.42 * s },
		{ V(0, 2.1, 1.42) * s, 0.02, 0.02 },
	}
	local skin = tube(body, rings, 10, function(i, side)
		return if side >= 5 and side <= 8 and i < 4 then "belly" elseif i >= 5 then "accent" else "main"
	end)
	for _, f in { function(p) return p end, mirror } do
		-- this tube runs backwards, so "up" on it is 270 degrees
		patch(body, skin, f({ { 2.05, -20 }, { 2.3, -58 }, { 3.0, -62 }, { 3.3, -24 }, { 2.7, -6 } }), "dark", 0.04)
		patch(eyes, skin, f({ { 2.25, -24 }, { 2.4, -50 }, { 2.95, -54 }, { 3.1, -26 }, { 2.7, -14 } }), "glow", 0.08)
		patch(body, skin, f({ { 2.5, -22 }, { 2.52, -46 }, { 2.74, -48 }, { 2.72, -20 } }), "dark", 0.12)
		for k = 0, 3 do
			blob(glow, (skin(3.5 + k * 0.6, if f == mirror then 180 + 40 - k * 6 else -40 + k * 6, 0.02)), 0.11 * s, 0.11 * s, 0.11 * s, 6, "glow")
		end
	end
	for _, m in { 1, -1 } do
		-- side fins and crown spikes
		tuft(body, V(m * 0.55, 1.35, 0.9) * s, V(m * 1, 0.25, 0.35), V(0, 1, 1), 0.42 * s, 0.1 * s, 1.35 * s, "accent", "accent2")
		tuft(body, V(m * 0.8, 0.75, 0.15) * s, V(m * 0.8, 0.75, 0.1), Z, 0.16 * s, 0.14 * s, 0.85 * s, "accent2", "accent")
	end

	local w, len = c.tentacles.width, c.tentacles.len
	local upper, lower, dots, tips = geo(), geo(), geo(), geo()
	tube(upper, {
		{ V(0, 0.1, -0.2) * len * 0.5, 0.8 * w, 0.8 * w }, { V(0, 0.06, 0.3) * len * 0.5, w, w },
		{ V(0, -0.16, 0.66) * len * 0.5, 0.88 * w, 0.88 * w }, { V(0, -0.56, 0.92) * len * 0.5, 0.74 * w, 0.74 * w },
	}, 7, function(i, side) return if side == 1 or side == 2 then "belly" elseif i % 2 == 0 then "shade" else "main" end)
	tube(lower, {
		{ V(0, 0.08, -0.04) * len * 0.5, 0.66 * w, 0.66 * w }, { V(0, -0.24, 0.1) * len * 0.5, 0.66 * w, 0.66 * w },
		{ V(0, -0.52, 0.36) * len * 0.5, 0.52 * w, 0.52 * w }, { V(0, -0.58, 0.72) * len * 0.5, 0.38 * w, 0.38 * w },
		{ V(0, -0.36, 0.98) * len * 0.5, 0.24 * w, 0.24 * w }, { V(0, -0.1, 0.98) * len * 0.5, 0.03, 0.03 },
	}, 7, function(i) return if i % 2 == 0 then "shade" elseif i >= 4 then "accent" else "main" end)
	for k = 0, 2 do
		blob(dots, V(0, 0.18 - k * 0.12, 0.12 + k * 0.24) * len * 0.5 + V(0, w * 0.75, 0), 0.24 * w, 0.2 * w, 0.24 * w, 5, "glow")
	end
	blob(tips, V(0, -0.1, 0.98) * len * 0.5, 0.34 * w, 0.4 * w, 0.34 * w, 6, "glow")
	for i = 1, n do
		local a = (i - 0.5) * 360 / n
		local up, low = `Tentacle{i}`, `TentacleTip{i}`
		table.insert(joints, { name = up, parent = "Body", rest = CFrame.Angles(0, rad(a), 0) * CFrame.new(0, -0.1 * s, 0.35 * s) })
		table.insert(joints, { name = low, parent = up, rest = CFrame.new(V(0, -0.56, 0.92) * len * 0.5) })
		table.insert(parts, { name = up, joint = up, geo = upper, share = "Upper" })
		table.insert(parts, { name = up .. "Dots", joint = up, geo = dots, neon = true, share = "Dots" })
		table.insert(parts, { name = low, joint = low, geo = lower, share = "Lower" })
		table.insert(parts, { name = low .. "Glow", joint = low, geo = tips, neon = true, share = "Tips" })
	end
	table.insert(parts, { name = "Body", joint = "Body", geo = body })
	table.insert(parts, { name = "BodyGlow", joint = "Body", geo = glow, neon = true })
	table.insert(parts, { name = "Eyes", joint = "Body", geo = eyes, neon = true })
	return parts, joints
end

-- ───────────────────────── spec and colours ─────────────────────────

local function merge(base: any, over: any): any
	local out = table.clone(base)
	for k, v in over do
		if type(v) == "table" and type(out[k]) == "table" and #v == 0 then
			out[k] = merge(out[k], v)
		else
			out[k] = v
		end
	end
	return out
end

local function toHex(c: Color3): string
	return c:ToHex()
end

-- Turns a preset name or a custom table into a full spec.
function PetForge.resolve(spec: any): any
	if type(spec) == "string" then
		local preset = Species.Presets[spec]
		assert(preset, `PetForge: unknown species "{spec}"`)
		return PetForge.resolve(preset)
	end
	if spec.base then
		local base = PetForge.resolve(spec.base)
		local over = table.clone(spec)
		over.base = nil
		return merge(base, over)
	end
	return spec
end

local VARIANTS: { [string]: (Color3, string) -> Color3 } = {
	Normal = function(c)
		return c
	end,
	Golden = function(c, key)
		local h, _, v = c:ToHSV()
		if key == "dark" or key == "white" then
			return c
		elseif key == "glow" then
			return Color3.fromRGB(255, 250, 190)
		elseif key == "accent" or key == "inner" then
			return Color3.fromRGB(214, 112, 14)
		elseif key == "accent2" or key == "goldDark" then
			return Color3.fromRGB(240, 146, 20)
		end
		return Color3.fromHSV(0.125 + (h - 0.5) * 0.02, 0.95 - v * 0.15, math.clamp(0.5 + v * 0.5, 0, 1))
	end,
	Shadow = function(c, key)
		local h, _, v = c:ToHSV()
		if key == "glow" then
			return Color3.fromRGB(120, 255, 240)
		elseif key == "accent" or key == "inner" then
			return Color3.fromRGB(146, 44, 255)
		elseif key == "accent2" then
			return Color3.fromRGB(226, 60, 255)
		elseif key == "white" then
			return c
		end
		return Color3.fromHSV(0.7 + (h - 0.5) * 0.05, 0.5, 0.12 + v * 0.2)
	end,
}
PetForge.Variants = { "Normal", "Golden", "Shadow" }

local function paletteFor(spec: any, variant: string): { [string]: Color3 }
	local out = {}
	local change = VARIANTS[variant] or VARIANTS.Normal
	for key, hex in merge(Species.BasePalette, spec.palette or {}) do
		out[key] = change(Color3.fromHex(hex), key)
	end
	return out
end

-- ───────────────────────── building ─────────────────────────

local function bake(g: Geo, palette: { [string]: Color3 }, scale: number, seed: number): (Content, Vector3, number)
	local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, t in g.tris do
		for i = 1, 3 do
			lo, hi = lo:Min(t[i]), hi:Max(t[i])
		end
	end
	local center = (lo + hi) / 2
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "PetForge: out of EditableMesh memory. Build this pet on the server, or build fewer pets at once.")
	local ids: { [string]: number } = {}
	local rng = Random.new(seed)
	for _, t in g.tris do
		-- small brightness steps per face give the hand-painted low-poly look
		local step = rng:NextInteger(-1, 1)
		local key = `{t[4]}|{step}`
		local id = ids[key]
		if not id then
			local base = palette[t[4]] or Color3.new(1, 0, 1)
			local k = 1 + step * 0.035
			id = mesh:AddColor(Color3.new(math.clamp(base.R * k, 0, 1), math.clamp(base.G * k, 0, 1), math.clamp(base.B * k, 0, 1)), 1)
			ids[key] = id
		end
		local f = mesh:AddTriangle(mesh:AddVertex((t[1] - center) * scale), mesh:AddVertex((t[2] - center) * scale), mesh:AddVertex((t[3] - center) * scale))
		mesh:SetFaceColors(f, { id, id, id })
	end
	return Content.fromObject(mesh), center * scale, #g.tris
end

export type Options = { variant: string?, scale: number?, name: string? }

-- Clients have a small memory budget for editable meshes. In a running game the finished mesh is
-- moved to DataModel content, which frees that budget and lets pets built on the server show on
-- every client. Plugins have no such limit and keep the editable mesh.
local function store(content: Content, label: string): Content
	if not RunService:IsRunning() then
		return content
	end
	local ok, result, stored = pcall(AssetService.CreateDataModelContentAsync, AssetService, content)
	if ok and result == Enum.CreateContentResult.Success then
		(content.Object :: any):Destroy()
		return stored
	end
	if RunService:IsServer() then
		warn(`PetForge: mesh storage failed ({if ok then result.Name else result}); {label} will not show on clients`)
	end
	return content
end

function PetForge.build(input: any, options: Options?): Model
	local opt: Options = options or {}
	local spec = PetForge.resolve(input)
	local variant = opt.variant or "Normal"
	local scale = (spec.scale or 1) * (opt.scale or 1)
	local palette = paletteFor(spec, variant)
	local parts, joints = (if spec.kind == "Kraken" then assembleKraken else assemble)(spec)

	local model = Instance.new("Model")
	model.Name = opt.name or spec.name or "Pet"

	local root = Instance.new("Part")
	root.Name = "Root"
	root.Size = V(1, 1, 1) * scale
	root.Transparency = 1
	root.Anchored = true
	root.CanCollide, root.CanQuery, root.CanTouch = false, false, false
	root.CastShadow = false
	root.PivotOffset = CFrame.new()
	root.Parent = model
	model.PrimaryPart = root

	local folder = Instance.new("Folder")
	folder.Name = "Joints"
	folder.Parent = model
	local world: { [string]: CFrame } = {}
	for i, j in joints do
		local rest = j.rest.Rotation + j.rest.Position * scale
		world[j.name] = (if j.parent then world[j.parent] else CFrame.identity) * rest
		local v = Instance.new("CFrameValue")
		v.Name = j.name
		v.Value = rest
		v:SetAttribute("Parent", j.parent or "")
		v:SetAttribute("Order", i)
		v.Parent = folder
	end

	local cache: { [string]: { any } } = {}
	local triangles = 0
	for i, p in parts do
		local baked = p.share and cache[p.share]
		local template: MeshPart, center: Vector3
		if baked then
			template, center = baked[1]:Clone(), baked[2]
			triangles += baked[3]
		else
			local content, c, count = bake(p.geo, palette, scale, 7 + i)
			content = store(content, model.Name)
			template = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
			center = c
			triangles += count
			if p.share then
				cache[p.share] = { template, c, count }
			end
		end
		template.Name = p.name
		template.Anchored = true
		template.CanCollide, template.CanQuery, template.CanTouch = false, false, false
		template.Material = if p.neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
		template.Color = Color3.new(1, 1, 1)
		template.CastShadow = not p.neon
		template:SetAttribute("Joint", p.joint)
		template:SetAttribute("Offset", center)
		template.CFrame = world[p.joint] * CFrame.new(center)
		template.Parent = model
	end

	model:SetAttribute("Species", spec.name or "Custom")
	model:SetAttribute("Variant", variant)
	model:SetAttribute("Gait", spec.gait or "trot")
	model:SetAttribute("Triangles", triangles)
	model:SetAttribute("PetScale", scale)
	if type(input) == "table" then
		model:SetAttribute("Spec", HttpService:JSONEncode(input))
	end
	return model
end

-- A low-poly egg, 2.2 studs tall at scale 1. colors = { main, accent, accent2 } as hex strings.
function PetForge.buildEgg(colors: { string }, options: Options?): MeshPart
	local opt: Options = options or {}
	local g = geo()
	tube(g, {
		{ V(0, -1, 0), 0.3, 0.3 }, { V(0, -0.86, 0), 0.62, 0.62 }, { V(0, -0.48, 0), 0.93, 0.93 }, { V(0, -0.05, 0), 1, 1 },
		{ V(0, 0.38, 0), 0.86, 0.86 }, { V(0, 0.78, 0), 0.56, 0.56 }, { V(0, 1.06, 0), 0.24, 0.24 }, { V(0, 1.14, 0), 0.02, 0.02 },
	}, 12, function(i, _, half)
		if (i == 3 and half == 2) or (i == 4 and half == 1) then
			return "accent"
		elseif (i == 4 and half == 2) or (i == 5 and half == 1) then
			return "accent2"
		end
		return "main"
	end)
	local palette = { main = Color3.fromHex(colors[1]), accent = Color3.fromHex(colors[2]), accent2 = Color3.fromHex(colors[3]) }
	local content = store(bake(g, palette, opt.scale or 1, 3), "an egg")
	local egg = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box })
	egg.Name = "Egg"
	egg.Anchored = true
	egg.CanCollide = false
	egg.Material = Enum.Material.SmoothPlastic
	egg.Color = Color3.new(1, 1, 1)
	return egg
end

function PetForge.palette(input: any): { [string]: string }
	local out = {}
	for k, c in paletteFor(PetForge.resolve(input), "Normal") do
		out[k] = toHex(c)
	end
	return out
end

return PetForge
