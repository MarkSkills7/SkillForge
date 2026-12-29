# Maps and props

`Stage.map` makes a round lobby island: plaza in the middle, paths, an egg row, shop and upgrade stalls, three
leaderboards, a portal, and two rings of cliffs. Everything is studded blocks made by code. The layout is fixed so
the game systems work; the theme, the props and the colours are yours, and they are what players remember.

## Build it

```lua
local rgb = Color3.fromRGB
return require(game.ReplicatedStorage.SkillForge.Stage).map({
	Theme = {
		Name = "SunkenBakery",
		Grass = rgb(244, 214, 160), Grass2 = rgb(250, 226, 182), Rock = rgb(150, 92, 60), Path = rgb(255, 240, 220), Path2 = rgb(236, 204, 176),
		Trees = { { "Round", rgb(255, 120, 150) }, { "Round", rgb(255, 160, 180) } }, -- style and leaf colour
		Accent = rgb(255, 92, 150), Accent2 = rgb(60, 200, 230), Brick = rgb(190, 140, 120), Wood = rgb(130, 76, 50), Water = rgb(120, 226, 255), Mushroom = rgb(255, 96, 96),
		Lighting = { ClockTime = 14, Brightness = 2.4, Ambient = rgb(80, 74, 96), OutdoorAmbient = rgb(118, 112, 136) },
		Atmosphere = { Density = 0.28, Offset = 0.1, Color = rgb(190, 236, 255), Decay = rgb(120, 170, 230), Haze = 1.2, Glare = 0.2 },
		Tint = rgb(255, 252, 246), Saturation = 0.2,
	},
	Seed = 7, Radius = 105,                       -- 80 to 220
	Swap = { Tree = "Lollipop", Fountain = "GiantCake", Mushroom = false },
	Extras = { { Prop = "RollingPin", Count = 5 }, { Prop = "Cookie", Count = 9, Size = Vector3.new(7, 6, 7), Attributes = { Icing = rgb(255, 150, 200) } } },
}):GetFullName()
```

It replaces the map with the same `Name`, so you can run it again after every change, and it takes the eggs from the design module. Each
theme needs its own `Name`. What a theme leaves out comes from the Meadow sample, so give every colour or you will find green in your desert.

Build it once with `execute_luau`; it takes a few seconds. Photograph it from the air (`[0, 150, 190]` looking at
`[0, 0, 0]`), from the spawn (`[0, 8, -52]` looking at `[0, 6, 0]`), and close to the props. Look for: one clear
landmark, light ground and darker cliffs, the loud accent only on things a player uses, and no prop that hides a stall,
egg or board.

### Swap

Your prop stands where the built-in one would, in that size, and gets its attributes, so it can take over the colours. For another size
or colours of its own write a table: `Fountain = { Prop = "Lighthouse", Size = Vector3.new(28, 42, 28), Attributes = { ... } }`.

| Prop | Usual size | Attributes it gets | Where |
|---|---|---|---|
| Fountain | 28, 22, 28 | Water, Crystal, Stone | the middle: your landmark |
| Portal | 22, 24, 4.4 | Glow, Stone | behind the spawn |
| Tree | about 14, 20, 14 | Style, Leaf, Seed | on the cliffs and the grass, about 70 times |
| Cliff | about 40, 20, 16 | Rock, Grass, Cell, Seed | the two rings around the map |
| Crystal | about 9, 10, 9 | Color, Rock, Count, Seed | groups on the grass |
| Lamp | 4, 13, 4 | Post | along the paths, about 14 times |
| Mushroom | about 7, 7, 7 | Cap, Seed | scattered |
| Tower | 6, 23, 6 | Brick, Crystal | beside the stalls |
| Library | 40, 21, 22 | Wood, Stone, Glow | two big ones |

EggStand, Stall and Board cannot be swapped: the game systems look for them. They take the theme colours.

## A prop of your own

A ModuleScript in the folder `ReplicatedStorage.SkillForgeCustomProps`. It becomes a ProceduralModel: the developer can
resize it or change its attributes in Properties, and it draws itself again.

```lua
-- A lollipop tree. Leaf is the colour of the candy.
local U = require(game:GetService("ReplicatedStorage").SkillForge.Props.PropUtil)
local V = Vector3.new
local G = {}
G.Size = V(12, 19, 12)                                                 -- the usual size
G.Attributes = { Leaf = Color3.fromRGB(255, 120, 150), Stick = Color3.fromRGB(255, 246, 236), Seed = 1 }

function G.OnGenerate(params, out)
	local a, s = params.Attributes, params.Size
	local W, H, y0 = math.min(s.X, s.Z), s.Y, -s.Y / 2                 -- the origin is the middle of the box; y0 is the ground
	local turn = CFrame.Angles(0, a.Seed % 4 * math.pi / 4, 0)
	U.stand(out, V(W * 0.12, H * 0.6, W * 0.12), CFrame.new(0, y0, 0), a.Stick, { Cell = 1 })
	for i, w in { 0.55, 0.85, 1, 0.85, 0.55 } do                       -- a disc out of rows of blocks
		U.part(out, V(W * w, H * 0.092, W * 0.34), turn * CFrame.new(0, y0 + H * (0.5 + i * 0.09), 0), U.shade(a.Leaf, if i % 2 == 0 then 1.12 else 0.94), { Cell = W / 9 })
	end
end

return G
```

`PropUtil` (`U`), all sizes in studs:

- `U.part(parent, size, cframe, color, props)`: a block with its middle on `cframe`. `U.stand(...)`: the same, standing on `cframe`.
- `U.plus(parent, cframe, width, height, color, props, inner)`: a square with cut corners, the round shape of a block world.
- `U.round(parent, cframe, radius, height, cell, color, props)`: a big round slab, like a circle in pixel art.
- `U.pyramid(parent, cframe, width, height, color, props)`, `U.gem(parent, cframe, width, height, color)`: glowing.
- `U.light(part, color, range, brightness)`, `U.sparks(parent, size, cframe, color, rate)`: rising sparks.
- `U.letters(parent, cframe, "TEXT", width, height, color)`: block letters facing -Z. `U.shade(color, k)`: k < 1 is darker.
- `props`: any Part property, plus `Cell` (size of one stud square, `false` for a smooth part) and `Faces` (`"TF"`: only top
  and front get studs). `U.Neon` and `U.Ghost` are ready-made props for glowing and for walk-through parts.

What makes a prop good:

- **It is recognisable from 60 studs away.** Build the outline out of 5 to 25 big blocks, then stop.
- **Two or three shades of each colour** (`U.shade` 0.8, 1, 1.15) in layers. One flat colour looks unfinished.
- **Small stud squares**: `Cell` between 0.8 and 2. Large squares make everything look like a toy brick up close.
- **No two faces in the same plane**, they flicker. Make the second block 1 to 5% smaller or larger.
- A prop that stands on the map 20 times or more has to stay under about 40 parts, a landmark under 200.
- Use `Random.new(a.Seed)`, never `math.random`, so a prop keeps its shape. Call `params:Pause()` in long loops.
- Leaves and small decoration get `CanCollide = false`, so players do not get stuck.

Look at it with `Stage.show({ Pets = {}, Props = { "Lollipop" } })`.

## A map with another layout

For an arena, an obby or a zone of its own, place things yourself in a Folder:
`require(game.ReplicatedStorage.SkillForge.MapForge).prop("Lollipop", CFrame.new(20, 0, 5), size, attributes, folder)` (the CFrame is the bottom middle, the front is
-Z), ground with `U.round` or `U.part`, light with `MapForge.applyLighting(theme)`. Work in small steps, with `task.wait()`
between groups of a few hundred parts, so Studio stays responsive. The systems find their parts anywhere in the workspace:
an `EggStand` prop with the attributes `Egg` and `Title`, a `Stall` with `Shop = "Items"` or `"Upgrades"`, a `Board` with a `Stat`.
