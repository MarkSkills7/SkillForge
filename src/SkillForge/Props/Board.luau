-- Leaderboard. Faces -Z. Stat is Money, Time, PerSecond, or the name of any player attribute or
-- leaderstat. SkillForgeTops fills in the rows while the game runs. An empty Title takes the
-- title and colour from Settings.
local CollectionService = game:GetService("CollectionService")
local Settings = require(script.Parent.Parent.Settings)
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Stat = "Money", Title = "", Color = rgb(255, 196, 46), Wood = rgb(116, 50, 36), Drawn = 0 }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	local dark = U.shade(a.Wood, 0.7)
	local cell = math.clamp(W / 10, 0.8, 1.5)
	local solid = { Cell = cell }
	local title, color = a.Title, a.Color
	for _, t in Settings.Tops do
		if title == "" and t.Id == a.Stat then
			title, color = Settings.get("Boards", `{t.Id}Title`), Settings.get("Boards", `{t.Id}Color`)
		end
	end
	U.stand(out, V(W * 1.08, H * 0.06, D * 1.6), CFrame.new(0, y0, 0), dark, solid)
	U.stand(out, V(W * 0.9, H * 0.84, D * 0.5), CFrame.new(0, y0 + H * 0.06, D * 0.1), dark, solid)
	for _, m in { -1, 1 } do
		U.stand(out, V(W * 0.12, H * 0.92, D), CFrame.new(m * W * 0.46, y0 + H * 0.04, 0), a.Wood, solid)
		for _, y in { 0.2, 0.78 } do
			U.stand(out, V(W * 0.15, H * 0.03, D * 1.15), CFrame.new(m * W * 0.46, y0 + H * y, 0), U.Gold, { Cell = false })
		end
		U.stand(out, V(W * 0.16, H * 0.04, D * 1.2), CFrame.new(m * W * 0.46, y0 + H * 0.96, 0), U.shade(a.Wood, 1.3), solid)
	end
	U.stand(out, V(W * 0.84, H * 0.08, D), CFrame.new(0, y0 + H * 0.88, 0), a.Wood, solid)
	local screen = U.stand(out, V(W * 0.78, H * 0.76, 0.3), CFrame.new(0, y0 + H * 0.1, -D * 0.2), rgb(18, 14, 24), { Name = "Screen", Cell = false })
	screen:SetAttribute("Stat", a.Stat)
	if a.Title ~= "" then
		screen:SetAttribute("OwnTitle", true) -- Settings leave it alone
	end
	U.label(screen, if title == "" then string.upper(a.Stat) else title, color, { Name = "Title", Position = UDim2.fromScale(0.05, 0.015), Size = UDim2.fromScale(0.9, 0.12) })
	local function cellOf(name: string, text: string, tint: Color3, x: number, w: number, y: number, align: Enum.TextXAlignment)
		local label = U.label(screen, text, tint, { Name = name, Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(w, 0.056), TextXAlignment = align });
		(label:FindFirstChildOfClass("UIStroke") :: UIStroke).Thickness = 1.5
	end
	for i = 1, 10 do
		local y = 0.07 + i * 0.083
		local tint = if i <= 3 then color else Color3.new(1, 1, 1)
		if i % 2 == 1 then
			local band = U.label(screen, "", nil, { Name = "Band", Position = UDim2.fromScale(0.03, y - 0.011), Size = UDim2.fromScale(0.94, 0.078), BackgroundTransparency = 0.9, BackgroundColor3 = color, ZIndex = 0 });
			(band:FindFirstChildOfClass("UIStroke") :: UIStroke):Destroy()
		end
		cellOf(`Rank{i}`, tostring(i), tint, 0.04, 0.09, y, Enum.TextXAlignment.Center)
		cellOf(`Row{i}`, "-", tint, 0.25, 0.42, y, Enum.TextXAlignment.Left)
		cellOf(`Value{i}`, "", tint, 0.67, 0.28, y, Enum.TextXAlignment.Right)
		local head = Instance.new("ImageLabel")
		head.Name, head.BackgroundTransparency, head.Position, head.Size = `Head{i}`, 1, UDim2.fromScale(0.145, y - 0.008), UDim2.fromScale(0.09, 0.072)
		head.ScaleType = Enum.ScaleType.Fit
		head.Parent = screen:FindFirstChildOfClass("SurfaceGui")
	end
	local gui = screen:FindFirstChildOfClass("SurfaceGui") :: SurfaceGui
	gui.LightInfluence = 0
	CollectionService:AddTag(screen, "SkillForgeBoard")
end

return G
