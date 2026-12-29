# SkillForge

Free, open-source kit for Roblox developers: pets, studded maps, game UI, 103 icons, a bag, shops,
upgrades, leaderboards and sounds. Everything is made by code, so you can change every color, shape
and number. It also comes with a **skill for Claude** that designs new pets, maps, UI and sounds for
the theme of *your* game.

![Pets in front of the Meadow lobby](docs/pets.jpg)

## What you get

| | |
|---|---|
| **Pets** | 15 rigged and animated pets, five of them armored fighters with weapons. Golden and Shadow variants. Mix wings, horns, ears, tails, weapons and colors, or build your own shapes |
| **Pet system** | Eggs with visible odds, hatching show, inventory, equip best, money bonus, saving |
| **Maps** | Complete stud-block lobbies in 4 themes from a seed, with your own colors if you want, plus 13 props that rebuild when you resize them |
| **Bag and shops** | Potions, trails and tools, 5 upgrades, shop stalls on the map that open the right window |
| **Leaderboards** | Money, play time and money per second, as boards on the map and as a window |
| **Icons and UI kit** | 103 cartoon icons as SVG and PNG, and buttons, bars, windows, grids, toasts and text boxes |
| **Sounds** | 18 sounds connected to clicks, pop-ups, eggs and shops, and a generator that makes a set of 28 in the mood of your game |
| **Control panel** | One place for colors, corners, menus, texts, prices, boards and sounds, with 6 ready-made looks. Changes show at once |
| **Studio plugin** | All of the above from one panel, no code needed |

| Shop | Eggs | Bag | Control panel |
|---|---|---|---|
| ![](docs/shop.jpg) | ![](docs/egg.jpg) | ![](docs/bag.jpg) | ![](docs/panel.jpg) |

| Meadow | Blossom |
|---|---|
| ![](docs/meadow.jpg) | ![](docs/blossom.jpg) |
| **Frost** | **Canyon** |
| ![](docs/frost.jpg) | ![](docs/canyon.jpg) |

![All icons](docs/icons.png)

## Make your own, with the skill

If every game uses the same pets, no game stands out. The skill teaches Claude to use SkillForge as
an engine: it asks what your game is about, designs pets, props, a map, icons, a shop and sounds for
it, builds them in Roblox Studio, and looks at screenshots until they are right.

This one was made with the skill. The theme was "a fishing harbor on asteroids where you net stars":

![Star Harbor: a lighthouse, buoys, boats and star kelp](docs/star-harbor.jpg)

![The pets of Star Harbor](docs/star-harbor-pets.jpg)

**In Claude Code**, type these two lines:

```
/plugin marketplace add MarkSkills7/SkillForge
/plugin install skillforge@skillforge
```

**In the Claude app**, download [`skillforge.skill`](https://github.com/MarkSkills7/SkillForge/releases/latest/download/skillforge.skill) and add it to your
skills.

Then open your place in Roblox Studio, turn on Studio's MCP server so that Claude can work in it, and
say for example: *"Make 5 pets and a lobby for my game about a bakery at the bottom of the sea."*
Claude asks before it uploads anything to your Roblox account.

## Try it

Download [`SkillForgeDemo.rbxlx`](https://github.com/MarkSkills7/SkillForge/releases/latest/download/SkillForgeDemo.rbxlx), open it in Roblox Studio and press Play. You
start with 2,500 coins. Walk to an egg or a shop and press E.

## Install

**With the plugin.** In Studio open *Plugins > Plugins Folder*, copy
[`SkillForgePlugin.rbxmx`](https://github.com/MarkSkills7/SkillForge/releases/latest/download/SkillForgePlugin.rbxmx) there and restart Studio. Click
**SkillForge** on the Plugins tab, then **Add everything to my game**. Every action can be undone
with Ctrl+Z.

**Without the plugin.** Drag [`SkillForge.rbxmx`](https://github.com/MarkSkills7/SkillForge/releases/latest/download/SkillForge.rbxmx) into
`ReplicatedStorage`. For the pets, bag, shop and leaderboards also copy these from `src`:

| From | To | As |
|---|---|---|
| `Server/SkillForgeApi.luau` | `ServerScriptService` | ModuleScript `SkillForgeApi` |
| the other files in `Server` | `ServerScriptService` | Scripts |
| the files in `Client` | `StarterPlayerScripts` | LocalScripts |

**From version 1.** Press *Pets > Install or update the game scripts* in the plugin. Your `PetConfig`
stays as it is. To get the new pets and eggs as well, delete `PetConfig` before you press it.

> **Before you publish your game:** icons, studs and pets are drawn with EditableImage and
> EditableMesh. Turn on **Allow Mesh / Image APIs** under *Experience Settings > Security*, or they
> stay invisible in the published game.

## Change the game

**Without code:** the **Control** tab of the plugin, or select `ReplicatedStorage.SkillForgeSettings`
and edit the attributes in the Properties window. Both work while the game is running in Studio.

**The lists:**

- `PetConfig` holds pets, eggs, prices, odds, rarities and limits. The odds of each egg have to add up
  to 100, and the kit stops with an error if they do not.
- `ShopConfig` holds the items and upgrades. Copy an item, change it, and it is in the shop and in the
  bag. For a tool, put a Tool with the same name in `ServerStorage.SkillForgeItems`.
- A module called `SkillForgeDesign` in `ReplicatedStorage` can replace all of these lists. The skill
  uses it, so your own content stays apart from the kit.

**On the map:** any part with the tag `SkillForgeEgg` and an attribute `Egg` (for example `Meadow`) is
an egg that players can open. Select parts and press *Maps > Studs on / off* to give them studs.

**Selling money for Robux:** set `CoinsAreSoldForRobux = true` in `PetConfig`. Eggs are then refused
where Roblox restricts paid random items. The odds are always shown before opening.

## Use it from code

```lua
-- Script: give rewards from your own game
local Api = require(game.ServerScriptService:WaitForChild("SkillForgeApi"))
Api.addCoins(player, 50)
Api.giveItem(player, "LuckPotion", 2)
Api.givePet(player, "Kitsune", "Golden")
```

```lua
-- LocalScript: a window of your own
local Kit = game.ReplicatedStorage.SkillForge
local UIKit = require(Kit.UIKit)

local root = UIKit.screen("Quests")
local window, body, show = UIKit.panel({ Title = "Quests", Icon = "Trophy", Color = "Pink", Parent = root })
UIKit.button({ Text = "Claim", Icon = "Coin", Color = "Green", Parent = body, OnClick = function()
	UIKit.toast("Claimed!", "Check", "Green")
end })
show(true)
```

```lua
local PetForge = require(Kit.PetForge)
local fox = PetForge.build("Kitsune", { variant = "Golden" })

-- your own pet, starting from a preset
local pet = PetForge.build({
	base = "Frostfang",
	palette = { main = "2B2B45", accent = "FF5FC8", glow = "20D4FF" },
	wings = { style = "dragon", size = 1.7 },
	tail = { count = 3, spread = 48 },
})
pet.Parent = workspace
```

Build a pet on the server and every player sees it. Build it in a LocalScript and only that player
does. Pets are built while the game runs. They are not stored in the place file.

```lua
local MapForge = require(Kit.MapForge)
MapForge.build({ Theme = "Blossom", Seed = 42, Radius = 120 }) -- Meadow, Blossom, Frost or Canyon
MapForge.prop("Tree", CFrame.new(0, 0, 0), Vector3.new(14, 24, 14), { Style = "Pine" })
```

Everything you can write in a pet, prop, theme or shop table is described in
[`skills/skillforge/references`](skills/skillforge/references). You can use those pages without
Claude too.

## Your own sounds

```sh
pip install numpy
python skills/skillforge/scripts/make_sounds.py my_game.json sounds
```

`my_game.json` can be as short as `{ "name": "Haunted Mill", "mood": "dark", "seed": 3 }`. There are 8
moods: cute, arcade, crystal, wood, dark, scifi, metal and soft. Listen to them in
`sounds/preview.html`, upload the ones you like to Roblox and paste their ids in *Control > Sounds*.
Until then the kit plays free sounds from Roblox.

## Help, ideas and your game

Tell us [what broke, what you miss, or which game you made with it](https://github.com/MarkSkills7/SkillForge/issues/new/choose).
Games made with SkillForge can be listed here.

You can also add a pet, a prop, an icon or a map theme yourself. [CONTRIBUTING.md](CONTRIBUTING.md) shows
how, step by step, and a check on your pull request finds the usual mistakes.

## What has been tested

Tested in Roblox Studio in December 2026, with one player:

- hatching, equipping, releasing, following and animations, on client and server
- buying, drinking, wearing, upgrades, boosts, leaderboards and the sound of each action
- wrong or hostile requests to the server (unknown eggs, odd amounts, too far away, too few coins)
- 200,000 simulated rolls per egg, which match the displayed odds
- 40 animated pets at once, and the lobbies with shops and boards, at 60 fps on a fast desktop PC
- phone and tablet screens in Studio's device simulator, upright and on their side
- the plugin panel's actions, run as a normal interface inside a test place
- the skill, by its author, on one new theme from the idea to a playable lobby

Not tested yet, so please report what you find:

- the panel inside its real Studio plugin window
- saving and global leaderboards in a published game. There is no session locking.
- real phones, consoles and controllers, and servers with many players
- the skill in other people's games

## Build from source

You need Python 3. To redraw the icons you also need Node.js, `numpy` and `pillow`.

```sh
python tools/check.py                 # finds mistakes in the lists
python tools/build.py                 # src -> dist

npm install                           # only for the icons
pip install numpy pillow
npm run icons                         # tools/icons.mjs -> icons -> src
```

| Folder | Content |
|---|---|
| `src/SkillForge` | the kit |
| `src/Server`, `src/Client` | scripts of the pets, bag, shop, leaderboards and UI |
| `src/Plugin` | the Studio plugin |
| `skills/skillforge` | the skill for Claude, with the guides and the sound and icon tools |
| `icons` | SVG, PNG and sprite sheets |
| `tools` | icon drawing and build scripts |

## License

[MIT](LICENSE). All icons, pets and props were made for this project, with the help of AI (Claude
Code). There are no copied models and no third-party logos. You can use everything in commercial games
without credit. The 18 sounds that are connected at the start are not part of this project: they are
free sounds on Roblox, and the kit only holds their ids.

SkillForge is not affiliated with Roblox Corporation or Anthropic.

---

### Pe scurt, în română

SkillForge este un kit gratuit pentru cei care fac jocuri pe Roblox: pet-uri animate cu ouă, hărți din
blocuri, 103 iconițe, interfață, geantă, magazine, topuri și sunete. Toate culorile, formele și
numerele se schimbă dintr-un singur loc. Are și un skill pentru Claude, care face pet-uri, hărți și
sunete noi, pe tema jocului tău. Deschide `demo/SkillForgeDemo.rbxlx` în Roblox Studio și apasă Play.
Înainte să publici jocul, activează **Allow Mesh / Image APIs** din *Experience Settings > Security*.
