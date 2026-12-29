-- Stone gate with a glowing surface. Faces -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Stone = Color3.fromRGB(110, 92, 150), Glow = Color3.fromRGB(150, 92, 255) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	local n = 11
	local center = V(0, y0 + H * 0.5, 0)
	for i = 0, n do
		params:Pause()
		local t = math.rad(-32) + math.rad(244) * i / n
		local p = center + V(math.cos(t) * W * 0.42, math.sin(t) * H * 0.42, 0)
		local even = i % 2 == 0
		U.part(out, V(W * 0.17, H * 0.21, D * (if even then 1 else 0.8)), CFrame.new(p) * CFrame.Angles(0, 0, t), U.shade(a.Stone, if even then 1.1 else 0.9))
		if even then
			U.part(out, V(W * 0.05, H * 0.05, D * 1.1), CFrame.new(p) * CFrame.Angles(0, 0, t + 0.78), a.Glow, { Material = Enum.Material.Neon })
		end
	end
	for i = 0, 2 do
		U.part(out, V(W * (1.02 - i * 0.14), H * 0.07, D * (2.2 - i * 0.45)), CFrame.new(0, y0 + H * (0.035 + i * 0.07), 0), U.shade(a.Stone, 0.8 + i * 0.12))
	end
	local face = U.part(out, V(D * 0.2, H * 0.74, H * 0.74), CFrame.new(center) * CFrame.Angles(0, math.rad(90), 0), a.Glow, { Shape = Enum.PartType.Cylinder, Material = Enum.Material.Neon, Transparency = 0.3, CanCollide = false })
	local swirl = Instance.new("ParticleEmitter")
	swirl.Color, swirl.LightEmission = ColorSequence.new(U.shade(a.Glow, 1.5)), 1
	swirl.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 0) })
	swirl.Rate, swirl.Lifetime, swirl.Speed = 18, NumberRange.new(1, 2), NumberRange.new(1, 4)
	swirl.SpreadAngle = Vector2.new(180, 180)
	swirl.Parent = face
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = a.Glow, 30, 0.7
	light.Parent = face
end

return G