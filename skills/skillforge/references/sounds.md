# Sounds

The kit plays 18 sounds by itself. At first they are free ones from Roblox. A game of its own has its own voice: one material, one key, used for everything
from a click to a legendary pet. `scripts/make_sounds.py` calculates such a set. Nothing is sampled, so the user owns it.

## Make a set

```json
{ "name": "Sunken Bakery", "mood": "wood", "seed": 4, "root": "F4", "echo": 0.2 }
```

`python scripts/make_sounds.py bakery.json sounds` writes one .wav per sound and `sounds/preview.html` with a play button for each.

| Mood | Sounds like | Good for |
|---|---|---|
| cute | small bells and pops | pets, cooking, farms |
| arcade | an old console | obbies, retro, tycoons |
| crystal | glass and ice | magic, winter, caves |
| wood | marimba, knocks | jungle, islands, building |
| dark | low, hollow | horror, dungeons |
| scifi | gliding synths | space, robots |
| metal | anvils and bells | knights, mining, war |
| soft | felt piano, air | cosy games, dress-up |

Change `root` (lower is bigger), `scale` (`[0, 2, 4, 7, 9]` happy, `[0, 3, 5, 7, 10]` sad, `[0, 1, 4, 7, 8]` mysterious), `echo` and `decay` before you write
sounds by hand. The top of the script explains every key and how to describe a sound of your own from notes, noise, thumps and sparkles, such as a splash
or an oven door:

```json
"sounds": { "OvenDoor": [ { "thump": [150, 50], "dur": 0.2 }, { "noise": [2500, 600], "dur": 0.15, "gain": 0.4, "at": 0.03 } ] }
```

The script prints length, peak and brightness. That tells you nothing is silent, clipped or five seconds long; it does not tell you whether it sounds good.
You cannot hear it, so send the user the preview, ask what they would change, and translate their words: "too sharp" is a lower `root` or fewer partials,
"too long" a bigger `decay`, "boring" another `seed` or a `bend`.

What a set needs: a click so short and quiet that it does not annoy after the hundredth time, a buy sound that rises, an error that falls and is not loud, and reveal sounds
that grow with rarity.

## Into the game

Roblox plays only sounds that are on Roblox, and a script cannot upload them. The user does it, from their own account: View > Asset Manager > Import, choose the
.wav files, then right-click each one and choose Copy Asset ID. Uploads count against a monthly limit (100 for free, more with a verified ID), and are
checked by Roblox, which can take some minutes. They belong to the account or group they were uploaded to, so for a group game upload them to the group.

Then set the ids, by name:

```lua
local Settings = require(game.ReplicatedStorage.SkillForge.Settings)
for name, id in { Click = "111", Buy = "222" } do
	Settings.set("Sounds", name, id)
end
Settings.set("Sounds", "Volume", 0.6)
```

The names the kit plays: Click, Hover, Tab, Open, Close, Toast, Error, Buy, Coins, Upgrade, Equip, Drink, BoostEnd, Delete, EggShake, EggCrack, Reveal, RevealRare.
An empty text turns one off. The script also makes PopUp, LevelUp, Reward, Countdown, Go, Win, Lose, Teleport, Whoosh and Magic for scripts of the game.

## From scripts

- `Sfx.play("Buy", { Speed = 1.1, Volume = 0.8 })` from `ReplicatedStorage.SkillForge.Sfx`, in a LocalScript. `Sfx.mute(true)` for a sound switch.
- A button plays another sound with the attribute `Sound` ("" is silent).
- For sounds that are not in the list above, and for sounds in the world, use an `AudioPlayer` wired to an `AudioEmitter` or `AudioDeviceOutput`.
