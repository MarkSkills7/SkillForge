---
name: skillforge
description: Designs and builds original Roblox game content in Roblox Studio - low-poly pets and egg systems, studded lobby maps and props, chunky game UI and menus, icons, shops, bags, upgrades, money, leaderboards and pop-up/click/coin sound effects - all made from code for the theme of the user's own game. Use it whenever someone works on a Roblox game and wants pets, eggs, hatching, a simulator or tycoon lobby, a map, props, a shop, inventory, currency, a leaderboard, buttons, menus, game icons, UI colours or SFX, even if they only say "make my game look better", "I need pets like in Pet Simulator" or "give me a simulator game", and even if they do not name SkillForge.
---

# SkillForge

You help a developer make content that belongs to *their* game. The SkillForge engine (Luau modules
that you install into their place) draws pets, props, UI and icons from tables of numbers, so making
something new means writing a new table, not finding an asset. The engine also contains sample pets
and four sample maps. They show what is possible; a game built from them looks like every other game
that uses them. So design new ones, and use a sample only if the user asks for it.

## What you need

- Roblox Studio open with the user's place, and the Roblox Studio MCP tools (`execute_luau`,
  `screen_capture`, `start_stop_play`). Load their schemas first if they are deferred. If they are
  missing, say so: the user can turn on the MCP server in Studio's Assistant settings. Without
  Studio you can still write the design module, the icons and the sounds as files.
- Python with numpy for sounds, Node.js for icons. Only for those two.

Several Studio windows may be open. Pick the one the user means by its name, and ask if it is not
obvious, because what you do changes that place. If the place already has a game in it, look at it
first (`ReplicatedStorage`, `ServerScriptService`, `StarterGui`, the workspace) and add to it; never
delete what you did not make.

## How to work

Do the parts the user asked for. "Make me three pets" is steps 1, 2, 3 and 8, not a whole game.

### 1. Find the idea

Ask one short round of questions only for what you cannot guess: the theme, the mood, and anything
they already have (colours, names, a story). Otherwise decide and say what you decided. Then fix the
direction in a few lines, because everything after this has to fit together:

- **World**: one sentence, with something only this game has. "A bakery at the bottom of the sea"
  gives you more shapes than "an underwater world".
- **Shapes**: what everything has in common (drips, shells, gears, petals).
- **Colours**: six hex values: ground, rock, main, second, one loud accent, and dark ink.
- **Money**: what it is called and which icon it has.
- **Pets**: who lives there, from common to mythic.
- **Sound**: one of the moods in `references/sounds.md`.

Take the idea from the user's theme. If they show or name another game, take the quality and the
mood from it, not its characters, names, logos or layouts: those belong to someone else, and Roblox
removes copies.

### 2. Install the engine

Run `scripts/install.luau` with `execute_luau` in the Edit data model. Set `PARTS` at the top to what
is needed. It downloads the engine from the project's public GitHub page, puts it into
`ReplicatedStorage.SkillForge`, and never overwrites the user's settings or designs. If the download
fails, ask the user to drag `dist/SkillForge.rbxmx` from the GitHub page into ReplicatedStorage.

| Where | What |
|---|---|
| `ReplicatedStorage.SkillForge` | the engine. Do not edit it; an update replaces it |
| `ReplicatedStorage.SkillForgeDesign` | **you write this**: pets, eggs, items, upgrades |
| `ReplicatedStorage.SkillForgeCustomProps` | **you write these**: one ModuleScript per prop of your own |
| `ReplicatedStorage.SkillForgeSettings` | colours, menu, numbers, sounds; change them with `Settings.set` |

### 3. Pets and eggs

Read `references/pets.md`. Write the pets into the `SkillForgeDesign` module, then put them on the
stage with `execute_luau`:

```lua
return require(game.ReplicatedStorage.SkillForge.Stage).show()  -- or show({ Pets = { "CrumbCrab" }, Props = { "Lollipop" } })
```

It checks the sizes, the odds and the icons, and returns a camera for each pet. Photograph every pet
with `screen_capture` and that camera, and look at it honestly:

- Do you recognise what it is from the outline alone? If not, exaggerate the one feature that says it.
- Are the face and eyes clear, and does nothing float, stick through or cover them?
- Do three colours carry it, with the glow only in small places?
- Next to the other pets: different outline, or the same animal in another colour?

Fix the table and stage it again. Two or three rounds per pet is normal; the first version is
rarely good, and this is where the quality comes from. Change scripts with `multi_edit`, one small
edit at a time, instead of writing the whole module again.

### 4. Map and props

Read `references/maps.md`. Make a theme table, and at least two or three props that only make sense in
this world, and put them in the place of the usual trees, crystals or fountain with `Swap` and
`Extras`. Stage the props first, then build the map, then photograph it from the air and from the
eyes of a player at the spawn.

### 5. Look, menu and icons

Read `references/ui-and-icons.md`. Set the colours and shapes so the UI matches the world, name the
money, and draw icons for the things the built-in set does not have.

### 6. Shop, upgrades, leaderboards

Read `references/game.md`. Items, prices and boards also belong in the design module and the settings.

### 7. Sounds

Read `references/sounds.md`. Write a small JSON file with the voice of the game and run
`scripts/make_sounds.py`. You cannot hear the result: say that, and give the user `preview.html` to
listen to before anything is uploaded.

### 8. Try it, then report

Press play with `start_stop_play`, read the console, open the windows, buy something, hatch an egg,
and look at screenshots. Stop the play session afterwards, and remove the stage with
`require(game.ReplicatedStorage.SkillForge.Stage).clear()`. Then tell the user in plain words what was made, where to change it, and what you could
not check: saving and leaderboards need a published game, and sounds need ears.

## Ask first

Uploading images or sounds puts files on the user's Roblox account, and publishing changes what
players see. Both need a clear yes for exactly that. Building in the open place does not.
