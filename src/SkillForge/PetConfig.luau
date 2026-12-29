--[[
	Pets, eggs and their odds. The numbers of the game (money per second, how many pets, saving)
	are in Settings, items and upgrades are in ShopConfig.
	A pet's Species is a preset name from PetSpecies, or your own table for PetForge.
]]

local Config = {}

Config.DataStoreName = "SkillForgePets_v1"

-- Set to true if players can buy money (or anything that buys eggs) with Robux. The server
-- then refuses eggs for players whose region restricts paid random items.
Config.CoinsAreSoldForRobux = false

Config.Rarities = {
	Common = { Order = 1, Color = "Gray" },
	Rare = { Order = 2, Color = "Blue" },
	Epic = { Order = 3, Color = "Purple" },
	Legendary = { Order = 4, Color = "Orange" },
	Mythic = { Order = 5, Color = "Pink" },
}

-- Bonus = extra coins, 0.5 is +50%.
Config.Pets = {
	BiscuitPup = { Name = "Biscuit Pup", Species = "BiscuitPup", Rarity = "Common", Bonus = 0.1 },
	Cloudhop = { Name = "Cloudhop Bunny", Species = "Cloudhop", Rarity = "Common", Bonus = 0.15 },
	NebulaCat = { Name = "Nebula Cat", Species = "NebulaCat", Rarity = "Rare", Bonus = 0.4 },
	Frostfang = { Name = "Frostfang Wolf", Species = "Frostfang", Rarity = "Rare", Bonus = 0.5 },
	Bloomstag = { Name = "Bloomstag", Species = "Bloomstag", Rarity = "Epic", Bonus = 1 },
	PrismPegasus = { Name = "Prism Pegasus", Species = "PrismPegasus", Rarity = "Epic", Bonus = 1.25 },
	Emberwing = { Name = "Emberwing Dragon", Species = "Emberwing", Rarity = "Legendary", Bonus = 3 },
	TidalKraken = { Name = "Tidal Kraken", Species = "TidalKraken", Rarity = "Legendary", Bonus = 3.5 },
	SolarPhoenix = { Name = "Solar Phoenix", Species = "SolarPhoenix", Rarity = "Mythic", Bonus = 8 },
	Kitsune = { Name = "Ninefold Kitsune", Species = "Kitsune", Rarity = "Mythic", Bonus = 10 },
	CinderRam = { Name = "Cinder Ram", Species = "CinderRam", Rarity = "Epic", Bonus = 2 },
	FrostJarl = { Name = "Frost Jarl", Species = "FrostJarl", Rarity = "Epic", Bonus = 2.5 },
	DunePharaoh = { Name = "Dune Pharaoh", Species = "DunePharaoh", Rarity = "Legendary", Bonus = 6 },
	VoidRaven = { Name = "Void Raven", Species = "VoidRaven", Rarity = "Legendary", Bonus = 7 },
	AbyssWarden = { Name = "Abyss Warden", Species = "AbyssWarden", Rarity = "Mythic", Bonus = 20 },
}

-- Chance is in percent and each egg has to add up to 100. Players see these numbers.
Config.Eggs = {
	Meadow = {
		Name = "Meadow Egg", Price = 100, Colors = { "FFF3D6", "5FD068", "FFB03A" },
		Pets = { { "BiscuitPup", 50 }, { "Cloudhop", 34 }, { "NebulaCat", 11 }, { "Frostfang", 5 } },
	},
	Blossom = {
		Name = "Blossom Egg", Price = 750, Colors = { "FFE1F2", "FF6CC4", "9A4BFF" },
		Pets = { { "NebulaCat", 45 }, { "Frostfang", 32 }, { "Bloomstag", 14 }, { "PrismPegasus", 8 }, { "Emberwing", 1 } },
	},
	Ember = {
		Name = "Ember Egg", Price = 5000, Colors = { "4A2A6B", "FF7A1F", "FFD23A" },
		Pets = { { "Bloomstag", 48 }, { "PrismPegasus", 34 }, { "Emberwing", 10 }, { "TidalKraken", 7 }, { "SolarPhoenix", 0.7 }, { "Kitsune", 0.3 } },
	},
	Titan = {
		Name = "Titan Egg", Price = 25000, Colors = { "24449A", "2BEBFF", "FFC62B" },
		Pets = { { "CinderRam", 46 }, { "FrostJarl", 36 }, { "DunePharaoh", 11 }, { "VoidRaven", 6.5 }, { "AbyssWarden", 0.5 } },
	},
}
Config.EggOrder = { "Meadow", "Blossom", "Ember", "Titan" }

-- Every hatched pet can also roll a variant. Chances in percent.
Config.Variants = {
	{ Name = "Shadow", Chance = 0.5, Multiplier = 4 },
	{ Name = "Golden", Chance = 2.5, Multiplier = 2 },
}

function Config.bonusOf(pet: { Pet: string, Variant: string }): number
	local info = Config.Pets[pet.Pet]
	local k = 1
	for _, v in Config.Variants do
		if v.Name == pet.Variant then
			k = v.Multiplier
		end
	end
	return if info then info.Bonus * k else 0
end

-- A game made with the SkillForge skill keeps its own pets and eggs in ReplicatedStorage.SkillForgeDesign.
-- What is listed there takes the place of the samples above.
local design = script.Parent.Parent:FindFirstChild("SkillForgeDesign")
for key, value in if design then require(design) :: any else {} do
	if table.find({ "Pets", "Eggs", "EggOrder", "Rarities", "Variants", "DataStoreName", "CoinsAreSoldForRobux" }, key) then
		(Config :: any)[key] = value
	end
end

-- Pets made with the plugin live in ReplicatedStorage.SkillForgeCustomPets, one module each.
-- A pet that names an egg takes its Chance from the other pets in that egg in proportion.
local custom = script.Parent.Parent:FindFirstChild("SkillForgeCustomPets")
for _, module in if custom then custom:GetChildren() else {} do
	local pet = require(module) :: any
	Config.Pets[module.Name] = pet
	local egg = Config.Eggs[pet.Egg]
	if egg and pet.Chance > 0 and pet.Chance < 100 then
		for _, e in egg.Pets do
			e[2] *= (100 - pet.Chance) / 100
		end
		table.insert(egg.Pets, { module.Name, pet.Chance })
	end
end

for id, egg in Config.Eggs do
	table.sort(egg.Pets, function(a, b)
		return if a[2] ~= b[2] then a[2] > b[2] else a[1] < b[1]
	end)
	local sum = 0
	for _, e in egg.Pets do
		assert(Config.Pets[e[1]], `PetConfig: egg {id} lists unknown pet {e[1]}`)
		sum += e[2]
	end
	assert(math.abs(sum - 100) < 0.001, `PetConfig: the odds of egg {id} add up to {sum}, not 100`)
end

return Config
