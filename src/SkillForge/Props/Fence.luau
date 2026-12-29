-- Runs along X. Resize it and posts are added or removed.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Wood = Color3.fromRGB(232, 190, 140), Post = Color3.fromRGB(168, 108, 70) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local H, y0 = s.Y, -s.Y / 2
	local n = math.max(1, math.round(s.X / 5))
	local step = s.X / n
	for i = 0, n do
		local x = -s.X / 2 + i * step
		U.part(out, V(0.9, H * 0.86, 0.9), CFrame.new(x, y0 + H * 0.43, 0), a.Post)
		U.pyramid(out, CFrame.new(x, y0 + H * 0.86, 0), 1.1, H * 0.14, U.shade(a.Post, 1.2))
	end
	for _, y in { 0.34, 0.66 } do
		U.part(out, V(s.X, H * 0.14, 0.4), CFrame.new(0, y0 + H * y, 0), a.Wood)
	end
end

return G