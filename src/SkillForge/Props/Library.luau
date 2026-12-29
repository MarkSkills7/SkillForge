-- Wooden platform with bookshelves, pillars and a rune wall. Open towards -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Wood = rgb(116, 50, 36), Stone = rgb(136, 126, 156), Glow = rgb(255, 84, 236), Gold = U.Gold, Seed = 1 }

local BOOKS = { rgb(236, 60, 72), rgb(255, 176, 46), rgb(66, 190, 92), rgb(64, 132, 255), rgb(176, 84, 240), rgb(244, 232, 206) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	-- two stone steps and a plank floor
	U.stand(out, V(W, H * 0.05, D), CFrame.new(0, y0, 0), U.shade(a.Stone, 0.72))
	U.stand(out, V(W * 0.96, H * 0.05, D * 0.88), CFrame.new(0, y0 + H * 0.05, D * 0.05), U.shade(a.Stone, 0.95))
	local floor = y0 + H * 0.1
	local n = math.max(3, math.round(D * 0.8 / 2))
	for i = 0, n - 1 do
		local d = D * 0.8 / n
		U.stand(out, V(W * 0.92, H * 0.03, d), CFrame.new(0, floor, D * 0.08 - D * 0.4 + (i + 0.5) * d), U.shade(a.Wood, rng:NextNumber(0.86, 1.2)))
	end
	floor += H * 0.03
	local back = D * 0.4
	local function shelf(x: number, w: number)
		local dark = U.shade(a.Wood, 0.66)
		local h = H * 0.56
		U.stand(out, V(w, h, 1), CFrame.new(x, floor, back + 0.6), dark)
		for _, m in { -1, 1 } do
			U.stand(out, V(0.9, h * 1.04, 3), CFrame.new(x + m * (w / 2 - 0.45), floor, back - 0.6), U.shade(a.Wood, 1.12))
		end
		for r = 0, 3 do
			U.stand(out, V(w, 0.6, 3), CFrame.new(x, floor + r * (h - 0.6) / 3, back - 0.6), U.shade(a.Wood, 1.12))
		end
		for r = 0, 2 do
			params:Pause()
			local px, y = x - w / 2 + 1.1, floor + r * (h - 0.6) / 3 + 0.6
			while px < x + w / 2 - 1.5 do
				local bw = rng:NextNumber(0.6, 1.1)
				if rng:NextNumber() < 0.9 then
					U.stand(out, V(bw * 0.92, h / 3 * rng:NextNumber(0.55, 0.78), 1.6), CFrame.new(px + bw / 2, y, back - 0.7), BOOKS[rng:NextInteger(1, #BOOKS)], { Cell = false, CanCollide = false, CastShadow = false })
				end
				px += bw
			end
		end
	end
	shelf(-W * 0.29, W * 0.26)
	shelf(W * 0.29, W * 0.26)
	-- rune wall
	local wall = U.stand(out, V(W * 0.2, H * 0.66, 2), CFrame.new(0, floor, back + 0.2), a.Stone)
	U.stand(out, V(W * 0.22, H * 0.03, 2.6), CFrame.new(0, floor + H * 0.66, back + 0.2), a.Gold, { Cell = false })
	for i, k in { 0.86, 0.6, 0.3 } do
		local ring = U.label(wall, "", nil, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.58), Size = UDim2.fromScale(k, k), Rotation = if i == 2 then 45 else 0 })
		local shape = Instance.new("UIAspectRatioConstraint")
		shape.Parent = ring
		local line = ring:FindFirstChildOfClass("UIStroke") :: UIStroke
		line.Color, line.Thickness, line.ApplyStrokeMode = U.shade(a.Glow, 1.2), 8, Enum.ApplyStrokeMode.Border
		if i ~= 2 then
			local round = Instance.new("UICorner")
			round.CornerRadius = UDim.new(1, 0)
			round.Parent = ring
		end
	end
	local gui = wall:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
	gui.LightInfluence, gui.Brightness = 0, 2.5
	U.light(wall, a.Glow, 22, 0.9)
	-- pillars
	for _, x in { -0.46, -0.13, 0.13, 0.46 } do
		params:Pause()
		local cf = CFrame.new(x * W, floor, back - 0.6)
		U.stand(out, V(2.6, H * 0.72, 2.6), cf, U.shade(a.Stone, rng:NextNumber(0.85, 0.98)), { Cell = 1.3 })
		U.stand(out, V(3.4, H * 0.04, 3.4), cf, U.shade(a.Stone, 0.7), { Cell = 1.7 })
		for _, y in { 0.1, 0.42, 0.68 } do
			U.stand(out, V(3, H * 0.025, 3), cf * CFrame.new(0, H * y, 0), a.Gold, { Cell = false })
		end
		U.gem(out, cf * CFrame.new(0, H * 0.8, 0) * CFrame.Angles(0, math.pi / 4, 0), 1.8, H * 0.13, a.Glow)
	end
	-- reading desks with open books
	for _, x in { -0.26, 0.26 } do
		local cf = CFrame.new(x * W, floor, -D * 0.06)
		U.stand(out, V(2, H * 0.03, 2), cf, a.Gold, { Cell = false })
		U.stand(out, V(1.2, H * 0.12, 1.2), cf, U.shade(a.Wood, 0.8), { Cell = 1.2 })
		U.stand(out, V(3.4, 0.5, 2.4), cf * CFrame.new(0, H * 0.12, 0) * CFrame.Angles(-0.3, 0, 0), U.shade(a.Wood, 1.2), { Cell = 1.2 })
		for _, m in { -1, 1 } do
			U.stand(out, V(1.4, 0.24, 1.8), cf * CFrame.new(m * 0.72, H * 0.12 + 0.52, 0) * CFrame.Angles(-0.3, 0, m * 0.12), rgb(255, 246, 224), { Cell = false, CanCollide = false })
		end
	end
	U.sparks(out, V(W * 0.7, 1, D * 0.5), CFrame.new(0, floor + 1, 0), a.Glow, 8)
end

return G