-- Stone pillar with gold rings and a floating crystal.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Brick = rgb(136, 126, 156), Crystal = rgb(255, 84, 236), Gold = U.Gold, Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2
	local solid = { Cell = W / 5 }
	local top = H * 0.74
	U.stand(out, V(W, H * 0.06, W), CFrame.new(0, y0, 0), U.shade(a.Brick, 0.66), solid)
	local rows = math.max(4, math.round(top / (W * 0.3)))
	local h = (top - H * 0.06) / rows
	for r = 0, rows - 1 do
		params:Pause()
		-- each row is two bricks, turned a quarter from the row below
		local cf = CFrame.new(0, y0 + H * 0.06 + r * h, 0) * CFrame.Angles(0, r % 2 * math.pi / 2, 0)
		for _, m in { -1, 1 } do
			local w = W * (0.7 + rng:NextInteger(0, 2) * 0.03)
			U.stand(out, V(w, h, w / 2), cf * CFrame.new(0, 0, m * w / 4), U.shade(a.Brick, rng:NextNumber(0.8, 1.16)), solid)
		end
	end
	for _, y in { 0.16, 0.46, 0.7 } do
		U.stand(out, V(W * 0.84, H * 0.03, W * 0.84), CFrame.new(0, y0 + H * y, 0), a.Gold, { Cell = false })
	end
	U.stand(out, V(W, H * 0.05, W), CFrame.new(0, y0 + top, 0), U.shade(a.Brick, 1.2), solid)
	local gem = CFrame.new(0, y0 + H * 0.88, 0) * CFrame.Angles(0, math.pi / 4, 0)
	U.gem(out, gem, W * 0.5, H * 0.18, a.Crystal)
	U.light(U.sparks(out, V(W * 0.6, 1, W * 0.6), gem, a.Crystal, 4), a.Crystal, 24, 0.8)
end

return G