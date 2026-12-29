--[[
	Pet server: coins, hatching, inventory, equipping, saving. All rolls and prices are
	decided here; clients only ask. Pets are drawn by the client from ReplicatedStorage.PetTemplates.
]]

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Config = require(Kit.PetConfig)
local PetForge = require(Kit.PetForge)

type Pet = { Id: string, Pet: string, Variant: string }
type Data = { Coins: number, Pets: { Pet }, Equipped: { string } }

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

local function nearEgg(player: Player, eggId: string): boolean
	local character = player.Character
	if not character then
		return false
	end
	local at = character:GetPivot().Position
	for _, stand in CollectionService:GetTagged("SkillForgeEgg") do
		if stand:GetAttribute("Egg") == eggId and stand:IsA("BasePart") and (stand.Position - at).Magnitude <= Config.HatchDistance then
			return true
		end
	end
	return false
end

-- ───────── player data ─────────

local store: DataStore? = nil
if Config.SaveData then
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
	return { Coins = Config.StartingCoins, Pets = {}, Equipped = {} }
end

local function multiplier(data: Data): number
	local m = 1
	for _, pet in data.Pets do
		if table.find(data.Equipped, pet.Id) then
			m += Config.bonusOf(pet)
		end
	end
	return m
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
	Sync:FireClient(player, { Coins = data.Coins, Pets = data.Pets, Equipped = data.Equipped, Multiplier = multiplier(data) })
end

local function setCoins(player: Player, value: number)
	local data = sessions[player]
	data.Coins = value
	local stat = player:FindFirstChild("leaderstats") and (player :: any).leaderstats:FindFirstChild("Coins")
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
			data.Equipped = saved.Equipped or {}
		elseif not ok then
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
	local coins = Instance.new("IntValue")
	coins.Name = "Coins"
	coins.Parent = stats
	stats.Parent = player
	sessions[player] = data
	setCoins(player, data.Coins)
	for _, pet in data.Pets do
		if table.find(data.Equipped, pet.Id) then
			ensureTemplate(pet.Pet, pet.Variant)
		end
	end
	publish(player)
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
	elseif not nearEgg(player, eggId) then
		return false, "Move closer to the egg"
	elseif #data.Pets + amount > Config.MaxPets then
		return false, "Your pet bag is full"
	elseif data.Coins < egg.Price * amount then
		return false, "Not enough coins"
	end
	setCoins(player, data.Coins - egg.Price * amount)
	local won = {}
	for _ = 1, amount do
		local petId, variant = Config.roll(eggId, rng)
		local pet = { Id = HttpService:GenerateGUID(false), Pet = petId, Variant = variant }
		table.insert(data.Pets, pet)
		table.insert(won, pet)
		if #data.Equipped < Config.MaxEquipped then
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
	elseif #data.Equipped >= Config.MaxEquipped then
		return false, `You can only equip {Config.MaxEquipped} pets`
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
	for i = 1, math.min(Config.MaxEquipped, #sorted) do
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

for id in Config.Pets do
	ensureTemplate(id, "Normal")
end
for _, stand in CollectionService:GetTagged("SkillForgeEgg") do
	setUpEgg(stand)
end
net.Parent = ReplicatedStorage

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

local elapsed = 0
while true do
	task.wait(1)
	elapsed += 1
	for player, data in sessions do
		setCoins(player, data.Coins + Config.CoinsPerSecond * multiplier(data))
		Sync:FireClient(player, { Coins = data.Coins })
		if elapsed % 120 == 0 then
			task.spawn(save, player)
		end
	end
end
