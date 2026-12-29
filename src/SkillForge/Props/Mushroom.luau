local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Cap = Color3.fromRGB(255, 86, 170), Stem = Color3.fromRGB(255, 240, 220), Dots = Color3.fromRGB(255, 226, 250), Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	U.prism(out, CFrame.new(0, y0 + H * 0.28, 0), W * 0.14, H * 0.56, 3, a.Stem)
	U.prism(out, CFrame.new(0, y0 + H * 0.05, 0), W * 0.2, H * 0.1, 3, U.shade(a.Stem, 0.88))
	U.prism(out, CFrame.new(0, y0 + H * 0.54, 0), W * 0.4, H * 0.06, 4, U.shade(a.Stem, 0.86))
	local rings = { { 0.5, 0.62, 0.14 }, { 0.44, 0.75, 0.13 }, { 0.32, 0.86, 0.1 }, { 0.17, 0.94, 0.08 } }
	for i, r in rings do
		U.prism(out, CFrame.new(0, y0 + H * r[2], 0), W * r[1], H * r[3], 4, U.shade(a.Cap, 0.84 + i * 0.08))
	end
	for i = 0, 6 do
		local ring = rings[i % 2 + 1]
		local cf = CFrame.Angles(0, i * 0.9 + rng:NextNumber(0, 0.3), 0) * CFrame.new(0, y0 + H * ring[2], W * ring[1])
		U.part(out, V(W * 0.12, H * 0.09, W * 0.07), cf, a.Dots, { Material = Enum.Material.Neon, CanCollide = false })
	end
end

return G