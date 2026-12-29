--[[
	UIKit - chunky game UI that matches the icon set.

		local gui = UIKit.screen("Shop")
		UIKit.button({ Text = "Buy", Icon = "Coin", Color = "Green", Parent = gui, OnClick = buy })
		local panel, body = UIKit.panel({ Title = "Shop", Icon = "Shop", Parent = gui })

	Sizes are pixels at 1280x720 and scale with the screen.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")

local Icons = require(script.Parent.Icons)

local UIKit = {}

local INK = Color3.fromRGB(28, 17, 64)
local FONT = Font.fromEnum(Enum.Font.FredokaOne)

local function rgb(hex: string): Color3
	return Color3.fromHex(hex)
end

-- { light, base, deep }
UIKit.Colors = {
	Purple = { rgb("C79BFF"), rgb("8F4DFF"), rgb("5E23CF") },
	Green = { rgb("A6F57C"), rgb("3FCF5A"), rgb("139A58") },
	Red = { rgb("FF9AA0"), rgb("F5405C"), rgb("B91748") },
	Blue = { rgb("9AD4FF"), rgb("3D8BFF"), rgb("2450CF") },
	Orange = { rgb("FFD07A"), rgb("FF9527"), rgb("DB540F") },
	Gold = { rgb("FFF09A"), rgb("FFC928"), rgb("EF8E08") },
	Pink = { rgb("FFC0E8"), rgb("FF68C3"), rgb("CF2A98") },
	Cyan = { rgb("BDF8FF"), rgb("36C9FF"), rgb("1584E0") },
	Gray = { rgb("D6DAEE"), rgb("9AA1C4"), rgb("666C96") },
	Dark = { rgb("5A4E94"), rgb("3B2F70"), rgb("271C52") },
}
UIKit.Ink = INK
UIKit.Font = FONT

local function new(class: string, props: { [string]: any }): any
	local inst = Instance.new(class)
	local parent = props.Parent
	for k, v in props do
		if k ~= "Parent" then
			(inst :: any)[k] = v
		end
	end
	inst.Parent = parent
	return inst
end
UIKit.new = new

local function corner(parent: Instance, r: number)
	new("UICorner", { CornerRadius = UDim.new(0, r), Parent = parent })
end

local function gradient(parent: Instance, c: { Color3 }, rotation: number?)
	return new("UIGradient", {
		Rotation = rotation or 90, Parent = parent,
		Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, c[1]), ColorSequenceKeypoint.new(0.45, c[2]), ColorSequenceKeypoint.new(1, c[3]) }),
	})
end

local function tween(inst: Instance, time: number, goal: { [string]: any }, style: Enum.EasingStyle?)
	local t = TweenService:Create(inst, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal)
	t:Play()
	return t
end
UIKit.tween = tween

function UIKit.text(props: { [string]: any }): TextLabel
	local p = table.clone(props)
	local stroke = p.Stroke
	p.Stroke = nil
	p.FontFace = p.FontFace or FONT
	p.BackgroundTransparency = 1
	p.TextColor3 = p.TextColor3 or Color3.new(1, 1, 1)
	p.TextSize = p.TextSize or 24
	local label = new("TextLabel", p)
	if stroke ~= 0 then
		new("UIStroke", { Thickness = stroke or 2.5, Color = INK, LineJoinMode = Enum.LineJoinMode.Round, Parent = label })
	end
	return label
end

-- A ScreenGui whose contents scale with the viewport.
function UIKit.screen(name: string, order: number?): (Frame, ScreenGui)
	local gui = new("ScreenGui", {
		Name = name, ResetOnSpawn = false, DisplayOrder = order or 0, ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets, Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui"),
	})
	local root = new("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = gui })
	local scale = new("UIScale", { Parent = root })
	local function fit()
		local v = gui.AbsoluteSize
		if v.X < 1 or v.Y < 1 then
			return
		end
		local k = math.clamp(math.min(v.X / 1280, v.Y / 720), 0.5, 2.2)
		scale.Scale = k
		root.Size = UDim2.fromScale(1 / k, 1 / k)
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
	return root, gui
end

-- An ink block with a coloured face on top. Returns the outer frame and the face.
function UIKit.slab(o: any): (any, Frame)
	local colors = UIKit.Colors[o.Color or "Purple"]
	local r, depth, line = o.Radius or 16, o.Depth or 6, o.Line or 4
	local outer = new(o.Class or "Frame", {
		Name = o.Name or "Slab", BackgroundColor3 = INK, Size = o.Size, Position = o.Position or UDim2.new(), AnchorPoint = o.AnchorPoint or Vector2.zero,
		LayoutOrder = o.LayoutOrder or 0, ZIndex = o.ZIndex or 1, Parent = o.Parent, BorderSizePixel = 0,
	})
	if outer:IsA("GuiButton") then
		outer.AutoButtonColor = false
		outer.Text = ""
	end
	corner(outer, r + line)
	local face = new("Frame", { Name = "Face", BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Position = UDim2.fromOffset(line, line), Size = UDim2.new(1, -line * 2, 1, -line * 2 - depth), Parent = outer })
	corner(face, r)
	gradient(face, if o.Flat then { colors[2], colors[2], colors[2] } else colors)
	if not o.Flat and o.Shine ~= false then
		local shine = new("Frame", { Name = "Shine", BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.72, Position = UDim2.new(0, 6, 0, 4), Size = UDim2.new(1, -12, 0.36, 0), Parent = face })
		corner(shine, math.max(4, r - 5))
	end
	return outer, face
end

-- Hover and press animation for any slab button. SkillForgeUI uses it for buttons saved in a place.
local function pressable(button: GuiButton, face: Frame, depth: number, onClick: any)
	local rest = face.Position
	local scale = button:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = button })
	scale.Scale = 1
	local function up()
		tween(face, 0.12, { Position = rest }, Enum.EasingStyle.Back)
	end
	button.MouseEnter:Connect(function()
		tween(scale, 0.12, { Scale = 1.05 }, Enum.EasingStyle.Back)
	end)
	button.MouseLeave:Connect(function()
		tween(scale, 0.12, { Scale = 1 })
		up()
	end)
	button.MouseButton1Down:Connect(function()
		tween(face, 0.05, { Position = rest + UDim2.fromOffset(0, depth * 0.8) })
	end)
	button.MouseButton1Up:Connect(up)
	button.Activated:Connect(function()
		if onClick then
			onClick(button)
		end
	end)
end
UIKit.pressable = pressable

-- One-line text box. OnChange runs when the player leaves the box. Text that other players
-- will see has to go through TextService filtering on the server first.
function UIKit.input(o: any): TextBox
	local _, face = UIKit.slab({ Name = o.Name or "Input", Color = "Dark", Flat = true, Size = o.Size or UDim2.fromOffset(200, 44), Position = o.Position, AnchorPoint = o.AnchorPoint, LayoutOrder = o.LayoutOrder, Parent = o.Parent, Radius = 12, Depth = 0, Line = 3 })
	local box = new("TextBox", { Name = "Box", BackgroundTransparency = 1, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), FontFace = FONT, TextSize = o.TextSize or 20, TextColor3 = Color3.new(1, 1, 1), PlaceholderColor3 = rgb("A79DD6"), PlaceholderText = o.Placeholder or "", Text = o.Text or "", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 2, Parent = face })
	if o.OnChange then
		box.FocusLost:Connect(function()
			o.OnChange(box.Text)
		end)
	end
	return box
end

function UIKit.button(o: any): TextButton
	local h = if o.Size then o.Size.Y.Offset else 64
	local button, face = UIKit.slab({
		Class = "TextButton", Name = o.Name or o.Text or "Button", Color = o.Color or "Green", Size = o.Size or UDim2.fromOffset(200, 64),
		Position = o.Position, AnchorPoint = o.AnchorPoint, LayoutOrder = o.LayoutOrder, Parent = o.Parent, Radius = o.Radius,
	})
	local row = new("Frame", { Name = "Row", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = face })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	if o.Icon then
		Icons.label(o.Icon, { Size = UDim2.fromOffset(h * 0.66, h * 0.66), LayoutOrder = 1, Parent = row })
	end
	if o.Text then
		UIKit.text({ Name = "Label", Text = o.Text, TextSize = o.TextSize or h * 0.42, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.new(0, 0, 1, 0), LayoutOrder = 2, Parent = row })
	end
	pressable(button, face, 6, o.OnClick)
	return button
end

-- Square menu button with a caption and an optional red badge.
function UIKit.iconButton(o: any): TextButton
	local s = o.Pixels or 84
	local button, face = UIKit.slab({ Class = "TextButton", Name = o.Name or o.Text or o.Icon, Color = o.Color or "Purple", Size = UDim2.fromOffset(s, s + 4), Position = o.Position, AnchorPoint = o.AnchorPoint, LayoutOrder = o.LayoutOrder, Parent = o.Parent, Radius = 20 })
	Icons.label(o.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, if o.Text then 0.42 else 0.5), Size = UDim2.fromScale(0.82, 0.82), ZIndex = 2, Parent = face })
	if o.Text then
		UIKit.text({ Name = "Label", Text = o.Text, TextSize = s * 0.25, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 6), Size = UDim2.new(1, 20, 0, s * 0.3), ZIndex = 3, Parent = face })
	end
	local badge = new("Frame", { Name = "Badge", Visible = false, BackgroundColor3 = rgb("F5304F"), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -6, 0, 6), Size = UDim2.fromOffset(28, 28), ZIndex = 4, Parent = button })
	corner(badge, 14)
	new("UIStroke", { Thickness = 3, Color = INK, Parent = badge })
	UIKit.text({ Name = "Count", Text = "", TextSize = 18, Size = UDim2.fromScale(1, 1), ZIndex = 5, Stroke = 0, Parent = badge })
	pressable(button, face, 6, o.OnClick)
	return button
end

function UIKit.setBadge(button: any, count: number)
	button.Badge.Visible = count > 0
	button.Badge.Count.Text = if count > 99 then "99+" else tostring(count)
end

local SUFFIX = { "", "K", "M", "B", "T", "Qa", "Qi" }
function UIKit.short(n: number): string
	local i = 1
	while n >= 1000 and i < #SUFFIX do
		n /= 1000
		i += 1
	end
	return if i == 1 then tostring(math.floor(n)) else (string.gsub(string.format("%.1f", math.floor(n * 10) / 10), "%.0$", "")) .. SUFFIX[i]
end

-- Currency pill. Returns the frame and a function that animates to a new value.
function UIKit.currency(o: any): (Frame, (number) -> ())
	local pill, face = UIKit.slab({ Name = o.Icon, Color = "Dark", Flat = true, Size = o.Size or UDim2.fromOffset(190, 56), Position = o.Position, AnchorPoint = o.AnchorPoint, LayoutOrder = o.LayoutOrder, Parent = o.Parent, Radius = 22, Depth = 4 })
	local icon = Icons.label(o.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 16, 0.5, 0), Size = UDim2.fromOffset(66, 66), ZIndex = 3, Parent = face })
	local label = UIKit.text({ Name = "Amount", Text = "0", TextSize = 28, Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -60, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = face })
	local shown, token = 0, 0
	return pill, function(value: number)
		token += 1
		local mine, from = token, shown
		if value > from then
			icon.Size = UDim2.fromOffset(78, 78)
			tween(icon, 0.3, { Size = UDim2.fromOffset(66, 66) }, Enum.EasingStyle.Back)
		end
		task.spawn(function()
			for i = 1, 12 do
				if mine ~= token then
					return
				end
				shown = from + (value - from) * i / 12
				label.Text = UIKit.short(shown)
				task.wait()
			end
		end)
	end
end

-- Size of a frame in unscaled pixels, with every UIScale above it taken out.
function UIKit.room(frame: any): Vector2
	local k, at = 1, frame
	while at and at:IsA("GuiBase2d") do
		local s = at:FindFirstChildOfClass("UIScale")
		if s then
			k *= s.Scale
		end
		at = at.Parent
	end
	return frame.AbsoluteSize / k
end

-- Shrinks everything in a ScreenGui on small screens. Anchors keep their place.
function UIKit.fitScreen(gui: ScreenGui)
	local scale = gui:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = gui })
	local function fit()
		local v = gui.AbsoluteSize
		if v.X > 1 and v.Y > 1 then
			scale.Scale = math.clamp(math.min(v.X / 1100, v.Y / 600), 0.5, 1)
		end
	end
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	fit()
end

-- Window with a title bar. Returns the window, the body frame, and a function to show or hide it.
function UIKit.panel(o: any): (Frame, Frame, (boolean) -> ())
	local size = o.Size or UDim2.fromOffset(760, 500)
	local window = new("Frame", { Name = o.Title or "Panel", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = o.Position or UDim2.fromScale(0.5, 0.52), Size = size, Visible = false, ZIndex = o.ZIndex or 10, Parent = o.Parent })
	local scale = new("UIScale", { Scale = 0.7, Parent = window })
	local back, face = UIKit.slab({ Name = "Back", Color = o.Color or "Purple", Size = UDim2.fromScale(1, 1), Radius = 28, Depth = 8, Line = 5, Shine = false, Parent = window })
	back.Active = true
	local body = new("Frame", { Name = "Body", BackgroundColor3 = rgb("F4EFFF"), BorderSizePixel = 0, Position = UDim2.fromOffset(14, 62), Size = UDim2.new(1, -28, 1, -76), ZIndex = 2, Parent = face })
	corner(body, 20)
	new("UIStroke", { Thickness = 4, Color = INK, Parent = body })
	if o.Icon then
		Icons.label(o.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(38, 24), Size = UDim2.fromOffset(96, 96), Rotation = -8, ZIndex = 4, Parent = face })
	end
	UIKit.text({ Name = "Title", Text = o.Title or "", TextSize = 38, Stroke = 4, Position = UDim2.fromOffset(if o.Icon then 92 else 24, 6), Size = UDim2.new(1, -180, 0, 50), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = face })
	local open = false
	-- on narrow screens the window shrinks until it fits
	local function fitted(): number
		local parent = window.Parent :: any
		if not parent or not parent:IsA("GuiBase2d") or parent.AbsoluteSize.X < 1 then
			return 1
		end
		local room = UIKit.room(parent)
		return math.min(1, room.X * 0.94 / (size.X.Scale * room.X + size.X.Offset), room.Y * 0.94 / (size.Y.Scale * room.Y + size.Y.Offset))
	end
	if o.Parent and o.Parent:IsA("GuiBase2d") then
		o.Parent:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
			task.defer(function()
				if open then
					scale.Scale = fitted()
				end
			end)
		end)
	end
	local function show(visible: boolean)
		if visible == open then
			return
		end
		open = visible
		if visible then
			window.Visible = true
			local full = fitted()
			scale.Scale = full * 0.7
			tween(scale, 0.25, { Scale = full }, Enum.EasingStyle.Back)
		else
			local t = tween(scale, 0.12, { Scale = scale.Scale * 0.7 })
			t.Completed:Once(function()
				if not open then
					window.Visible = false
				end
			end)
		end
		if o.OnToggle then
			o.OnToggle(visible)
		end
	end
	local close, closeFace = UIKit.slab({ Class = "TextButton", Name = "Close", Color = "Red", Size = UDim2.fromOffset(60, 62), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -18, 0, 18), ZIndex = 6, Radius = 18, Parent = window })
	Icons.label("Close", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.84, 0.84), ZIndex = 2, Parent = closeFace })
	pressable(close, closeFace, 6, function()
		show(false)
	end)
	return window, body, show
end

function UIKit.grid(parent: Instance, cell: UDim2, padding: number?): ScrollingFrame
	local list = new("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 1, -20), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = INK, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2, Parent = parent })
	new("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 6), Parent = list })
	new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(padding or 12, padding or 12), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = list })
	return list
end

-- Progress bar. Returns the frame and a setter taking 0..1.
function UIKit.progress(o: any): (Frame, (number, string?) -> ())
	local bar, face = UIKit.slab({ Name = "Progress", Color = "Dark", Flat = true, Size = o.Size or UDim2.fromOffset(320, 40), Position = o.Position, AnchorPoint = o.AnchorPoint, Parent = o.Parent, Radius = 14, Depth = 3 })
	local fill = new("Frame", { Name = "Fill", BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 1, 1), Size = UDim2.fromScale(0, 1), Parent = face })
	corner(fill, 14)
	gradient(fill, UIKit.Colors[o.Color or "Green"])
	local label = UIKit.text({ Text = "", TextSize = 20, Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = face })
	return bar, function(f: number, text: string?)
		tween(fill, 0.25, { Size = UDim2.fromScale(math.clamp(f, 0, 1), 1) })
		label.Text = text or ""
	end
end

local toastRoot: Frame?
function UIKit.toast(text: string, icon: string?, color: string?)
	if not toastRoot then
		local root = UIKit.screen("SkillForgeToasts", 100)
		toastRoot = new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 90), Size = UDim2.fromOffset(600, 300), Parent = root })
		new("UIListLayout", { HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = toastRoot })
	end
	local pill, face = UIKit.slab({ Name = "Toast", Color = color or "Purple", Size = UDim2.fromOffset(110 + #text * 13, 56), Radius = 20, Parent = toastRoot })
	local scale = new("UIScale", { Scale = 0.3, Parent = pill })
	if icon then
		Icons.label(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 28, 0.5, 0), Size = UDim2.fromOffset(52, 52), ZIndex = 2, Parent = face })
	end
	UIKit.text({ Text = text, TextSize = 24, Position = UDim2.fromOffset(if icon then 56 else 0, 0), Size = UDim2.new(1, if icon then -66 else 0, 1, 0), ZIndex = 2, Parent = face })
	tween(scale, 0.25, { Scale = 1 }, Enum.EasingStyle.Back)
	task.delay(2.6, function()
		tween(scale, 0.15, { Scale = 0 }).Completed:Wait()
		pill:Destroy()
	end)
end

return UIKit
