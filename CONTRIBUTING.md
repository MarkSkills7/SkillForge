# Contributing to SkillForge

Thanks for helping! You do not have to write code: testing the kit in your own game and telling us
what broke is just as useful. You can write in English or Romanian.

## Report a problem

Open an [issue](https://github.com/MarkSkills7/SkillForge/issues) and tell us:

- what you did, what you expected and what happened
- the red text from the Output window, if there is any
- the device, and whether it happened in Studio or in a published game
- a screenshot, if it is something you can see

These parts have not been tested yet, so reports about them help the most:

- the plugin panel docked inside Studio
- saving and global leaderboards in a published game
- real phones, consoles and controllers
- servers with many players
- the skill for Claude, used for your own game

## Set up

1. Fork the repository on GitHub and clone your fork.
2. Install Python 3.
3. Run `python tools/build.py`.
4. Open `build/DevPlace.rbxlx` in Roblox Studio. It contains the kit built from your files.
5. The place starts empty. Paste this in the Command Bar to get a map with eggs, then press Play:

   ```lua
   require(game.ReplicatedStorage.SkillForge.MapForge).build({ Theme = "Meadow" })
   ```

Edit the files in `src`, not the scripts inside Studio. Build and open the place again to see a
change.

Before you send a change, run `python tools/check.py`. It finds the usual mistakes, such as odds that
do not add up to 100 or a prop that is missing from a list. The same check runs on your pull request.

## Add a pet

1. In `src/SkillForge/PetSpecies.luau`, copy a preset, give it a new name and change its numbers and
   colors.
2. Add the name to `Species.Order` at the end of that file, so the plugin shows it.
3. In `src/SkillForge/PetConfig.luau`, add it to `Config.Pets`.
4. To make it hatch, add it to an egg in `Config.Eggs`. Lower the other chances, because each egg has
   to add up to 100.

## Add a prop

1. In `src/SkillForge/Props`, copy a small one such as `Mushroom.luau` and rename it. It has to fit
   in the size it is given, because people resize props in Studio.
2. In `src/SkillForge/MapForge.luau`, add the name to `PropOrder` and its normal size to `PropSizes`.
3. In `src/Plugin/App.luau`, add an icon for it to `PROP_ICONS`.

## Add a map theme

1. In `src/SkillForge/MapForge.luau`, copy a theme in `MapForge.Themes` and change its colors.
2. Add its name to `MapForge.ThemeOrder`, and in `src/Plugin/App.luau` a color and an icon to `THEME_LOOK`.

## Add an icon

Icons are drawn with code in `tools/icons.mjs`, on a 256 x 256 canvas.

1. Install Node.js 22.15 or newer, then run `npm install` and `pip install numpy pillow`.
2. Add your icon to `ICONS`. Pick a name that is not in `icons/names.json` yet: a name that is already
   used replaces the old icon without a warning.
3. Run `npm run icons`. The number of icons it prints has to go up by one.
4. Look at `icons/png/YourIcon.png`, and check that it is still clear when it is small.

## Add a setting, an item or a sound

- Settings are in the `Groups` table of `src/SkillForge/Settings.luau`. A new line there appears in the
  plugin by itself.
- Items and upgrades are in `src/SkillForge/ShopConfig.luau`. The top of the file explains the fields.
- A sound in `Settings.luau` needs a free asset that every game may play. Say in the pull request where
  it comes from.

## Improve the skill

The skill is in `skills/skillforge`. `SKILL.md` is the way of working, and `references` has one guide
for each topic. If you change how the kit works, change the guide too. `evals` has three test cases,
which you can run with `claude plugin eval`.

## Send your change

- Keep one topic per pull request and say how you tested it. Add a screenshot if it changes how
  something looks.
- Do not edit `IconData*.luau`, `IconList.luau` or the files in `icons` by hand. `npm run icons`
  writes them.
- Leave the files in `dist` out of your pull request. They are rebuilt before a release.
- The server decides everything about coins, eggs and pets. Never trust a number or a name that a
  client sends.

## Only original work

Send only things you made yourself or are allowed to share under the [MIT license](LICENSE). No
models, icons or code taken from other games, and no logos or characters that belong to someone else.
AI tools are fine if you say so in the pull request and have checked the result yourself.

By sending a pull request you agree that your work is shared under the MIT license.
