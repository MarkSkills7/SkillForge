--[[
	The SkillForge panel: control, icons, UI, pets and maps. Main calls it with the plugin and its widget.
	The copy of the kit it installs into a place is in the Install folder next to this module.
]]

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Selection = game:GetService("Selection")
local StarterGui = game:GetService("StarterGui")

local Install = script.Parent:WaitForChild("Install")
local Installer = require(script.Parent.Installer)
local Kit = Install.SkillForge
local Icons = require(Kit.Icons)
local MapForge = require(Kit.MapForge)
local PetAnimator = require(Kit.PetAnimator)
local PetConfig = require(Kit.PetConfig)
local PetForge = require(Kit.PetForge)
local PetSpecies = require(Kit.PetSpecies)
local Settings = require(Kit.Settings)
local Skin = require(Kit.Skin)
local UIKit = require(Kit.UIKit)
local buildControl = require(script.Parent.Control)
local new = UIKit.new
local installKit, installUI, installGame = Installer.kit, Installer.ui, Installer.game

return function(plugin: any, widget: any)
	-- a saved place does not keep the studs, so draw them again
	Skin.start()

	-- ───────── window ─────────

	-- plugin windows start with Global, which draws children behind their parents
	widget.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	local root = new("Frame", { Name = "Root", BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), Parent = widget })
	local function theme()
		root.BackgroundColor3 = settings().Studio.Theme:GetColor(Enum.StudioStyleGuideColor.MainBackground)
	end
	theme()
	settings().Studio.ThemeChanged:Connect(theme)

	local status = UIKit.text({ Name = "Status", Text = "", TextSize = 17, TextWrapped = true, Stroke = 2, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 8, 1, -4), Size = UDim2.new(1, -16, 0, 40), ZIndex = 5, Parent = root })
	local statusToken = 0
	local function say(message: string, bad: boolean?)
		statusToken += 1
		local mine = statusToken
		status.Text = message
		status.TextColor3 = if bad then UIKit.Colors.Red[1] else UIKit.Colors.Green[1]
		task.delay(7, function()
			if mine == statusToken then
				status.Text = ""
			end
		end)
	end

	-- Runs a change to the place as one undo step.
	local working = false
	local function change(name: string, fn: () -> string?)
		if working then
			return
		end
		local recording = ChangeHistoryService:TryBeginRecording(`SkillForge: {name}`)
		if not recording then
			say("Studio is busy. Stop the playtest or try again.", true)
			return
		end
		working = true
		local ok, result = pcall(fn)
		ChangeHistoryService:FinishRecording(recording, if ok then Enum.FinishRecordingOperation.Commit else Enum.FinishRecordingOperation.Cancel)
		working = false
		if ok then
			say(result or "Done")
		else
			warn(`SkillForge: {name} failed: {result}`)
			say("That did not work, see the Output window.", true)
		end
	end

	-- ───────── pages ─────────

	local pages: { [string]: { frame: Frame, build: (Frame) -> (), built: boolean } } = {}
	local tabs = new("Frame", { Name = "Tabs", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 66), Parent = root })
	new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = tabs })

	local current = ""
	local function open(name: string)
		current = name
		for key, page in pages do
			page.frame.Visible = key == name
		end
		local page = pages[name]
		if not page.built then
			page.built = true
			page.build(page.frame)
		end
		plugin:SetSetting("Page", name)
	end

	local function addPage(name: string, icon: string, color: string, order: number, build: (Frame) -> ())
		local frame = new("Frame", { Name = name, BackgroundTransparency = 1, Visible = false, Position = UDim2.fromOffset(8, 80), Size = UDim2.new(1, -16, 1, -128), Parent = root })
		pages[name] = { frame = frame, build = build, built = false }
		UIKit.iconButton({ Name = `Tab{name}`, Icon = icon, Text = name, Color = color, Pixels = 58, LayoutOrder = order, Parent = tabs, OnClick = function()
			open(name)
		end })
	end

	local function column(parent: Instance, gap: number?): ScrollingFrame
		local list = new("ScrollingFrame", { Name = "Column", BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 8, ScrollBarImageColor3 = UIKit.Colors.Purple[2], Parent = parent })
		new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8), Parent = list })
		new("UIListLayout", { Padding = UDim.new(0, gap or 10), SortOrder = Enum.SortOrder.LayoutOrder, HorizontalAlignment = Enum.HorizontalAlignment.Center, Parent = list })
		return list
	end

	-- A row that wraps its children.
	local function flow(parent: Instance, order: number, name: string, cell: UDim2): Frame
		local row = new("Frame", { Name = name, BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.Y, Size = UDim2.new(1, 0, 0, 0), LayoutOrder = order, Parent = parent })
		new("UIGridLayout", { CellSize = cell, CellPadding = UDim2.fromOffset(8, 8), HorizontalAlignment = Enum.HorizontalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
		return row
	end

	local function heading(parent: Instance, order: number, text: string)
		UIKit.text({ Name = "Heading", Text = text, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = order, Parent = parent })
	end

	-- ───────── placing UI ─────────

	local function guiTarget(): Instance
		local picked = Selection:Get()[1]
		-- keep adding next to the thing that was added last, not inside it
		while picked and picked:GetAttribute("SkillForgeAdded") do
			picked = picked.Parent
		end
		if picked and picked:IsDescendantOf(StarterGui) and (picked:IsA("GuiObject") or picked:IsA("LayerCollector")) then
			return picked
		end
		local gui = StarterGui:FindFirstChild("SkillForgeGui")
		if not gui then
			gui = new("ScreenGui", { Name = "SkillForgeGui", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = StarterGui })
			CollectionService:AddTag(gui :: Instance, "SkillForgeScreen")
		end
		return gui :: Instance
	end

	-- Marks icons and buttons so SkillForgeUI finds them when the game runs.
	local function markUI(object: Instance)
		object:SetAttribute("SkillForgeAdded", true)
		local all = object:GetDescendants()
		table.insert(all, object)
		for _, d in all do
			if d:IsA("ImageLabel") and Icons.has(d.Name) then
				d:SetAttribute("Icon", d.Name)
				CollectionService:AddTag(d, "SkillForgeIcon")
			elseif d:IsA("TextButton") and d:FindFirstChild("Face") then
				CollectionService:AddTag(d, "SkillForgeButton")
				if d.Name == "Close" then
					d:SetAttribute("Closes", true)
				end
			end
		end
	end

	-- Icons drawn from memory are not saved with the place, so draw them again when it opens.
	task.spawn(function()
		for _, label in CollectionService:GetTagged("SkillForgeIcon") do
			pcall(Icons.apply, label, label:GetAttribute("Icon"))
		end
	end)

	addPage("Control", "Settings", "Blue", 0, function(page)
		buildControl({
			UIKit = UIKit, Settings = Settings, Icons = Icons, plugin = plugin, column = column, flow = flow, say = say, change = change,
			installKit = installKit, installGame = installGame, restyleSaved = Installer.restyleSaved, redrawBoards = Installer.redrawBoards,
		}, page)
	end)

	addPage("Icons", "Star", "Orange", 1, function(page)
		local grid: ScrollingFrame
		local function filter(text: string)
			for _, b in grid:GetChildren() do
				if b:IsA("GuiObject") then
					b.Visible = string.find(string.lower(b.Name), string.lower(text), 1, true) ~= nil
				end
			end
		end
		local box = UIKit.input({ Name = "IconSearch", Placeholder = `Search {#Icons.Names} icons`, Size = UDim2.new(1, -8, 0, 44), Position = UDim2.fromOffset(4, 0), Parent = page })
		box:GetPropertyChangedSignal("Text"):Connect(function()
			filter(box.Text)
		end)
		local holder = new("Frame", { Name = "Holder", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 46), Size = UDim2.new(1, 0, 1, -46), Parent = page })
		grid = UIKit.grid(holder, UDim2.fromOffset(62, 62), 8)
		for i, name in Icons.Names do
			local button = new("ImageButton", { Name = name, BackgroundTransparency = 1, LayoutOrder = i, Parent = grid })
			Icons.apply(button, name)
			button.MouseEnter:Connect(function()
				say(name)
			end)
			button.Activated:Connect(function()
				change("insert icon", function()
					installUI()
					local label = Icons.label(name, { Size = UDim2.fromOffset(96, 96), Position = UDim2.fromOffset(40, 40), Parent = guiTarget() })
					markUI(label)
					Selection:Set({ label })
					return `{name} added to {(label.Parent :: Instance).Name}`
				end)
			end)
		end
	end)

	local COLOR_NAMES = { "Purple", "Blue", "Cyan", "Green", "Gold", "Orange", "Red", "Pink", "Gray", "Dark" }

	local COMPONENTS: { { any } } = {
		{ "Button", function(color, parent)
			return UIKit.button({ Text = "Play", Icon = "Play", Color = color, Parent = parent })
		end },
		{ "Menu button", function(color, parent)
			return UIKit.iconButton({ Name = "MenuButton", Text = "Shop", Icon = "Shop", Color = color, Parent = parent })
		end },
		{ "Coin bar", function(_, parent)
			local pill = UIKit.currency({ Icon = "Coin", Parent = parent })
			pill.Name = "CoinBar"
			return pill
		end },
		{ "Progress bar", function(color, parent)
			local bar = UIKit.progress({ Color = color, Size = UDim2.fromOffset(240, 40), Parent = parent });
			(bar :: any).Face.Fill.Size = UDim2.fromScale(0.6, 1)
			return bar
		end },
		{ "Window", function(color, parent)
			local window, body = UIKit.panel({ Title = "Window", Icon = "Gift", Color = color, Size = UDim2.fromOffset(620, 420), Parent = parent })
			window.Visible = true
			local list = UIKit.grid(body, UDim2.fromOffset(120, 130))
			for i, icon in { "Gem", "Potion", "Crown", "Rocket", "Chest", "Magnet" } do
				local _, face = UIKit.slab({ Name = `Card{i}`, Color = color, Size = UDim2.fromScale(1, 1), LayoutOrder = i, Parent = list })
				Icons.label(icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.74, 0.74), ZIndex = 2, Parent = face })
			end
			return window
		end },
	}

	addPage("UI", "Palette", "Pink", 2, function(page)
		local list = column(page)
		local color = "Purple"
		local cards: { () -> () } = {}
		heading(list, 1, "Color (also for what you selected)")
		local swatches = flow(list, 2, "Colors", UDim2.fromOffset(44, 44))
		for i, name in COLOR_NAMES do
			UIKit.slab({ Class = "TextButton", Name = `Color{name}`, Color = name, Size = UDim2.fromScale(1, 1), LayoutOrder = i, Radius = 10, Line = 3, Depth = 4, Parent = swatches }).Activated:Connect(function()
				color = name
				for _, redraw in cards do
					redraw()
				end
				local slabs = {}
				for _, item in Selection:Get() do
					if item:GetAttribute("Look") == "Slab" and item:IsDescendantOf(StarterGui) then
						table.insert(slabs, item)
					end
				end
				if #slabs > 0 then
					change("change color", function()
						for _, slab in slabs do
							slab:SetAttribute("Color", name)
							UIKit.restyle(slab, UIKit.gameLook())
						end
						return `{#slabs} selected now {name}`
					end)
				end
			end)
		end
		heading(list, 3, "Click one to add it to StarterGui")
		for i, item in COMPONENTS do
			local name, make = item[1], item[2]
			local tall = name == "Window"
			local card = new("TextButton", { Name = `Add{name}`, Text = "", AutoButtonColor = true, BackgroundColor3 = Color3.fromHex("F4EFFF"), Size = UDim2.new(1, 0, 0, if tall then 240 else 104), LayoutOrder = 3 + i, Parent = list })
			new("UICorner", { CornerRadius = UDim.new(0, 14), Parent = card })
			UIKit.text({ Text = name, TextSize = 17, Stroke = 2, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(10, 3), Size = UDim2.new(1, -20, 0, 22), ZIndex = 5, Parent = card })
			local stage: Frame?
			local function redraw()
				if stage then
					stage:Destroy()
				end
				stage = new("Frame", { Name = "Stage", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8), Size = UDim2.fromScale(1, 1), Parent = card })
				local sample = make(color, stage)
				sample.AnchorPoint, sample.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
				local scale = sample:FindFirstChildOfClass("UIScale") or new("UIScale", { Parent = sample })
				scale.Scale = if tall then 0.45 else 1
				-- clicks belong to the card, not to the sample
				local all = sample:GetDescendants()
				table.insert(all, sample)
				for _, d in all do
					if d:IsA("GuiObject") then
						d.Active = false
						d.Interactable = false
					end
				end
			end
			redraw()
			table.insert(cards, redraw)
			card.Activated:Connect(function()
				change(`insert {name}`, function()
					installUI()
					local object = make(color, guiTarget())
					if name == "Window" then
						object.UIScale.Scale = 1
					else
						object.Position = UDim2.fromOffset(40, 40)
					end
					markUI(object)
					UIKit.restyle(object, UIKit.gameLook())
					Selection:Set({ object })
					return `{name} added to {object.Parent.Name}`
				end)
			end)
		end
	end)

	-- ───────── pet maker ─────────

	local function view(props: { [string]: any }): ViewportFrame
		props.BackgroundTransparency = 1
		props.Ambient = Color3.fromRGB(170, 170, 190)
		props.LightColor = Color3.fromRGB(255, 250, 240)
		props.LightDirection = Vector3.new(0.5, -1, 0.7)
		return new("ViewportFrame", props)
	end

	local function frameModel(viewport: ViewportFrame, model: Model, tight: number)
		model.Parent = viewport
		local cf, size = model:GetBoundingBox()
		local camera = viewport.CurrentCamera or new("Camera", { FieldOfView = 30, Parent = viewport })
		camera.CFrame = CFrame.lookAt(cf.Position + Vector3.new(-0.62, 0.34, -1).Unit * size.Magnitude / 2 / math.sin(math.rad(tight)), cf.Position)
		viewport.CurrentCamera = camera
	end

	local PART_CHOICES = {
		Wings = { { "As is" }, { "None", false }, { "Feather", { style = "feather", size = 1.4 } }, { "Dragon", { style = "dragon", size = 1.7 } } },
		Horns = { { "As is" }, { "None", false }, { "Dragon", { style = "dragon", size = 1 } }, { "Antler", { style = "antler", size = 1.1 } }, { "Unicorn", { style = "unicorn", size = 1.2 } }, { "Ram", { style = "ram", size = 1.1 } } },
		Ears = { { "As is" }, { "None", false }, { "Pointy", { style = "point", size = 0.85, splay = 0.2 } }, { "Long", { style = "long", size = 1.1, width = 0.25 } }, { "Floppy", { style = "floppy", size = 0.72, width = 0.36 } }, { "Fins", { style = "fin", size = 0.8 } } },
		-- fighters on two legs only
		Weapon = { { "As is" }, { "None", false }, { "Trident", "trident" }, { "Hammer", "hammer" }, { "Axe", "axe" }, { "Scythe", "scythe" }, { "Staff", "staff" }, { "Sword", "sword" } },
	}
	local PART_ORDER = { "Wings", "Horns", "Ears", "Weapon" }
	local PALETTE = { "F4F2EE", "35305C", "E0352B", "FF7A1F", "FFC928", "5FD068", "20D4FF", "3D8BFF", "8F4DFF", "FF68C3" }
	local COLOR_ROWS = { { "main", "Body" }, { "belly", "Belly" }, { "accent", "Accent" }, { "glow", "Glow" } }

	local function toLua(value: any, indent: string): string
		if type(value) ~= "table" then
			return if type(value) == "string" then string.format("%q", value) else tostring(value)
		end
		local keys = {}
		for k in value do
			table.insert(keys, k)
		end
		table.sort(keys)
		local out = {}
		for _, k in keys do
			table.insert(out, `{indent}\t{k} = {toLua(value[k], indent .. "\t")},\n`)
		end
		return "{\n" .. table.concat(out) .. indent .. "}"
	end

	local spinning: { anim: any, t: number }?

	addPage("Pets", "Paw", "Purple", 3, function(page)
		local list = column(page)
		local design: any = { base = "Kitsune", palette = {}, parts = { Wings = 1, Horns = 1, Ears = 1, Weapon = 1 }, tails = nil }
		local variant = "Normal"
		local info = { Name = "", Rarity = "Epic", Egg = "Meadow", Chance = 2 }

		local stage = new("Frame", { Name = "Stage", BackgroundColor3 = Color3.fromHex("3B2F70"), Size = UDim2.new(1, 0, 0, 230), LayoutOrder = 1, Parent = list })
		new("UICorner", { CornerRadius = UDim.new(0, 18), Parent = stage })
		new("UIStroke", { Thickness = 4, Color = UIKit.Ink, Parent = stage })
		local preview = view({ Name = "Preview", Size = UDim2.fromScale(1, 1), Parent = stage })
		local count = UIKit.text({ Name = "Triangles", Text = "", TextSize = 15, Stroke = 2, TextXAlignment = Enum.TextXAlignment.Left, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 10, 1, -6), Size = UDim2.fromOffset(200, 18), ZIndex = 3, Parent = stage })

		-- the design as a PetForge spec
		local function spec(): any
			local out: any = { base = design.base }
			local preset = PetForge.resolve(design.base)
			if next(design.palette) then
				out.palette = table.clone(design.palette)
			end
			for _, part in PART_ORDER do
				local choice = PART_CHOICES[part][design.parts[part]]
				if choice[2] ~= nil then
					out[string.lower(part)] = choice[2]
				end
			end
			if out.wings ~= nil and preset.kind ~= "Warrior" then
				out.gait = if out.wings then "fly" elseif preset.gait == "fly" then "trot" else preset.gait
			end
			if design.tails then
				if preset.kind == "Kraken" then
					out.tentacles = { count = design.tails }
				else
					local style = if preset.tail then preset.tail.style else "puff"
					out.tail = { count = design.tails, spread = math.min(172, 24 * (design.tails - 1)), stagger = if design.tails > 5 then 17 else 8 }
					if style == "puff" then
						out.tail = { style = "bush", count = design.tails, len = 2.4, width = 0.4, spread = out.tail.spread, stagger = out.tail.stagger, lift = 30 }
					end
				end
			end
			return out
		end
		local function tailCount(): number
			local preset = PetForge.resolve(design.base)
			return design.tails or (if preset.kind == "Kraken" then preset.tentacles.count elseif preset.tail then preset.tail.count or 1 else 0)
		end

		local refreshers: { () -> () } = {}
		local shown: Model?
		local function redraw()
			local ok, model = pcall(PetForge.build, spec(), { variant = variant })
			if not ok then
				warn("SkillForge:", model)
				say("This mix cannot be built, try another one.", true)
				return
			end
			if shown then
				shown:Destroy()
			end
			shown = model
			frameModel(preview, model, 19)
			spinning = { anim = PetAnimator.new(model), t = 0 }
			count.Text = `{model:GetAttribute("Triangles")} triangles`
			for _, refresh in refreshers do
				refresh()
			end
		end

		heading(list, 2, "Start from")
		local species = flow(list, 3, "Species", UDim2.fromOffset(62, 66))
		for i, name in PetSpecies.Order do
			local button, face = UIKit.slab({ Class = "TextButton", Name = `Species{name}`, Color = "Purple", Size = UDim2.fromScale(1, 1), LayoutOrder = i, Radius = 12, Line = 3, Depth = 4, Parent = species })
			frameModel(view({ Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = face }), PetForge.build(name), 21)
			button.Activated:Connect(function()
				design.base, design.palette, design.tails = name, {}, nil
				design.parts = { Wings = 1, Horns = 1, Ears = 1, Weapon = 1 }
				redraw()
			end)
		end

		local mix = flow(list, 4, "Mix", UDim2.new(0.5, -4, 0, 48))
		local function cycle(name: string, order: number, color: string, label: () -> string, step: () -> ())
			local button = UIKit.button({ Name = name, Text = "", Color = color, Size = UDim2.new(1, 0, 0, 48), TextSize = 17, LayoutOrder = order, Parent = mix, OnClick = function()
				step()
				redraw()
			end })
			table.insert(refreshers, function()
				(button :: any).Face.Row.Label.Text = label()
			end)
		end
		cycle("Variant", 1, "Gold", function()
			return `Look: {variant}`
		end, function()
			local at = table.find(PetForge.Variants, variant) :: number
			variant = PetForge.Variants[at % #PetForge.Variants + 1]
		end)
		cycle("Tails", 2, "Orange", function()
			return `{if design.base == "TidalKraken" then "Arms" else "Tails"}: {tailCount()}`
		end, function()
			design.tails = tailCount() % 12 + 1
		end)
		for i, part in PART_ORDER do
			cycle(part, 2 + i, "Blue", function()
				if part == "Weapon" and PetForge.resolve(design.base).kind ~= "Warrior" then
					return "Weapon: fighters only"
				end
				return `{part}: {PART_CHOICES[part][design.parts[part]][1]}`
			end, function()
				design.parts[part] = design.parts[part] % #PART_CHOICES[part] + 1
			end)
		end
		UIKit.button({ Name = "Surprise", Text = "Surprise me", Icon = "Luck", Color = "Green", TextSize = 17, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 12, Parent = mix, OnClick = function()
			design.base = PetSpecies.Order[math.random(#PetSpecies.Order)]
			local hue = math.random()
			local function tone(h: number, s: number, v: number): string
				return string.upper(Color3.fromHSV(h % 1, s, v):ToHex())
			end
			local light = math.random() < 0.4
			design.palette = {
				main = if light then tone(hue, 0.08, 0.98) else tone(hue, 0.7, 0.85), shade = if light then tone(hue, 0.18, 0.86) else tone(hue, 0.78, 0.66),
				belly = tone(hue, 0.16, 1), accent = tone(hue + 0.45, 0.75, 0.95), accent2 = tone(hue + 0.52, 0.8, 0.8), inner = tone(hue + 0.45, 0.5, 0.9), glow = tone(hue + 0.6, 0.7, 1),
			}
			design.parts = { Wings = math.random(#PART_CHOICES.Wings), Horns = math.random(#PART_CHOICES.Horns), Ears = 1, Weapon = 1 }
			design.tails = if math.random() < 0.5 then math.random(1, 9) else nil
			redraw()
		end })

		heading(list, 5, "Colors")
		for r, row in COLOR_ROWS do
			local key = row[1]
			local line = new("Frame", { Name = `Row{row[2]}`, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), LayoutOrder = 5 + r, Parent = list })
			UIKit.text({ Text = row[2], TextSize = 17, Stroke = 2, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 58, 1, 0), Parent = line })
			local function set(hex: string)
				design.palette[key] = hex
				if key == "main" then
					local c = Color3.fromHex(hex)
					local h, s, v = c:ToHSV()
					design.palette.shade = string.upper(Color3.fromHSV(h, math.min(1, s * 1.15), v * 0.82):ToHex())
				end
				redraw()
			end
			local n = #PALETTE
			for i, hex in PALETTE do
				local dot = new("TextButton", { Name = `{key}{i}`, Text = "", BackgroundColor3 = Color3.fromHex(hex), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new((i - 1) / n, 60 - 148 * (i - 1) / n, 0.5, 0), Size = UDim2.new(1 / n, -148 / n - 4, 0, 26), Parent = line })
				new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = dot })
				new("UIStroke", { Thickness = 2, Color = UIKit.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = dot })
				dot.Activated:Connect(function()
					set(hex)
				end)
			end
			local box: TextBox
			box = UIKit.input({ Name = `Hex{row[2]}`, Size = UDim2.fromOffset(84, 34), TextSize = 15, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Parent = line, OnChange = function(text)
				local hex = string.match(text, "^%s*#?(%x%x%x%x%x%x)%s*$")
				if hex then
					set(string.upper(hex))
				else
					say("Use a color like FF8800", true)
					redraw()
				end
			end })
			table.insert(refreshers, function()
				box.Text = string.upper(design.palette[key] or PetForge.palette(design.base)[key])
			end)
		end

		heading(list, 10, "Put it in the game")
		UIKit.input({ Name = "PetName", Placeholder = "Pet name", Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 11, Parent = list, OnChange = function(text)
			info.Name = text
		end })
		local options = flow(list, 12, "Options", UDim2.new(0.5, -4, 0, 48))
		local rarities = {}
		for name in PetConfig.Rarities do
			table.insert(rarities, name)
		end
		table.sort(rarities, function(a, b)
			return PetConfig.Rarities[a].Order < PetConfig.Rarities[b].Order
		end)
		local function choice(name: string, values: { string }, order: number)
			local button
			button = UIKit.button({ Name = name, Text = `{name}: {(info :: any)[name]}`, Color = "Blue", Size = UDim2.new(1, 0, 0, 48), TextSize = 16, LayoutOrder = order, Parent = options, OnClick = function()
				local at = table.find(values, (info :: any)[name]) :: number;
				(info :: any)[name] = values[at % #values + 1];
				(button :: any).Face.Row.Label.Text = `{name}: {(info :: any)[name]}`
			end })
		end
		choice("Rarity", rarities, 1)
		choice("Egg", PetConfig.EggOrder, 2)
		local chance: TextBox
		chance = UIKit.input({ Name = "Chance", Text = "Chance: 2%", Size = UDim2.fromScale(1, 1), LayoutOrder = 3, Parent = options, OnChange = function(text)
			local n = tonumber(string.match(text, "[%d%.]+"))
			if n and n > 0 and n <= 90 then
				info.Chance = n
			else
				say("The chance has to be between 0 and 90", true)
			end
			chance.Text = `Chance: {info.Chance}%`
		end })
		UIKit.button({ Name = "AddPet", Text = "Add to my game", Icon = "Plus", Color = "Green", Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 13, Parent = list, OnClick = function()
			local key = string.gsub(info.Name, "[^%w]", "")
			if key == "" then
				say("Give the pet a name first", true)
				return
			end
			change("add pet", function()
				installGame()
				local folder = ReplicatedStorage:FindFirstChild("SkillForgeCustomPets") or new("Folder", { Name = "SkillForgeCustomPets", Parent = ReplicatedStorage })
				local old = folder:FindFirstChild(key)
				local clash = PetConfig.Pets[key] ~= nil
				assert(not clash, `there is already a built-in pet called {key}`)
				local module = old or Instance.new("ModuleScript")
				module.Name = key
				local design2 = spec()
				design2.name = info.Name
				local bonus = ({ Common = 0.15, Rare = 0.5, Epic = 1.2, Legendary = 3.5, Mythic = 9 } :: any)[info.Rarity] or 1;
				(module :: ModuleScript).Source = `-- Made with SkillForge\nreturn {toLua({ Name = info.Name, Rarity = info.Rarity, Bonus = bonus, Egg = info.Egg, Chance = info.Chance, Species = design2 }, "")}\n`
				module.Parent = folder
				Selection:Set({ module })
				return `{info.Name} hatches from the {info.Egg} egg ({info.Chance}%)`
			end)
		end })
		UIKit.button({ Name = "InstallPets", Text = "Install or update the game scripts", Icon = "Refresh", Color = "Dark", Size = UDim2.new(1, 0, 0, 52), TextSize = 17, LayoutOrder = 14, Parent = list, OnClick = function()
			change("install pet system", function()
				installGame(true)
				return "Ready. Your PetConfig, ShopConfig and settings were kept."
			end)
		end })
		redraw()
	end)

	RunService.Heartbeat:Connect(function(dt)
		if spinning and widget.Enabled and current == "Pets" then
			spinning.t += dt
			-- walk for a bit, stand for a bit
			local walking = spinning.t % 8 > 4
			spinning.anim:Step(math.min(dt, 0.1), CFrame.new(0, -spinning.anim.Lift, 0) * CFrame.Angles(0, math.sin(spinning.t * 0.7) * 0.7, 0), if walking then 10 else 0)
		end
	end)

	-- ───────── maps ─────────

	local PROP_ICONS = { Tree = "Tree", Cliff = "Leaf", Crystal = "Gem", Fountain = "Drop", Lamp = "Bulb", Stall = "Shop", Tower = "Crown", Mushroom = "Mushroom", Fence = "Home", EggStand = "Egg", Portal = "Planet", Library = "Wand", Board = "Trophy" }
	local THEME_LOOK = { Meadow = { "Green", "Tree" }, Blossom = { "Pink", "Flower" }, Frost = { "Cyan", "Snowflake" }, Canyon = { "Orange", "Sun" } }

	addPage("Maps", "Map", "Green", 4, function(page)
		local list = column(page)
		local seed, radius, withGame = 1, 105, true
		local mine: { [string]: Color3 } = {}
		heading(list, 1, "Build a lobby")
		local seedBox: TextBox
		local row = flow(list, 2, "MapOptions", UDim2.new(0.5, -4, 0, 48))
		seedBox = UIKit.input({ Name = "Seed", Text = "Seed: 1", Size = UDim2.fromScale(1, 1), LayoutOrder = 1, Parent = row, OnChange = function(text)
			seed = math.floor(tonumber(string.match(text, "%d+")) or seed) % 1000000
			seedBox.Text = `Seed: {seed}`
		end })
		local sizes = { { "Small", 85 }, { "Medium", 105 }, { "Large", 140 } }
		local at = 2
		local sizeButton
		sizeButton = UIKit.button({ Name = "MapSize", Text = "Size: Medium", Color = "Blue", TextSize = 17, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 2, Parent = row, OnClick = function()
			at = at % #sizes + 1
			radius = sizes[at][2];
			(sizeButton :: any).Face.Row.Label.Text = `Size: {sizes[at][1]}`
		end })
		local gameButton
		gameButton = UIKit.button({ Name = "WithGame", Text = "Working shops, eggs, tops: On", Color = "Green", TextSize = 16, Size = UDim2.new(1, 0, 0, 48), LayoutOrder = 3, Parent = list, OnClick = function()
			withGame = not withGame;
			(gameButton :: any).Face.Row.Label.Text = `Working shops, eggs, tops: {if withGame then "On" else "Off"}`
			gameButton:SetAttribute("Color", if withGame then "Green" else "Gray")
			UIKit.restyle(gameButton)
		end })
		for i, name in MapForge.ThemeOrder do
			local look = THEME_LOOK[name] or { "Purple", "Map" }
			UIKit.button({ Name = `Build{name}`, Text = `Build {name}`, Icon = look[2], Color = look[1], Size = UDim2.new(1, 0, 0, 68), LayoutOrder = 3 + i, Parent = list, OnClick = function()
				say("Building...")
				change(`build {name} map`, function()
					local kit = installKit()
					if withGame then
						installGame()
					end
					-- replace the map from last time; undo brings it back
					for _, old in workspace:GetChildren() do
						if old:IsA("Folder") and string.match(old.Name, "^SkillForgeMap_") then
							old.Parent = nil
						end
					end
					-- props keep a link to their generator, so build with the copy inside the place
					local map = (require(kit:FindFirstChild("MapForge") :: ModuleScript) :: any).build({ Theme = name, Seed = seed, Radius = radius, Colors = mine })
					Selection:Set({ map })
					return `{name} map built with seed {seed}`
				end)
			end })
		end
		UIKit.button({ Name = "NewSeed", Text = "New random seed", Icon = "Refresh", Color = "Dark", TextSize = 17, Size = UDim2.new(1, 0, 0, 50), LayoutOrder = 20, Parent = list, OnClick = function()
			seed = math.random(1, 99999)
			seedBox.Text = `Seed: {seed}`
		end })
		heading(list, 25, "Your own colors for the next map")
		local clears: { () -> () } = {}
		UIKit.button({ Name = "ThemeColors", Text = "Use the theme colors", Icon = "Refresh", Color = "Dark", TextSize = 16, Size = UDim2.new(1, 0, 0, 46), LayoutOrder = 35, Parent = list, OnClick = function()
			for _, clear in clears do
				clear()
			end
		end })
		for r, item in { { "Grass", "Ground" }, { "Rock", "Cliffs" }, { "Path", "Paths" }, { "Leaf", "Trees" }, { "Brick", "Stone" }, { "Wood", "Wood" }, { "Accent", "Glow 1" }, { "Accent2", "Glow 2" } } do
			local key = item[1]
			local line = new("Frame", { Name = `Map{key}`, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 34), LayoutOrder = 25 + r, Parent = list })
			UIKit.text({ Text = item[2], TextSize = 16, Stroke = 2, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(0, 64, 1, 0), Parent = line })
			local box: TextBox
			local function set(color: Color3?)
				mine[key] = color :: any
				box.Text = if color then string.upper(color:ToHex()) else "theme"
			end
			box = UIKit.input({ Name = `Hex{key}`, Text = "theme", Size = UDim2.fromOffset(84, 34), TextSize = 15, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Parent = line, OnChange = function(text)
				local hex = string.match(text, "^%s*#?(%x%x%x%x%x%x)%s*$")
				set(if hex then Color3.fromHex(hex) else nil) -- anything else goes back to the theme
			end })
			table.insert(clears, set :: any)
			local n = #PALETTE
			for i, hex in PALETTE do
				local dot = new("TextButton", { Name = `{key}{i}`, Text = "", BackgroundColor3 = Color3.fromHex(hex), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new((i - 1) / n, 66 - 154 * (i - 1) / n, 0.5, 0), Size = UDim2.new(1 / n, -154 / n - 4, 0, 24), Parent = line })
				new("UICorner", { CornerRadius = UDim.new(0, 8), Parent = dot })
				new("UIStroke", { Thickness = 2, Color = UIKit.Ink, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = dot })
				dot.Activated:Connect(function()
					set(Color3.fromHex(hex))
				end)
			end
		end
		heading(list, 21, "Studs on your own parts")
		UIKit.button({ Name = "Studs", Text = "Studs on / off", Icon = "Menu", Color = "Orange", Size = UDim2.new(1, 0, 0, 60), LayoutOrder = 22, Parent = list, OnClick = function()
			local parts, all = {}, true
			for _, item in Selection:Get() do
				local inside = item:GetDescendants()
				table.insert(inside, item)
				for _, part in inside do
					if part:IsA("Part") then
						table.insert(parts, part)
						all = all and CollectionService:HasTag(part, Skin.Tag)
					end
				end
			end
			if #parts == 0 then
				say("Select one or more parts in the scene first", true)
				return
			end
			change("studs", function()
				installKit()
				for _, part in parts do
					if all then
						CollectionService:RemoveTag(part, Skin.Tag)
					else
						CollectionService:AddTag(part, Skin.Tag)
					end
				end
				return if all then `Studs removed from {#parts} parts` else `Studs added to {#parts} parts`
			end)
		end })
		heading(list, 40, "Add one prop")
		local props = flow(list, 41, "Props", UDim2.fromOffset(82, 86))
		for i, kind in MapForge.PropOrder do
			UIKit.iconButton({ Name = `Prop{kind}`, Icon = PROP_ICONS[kind], Text = kind, Pixels = 80, Color = "Purple", LayoutOrder = i, Parent = props, OnClick = function()
				change(`add {kind}`, function()
					local kit = installKit()
					local camera = workspace.CurrentCamera
					local ray = workspace:Raycast(camera.CFrame.Position, camera.CFrame.LookVector * 400)
					local at2 = if ray then ray.Position else (camera.CFrame * CFrame.new(0, 0, -40)).Position
					local prop = (require(kit:FindFirstChild("MapForge") :: ModuleScript) :: any).prop(kind, CFrame.new(at2), nil, { Seed = math.random(1, 9999) })
					Selection:Set({ prop })
					return `{kind} added. Resize it or change its attributes.`
				end)
			end })
		end
	end)

	local function onEnabled()
		if widget.Enabled and current == "" then
			local last = plugin:GetSetting("Page")
			open(if pages[last] then last else "Control")
		end
	end
	widget:GetPropertyChangedSignal("Enabled"):Connect(onEnabled)
	onEnabled()
end
