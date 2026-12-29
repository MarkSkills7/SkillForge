-- Tiered fountain with a crystal and light beams.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Stone = Color3.fromRGB(196, 190, 214), Water = Color3.fromRGB(74, 226, 255), Crystal = Color3.fromRGB(130, 255, 246), Beams = true }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local R, H, y0 = math.min(s.X, s.Z) / 2, s.Y, -s.Y / 2
	local neon = Enum.Material.Neon
	local function ring(y: number, r: number, h: number, thick: number, n: number, color: Color3)
		local len = 2 * r * math.tan(math.pi / n) + 0.05
		for i = 0, n - 1 do
			U.part(out, V(len, h, thick), CFrame.new(0, y, 0) * CFrame.Angles(0, i * 2 * math.pi / n, 0) * CFrame.new(0, 0, r - thick / 2), if i % 2 == 0 then color else U.shade(color, 0.93))
		end
	end
	local dark = U.shade(a.Stone, 0.72)
	U.prism(out, CFrame.new(0, y0 + H * 0.02, 0), R, H * 0.04, 6, dark)
	ring(y0 + H * 0.1, R * 0.9, H * 0.14, R * 0.12, 12, a.Stone)
	ring(y0 + H * 0.18, R * 0.94, H * 0.04, R * 0.2, 12, U.shade(a.Stone, 1.14))
	U.disc(out, V(0, y0 + H * 0.13, 0), R * 0.82, 0.3, a.Water, { Material = neon, Transparency = 0.25, CanCollide = false })
	params:Pause()
	U.prism(out, CFrame.new(0, y0 + H * 0.22, 0), R * 0.2, H * 0.32, 4, dark)
	U.prism(out, CFrame.new(0, y0 + H * 0.38, 0), R * 0.46, H * 0.05, 4, a.Stone)
	ring(y0 + H * 0.43, R * 0.48, H * 0.06, R * 0.07, 8, U.shade(a.Stone, 1.14))
	U.disc(out, V(0, y0 + H * 0.42, 0), R * 0.42, 0.25, a.Water, { Material = neon, Transparency = 0.25, CanCollide = false })
	for i = 0, 3 do
		-- water falling from the upper bowl
		U.part(out, V(R * 0.16, H * 0.29, 0.18), CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0) * CFrame.new(0, y0 + H * 0.285, R * 0.52), a.Water, { Material = neon, Transparency = 0.4, CanCollide = false })
	end
	local w = R * 0.24
	local gem = CFrame.new(0, y0 + H * 0.62, 0) * CFrame.Angles(0, math.rad(45), 0)
	U.pyramid(out, gem, w * 1.3, H * 0.3, a.Crystal, { Material = neon })
	U.pyramid(out, gem * CFrame.Angles(math.pi, 0, 0), w * 1.3, H * 0.16, U.shade(a.Crystal, 0.85), { Material = neon })
	params:Pause()
	local core = U.part(out, V(1, 1, 1), CFrame.new(0, y0 + H * 0.62, 0), a.Crystal, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = a.Crystal, R * 3.2, 0.7
	light.Parent = core
	local spray = Instance.new("ParticleEmitter")
	spray.Color, spray.LightEmission = ColorSequence.new(a.Water, a.Crystal), 1
	spray.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	spray.Rate, spray.Lifetime, spray.Speed = 34, NumberRange.new(1, 1.6), NumberRange.new(9, 13)
	spray.Acceleration, spray.SpreadAngle = V(0, -18, 0), Vector2.new(28, 28)
	spray.Parent = core
	if a.Beams then
		for i = 0, 3 do
			local at0, at1 = Instance.new("Attachment"), Instance.new("Attachment")
			at0.Position = V(0, 0, 0)
			local dir = CFrame.Angles(0, i * math.pi / 2, 0) * V(R * 0.7, H * 2.6, 0)
			at1.Position = dir
			at0.Parent, at1.Parent = core, core
			local beam = Instance.new("Beam")
			beam.Attachment0, beam.Attachment1 = at0, at1
			beam.Color, beam.LightEmission, beam.LightInfluence = ColorSequence.new(a.Crystal), 1, 0
			beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.72), NumberSequenceKeypoint.new(1, 1) })
			beam.Width0, beam.Width1, beam.FaceCamera = R * 0.16, R * 0.7, true
			beam.Parent = core
		end
	end
end

return G