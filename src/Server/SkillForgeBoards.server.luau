--[[
	Leaderboards: money, time played, money per second, and any number of your own.

	A top is made from a player attribute, or a leaderstat, with the same name. To get a top of
	wins, keep player:SetAttribute("Wins", n) or a leaderstat called Wins up to date and give a
	Board prop the Stat "Wins". This also works in games without the SkillForge pets.

	Scores are kept in one OrderedDataStore per top, SkillForgeTop_<Stat>, with the UserId as key.
	Register one of them in Creator Hub to also get Roblox's own Friends and Global leaderboard.
]]

local CollectionService = game:GetService("CollectionService")
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserService = game:GetService("UserService")

local Settings = require(ReplicatedStorage:WaitForChild("SkillForge"):WaitForChild("Settings"))

local ROWS = 10
local SHOW_EVERY = 5 -- seconds between updates with the scores of this server

Settings.install()
local out = Instance.new("Configuration")
out.Name = "SkillForgeTops"
out.Parent = ReplicatedStorage

-- player attribute by top
local source: { [string]: string } = {}
for _, t in Settings.Tops do
	source[t.Id] = t.Player
end
local function addBoard(part: Instance)
	local stat = part:GetAttribute("Stat")
	if type(stat) == "string" and stat ~= "" and not source[stat] then
		source[stat] = stat
	end
end
CollectionService:GetInstanceAddedSignal("SkillForgeBoard"):Connect(addBoard)
for _, part in CollectionService:GetTagged("SkillForgeBoard") do
	addBoard(part)
end

local function score(player: Player, stat: string): number?
	local value = player:GetAttribute(source[stat])
	if value == nil then
		local stats = player:FindFirstChild("leaderstats")
		local item = stats and stats:FindFirstChild(source[stat])
		value = if item and item:IsA("ValueBase") then (item :: any).Value else nil
	end
	return if type(value) == "number" and value == value then math.floor(math.clamp(value, 0, 9e15)) else nil
end

-- ───────── stores ─────────

local stores: { [string]: OrderedDataStore | false } = {}
local function storeOf(stat: string): OrderedDataStore?
	if stores[stat] == nil then
		local ok, result = pcall(DataStoreService.GetOrderedDataStore, DataStoreService, `SkillForgeTop_{stat}`)
		stores[stat] = if ok then result else false
	end
	return stores[stat] or nil
end

local saved: { [string]: { [number]: number } } = {} -- the best of all servers
local written: { [Player]: { [string]: number } } = {}

local function write(player: Player)
	if player:GetAttribute("NotLoaded") then
		return
	end
	local last = written[player] or {}
	for stat in source do
		local value, store = score(player, stat), storeOf(stat)
		-- time only counts once the old time is loaded
		if value and store and last[stat] ~= value and (stat ~= "Time" or player:GetAttribute("TimeLoaded")) then
			local ok, err = pcall(store.SetAsync, store, tostring(player.UserId), value)
			if ok then
				last[stat] = value
			else
				warn(`SkillForge: could not save the {stat} score of {player.Name}: {err}`)
			end
		end
	end
end

local function read(stat: string)
	local store = storeOf(stat)
	if not store then
		return
	end
	local ok, page = pcall(function()
		return store:GetSortedAsync(false, ROWS):GetCurrentPage()
	end)
	if ok then
		local list = {}
		for _, e in page do
			local id = tonumber(e.key)
			if id then
				list[id] = e.value
			end
		end
		saved[stat] = list
	end
end

-- ───────── showing ─────────

local names: { [number]: string } = {}
local function learnNames(ids: { number })
	local missing = {}
	for _, id in ids do
		if not names[id] then
			table.insert(missing, id)
		end
	end
	if #missing > 0 then
		local ok, infos = pcall(UserService.GetUserInfosByUserIdsAsync, UserService, missing)
		if ok then
			for _, info in infos do
				names[info.Id] = info.DisplayName
			end
		end
	end
end

local function show()
	for stat in source do
		local values = table.clone(saved[stat] or {})
		for _, player in Players:GetPlayers() do
			names[player.UserId] = player.DisplayName
			local value = score(player, stat)
			if value then
				values[player.UserId] = value
			end
		end
		local ids = {}
		for id in values do
			table.insert(ids, id)
		end
		table.sort(ids, function(a, b)
			return if values[a] ~= values[b] then values[a] > values[b] else a < b
		end)
		for i = #ids, ROWS + 1, -1 do
			ids[i] = nil
		end
		learnNames(ids)
		local rows = {}
		for i, id in ids do
			rows[i] = { Id = id, Name = names[id] or "Player", Value = values[id] }
		end
		out:SetAttribute(stat, HttpService:JSONEncode(rows))
	end
end

-- ───────── time played ─────────

local function onPlayer(player: Player)
	written[player] = {}
	player:SetAttribute("PlayTime", 0)
	local store = storeOf("Time")
	if store then
		local ok, before = pcall(store.GetAsync, store, tostring(player.UserId))
		if ok then
			player:SetAttribute("PlayTime", (player:GetAttribute("PlayTime") or 0) + (before or 0))
			player:SetAttribute("TimeLoaded", true)
		end
	end
	if Settings.get("Boards", "PlayerList") then
		local stats = player:WaitForChild("leaderstats", 20)
		if stats then
			local minutes = Instance.new("IntValue")
			minutes.Name = "Minutes"
			minutes.Value = (player:GetAttribute("PlayTime") or 0) // 60
			minutes.Parent = stats
		end
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end
Players.PlayerRemoving:Connect(function(player)
	write(player)
	written[player] = nil
end)
game:BindToClose(function()
	-- PlayerRemoving starts the last writes; give them a moment
	task.wait(2)
end)

local clock, sinceSave, sinceShow = 0, math.huge, math.huge
while true do
	local dt = task.wait(1)
	clock += dt
	local whole = math.floor(clock)
	clock -= whole
	for player in written do
		local t = (player:GetAttribute("PlayTime") or 0) + whole
		player:SetAttribute("PlayTime", t)
		local stats = player:FindFirstChild("leaderstats")
		local minutes = stats and stats:FindFirstChild("Minutes")
		if minutes then
			(minutes :: IntValue).Value = t // 60
		end
	end
	sinceSave += dt
	sinceShow += dt
	if sinceSave >= Settings.get("Boards", "Refresh") then
		sinceSave = 0
		task.spawn(function()
			for player in table.clone(written) do
				write(player)
			end
			for stat in table.clone(source) do
				read(stat)
			end
		end)
	end
	if sinceShow >= SHOW_EVERY then
		sinceShow = 0
		task.spawn(show)
	end
end
