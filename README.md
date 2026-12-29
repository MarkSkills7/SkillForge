# SkillForge

Free, open-source kit for Roblox developers: 103 game icons, a UI kit, a low-poly pet generator
with a complete egg and inventory system, and a map generator. Everything is made by code, so you
can change every color, size and number.

![Pets in front of the Meadow lobby](docs/pets.jpg)

## What you get

| | |
|---|---|
| **Icons** | 103 cartoon icons with thick outlines, as SVG, PNG and ready to use in Studio |
| **UI kit** | Buttons, menu buttons, coin bars, progress bars, windows, grids, toasts, text boxes |
| **Pets** | 10 rigged and animated species, Golden and Shadow variants, mix and match wings, horns, ears, tails and colors |
| **Pet system** | Eggs with visible odds, hatching show, inventory, equip best, coin bonus, saving |
| **Maps** | Complete lobbies in 3 themes from a seed, plus 11 props that rebuild when you resize them |
| **Studio plugin** | All of the above from one panel, no code needed |

![All icons](docs/icons.png)

| Meadow | Blossom | Frost |
|---|---|---|
| ![](docs/meadow.jpg) | ![](docs/blossom.jpg) | ![](docs/frost.jpg) |

| Pet bag | Pet maker | Variants |
|---|---|---|
| ![](docs/bag.jpg) | ![](docs/panel.jpg) | ![](docs/variants.jpg) |

## Try it

Open [`demo/SkillForgeDemo.rbxlx`](demo/SkillForgeDemo.rbxlx) in Roblox Studio and press Play.
Walk to an egg and press E.

## Install

**With the plugin.** In Studio open *Plugins > Plugins Folder*, copy
[`dist/SkillForgePlugin.rbxmx`](dist/SkillForgePlugin.rbxmx) there and restart Studio. Click
**SkillForge** on the Plugins tab. The panel adds the kit to your place the first time you use it,
and every action can be undone with Ctrl+Z.

**Without the plugin.** Drag [`dist/SkillForge.rbxmx`](dist/SkillForge.rbxmx) into
`ReplicatedStorage`. For the pet system also copy `src/Server/SkillForgePets.server.luau` into a
Script in `ServerScriptService` and `src/Client/SkillForgePets.client.luau` into a LocalScript in
`StarterPlayerScripts`.

> **Before you publish your game:** icons and pets are drawn with EditableImage and EditableMesh.
> Turn on **Allow Mesh / Image APIs** under *Experience Settings > Security*, or they stay
> invisible in the published game.

## Use it from code

```lua
local Kit = game.ReplicatedStorage.SkillForge
local Icons = require(Kit.Icons)
local UIKit = require(Kit.UIKit)

-- LocalScript
local root = UIKit.screen("Shop")
local window, body, show = UIKit.panel({ Title = "Shop", Icon = "Shop", Color = "Pink", Parent = root })
UIKit.button({ Text = "Buy", Icon = "Coin", Color = "Green", Parent = body, OnClick = function()
	UIKit.toast("Bought!", "Check", "Green")
end })
Icons.label("Gem", { Size = UDim2.fromOffset(64, 64), Position = UDim2.fromOffset(220, 0), Parent = body })
show(true)
```

```lua
local PetForge = require(Kit.PetForge)

-- a preset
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
MapForge.build({ Theme = "Blossom", Seed = 42, Radius = 120 }) -- Meadow, Blossom or Frost
MapForge.prop("Tree", CFrame.new(0, 0, 0), Vector3.new(14, 24, 14), { Style = "Pine" })
```

## Change the game

- `PetConfig` holds pets, eggs, prices, odds, rarities, limits and coin income. The odds of each
  egg have to add up to 100, and the kit stops with an error if they do not.
- Any part with the tag `SkillForgeEgg` and an attribute `Egg` (for example `Meadow`) becomes an egg
  players can open.
- If players can buy Coins with Robux, set `CoinsAreSoldForRobux = true`. Eggs are then refused
  where Roblox restricts paid random items. The odds are always shown before opening.
- A button placed with the plugin can open a window: give it an attribute `Opens` with the window's
  name.
- UI placed with the plugin shrinks on small screens. Remove the tag `SkillForgeScreen` from its
  ScreenGui if you want to size it yourself.

## What has been tested

Tested in Roblox Studio in December 2026, with one player:

- hatching, equipping, releasing, following and animations, on client and server
- wrong or hostile requests to the server (unknown eggs, odd amounts, too far away, too few coins)
- 200,000 simulated rolls per egg, which match the displayed odds
- 40 animated pets at once at 60 fps on a fast desktop PC
- phone, tablet and console screen sizes in Studio's device simulator, with touch on phones
- the plugin panel's actions, run as a normal interface inside a test place

Not tested yet, so please report what you find:

- the panel inside its real Studio plugin window
- saving with DataStore in a published game. There is no session locking.
- real phones, consoles and controllers, and servers with many players

## Build from source

You need Python 3. To redraw the icons you also need Node.js, `numpy` and `pillow`.

```sh
python tools/build.py                 # src -> dist

npm install                           # only for the icons
pip install numpy pillow
npm run icons                         # tools/icons.mjs -> icons -> src
```

| Folder | Content |
|---|---|
| `src/SkillForge` | the kit |
| `src/Server`, `src/Client` | scripts of the pet system and the UI |
| `src/Plugin` | the Studio plugin |
| `icons` | SVG, PNG and sprite sheets |
| `tools` | icon drawing and build scripts |

## License

[MIT](LICENSE). All icons, pets and props were made for this project. There are no copied models and
no third-party logos. You can use everything in commercial games without credit.

SkillForge is not affiliated with Roblox Corporation.

---

### Pe scurt, în română

SkillForge este un kit gratuit pentru cei care fac jocuri pe Roblox: 103 iconițe, interfață, pet-uri
animate cu ouă și inventar, și hărți generate automat. Deschide `demo/SkillForgeDemo.rbxlx` în Roblox
Studio și apasă Play. Înainte să publici jocul, activează **Allow Mesh / Image APIs** din
*Experience Settings > Security*.
