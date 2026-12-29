-- Style: Round, Pine, Blossom, Birch or Cactus
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Style = "Round", Leaf = rgb(70, 176, 48), Trunk = rgb(112, 66, 40), Seed = 1 }

local LEAF = { CanCollide = false, CanQuery = false, CanTouch = false }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local cell = math.clamp(W / 12, 0.8, 1.5)
	local leaf = table.clone(LEAF) :: any
	leaf.Cell = cell
	local solid = { Cell = cell }
	local turn = CFrame.Angles(0, rng:NextInteger(0, 3) * math.pi / 2, 0)

	if a.Style == "Cactus" then
		local w = W * 0.3
		U.stand(out, V(w, H, w), CFrame.new(0, y0, 0), a.Leaf, solid)
		U.stand(out, V(w * 1.06, H * 0.05, w * 1.06), CFrame.new(0, y0 + H * 0.97, 0), U.shade(a.Leaf, 1.25), solid)
		for i, m in { 1, -1 } do
			local y = y0 + H * (if i == 1 then 0.34 else 0.5)
			U.part(out, V(W * 0.34, w * 0.72, w * 0.72), turn * CFrame.new(m * W * 0.28, y, 0), U.shade(a.Leaf, 0.92), solid)
			U.stand(out, V(w * 0.72, H * 0.28, w * 0.72), turn * CFrame.new(m * W * 0.4, y - w * 0.36, 0), U.shade(a.Leaf, 0.98), solid)
		end
		U.plus(out, CFrame.new(0, y0 + H * 1.03, 0), w * 0.5, H * 0.04, rgb(255, 104, 176), leaf)
		return
	end

	if a.Style == "Pine" then
		local trunk = H * 0.16
		U.stand(out, V(W * 0.16, trunk * 1.3, W * 0.16), CFrame.new(0, y0, 0), a.Trunk, solid)
		local tiers = 7
		local h = (H - trunk) / tiers
		for i = 0, tiers - 1 do
			params:Pause()
			-- wide and narrow tiers take turns, which gives the saw-tooth outline of a pixel tree
			local f = i / (tiers - 1)
			local w = W * (1 - f * 0.86) * (if i % 2 == 0 then 1 else 0.74)
			U.plus(out, CFrame.new(0, y0 + trunk + (i + 0.5) * h, 0) * turn, w, h * 1.02, U.shade(a.Leaf, 0.74 + f * 0.4 + (if i % 2 == 0 then 0 else 0.07)), leaf, 0.56)
		end
		return
	end

	local birch = a.Style == "Birch"
	local tw, trunk = W * (if birch then 0.11 else 0.15), H * 0.52
	local bark = if birch then rgb(236, 230, 216) else a.Trunk
	U.stand(out, V(tw, trunk, tw), CFrame.new(0, y0, 0), bark, solid)
	if birch then
		for i = 1, 4 do
			U.part(out, V(tw * 1.04, H * 0.018, tw * 0.6), CFrame.new(0, y0 + trunk * (i * 0.2 - 0.04), 0) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, tw * 0.23), rgb(52, 44, 50), { Cell = false, CanCollide = false })
		end
	else
		U.stand(out, V(tw * 1.9, H * 0.05, tw * 1.1), CFrame.new(0, y0, 0) * turn, U.shade(bark, 0.82), solid)
		U.part(out, V(W * 0.3, tw * 0.62, tw * 0.62), turn * CFrame.new(W * 0.15, y0 + H * 0.38, 0), U.shade(bark, 0.92), { Cell = cell, CanCollide = false })
	end
	-- clumps of three layers: dark below, bright on top, plus loose cubes on the outline
	local clumps = if birch
		then { { V(0, H * 0.78, 0), 0.34, 0.42 }, { V(W * 0.1, H * 0.56, W * 0.08), 0.24, 0.2 } }
		else { { V(0, H * 0.76, 0), 0.41, 0.44 }, { V(W * 0.26, H * 0.56, W * 0.04), 0.25, 0.26 }, { V(-W * 0.2, H * 0.6, -W * 0.14), 0.24, 0.24 } }
	for i, c in clumps do
		params:Pause()
		local w, h = W * c[2] * 2, H * c[3]
		local cf = CFrame.new(0, y0, 0) * turn * CFrame.new(c[1])
		U.plus(out, cf * CFrame.new(0, -h * 0.33, 0), w * 0.78, h * 0.3, U.shade(a.Leaf, 0.7), leaf)
		U.plus(out, cf, w, h * 0.38, a.Leaf, leaf)
		U.plus(out, cf * CFrame.new(0, h * 0.32, 0), w * 0.74, h * 0.28, U.shade(a.Leaf, 1.2), leaf)
		for _ = 1, if i == 1 then 5 else 2 do
			local ang = rng:NextNumber(0, 6.28)
			U.part(out, V(cell, cell, cell) * 2, cf * CFrame.new(math.cos(ang) * w * 0.42, rng:NextNumber(-0.24, 0.3) * h, math.sin(ang) * w * 0.42), U.shade(a.Leaf, rng:NextNumber(0.85, 1.3)), leaf)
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