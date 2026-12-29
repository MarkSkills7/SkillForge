# Shop, bag, upgrades, leaderboards and numbers

## Items

In the `SkillForgeDesign` module. What the shop sells also appears in the bag of whoever buys it. If you list `Items`, the samples are
gone, so list all of yours, and `ItemOrder` too.

```lua
Items = {
	Espresso = { Name = "Espresso", Text = "x2 crumbs for 5 minutes", Icon = "Double", Color = "Orange", Price = 400, Kind = "Boost", Boost = "Coins", Power = 2, Seconds = 300 },
	FlourTrail = { Name = "Flour Trail", Text = "Leaves flour behind you", Icon = "Cloud", Color = "Gray", Price = 1500, Kind = "Trail", Colors = { "FFFFFF", "FFE9C9" } },
	RollingPin = { Name = "Rolling Pin", Text = "Big and wooden", Icon = "Hammer", Color = "Gold", Price = 3000, Kind = "Tool" },
},
ItemOrder = { "Espresso", "FlourTrail", "RollingPin" },
```

- `Boost` is used up when a player drinks it: `Boost = "Coins"` (Power 2 is x2 money), `"Luck"` (Power 2 doubles the chance of Golden and Shadow
  pets), `"Speed"` (Power is extra walk speed). A second one adds time.
- `Trail` is worn and bought once. `Tool` is worn too: put a Tool with the same name as the item into `ServerStorage.SkillForgeItems`.
- `Price = nil` keeps it out of the shop, so only a script can give it.
- The text says exactly what the item does, with the number. That is a promise to the player.

## Upgrades

```lua
Upgrades = {
	Coins = { Name = "Better flour", Text = "+15% crumbs per level", Icon = "Coins", Color = "Gold", Price = 150, Growth = 1.65, Max = 25, Step = 0.15 },
	Speed = { Name = "Roller skates", Text = "+1 walk speed per level", Icon = "Shoe", Color = "Cyan", Price = 200, Growth = 1.8, Max = 10, Step = 1 },
},
UpgradeOrder = { "Coins", "Speed" },
```

Level 1 costs `Price`, every next one `Growth` times more. `Step` is what a level adds. These ids have an effect in the engine: `Coins`, `Luck`
(both as a part: 0.15 is +15%), `Speed` (walk speed), `Team` (pets at your side), `Space` (places for pets). Any other id is sold and saved, but
does nothing until a server script of the game reads `Api.getData(player).Upgrades.YourId`.

## Numbers

`Settings.set("Game", key, value)`: `StartingCoins` 300, `CoinsPerSecond` 5, `MaxEquipped` 3 (up to 5), `MaxPets` 60, `HatchDistance` 24, `ShopAnywhere` true
(false: only at a stall), `SaveData` true.

A balance that feels good: the first egg after 20 to 40 seconds, the second kind of egg after 3 to 5 minutes, the last after an hour or more. Work it out
instead of guessing: money per second = `CoinsPerSecond` x (1 + the bonuses of the equipped pets) x (1 + the Coins upgrade). `StartingCoins` should
pay for the first egg, so a new player hatches within ten seconds.

Tell the user to test in Studio with `SaveData` as it is: in a place that is not published, saving is off and the output says so.

## Leaderboards

The map has three boards: money, time played, money per second. Titles and colours are in the group `Boards`: `MoneyTitle`, `MoneyColor`, `MoneyShow`, and the
same for `Time` and `PerSecond`.

For a top of anything else, keep a player attribute (or leaderstat) up to date on the server and place a board for it:

```lua
player:SetAttribute("Cakes", (player:GetAttribute("Cakes") or 0) + 1)   -- in a server script of the game
MapForge.prop("Board", CFrame.new(40, 0, 60), nil, { Stat = "Cakes", Title = "CAKES", Color = Color3.fromRGB(255, 120, 160) }, map)
```

Scores are saved in an OrderedDataStore, which only works in a published game.

## From other scripts

A server Script talks to the systems through the Api:

```lua
local Api = require(game:GetService("ServerScriptService"):WaitForChild("SkillForgeApi"))
Api.addCoins(player, 50)
if Api.takeCoins(player, 20) then ... end        -- false when the player has less
Api.giveItem(player, "Espresso", 3)
Api.givePet(player, "CrumbCrab", "Golden")       -- Normal, Golden or Shadow
Api.getData(player)                              -- read only; nil while it loads
```

Things to touch, collect, bake or fight belong to the game itself. Write them as normal server scripts, give the reward with the Api, and check on the
server what the client says: distance, time since the last one, and whether the player owns what they use.

In a LocalScript, `Net.onState(function(state, change) end)` from `ReplicatedStorage.SkillForge.Net` runs whenever the player's money, pets or items change.

## Robux

The kit does not sell anything for Robux. If the user wants that, use developer products and game passes the way Roblox documents them, hand out the reward in
`ProcessReceipt` with the Api, and set `CoinsAreSoldForRobux = true` in the design module once money can be bought, because eggs are then paid random items.
Creating products is the user's decision; ask first.
