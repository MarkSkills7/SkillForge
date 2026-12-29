--[[
	Client side of the connection to the SkillForgePets server script.

		Net.call("Buy", "CoinPotion")          -- asks the server, returns ok and a result
		Net.onState(function(state, change) end) -- runs now and whenever the server sends news
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

-- the player's own data, kept up to date by the server
Net.State = { Coins = 0, Pets = {}, Equipped = {}, Items = {}, Worn = {}, Upgrades = {}, Boosts = {}, Rate = 0, Luck = 1, Multiplier = 1, MaxEquipped = 3, MaxPets = 60 } :: any

local remotes = ReplicatedStorage:WaitForChild("SkillForgeNet", 1e8)
local Action: RemoteFunction = remotes:WaitForChild("Action") :: any
local Sync: RemoteEvent = remotes:WaitForChild("Sync") :: any

local listeners: { (any, any) -> () } = {}
local ready = false

function Net.call(name: string, a: any?, b: any?): (boolean, any)
	local ok, success, result = pcall(Action.InvokeServer, Action, name, a, b)
	if not ok then
		return false, "Connection problem"
	end
	return success, result
end

function Net.onState(fn: (any, any) -> ())
	table.insert(listeners, fn)
	if ready then
		task.spawn(fn, Net.State, Net.State)
	end
end

Sync.OnClientEvent:Connect(function(change)
	for k, v in change do
		Net.State[k] = v
	end
	ready = ready or change.Pets ~= nil
	if ready then
		for _, fn in listeners do
			task.spawn(fn, Net.State, change)
		end
	end
end)
task.spawn(function()
	-- the server answers false until the player's data is loaded
	while not ready do
		Net.call("Sync")
		task.wait(1)
	end
end)

return Net
