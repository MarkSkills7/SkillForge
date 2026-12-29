-- Stone lantern.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Post = rgb(96, 98, 140), Glow = rgb(255, 206, 96), Gold = U.Gold }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local solid = { Cell = W / 3 }
	local function at(y: number): CFrame
		return CFrame.new(0, y0 + H * y, 0)
	end
	U.stand(out, V(W * 0.86, H * 0.07, W * 0.86), at(0), U.shade(a.Post, 0.7), solid)
	U.stand(out, V(W * 0.6, H * 0.05, W * 0.6), at(0.07), U.shade(a.Post, 0.9), solid)
	U.stand(out, V(W * 0.34, H * 0.5, W * 0.34), at(0.12), a.Post, solid)
	U.stand(out, V(W * 0.44, H * 0.035, W * 0.44), at(0.3), a.Gold, { Cell = false })
	U.stand(out, V(W * 0.8, H * 0.05, W * 0.8), at(0.62), U.shade(a.Post, 0.8), solid)
	local head = U.stand(out, V(W * 0.52, H * 0.18, W * 0.52), at(0.67), a.Glow, { Material = Enum.Material.Neon })
	for i = 0, 3 do
		U.stand(out, V(W * 0.13, H * 0.18, W * 0.13), at(0.67) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(W * 0.3, 0, W * 0.3), a.Post, { Cell = false })
	end
	U.stand(out, V(W, H * 0.05, W), at(0.85), U.shade(a.Post, 0.8), solid)
	U.stand(out, V(W * 0.7, H * 0.045, W * 0.7), at(0.9), a.Post, solid)
	U.stand(out, V(W * 0.3, H * 0.055, W * 0.3), at(0.945), a.Gold, { Cell = false })
	U.light(head, a.Glow, H * 2, 0.6)
end

return G