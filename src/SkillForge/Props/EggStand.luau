-- Pedestal for a hatchable egg. Tag its Stand part SkillForgeEgg (MapForge does this).
local CollectionService = game:GetService("CollectionService")
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Egg = "Meadow", Title = "Meadow Egg", Color = Color3.fromRGB(95, 208, 104), Stone = Color3.fromRGB(206, 200, 226) }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local R, H, y0 = math.min(s.X, s.Z) / 2, s.Y, -s.Y / 2
	U.prism(out, CFrame.new(0, y0 + H * 0.05, 0), R, H * 0.1, 4, U.shade(a.Stone, 0.72))
	U.prism(out, CFrame.new(0, y0 + H * 0.13, 0), R * 0.84, H * 0.08, 4, a.Color)
	U.prism(out, CFrame.new(0, y0 + H * 0.24, 0), R * 0.56, H * 0.18, 4, a.Stone)
	local stand = U.part(out, V(R * 1.2, H * 0.06, R * 1.2), CFrame.new(0, y0 + H * 0.36, 0), U.shade(a.Stone, 1.12), { Name = "Stand" })
	stand:SetAttribute("Egg", a.Egg)
	CollectionService:AddTag(stand, "SkillForgeEgg")
	U.disc(out, V(0, y0 + H * 0.395, 0), R * 0.5, 0.12, a.Color, { Material = Enum.Material.Neon, CanCollide = false })
	-- arch behind the egg
	for _, m in { -1, 1 } do
		U.part(out, V(R * 0.18, H * 0.74, R * 0.18), CFrame.new(m * R * 0.78, y0 + H * 0.45, R * 0.4), U.shade(a.Stone, 0.9))
		U.part(out, V(R * 0.26, H * 0.04, R * 0.26), CFrame.new(m * R * 0.78, y0 + H * 0.84, R * 0.4), a.Color, { Material = Enum.Material.Neon })
	end
	local sign = U.part(out, V(R * 2.1, H * 0.2, 0.7), CFrame.new(0, y0 + H * 0.95, R * 0.4), Color3.fromRGB(38, 26, 74))
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
	label.Font, label.Text, label.TextScaled, label.TextColor3 = Enum.Font.FredokaOne, a.Title, true, Color3.new(1, 1, 1)
	label.Parent = gui
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = a.Color, 14, 0.4
	light.Parent = stand
end

return G