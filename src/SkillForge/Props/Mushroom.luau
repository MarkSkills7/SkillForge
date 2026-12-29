local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Cap = rgb(236, 48, 52), Stem = rgb(255, 238, 214), Dots = rgb(255, 255, 255), Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local solid = { Cell = W / 7 }
	U.stand(out, V(W * 0.36, H * 0.08, W * 0.36), CFrame.new(0, y0, 0), U.shade(a.Stem, 0.84), solid)
	U.stand(out, V(W * 0.26, H * 0.56, W * 0.26), CFrame.new(0, y0, 0), a.Stem, solid)
	U.plus(out, CFrame.new(0, y0 + H * 0.55, 0), W * 0.72, H * 0.06, U.shade(a.Stem, 0.8), solid)
	local tiers = { { 1, 0.64, 0.14 }, { 0.84, 0.78, 0.15 }, { 0.56, 0.92, 0.14 } }
	for i, t in tiers do
		U.plus(out, CFrame.new(0, y0 + H * t[2], 0), W * t[1], H * t[3], U.shade(a.Cap, 0.78 + i * 0.12), solid)
	end
	for i = 0, 5 do
		local t = tiers[i // 4 + 1]
		U.part(out, V(W * 0.15, H * 0.1, W * 0.05), CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(rng:NextNumber(-0.16, 0.16) * W, y0 + H * t[2], -W * t[1] * 0.5), a.Dots, { Cell = false, CanCollide = false })
	end
	U.stand(out, V(W * 0.17, H * 0.03, W * 0.17), CFrame.new(W * 0.06, y0 + H * 0.985, -W * 0.05), a.Dots, { Cell = false, CanCollide = false })
end

return G