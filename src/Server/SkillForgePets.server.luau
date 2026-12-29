--[[
	Game server: money, eggs, pets, the shop, the bag, upgrades and saving. All rolls and prices
	are decided here; clients only ask. Pets are drawn by the client from
	ReplicatedStorage.PetTemplates. Your own scripts can use SkillForgeApi.
]]

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Config = require(Kit.PetConfig)
local PetForge = require(Kit.PetForge)
local Rules = require(Kit.Rules)
local Settings = require(Kit.Settings)
local ShopConfig = require(Kit.ShopConfig)
local Api = require(script.Parent:WaitForChild("SkillForgeApi"))

type Pet = { Id: string, Pet: string, Variant: string }
type Data = {
	Coins: number, Pets: { Pet }, Equipped: { string },
	Items: { [string]: number }, -- how many of each item
	Worn: { [string]: string }, -- worn item by kind
	Upgrades: { [string]: number }, -- levels
	Boosts: { [string]: { Power: number, Left: number } }, -- seconds left by boost
}

Settings.install()

-- ───────── network ─────────

local net = Instance.new("Folder")
net.Name = "SkillForgeNet"
local function remote(class: string, name: string): any
	local r = Instance.new(class)
	r.Name = name
	r.Parent = net
	return r
end
local Action: RemoteFunction = remote("RemoteFunction", "Action")
local Sync: RemoteEvent = remote("RemoteEvent", "Sync")

-- ───────── pet and egg models ─────────

local templates = Instance.new("Folder")
templates.Name = "PetTemplates"
templates.Parent = ReplicatedStorage

local building: { [string]: boolean } = {}
local function ensureTemplate(petId: string, variant: string)
	local key = `{petId}_{variant}`
	while building[key] do
		task.wait()
	end
	if templates:FindFirstChild(key) then
		return
	end
	building[key] = true
	local ok, result = pcall(PetForge.build, Config.Pets[petId].Species, { variant = variant, name = key })
	if ok then
		result.Parent = templates
	else
		warn(`SkillForge: could not build {key}: {result}`)
	end
	building[key] = nil
end

-- Any part tagged SkillForgeEgg with an Egg attribute becomes a hatchable egg.
local function setUpEgg(stand: Instance)
	local id = stand:GetAttribute("Egg")
	local egg = id and Config.Eggs[id]
	if not egg or not stand:IsA("BasePart") or stand:FindFirstChild("Egg") then
		return
	end
	local mesh = PetForge.buildEgg(egg.Colors, { scale = 1.7 })
	mesh.CFrame = stand.CFrame * CFrame.new(0, stand.Size.Y / 2 + 2.1, 0)
	mesh.Parent = stand
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Open"
	prompt.ObjectText = egg.Name
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt.Parent = mesh
end
CollectionService:GetInstanceAddedSignal("SkillForgeEgg"):Connect(setUpEgg)

local function near(player: Player, tag: string, attribute: string, value: string?): boolean
	local character = player.Character
	if not character then
		return false
	end
	local at = character:GetPivot().Position
	for _, part in CollectionService:GetTagged(tag) do
		if part:IsA("BasePart") and (value == nil or part:GetAttribute(attribute) == value) and (part.Position - at).Magnitude <= Rules.setting("HatchDistance") then
			return true
		end
	end
	return false
end

-- ───────── player data ─────────

local store: DataStore? = nil
if Rules.setting("SaveData") then
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(Config.DataStoreName)
	end)
	if ok then
		store = result
	else
		warn("SkillForge: saving is off in this session. It needs a published place with Studio API access.")
	end
end

local sessions: { [Player]: Data } = {}
local canSave: { [Player]: boolean } = {}
local busy: { [Player]: boolean } = {}
local restricted: { [Player]: boolean } = {}

local function fresh(): Data
	return { Coins = Rules.setting("StartingCoins"), Pets = {}, Equipped = {}, Items = {}, Worn = {}, Upgrades = {}, Boosts = {} }
end

local function publish(player: Player)
	local data = sessions[player]
	if not data then
		return
	end
	local shown = {}
	for _, pet in data.Pets do
		if table.find(data.Equipped, pet.Id) then
			table.insert(shown, { Id = pet.Id, Pet = pet.Pet, Variant = pet.Variant })
		end
	end
	-- every client reads this attribute to draw the pets of every player
	player:SetAttribute("EquippedPets", HttpService:JSONEncode(shown))
	local rate = Rules.baseRate(data)
	player:SetAttribute("PerSecond", rate)
	local stat = player:FindFirstChild("leaderstats") and (player :: any).leaderstats:FindFirstChild("Per second")
	if stat then
		stat.Value = math.floor(rate)
	end
	Sync:FireClient(player, {
		Coins = data.Coins, Pets = data.Pets, Equipped = data.Equipped, Items = data.Items, Worn = data.Worn, Upgrades = data.Upgrades, Boosts = data.Boosts,
		Rate = Rules.rate(data), Luck = Rules.luck(data), MaxEquipped = Rules.maxEquipped(data), MaxPets = Rules.maxPets(data),
	})
end

local function setCoins(player: Player, value: number)
	local data = sessions[player]
	data.Coins = value
	player:SetAttribute("Coins", math.floor(value))
	local stat = player:FindFirstChild("leaderstats") and (player :: any).leaderstats:FindFirstChild(Settings.get("Menu", "CoinName"))
	if stat then
		stat.Value = math.floor(value)
	end
end

local function save(player: Player)
	local data = sessions[player]
	if not (store and data and canSave[player]) then
		return
	end
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(`User_{player.UserId}`, function()
			return data, { player.UserId }
		end)
	end)
	if not ok then
		warn(`SkillForge: saving {player.Name} failed: {err}`)
	end
end

-- ───────── speed, trails and tools on the character ─────────

local function dress(player: Player)
	local data, character = sessions[player], player.Character
	if not data or not character then
		return
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local extra = Rules.extraSpeed(data)
	if humanoid and (extra > 0 or humanoid:GetAttribute("SkillForgeSpeed")) then
		-- games that never use speed items keep their own WalkSpeed code
		humanoid.WalkSpeed = StarterPlayer.CharacterWalkSpeed + extra
		humanoid:SetAttribute("SkillForgeSpeed", true)
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	local trail = root and root:FindFirstChild("SkillForgeTrail")
	local wanted = data.Worn.Trail and ShopConfig.Items[data.Worn.Trail]
	if trail and (not wanted or trail:GetAttribute("Item") ~= data.Worn.Trail) then
		trail:Destroy()
		trail = nil
	end
	if root and wanted and not trail then
		local folder = Instance.new("Folder")
		folder.Name = "SkillForgeTrail"
		folder:SetAttribute("Item", data.Worn.Trail)
		local ends = {}
		for i, y in { 1.1, -1.6 } do
			local a = Instance.new("Attachment")
			a.Name = `Trail{i}`
			a.Position = Vector3.new(0, y, 0.5)
			a.Parent = root
			ends[i] = a
			folder.Destroying:Once(function()
				a:Destroy()
			end)
		end
		local colors = {}
		for i, c in wanted.Colors do
			colors[i] = ColorSequenceKeypoint.new((i - 1) / math.max(1, #wanted.Colors - 1), Color3.fromHex(c))
		end
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = ends[1], ends[2]
		t.Color = if #colors > 1 then ColorSequence.new(colors) else ColorSequence.new(colors[1].Value)
		t.Transparency = NumberSequence.new(0.1, 1)
		t.Lifetime, t.LightEmission, t.FaceCamera = 0.7, 0.6, true
		t.Parent = folder
		folder.Parent = root
	end
	-- one worn tool, cloned from ServerStorage.SkillForgeItems
	local tool = data.Worn.Tool
	local has = false
	for _, place in { character, player:FindFirstChildOfClass("Backpack") } do
		for _, item in place:GetChildren() do
			local id = item:IsA("Tool") and item:GetAttribute("SkillForgeItem")
			if id and id == tool then
				has = true
			elseif id then
				item:Destroy()
			end
		end
	end
	if tool and not has then
		local folder = ServerStorage:FindFirstChild("SkillForgeItems")
		local source = folder and folder:FindFirstChild(tool)
		if source then
			local copy = source:Clone()
			copy:SetAttribute("SkillForgeItem", tool)
			copy.Parent = player:FindFirstChildOfClass("Backpack")
		else
			warn(`SkillForge: put a Tool named {tool} in ServerStorage.SkillForgeItems`)
		end
	end
end

local function onPlayer(player: Player)
	local data = fresh()
	if store then
		local ok, saved = pcall(function()
			return (store :: DataStore):GetAsync(`User_{player.UserId}`)
		end)
		-- after a failed load nothing is saved, so old progress is never overwritten
		canSave[player] = ok
		if ok and type(saved) == "table" then
			data.Coins = tonumber(saved.Coins) or data.Coins
			for _, pet in saved.Pets or {} do
				if Config.Pets[pet.Pet] then
					table.insert(data.Pets, pet)
				end
			end
			for _, key in { "Equipped", "Items", "Worn", "Upgrades", "Boosts" } do
				if type(saved[key]) == "table" then
					(data :: any)[key] = saved[key]
				end
			end
		elseif not ok then
			player:SetAttribute("NotLoaded", true) -- the leaderboards leave the old score alone
			warn(`SkillForge: could not load {player.Name}, progress will not be saved: {saved}`)
		end
	end
	if not player.Parent then
		return
	end
	if Config.CoinsAreSoldForRobux then
		local ok, policy = pcall(PolicyService.GetPolicyInfoForPlayerAsync, PolicyService, player)
		restricted[player] = not ok or policy.ArePaidRandomItemsRestricted
	end
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for i, name in { Settings.get("Menu", "CoinName"), if Settings.get("Boards", "PlayerList") then "Per second" else nil } do
		local value = Instance.new("IntValue")
		value.Name = name
		local priority = Instance.new("NumberValue")
		priority.Name, priority.Value = "Priority", 10 - i
		priority.Parent = value
		value.Parent = stats
	end
	stats.Parent = player
	sessions[player] = data
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart", 10)
		character:WaitForChild("Humanoid", 10)
		dress(player)
	end)
	task.spawn(dress, player)
	setCoins(player, data.Coins)
	for _, pet in data.Pets do
		if table.find(data.Equipped, pet.Id) then
			ensureTemplate(pet.Pet, pet.Variant)
		end
	end
	publish(player)
	-- the bag also shows the pets that are not equipped
	for _, pet in table.clone(data.Pets) do
		ensureTemplate(pet.Pet, pet.Variant)
		task.wait()
	end
end

-- ───────── actions ─────────

local rng = Random.new()

local actions: { [string]: (Player, Data, any, any) -> (boolean, any) } = {}

function actions.Sync(player)
	publish(player)
	return true, nil
end

function actions.Hatch(player, data, eggId, amount)
	local egg = type(eggId) == "string" and Config.Eggs[eggId]
	if not egg or (amount ~= 1 and amount ~= 3) then
		return false, "Unknown egg"
	elseif restricted[player] then
		return false, "Eggs are not available in your region"
	elseif not near(player, "SkillForgeEgg", "Egg", eggId) then
		return false, "Move closer to the egg"
	elseif #data.Pets + amount > Rules.maxPets(data) then
		return false, "Your pet bag is full"
	elseif data.Coins < egg.Price * amount then
		return false, "Not enough money"
	end
	setCoins(player, data.Coins - egg.Price * amount)
	local won = {}
	for _ = 1, amount do
		local petId, variant = Rules.roll(eggId, Rules.luck(data), rng)
		local pet = { Id = HttpService:GenerateGUID(false), Pet = petId, Variant = variant }
		table.insert(data.Pets, pet)
		table.insert(won, pet)
		if #data.Equipped < Rules.maxEquipped(data) then
			table.insert(data.Equipped, pet.Id)
		end
	end
	for _, pet in won do
		ensureTemplate(pet.Pet, pet.Variant)
	end
	publish(player)
	return true, won
end

local function owned(data: Data, id: any): Pet?
	for _, pet in data.Pets do
		if pet.Id == id then
			return pet
		end
	end
	return nil
end

function actions.Toggle(player, data, id)
	local pet = owned(data, id)
	if not pet then
		return false, "Pet not found"
	end
	local at = table.find(data.Equipped, id)
	if at then
		table.remove(data.Equipped, at)
	elseif #data.Equipped >= Rules.maxEquipped(data) then
		return false, `You can only equip {Rules.maxEquipped(data)} pets`
	else
		ensureTemplate(pet.Pet, pet.Variant)
		table.insert(data.Equipped, id)
	end
	publish(player)
	return true, nil
end

function actions.EquipBest(player, data)
	local sorted = table.clone(data.Pets)
	table.sort(sorted, function(a, b)
		return Config.bonusOf(a) > Config.bonusOf(b)
	end)
	data.Equipped = {}
	for i = 1, math.min(Rules.maxEquipped(data), #sorted) do
		ensureTemplate(sorted[i].Pet, sorted[i].Variant)
		table.insert(data.Equipped, sorted[i].Id)
	end
	publish(player)
	return true, nil
end

function actions.Release(player, data, id)
	for i, pet in data.Pets do
		if pet.Id == id then
			table.remove(data.Pets, i)
			local at = table.find(data.Equipped, id)
			if at then
				table.remove(data.Equipped, at)
			end
			publish(player)
			return true, nil
		end
	end
	return false, "Pet not found"
end

local function atShop(player: Player): boolean
	return Rules.setting("ShopAnywhere") or near(player, "SkillForgeShop", "Shop")
end

function actions.Buy(player, data, id)
	local item = type(id) == "string" and ShopConfig.Items[id]
	if not item or not item.Price then
		return false, "This is not for sale"
	elseif not atShop(player) then
		return false, "Go to a shop first"
	elseif item.Kind ~= "Boost" and (data.Items[id] or 0) > 0 then
		return false, "You already have this"
	elseif data.Coins < item.Price then
		return false, "Not enough money"
	end
	setCoins(player, data.Coins - item.Price)
	data.Items[id] = (data.Items[id] or 0) + 1
	publish(player)
	return true, nil
end

-- Drinks a potion, or puts a trail or tool on or off.
function actions.Use(player, data, id)
	local item = type(id) == "string" and ShopConfig.Items[id]
	if not item or (data.Items[id] or 0) < 1 then
		return false, "You do not have this"
	end
	if item.Kind == "Boost" then
		local on = data.Boosts[item.Boost]
		if on and on.Power ~= item.Power then
			return false, "Another potion of this kind still works"
		end
		data.Boosts[item.Boost] = { Power = item.Power, Left = (if on then on.Left else 0) + item.Seconds }
		data.Items[id] = if data.Items[id] > 1 then data.Items[id] - 1 else nil :: any
	else
		data.Worn[item.Kind] = if data.Worn[item.Kind] == id then nil :: any else id
	end
	dress(player)
	publish(player)
	return true, nil
end

function actions.Upgrade(player, data, id)
	if type(id) ~= "string" or not ShopConfig.Upgrades[id] then
		return false, "Unknown upgrade"
	elseif not atShop(player) then
		return false, "Go to a shop first"
	end
	local price = Rules.upgradePrice(data, id)
	if not price then
		return false, "This is already at the top"
	elseif data.Coins < price then
		return false, "Not enough money"
	end
	setCoins(player, data.Coins - price)
	data.Upgrades[id] = (data.Upgrades[id] or 0) + 1
	dress(player)
	publish(player)
	return true, nil
end

-- 0/0 and the like would wipe the money of a player, so say where it came from instead
local function checked(amount: any): number
	assert(type(amount) == "number" and amount == amount and math.abs(amount) < math.huge, `SkillForge: {amount} is not an amount`)
	return amount
end

Api.connect({
	addCoins = function(player: Player, amount: number): boolean
		local data = sessions[player]
		if data then
			setCoins(player, math.max(0, data.Coins + checked(amount)))
			Sync:FireClient(player, { Coins = data.Coins, Gained = amount })
		end
		return data ~= nil
	end,
	takeCoins = function(player: Player, amount: number): boolean
		local data = sessions[player]
		if not data or checked(amount) < 0 or data.Coins < amount then
			return false
		end
		setCoins(player, data.Coins - amount)
		Sync:FireClient(player, { Coins = data.Coins })
		return true
	end,
	giveItem = function(player: Player, id: string, amount: number): boolean
		assert(ShopConfig.Items[id], `SkillForge: there is no item {id} in ShopConfig`)
		local data = sessions[player]
		if data then
			data.Items[id] = (data.Items[id] or 0) + math.max(1, math.floor(checked(amount)))
			publish(player)
		end
		return data ~= nil
	end,
	givePet = function(player: Player, id: string, variant: string): boolean
		assert(Config.Pets[id], `SkillForge: there is no pet {id} in PetConfig`)
		local data = sessions[player]
		if data then
			ensureTemplate(id, variant)
			table.insert(data.Pets, { Id = HttpService:GenerateGUID(false), Pet = id, Variant = variant })
			publish(player)
		end
		return data ~= nil
	end,
	getData = function(player: Player): any
		return sessions[player]
	end,
})

Action.OnServerInvoke = function(player: Player, name: any, a: any, b: any)
	local data, action = sessions[player], type(name) == "string" and actions[name]
	if not data or not action then
		return false, "Not ready yet"
	elseif busy[player] then
		return false, "Slow down"
	end
	busy[player] = true
	local ok, success, result = pcall(action, player, data, a, b)
	task.delay(0.1, function()
		busy[player] = nil
	end)
	if not ok then
		warn(`SkillForge: {name} failed: {success}`)
		return false, "Something went wrong"
	end
	return success, result
end

-- ───────── start ─────────

net.Parent = ReplicatedStorage
-- side by side, because storing a mesh waits for the engine
for id in Config.Pets do
	task.spawn(ensureTemplate, id, "Normal")
end
for _, stand in CollectionService:GetTagged("SkillForgeEgg") do
	task.spawn(setUpEgg, stand)
end

Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	save(player)
	sessions[player], canSave[player], busy[player], restricted[player] = nil, nil, nil, nil
end)
game:BindToClose(function()
	local left = 0
	for player in sessions do
		left += 1
		task.spawn(function()
			save(player)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end)

-- a change in Settings counts at once
Settings.changed("Game", function()
	for player in sessions do
		publish(player)
	end
end)

local elapsed = 0
while true do
	local dt = task.wait(1)
	elapsed += 1
	for player, data in sessions do
		setCoins(player, data.Coins + Rules.rate(data) * dt)
		local over = false
		for kind, b in data.Boosts do
			b.Left -= dt
			if b.Left <= 0 then
				data.Boosts[kind] = nil
				over = true
			end
		end
		if over then
			dress(player)
			publish(player)
		else
			Sync:FireClient(player, { Coins = data.Coins })
		end
		if elapsed % 120 == 0 then
			task.spawn(save, player)
		end
	end
end
