-- A stretch of layered rock with a grass top. The front faces -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Rock = Color3.fromRGB(168, 84, 70), Grass = Color3.fromRGB(92, 208, 74), Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local n = math.max(2, math.round(s.X / 9))
	local w, y0 = s.X / n, -s.Y / 2
	for i = 1, n do
		params:Pause()
		local x = -s.X / 2 + (i - 0.5) * w
		local h = s.Y * rng:NextNumber(0.8, 1) - 1.6
		local d = s.Z * rng:NextNumber(0.8, 1)
		local y, tones = y0, { 0.7, 0.86, 1, 1.1 }
		for k = 1, 4 do
			local lh = h * ({ 0.3, 0.27, 0.24, 0.19 })[k]
			local ld = d * (1 - (k - 1) * 0.075) + rng:NextNumber(-0.4, 0.4)
			U.part(out, V(w + rng:NextNumber(0.3, 1.2), lh, ld), CFrame.new(x, y + lh / 2, s.Z / 2 - ld / 2) * CFrame.Angles(0, rng:NextNumber(-0.05, 0.05), 0), U.shade(a.Rock, tones[k] * rng:NextNumber(0.95, 1.05)))
			y += lh
		end
		-- grass lid with drips over the edge
		local gd = d * 0.78 + 1.4
		U.part(out, V(w + 1.3, 1.6, gd), CFrame.new(x, y + 0.8, s.Z / 2 - gd / 2), U.shade(a.Grass, rng:NextNumber(0.96, 1.06)))
		for k = 0, 2 do
			local dh = rng:NextNumber(0.8, 2.6)
			U.part(out, V(w / 3.4, dh, 0.8), CFrame.new(x + (k - 1) * w / 3, y - dh / 2 + 0.1, s.Z / 2 - gd + 0.4), U.shade(a.Grass, 0.86), U.Ghost)
		end
		if rng:NextNumber() < 0.6 then
			local r = rng:NextNumber(2, 4)
			U.part(out, V(r * 1.3, r, r), CFrame.new(x + rng:NextNumber(-w, w) * 0.3, y0 + r * 0.35, s.Z / 2 - d - r * 0.2) * CFrame.Angles(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 3), 0.2), U.shade(a.Rock, 0.92))
		end
	end
end

return G