--[[
	Use SkillForge from your own server scripts:

		local Api = require(game.ServerScriptService.SkillForgeApi)
		Api.addCoins(player, 50)
		Api.takeCoins(player, 20)           -- false when the player has less than that
		Api.giveItem(player, "CoinPotion", 3)
		Api.givePet(player, "Kitsune", "Golden")
		Api.getData(player)                 -- read only, nil while it is loading

	Every function returns false for a player whose data is not loaded. A wrong item, pet or amount
	is an error that says what is wrong.
]]

local Api = {}

local impl: { [string]: (...any) -> any }?

-- SkillForgePets calls this once when it starts.
function Api.connect(functions: any)
	impl = functions
end

local function call(name: string, ...: any): any
	while not impl do
		task.wait()
	end
	return (impl :: any)[name](...)
end

function Api.addCoins(player: Player, amount: number): boolean
	return call("addCoins", player, amount)
end

function Api.takeCoins(player: Player, amount: number): boolean
	return call("takeCoins", player, amount)
end

function Api.giveItem(player: Player, itemId: string, amount: number?): boolean
	return call("giveItem", player, itemId, amount or 1)
end

function Api.givePet(player: Player, petId: string, variant: string?): boolean
	return call("givePet", player, petId, variant or "Normal")
end

function Api.getData(player: Player): any
	return call("getData", player)
end

return Api
