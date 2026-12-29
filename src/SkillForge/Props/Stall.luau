-- Market stall with a striped awning. The counter faces -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local G = {}
G.Attributes = { Main = Color3.fromRGB(255, 104, 195), Stripe = Color3.fromRGB(255, 255, 255), Wood = Color3.fromRGB(176, 112, 70), Title = "SHOP" }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	U.part(out, V(W, 0.6, D), CFrame.new(0, y0 + 0.3, 0), U.shade(a.Wood, 0.75))
	U.part(out, V(W * 0.9, H * 0.6, 0.6), CFrame.new(0, y0 + H * 0.3, D * 0.42), U.shade(a.Wood, 0.9))
	U.part(out, V(W * 0.92, H * 0.26, 1.6), CFrame.new(0, y0 + H * 0.13 + 0.6, -D * 0.3), a.Wood)
	U.part(out, V(W * 0.98, 0.5, 2.5), CFrame.new(0, y0 + H * 0.26 + 0.8, -D * 0.3), U.shade(a.Wood, 1.25))
	for i = 0, 4 do
		U.part(out, V(W * 0.02, H * 0.2, 0.2), CFrame.new((i - 2) * W * 0.18, y0 + H * 0.14 + 0.6, -D * 0.3 - 0.85), U.shade(a.Wood, 0.72))
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			U.part(out, V(0.8, H * 0.7, 0.8), CFrame.new(x * W * 0.45, y0 + H * 0.35, z * D * 0.42), U.shade(a.Wood, 0.82))
		end
	end
	local n = 8
	local slope = math.rad(18)
	for i = 1, n do
		params:Pause()
		local x = -W * 0.54 + (i - 0.5) * W * 1.08 / n
		local color = if i % 2 == 0 then a.Stripe else a.Main
		U.part(out, V(W * 1.08 / n, 0.5, D * 1.2), CFrame.new(x, y0 + H * 0.74, -D * 0.04) * CFrame.Angles(-slope, 0, 0), color)
		local edge = CFrame.new(x, y0 + H * 0.74, -D * 0.04) * CFrame.Angles(-slope, 0, 0) * CFrame.new(0, 0, -D * 0.6)
		U.part(out, V(0.5, W * 1.08 / n, W * 1.08 / n), CFrame.new(edge.Position) * CFrame.Angles(0, math.rad(90), 0), color, { Shape = Enum.PartType.Cylinder, CanCollide = false })
	end
	local sign = U.part(out, V(W * 0.62, H * 0.2, 0.8), CFrame.new(0, y0 + H * 0.95, -D * 0.22), U.shade(a.Main, 0.8))
	U.part(out, V(W * 0.66, H * 0.23, 0.6), CFrame.new(0, y0 + H * 0.95, -D * 0.22 + 0.25), Color3.fromRGB(38, 26, 74))
	for _, x in { -1, 1 } do
		U.part(out, V(0.5, H * 0.24, 0.5), CFrame.new(x * W * 0.24, y0 + H * 0.82, -D * 0.2), U.shade(a.Wood, 0.8))
	end
	local gui = Instance.new("SurfaceGui")
	gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
	gui.Parent = sign
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
	label.Font, label.Text, label.TextScaled = Enum.Font.FredokaOne, a.Title, true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Color = 5, Color3.fromRGB(28, 17, 64)
	stroke.Parent = label
end

return G