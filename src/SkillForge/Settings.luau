--[[
	Settings - one place for colours, shapes, menus, numbers and leaderboards.

	The values are attributes in ReplicatedStorage.SkillForgeSettings. Change them in the Control
	tab of the plugin, in the Properties window, or from code. Open UI changes right away:

		Settings.get("Game", "CoinsPerSecond")
		Settings.set("Look", "Corners", 0)
		Settings.changed("Look", function() print("new look") end)

	A setting without an attribute uses the default from the lists below.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Settings = {}

local FOLDER = "SkillForgeSettings"
local hex = Color3.fromHex

Settings.ColorNames = { "Purple", "Blue", "Cyan", "Green", "Gold", "Orange", "Red", "Pink", "Gray", "Dark" }

-- { key, label, default, Min, Max, Choices, Icon = true for an icon name, ColorName = true for a name from ColorNames, Sound = true for the id of a sound }
local look: { any } = {
	{ "Corners", "Round corners", 1, Min = 0, Max = 2 },
	{ "Outline", "Outline width", 1, Min = 0, Max = 2 },
	{ "Depth", "Button height", 1, Min = 0, Max = 2 },
	{ "Size", "Size of all UI", 1, Min = 0.6, Max = 1.5 },
	{ "Shine", "Shine on buttons", true },
	{ "Font", "Font", "FredokaOne", Choices = { "FredokaOne", "LuckiestGuy", "Bangers", "Arcade", "GothamBlack", "SourceSansBold", "Cartoon", "SciFi", "PermanentMarker" } },
	{ "Ink", "Outlines", hex("1C1140") },
	{ "Paper", "Inside of windows", hex("F4EFFF") },
	{ "Text", "Text", hex("FFFFFF") },
	{ "Purple", "Purple", hex("8F4DFF") }, { "Blue", "Blue", hex("3D8BFF") }, { "Cyan", "Cyan", hex("36C9FF") }, { "Green", "Green", hex("3FCF5A") }, { "Gold", "Gold", hex("FFC928") },
	{ "Orange", "Orange", hex("FF9527") }, { "Red", "Red", hex("F5405C") }, { "Pink", "Pink", hex("FF68C3") }, { "Gray", "Gray", hex("9AA1C4") }, { "Dark", "Dark", hex("3B2F70") },
}

local menu: { any } = {
	{ "Side", "Side of the screen", "Left", Choices = { "Left", "Right" } },
	{ "Columns", "Buttons per row", 2, Min = 1, Max = 3 },
	{ "ButtonSize", "Button size", 78, Min = 50, Max = 120 },
	{ "CoinName", "Name of the money", "Coins" },
	{ "CoinIcon", "Money icon", "Coin", Icon = true },
	{ "ShowCoins", "Show money", true },
	{ "ShowPerSecond", "Show money per second", true },
}
Settings.MenuButtons = { { "Pets", "Paw", "Purple" }, { "Bag", "Backpack", "Orange" }, { "Shop", "Shop", "Green" }, { "Upgrades", "ArrowUp", "Blue" }, { "Tops", "Trophy", "Gold" } }
for _, b in Settings.MenuButtons do
	table.insert(menu, { `{b[1]}Show`, `{b[1]} button`, true })
	table.insert(menu, { `{b[1]}Text`, `{b[1]}: text`, b[1] })
	table.insert(menu, { `{b[1]}Icon`, `{b[1]}: icon`, b[2], Icon = true })
	table.insert(menu, { `{b[1]}Color`, `{b[1]}: color`, b[3], ColorName = true })
end

local boards: { any } = {
	{ "Refresh", "Seconds between saves", 60, Min = 30, Max = 600 },
	{ "Heads", "Show player pictures", true },
	{ "PlayerList", "Per second and time in the player list", true },
}
-- Player = the player attribute, or leaderstat, that the top is made from
Settings.Tops = { { Id = "Money", Player = "Coins", Title = "MONEY", Color = "FFC42E" }, { Id = "Time", Player = "PlayTime", Title = "TIME", Color = "46DCFF" }, { Id = "PerSecond", Player = "PerSecond", Title = "PER SECOND", Color = "6CF08A" } }
for _, t in Settings.Tops do
	table.insert(boards, { `{t.Id}Show`, `{t.Title} top`, true })
	table.insert(boards, { `{t.Id}Title`, `{t.Title}: title`, t.Title })
	table.insert(boards, { `{t.Id}Color`, `{t.Title}: color`, hex(t.Color) })
end

-- What the game can play. Level evens out the free Roblox sounds that are there at the start.
Settings.Sounds = {
	{ Id = "Click", Label = "Button", Asset = "15675032796", Level = 0.8 },
	{ Id = "Hover", Label = "Mouse over a button", Asset = "10066936758", Level = 0.5 },
	{ Id = "Tab", Label = "Tab", Asset = "10066942189", Level = 1 },
	{ Id = "Open", Label = "Window pops up", Asset = "15675055424", Level = 0.8 },
	{ Id = "Close", Label = "Window closes", Asset = "15675081158", Level = 0.7 },
	{ Id = "Toast", Label = "Message", Asset = "17208361335", Level = 0.7 },
	{ Id = "Error", Label = "Not possible", Asset = "15675062723", Level = 0.8 },
	{ Id = "Buy", Label = "Buying", Asset = "17208380755", Level = 1 },
	{ Id = "Coins", Label = "Getting money", Asset = "127645268874265", Level = 1.5 },
	{ Id = "Upgrade", Label = "Upgrade", Asset = "15675043410", Level = 0.9 },
	{ Id = "Equip", Label = "Wear or equip", Asset = "17208323435", Level = 0.9 },
	{ Id = "Drink", Label = "Potion", Asset = "15674975792", Level = 0.9 },
	{ Id = "BoostEnd", Label = "Potion runs out", Asset = "15675037413", Level = 0.9 },
	{ Id = "Delete", Label = "Release a pet", Asset = "15675075163", Level = 0.9 },
	{ Id = "EggShake", Label = "Egg shakes", Asset = "16480549841", Level = 0.8 },
	{ Id = "EggCrack", Label = "Egg opens", Asset = "16480560696", Level = 0.9 },
	{ Id = "Reveal", Label = "New pet", Asset = "15675046931", Level = 1.2 },
	{ Id = "RevealRare", Label = "Very rare pet", Asset = "15675016548", Level = 1.4 },
}
local sounds: { any } = { { "On", "Sounds", true }, { "Volume", "Volume", 0.6, Min = 0, Max = 1 } }
for _, s in Settings.Sounds do
	table.insert(sounds, { s.Id, s.Label, `rbxassetid://{s.Asset}`, Sound = true, Level = s.Level })
end

Settings.Groups = {
	{ Name = "Look", Title = "Colors and shapes", Icon = "Palette", Fields = look },
	{ Name = "Menu", Title = "Menu and money bar", Icon = "Menu", Fields = menu },
	{ Name = "Game", Title = "Game numbers", Icon = "Coins", Fields = {
		{ "StartingCoins", "Money at the start", 300, Min = 0 },
		{ "CoinsPerSecond", "Money per second", 5, Min = 0 },
		{ "MaxEquipped", "Pets at your side", 3, Min = 1, Max = 5 },
		{ "MaxPets", "Places for pets", 60, Min = 1, Max = 300 },
		{ "HatchDistance", "Distance to an egg or shop", 24, Min = 8, Max = 100 },
		{ "ShopAnywhere", "Shop works from the menu", true },
		{ "SaveData", "Save progress", true },
	} },
	{ Name = "Boards", Title = "Leaderboards", Icon = "Trophy", Fields = boards },
	{ Name = "Sounds", Title = "Sounds", Icon = "Sound", Fields = sounds },
} :: { any }

-- Ready-made looks. What a look does not list goes back to the default.
Settings.LookOrder = { "Candy", "Blocks", "Night", "Ocean", "Sunset", "Mint" }
Settings.Looks = {
	Candy = {},
	Blocks = { Corners = 0, Outline = 1.25, Depth = 1.3, Shine = false, Font = "Arcade", Paper = hex("E9E4D8"), Ink = hex("221620") },
	Night = { Paper = hex("2A2348"), Ink = hex("0D0820"), Purple = hex("6B4BFF"), Green = hex("18C988"), Blue = hex("2F7BFF"), Dark = hex("1B1438") },
	Ocean = { Corners = 1.5, Paper = hex("E2F6FF"), Ink = hex("06294D"), Purple = hex("1F7BE0"), Green = hex("12C2A0"), Orange = hex("FFB02E"), Pink = hex("FF7C8E"), Dark = hex("0F3E6E") },
	Sunset = { Corners = 0.7, Font = "LuckiestGuy", Paper = hex("FFF0DE"), Ink = hex("3A0F2A"), Purple = hex("E0457B"), Blue = hex("8A4DE8"), Green = hex("FF9F1C"), Dark = hex("5B1E44") },
	Mint = { Corners = 1.8, Outline = 0.7, Depth = 0.6, Paper = hex("F2FFF8"), Ink = hex("14403A"), Purple = hex("2BBF9B"), Green = hex("57D163"), Dark = hex("1F5A50") },
} :: { [string]: { [string]: any } }

local fields: { [string]: { [string]: any } } = {}
for _, group in Settings.Groups do
	fields[group.Name] = {}
	for _, field in group.Fields do
		fields[group.Name][field[1]] = field
	end
end

local function node(group: string): Instance?
	local folder = ReplicatedStorage:FindFirstChild(FOLDER)
	return folder and folder:FindFirstChild(group)
end

function Settings.field(group: string, key: string): any
	local field = fields[group] and fields[group][key]
	assert(field, `SkillForge Settings: there is no {group}.{key}`)
	return field
end

function Settings.default(group: string, key: string): any
	return Settings.field(group, key)[3]
end

-- Turns a value into one the setting accepts, or nil.
function Settings.check(group: string, key: string, value: any): any
	local field = Settings.field(group, key)
	if typeof(value) ~= typeof(field[3]) or (field.Choices and not table.find(field.Choices, value)) or (field.ColorName and not table.find(Settings.ColorNames, value)) then
		return nil
	elseif field.Sound then
		-- an id, a link to the Creator Store, or nothing for no sound
		local id = string.match(value, "^%s*(%d+)%s*$") or string.match(value, "^%s*rbxassetid://(%d+)%s*$") or string.match(value, "asset/(%d+)") or string.match(value, "id=(%d+)")
		return if id then `rbxassetid://{id}` elseif string.match(value, "^%s*$") then "" else nil
	elseif type(value) == "number" then
		return if value ~= value then nil else math.clamp(value, field.Min or -math.huge, field.Max or math.huge)
	end
	return value
end

function Settings.get(group: string, key: string): any
	local at = node(group)
	local value = if at then Settings.check(group, key, at:GetAttribute(key)) else nil
	return if value == nil then Settings.default(group, key) else value
end

-- Makes the folder and fills in what is missing. Values that are there already stay.
function Settings.install(): Instance
	local folder = ReplicatedStorage:FindFirstChild(FOLDER)
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = FOLDER
	end
	for _, group in Settings.Groups do
		local at = folder:FindFirstChild(group.Name)
		if not at then
			at = Instance.new("Configuration")
			at.Name = group.Name
			at.Parent = folder
		end
		for _, field in group.Fields do
			if at:GetAttribute(field[1]) == nil then
				at:SetAttribute(field[1], field[3])
			end
		end
	end
	folder.Parent = ReplicatedStorage
	return folder
end

function Settings.set(group: string, key: string, value: any)
	local checked = Settings.check(group, key, value)
	assert(checked ~= nil, `SkillForge Settings: {tostring(value)} does not fit {group}.{key}`)
	local at = Settings.install():FindFirstChild(group) :: Instance
	at:SetAttribute(key, checked)
end

-- Runs fn once per batch of changes in a group.
function Settings.changed(group: string, fn: () -> ())
	task.spawn(function()
		local at = ReplicatedStorage:WaitForChild(FOLDER, 1e8):WaitForChild(group, 1e8)
		local waiting = false
		at.AttributeChanged:Connect(function()
			if not waiting then
				waiting = true
				task.defer(function()
					waiting = false
					fn()
				end)
			end
		end)
	end)
end

return Settings
