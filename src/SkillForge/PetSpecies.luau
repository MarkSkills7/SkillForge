--[[
	Pet presets for PetForge. Copy one, change numbers and colours, and you have a new pet.
	Sizes are in studs before `scale`. Mark points are { ring position, angle }: on the body
	ring 1 is the rump and 7 the neck; on the face ring 1 is the back of the head and 7 the
	nose. 0 degrees is the pet's right side and 90 is straight up. Marks are mirrored.
]]

local Species = {}

Species.BasePalette = {
	main = "F4F2EE", belly = "FFFFFF", shade = "D9D7E2", accent = "D5203D", accent2 = "A3142F",
	inner = "8C1230", dark = "2A2333", glow = "E8FF3A", gold = "FFC62B", goldDark = "D98A12", white = "FFFFFF",
	steel = "C9D6EE", deco = "FF6A3D",
}

local P = {}
Species.Presets = P

P.Kitsune = {
	name = "Ninefold Kitsune", scale = 0.85, gait = "trot",
	body = { len = 3.5, width = 0.8, height = 0.9, chest = 1.14, waist = 0.86 },
	neck = { up = 0.95, fwd = 0.62 },
	head = { size = 0.98, snout = 1.05 },
	ears = { style = "point", size = 0.88, splay = 0.22 },
	legs = { len = 1.95, radius = 0.42, sock = 3, clawColor = "gold" },
	tail = { style = "bush", count = 9, len = 3.5, width = 0.52, spread = 172, lift = 40, stagger = 17, tip = 4 },
	cheeks = 1, mane = { size = 0.98, layers = 4 }, collar = { size = 1.14 }, eyes = "fierce", eyeRim = "accent",
	armor = { shoulders = "flame", saddle = "accent" },
	bodyMarks = {
		{ points = { { 4.75, 52 }, { 5.0, 16 }, { 4.5, -14 }, { 4.12, 6 }, { 4.35, 24 }, { 3.95, 44 } } },
		{ points = { { 2.6, 62 }, { 3.3, 36 }, { 2.9, 2 }, { 2.2, 4 }, { 2.45, 26 }, { 2.05, 46 } } },
	},
	faceMarks = {
		{ center = true, glow = true, color = "glow", points = { { 3.35, 90 }, { 3.72, 108 }, { 4.35, 90 }, { 3.72, 72 } } },
		{ points = { { 3.1, 8 }, { 3.2, -8 }, { 4.5, 4 }, { 4.4, 12 } } },
	},
}

P.Frostfang = {
	name = "Frostfang Wolf", scale = 0.85,
	body = { len = 3.5, width = 0.86, height = 0.98, chest = 1.2, waist = 0.84 },
	neck = { up = 0.85, fwd = 0.72 },
	head = { size = 1.04, snout = 1.15, snoutWidth = 1.1 },
	ears = { style = "point", size = 0.78, splay = 0.14 },
	legs = { len = 2.0, radius = 0.45, sock = 4, sockColor = "belly" },
	tail = { style = "bush", count = 1, len = 2.7, width = 0.62, lift = 22, tip = 5, tipColor = "belly" },
	cheeks = 1.1, mane = { size = 1.1, layers = 4 }, eyes = "fierce", circlet = true, armor = { shoulders = "crystal", saddle = "accent2" },
	spines = { count = 6, size = 0.95, color = "accent" },
	bodyMarks = { { glow = true, color = "glow", points = { { 4.6, 40 }, { 5.3, 30 }, { 4.7, 22 }, { 5.0, 4 }, { 4.4, 14 }, { 4.75, 28 } } } },
	palette = { main = "7FA9DE", belly = "F2F9FF", shade = "5A82C4", accent = "9FF1FF", accent2 = "53C8F5", inner = "3A5AA0", glow = "1FD0FF", dark = "1E2747" },
}

P.Emberwing = {
	name = "Emberwing Dragon", scale = 0.85, gait = "fly",
	body = { len = 3.6, width = 0.95, height = 1.0, chest = 1.15, waist = 0.9 },
	neck = { up = 1.35, fwd = 0.85, thick = 1.05 },
	head = { size = 1.02, snout = 0.85, snoutWidth = 1.4, nose = "accent2" },
	ears = nil, horns = { style = "dragon", size = 1.1 },
	legs = { len = 1.5, radius = 0.5, sock = 4, sockColor = "accent2" },
	tail = { style = "whip", count = 1, len = 3.6, width = 0.72, lift = 2, tip = 9, blade = true },
	wings = { style = "dragon", size = 1.8 },
	spines = { count = 8, size = 0.7, color = "gold" }, eyes = "fierce", circlet = true, armor = { shoulders = "spikes", chain = 1.1 },
	palette = { main = "E0352B", belly = "FFC46B", shade = "B51F2B", accent = "FF8A1F", accent2 = "8E1430", glow = "FFD400", dark = "2B0F1C", gold = "FFD24A" },
}

P.Cloudhop = {
	name = "Cloudhop Bunny", scale = 0.72, gait = "hop",
	body = { len = 2.3, width = 0.95, height = 0.98, chest = 0.94, waist = 1.12 },
	neck = { up = 0.72, fwd = 0.42, thick = 1.15 },
	head = { size = 1.42, snout = 0.02, snoutWidth = 1.05, round = 1.04, nose = "inner" },
	ears = { style = "long", size = 1.25, width = 0.24 },
	legs = { len = 0.85, radius = 0.42, sock = 5, sockColor = "belly", claws = false },
	tail = { style = "puff", len = 0.5, width = 0.46 }, eyes = "cute", armor = { chain = 1.05, rings = false },
	faceMarks = { { color = "inner", points = { { 4.35, -6 }, { 4.3, -22 }, { 4.62, -18 }, { 4.62, -6 } } } },
	palette = { main = "D9E6FF", belly = "FFFFFF", shade = "BACBF2", accent = "FFFFFF", inner = "FF9CCB", dark = "35305C" },
}

P.NebulaCat = {
	name = "Nebula Cat", scale = 0.78,
	body = { len = 2.9, width = 0.74, height = 0.8, chest = 1.04, waist = 0.92 },
	neck = { up = 0.85, fwd = 0.5 },
	head = { size = 1.28, snout = 0.06, snoutWidth = 0.95, round = 1.04, nose = "accent" },
	ears = { style = "point", size = 0.82, splay = 0.2 },
	legs = { len = 1.35, radius = 0.36, sock = 4 },
	tail = { style = "whip", count = 2, len = 2.7, width = 0.34, spread = 56, lift = 52, tip = 3, glowTip = 0.24 },
	cheeks = 0.6, eyes = "cute", armor = { chain = 1.05, saddle = "accent2" }, saddleGlow = 6,
	faceMarks = { { center = true, glow = true, color = "glow", points = { { 3.3, 90 }, { 3.6, 104 }, { 4.1, 90 }, { 3.6, 76 } } } },
	palette = { main = "5A34B8", belly = "B58CFF", shade = "45249A", accent = "FF5FC8", accent2 = "C23BD6", inner = "FF8AE0", glow = "20D4FF", dark = "160B33" },
}

P.Bloomstag = {
	name = "Bloomstag", scale = 0.8,
	body = { len = 3.2, width = 0.74, height = 0.84, chest = 1.14, waist = 0.86 },
	neck = { up = 1.6, fwd = 0.7, thick = 0.92 },
	head = { size = 0.92, snout = 0.9, snoutWidth = 1.05 },
	ears = { style = "long", size = 0.72, width = 0.26 }, horns = { style = "antler", size = 1.3, color = "bark" },
	legs = { len = 2.55, radius = 0.33, sock = 5, sockColor = "hoof", hoof = true },
	tail = { style = "puff", len = 0.5, width = 0.34 }, eyes = "cute", armor = { saddle = "accent" },
	mane = { size = 0.66, layers = 3, color = "belly" },
	bodyMarks = {
		{ color = "belly", points = { { 2.9, 62 }, { 3.15, 56 }, { 3.0, 44 }, { 2.78, 50 } } },
		{ color = "belly", points = { { 3.5, 44 }, { 3.78, 38 }, { 3.6, 24 }, { 3.36, 32 } } },
		{ color = "belly", points = { { 2.6, 34 }, { 2.88, 28 }, { 2.7, 14 }, { 2.46, 22 } } },
	},
	palette = { main = "C9814B", belly = "FFF1DC", shade = "A96538", accent = "FF7EC2", accent2 = "FFC1E4", inner = "FFB7C9", bark = "8A5A34", hoof = "5E3A25", dark = "2C1A1A" },
}

P.TidalKraken = {
	name = "Tidal Kraken", kind = "Kraken", scale = 0.85, gait = "float",
	head = { size = 1.25 },
	tentacles = { count = 8, len = 3.7, width = 0.36 },
	palette = { main = "6C4BE8", belly = "C8B6FF", shade = "5335C6", accent = "FF63D0", accent2 = "B93BE0", glow = "14D9FF", dark = "1A0F45" },
}

P.SolarPhoenix = {
	name = "Solar Phoenix", scale = 0.85, gait = "fly", beak = true,
	body = { len = 2.6, width = 0.82, height = 0.94, chest = 1.14, waist = 0.92 },
	neck = { up = 1.05, fwd = 0.45 },
	head = { size = 0.95, snout = 0.45, snoutWidth = 0.92 },
	legs = { len = 1.05, radius = 0.27, sock = 2, sockColor = "gold", count = 2 },
	tail = { style = "bush", count = 5, len = 3.5, width = 0.4, spread = 92, lift = 14, stagger = 12, tip = 4, tipColor = "gold", glowTip = 0.2 },
	wings = { style = "feather", size = 1.45 }, crest = { count = 5, size = 0.95, color2 = "gold" },
	mane = { size = 0.68, layers = 3, color = "accent" }, eyes = "fierce", armor = { chain = 1.1 },
	palette = { main = "FF6A1F", belly = "FFD15A", shade = "E2470F", accent = "FF3B30", accent2 = "FFA826", glow = "FFC21A", gold = "FFD23A", dark = "3A1010" },
}

P.PrismPegasus = {
	name = "Prism Pegasus", scale = 0.82, gait = "fly",
	body = { len = 3.2, width = 0.82, height = 0.9, chest = 1.1, waist = 0.9 },
	neck = { up = 1.5, fwd = 0.72, thick = 1.02 },
	head = { size = 0.98, snout = 0.85, snoutWidth = 1.3 },
	ears = { style = "point", size = 0.5, splay = 0.1 }, horns = { style = "unicorn", size = 1.3 },
	legs = { len = 2.15, radius = 0.38, sock = 5, sockColor = "accent2", hoof = true, fringe = true },
	tail = { style = "bush", count = 3, len = 2.9, width = 0.42, spread = 44, lift = -8, stagger = 10, tip = 3, tipColor = "accent2" },
	wings = { style = "feather", size = 1.3 }, crest = { count = 6, size = 0.8 }, eyes = "cute", armor = { shoulders = "crystal", saddle = "accent", chain = 1.05 },
	palette = { main = "FFF6FF", belly = "FFFFFF", shade = "E3D3FF", accent = "FF8FD8", accent2 = "8FB8FF", inner = "FFB4E2", glow = "FF9BE4", gold = "FFD66B", dark = "3A2A66" },
}

P.BiscuitPup = {
	name = "Biscuit Pup", scale = 0.72,
	body = { len = 2.4, width = 0.84, height = 0.86, chest = 1.04, waist = 0.98 },
	neck = { up = 0.72, fwd = 0.5, thick = 1.05 },
	head = { size = 1.34, snout = 0.32, snoutWidth = 1.25, round = 1.02 },
	ears = { style = "floppy", size = 0.72, width = 0.36 },
	legs = { len = 0.95, radius = 0.4, sock = 4, sockColor = "belly", claws = false },
	tail = { style = "whip", count = 1, len = 1.5, width = 0.3, lift = 48, tip = 3, tipColor = "belly" },
	collar = { size = 1.06 }, eyes = "cute",
	bodyMarks = { { color = "shade", points = { { 2.4, 74 }, { 3.7, 66 }, { 3.6, 24 }, { 2.5, 18 } } } },
	palette = { main = "F0B26A", belly = "FFF4E0", shade = "C97F3E", accent = "2FA8FF", inner = "C97F3E", dark = "3B241C" },
}

-- Fighters on two legs. `weapon` is trident, hammer, axe, scythe, staff or sword; `shoulders` is
-- coral, flame, crystal, feather or spikes; `emblem` is trident, flame, fang, sun or moon.
P.AbyssWarden = {
	name = "Abyss Warden", kind = "Warrior", scale = 0.76, gait = "march",
	body = { chest = 1.3, waist = 0.66, height = 2.25 }, legs = { len = 2.0, radius = 0.5 }, arms = { len = 2.25, radius = 0.5 },
	head = { size = 1.08, snout = 0.7, snoutWidth = 1.35, fangs = true, nose = "shade" }, eyes = "fierce", eyeRim = "accent",
	ears = { style = "fin", size = 0.8 }, crest = { count = 4, size = 0.72, color2 = "main" }, fins = 1,
	weapon = "trident", shoulders = "coral", emblem = "trident", chain = 2, skirt = 1.05,
	tail = { style = "whip", count = 1, len = 2.6, width = 0.52, lift = -16, tip = 9, blade = true },
	bodyMarks = { { glow = true, color = "glow", points = { { 4.3, 196 }, { 5.1, 206 }, { 4.7, 214 }, { 5.0, 226 }, { 4.1, 214 }, { 4.5, 206 } } } },
	faceMarks = { { color = "glow", glow = true, points = { { 2.5, 24 }, { 3.0, 30 }, { 3.0, 18 } } } },
	palette = { main = "2F86E0", belly = "E6F7FF", shade = "1D5DB0", accent = "173A7A", accent2 = "12BFC4", inner = "B3243F", dark = "0E1B3A", glow = "2BEBFF", steel = "BFE6FF", deco = "FF4D5E" },
}

P.CinderRam = {
	name = "Cinder Ram", kind = "Warrior", scale = 0.78, gait = "march",
	body = { chest = 1.42, waist = 0.74, height = 2.2 }, legs = { len = 1.85, radius = 0.54, hoof = true }, arms = { len = 2.2, radius = 0.56 },
	head = { size = 1.02, snout = 0.62, snoutWidth = 1.35, nose = "dark" }, eyes = "fierce", eyeRim = "accent",
	ears = { style = "floppy", size = 0.5, width = 0.3 }, horns = { style = "ram", size = 1.15 }, collarFur = 0.9, furColor = "shade",
	weapon = "hammer", shoulders = "flame", emblem = "flame", chain = 1,
	bodyMarks = { { glow = true, color = "glow", points = { { 4.2, 200 }, { 5.2, 212 }, { 4.8, 222 }, { 5.1, 236 }, { 4.0, 222 }, { 4.4, 212 } } } },
	palette = { main = "4A3440", belly = "8A5A55", shade = "33222E", accent = "C8242E", accent2 = "7E1226", inner = "C8242E", dark = "1E1118", glow = "FFB01F", steel = "6E5A6A", deco = "FF6A1F" },
}

P.FrostJarl = {
	name = "Frost Jarl", kind = "Warrior", scale = 0.77, gait = "march",
	body = { chest = 1.32, waist = 0.7, height = 2.2 }, legs = { len = 1.95, radius = 0.5 }, arms = { len = 2.25, radius = 0.5 },
	head = { size = 1.0, snout = 1.05, snoutWidth = 1.15, fangs = true }, eyes = "fierce",
	ears = { style = "point", size = 0.78, splay = 0.16 }, cheeks = 0.9, collarFur = 1.15, cape = 0.94,
	weapon = "axe", shoulders = "crystal", emblem = "fang", chain = 1,
	tail = { style = "bush", count = 1, len = 2.3, width = 0.5, lift = -8, tip = 5, tipColor = "belly" },
	palette = { main = "8DB2EA", belly = "F4FAFF", shade = "5F87CC", accent = "2B4FB0", accent2 = "4A78D8", inner = "7A2A50", dark = "1B2550", glow = "3FE6FF", steel = "D4E6FF" },
}

P.DunePharaoh = {
	name = "Dune Pharaoh", kind = "Warrior", scale = 0.78, gait = "march",
	body = { chest = 1.22, waist = 0.62, height = 2.3 }, legs = { len = 2.1, radius = 0.46 }, arms = { len = 2.25, radius = 0.46 },
	head = { size = 0.96, snout = 1.2, snoutWidth = 1.0 }, eyes = "fierce", eyeRim = "gold", headdress = true,
	ears = { style = "point", size = 1.25, splay = 0.08 },
	weapon = "staff", shoulders = "feather", emblem = "sun", chain = 2, cape = 0.8,
	palette = { main = "3A3160", belly = "554A86", shade = "272046", accent = "1F62E6", accent2 = "14B8C8", inner = "D9A21F", dark = "14102B", glow = "FFE45C", deco = "19C8B8" },
}

P.VoidRaven = {
	name = "Void Raven", kind = "Warrior", scale = 0.78, gait = "march", beak = true,
	body = { chest = 1.2, waist = 0.6, height = 2.25 }, legs = { len = 2.05, radius = 0.44, clawColor = "gold" }, arms = { len = 2.25, radius = 0.45 },
	head = { size = 1.0, snout = 0.85, snoutWidth = 0.95 }, eyes = "fierce", eyeRim = "accent2",
	crest = { count = 5, size = 0.85 }, collarFur = 1.1, furColor = "accent", wings = { style = "feather", size = 1.25 },
	weapon = "scythe", shoulders = "crystal", emblem = "moon", chain = 1,
	palette = { main = "3D2C86", belly = "6A54C8", shade = "291C62", accent = "7A2BE0", accent2 = "D23CF5", inner = "5A1FB0", dark = "150C33", glow = "FF5CF0", steel = "CDB8FF" },
}

Species.Order = { "AbyssWarden", "Kitsune", "VoidRaven", "SolarPhoenix", "DunePharaoh", "TidalKraken", "Emberwing", "FrostJarl", "CinderRam", "PrismPegasus", "Bloomstag", "Frostfang", "NebulaCat", "Cloudhop", "BiscuitPup" }

return Species
