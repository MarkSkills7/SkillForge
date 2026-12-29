--[[
	Pet client: draws and animates everyone's equipped pets, and shows the pet and egg windows.
]]

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Config = require(Kit:WaitForChild("PetConfig"))
local Icons = require(Kit:WaitForChild("Icons"))
local Menu = require(Kit:WaitForChild("Menu"))
local Net = require(Kit:WaitForChild("Net"))
local PetAnimator = require(Kit:WaitForChild("PetAnimator"))
local PetForge = require(Kit:WaitForChild("PetForge"))
local Rules = require(Kit:WaitForChild("Rules"))
local Settings = require(Kit:WaitForChild("Settings"))
local Sfx = require(Kit:WaitForChild("Sfx"))
local UIKit = require(Kit:WaitForChild("UIKit"))

local templates = ReplicatedStorage:WaitForChild("PetTemplates")
local me = Players.LocalPlayer :: Player

-- ───────── pets in the world ─────────

local world = Instance.new("Folder")
world.Name = "SkillForgePetsLocal"
world.Parent = workspace

type Follower = { id: string, model: Model, anim: any, pos: Vector3?, yaw: number, y: number, slot: number }
local followers: { [Player]: { Follower } } = {}

-- true from the moment an egg is bought until the reveal is over, so new pets stay a surprise
local hatching = false

local function refresh(player: Player)
	if player == me and hatching then
		return
	end
	local list = followers[player] or {}
	local ok, wanted = pcall(HttpService.JSONDecode, HttpService, player:GetAttribute("EquippedPets") or "[]")
	if not ok then
		return
	end
	local keep, kept = {}, {}
	for slot, pet in wanted do
		kept[pet.Id] = slot
	end
	for _, f in list do
		if kept[f.id] then
			f.slot = kept[f.id]
			keep[f.id] = f
		else
			f.model:Destroy()
		end
	end
	local out = {}
	followers[player] = out
	for slot, pet in wanted do
		if keep[pet.Id] then
			table.insert(out, keep[pet.Id])
			continue
		end
		task.spawn(function()
			local template = templates:WaitForChild(`{pet.Pet}_{pet.Variant}`, 10)
			if not template or followers[player] ~= out then
				return
			end
			local model = template:Clone()
			model.Parent = world
			table.insert(out, { id = pet.Id, model = model, anim = PetAnimator.new(model), yaw = 0, y = 0, slot = slot })
		end)
	end
end

local function watch(player: Player)
	player:GetAttributeChangedSignal("EquippedPets"):Connect(function()
		refresh(player)
	end)
	refresh(player)
end
Players.PlayerAdded:Connect(watch)
for _, player in Players:GetPlayers() do
	watch(player)
end
Players.PlayerRemoving:Connect(function(player)
	for _, f in followers[player] or {} do
		f.model:Destroy()
	end
	followers[player] = nil
end)

local SLOTS = { Vector3.new(4.6, 0, 4.4), Vector3.new(-4.6, 0, 4.4), Vector3.new(0, 0, 8.6), Vector3.new(8, 0, 8.4), Vector3.new(-8, 0, 8.4) }
local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude

RunService.PreRender:Connect(function(dt: number)
	dt = math.min(dt, 0.1)
	local ignore: { Instance } = { world }
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(ignore, player.Character)
		end
	end
	groundParams.FilterDescendantsInstances = ignore
	local camera = workspace.CurrentCamera
	for player, list in followers do
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if not root then
			continue
		end
		local _, heading = root.CFrame:ToOrientation()
		local base = CFrame.new(root.Position) * CFrame.Angles(0, heading, 0)
		for _, f in list do
			local goal = (base * CFrame.new(SLOTS[(f.slot - 1) % #SLOTS + 1])).Position
			local pos = f.pos
			if not pos or (pos - goal).Magnitude > 70 then
				pos = goal
				f.y = root.Position.Y - 3
				f.yaw = heading
			end
			local before = pos :: Vector3
			-- pets hurry when they fall behind and stop once they are close
			local flat = Vector3.new(goal.X - before.X, 0, goal.Z - before.Z)
			local distance = flat.Magnitude
			local step = if distance > 0.35 then math.min(distance, distance * (1 - math.exp(-dt * 5.5))) else 0
			local now = if distance > 0.001 then before + flat.Unit * step else before
			local speed = step / dt

			local hit = workspace:Raycast(Vector3.new(now.X, root.Position.Y + 4, now.Z), Vector3.new(0, -30, 0), groundParams)
			local ground = if hit then hit.Position.Y else root.Position.Y - 3
			f.y += (ground - f.y) * (1 - math.exp(-dt * 14))

			local want = if speed > 2.5 then math.atan2(-flat.X, -flat.Z) else heading
			local turn = (want - f.yaw + math.pi) % (2 * math.pi) - math.pi
			f.yaw += turn * (1 - math.exp(-dt * 8))
			f.pos = Vector3.new(now.X, goal.Y, now.Z)

			-- far away pets skip the joint work
			if camera and (camera.CFrame.Position - now).Magnitude < 220 then
				f.anim:Step(dt, CFrame.new(now.X, f.y, now.Z) * CFrame.Angles(0, f.yaw, 0), speed)
			end
		end
	end
end)

-- ───────── UI ─────────

local root = Menu.Root
local state = Net.State

-- A turning pet inside a ViewportFrame. Returns the frame.
local live: { [ViewportFrame]: any } = {}
local function portrait(key: string, props: { [string]: any }, spin: boolean?): ViewportFrame
	props.BackgroundTransparency = 1
	props.Ambient = Color3.fromRGB(170, 170, 190)
	props.LightColor = Color3.fromRGB(255, 250, 240)
	props.LightDirection = Vector3.new(0.5, -1, 0.7)
	local view = UIKit.new("ViewportFrame", props)
	task.spawn(function()
		local template = templates:WaitForChild(key, 10)
		if not template or not view.Parent then
			return
		end
		local model = template:Clone()
		model.Parent = view
		local cf, size = model:GetBoundingBox()
		local radius = size.Magnitude / 2
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		local dir = Vector3.new(-0.62, 0.34, -1).Unit
		camera.CFrame = CFrame.lookAt(cf.Position + dir * radius / math.sin(math.rad(20.5)), cf.Position)
		camera.Parent = view
		view.CurrentCamera = camera
		if spin then
			live[view] = { anim = PetAnimator.new(model), t = 0 }
			view.Destroying:Connect(function()
				live[view] = nil
			end)
		end
	end)
	return view
end
RunService.PreRender:Connect(function(dt)
	for _, e in live do
		e.t += dt
		e.anim:Step(dt, CFrame.new(0, -e.anim.Lift, 0) * CFrame.Angles(0, math.sin(e.t * 0.9) * 0.5, 0), 0)
	end
end)

local function percent(n: number): string
	return `{if n >= 1 then math.floor(n * 10 + 0.5) / 10 else math.floor(n * 100 + 0.5) / 100}%`
end

-- pet bag
local bagWindow, bag, showBag
local eggWindow, eggBody, showEgg
local selected: string?
local renderBag

bagWindow, bag, showBag = Menu.window({ Title = "My Pets", Icon = "Paw", Color = "Purple", Size = UDim2.fromOffset(860, 540), OnToggle = function(open)
	if open then
		renderBag()
	end
end })
local side = UIKit.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.new(0, 250, 1, -28), ZIndex = 2, Parent = bag })
local gridHolder = UIKit.new("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -270, 1, 0), ZIndex = 2, Parent = bag })
local grid = UIKit.grid(gridHolder, UDim2.fromOffset(126, 142))
local space = UIKit.text({ Text = "", TextSize = 19, Stroke = 2, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 16, 1, -6), Size = UDim2.new(1, -40, 0, 22), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3, Parent = gridHolder })
grid.Size = UDim2.new(1, -20, 1, -44)
local empty = UIKit.text({ Text = "No pets yet. Find an egg!", TextSize = 28, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 3, Parent = gridHolder })

local function run(name: string, a: any?, b: any?)
	local ok, message = Net.call(name, a, b)
	if not ok then
		UIKit.toast(message, "Warning", "Red")
	end
	return ok
end

local function renderSide()
	side:ClearAllChildren()
	local pet
	for _, p in state.Pets do
		if p.Id == selected then
			pet = p
		end
	end
	if not pet then
		UIKit.text({ Text = "Pick a pet", TextSize = 26, Size = UDim2.new(1, 0, 0, 60), Position = UDim2.fromScale(0, 0.3), ZIndex = 3, Parent = side })
	else
		local info = Config.Pets[pet.Pet]
		local rarity = Config.Rarities[info.Rarity]
		local _, face = UIKit.slab({ Color = rarity.Color, Size = UDim2.new(1, 0, 0, 200), ZIndex = 2, Radius = 20, Parent = side })
		portrait(`{pet.Pet}_{pet.Variant}`, { Size = UDim2.fromScale(1, 1), ZIndex = 3, Parent = face }, true)
		UIKit.text({ Text = info.Name, TextScaled = true, Position = UDim2.fromOffset(0, 206), Size = UDim2.new(1, 0, 0, 32), ZIndex = 3, Parent = side })
		UIKit.text({ Text = if pet.Variant == "Normal" then info.Rarity else `{pet.Variant} {info.Rarity}`, TextColor3 = UIKit.Colors[rarity.Color][1], TextSize = 22, Position = UDim2.fromOffset(0, 238), Size = UDim2.new(1, 0, 0, 26), ZIndex = 3, Parent = side })
		UIKit.text({ Text = `+{math.floor(Config.bonusOf(pet) * 100 + 0.5)}% money`, TextColor3 = UIKit.Colors.Gold[1], TextSize = 24, Position = UDim2.fromOffset(0, 264), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3, Parent = side })
		local on = table.find(state.Equipped, pet.Id) ~= nil
		UIKit.button({ Text = if on then "Unequip" else "Equip", Icon = if on then "Minus" else "Check", Color = if on then "Orange" else "Green", Size = UDim2.new(0.76, -6, 0, 58), Position = UDim2.fromOffset(0, 300), TextSize = 23, Parent = side, OnClick = function()
			if run("Toggle", pet.Id) then
				Sfx.play("Equip")
			end
		end })
		local armed = false
		UIKit.button({ Name = "Release", Icon = "Trash", Color = "Red", Size = UDim2.new(0.24, 0, 0, 58), Position = UDim2.new(0.76, 0, 0, 300), Parent = side, OnClick = function()
			-- releasing cannot be undone, so it takes a second press
			if not armed then
				armed = true
				UIKit.toast("Press again to release this pet", "Trash", "Red")
				task.delay(3, function()
					armed = false
				end)
				return
			end
			selected = nil
			if run("Release", pet.Id) then
				Sfx.play("Delete")
			end
		end })
	end
	UIKit.button({ Text = "Equip best", Icon = "Crown", Color = "Blue", Size = UDim2.new(1, 0, 0, 58), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), TextSize = 23, Parent = side, OnClick = function()
		if run("EquipBest") then
			Sfx.play("Equip")
		end
	end })
end

function renderBag()
	for _, c in grid:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
	local order = table.clone(state.Pets)
	table.sort(order, function(a, b)
		local ea, eb = table.find(state.Equipped, a.Id) ~= nil, table.find(state.Equipped, b.Id) ~= nil
		if ea ~= eb then
			return ea
		end
		local ba, bb = Config.bonusOf(a), Config.bonusOf(b)
		return if ba ~= bb then ba > bb else a.Id < b.Id
	end)
	if not selected and order[1] then
		selected = order[1].Id
	end
	empty.Visible = #order == 0
	space.Text = `Pets {#order} / {state.MaxPets}   At your side {#state.Equipped} / {state.MaxEquipped}`
	for i, pet in order do
		local info = Config.Pets[pet.Pet]
		local card, face = UIKit.slab({ Class = "TextButton", Name = pet.Pet, Color = Config.Rarities[info.Rarity].Color, Size = UDim2.fromScale(1, 1), LayoutOrder = i, ZIndex = 2, Radius = 18, Parent = grid })
		portrait(`{pet.Pet}_{pet.Variant}`, { Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 1, -30), ZIndex = 3, Parent = face })
		UIKit.text({ Text = `+{math.floor(Config.bonusOf(pet) * 100 + 0.5)}%`, TextSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 28), ZIndex = 4, Parent = face })
		if table.find(state.Equipped, pet.Id) then
			Icons.label("Check", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(42, 42), ZIndex = 5, Parent = face })
		end
		if pet.Variant ~= "Normal" then
			Icons.label(if pet.Variant == "Golden" then "Star" else "Moon", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(16, 16), Size = UDim2.fromOffset(38, 38), ZIndex = 5, Parent = face })
		end
		card.Activated:Connect(function()
			selected = pet.Id
			Sfx.play("Click")
			renderSide()
		end)
	end
	renderSide()
end

Menu.add({ Id = "Pets", OnClick = Menu.toggle(bagWindow) })

-- hatching show
local eggMeshes: { [any]: MeshPart } = {}
local function reveal(won: { any }, egg: any)
	eggMeshes[egg] = eggMeshes[egg] or PetForge.buildEgg(egg.Colors)
	local stage = UIKit.screen("SkillForgeHatch", 50)
	local dim = UIKit.new("Frame", { BackgroundColor3 = Color3.fromRGB(18, 8, 48), BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 600, 1, 600), BorderSizePixel = 0, Parent = stage })
	UIKit.tween(dim, 0.25, { BackgroundTransparency = 0.25 })
	local width = math.min(300, UIKit.room(root).X * 0.96 / #won)
	local size = width / 300
	for i, pet in won do
		local x = (i - (#won + 1) / 2) * width
		local slot = UIKit.new("Frame", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, x, 0.46, 0), Size = UDim2.fromOffset(width, 340 * size), Parent = stage })
		task.spawn(function()
			local view = UIKit.new("ViewportFrame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = Color3.fromRGB(180, 180, 200), LightColor = Color3.new(1, 1, 1), LightDirection = Vector3.new(0.5, -1, 0.7), Parent = slot })
			local mesh = eggMeshes[egg]:Clone()
			mesh.Parent = view
			local camera = Instance.new("Camera")
			camera.FieldOfView = 28
			camera.CFrame = CFrame.lookAt(Vector3.new(0, 0.5, -6.6), Vector3.new(0, 0.05, 0))
			camera.Parent = view
			view.CurrentCamera = camera
			local t, wait, shakes = 0, 1.5 + i * 0.18, 0
			while t < wait do
				t += RunService.PreRender:Wait()
				local power = (t / wait) ^ 2
				-- six knocks that come faster, higher and louder; one egg makes the noise for all
				if i == 1 and power * 6 > shakes then
					shakes += 1
					Sfx.play("EggShake", { Speed = 0.85 + shakes * 0.1, Volume = 0.4 + shakes * 0.1 })
				end
				mesh.CFrame = CFrame.new(0, math.abs(math.sin(t * 11)) * 0.22 * power, 0) * CFrame.Angles(0, t * 1.5, math.sin(t * 24) * 0.34 * power)
			end
			view:Destroy()

			local info = Config.Pets[pet.Pet]
			local color = UIKit.Colors[Config.Rarities[info.Rarity].Color]
			Sfx.play("EggCrack", { Speed = 0.92 + i * 0.08 })
			local great = Config.Rarities[info.Rarity].Order >= 4 or pet.Variant ~= "Normal"
			task.delay(0.12, Sfx.play, if great then "RevealRare" else "Reveal", { Speed = if great then 1 else 0.92 + i * 0.08 })
			local flash = UIKit.new("Frame", { BackgroundColor3 = color[1], AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(40, 40), BorderSizePixel = 0, Parent = slot })
			UIKit.new("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = flash })
			UIKit.tween(flash, 0.4, { Size = UDim2.fromOffset(280 * size, 280 * size), BackgroundTransparency = 0.6 })
			local shown = portrait(`{pet.Pet}_{pet.Variant}`, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.3, 0.3), ZIndex = 2, Parent = slot }, true)
			UIKit.tween(shown, 0.35, { Size = UDim2.fromScale(1.1, 1.1) }, Enum.EasingStyle.Back)
			UIKit.text({ Text = info.Name, TextSize = 32 * size, Position = UDim2.new(0, 0, 1, 2), Size = UDim2.new(1, 0, 0, 36), ZIndex = 3, Parent = slot })
			UIKit.text({ Text = if pet.Variant == "Normal" then info.Rarity else `{pet.Variant} {info.Rarity}!`, TextColor3 = color[1], TextSize = 28 * size, Position = UDim2.new(0, 0, 1, 36), Size = UDim2.new(1, 0, 0, 32), ZIndex = 3, Parent = slot })
		end)
	end
	task.wait(2.2 + #won * 0.18)
	local done = false
	UIKit.button({ Text = "Nice!", Icon = "Check", Color = "Green", Size = UDim2.fromOffset(220, 68), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -40), Parent = stage, OnClick = function()
		done = true
	end })
	local waited = 0
	while not done and waited < 12 do
		waited += task.wait()
	end
	(stage.Parent :: Instance):Destroy()
end

-- egg window with the real odds
local currentStand: BasePart?
eggWindow, eggBody, showEgg = Menu.window({ Title = "Egg", Icon = "Egg", Color = "Blue", Size = UDim2.fromOffset(720, 460) })
eggBody = UIKit.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = eggBody })

local function openEgg(id: string)
	local egg = Config.Eggs[id]
	eggBody:ClearAllChildren();
	(eggWindow :: any).Back.Face.Title.Text = egg.Name
	local row = UIKit.new("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 16), Size = UDim2.new(1, -20, 0, 220), ZIndex = 2, Parent = eggBody })
	local count = #egg.Pets
	local w = math.min(150, math.floor((650 - (count - 1) * 8) / count))
	UIKit.new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = row })
	for i, e in egg.Pets do
		local info = Config.Pets[e[1]]
		local _, face = UIKit.slab({ Name = e[1], Color = Config.Rarities[info.Rarity].Color, Size = UDim2.fromOffset(w, 200), LayoutOrder = i, ZIndex = 2, Radius = 18, Parent = row })
		portrait(`{e[1]}_Normal`, { Position = UDim2.fromOffset(0, 6), Size = UDim2.new(1, 0, 0, 112), ZIndex = 3, Parent = face })
		UIKit.text({ Text = percent(e[2]), TextSize = 26, Position = UDim2.fromOffset(0, 116), Size = UDim2.new(1, 0, 0, 28), ZIndex = 3, Parent = face })
		UIKit.text({ Text = info.Name, TextSize = 19, Stroke = 2, TextWrapped = true, Position = UDim2.fromOffset(4, 143), Size = UDim2.new(1, -8, 0, 42), ZIndex = 3, Parent = face })
	end
	local parts = {}
	for _, v in Config.Variants do
		table.insert(parts, `{v.Name} {percent(Rules.variantChance(v, state.Luck))}`)
	end
	UIKit.text({ Text = `Any pet can also hatch as: {table.concat(parts, ", ")}`, TextSize = 24, Stroke = 3, Position = UDim2.fromOffset(0, 240), Size = UDim2.new(1, 0, 0, 30), ZIndex = 3, Parent = eggBody })
	for i, amount in { 1, 3 } do
		UIKit.button({ Name = `Hatch{amount}`, Text = `x{amount}  {UIKit.short(egg.Price * amount)}`, Icon = Settings.get("Menu", "CoinIcon"), Color = if amount == 1 then "Green" else "Orange", Size = UDim2.fromOffset(230, 68), AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, if i == 1 then -125 else 125, 1, -14), Parent = eggBody, OnClick = function()
			if hatching then
				return
			end
			hatching = true
			local ok, won = Net.call("Hatch", id, amount)
			if ok then
				showEgg(false)
				-- a drawing problem must never lock the egg window
				local shown, problem = pcall(reveal, won, egg)
				if not shown then
					warn(`SkillForge: hatch reveal failed: {problem}`)
				end
			else
				UIKit.toast(won, "Warning", "Red")
			end
			hatching = false
			refresh(me)
			Menu.setBadge("Pets", #state.Pets)
		end })
	end
	showEgg(true)
end

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local stand = prompt.Parent and prompt.Parent.Parent
	local id = stand and stand:GetAttribute("Egg")
	if id and Config.Eggs[id] and not hatching then
		currentStand = stand
		openEgg(id)
	end
end)
-- walking away closes the egg window
task.spawn(function()
	while true do
		task.wait(0.3)
		local character = me.Character
		if eggWindow.Visible and currentStand and character then
			if (character:GetPivot().Position - currentStand.Position).Magnitude > Rules.setting("HatchDistance") then
				showEgg(false)
			end
		end
	end
end)

Net.onState(function(_, change)
	if change.Pets then
		if not hatching then
			Menu.setBadge("Pets", #state.Pets)
		end
		if bagWindow.Visible then
			renderBag()
		end
	end
end)
