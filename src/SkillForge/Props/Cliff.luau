-- A stretch of layered rock with a grass top. The front faces -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Rock = rgb(150, 66, 44), Grass = rgb(104, 200, 44), Cell = 4, Stud = 2, Seed = 1 }

-- brightness of the layers, from the ground up
local TONES = { 0.62, 0.8, 0.7, 0.98, 0.82, 1.14, 0.9, 1.04 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local cell, stud = a.Cell, a.Stud
	local lid = math.min(cell * 0.75, s.Y * 0.2)
	local layers = math.max(2, math.round((s.Y - lid) / cell))
	local h = (s.Y - lid) / layers
	local back = s.Z / 2
	for i = 0, layers - 1 do
		params:Pause()
		local x = -s.X / 2
		while x < s.X / 2 - 0.1 do
			local w = math.min(rng:NextInteger(2, 5) * cell, s.X / 2 - x)
			if s.X / 2 - x - w < cell then
				w = s.X / 2 - x
			end
			-- lower layers stick out further, and every block sits a little differently
			local d = s.Z - i / layers * s.Z * 0.22 - rng:NextInteger(0, 2) * cell * 0.25
			U.part(out, V(w, h, d), CFrame.new(x + w / 2, -s.Y / 2 + (i + 0.5) * h, back - d / 2), U.shade(a.Rock, TONES[i % #TONES + 1] * rng:NextNumber(0.93, 1.07)), { Cell = stud, Faces = "F" })
			x += w
		end
	end
	-- grass lid with square drips over the edge
	local x, top = -s.X / 2, s.Y / 2
	while x < s.X / 2 - 0.1 do
		local w = math.min(rng:NextInteger(2, 4) * cell, s.X / 2 - x)
		if s.X / 2 - x - w < cell then
			w = s.X / 2 - x
		end
		local d = s.Z * 0.8 + rng:NextInteger(0, 2) * cell * 0.25
		local tone = U.shade(a.Grass, rng:NextNumber(0.92, 1.08))
		U.part(out, V(w, lid, d), CFrame.new(x + w / 2, top - lid / 2, back - d / 2), tone, { Cell = stud, Faces = "TF" })
		for _ = 1, math.max(1, math.round(w / cell / 1.5)) do
			local dw, dh = cell * rng:NextInteger(1, 2) / 2, cell * rng:NextInteger(1, 4) / 2
			U.part(out, V(dw, dh, cell * 0.5), CFrame.new(x + rng:NextNumber(dw / 2, w - dw / 2), top - lid - dh / 2 + 0.05, back - d + cell * 0.2), U.shade(a.Grass, rng:NextNumber(0.74, 0.88)), { Cell = stud, Faces = "F", CanCollide = false, CastShadow = false })
		end
		x += w
	end
end

return G