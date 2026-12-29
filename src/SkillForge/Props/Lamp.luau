local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Post = Color3.fromRGB(64, 54, 104), Glow = Color3.fromRGB(255, 214, 120) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	U.prism(out, CFrame.new(0, y0 + H * 0.04, 0), W * 0.42, H * 0.08, 2, U.shade(a.Post, 0.8))
	U.prism(out, CFrame.new(0, y0 + H * 0.38, 0), W * 0.13, H * 0.64, 2, a.Post)
	U.prism(out, CFrame.new(0, y0 + H * 0.7, 0), W * 0.36, H * 0.03, 2, U.shade(a.Post, 1.3))
	local head = U.part(out, V(W * 0.5, H * 0.17, W * 0.5), CFrame.new(0, y0 + H * 0.8, 0), a.Glow, { Material = Enum.Material.Neon })
	for i = 0, 3 do
		U.part(out, V(W * 0.09, H * 0.18, W * 0.09), CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(W * 0.27, y0 + H * 0.8, W * 0.27), a.Post)
	end
	U.part(out, V(W * 0.8, H * 0.03, W * 0.8), CFrame.new(0, y0 + H * 0.9, 0), U.shade(a.Post, 1.3))
	U.pyramid(out, CFrame.new(0, y0 + H * 0.915, 0), W * 0.66, H * 0.085, a.Post)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = a.Glow, H * 2, 0.4
	light.Parent = head
end

return G