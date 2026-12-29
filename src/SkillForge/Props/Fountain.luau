-- Round summoning dais: glowing pool, four lanterns and a floating crystal with light beams.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Stone = rgb(112, 122, 164), Water = rgb(70, 220, 255), Crystal = rgb(120, 246, 255), Gold = U.Gold, Beams = true }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local R, H, y0 = math.min(s.X, s.Z) / 2, s.Y, -s.Y / 2
	local cell = math.clamp(R / 9, 0.8, 1.6)
	local step = H * 0.055
	local solid = { Cell = cell }
	U.round(out, CFrame.new(0, y0 + step * 0.5, 0), R, step, cell, U.shade(a.Stone, 0.72), solid)
	U.round(out, CFrame.new(0, y0 + step * 1.5, 0), R * 0.86, step, cell, a.Stone, solid)
	params:Pause()
	U.round(out, CFrame.new(0, y0 + step * 2.2, 0), R * 0.72, step * 0.5, cell, a.Gold, { Cell = cell })
	U.round(out, CFrame.new(0, y0 + step * 2.4, 0), R * 0.64, step * 0.5, cell, a.Water, { Material = Enum.Material.Neon, Transparency = 0.15, CanCollide = false })
	U.round(out, CFrame.new(0, y0 + step * 2.75, 0), R * 0.34, step, cell, U.shade(a.Stone, 1.2), solid)
	U.plus(out, CFrame.new(0, y0 + step * 3.6, 0), R * 0.36, step * 0.8, a.Gold, solid)
	U.stand(out, V(R * 0.2, H * 0.12, R * 0.2), CFrame.new(0, y0 + step * 4, 0), U.shade(a.Stone, 0.9), solid)
	U.plus(out, CFrame.new(0, y0 + step * 4 + H * 0.13, 0), R * 0.3, step * 0.6, a.Gold, solid)
	for i = 0, 3 do
		params:Pause()
		local cf = CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0) * CFrame.new(0, y0 + step * 2, R * 0.76)
		local w = R * 0.13
		U.stand(out, V(w * 1.7, step, w * 1.7), cf, U.shade(a.Stone, 0.8), solid)
		U.stand(out, V(w, H * 0.3, w), cf, a.Stone, solid)
		U.stand(out, V(w * 1.25, step * 0.5, w * 1.25), cf * CFrame.new(0, H * 0.15, 0), a.Gold, { Cell = false })
		U.stand(out, V(w * 1.8, step * 0.6, w * 1.8), cf * CFrame.new(0, H * 0.3, 0), U.shade(a.Stone, 0.8), solid)
		U.stand(out, V(w * 1.2, w * 1.3, w * 1.2), cf * CFrame.new(0, H * 0.3 + step * 0.6, 0), a.Crystal, { Material = Enum.Material.Neon })
		U.stand(out, V(w * 1.9, step * 0.6, w * 1.9), cf * CFrame.new(0, H * 0.3 + step * 0.6 + w * 1.3, 0), U.shade(a.Stone, 1.15), solid)
	end
	local center = CFrame.new(0, y0 + H * 0.68, 0) * CFrame.Angles(0, math.rad(45), 0)
	U.gem(out, center, R * 0.4, H * 0.5, a.Crystal)
	for i = 0, 2 do
		local small = CFrame.new(0, y0 + H * (0.56 + i * 0.09), 0) * CFrame.Angles(0, i * 2.1, 0) * CFrame.new(R * 0.42, 0, 0)
		U.gem(out, small, R * 0.13, H * 0.16, a.Crystal)
	end
	local core = U.sparks(out, V(R * 1.1, 1, R * 1.1), CFrame.new(0, y0 + step * 3, 0), a.Crystal, 26)
	U.light(core, a.Crystal, R * 3, 0.8)
	if a.Beams then
		local at0 = Instance.new("Attachment")
		at0.Parent = core
		for i = 0, 3 do
			local at1 = Instance.new("Attachment")
			at1.Position = CFrame.Angles(0, i * math.pi / 2, 0) * V(R * 0.5, H * 2.6, 0)
			at1.Parent = core
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = at0, at1
			beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(a.Crystal), 1, 0
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) })
			beam.Width0, beam.Width1, beam.FaceCamera = R * 0.3, R * 0.7, true
			beam.Parent = core
		end
	end
end

return G