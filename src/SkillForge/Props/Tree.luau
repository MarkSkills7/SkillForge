-- Style: Round, Pine or Blossom
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Style = "Round", Leaf = Color3.fromRGB(74, 200, 78), Trunk = Color3.fromRGB(128, 80, 56), Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local leafProps = { CanCollide = false, CanQuery = false, CanTouch = false }
	if a.Style == "Pine" then
		local trunk = H * 0.2
		U.prism(out, CFrame.new(0, y0 + trunk / 2, 0), W * 0.09, trunk, 2, a.Trunk)
		for i = 0, 4 do
			params:Pause()
			local f = i / 4
			local r, h = W * (0.5 - f * 0.37), H * 0.2
			local y = y0 + trunk + H * 0.16 * i
			local cf = CFrame.new(0, y, 0) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
			U.prism(out, cf * CFrame.new(0, h * 0.18, 0), r, h * 0.36, 3, U.shade(a.Leaf, 0.72 + f * 0.1), leafProps)
			U.prism(out, cf * CFrame.new(0, h * 0.6, 0), r * 0.74, h * 0.5, 3, U.shade(a.Leaf, 0.92 + f * 0.16), leafProps)
		end
		U.pyramid(out, CFrame.new(0, y0 + H * 0.99, 0) * CFrame.Angles(0, 0.4, 0), W * 0.2, H * 0.1, U.shade(a.Leaf, 1.15), leafProps)
		return
	end
	local trunk = H * 0.46
	U.prism(out, CFrame.new(0, y0 + trunk / 2, 0), W * 0.075, trunk, 2, a.Trunk)
	U.prism(out, CFrame.new(0, y0 + H * 0.02, 0), W * 0.13, H * 0.05, 2, U.shade(a.Trunk, 0.85))
	local lean = rng:NextNumber(0, 6.28)
	U.part(out, V(W * 0.07, H * 0.26, W * 0.07), CFrame.new(0, y0 + H * 0.36, 0) * CFrame.Angles(0, lean, 0) * CFrame.Angles(0, 0, 0.75) * CFrame.new(0, H * 0.1, 0), a.Trunk, leafProps)
	-- three chunky clumps with a light cap; the big one also gets a dark skirt
	local clumps = {
		{ V(0, H * 0.72, 0), 0.4, 0.3 },
		{ CFrame.Angles(0, lean, 0) * V(-W * 0.24, 0, 0) + V(0, H * 0.57, 0), 0.27, 0.2 },
		{ CFrame.Angles(0, lean + 2.3, 0) * V(-W * 0.2, 0, 0) + V(0, H * 0.6, 0), 0.25, 0.18 },
	}
	for i, c in clumps do
		params:Pause()
		local r, h = W * c[2], H * c[3]
		local cf = CFrame.new(c[1] + V(0, y0, 0)) * CFrame.Angles(0, rng:NextNumber(0, 1.5), 0)
		local k = if i == 1 then 4 else 3
		U.prism(out, cf, r, h * 0.52, k, a.Leaf, leafProps)
		U.prism(out, cf * CFrame.new(0, h * 0.38, 0), r * 0.8, h * 0.26, k, U.shade(a.Leaf, 1.12), leafProps)
		if i == 1 then
			U.prism(out, cf * CFrame.new(0, -h * 0.36, 0), r * 0.84, h * 0.3, k, U.shade(a.Leaf, 0.74), leafProps)
			U.prism(out, cf * CFrame.new(0, h * 0.56, 0), r * 0.5, h * 0.14, 3, U.shade(a.Leaf, 1.24), leafProps)
		end
	end
	if a.Style == "Blossom" then
		local box = U.part(out, V(W * 0.8, 1, W * 0.8), CFrame.new(0, y0 + H * 0.6, 0), a.Leaf, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		local petals = Instance.new("ParticleEmitter")
		petals.Texture = ""
		petals.Color = ColorSequence.new(U.shade(a.Leaf, 1.2))
		petals.Size = NumberSequence.new(0.22)
		petals.Rate, petals.Lifetime = 2, NumberRange.new(4, 6)
		petals.Speed, petals.Acceleration = NumberRange.new(0.5, 1), V(0.6, -1.6, 0.3)
		petals.RotSpeed, petals.SpreadAngle = NumberRange.new(-120, 120), Vector2.new(180, 180)
		petals.Parent = box
	end
end

return G