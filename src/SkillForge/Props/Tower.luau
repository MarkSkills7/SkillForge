-- Brick pillar carrying a floating crystal.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Brick = Color3.fromRGB(152, 110, 128), Crystal = Color3.fromRGB(255, 92, 224), Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local top = H * 0.68
	U.part(out, V(W, H * 0.07, W), CFrame.new(0, y0 + H * 0.035, 0), U.shade(a.Brick, 0.7))
	U.part(out, V(W * 0.68, top, W * 0.68), CFrame.new(0, y0 + top / 2, 0), U.shade(a.Brick, 0.62))
	local rows = math.max(4, math.round(top / (W * 0.24)))
	local rh = top * 0.92 / rows
	for r = 0, rows - 1 do
		params:Pause()
		for f = 0, 3 do
			local split = if (r + f) % 2 == 0 then { { -0.2, 0.34 }, { 0.18, 0.36 } } else { { -0.27, 0.2 }, { 0.02, 0.32 }, { 0.29, 0.16 } }
			for _, b in split do
				if rng:NextNumber() < 0.86 then
					U.part(out, V(b[2] * W, rh * 0.84, 0.4), CFrame.Angles(0, f * math.pi / 2, 0) * CFrame.new(b[1] * W, y0 + H * 0.07 + (r + 0.5) * rh, W * 0.36), U.shade(a.Brick, rng:NextNumber(0.86, 1.14)), U.Ghost)
				end
			end
		end
	end
	U.part(out, V(W * 0.96, H * 0.05, W * 0.96), CFrame.new(0, y0 + top + H * 0.02, 0), U.shade(a.Brick, 1.2))
	for i = 0, 3 do
		U.part(out, V(W * 0.24, H * 0.06, W * 0.24), CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(W * 0.36, y0 + top + H * 0.07, W * 0.36), U.shade(a.Brick, 1.05))
	end
	local gem = CFrame.new(0, y0 + H * 0.84, 0) * CFrame.Angles(0, 0.5, 0)
	local neon = { Material = Enum.Material.Neon, CanCollide = false }
	U.pyramid(out, gem, W * 0.44, H * 0.14, a.Crystal, neon)
	U.pyramid(out, gem * CFrame.Angles(math.pi, 0, 0), W * 0.44, H * 0.1, U.shade(a.Crystal, 0.8), neon)
	local core = U.part(out, V(1, 1, 1), gem, a.Crystal, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = a.Crystal, 26, 0.7
	light.Parent = core
end

return G