-- Pedestal for a hatchable egg. Its Stand part has the tag SkillForgeEgg.
local CollectionService = game:GetService("CollectionService")
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Egg = "Meadow", Title = "Meadow Egg", Color = rgb(95, 208, 104), Stone = rgb(136, 126, 156) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local R, H, y0 = math.min(s.X, s.Z) / 2, s.Y, -s.Y / 2
	local cell = math.clamp(R / 5, 0.7, 1.4)
	local solid = { Cell = cell }
	local function at(y: number): CFrame
		return CFrame.new(0, y0 + H * y, 0)
	end
	U.round(out, at(0.04), R, H * 0.08, cell, U.shade(a.Stone, 0.68), solid)
	U.round(out, at(0.115), R * 0.84, H * 0.07, cell, U.shade(a.Stone, 0.95), solid)
	params:Pause()
	U.plus(out, at(0.165), R * 1.3, H * 0.03, U.Gold, { Cell = false })
	U.stand(out, V(R * 0.9, H * 0.16, R * 0.9), at(0.18), a.Color, solid)
	local stand = U.stand(out, V(R * 1.16, H * 0.06, R * 1.16), at(0.33), U.shade(a.Stone, 1.24), { Name = "Stand", Cell = R * 1.16 / 4 })
	stand:SetAttribute("Egg", a.Egg)
	CollectionService:AddTag(stand, "SkillForgeEgg")
	U.stand(out, V(R * 0.66, 0.14, R * 0.66), at(0.39), a.Color, { Material = Enum.Material.Neon, CanCollide = false })
	-- gate behind the egg
	for _, m in { -1, 1 } do
		local cf = CFrame.new(m * R * 0.8, y0 + H * 0.14, R * 0.46)
		U.stand(out, V(R * 0.28, H * 0.66, R * 0.28), cf, a.Stone, { Cell = R * 0.28 })
		for _, y in { 0.08, 0.5 } do
			U.stand(out, V(R * 0.35, H * 0.03, R * 0.35), cf * CFrame.new(0, H * y, 0), U.Gold, { Cell = false })
		end
		U.gem(out, cf * CFrame.new(0, H * 0.95, 0) * CFrame.Angles(0, math.pi / 4, 0), R * 0.22, H * 0.14, a.Color)
	end
	local sign = U.part(out, V(R * 2.1, H * 0.18, R * 0.24), CFrame.new(0, y0 + H * 0.88, R * 0.46), U.shade(a.Color, 0.5), { Cell = H * 0.09 })
	U.part(out, V(R * 2.2, H * 0.03, R * 0.3), sign.CFrame * CFrame.new(0, H * 0.1, 0), U.Gold, { Cell = false })
	U.part(out, V(R * 2.2, H * 0.03, R * 0.3), sign.CFrame * CFrame.new(0, -H * 0.1, 0), U.Gold, { Cell = false })
	U.label(sign, a.Title)
	U.light(stand, a.Color, 14, 0.6)
end

return G