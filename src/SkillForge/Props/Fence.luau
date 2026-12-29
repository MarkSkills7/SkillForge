-- Runs along X. Resize it and posts are added or removed.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Wood = rgb(214, 150, 92), Post = rgb(116, 66, 44) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local H, y0 = s.Y, -s.Y / 2
	local n = math.max(1, math.round(s.X / 5))
	local step = s.X / n
	for i = 0, n do
		local x = -s.X / 2 + i * step
		U.stand(out, V(1.2, H * 0.9, 1.2), CFrame.new(x, y0, 0), a.Post, { Cell = 1.2 })
		U.stand(out, V(1.6, H * 0.1, 1.6), CFrame.new(x, y0 + H * 0.9, 0), U.Gold, { Cell = 1.6 })
	end
	for _, y in { 0.34, 0.68 } do
		U.part(out, V(s.X, H * 0.17, 0.6), CFrame.new(0, y0 + H * y, 0), a.Wood, { Cell = H * 0.17 })
	end
end

return G