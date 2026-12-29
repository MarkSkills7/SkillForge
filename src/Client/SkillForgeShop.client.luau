--[[
	The shop, the upgrades, the bag with items, and the potions that are working right now.
	What is for sale is in ShopConfig. Any part with the tag SkillForgeShop and the attribute
	Shop ("Items" or "Upgrades") opens the right window; the Stall prop has one in its counter.
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Icons = require(Kit:WaitForChild("Icons"))
local Menu = require(Kit:WaitForChild("Menu"))
local Net = require(Kit:WaitForChild("Net"))
local Rules = require(Kit:WaitForChild("Rules"))
local Settings = require(Kit:WaitForChild("Settings"))
local Sfx = require(Kit:WaitForChild("Sfx"))
local ShopConfig = require(Kit:WaitForChild("ShopConfig"))
local UIKit = require(Kit:WaitForChild("UIKit"))
local new = UIKit.new

local me = Players.LocalPlayer :: Player
local state = Net.State

local function run(name: string, id: string): boolean
	local ok, message = Net.call(name, id)
	if not ok then
		UIKit.toast(message, "Warning", "Red")
	end
	return ok
end

local function wears(id: string): boolean
	local item = ShopConfig.Items[id]
	return item ~= nil and state.Worn[item.Kind] == id
end

local function content(body: Instance): Frame
	return new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = body })
end

local function clear(list: Instance)
	for _, c in list:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- Buttons whose colour depends on having enough money; checked again when the money changes.
local priced: { [any]: number } = {}
local function checkPrices()
	for button, price in priced do
		if not button.Parent then
			priced[button] = nil
			continue
		end
		local color = if state.Coins >= price then "Green" else "Gray"
		if button:GetAttribute("Color") ~= color then
			button:SetAttribute("Color", color)
			UIKit.restyle(button)
		end
	end
end

local function priceButton(o: any): any
	o.Icon = Settings.get("Menu", "CoinIcon")
	o.Text = UIKit.short(o.Price)
	local button = UIKit.button(o)
	priced[button] = o.Price
	return button
end

-- ───────── shop ─────────

local drawShop
local shopWindow, shopBody, showShop = Menu.window({ Title = "Shop", Icon = "Shop", Color = "Green", Size = UDim2.fromOffset(820, 540), OnToggle = function(open)
	if open then
		drawShop()
	end
end })
local shopList = UIKit.grid(content(shopBody), UDim2.fromOffset(236, 210))

function drawShop()
	clear(shopList)
	for i, id in ShopConfig.ItemOrder do
		local item = ShopConfig.Items[id]
		if not item or not item.Price then
			continue
		end
		local _, face = UIKit.slab({ Name = id, Color = item.Color, Size = UDim2.fromScale(1, 1), LayoutOrder = i, ZIndex = 2, Radius = 18, Parent = shopList })
		Icons.label(item.Icon, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 2), Size = UDim2.fromOffset(82, 82), ZIndex = 3, Parent = face })
		UIKit.text({ Text = item.Name, TextSize = 23, Position = UDim2.fromOffset(4, 82), Size = UDim2.new(1, -8, 0, 26), ZIndex = 3, Parent = face })
		UIKit.text({ Text = item.Text, TextSize = 15, Stroke = 1.6, TextWrapped = true, Position = UDim2.fromOffset(8, 106), Size = UDim2.new(1, -16, 0, 36), ZIndex = 3, Parent = face })
		local have = state.Items[id] or 0
		if item.Kind == "Boost" and have > 0 then
			UIKit.text({ Text = `x{have}`, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.new(1, -66, 0, 4), Size = UDim2.fromOffset(58, 24), ZIndex = 4, Parent = face })
		end
		local at = { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -6), Size = UDim2.new(1, -20, 0, 48), TextSize = 21, Parent = face } :: any
		if item.Kind ~= "Boost" and have > 0 then
			at.Text, at.Color, at.Icon = if wears(id) then "Take off" else "Wear", "Blue", "Check"
			at.OnClick = function()
				if run("Use", id) then
					Sfx.play("Equip")
				end
			end
			UIKit.button(at)
		else
			at.Name, at.Price = "Buy", item.Price
			at.OnClick = function()
				if run("Buy", id) then
					UIKit.toast(`{item.Name} is in your bag`, item.Icon, "Green", "Buy")
				end
			end
			priceButton(at)
		end
	end
	checkPrices()
end

-- ───────── upgrades ─────────

local drawUpgrades
local upgradeWindow, upgradeBody, showUpgrades = Menu.window({ Title = "Upgrades", Icon = "ArrowUp", Color = "Blue", Size = UDim2.fromOffset(780, 560), OnToggle = function(open)
	if open then
		drawUpgrades()
	end
end })
local upgradeList = new("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(10, 10), Size = UDim2.new(1, -20, 1, -20), CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 10, ScrollBarImageColor3 = UIKit.Ink, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2, Parent = content(upgradeBody) })
new("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 16), PaddingBottom = UDim.new(0, 4), Parent = upgradeList })
new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = upgradeList })

function drawUpgrades()
	clear(upgradeList)
	for i, id in ShopConfig.UpgradeOrder do
		local up = ShopConfig.Upgrades[id]
		local level = state.Upgrades[id] or 0
		local _, face = UIKit.slab({ Name = id, Color = up.Color, Size = UDim2.new(1, 0, 0, 96), LayoutOrder = i, ZIndex = 2, Radius = 18, Shine = false, Parent = upgradeList })
		Icons.label(up.Icon, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(66, 66), ZIndex = 3, Parent = face })
		UIKit.text({ Text = up.Name, TextSize = 24, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(84, 5), Size = UDim2.new(1, -290, 0, 26), ZIndex = 3, Parent = face })
		UIKit.text({ Text = up.Text, TextSize = 16, Stroke = 1.6, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(84, 30), Size = UDim2.new(1, -290, 0, 20), ZIndex = 3, Parent = face })
		local _, set = UIKit.progress({ Color = "Green", Position = UDim2.fromOffset(84, 52), Size = UDim2.new(1, -290, 0, 26), Parent = face })
		set(level / up.Max, `{level} / {up.Max}`)
		local price = Rules.upgradePrice(state, id)
		local at = { Name = "Buy", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(170, 58), TextSize = 23, Parent = face } :: any
		if price then
			at.Price = price
			at.OnClick = function()
				if run("Upgrade", id) then
					Sfx.play("Upgrade")
				end
			end
			priceButton(at)
		else
			at.Text, at.Color, at.Icon = "Full", "Gold", "Star"
			UIKit.button(at)
		end
	end
	checkPrices()
end

-- ───────── bag ─────────

local drawBag
local selected: string?
local bagWindow, bagBody = Menu.window({ Title = "Bag", Icon = "Backpack", Color = "Orange", Size = UDim2.fromOffset(800, 500), OnToggle = function(open)
	if open then
		drawBag()
	end
end })
local bag = content(bagBody)
local side = new("Frame", { Name = "Side", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.new(0, 230, 1, -28), ZIndex = 2, Parent = bag })
local bagList = UIKit.grid(new("Frame", { Name = "Items", BackgroundTransparency = 1, Size = UDim2.new(1, -250, 1, 0), ZIndex = 2, Parent = bag }), UDim2.fromOffset(120, 132));
(bagList :: any).UIGridLayout.HorizontalAlignment = Enum.HorizontalAlignment.Left

local function drawSide()
	side:ClearAllChildren()
	local id = selected
	local item = id and ShopConfig.Items[id]
	if not id or not item or not state.Items[id] then
		UIKit.button({ Text = "Shop", Icon = "Shop", Color = "Green", Size = UDim2.new(1, 0, 0, 62), Position = UDim2.fromScale(0, 0.4), Parent = side, OnClick = function()
			showShop(true)
		end })
		return
	end
	local _, face = UIKit.slab({ Color = item.Color, Size = UDim2.new(1, 0, 0, 170), ZIndex = 2, Radius = 20, Parent = side })
	Icons.label(item.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(140, 140), ZIndex = 3, Parent = face })
	UIKit.text({ Text = item.Name, TextSize = 27, Position = UDim2.fromOffset(0, 178), Size = UDim2.new(1, 0, 0, 30), ZIndex = 3, Parent = side })
	UIKit.text({ Text = item.Text, TextSize = 18, Stroke = 2, TextWrapped = true, Position = UDim2.fromOffset(0, 210), Size = UDim2.new(1, 0, 0, 46), ZIndex = 3, Parent = side })
	local on = wears(id)
	UIKit.button({ Name = "Use", Text = if item.Kind == "Boost" then "Drink" elseif on then "Take off" else "Wear", Icon = if on then "Minus" else "Check", Color = if on then "Orange" else "Green", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 62), Parent = side, OnClick = function()
		if not run("Use", id) then
			return
		elseif item.Kind == "Boost" then
			UIKit.toast(item.Text, item.Icon, item.Color, "Drink")
		else
			Sfx.play("Equip")
		end
	end })
end

function drawBag()
	clear(bagList)
	local any = false
	for i, id in ShopConfig.ItemOrder do
		local item, count = ShopConfig.Items[id], state.Items[id]
		if not item or not count then
			continue
		end
		any = true
		if not selected or not state.Items[selected] then
			selected = id
		end
		local card, face = UIKit.slab({ Class = "TextButton", Name = id, Color = item.Color, Size = UDim2.fromScale(1, 1), LayoutOrder = i, ZIndex = 2, Radius = 18, Parent = bagList })
		Icons.label(item.Icon, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = UDim2.fromScale(0.74, 0.66), ZIndex = 3, Parent = face })
		UIKit.text({ Text = if item.Kind == "Boost" then `x{count}` else "", TextSize = 22, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 26), ZIndex = 4, Parent = face })
		if wears(id) then
			Icons.label("Check", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(1, -16, 0, 16), Size = UDim2.fromOffset(42, 42), ZIndex = 5, Parent = face })
		end
		card.Activated:Connect(function()
			selected = id
			Sfx.play("Click")
			drawSide()
		end)
	end
	if not any then
		selected = nil
		UIKit.text({ Text = "Your bag is empty", TextSize = 24, ZIndex = 3, Parent = bagList })
	end
	drawSide()
end

-- ───────── working potions ─────────

local active = new("Frame", { Name = "Boosts", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -96), Size = UDim2.fromOffset(600, 48), Parent = Menu.Root })
new("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Center, Padding = UDim.new(0, 8), Parent = active })
local BOOST_LOOK = { Coins = { "Double", "Gold" }, Luck = { "Luck", "Green" }, Speed = { "Speed", "Cyan" } }
local clocks: { [string]: { Label: TextLabel, Ends: number } } = {}

local function drawBoosts()
	clear(active)
	for kind in clocks do
		if not state.Boosts[kind] then
			Sfx.play("BoostEnd")
		end
	end
	clocks = {}
	for kind, boost in state.Boosts do
		local look = BOOST_LOOK[kind] or { "Potion", "Purple" }
		local _, face = UIKit.slab({ Name = kind, Color = look[2], Size = UDim2.fromOffset(128, 46), Radius = 16, Depth = 3, Parent = active })
		Icons.label(look[1], { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 4, 0.5, 0), Size = UDim2.fromOffset(38, 38), ZIndex = 2, Parent = face })
		local label = UIKit.text({ Text = "", TextSize = 20, Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -46, 1, 0), ZIndex = 2, Parent = face })
		clocks[kind] = { Label = label, Ends = os.clock() + boost.Left }
	end
end
task.spawn(function()
	while true do
		for _, c in clocks do
			local left = math.max(0, math.ceil(c.Ends - os.clock()))
			c.Label.Text = string.format("%d:%02d", left // 60, left % 60)
		end
		task.wait(0.25)
	end
end)

-- ───────── opening ─────────

Menu.add({ Id = "Bag", OnClick = Menu.toggle(bagWindow) })
Menu.add({ Id = "Shop", OnClick = Menu.toggle(shopWindow) })
Menu.add({ Id = "Upgrades", OnClick = Menu.toggle(upgradeWindow) })

local function addPrompt(part: Instance)
	if not part:IsA("BasePart") or not part:IsDescendantOf(workspace) or part:FindFirstChild("ShopPrompt") then
		return
	end
	local upgrades = part:GetAttribute("Shop") == "Upgrades"
	new("ProximityPrompt", { Name = "ShopPrompt", ActionText = "Open", ObjectText = Settings.get("Menu", if upgrades then "UpgradesText" else "ShopText"), MaxActivationDistance = 14, RequiresLineOfSight = false, Parent = part })
end
CollectionService:GetInstanceAddedSignal("SkillForgeShop"):Connect(addPrompt)
for _, part in CollectionService:GetTagged("SkillForgeShop") do
	addPrompt(part)
end

local openedAt: BasePart?
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local part = prompt.Parent
	local shop = part and part:GetAttribute("Shop")
	if shop and prompt.Name == "ShopPrompt" then
		openedAt = part :: BasePart;
		(if shop == "Upgrades" then showUpgrades else showShop)(true)
	end
end)
-- walking away closes a shop that was opened at its counter
task.spawn(function()
	while true do
		task.wait(0.3)
		local part, character = openedAt, me.Character
		if part and not shopWindow.Visible and not upgradeWindow.Visible then
			openedAt = nil
		elseif part and character and (character:GetPivot().Position - part.Position).Magnitude > Rules.setting("HatchDistance") then
			openedAt = nil
			showShop(false)
			showUpgrades(false)
		end
	end
end)

Net.onState(function(_, change)
	Menu.setCoins(state.Coins)
	if change.Gained then
		Sfx.play("Coins")
	end
	if change.Pets then
		Menu.setRate(state.Rate)
		local count = 0
		for id, n in state.Items do
			if ShopConfig.Items[id] and ShopConfig.Items[id].Kind == "Boost" then
				count += n
			end
		end
		Menu.setBadge("Bag", count)
		drawBoosts()
		if bagWindow.Visible then
			drawBag()
		end
		if shopWindow.Visible then
			drawShop()
		end
		if upgradeWindow.Visible then
			drawUpgrades()
		end
	else
		checkPrices()
	end
end)
