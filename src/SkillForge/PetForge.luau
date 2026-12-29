--[[
	PetForge - builds low-poly pets from a table of numbers and colours.

		local PetForge = require(path.PetForge)
		local pet = PetForge.build("Kitsune")                       -- a preset
		local pet = PetForge.build("Kitsune", { variant = "Golden" })
		local pet = PetForge.build({ kind = "Round", head = { size = 2 }, eyes = "cute" }) -- your own

	`kind` is the body: nothing for four legs (or two, legs.count = 2), "Warrior", "Kraken" or
	"Round". `pieces` adds shapes of your own to any of them, see addPieces.

	The result is an anchored Model. Each MeshPart belongs to a joint, and PetAnimator
	moves those joints. The meshes are made with EditableMesh, so nothing is uploaded.
	Pets face -Z (Roblox forward) and stand on Y = 0 of the model's pivot.
]]

local AssetService = game:GetService("AssetService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local G = require(script.Parent.PetGeo)
local Gear = require(script.Parent.PetGear)
local Species = require(script.Parent.PetSpecies)

local PetForge = {}

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local V = Vector3.new
local rad, cos, sin = math.rad, math.cos, math.sin

type Geo = G.Geo
local geo, tri, sheet, tube, patch, mirror, tuft, prism, blob = G.geo, G.tri, G.sheet, G.tube, G.patch, G.mirror, G.tuft, G.prism, G.blob

-- ───────────────────────── creature ─────────────────────────

-- Collects the parts and joints of one creature.
local function newRig(): any
	local rig = { parts = {}, joints = {}, anchor = {} } -- anchor: { middle, unit } of a joint, for pieces
	function rig.joint(name: string, parent: string?, rest: CFrame)
		table.insert(rig.joints, { name = name, parent = parent, rest = rest })
	end
	function rig.part(name: string, jointName: string, g: Geo, neon: boolean?, share: string?)
		if #g.tris > 0 then
			table.insert(rig.parts, { name = name, joint = jointName, geo = g, neon = neon, share = share })
		end
	end
	return rig
end

-- Everything on the head: face, eyes, mouth, ears, horns, cheeks and crest.
-- `hc` is the middle of the head in the space of the Head joint.
local function buildHead(c: any, rig: any, head: Geo, eyes: Geo, hc: Vector3)
	local joint, part = rig.joint, rig.part
	local hs = c.head.size
	local sn, sw, jaw = c.head.snout, c.head.snoutWidth or 1, c.head.round or 1
	local function hp(y: number, z: number): Vector3
		return hc + V(0, y, z) * hs
	end
	local ball = c.head.ball
	local headRings
	if ball then
		headRings = {}
		for i, t in { 0.97, 0.72, 0.2, -0.32, -0.7, -0.92, -0.995 } do
			local r = math.sqrt(1 - t * t) * hs * jaw
			headRings[i] = { hp(0, t * 0.72 * jaw), 0.76 * r, 0.7 * r }
		end
	end
	headRings = headRings or {
		{ hp(0.02, 0.56), 0.26 * hs, 0.26 * hs },
		{ hp(0.05, 0.36), 0.62 * hs * jaw, 0.56 * hs * jaw },
		{ hp(0.06, -0.04), 0.76 * hs * jaw, 0.68 * hs * jaw },
		{ hp(0, -0.44), 0.62 * hs * jaw, 0.52 * hs * jaw },
		{ hp(-0.13, -0.74), 0.36 * hs * sw, 0.3 * hs * sw },
		{ hp(-0.2, -0.78 - 0.46 * sn), 0.23 * hs * sw, 0.19 * hs * sw },
		{ hp(-0.17, -0.84 - 0.52 * sn), 0.11 * hs * sw, 0.1 * hs * sw },
	}
	local face = tube(head, headRings, 8, function(i, s)
		if i == 6 and not ball and not c.beak and not c.head.nose then
			return "dark"
		elseif c.beak and i >= 5 and not ball then
			return "gold"
		elseif s >= 4 and s <= 6 and i >= 3 then
			return "belly"
		end
		return "main"
	end)
	if c.head.nose then
		-- small separate nose for round faces and dragons
		blob(head, if ball then hp(0.02, -0.72 * jaw) else hp(-0.1, -0.84 - 0.5 * sn), 0.12 * hs, 0.085 * hs, 0.08 * hs, 6, c.head.nose)
	end
	if ball and c.beak then
		tuft(head, hp(0, -0.64 * jaw), V(0, -0.12, -1), X, 0.2 * hs, 0.13 * hs, 0.44 * hs, "gold", "goldDark")
	end
	if ball and c.mouth == "open" then
		patch(head, face, { { 6.12, 212 }, { 6, 232 }, { 5.78, 252 }, { 5.72, 270 }, { 5.78, 288 }, { 6, 308 }, { 6.12, 328 }, { 6.35, 270 } }, "dark", 0.03 * hs)
		patch(head, face, { { 5.84, 252 }, { 5.76, 270 }, { 5.84, 288 }, { 6, 270 } }, "inner", 0.05 * hs)
	elseif ball and c.mouth then
		for k = -3, 2 do
			local a0, a1 = 270 + k * 17, 270 + (k + 1) * 17
			local u0, u1 = 5.92 + math.abs(k) * 0.05, 5.92 + math.abs(k + 1) * 0.05
			patch(head, face, { { u0, a0 }, { u1, a1 }, { u1 + 0.13, a1 }, { u0 + 0.13, a0 } }, "dark", 0.03 * hs)
		end
	end
	for _, m in c.faceMarks or {} do
		patch(if m.glow then eyes else head, face, m.points, m.color or "accent")
		if not m.center then
			patch(if m.glow then eyes else head, face, mirror(m.points), m.color or "accent")
		end
	end

	if c.head.fangs then
		-- open mouth: lower jaw, red inside and two rows of teeth
		local reach = -0.78 - 0.36 * sn
		tube(head, {
			{ hp(-0.3, -0.1), 0.46 * hs * jaw, 0.2 * hs }, { hp(-0.56, -0.5), 0.4 * hs * sw, 0.13 * hs },
			{ hp(-0.68, reach + 0.12), 0.25 * hs * sw, 0.1 * hs }, { hp(-0.66, reach), 0.1 * hs * sw, 0.05 * hs },
		}, 6, "belly")
		tube(head, { { hp(-0.26, -0.3), 0.32 * hs * sw, 0.12 * hs }, { hp(-0.5, -0.62), 0.27 * hs * sw, 0.09 * hs }, { hp(-0.56, reach + 0.18), 0.15 * hs * sw, 0.05 * hs } }, 6, "inner")
		for _, m in { 1, -1 } do
			for k = 0, 4 do
				local f = k / 4
				local z = -0.56 + (reach + 0.5) * f
				tuft(head, hp(-0.3 - 0.05 * f, z) + X * m * (0.32 - 0.2 * f) * hs * sw, V(m * 0.12, -1, -0.1), Z, 0.05 * hs, 0.06 * hs, (0.24 - math.abs(k - 3) * 0.03) * hs, "white")
				if k < 4 then
					tuft(head, hp(-0.5 - 0.1 * f, z + 0.02) + X * m * (0.3 - 0.17 * f) * hs * sw, V(m * 0.1, 1, -0.1), Z, 0.045 * hs, 0.05 * hs, 0.17 * hs, "white")
				end
			end
		end
	end

	-- a ball has its eyes further to the front, and bigger
	local function onFace(points: { any }): { any }
		if ball then
			for _, p in points do
				p[1], p[2] = 5.22 + (p[1] - 3.87) * 1.25, 27 + (p[2] - 27) * 1.35
			end
		end
		return points
	end
	if c.eyes == "sleepy" then
		for _, f in { function(p) return p end, mirror } do
			local lid = if ball then { { 4.7, 20 }, { 4.95, 12 }, { 5.3, 13 }, { 5.65, 20 }, { 5.92, 36 }, { 5.3, 19.5 } } else { { 3.36, 28 }, { 3.6, 17 }, { 3.95, 17 }, { 4.3, 24 }, { 4.42, 35 }, { 3.9, 23 } }
			patch(head, face, f(lid), "dark", 0.035 * hs)
		end
	elseif c.eyes == "cute" then
		local iris = onFace({ { 3.38, 30 }, { 3.55, 14 }, { 3.95, 8 }, { 4.28, 16 }, { 4.36, 32 }, { 4.1, 46 }, { 3.68, 46 } })
		local shine = onFace({ { 3.95, 32 }, { 4.12, 28 }, { 4.18, 38 }, { 4.0, 42 } })
		for _, f in { function(p) return p end, mirror } do
			patch(head, face, f(iris), "dark", 0.035 * hs)
			patch(eyes, face, f(shine), "white", 0.06 * hs)
		end
	else
		local rim = onFace({ { 3.3, 54 }, { 3.55, 16 }, { 4.72, 26 }, { 4.6, 48 } })
		local iris = onFace({ { 3.52, 45 }, { 3.7, 23 }, { 4.55, 31 }, { 4.4, 42 } })
		local pupil = onFace({ { 3.98, 42 }, { 4.0, 27 }, { 4.16, 28 }, { 4.14, 41 } })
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

	if ear and ear.style == "fin" then
		for _, m in { 1, -1 } do
			for k = 0, 2 do
				tuft(head, hc + V(m * 0.6, 0.12 - k * 0.2, 0.12) * hs, V(m * 1, 0.62 - k * 0.5, 0.5), Y, 0.3 * ear.size * hs, 0.07 * hs, (1.15 - k * 0.22) * ear.size * hs, if k == 1 then "accent2" else "main", "accent2")
			end
		end
	end
	if c.headdress then
		-- striped cloth down both sides of the head, held by a gold band
		for _, m in { 1, -1 } do
			for k = 0, 5 do
				local w = 0.24 + k * 0.035
				blob(head, hc + V(m * (0.68 + k * 0.045), 0.4 - k * 0.23, 0.2 - k * 0.02) * hs, w * hs, 0.17 * hs, 0.36 * hs, 6, if k % 2 == 0 then "accent" else "gold")
			end
		end
		blob(head, hc + V(0, 0.42, 0.26) * hs, 0.72 * hs, 0.4 * hs, 0.5 * hs, 8, "accent")
		for i = 0, 5 do
			local a0, a1 = rad(20 + i * 23.3), rad(20 + (i + 1) * 23.3)
			prism(head, hc + V(cos(a0) * 0.8, 0.12 + sin(a0) * 0.56, -0.16) * hs, hc + V(cos(a1) * 0.8, 0.12 + sin(a1) * 0.56, -0.16) * hs, 0.085 * hs, 0.085 * hs, 5, "gold")
		end
		Gear.gem(head, eyes, hc + V(0, 0.72, -0.24) * hs, -Z, 0.15 * hs)
	end
	if c.circlet then
		local last
		for i = 0, 6 do
			local at = face(3.35 - math.abs(i - 3) * 0.12, 24 + i * 22, 0.03 * hs)
			if last then
				prism(head, last, at, 0.05 * hs, 0.05 * hs, 4, "gold")
			end
			last = at
		end
		local at, axis = face(3.4, 90, 0.05 * hs)
		Gear.gem(head, eyes, at, at - axis, 0.15 * hs)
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
	elseif horn and horn.style == "ram" then
		-- a spiral that starts on top of the head and curls down to the cheeks
		for _, m in { 1, -1 } do
			local last, r0
			for i = 0, 13 do
				local f = i / 13
				local a = rad(62 + f * 400)
				local e = horn.size * hs
				local wide = 0.62 * e * (1 - f * 0.5)
				local at = hc + V(m * (0.4 * hs + (0.06 + f * 0.6) * e), 0.1 * hs + sin(a) * wide, 0.22 * hs - cos(a) * wide)
				local r = (0.2 * (1 - f) + 0.025) * e
				if last then
					prism(head, last, at, r0, r, 6, if i % 2 == 0 then "goldDark" else "gold")
				end
				last, r0 = at, r
			end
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
			prism(head, p0, p1, 0.12 * e, 0.1 * e, 5, horn.color or "gold")
			prism(head, p1, p2, 0.1 * e, 0.075 * e, 5, horn.color or "gold")
			prism(head, p2, p3, 0.075 * e, 0.015, 5, horn.color or "gold")
			for _, b in { { p1, V(-m * 0.05, 0.6, -0.42) }, { p1, V(m * 0.6, 0.28, 0.2) }, { p2, V(m * 0.52, 0.42, 0.1) } } do
				local tip = b[1] + b[2] * e
				prism(head, b[1], tip, 0.075 * e, 0.02, 5, horn.color or "gold")
				blob(head, tip, 0.17 * e, 0.17 * e, 0.17 * e, 6, "accent")
			end
			blob(head, p3, 0.2 * e, 0.2 * e, 0.2 * e, 6, "accent")
			blob(head, p2, 0.15 * e, 0.15 * e, 0.15 * e, 6, "accent2")
		end
	end

	-- cheeks and crest ------------------------------------------------
	if c.cheeks then
		for _, m in { 1, -1 } do
			for k = 0, 2 do
				tuft(head, hc + V(m * 0.6, 0.02 - k * 0.2, 0.06 - k * 0.04) * hs, V(m * 0.75, -0.18 - k * 0.32, 0.62), Y, (0.2 - k * 0.02) * hs, 0.09 * hs, (0.78 - k * 0.12) * c.cheeks * hs, if k == 1 then "shade" else "main")
			end
		end
	end
	if c.crest then
		for i = 0, c.crest.count - 1 do
			local f = i / math.max(1, c.crest.count - 1)
			tuft(head, hc + V(0, 0.6 - f * 0.34, -0.34 + f * 0.86) * hs, V(0, 1 - f * 0.65, 0.35 + f * 0.8), X, 0.13 * c.crest.size * hs, 0.26 * c.crest.size * hs, c.crest.size * hs * (1 - f * 0.25), if i % 2 == 0 then "accent" else (c.crest.color2 or "accent2"))
		end
	end
end

local function buildTails(c: any, rig: any, at: Vector3)
	local joint, part, t = rig.joint, rig.part, c.tail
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
		joint(name, "Body", CFrame.new(at) * CFrame.Angles(0, 0, -rad(spread)) * CFrame.Angles(-rad(lift), 0, 0))
		part(name, name, g, false, "Tail")
		part(name .. "Glow", name, tg, true, "TailGlow")
	end
end

local function buildWings(c: any, rig: any, at: Vector3)
	local joint, part, wing = rig.joint, rig.part, c.wings
	for _, m in { 1, -1 } do
		local g = geo()
		local e = wing.size
		local function p(x: number, y: number, z: number): Vector3
			return V(m * x, y, z) * e
		end
		if wing.style == "dragon" then
			local s, w0 = p(0, 0, 0), p(1.15, 1.0, -0.25)
			local tips = { p(3.1, 1.15, 0.35), p(2.75, 0.1, 1.15), p(1.85, -0.45, 1.6) }
			local root = p(0.05, -0.15, 1.25)
			prism(g, s, w0, 0.15 * e, 0.12 * e, 6, "main")
			for _, tip in tips do
				prism(g, w0, tip, 0.09 * e, 0.02 * e, 5, "main")
			end
			tuft(g, w0, p(0.1, 1, -0.4), Z, 0.08 * e, 0.08 * e, 0.5 * e, "gold")
			local chain = { tips[1], tips[2], tips[3], root }
			for i = 1, 3 do
				local a, b = chain[i], chain[i + 1]
				local dip = (a + b) / 2 + (w0 - (a + b) / 2) * 0.24
				sheet(g, w0, a, dip, "accent")
				sheet(g, w0, dip, b, "accent2")
			end
			sheet(g, s, w0, root, "accent")
		else
			local w0, w1 = p(0.75, 0.62, -0.18), p(1.65, 1.0, -0.05)
			prism(g, p(0, 0, 0), w0, 0.2 * e, 0.17 * e, 6, "main")
			prism(g, w0, w1, 0.17 * e, 0.08 * e, 6, "main")
			for i = 0, 6 do
				local f = i / 6
				local a = rad(28 - f * 88)
				tuft(g, w1:Lerp(w0, f * 0.75) + V(0, 0, 0.05 * e), V(m * cos(a), sin(a) + 0.1, 0.42 + f * 0.3), Z, 0.05 * e, 0.24 * e, (1.75 - f * 0.55) * e, if i % 2 == 0 then "accent" else "accent2")
			end
			for i = 0, 5 do
				local f = i / 5
				local a = rad(12 - f * 78)
				tuft(g, w1:Lerp(p(0.1, 0.05, 0), 0.12 + f * 0.8) + V(m * 0.05 * e, 0, 0), V(m * cos(a), sin(a) + 0.1, 0.5), Z, 0.07 * e, 0.22 * e, (1.0 - f * 0.2) * e, if i % 2 == 0 then "main" else "shade")
			end
		end
		local name = if m == 1 then "WingR" else "WingL"
		joint(name, "Body", CFrame.new(m * at.X, at.Y, at.Z))
		part(name, name, g)
	end
end

local function assemble(c: any)
	local rig = newRig()
	local joint, part = rig.joint, rig.part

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

	-- armour ------------------------------------------------------
	local armor = c.armor
	if armor then
		local plates, gems = geo(), geo()
		if armor.shoulders then
			for _, m in { 1, -1 } do
				-- made upright, then leaned against the shoulder
				local plate, gem = geo(), geo()
				Gear.pauldron(plate, gem, Vector3.zero, m, armor.size or 0.6, armor.shoulders)
				local at = CFrame.new(m * 0.8 * W * chest, 0.52 * H, -0.27 * L) * CFrame.Angles(0, 0, -m * rad(48))
				G.add(plates, plate, at)
				G.add(gems, gem, at)
			end
		end
		if armor.saddle then
			for k, q in { { 0.05, 0 }, { 0.09, 0.14 } } do
				local lift, inset = q[1], q[2]
				patch(plates, skin, { { 2.35 + inset, 32 + inset * 50 }, { 3.9 - inset, 32 + inset * 50 }, { 4.15 - inset, 90 }, { 3.9 - inset, 148 - inset * 50 }, { 2.35 + inset, 148 - inset * 50 }, { 2.1 + inset, 90 } }, if k == 1 then "gold" else armor.saddle, lift)
			end
			local at, axis = skin(3.1, 90, 0.1)
			Gear.gem(plates, gems, at, at - axis, 0.2)
		end
		if armor.chain then
			-- hangs from the shoulders, in front of the fur
			local out = armor.chain
			Gear.necklace(plates, gems, V(0, 0.62 * H, -0.36 * L), 0.86 * W * out, 0.16 * L, 0.235 * L * out, 0.62 * H, 0.09, 0.2)
		end
		part("Armor", "Body", plates)
		part("ArmorGems", "Body", gems, true)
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

	buildHead(c, rig, head, eyes, hc)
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

	-- collar with bell, outside the fur ----------------------------------
	if c.collar then
		local n, r = 14, (c.collar.size or 1) * (if c.mane then 0.8 * c.mane.size else 0.72 * W)
		local cc = neckDir * hc.Magnitude * (if c.mane then 0.42 else 0.2)
		local tilt = CFrame.Angles(-math.atan2(neckFwd, neckUp), 0, 0)
		for i = 0, n - 1 do
			local a0, a1 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
			local p0 = cc + tilt * V(cos(a0) * r, 0, sin(a0) * r)
			local p1 = cc + tilt * V(cos(a1) * r, 0, sin(a1) * r)
			prism(head, p0, p1, 0.15, 0.15, 5, "accent")
		end
		local bell = cc + tilt * V(0, -0.06, -r) + V(0, -0.28, 0.02)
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
		if armor and armor.rings ~= false then
			local ankle = rings[#rings - 2][1]
			Gear.hoop(g, ankle, X, Z, 0.62 * r, 0.64 * r, 0.13 * r, "gold", 8)
			Gear.hoop(g, ankle + V(0, 0.24 * r, 0), X, Z, 0.6 * r, 0.62 * r, 0.07 * r, "goldDark", 8)
		end
		if c.legs.claws ~= false and not c.legs.hoof then
			local paw = rings[#rings][1]
			for k = -1, 1 do
				tuft(g, paw + V(k * 0.44 * r, 0.16 * r, -(0.8 - math.abs(k) * 0.14) * r), V(k * 0.12, -0.2, -1), X, 0.17 * r, 0.17 * r, 0.58 * r, c.legs.clawColor or "dark")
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

	if c.tail then
		buildTails(c, rig, V(0, 0.2 * H, 0.47 * L))
	end
	if c.wings then
		buildWings(c, rig, V(0.5 * W, 0.62 * H, -0.2 * L))
	end

	part("Body", "Body", body)
	part("BodyGlow", "Body", glow, true)
	rig.anchor.Head = { hc, hs }
	return rig
end

-- A round creature that is all head: slime, ghost, chick, fruit, planet...
local function assembleRound(spec: any)
	local c = table.clone(spec)
	c.head = table.clone(c.head)
	c.head.ball = true
	local rig = newRig()
	local joint, part = rig.joint, rig.part
	local hs, fat = c.head.size, c.head.round or 1
	local st = c.stretch or { 1, 1, 1 }
	local stretch = V(st[1], st[2], st[3])
	local half = V(0.76, 0.7, 0.72) * hs * fat * stretch
	local legs = c.legs
	local up = if legs then legs.len else 0
	joint("Body", nil, CFrame.new(0, up + half.Y * 0.95, 0))
	joint("Head", "Body", CFrame.identity)

	local head, eyes = geo(), geo()
	buildHead(c, rig, head, eyes, Vector3.zero)
	for _, g in { head, eyes } do
		for _, t in g.tris do
			t[1], t[2], t[3] = t[1] * stretch, t[2] * stretch, t[3] * stretch
		end
	end
	for _, j in rig.joints do
		if j.parent == "Head" then
			j.rest = j.rest.Rotation + j.rest.Position * stretch
		end
	end
	part("Head", "Head", head)
	part("Eyes", "Head", eyes, true)

	if legs then
		local r = legs.radius
		local names = if legs.count == 4 then { "LegFR", "LegFL", "LegBR", "LegBL" } else { "LegFR", "LegFL" }
		for i, name in names do
			local m = if i % 2 == 1 then 1 else -1
			local z = if #names == 2 then 0 elseif i <= 2 then -0.4 else 0.4
			local g = geo()
			local top = half.Y * 0.95 - half.Y * math.sqrt(math.max(0.05, 1 - 0.42 ^ 2 - z * z)) * 0.8
			local foot = V(0, -up - top + 0.55 * r, -0.25 * r)
			prism(g, V(0, 0.1, 0), foot, r * 0.62, r * 0.6, 6, "main")
			blob(g, foot, r, 0.55 * r, 1.3 * r, 7, legs.sockColor or "accent")
			joint(name, "Body", CFrame.new(m * 0.42 * half.X, top - half.Y * 0.95, z * half.Z))
			part(name, name, g, false, "Leg")
		end
	end
	if c.arms then
		for _, m in { 1, -1 } do
			local g = geo()
			local len, r = c.arms.len, c.arms.radius
			tube(g, { { V(0, 0.12, 0), 0.6 * r, 0.6 * r }, { V(0, -0.1 * len, 0), 0.85 * r, 0.85 * r }, { V(0, -0.7 * len, 0), r, r }, { V(0, -len, 0), 0.6 * r, 0.6 * r } }, 7, function(i)
				return if i == 3 then c.arms.handColor or "main" else "main"
			end)
			local name = if m == 1 then "ArmR" else "ArmL"
			joint(name, "Body", CFrame.new(m * 0.9 * half.X, -0.12 * half.Y, -0.15 * half.Z) * CFrame.Angles(0, 0, m * 0.75))
			part(name, name, g, false, "Arm")
		end
	end
	if c.tail then
		buildTails(c, rig, V(0, -0.25 * half.Y, half.Z * 0.88))
	end
	if c.wings then
		buildWings(c, rig, V(0.78 * half.X, 0.2 * half.Y, 0.4 * half.Z))
	end
	rig.anchor.Head = { Vector3.zero, hs }
	return rig
end

-- A fighter on two legs: armour, belt, cloth, chains and a weapon.
local function assembleWarrior(c: any)
	local rig = newRig()
	local joint, part = rig.joint, rig.part
	local cw, ww, th = c.body.chest, c.body.waist, c.body.height -- half widths of chest and waist, hip to neck
	local legLen, lr = c.legs.len, c.legs.radius
	local al, ar = c.arms.len, c.arms.radius
	joint("Body", nil, CFrame.new(0, legLen, 0))

	-- torso: the tube runs upwards, so 90 degrees is the back and 270 the front
	local body, glow = geo(), geo()
	local skin = tube(body, {
		{ V(0, -0.34, 0), ww * 0.6, ww * 0.5 },
		{ V(0, 0, 0), ww * 1.12, ww * 0.9 },
		{ V(0, 0.22 * th, 0), ww * 0.98, ww * 0.78 },
		{ V(0, 0.46 * th, -0.02), cw * 0.84, cw * 0.56 },
		{ V(0, 0.72 * th, -0.05), cw, cw * 0.68 },
		{ V(0, 0.92 * th, 0), cw * 0.84, cw * 0.54 },
		{ V(0, 1.04 * th, 0), cw * 0.4, cw * 0.36 },
	}, 10, function(_, s)
		return if s == 6 or s == 7 then "belly" else "main"
	end)
	for _, m in c.bodyMarks or {} do
		patch(if m.glow then glow else body, skin, m.points, m.color or "accent")
		patch(if m.glow then glow else body, skin, mirror(m.points), m.color or "accent")
	end
	for _, y in { 0.34, 0.44 } do
		-- stomach muscles
		for _, m in { 1, -1 } do
			blob(body, V(m * 0.2 * cw, y * th, -(0.5 + y * 0.32) * cw), 0.19 * cw, 0.1 * th * 0.5, 0.1, 6, "belly")
		end
	end
	for _, m in { 1, -1 } do
		blob(body, V(m * 0.36 * cw, 0.72 * th, -0.5 * cw), 0.36 * cw, 0.13 * th, 0.24 * cw, 8, "belly")
	end
	if c.fins then
		for k = 0, 2 do
			tuft(body, V(0, (0.8 - k * 0.24) * th, 0.5 * cw), V(0, 0.55 - k * 0.2, 1), X, 0.12, (0.42 - k * 0.07) * c.fins, (1.35 - k * 0.3) * c.fins, if k == 1 then "accent2" else "main", "accent2")
		end
	end

	-- belt with a gem, and a skirt of ragged leaves
	Gear.hoop(body, V(0, 0.1, 0), X, Z, ww * 1.16, ww * 0.96, 0.13, "gold", 12)
	Gear.hoop(body, V(0, -0.08, 0), X, Z, ww * 1.2, ww * 1, 0.08, "goldDark", 12)
	Gear.gem(body, glow, V(0, 0.04, -ww * 1.06), -Z, 0.3)
	for row = 0, 1 do
		local n = 10
		for i = 0, n - 1 do
			local a = (i + row * 0.5) * 2 * math.pi / n
			local out = V(cos(a), 0, sin(a))
			tuft(body, V(cos(a) * ww * 1.05, -0.06 - row * 0.05, sin(a) * ww * 0.88), out * (0.42 - row * 0.14) - Y, V(-sin(a), 0, cos(a)), 0.27, 0.08, (0.85 + row * 0.3) * (c.skirt or 1), if (i + row) % 2 == 0 then "accent" else "accent2", "shade")
		end
	end
	if c.chain then
		Gear.necklace(body, glow, V(0, 0.98 * th, 0), 0.6 * cw, 0.46 * cw, 0.72 * cw, 0.36 * th, 0.12, 0.24)
		if c.chain > 1 then
			Gear.necklace(body, glow, V(0, 1.0 * th, 0), 0.74 * cw, 0.5 * cw, 0.78 * cw, 0.6 * th, 0.09)
		end
	end
	part("Body", "Body", body)
	part("BodyGlow", "Body", glow, true)

	-- hanging cloth with a sign on it, and a cape
	local banner = geo()
	Gear.cloth(banner, ww * 1.05, legLen * 0.72, { color = "accent", color2 = "accent", taper = 0.8, cols = 2, rag = -1, bow = -0.1 })
	Gear.emblem(banner, c.emblem or "fang", V(0, -legLen * 0.36, -0.16), ww * 0.42)
	joint("Cloth1", "Body", CFrame.new(0, -0.1, -ww * 1.02))
	part("Cloth1", "Cloth1", banner)
	if c.cape then
		local cape = geo()
		Gear.cloth(cape, cw * 1.5, (th * 0.94 + legLen * 0.74) * c.cape, { color = "accent", color2 = "accent2", taper = 1.35, cols = 6, bow = 0.34, wrap = -0.2 })
		joint("Cape1", "Body", CFrame.new(0, 0.96 * th, 0.56 * cw))
		part("Cape1", "Cape1", cape)
	end

	-- head
	local head, eyes = geo(), geo()
	local hs = c.head.size
	joint("Head", "Body", CFrame.new(0, 0.98 * th, -0.08))
	local hc = V(0, 0.6 * hs + 0.12, -0.16 * hs)
	tube(head, { { V(0, -0.2, 0.04), 0.44 * cw, 0.42 * cw }, { V(0, 0.2, 0), 0.42 * hs, 0.42 * hs }, { hc + V(0, -0.1, 0), 0.4 * hs, 0.42 * hs } }, 8, "main")
	buildHead(c, rig, head, eyes, hc)
	if c.collarFur then
		for layer = 0, 1 do
			local n = 11
			for i = 0, n - 1 do
				local a = (i + layer * 0.5) * 2 * math.pi / n
				local out = V(cos(a), 0, sin(a))
				tuft(head, V(0, 0.16 - layer * 0.16, 0.02) + out * (0.34 + layer * 0.16) * cw, out * (0.75 + layer * 0.2) - Y * 0.7, V(-sin(a), 0, cos(a)), 0.28 * c.collarFur, 0.13, (0.68 + layer * 0.2) * c.collarFur, if (i + layer) % 3 == 0 then "shade" else c.furColor or "belly", "shade")
			end
		end
	end
	part("Head", "Head", head)
	part("Eyes", "Head", eyes, true)

	-- arms ------------------------------------------------------------
	for _, m in { 1, -1 } do
		local side = if m == 1 then "R" else "L"
		local upper, gems = geo(), geo()
		tube(upper, {
			{ V(0, 0.16, 0), 0.5 * ar, 0.5 * ar }, { V(0, -0.04, 0), 1.12 * ar, 1.06 * ar },
			{ V(0, -0.3 * al, 0), 0.92 * ar, 0.9 * ar }, { V(0, -0.52 * al, 0), 0.62 * ar, 0.62 * ar },
		}, 8, "main")
		Gear.hoop(upper, V(0, -0.34 * al, 0), X, Z, 0.9 * ar, 0.88 * ar, 0.07, "gold", 8)
		if c.shoulders ~= false then
			Gear.pauldron(upper, gems, V(m * 0.1, 0.16, 0), m, c.shoulderSize or 0.86, c.shoulders)
		end
		local swing = CFrame.new(m * cw * 1.0, 0.8 * th, 0) * CFrame.Angles(0, 0, m * 0.36)
		joint("Arm" .. side, "Body", swing)
		part("Arm" .. side, "Arm" .. side, upper)
		part("Arm" .. side .. "Gems", "Arm" .. side, gems, true)

		local lower, rune = geo(), geo()
		tube(lower, {
			{ V(0, 0.06, 0), 0.5 * ar, 0.5 * ar }, { V(0, -0.08 * al, 0), 0.8 * ar, 0.8 * ar }, { V(0, -0.22 * al, 0), 1.08 * ar, 1.04 * ar },
			{ V(0, -0.4 * al, 0), 0.76 * ar, 0.74 * ar }, { V(0, -0.46 * al, 0), 0.62 * ar, 0.62 * ar },
		}, 8, function(i, s)
			return if i >= 2 and i <= 3 then (if s % 2 == 0 then "accent" else "accent2") else "main"
		end)
		for _, y in { -0.1, -0.4 } do
			Gear.hoop(lower, V(0, y * al, 0), X, Z, 0.86 * ar, 0.84 * ar, 0.1, "gold", 8)
		end
		-- the back of the hand and forearm points outwards
		Gear.gem(lower, rune, V(m * 1.02 * ar, -0.24 * al, 0), V(m, 0, 0), 0.19)
		if c.fins then
			tuft(lower, V(m * 0.6 * ar, -0.2 * al, 0.3 * ar), V(m * 0.7, 0.55, 0.7), Y, 0.2, 0.06, 0.95 * c.fins, "main", "accent2")
		end
		local fist = V(0, -0.56 * al, 0)
		blob(lower, fist, 0.78 * ar, 0.74 * ar, 0.86 * ar, 8, "main")
		for k = -1, 1 do
			-- fingers wrap the weapon, or spread when the hand is empty
			local knuckle = fist + V(k * 0.4 * ar, if m == 1 then 0 else -0.4 * ar, -0.72 * ar)
			local tip = if m == 1 then V(0, -0.6, -0.5) else V(k * 0.28, -0.85, -0.45)
			prism(lower, fist + V(k * 0.4 * ar, 0, -0.3 * ar), knuckle + tip * 0.3 * ar, 0.24 * ar, 0.18 * ar, 5, "main")
			tuft(lower, knuckle + tip * 0.35 * ar, tip, X, 0.15 * ar, 0.15 * ar, 0.62 * ar, c.legs.clawColor or "white")
		end
		tuft(lower, fist + V(-m * 0.6 * ar, -0.1 * ar, -0.3 * ar), V(-m * 0.5, -0.5, -0.8), Y, 0.2 * ar, 0.2 * ar, 0.75 * ar, "main")
		local bend = CFrame.Angles(rad(if m == 1 then 52 else 34), 0, 0)
		joint("Hand" .. side, "Arm" .. side, CFrame.new(0, -0.5 * al, 0) * bend)
		part("Hand" .. side, "Hand" .. side, lower)
		part("Hand" .. side .. "Gems", "Hand" .. side, rune, true)
		if m == 1 and c.weapon then
			local w, wg = geo(), geo()
			Gear.weapon(c.weapon, w, wg, c.weaponSize or 1)
			-- undo the turns of the arm so the weapon stands upright, leaning out a little
			joint("Weapon", "HandR", CFrame.new(fist) * (swing.Rotation * bend):Inverse() * CFrame.Angles(rad(6), 0, -rad(9)))
			part("Weapon", "Weapon", w)
			part("WeaponGlow", "Weapon", wg, true)
		end
	end

	-- legs --------------------------------------------------------------
	local h = legLen - 0.1
	for _, m in { 1, -1 } do
		local g, gems = geo(), geo()
		tube(g, {
			{ V(0, 0.16, 0), 0.55 * lr, 0.6 * lr }, { V(0, -0.12 * h, 0), 1.16 * lr, 1.2 * lr }, { V(0, -0.42 * h, -0.05), 0.84 * lr, 0.86 * lr },
			{ V(0, -0.52 * h, -0.02), 0.74 * lr, 0.78 * lr }, { V(0, -0.7 * h, 0.05), 0.94 * lr, 0.98 * lr }, { V(0, -0.92 * h, 0), 0.64 * lr, 0.7 * lr },
		}, 8, function(i)
			return if i >= 4 then "accent" else "main"
		end)
		-- foot
		tube(g, {
			{ V(0, -h + 0.34 * lr, 0.62 * lr), 0.4 * lr, 0.26 * lr }, { V(0, -h + 0.42 * lr, 0.2 * lr), 0.8 * lr, 0.42 * lr },
			{ V(0, -h + 0.34 * lr, -0.6 * lr), 0.94 * lr, 0.33 * lr }, { V(0, -h + 0.24 * lr, -1.15 * lr), 0.6 * lr, 0.2 * lr },
		}, 8, if c.legs.hoof then "dark" else "main")
		if not c.legs.hoof then
			for k = -1, 1 do
				tuft(g, V(k * 0.5 * lr, -h + 0.26 * lr, -1.0 * lr), V(k * 0.16, -0.16, -1), X, 0.17 * lr, 0.18 * lr, 0.62 * lr, c.legs.clawColor or "white")
			end
		end
		Gear.hoop(g, V(0, -0.9 * h, 0), X, Z, 0.78 * lr, 0.84 * lr, 0.1, "gold", 8)
		Gear.hoop(g, V(0, -0.56 * h, 0), X, Z, 0.84 * lr, 0.88 * lr, 0.07, "gold", 8)
		Gear.gem(g, gems, V(0, -0.5 * h, -0.84 * lr), V(0, 0.1, -1), 0.2)
		tuft(g, V(0, -0.6 * h, -0.8 * lr), V(0, -1, -0.12), X, 0.3 * lr, 0.12 * lr, 0.3 * h, "accent2")
		local name = if m == 1 then "LegFR" else "LegFL"
		joint(name, "Body", CFrame.new(m * ww * 0.72, -0.06, 0) * CFrame.Angles(0, 0, m * 0.07))
		part(name, name, g)
		part(name .. "Gems", name, gems, true)
	end

	if c.tail then
		buildTails(c, rig, V(0, 0.04, ww * 0.7))
	end
	if c.wings then
		buildWings(c, rig, V(0.4 * cw, 0.78 * th, 0.5 * cw))
	end
	rig.anchor.Head = { hc, hs }
	return rig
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
		if c.eyes == "cute" then
			patch(body, skin, f({ { 2.12, -30 }, { 2.2, -46 }, { 2.5, -58 }, { 2.85, -58 }, { 3.1, -44 }, { 3.08, -27 }, { 2.8, -14 }, { 2.4, -16 } }), "dark", 0.05)
			patch(eyes, skin, f({ { 2.6, -42 }, { 2.72, -52 }, { 2.92, -48 }, { 2.82, -38 } }), "white", 0.1)
		else
			patch(body, skin, f({ { 2.05, -20 }, { 2.3, -58 }, { 3.0, -62 }, { 3.3, -24 }, { 2.7, -6 } }), "dark", 0.04)
			patch(eyes, skin, f({ { 2.25, -24 }, { 2.4, -50 }, { 2.95, -54 }, { 3.1, -26 }, { 2.7, -14 } }), "glow", 0.08)
			patch(body, skin, f({ { 2.5, -22 }, { 2.52, -46 }, { 2.74, -48 }, { 2.72, -20 } }), "dark", 0.12)
		end
		for k = 0, 3 do
			blob(glow, (skin(3.5 + k * 0.6, if f == mirror then 180 + 40 - k * 6 else -40 + k * 6, 0.02)), 0.11 * s, 0.11 * s, 0.11 * s, 6, "glow")
		end
	end
	for _, m in if c.fins == false then {} else { 1, -1 } do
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
	-- gold: a band on every arm, a crown and a gem over the eyes
	if c.bands ~= false then
		local along = V(0, -0.4, 0.26).Unit
		Gear.hoop(upper, V(0, -0.36, 0.79) * len * 0.5, X, X:Cross(along), 0.88 * w, 0.88 * w, 0.08, "gold", 8)
	end
	if c.crown ~= false then
		local lean = V(0, 1.08, 1).Unit
		local fwd = X:Cross(lean)
		Gear.hoop(body, V(0, 0.98, 0.58) * s, X, fwd, 0.8 * s, 0.82 * s, 0.1 * s, "gold", 12)
		for i = 0, 5 do
			local a = i * math.pi / 3
			local out = X * cos(a) + fwd * sin(a)
			tuft(body, V(0, 0.98, 0.58) * s + out * 0.82 * s, lean + out * 0.35, lean:Cross(out), 0.13 * s, 0.08 * s, 0.5 * s, "gold")
		end
		Gear.gem(body, glow, V(0, 0.98, 0.58) * s - Z * 0.72 * s + Y * 0.56 * s, V(0, 0.6, -1), 0.2 * s)
	end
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
	return { parts = parts, joints = joints, anchor = { Body = { Vector3.zero, s } } }
end

local ASSEMBLE: { [string]: any } = { Kraken = assembleKraken, Warrior = assembleWarrior, Round = assembleRound }

-- ───────────────────────── your own pieces ─────────────────────────

-- Every shape stands on its own origin and points up; `s` is its size.
local SHAPES: { [string]: (Geo, Geo, Vector3, any) -> () } = {
	ball = function(g, _, s, o)
		blob(g, Vector3.zero, s.X, s.Y, s.Z, o.sides or 8, o.color)
	end,
	box = function(g, _, s, o)
		local h = s / 2
		for _, f in { { X, Y, Z }, { Y, Z, X }, { Z, X, Y } } do
			local n, u, v = f[1] * h, f[2] * h, f[3] * h
			for _, m in { 1, -1 } do
				tri(g, n * m + u + v, n * m - u + v, n * m - u - v, o.color, Vector3.zero)
				tri(g, n * m + u + v, n * m - u - v, n * m + u - v, o.color, Vector3.zero)
			end
		end
	end,
	-- a leaf, spine, feather or claw: half width, length, half thickness
	spike = function(g, _, s, o)
		tuft(g, Vector3.zero, Y, X, s.X, s.Z, s.Y, o.color, o.color2)
	end,
	-- a stick or cone: radius at the bottom, length, radius at the top
	bar = function(g, _, s, o)
		prism(g, Vector3.zero, Y * s.Y, s.X, math.max(s.Z, 0.005), o.sides or 6, o.color)
	end,
	-- lies flat: radius sideways, thickness, radius front to back
	ring = function(g, _, s, o)
		Gear.hoop(g, Vector3.zero, X, Z, s.X, s.Z, s.Y, o.color, o.sides or 12)
	end,
	-- turned on a lathe, for hats, cups, shells and caps: rings = { { height, radius }, ... }
	lathe = function(g, _, s, o)
		local rings, last = {}, -math.huge
		for i, r in o.rings do
			last = math.max(last + 0.002, r[1] * s.Y)
			rings[i] = { V(0, last, 0), math.max(r[2], 0.01) * s.X, math.max(r[2], 0.01) * s.Z }
		end
		tube(g, rings, o.sides or 10, function(i, side)
			local colors = o.colors
			return if not colors then o.color elseif o.stripes then colors[side % #colors + 1] else colors[math.min(i, #colors)]
		end)
	end,
	-- a flat sign, fin or wing seen from the front: points = { { x, y }, ... }; s.Z is the thickness
	plate = function(g, _, s, o)
		local points, middle = {}, Vector3.zero
		for i, p in o.points do
			points[i] = V(p[1] * s.X, p[2] * s.Y, 0)
			middle += points[i] / #o.points
		end
		for i, p in points do
			local q = points[i % #points + 1]
			for _, m in { 1, -1 } do
				tri(g, p, q, middle + Z * m * s.Z, if m == 1 then o.color2 or o.color else o.color, middle)
			end
		end
	end,
	-- a glowing stone in a gold frame
	gem = function(g, glow, s, _)
		Gear.gem(g, glow, Vector3.zero, Y, s.X)
	end,
}

local function vector(value: any, default: number): Vector3
	if type(value) == "number" then
		return V(value, value, value)
	end
	local t = value or {}
	return V(t[1] or default, t[2] or default, t[3] or default)
end

local function flip(p: Vector3): Vector3
	return V(-p.X, p.Y, p.Z)
end

--[[
	pieces = {
		{ shape = "ball", on = "Head", at = { 0, 0.8, 0 }, size = { 0.3, 0.2, 0.3 }, color = "accent" },
		{ shape = "spike", on = "Body", at = { 0.6, 0.3, 0 }, turn = { 0, 0, -70 }, size = { 0.2, 1, 0.1 }, color = "gold", mirror = true },
	}
	on      the joint it moves with: Head (default), Body, Tail1, LegFR, ArmL, HandR...
	at      right, up, back from the middle of the head (in head sizes) or from another joint (in studs)
	turn    degrees around X, Y and Z, after which the shape points somewhere else than up
	color   a palette key, or a colour like "FF8800"
	mirror  also on the left side.  glow  neon
]]
local function addPieces(pieces: { any }, rig: any)
	local solid: { [string]: Geo }, neon: { [string]: Geo } = {}, {}
	local known = {}
	for _, j in rig.joints do
		table.insert(known, j.name)
	end
	for i, p in pieces do
		local on = p.on or (if table.find(known, "Head") then "Head" else "Body")
		local make = SHAPES[p.shape]
		if not make then
			local names = {}
			for name in SHAPES do
				table.insert(names, name)
			end
			table.sort(names)
			error(`PetForge: piece {i} has shape "{p.shape}", but the shapes are {table.concat(names, ", ")}`)
		end
		assert(table.find(known, on), `PetForge: piece {i} sits on "{on}", but this pet has {table.concat(known, ", ")}`)
		local anchor = rig.anchor[on] or { Vector3.zero, 1 }
		solid[on], neon[on] = solid[on] or geo(), neon[on] or geo()
		local options = table.clone(p)
		options.color = p.color or "accent"
		local g, glow = geo(), geo()
		make(if p.glow then glow else g, glow, vector(p.size, 1) * anchor[2], options)
		local at, turn = vector(p.at, 0) * anchor[2], vector(p.turn, 0)
		local cf = CFrame.new(anchor[1] + at) * CFrame.Angles(0, rad(turn.Y), 0) * CFrame.Angles(rad(turn.X), 0, 0) * CFrame.Angles(0, 0, rad(turn.Z))
		for _, pair in { { g, solid[on] }, { glow, neon[on] } } do
			local placed = geo()
			G.add(placed, pair[1], cf)
			for _, t in placed.tris do
				table.insert(pair[2].tris, t)
				if p.mirror then
					-- the other way round, so that the outside stays outside
					table.insert(pair[2].tris, { flip(t[1]), flip(t[3]), flip(t[2]), t[4] })
				end
			end
		end
	end
	for on, g in solid do
		if #g.tris > 0 then
			table.insert(rig.parts, { name = `{on}Pieces`, joint = on, geo = g })
		end
		if #neon[on].tris > 0 then
			table.insert(rig.parts, { name = `{on}PiecesGlow`, joint = on, geo = neon[on], neon = true })
		end
	end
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
	-- marks and pieces can also name a colour directly
	return setmetatable(out, {
		__index = function(_, code: string)
			local ok, color = pcall(Color3.fromHex, code)
			return if ok then change(color, "main") else nil
		end,
	}) :: any
end

-- ───────────────────────── building ─────────────────────────

local METAL = { gold = 0.12, goldDark = 0.1, steel = 0.1 }

local function bake(g: Geo, palette: { [string]: Color3 }, scale: number, seed: number): (Content, Vector3, number)
	local lo, hi = V(math.huge, math.huge, math.huge), V(-math.huge, -math.huge, -math.huge)
	for _, t in g.tris do
		for i = 1, 3 do
			lo, hi = lo:Min(t[i]), hi:Max(t[i])
		end
	end
	local center, tall = (lo + hi) / 2, hi.Y - lo.Y
	local mesh = AssetService:CreateEditableMesh()
	assert(mesh, "PetForge: out of EditableMesh memory. Build this pet on the server, or build fewer pets at once.")
	local ids: { [string]: number } = {}
	local rng = Random.new(seed)
	for _, t in g.tris do
		-- painted light: brighter faces look up, lower corners are darker, and every face differs a
		-- little, metal the most. That gives the hand-painted low-poly look.
		local n = (t[2] - t[1]):Cross(t[3] - t[1])
		local up = if n.Magnitude > 1e-6 then n.Unit.Y else 0
		local face = 1 + up * 0.1 + rng:NextInteger(-1, 1) * (METAL[t[4]] or 0.035)
		local corner = {}
		for i = 1, 3 do
			local fade = if tall > 0.01 then (t[i].Y - lo.Y) / tall else 1
			local k = math.round((face - 0.12 * (1 - fade)) * 40)
			local key = `{t[4]}|{k}`
			local id = ids[key]
			if not id then
				local base = palette[t[4]] or Color3.new(1, 0, 1)
				id = mesh:AddColor(Color3.new(math.clamp(base.R * k / 40, 0, 1), math.clamp(base.G * k / 40, 0, 1), math.clamp(base.B * k / 40, 0, 1)), 1)
				ids[key] = id
			end
			corner[i] = id
		end
		local f = mesh:AddTriangle(mesh:AddVertex((t[1] - center) * scale), mesh:AddVertex((t[2] - center) * scale), mesh:AddVertex((t[3] - center) * scale))
		mesh:SetFaceColors(f, corner)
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

-- small pieces whose shadow falls inside the shadow of the body
local NO_SHADOW = { HandR = true, HandL = true, Cloth1 = true, EarR = true, EarL = true }

function PetForge.build(input: any, options: Options?): Model
	local opt: Options = options or {}
	local spec = PetForge.resolve(input)
	local variant = opt.variant or "Normal"
	local scale = (spec.scale or 1) * (opt.scale or 1)
	local palette = paletteFor(spec, variant)
	local rig = (ASSEMBLE[spec.kind] or assemble)(spec)
	if spec.pieces then
		addPieces(spec.pieces, rig)
	end
	local parts, joints = rig.parts, rig.joints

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
		template.CastShadow = not p.neon and not NO_SHADOW[p.joint]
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
