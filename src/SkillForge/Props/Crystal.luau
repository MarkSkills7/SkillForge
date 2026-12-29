-- A cluster of glowing crystals on a rock.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Color = rgb(255, 84, 236), Rock = rgb(96, 84, 120), Count = 4, Glow = true, Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	local W, y0 = math.min(s.X, s.Z), -s.Y / 2
	local cell = math.clamp(W / 8, 0.6, 1.5)
	U.plus(out, CFrame.new(0, y0 + s.Y * 0.06, 0), W * 0.84, s.Y * 0.12, a.Rock, { Cell = cell })
	U.plus(out, CFrame.new(0, y0 + s.Y * 0.16, 0), W * 0.5, s.Y * 0.1, U.shade(a.Rock, 1.2), { Cell = cell })
	for i = 1, a.Count do
		params:Pause()
		local first = i == 1
		local h = s.Y * (if first then 0.74 else rng:NextNumber(0.3, 0.52))
		local w = W * (if first then 0.3 else rng:NextNumber(0.16, 0.22))
		local cf = CFrame.new(0, y0 + s.Y * 0.1, 0) * CFrame.Angles(0, i * 2.4 + rng:NextNumber(-0.4, 0.4), 0) * CFrame.new(if first then 0 else W * 0.24, 0, 0) * CFrame.Angles(0, 0, if first then 0.03 else -rng:NextNumber(0.18, 0.38))
		local color = U.shade(a.Color, rng:NextNumber(0.86, 1.1))
		-- a bright core with darker plates on it reads as cut glass
		U.stand(out, V(w, h, w), cf, color, { Material = Enum.Material.Neon })
		U.stand(out, V(w * 1.16, h * 0.96, w * 0.56), cf, U.shade(color, 0.72), { Cell = false })
		U.stand(out, V(w * 0.56, h * 0.96, w * 1.16), cf, U.shade(color, 0.72), { Cell = false })
		U.pyramid(out, cf * CFrame.new(0, h, 0), w, w * 1.3, U.shade(color, 1.15), U.Neon)
	end
	if a.Glow then
		U.light(U.sparks(out, V(W * 0.8, 1, W * 0.8), CFrame.new(0, 0, 0), a.Color, 5), a.Color, s.Y * 2.4, 0.6)
	end
end

return G