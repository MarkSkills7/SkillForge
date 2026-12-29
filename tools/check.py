"""Finds the usual mistakes in new pets, eggs, props, items and icons.

    python tools/check.py

It reads the lists as text, so it does not replace trying your change in Roblox Studio.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
KIT = ROOT / "src" / "SkillForge"
problems = []


def read(path):
    return path.read_text(encoding="utf-8")


def need(ok, text):
    if not ok:
        problems.append(text)


def block(text, start):
    """The { ... } that follows `start`."""
    at = text.index(start) + len(start)
    at = text.index("{", at)
    depth = 0
    for i in range(at, len(text)):
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        if depth == 0:
            return text[at:i + 1]
    raise SystemExit(f"check.py: no closing bracket after {start}")


def strings(text):
    return re.findall(r'"([^"]*)"', text)


# Pets
species = read(KIT / "PetSpecies.luau")
presets = set(re.findall(r"^P\.(\w+) = ", species, re.M))
order = strings(block(species, "Species.Order ="))
need(presets, "PetSpecies: found no presets")
for name in sorted(presets ^ set(order)):
    need(False, f"PetSpecies: {name} has to be a preset and also in Species.Order")

config = read(KIT / "PetConfig.luau")
pets = dict(re.findall(r"^\t(\w+) = (\{ Name = .*\}),?$", block(config, "Config.Pets ="), re.M))
rarities = set(re.findall(r"^\t(\w+) = ", block(config, "Config.Rarities ="), re.M))
for name, row in pets.items():
    preset = re.search(r'Species = "(\w+)"', row)
    need(not preset or preset[1] in presets, f"PetConfig: {name} uses the unknown species {preset and preset[1]}")
    rarity = re.search(r'Rarity = "(\w+)"', row)
    need(rarity and rarity[1] in rarities, f"PetConfig: {name} has no known rarity")

# Eggs
eggs = block(config, "Config.Eggs =")
names = re.findall(r"^\t(\w+) = \{", eggs, re.M)
for egg in names:
    rows = re.findall(r'\{ "(\w+)", ([\d.]+) \}', block(eggs, f"\t{egg} ="))
    for pet, _ in rows:
        need(pet in pets, f"PetConfig: the egg {egg} has the unknown pet {pet}")
    total = sum(float(chance) for _, chance in rows)
    need(abs(total - 100) < 0.001, f"PetConfig: the odds of the egg {egg} add up to {total:g}, not 100")
need(set(names) == set(strings(block(config, "Config.EggOrder ="))), "PetConfig: EggOrder and Eggs do not list the same eggs")

# Props
maps, app = read(KIT / "MapForge.luau"), read(ROOT / "src" / "Plugin" / "App.luau")
files = {p.stem for p in (KIT / "Props").glob("*.luau")} - {"PropUtil"}
lists = {
    "MapForge.PropOrder": set(strings(block(maps, "MapForge.PropOrder ="))),
    "MapForge.PropSizes": set(re.findall(r"(\w+) = V\(", block(maps, "MapForge.PropSizes ="))),
    "PROP_ICONS in Plugin/App": set(re.findall(r"(\w+) = ", block(app, "PROP_ICONS ="))),
}
for where, listed in lists.items():
    for name in sorted(files - listed):
        need(False, f"{where}: {name} is missing")
    for name in sorted(listed - files):
        need(False, f"{where}: there is no file Props/{name}.luau")

# Icons
icons = json.loads(read(ROOT / "icons" / "names.json"))
need(len(icons) == len(set(icons)), "icons/names.json: a name is there twice")
for name in icons:
    need((ROOT / "icons" / "png" / f"{name}.png").exists(), f"icons/png/{name}.png is missing")
used = set(strings(block(app, "PROP_ICONS =")))
for path in (ROOT / "src").rglob("*.luau"):
    used |= set(re.findall(r'(?<!\.)\bIcon = "(\w+)"', read(path)))
for name in sorted(used - set(icons)):
    need(False, f"The icon {name} is used but does not exist")

if problems:
    print("\n".join(problems))
    sys.exit(f"\n{len(problems)} to fix")
print(f"All good: {len(pets)} pets, {len(names)} eggs, {len(files)} props, {len(icons)} icons")
