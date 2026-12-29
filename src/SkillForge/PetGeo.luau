--[[
	The shapes every pet is made of. A Geo is a list of coloured triangles; PetForge turns it
	into a mesh. Colours are palette keys such as "main" or "gold".
]]

local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
local V = Vector3.new
local rad, cos, sin = math.rad, math.cos, math.sin

export type Tri = { any }
export type Geo = { tris: { Tri } }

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

-- Moves everything in `from` by `cf` and adds it to `g`.
local function add(g: Geo, from: Geo, cf: CFrame)
	for _, t in from.tris do
		table.insert(g.tris, { cf * t[1], cf * t[2], cf * t[3], t[4] })
	end
end

return { add = add, geo = geo, tri = tri, sheet = sheet, tube = tube, patch = patch, mirror = mirror, tuft = tuft, prism = prism, blob = blob }
