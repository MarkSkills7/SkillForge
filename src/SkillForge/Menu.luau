--[[
	The buttons at the side of the screen, the money bar, and windows that never overlap.
	Where things go and what the built-in buttons look like is in Settings, group Menu.

	Your own button and window, from any LocalScript:

		local window, body, show = Menu.window({ Title = "Quests", Icon = "Map", Color = "Orange" })
		Menu.add({ Id = "Quests", Icon = "Map", Color = "Orange", Order = 10, OnClick = Menu.toggle(window) })
]]

local UserInputService = game:GetService("UserInputService")

local Settings = require(script.Parent.Settings)
local UIKit = require(script.Parent.UIKit)

local Menu = {}

local root = UIKit.screen("SkillForgeMenu", 5)
Menu.Root = root

local holder = UIKit.new("Frame", { Name = "Buttons", BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.XY, Parent = root })
local layout = UIKit.new("UIGridLayout", { SortOrder = Enum.SortOrder.LayoutOrder, CellPadding = UDim2.fromOffset(10, 10), Parent = holder })

local entries: { [string]: any } = {}
local buttons: { [string]: any } = {}
local badges: { [string]: number } = {}

local BUILT_IN = {}
for i, b in Settings.MenuButtons do
	BUILT_IN[b[1]] = i
end

local function get(key: string): any
	return Settings.get("Menu", key)
end

local setCoins, rate
local coins, perSecond = 0, 0
local bar: Frame?

local function drawBar()
	if bar then
		bar:Destroy()
	end
	local right = get("Side") == "Right"
	local x = if right then 1 else 0
	bar = UIKit.new("Frame", { Name = "Money", BackgroundTransparency = 1, Visible = get("ShowCoins"), AnchorPoint = Vector2.new(x, 1), Position = UDim2.new(x, if right then -24 else 34, 0.5, -122), Size = UDim2.fromOffset(190, 86), Parent = root })
	local _, set = UIKit.currency({ Icon = get("CoinIcon"), Size = UDim2.fromOffset(180, 56), Parent = bar })
	setCoins = set
	set(coins)
	rate = UIKit.text({ Name = "Rate", Text = "", TextSize = 20, Position = UDim2.fromOffset(52, 58), Size = UDim2.fromOffset(130, 24), TextXAlignment = Enum.TextXAlignment.Left, Visible = get("ShowPerSecond"), Parent = bar })
	Menu.setRate(perSecond)
end

-- On phones more buttons go side by side, so that they stay clear of the thumbstick and jump button.
local function arrange()
	local columns, count, size = get("Columns"), 0, get("ButtonSize")
	for _ in buttons do
		count += 1
	end
	if UserInputService.PreferredInput == Enum.PreferredInput.Touch then
		local room = UIKit.room(root).Y
		local pixels = room / math.max(root.AbsoluteSize.Y, 1) -- one real pixel in the units of the menu
		local rows = math.max(1, (room / 2 + 112 - 105 * pixels) // (size + 14))
		columns = math.max(columns, math.ceil(count / rows))
	end
	layout.FillDirectionMaxCells = columns
end

local function draw()
	local size, right = get("ButtonSize"), get("Side") == "Right"
	layout.CellSize = UDim2.fromOffset(size, size + 4)
	layout.HorizontalAlignment = if right then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left
	holder.AnchorPoint = Vector2.new(if right then 1 else 0, 0)
	holder.Position = UDim2.new(if right then 1 else 0, if right then -24 else 24, 0.5, -112)
	for id, button in buttons do
		button:Destroy()
		buttons[id] = nil
	end
	for id, e in entries do
		local own = BUILT_IN[id]
		if own and not get(`{id}Show`) then
			continue
		end
		buttons[id] = UIKit.iconButton({
			Name = id, Pixels = size, Parent = holder, OnClick = e.OnClick, LayoutOrder = e.Order or own or 50,
			Text = if own then get(`{id}Text`) else e.Text or id, Icon = if own then get(`{id}Icon`) else e.Icon, Color = if own then get(`{id}Color`) else e.Color,
		})
		UIKit.setBadge(buttons[id], badges[id] or 0)
	end
	arrange()
end

-- { Id, OnClick, Icon, Text, Color, Order }. Pets, Bag, Shop, Upgrades and Tops take their looks from Settings.
function Menu.add(entry: any)
	entries[entry.Id] = entry
	draw()
end

function Menu.remove(id: string)
	entries[id] = nil
	draw()
end

function Menu.setBadge(id: string, count: number)
	badges[id] = count
	if buttons[id] then
		UIKit.setBadge(buttons[id], count)
	end
end

function Menu.setCoins(value: number)
	coins = value
	setCoins(value)
end

function Menu.setRate(value: number)
	perSecond = value
	rate.Text = `+{if value < 100 then math.floor(value * 10 + 0.5) / 10 else UIKit.short(value)}/s`
end

local shows: { [any]: (boolean) -> () } = {}

-- Like UIKit.panel, but opening this window closes the others.
function Menu.window(o: any): (any, Frame, (boolean) -> ())
	local window, body, show
	local options = table.clone(o)
	options.Parent = o.Parent or root
	options.OnToggle = function(open: boolean)
		if open then
			for other, hide in shows do
				if other ~= window then
					hide(false)
				end
			end
		end
		if o.OnToggle then
			o.OnToggle(open)
		end
	end
	window, body, show = UIKit.panel(options)
	shows[window] = show
	return window, body, show
end

-- A function that opens the window, or closes it when it is open.
function Menu.toggle(window: any): () -> ()
	return function()
		shows[window](not window.Visible)
	end
end

root:GetPropertyChangedSignal("AbsoluteSize"):Connect(arrange)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(arrange)
drawBar()
Settings.changed("Menu", function()
	drawBar()
	draw()
end)

return Menu
