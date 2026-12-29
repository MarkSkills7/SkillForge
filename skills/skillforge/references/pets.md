# Pets and eggs

A pet is a table that PetForge turns into a low-poly model with moving joints. No meshes or
animations are uploaded.

- [The design module](#the-design-module)
- [Making a good pet](#making-a-good-pet)
- [Bodies](#bodies): four legs, Round, Warrior, Kraken
- [Head](#head), [Extras for the body](#extras-for-the-body), [Colours](#colours), [Marks](#marks)
- [Pieces](#pieces): shapes of your own. This is what makes a pet yours
- [Eggs](#eggs)

## The design module

`ReplicatedStorage.SkillForgeDesign`, a ModuleScript that returns plain data. Keep `require`,
`script.Parent` and code out of it. Keep one file per game and add to it.

```lua
return {
	Pets = {
		CrumbCrab = { Name = "Crumb Crab", Rarity = "Common", Bonus = 0.1, Species = { --[[ the table below ]] } },
	},
	Eggs = {
		Dough = { Name = "Dough Egg", Price = 100, Colors = { "FFE9C9", "E8A04C", "7A4A2E" }, Pets = { { "CrumbCrab", 100 } } },
	},
	EggOrder = { "Dough" },
}
```

`Rarity` is Common, Rare, Epic, Legendary or Mythic. `Bonus` is extra money: 0.1 is +10%.

## Making a good pet

1. **Start from the outline.** Say what the creature is in five words, find the one feature that says
   it, and make that feature 1.5 times as big as feels right. At the size a player sees, details vanish.
2. **Big head, short legs** reads as cute. Small head, long legs, wide chest reads as strong.
3. **Three colours**: about 60% main, 30% belly or shade, 10% accent. Glow only in eyes and small marks.
4. **Climb with rarity.** Commons are simple and round with one piece. Rares get marks or a hat. Epics
   get armour or wings. Legendaries and mythics get many tails, a weapon, glowing parts and size.
   A player should be able to rank the pets without reading.
5. **Vary the bodies.** In a set of six use at least three kinds of body and gait.
6. Common pets have 500 to 2000 triangles, a warrior in full armour about 8000. Stay under 9000. The front is -Z, up is +Y. Sizes are studs before `scale`, and
   0.7 to 0.9 is the usual `scale`.

## Bodies

Every body takes `name`, `scale`, `gait` (`trot`, `march`, `hop`, `fly`, `float`), `eyes`, `palette`, `pieces`.

### Four legs (no `kind`)

Cats, dragons, deer, lizards, beetles; also birds with `legs.count = 2`.

```lua
{
	name = "Sugar Newt", scale = 0.8, gait = "trot",
	body = { len = 2.8, width = 0.8, height = 0.8, chest = 1.05, waist = 0.9 },   -- chest and waist multiply the width
	neck = { up = 0.7, fwd = 0.6, thick = 1 },                                    -- required
	head = { size = 1.2, snout = 0.3, snoutWidth = 1.1, round = 1, nose = "accent" },
	legs = { len = 1, radius = 0.38, sock = 4, sockColor = "belly" },
	tail = { style = "whip", count = 1, len = 2.4, width = 0.4, lift = 20 },
	eyes = "cute",
	palette = { main = "FF9CC7", belly = "FFF0F6", shade = "E070A8", accent = "7FE3FF" },
}
```

- `body`: `len` 2.2 (chubby) to 3.8 (long). `chest > 1` and `waist < 1` gives an athletic shape.
- `legs`: `sock` is the ring where the sock colour starts, 2 (almost all) to 6 (only the paw).
  `claws = false` for soft paws, `hoof = true`, `fringe = true` for hairy hooves, `clawColor`, `count = 2`.

### Round (`kind = "Round"`)

A creature that is all head: slime, ghost, chick, fruit, cake, bomb, planet, mushroom, owl.

```lua
{
	kind = "Round", name = "Jam Slime", scale = 0.8, gait = "hop",
	head = { size = 2, round = 1 },             -- the size of the whole creature
	stretch = { 1.1, 0.85, 1.05 },              -- wide, high, deep. A ghost is { 0.95, 1.2, 0.95 }
	eyes = "cute", mouth = "smile",             -- "smile", "open", or none
	legs = { len = 0.3, radius = 0.32, sockColor = "accent", count = 2 },   -- optional; without legs it sits on the ground
	arms = { len = 0.8, radius = 0.24, handColor = "main" },                -- optional
}
```

`beak = true` gives a bird beak. Ears, horns, crest, cheeks, tail and wings work here too.

### Warrior (`kind = "Warrior"`)

A fighter on two legs with belt, skirt, armour and a weapon. For legendary and mythic pets.

```lua
{
	kind = "Warrior", name = "Cocoa Knight", scale = 0.78, gait = "march",
	body = { chest = 1.3, waist = 0.68, height = 2.25 }, legs = { len = 2, radius = 0.5 }, arms = { len = 2.25, radius = 0.5 },
	head = { size = 1, snout = 0.7, snoutWidth = 1.3, fangs = true }, eyes = "fierce",
	weapon = "hammer", weaponSize = 1,          -- trident hammer axe scythe staff sword, or none
	shoulders = "crystal", shoulderSize = 0.86, -- coral flame crystal feather spikes, or false
	emblem = "sun",                             -- trident flame fang sun moon
	chain = 1, skirt = 1, cape = 0.9, collarFur = 1, furColor = "belly", fins = 1,   -- each one optional
}
```

### Kraken (`kind = "Kraken"`)

`head = { size = 1.25 }, tentacles = { count = 8, len = 3.7, width = 0.36 }, gait = "float"`. It wears a gold crown, gold bands
and side fins unless you say `crown = false`, `bands = false`, `fins = false`. Without them, with `eyes = "cute"`, a `lathe` dome
on the `Body` and five or six thin tentacles, it is a jellyfish. The head leans back: its top is about `{ 0, 1.1, 0.7 }`.

## Head

For four legs, Round and Warrior:

- `head.snout`: 0 is flat like a kitten, 0.4 a pup, 1 a wolf, 1.3 a crocodile. Required, except for Round.
  `head.nose = "<colour>"` puts a small nose on it, `fangs = true` opens the mouth with teeth.
- `ears = { style, size, splay, width }`: `point`, `long`, `floppy`, `fin`. `size` 0.5 to 1.3; `splay` 0 (straight up) to 0.6 (to the
  side), for `point` only; `width` 0.2 to 0.4, for `long` and `floppy`.
- `horns = { style, size, color }`: `dragon`, `ram`, `unicorn`, `antler`. `size` 0.8 to 1.6.
- `eyes`: `cute` (big and shiny), `fierce` (glowing, with `eyeRim`), `sleepy` (closed).
- `crest = { count = 5, size = 0.8, color2 }` a mohawk; `cheeks = 1` cheek fur; `circlet = true` gold band with gem;
  `headdress = true` striped cloth; `beak = true`.

## Extras for the body

- `tail = { style, count, len, width, spread, lift, stagger, tip, tipColor, blade, glowTip }`: `bush`, `whip`,
  `puff`. `len` 0.5 (puff) to 3.6 studs, `width` 0.3 to 0.7. Several tails fan out over `spread` degrees and `stagger` degrees up and
  down. `lift` is how steep they stand, in degrees. `tip` is the ring where the tip colour begins, 2 to 5.
- `wings = { style = "dragon" or "feather", size }`, `size` 0.6 to 1.8.
- Four legs only: `mane = { size, layers = 3, color }` (size 0.6 to 1.1), `collar = { size = 1.1 }`, `spines = { count, size, color }`,
  `armor = { shoulders = "flame", saddle = "accent", chain = 1.1, rings = false }`.

## Colours

`palette` keys: `main belly shade accent accent2 inner dark glow gold goldDark white steel deco`, plus any key
of your own. Anywhere a colour is asked for, a hex string such as `"FF8800"` works too. Golden and Shadow
versions of every pet are worked out from the palette, so you never make them yourself.

## Marks

Stripes, spots and symbols that lie on the skin: polygons of `{ ring, angle }`, painted on both sides.

```lua
bodyMarks = { { color = "accent", points = { { 2.6, 62 }, { 3.3, 36 }, { 2.9, 2 }, { 2.2, 4 } } } },
faceMarks = { { center = true, glow = true, color = "glow", points = { { 3.35, 90 }, { 3.7, 106 }, { 4.3, 90 }, { 3.7, 74 } } } },
```

On four legs, body ring 1 is the rump and 7 the neck; face ring 1 is the back of the head and 7 the nose.
Angle 0 is the right side, 90 the top, 270 the belly. `center = true` paints once, without a mirror. The
front of a Round lies between rings 5 and 6.5. On a Warrior the rings go up from the hips and 270 is the
chest. Use shapes without dents, with 3 to 8 points; make a complicated symbol from several.

## Pieces

Free shapes that move with a joint. Three to eight good pieces turn a body into a character: a shell, a
cherry on top, a backpack, a chef's hat, a fuse, a sail.

```lua
pieces = {
	-- a bun on the back, turned on a lathe: { height, radius } from the bottom up
	{ shape = "lathe", on = "Body", at = { 0, 0.1, 0.1 }, size = { 1.3, 1, 1.6 }, rings = { { 0, 1 }, { 0.2, 1.08 }, { 0.6, 0.9 }, { 1.05, 0.05 } }, color = "accent" },
	-- a cherry on the head, with a stalk
	{ shape = "ball", at = { 0, 0.85, 0 }, size = 0.2, color = "E0263C" },
	{ shape = "bar", at = { 0, 1, 0 }, turn = { 0, 0, -20 }, size = { 0.03, 0.35, 0.03 }, color = "3E7A2E" },
	-- a fin on both sides
	{ shape = "spike", on = "Body", at = { 0.7, 0.2, 0 }, turn = { 0, 0, -70 }, size = { 0.3, 1.1, 0.06 }, color = "accent2", mirror = true },
}
```

| shape | size | also |
|---|---|---|
| `ball` | half width, half height, half depth | `sides` |
| `box` | width, height, depth | |
| `spike` | half width, length, half thickness: leaf, claw, feather, flame, petal | `color2` for the back |
| `bar` | radius below, length, radius above: stick, cone, candle | `sides` |
| `ring` | radius sideways, thickness, radius front to back | `sides` |
| `lathe` | multiplies `rings = { { height, radius }, ... }`: hat, cup, shell, cake, bell | `colors` from the bottom up, or around it with `stripes = true`; `sides` |
| `plate` | multiplies `points = { { x, y }, ... }`: sign, fin, bat wing, star; `size[3]` is the thickness | `color2` for the back |
| `gem` | one number: a glowing stone in a gold frame | |

- `on`: the joint. `Head` (the default), `Body`, `Tail1`..., `LegFR LegFL LegBR LegBL`, `WingR WingL`, `ArmR HandR Weapon`.
  A wrong name gives an error that lists the joints of that pet.
- `at`: right, up, **back** (so the face is negative). On `Head` it is counted from the middle of the head in
  head sizes: the top of the head is about 0.68, the face about -0.75. On other joints it is in studs from
  the joint. The `Body` joint of a Round is its middle, of a Warrior its hips, of four legs the middle of the body.
- Know where the skin is, or the piece ends up inside. A Round with head size s reaches 0.76 s to the side, 0.7 s up and 0.72 s
  forward, each times its `stretch`. Four legs reach about `width` to the side and `height` up from the `Body` joint.
- `turn`: degrees around X, Y, Z. Shapes point up at first: `{ -90, 0, 0 }` points forward, `{ 0, 0, -90 }` to the right.
- `mirror = true` also puts it on the left. `glow = true` makes it neon.

Sink a piece a little into the body so it does not float when the pet moves.

## Eggs

`Pets` lists `{ id, chance }`, and the chances of an egg add up to exactly 100. The egg window shows these numbers
to the player, so they are a promise. A ladder that works: first egg 50 / 34 / 11 / 5, last egg with a mythic at
0.3 to 1. `Colors` are the shell, the pattern and the second pattern. Each egg costs 6 to 8 times the one before.
Repeating the best pet of one egg as the common pet of the next makes the next egg feel like progress.

If money can be bought with Robux, set `CoinsAreSoldForRobux = true` in the design module: Roblox does not allow
paid random items in every country, and the engine then checks that for each player.
