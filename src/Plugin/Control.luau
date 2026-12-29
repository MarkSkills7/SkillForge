--[[
	The Control page: every setting of the game with a fitting editor, ready-made looks, and the
	colours and values of whatever SkillForge object is selected.
	App gives it `ctx`: Kit modules and helpers of the panel.
]]

return function(ctx: any, page: Frame)
	local UIKit, Settings, Icons, new = ctx.UIKit, ctx.Settings, ctx.Icons, ctx.UIKit.new
	local Selection = game:GetService("Selection")
	local SoundService = game:GetService("SoundService")
	local list = ctx.column(page, 8)

	local SWATCHES = { "FFFFFF", "9AA1C4", "1C1140", "F5405C", "FF9527", "FFC928", "3FCF5A", "36C9FF", "3D8BFF", "8F4DFF", "FF68C3", "7A4A2E" }

	-- ───────── editors ─────────
	-- Each one makes a row and returns a function that shows a value.

	local function rowOf(parent: Instance, order: number, label: string, height: number?): Frame
		local row = new("Frame", { Name = label, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height or 40), LayoutOrder = order, Parent = parent })
		UIKit.text({ Name = "Label", Text = label, TextSize = 16, Stroke = 2, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(0.5, -4, 0, 38), Parent = row })
		return row
	end

	local function setText(button: any, text: string)
		button.Face.Row.Label.Text = text
	end

	local function smallButton(row: Frame, onClick: () -> ()): any
		return UIKit.button({ Name = "Value", Text = "", Color = "Blue", TextSize = 16, Size = UDim2.new(0.5, 0, 0, 38), Position = UDim2.fromScale(0.5, 0), Parent = row, OnClick = onClick })
	end

	local function toggleRow(parent: Instance, order: number, label: string, set: (any) -> ()): (any) -> ()
		local on = false
		local button = smallButton(rowOf(parent, order, label), function()
			set(not on)
		end)
		return function(value)
			on = value
			setText(button, if on then "On" else "Off")
			button:SetAttribute("Color", if on then "Green" else "Gray")
			UIKit.restyle(button)
		end
	end

	local function textRow(parent: Instance, order: number, label: string, isNumber: boolean, set: (any) -> ()): (any) -> ()
		local shown: any
		local box
		local function show(value)
			shown = value
			box.Text = if isNumber then tostring(math.floor(value * 1000 + 0.5) / 1000) else value
		end
		box = UIKit.input({ Name = "Value", Size = UDim2.new(0.5, 0, 0, 38), Position = UDim2.fromScale(0.5, 0), TextSize = 16, Parent = rowOf(parent, order, label), OnChange = function(text)
			local value: any = if isNumber then tonumber((string.gsub(text, ",", "."))) else text
			if value == nil then
				ctx.say("Type a number here", true)
				show(shown)
			elseif value ~= shown then
				set(value)
			end
		end })
		return show
	end

	local function choiceRow(parent: Instance, order: number, label: string, values: { string }, set: (any) -> ()): (any) -> ()
		local now
		local button = smallButton(rowOf(parent, order, label), function()
			set(values[(table.find(values, now) or 0) % #values + 1])
		end)
		return function(value)
			now = value
			setText(button, value)
			if table.find(Settings.ColorNames, value) then
				button:SetAttribute("Color", value)
				UIKit.restyle(button)
			end
		end
	end

	local function iconRow(parent: Instance, order: number, label: string, set: (any) -> ()): (any) -> ()
		local holder = new("Frame", { Name = label, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, Parent = parent })
		new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
		local picker: any
		local button = smallButton(rowOf(holder, 1, label), function()
			if picker then
				picker:Destroy()
				picker = nil
				return
			end
			picker = new("Frame", { Name = "Picker", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 190), LayoutOrder = 2, Parent = holder })
			local grid = UIKit.grid(picker, UDim2.fromOffset(44, 44), 4)
			for i, name in Icons.Names do
				local option = new("ImageButton", { Name = name, BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
				Icons.apply(option, name)
				option.Activated:Connect(function()
					picker:Destroy()
					picker = nil
					set(name)
				end)
			end
		end)
		local image = Icons.label("Star", { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(28, 28), ZIndex = 3, Parent = button.Face })
		return function(value)
			setText(button, value)
			Icons.apply(image, value)
		end
	end

	local function colorRow(parent: Instance, order: number, label: string, set: (any) -> ()): (any) -> ()
		local row = rowOf(parent, order, label, 72)
		local box
		local shown = Color3.new()
		local chip = new("Frame", { Name = "Chip", Size = UDim2.fromOffset(38, 34), AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -104, 0, 2), Parent = row })
		new("UICorner", { CornerRadius = UDim.new(0, 10), Parent = chip })
		new("UIStroke", { Thickness = 3, Color = UIKit.Ink, Parent = chip })
		local function show(value)
			shown = value
			chip.BackgroundColor3 = value
			box.Text = string.upper(value:ToHex())
		end
		box = UIKit.input({ Name = "Hex", Size = UDim2.fromOffset(96, 38), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), TextSize = 16, Parent = row, OnChange = function(text)
			local code = string.match(text, "^%s*#?(%x%x%x%x%x%x)%s*$")
			if not code then
				ctx.say("Use a color like FF8800", true)
				show(shown)
			elseif string.lower(code) ~= shown:ToHex() then
				set(Color3.fromHex(code))
			end
		end })
		local n = #SWATCHES
		for i, code in SWATCHES do
			local dot = new("TextButton", { Name = code, Text = "", BackgroundColor3 = Color3.fromHex(code), Position = UDim2.new((i - 1) / n, 2, 0, 44), Size = UDim2.new(1 / n, -4, 0, 22), Parent = row })
			new("UICorner", { CornerRadius = UDim.new(0, 7), Parent = dot })
			new("UIStroke", { Thickness = 2, Color = UIKit.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = dot })
			dot.Activated:Connect(function()
				set(Color3.fromHex(code))
			end)
		end
		return show
	end

	-- The id of a sound, with a button to hear it.
	local function soundRow(parent: Instance, order: number, label: string, set: (any) -> ()): (any) -> ()
		local row = rowOf(parent, order, label)
		local shown = ""
		local box
		local function show(value)
			shown = value
			box.Text = string.gsub(value, "rbxassetid://", "")
		end
		box = UIKit.input({ Name = "Value", Size = UDim2.new(0.5, -46, 0, 38), Position = UDim2.fromScale(0.5, 0), TextSize = 15, Placeholder = "no sound", Parent = row, OnChange = function(text)
			local value = Settings.check("Sounds", "Click", text)
			if value == nil then
				ctx.say("Paste the number of a sound", true)
				show(shown)
			elseif value ~= shown then
				set(value)
			end
		end })
		UIKit.button({ Name = "Listen", Icon = "Play", Color = "Green", Size = UDim2.fromOffset(40, 38), AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Parent = row, OnClick = function()
			if shown == "" then
				ctx.say("There is no sound here", true)
				return
			end
			local sound = new("Sound", { Name = "SkillForgeListen", SoundId = shown, Archivable = false, Parent = SoundService })
			SoundService:PlayLocalSound(sound)
			task.delay(6, sound.Destroy, sound)
		end })
		return show
	end

	-- The right editor for a value. `field` is optional and comes from Settings.
	local function editor(parent: Instance, order: number, label: string, value: any, field: any?, set: (any) -> ()): ((any) -> ())?
		local f = field or {}
		local show
		if typeof(value) == "Color3" then
			show = colorRow(parent, order, label, set)
		elseif type(value) == "boolean" then
			show = toggleRow(parent, order, label, set)
		elseif f.Sound then
			show = soundRow(parent, order, label, set)
		elseif f.Icon then
			show = iconRow(parent, order, label, set)
		elseif f.ColorName or f.Choices then
			show = choiceRow(parent, order, label, f.Choices or Settings.ColorNames, set)
		elseif type(value) == "number" or type(value) == "string" then
			show = textRow(parent, order, label, type(value) == "number", set)
		else
			return nil
		end
		show(value)
		return show
	end

	-- ───────── a heading that opens and closes ─────────

	local function section(order: number, title: string, icon: string, color: string, build: (Frame) -> ()): any
		local holder = new("Frame", { Name = title, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, Parent = list })
		new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
		local inside: Frame?
		UIKit.button({ Name = "Open", Text = title, Icon = icon, Color = color, TextSize = 19, Size = UDim2.new(1, 0, 0, 54), Parent = holder, OnClick = function()
			if inside then
				inside:Destroy()
				inside = nil
				return
			end
			local frame = new("Frame", { Name = "Inside", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 2, Parent = holder })
			new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = frame })
			inside = frame
			build(frame)
		end })
		return holder
	end

	-- ───────── start ─────────

	UIKit.button({ Name = "AddGame", Text = "Add everything to my game", Icon = "Plus", Color = "Green", TextSize = 18, Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 1, Parent = list, OnClick = function()
		ctx.change("add game systems", function()
			ctx.installGame(false)
			return "Pets, bag, shop, upgrades and leaderboards are in. Press Play."
		end)
	end })

	-- a small sample in the look of the game
	local stage = new("Frame", { Name = "Sample", BackgroundColor3 = Color3.fromHex("6FC3FF"), ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 168), LayoutOrder = 2, Parent = list })
	new("UICorner", { CornerRadius = UDim.new(0, 16), Parent = stage })
	local sample: Frame?
	local sampleScale = new("UIScale", {})
	local function fitSample()
		sampleScale.Scale = math.clamp(stage.AbsoluteSize.X / 356, 0.4, 1)
	end
	stage:GetPropertyChangedSignal("AbsoluteSize"):Connect(fitSample)
	fitSample()
	local function drawSample()
		sampleScale.Parent = nil
		if sample then
			sample:Destroy()
		end
		local frame = new("Frame", { Name = "Inside", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(350, 160), Parent = stage })
		sample = frame
		sampleScale.Parent = frame
		local x = 0
		for _, b in Settings.MenuButtons do
			if x < 3 and Settings.get("Menu", `{b[1]}Show`) then
				UIKit.iconButton({ Icon = Settings.get("Menu", `{b[1]}Icon`), Text = Settings.get("Menu", `{b[1]}Text`), Color = Settings.get("Menu", `{b[1]}Color`), Pixels = 58, Position = UDim2.fromOffset(4 + x * 68, 88), Parent = frame })
				x += 1
			end
		end
		local bar = UIKit.currency({ Icon = Settings.get("Menu", "CoinIcon"), Position = UDim2.fromOffset(12, 14), Size = UDim2.fromOffset(150, 52), Parent = frame });
		(bar :: any).Face.Amount.Text = "1.5K"
		local window = UIKit.panel({ Title = "Shop", Color = "Green", Size = UDim2.fromOffset(300, 290), Parent = frame })
		window.Visible, window.AnchorPoint, window.Position = true, Vector2.new(1, 0), UDim2.new(1, -6, 0, 8);
		(window :: any).UIScale.Scale = 0.5
		UIKit.button({ Text = "Buy", Icon = "Check", Color = "Blue", Size = UDim2.fromOffset(190, 72), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Parent = (window :: any).Back.Face.Body })
		UIKit.restyle(frame, UIKit.gameLook())
		for _, d in frame:GetDescendants() do
			if d:IsA("GuiObject") then
				d.Interactable = false
			end
		end
	end

	-- changes one or more settings as one undo step
	local function save(name: string, group: string, values: { [string]: any })
		ctx.change(name, function()
			ctx.installKit()
			Settings.install()
			for key, value in values do
				Settings.set(group, key, value)
			end
			if group == "Look" then
				ctx.restyleSaved()
			elseif group == "Boards" then
				ctx.redrawBoards()
			end
			return `{name}: saved`
		end)
	end

	UIKit.text({ Name = "Heading", Text = "Ready-made looks", TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = 3, Parent = list })
	local looks = ctx.flow(list, 4, "Looks", UDim2.new(1 / 3, -6, 0, 46))
	for i, name in Settings.LookOrder do
		UIKit.button({ Name = `Look{name}`, Text = name, TextSize = 16, Color = Settings.ColorNames[(i - 1) % 8 + 1], Size = UDim2.fromScale(1, 1), LayoutOrder = i, Parent = looks, OnClick = function()
			local values = {}
			for _, group in Settings.Groups do
				if group.Name == "Look" then
					for _, field in group.Fields do
						local value = Settings.Looks[name][field[1]]
						values[field[1]] = if value == nil then field[3] else value
					end
				end
			end
			save(`Look {name}`, "Look", values)
		end })
	end

	-- ───────── settings ─────────

	local shows: { [string]: { [string]: (any) -> () } } = {}
	local COLORS = { Look = "Pink", Menu = "Purple", Game = "Orange", Boards = "Gold", Sounds = "Green" }
	for i, group in Settings.Groups do
		shows[group.Name] = {}
		section(10 + i, group.Title, group.Icon, COLORS[group.Name] or "Blue", function(inside)
			table.clear(shows[group.Name])
			for k, field in group.Fields do
				local show = editor(inside, k, field[2], Settings.get(group.Name, field[1]), field, function(value)
					save(field[2], group.Name, { [field[1]] = value })
				end)
				if show then
					shows[group.Name][field[1]] = show
				end
			end
			UIKit.button({ Name = "Reset", Text = "Back to the defaults", Icon = "Refresh", Color = "Dark", TextSize = 16, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 1000, Parent = inside, OnClick = function()
				local values = {}
				for _, field in group.Fields do
					values[field[1]] = field[3]
				end
				save(group.Title, group.Name, values)
			end })
		end)
		-- also follows undo and the Properties window
		Settings.changed(group.Name, function()
			for key, show in shows[group.Name] do
				pcall(show, Settings.get(group.Name, key))
			end
			drawSample()
		end)
	end
	drawSample()

	-- ───────── files with lists ─────────

	local files = section(20, "Pets, eggs and items", "Pencil", "Cyan", function(inside)
		for i, f in { { "ShopConfig", "Items and upgrades", "Shop" }, { "PetConfig", "Pets, eggs and odds", "Paw" }, { "PetSpecies", "Shapes of the pets", "Dragon" } } do
			UIKit.button({ Name = f[1], Text = f[2], Icon = f[3], Color = "Cyan", TextSize = 17, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = i, Parent = inside, OnClick = function()
				local kit = game:GetService("ReplicatedStorage"):FindFirstChild("SkillForge")
				local module = kit and kit:FindFirstChild(f[1])
				if module then
					Selection:Set({ module })
					ctx.plugin:OpenScript(module)
				else
					ctx.say("Press Add everything to my game first", true)
				end
			end })
		end
	end)
	files.LayoutOrder = 20

	-- ───────── the selected object ─────────

	local picked = new("Frame", { Name = "Selected", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = 5, Parent = list })
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = picked })
	local HIDDEN = { Seed = true, Drawn = true, Radius = true, Rest = true, Look = true, SkillForgeAdded = true, Flat = true, OwnColor = true, OwnTitle = true, Icon = true }
	local token = 0

	local function drawSelected()
		for _, c in picked:GetChildren() do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		-- props, blocks with studs and UI made by the kit; the first one decides which fields there are
		local objects = {}
		for _, item in Selection:Get() do
			local kind = if item:IsA("ProceduralModel") then "prop" elseif item:GetAttribute("Look") == "Slab" then "ui" elseif item:IsA("BasePart") then "part" else nil
			if kind and (#objects == 0 or objects[1].Kind == kind) then
				table.insert(objects, { Item = item, Kind = kind })
			end
		end
		local first = objects[1]
		UIKit.text({ Name = "Heading", Text = if not first then "Select a prop, part or button to edit it" elseif #objects == 1 then `Selected: {first.Item.Name}` else `Selected: {#objects} things`, TextSize = if first then 21 else 16, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 26), Parent = picked })
		if not first then
			return
		end
		local function edit(name: string, fn: (any) -> ())
			ctx.change(`change {name}`, function()
				for _, o in objects do
					fn(o.Item)
				end
				return `{name} changed`
			end)
			drawSelected()
		end
		if first.Kind == "part" then
			editor(picked, 1, "Color", first.Item.Color, nil, function(value)
				edit("color", function(item)
					item.Color = value
				end)
			end)
		end
		local keys = {}
		for key, value in first.Item:GetAttributes() do
			if not HIDDEN[key] and not string.match(key, "^RBX") then
				table.insert(keys, key)
			end
		end
		table.sort(keys)
		for i, key in keys do
			local value = first.Item:GetAttribute(key)
			local field = if first.Kind == "ui" and key == "Color" then { ColorName = true } elseif first.Item.Name == "Tree" and key == "Style" then { Choices = { "Round", "Pine", "Blossom", "Birch", "Cactus" } } elseif key == "Shop" then { Choices = { "Items", "Upgrades", "" } } else nil
			editor(picked, 1 + i, key, value, field, function(new_)
				edit(key, function(item)
					item:SetAttribute(key, new_)
					if first.Kind == "ui" then
						UIKit.restyle(item, UIKit.gameLook())
					end
				end)
			end)
		end
	end
	local function selectionChanged()
		token += 1
		local mine = token
		task.delay(0.1, function()
			if mine == token and page.Visible then
				drawSelected()
			end
		end)
	end
	Selection.SelectionChanged:Connect(selectionChanged)
	page:GetPropertyChangedSignal("Visible"):Connect(selectionChanged)
	drawSelected()
end
