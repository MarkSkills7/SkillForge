--[[
	What the shop sells. Copy an item, change it, and it is in the shop and in the bag.

	Items, by Kind:
	  Boost  used up when a player drinks it. Boost = "Coins" (Power 2 is x2 money), "Luck" (Power 2
	         is twice the chance of Golden and Shadow pets) or "Speed" (Power is extra walk speed).
	  Trail  worn, bought once. Colors are the colours from start to end.
	  Tool   worn, bought once. Put a Tool with the same name as the item in
	         ServerStorage.SkillForgeItems and the player gets it.
	Price = nil keeps an item out of the shop, so only your own scripts can give it away.
]]

local Shop = {}

Shop.Items = {
	CoinPotion = { Name = "Money Potion", Text = "x2 money for 5 minutes", Icon = "Double", Color = "Gold", Price = 400, Kind = "Boost", Boost = "Coins", Power = 2, Seconds = 300 },
	MegaPotion = { Name = "Mega Potion", Text = "x3 money for 10 minutes", Icon = "Potion", Color = "Orange", Price = 2500, Kind = "Boost", Boost = "Coins", Power = 3, Seconds = 600 },
	LuckPotion = { Name = "Luck Potion", Text = "x3 Golden and Shadow chance for 5 minutes", Icon = "Luck", Color = "Green", Price = 900, Kind = "Boost", Boost = "Luck", Power = 3, Seconds = 300 },
	SpeedPotion = { Name = "Speed Potion", Text = "Run faster for 5 minutes", Icon = "Speed", Color = "Cyan", Price = 250, Kind = "Boost", Boost = "Speed", Power = 12, Seconds = 300 },
	FlameTrail = { Name = "Flame Trail", Text = "Leaves fire behind you", Icon = "Flame", Color = "Red", Price = 1500, Kind = "Trail", Colors = { "FFE45C", "FF7A1F", "E0352B" } },
	FrostTrail = { Name = "Frost Trail", Text = "Leaves ice behind you", Icon = "Snowflake", Color = "Blue", Price = 1500, Kind = "Trail", Colors = { "FFFFFF", "7FE3FF", "3D8BFF" } },
	RainbowTrail = { Name = "Rainbow Trail", Text = "All the colors at once", Icon = "Rainbow", Color = "Pink", Price = 12000, Kind = "Trail", Colors = { "FF4D5E", "FFC928", "3FCF5A", "36C9FF", "8F4DFF" } },
} :: { [string]: any }
Shop.ItemOrder = { "CoinPotion", "MegaPotion", "LuckPotion", "SpeedPotion", "FlameTrail", "FrostTrail", "RainbowTrail" }

-- Level 1 costs Price and every next level Growth times more. Step is what one level adds.
Shop.Upgrades = {
	Coins = { Name = "More money", Text = "+15% money per level", Icon = "Coins", Color = "Gold", Price = 150, Growth = 1.65, Max = 25, Step = 0.15 },
	Luck = { Name = "Lucky eggs", Text = "+20% Golden and Shadow chance per level", Icon = "Luck", Color = "Green", Price = 1000, Growth = 2.6, Max = 5, Step = 0.2 },
	Speed = { Name = "Faster legs", Text = "+1 walk speed per level", Icon = "Shoe", Color = "Cyan", Price = 200, Growth = 1.8, Max = 10, Step = 1 },
	Team = { Name = "Bigger team", Text = "+1 pet at your side", Icon = "Paw", Color = "Purple", Price = 5000, Growth = 6, Max = 2, Step = 1 },
	Space = { Name = "Bigger bag", Text = "+15 places for pets", Icon = "Backpack", Color = "Orange", Price = 500, Growth = 2, Max = 8, Step = 15 },
} :: { [string]: any }
Shop.UpgradeOrder = { "Coins", "Luck", "Speed", "Team", "Space" }

-- A game made with the SkillForge skill keeps its own items and upgrades in ReplicatedStorage.SkillForgeDesign.
-- What is listed there takes the place of the samples above.
local design = script.Parent.Parent:FindFirstChild("SkillForgeDesign")
for key, value in if design then require(design) :: any else {} do
	if table.find({ "Items", "ItemOrder", "Upgrades", "UpgradeOrder" }, key) then
		(Shop :: any)[key] = value
	end
end

return Shop
