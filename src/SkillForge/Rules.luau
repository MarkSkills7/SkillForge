--[[
	The maths of the game, shared by the server and the UI so both always show the same numbers.
	`data` is the saved data of a player: Coins, Pets, Equipped, Items, Worn, Upgrades, Boosts.
]]

local PetConfig = require(script.Parent.PetConfig) :: any
local Settings = require(script.Parent.Settings)
local ShopConfig = require(script.Parent.ShopConfig)

local Rules = {}

-- A number from Settings. A PetConfig from SkillForge 1 still wins, so old games stay the same.
function Rules.setting(key: string): any
	local old = PetConfig[key]
	return if old ~= nil then old else Settings.get("Game", key)
end

local function added(data: any, id: string): number
	local upgrade = ShopConfig.Upgrades[id]
	return if upgrade then math.min(data.Upgrades[id] or 0, upgrade.Max) * upgrade.Step else 0
end

local function boost(data: any, kind: string): number?
	local b = data.Boosts[kind]
	return if b and b.Left > 0 then b.Power else nil
end

-- Price of the next level, or nil when the upgrade is full.
function Rules.upgradePrice(data: any, id: string): number?
	local upgrade, level = ShopConfig.Upgrades[id], data.Upgrades[id] or 0
	return if level >= upgrade.Max then nil else math.floor(upgrade.Price * upgrade.Growth ^ level)
end

-- Money per second without potions, which is what the leaderboard shows.
function Rules.baseRate(data: any): number
	local pets = 1
	for _, pet in data.Pets do
		if table.find(data.Equipped, pet.Id) then
			pets += PetConfig.bonusOf(pet)
		end
	end
	return Rules.setting("CoinsPerSecond") * pets * (1 + added(data, "Coins"))
end

function Rules.rate(data: any): number
	return Rules.baseRate(data) * (boost(data, "Coins") or 1)
end

function Rules.maxEquipped(data: any): number
	return Rules.setting("MaxEquipped") + added(data, "Team")
end

function Rules.maxPets(data: any): number
	return Rules.setting("MaxPets") + added(data, "Space")
end

function Rules.extraSpeed(data: any): number
	return added(data, "Speed") + (boost(data, "Speed") or 0)
end

-- How many times likelier Golden and Shadow pets are for this player.
function Rules.luck(data: any): number
	return (1 + added(data, "Luck")) * (boost(data, "Luck") or 1)
end

-- Chance of a variant in percent at this luck. The egg window shows exactly these numbers.
function Rules.variantChance(variant: any, luck: number): number
	local sum = 0
	for _, v in PetConfig.Variants do
		sum += v.Chance
	end
	return variant.Chance * math.min(luck, 90 / math.max(sum, 0.001))
end

-- Picks a pet and a variant for one egg.
function Rules.roll(eggId: string, luck: number, rng: Random): (string, string)
	local pets = PetConfig.Eggs[eggId].Pets
	local n, chosen = rng:NextNumber(0, 100), pets[1][1]
	for _, e in pets do
		n -= e[2]
		if n < 0 then
			chosen = e[1]
			break
		end
	end
	local v = rng:NextNumber(0, 100)
	for _, option in PetConfig.Variants do
		v -= Rules.variantChance(option, luck)
		if v < 0 then
			return chosen, option.Name
		end
	end
	return chosen, "Normal"
end

return Rules
