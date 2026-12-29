# Look, menu, windows and icons

- [Colours and shapes](#colours-and-shapes), [The menu](#the-menu)
- [Your own window](#your-own-window), [UIKit parts](#uikit-parts)
- [Icons](#icons): the built-in names, and drawing new ones

## Colours and shapes

All UI follows the group `Look` in the settings, also UI that is already open. Set it once with `execute_luau`:

```lua
local Settings = require(game.ReplicatedStorage.SkillForge.Settings)
local look = {
	Corners = 1.6, Outline = 0.9, Depth = 1.2, Shine = true, Font = "FredokaOne",
	Ink = "3A1E14", Paper = "FFF6E8", Text = "FFFFFF",           -- outlines, inside of windows, text
	Purple = "E8557F", Green = "3FBF7F", Blue = "3AA7D9", Dark = "5A2E22",
}
for key, value in look do
	Settings.set("Look", key, if type(value) == "string" and key ~= "Font" then Color3.fromHex(value) else value)
end
```

- `Corners` 0 (square) to 2 (round), `Outline` 0 to 2, `Depth` 0 (flat) to 2 (thick 3D edge), `Size` 0.6 to 1.5.
- `Font`: FredokaOne, LuckiestGuy, Bangers, Arcade, GothamBlack, SourceSansBold, Cartoon, SciFi, PermanentMarker.
- Button colours are roles with colour names: `Purple Blue Cyan Green Gold Orange Red Pink Gray Dark`. `Purple` is the main
  colour (windows, tabs), `Green` is yes and buy, `Red` is no and close, `Dark` is behind numbers and text boxes. Shift them all
  towards the world of the game, but keep Green and Red recognisable, because players read them without thinking.
- Text is light with an ink outline. Keep `Ink` very dark and `Paper` very light or very dark, or numbers get hard to read.

`Settings.set` refuses values that do not fit and says why. The same values are attributes in
`ReplicatedStorage.SkillForgeSettings`, so the developer can also change them in Properties.

## The menu

Group `Menu`: `Side` (Left, Right), `Columns` 1 to 3, `ButtonSize` 50 to 120, `CoinName`, `CoinIcon`, `ShowCoins`, `ShowPerSecond`.
Each built-in button (`Pets`, `Bag`, `Shop`, `Upgrades`, `Tops`) has `<Name>Show`, `<Name>Text`, `<Name>Icon` and `<Name>Color`, for example
`Settings.set("Menu", "PetsText", "Bakers")`.

## Your own window

A LocalScript in `StarterPlayer.StarterPlayerScripts`:

```lua
local kit = game:GetService("ReplicatedStorage"):WaitForChild("SkillForge")
local Menu, UIKit = require(kit:WaitForChild("Menu")), require(kit:WaitForChild("UIKit"))

local window, body = Menu.window({ Title = "Recipes", Icon = "Map", Color = "Orange" })
Menu.add({ Id = "Recipes", Text = "Recipes", Icon = "Map", Color = "Orange", Order = 10, OnClick = Menu.toggle(window) })
Menu.setBadge("Recipes", 2)

local list = UIKit.grid(body, UDim2.fromOffset(330, 110))
for i, name in { "Bread", "Pie", "Cake" } do
	local card, face = UIKit.slab({ Name = name, Color = "Cyan", LayoutOrder = i, Parent = list })
	UIKit.text({ Text = name, TextSize = 26, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, 0, 1, 0), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2, Parent = face })
	UIKit.button({ Text = "Bake", Icon = "Flame", Color = "Green", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(140, 56), Parent = face, OnClick = function()
		UIKit.toast(`{name} is in the oven`, "Flame", "Orange")
	end })
end
```

Only one window is open at a time, and windows shrink on phones. Sizes are pixels at 1280 x 720. Give money, items and progress on the
server, never in this script: anything a LocalScript decides, a cheater decides. The client asks with a RemoteEvent, the server checks
and calls `SkillForgeApi` (see `game.md`).

## UIKit parts

- `UIKit.screen(name, order)`: a ScreenGui that scales with the screen; returns the frame to put things in.
- `UIKit.button({ Text, Icon, Color, Size, Position, AnchorPoint, LayoutOrder, Parent, OnClick })`,
  `UIKit.iconButton({ Icon, Text, Color, Pixels, ... })`, `UIKit.setBadge(button, count)`. The attribute `Sound` on a button names
  another sound, `""` is silent.
- `UIKit.panel({ Title, Icon, Color, Size, Parent, OnToggle })`: returns window, body, show(true or false). Prefer `Menu.window`.
- `UIKit.slab({ Color, Size, Radius, Depth, Flat, Parent })`: an outlined block; returns the outer frame and its face. Put children in the face
  with `ZIndex = 2`.
- `UIKit.text({ Text, TextSize, Size, Position, Parent, TextColor3 })`: any TextLabel property. `UIKit.input({ Placeholder, Text, OnChange, Parent })`.
- `UIKit.grid(parent, cellSize, padding)`: a scrolling grid. `UIKit.tabs({ Tabs = { { Id, Text, Icon } }, OnPick, Parent })`: returns the row and pick(id).
- `UIKit.progress({ Color, Size, Parent })`: returns the bar and set(0 to 1, text). `UIKit.currency({ Icon, Size, Parent })`: returns the pill and set(value).
- `UIKit.toast(text, icon, color, sound)`, `UIKit.short(12500)` is "12.5K", `UIKit.duration(3700)` is "1h 1m".

Look at every window with `screen_capture` in Play. Check that no text is cut off or lies over a button, and look once with a small
viewport, because most Roblox players are on phones.

## Icons

`Icons.label(name, { Size, Position, Parent })` makes an ImageLabel. The built-in names:

Heart Star Coin Coins Gem Diamond Cash Trophy Medal Crown Gift Chest Ticket Egg Sword Swords Shield Bow Axe Pickaxe Hammer Bomb Target Wand Potion
Bolt Flame Skull Paw Fox Cat Dragon Bunny Bone Leaf Clover Tree Flower Mushroom Sun Moon Cloud Snowflake Drop Rainbow Planet Rocket Map Compass Pin
Flag Home Shop Cart Backpack Shoe Car Settings Search Lock Unlock Key Bell Mail Chat Megaphone Music Sound Mute Calendar Clock Hourglass Trash
Pencil Palette Camera Gamepad User Friends Smile Bulb Link Save Refresh Check Close Plus Minus Info Warning Question ArrowUp ArrowDown ArrowLeft
ArrowRight Play Menu Luck Double Speed Magnet Vip Trade

Use these for what every game has (close, settings, trophy). Draw new ones for what only this game has: its money, its eggs, its tools.
Those are the icons players remember.

### Drawing icons

Write a file with one entry per icon and run `node scripts/icon_kit.mjs my_icons.mjs icons`. The comment at the top of
`icon_kit.mjs` lists every shape function. The canvas is 256 x 256.

```js
export default ({ P, C, E, R, S, L, T, rot, poly, spark, eyes, flat }) => ({
	Crumb: [
		C(128, 132, 92, "gold"),
		E(100, 104, 16, 12, "#a8641e", flat), E(158, 122, 14, 11, "#a8641e", flat), E(120, 168, 15, 11, "#a8641e", flat),
		spark(196, 62, 26),
	],
});
```

1. Fill the canvas: the shape reaches 20 to 28 pixels from the edges. Icons are shown at 40 to 80 pixels.
2. One object, seen slightly from the front, tilted 8 to 15 degrees with `rot` if it is a tool.
3. Three to eight shapes. Big shapes get the outline by themselves; pass `flat` for details that lie on top.
4. Two colours and one highlight. Neighbouring shapes need different brightness or they melt together.

Open `preview.html` in the browser pane, or take a screenshot of it, and look at each icon small and large. Fix what you would not
recognise without its name.

### Getting them into the game

Roblox shows only images that are on Roblox. Ask the user before you upload, because the images then belong to their account. After a
clear yes, use the Studio tool `upload_image` if it is there; otherwise the user adds the .png files in Studio with View > Asset Manager > Import.
Then list the ids in the design module, and the names work everywhere: in shop items, menu buttons, `CoinIcon`.

```lua
Icons = { Crumb = "rbxassetid://123456789" },
```

Until then use the nearest built-in icon, and tell the user which ones are waiting.
