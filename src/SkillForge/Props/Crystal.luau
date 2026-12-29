-- A cluster of glowing crystals.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Color = Color3.fromRGB(196, 84, 255), Count = 4, Glow = true, Seed = 1 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local rng = Random.new(a.Seed)
	for i = 1, a.Count do
		params:Pause()
		local first = i == 1
		local h = s.Y * (if first then 0.8 else rng:NextNumber(0.34, 0.58))
		local w = math.min(s.X, s.Z) * (if first then 0.3 else rng:NextNumber(0.15, 0.22))
		local ang = i * 2.4 + rng:NextNumber(-0.4, 0.4)
		local cf = CFrame.new(0, -s.Y / 2, 0) * CFrame.Angles(0, ang, 0) * CFrame.new(if first then 0 else s.X * 0.22, 0, 0) * CFrame.Angles(0, 0, if first then 0.04 else -rng:NextNumber(0.2, 0.42))
		local color = U.shade(a.Color, rng:NextNumber(0.85, 1.12))
		U.part(out, V(w, h, w), cf * CFrame.new(0, h / 2, 0), color, { Material = Enum.Material.Neon, Transparency = 0.06 })
		U.part(out, V(w * 1.14, h * 0.94, w * 0.62), cf * CFrame.new(0, h * 0.47, 0), U.shade(color, 0.7))
		U.part(out, V(w * 0.62, h * 0.94, w * 1.14), cf * CFrame.new(0, h * 0.47, 0), U.shade(color, 0.7))
		U.pyramid(out, cf * CFrame.new(0, h, 0), w, w * 1.3, U.shade(color, 1.15), { Material = Enum.Material.Neon })
	end
	if a.Glow then
		local core = U.part(out, V(1, 1, 1), CFrame.new(), a.Color, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness, light.Shadows = a.Color, math.clamp(s.Y * 2.4, 8, 40), 0.5, false
		light.Parent = core
		local dust = Instance.new("ParticleEmitter")
		dust.Color, dust.LightEmission = ColorSequence.new(U.shade(a.Color, 1.3)), 1
		dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.28), NumberSequenceKeypoint.new(1, 0) })
		dust.Rate, dust.Lifetime, dust.Speed = 5, NumberRange.new(1.5, 3), NumberRange.new(1, 2.4)
		dust.SpreadAngle = Vector2.new(50, 50)
		dust.Parent = core
	end
end

return G