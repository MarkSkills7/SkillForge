--[[
	MapForge - builds a complete lobby map out of studded blocks.

		MapForge.build({ Theme = "Meadow", Seed = 1 })            -- into Workspace
		MapForge.build({ Theme = myTheme, Swap = { Tree = "Lollipop" }, Extras = { { Prop = "Crab", Count = 6 } } })
		MapForge.prop("Tree", CFrame.new(0, 0, 0), Vector3.new(14, 20, 14), { Style = "Pine" })

	Theme is a name from Themes or a table like those; what it leaves out comes from Meadow.
	Your own props are ModuleScripts in ReplicatedStorage.SkillForgeCustomProps, written like the
	ones in Props. Swap puts them in the place of a built-in prop: a name, or { Prop, Size,
	Attributes }, or false to leave it out. Extras scatters them over the grass.

	Every prop is a ProceduralModel: resize it or change its attributes and it rebuilds.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Kit = script.Parent -- kept, because Stage works with a copy that is removed after it is loaded
local Props = Kit.Props
local Skin = require(Kit.Skin)
local U = require(Props.PropUtil)

local MapForge = {}

local rgb = Color3.fromRGB
local V = Vector3.new

MapForge.Themes = {
	Meadow = {
		Grass = rgb(112, 204, 40), Grass2 = rgb(134, 220, 54), Rock = rgb(150, 66, 44), Path = rgb(196, 178, 158), Path2 = rgb(158, 142, 134),
		Trees = { { "Round", rgb(70, 176, 48) }, { "Round", rgb(96, 196, 44) }, { "Birch", rgb(134, 210, 52) }, { "Pine", rgb(38, 132, 84) }, { "Pine", rgb(52, 150, 78) } },
		Accent = rgb(255, 84, 236), Accent2 = rgb(64, 104, 255), Brick = rgb(136, 126, 156), Wood = rgb(116, 50, 36), Water = rgb(70, 220, 255), Mushroom = rgb(236, 48, 52),
		Lighting = { ClockTime = 14.6, Brightness = 2.6, Ambient = rgb(74, 66, 92), OutdoorAmbient = rgb(112, 108, 132) },
		Atmosphere = { Density = 0.24, Offset = 0.1, Color = rgb(206, 230, 255), Decay = rgb(150, 176, 230), Haze = 0.9, Glare = 0.2 },
		Tint = rgb(255, 252, 244), Saturation = 0.24,
	},
	Blossom = {
		Grass = rgb(196, 96, 232), Grass2 = rgb(216, 122, 244), Rock = rgb(74, 62, 168), Path = rgb(222, 186, 226), Path2 = rgb(178, 140, 204),
		Trees = { { "Blossom", rgb(255, 122, 208) }, { "Blossom", rgb(255, 158, 226) }, { "Birch", rgb(255, 140, 214) }, { "Pine", rgb(204, 72, 206) } },
		Accent = rgb(92, 236, 255), Accent2 = rgb(255, 92, 206), Brick = rgb(120, 104, 176), Wood = rgb(96, 48, 112), Water = rgb(120, 220, 255), Mushroom = rgb(120, 70, 255),
		Lighting = { ClockTime = 16.4, Brightness = 2.2, Ambient = rgb(84, 60, 108), OutdoorAmbient = rgb(122, 94, 150) },
		Atmosphere = { Density = 0.3, Offset = 0.15, Color = rgb(255, 200, 246), Decay = rgb(168, 104, 224), Haze = 1.5, Glare = 0.3 },
		Tint = rgb(255, 244, 254), Saturation = 0.2,
	},
	Frost = {
		Grass = rgb(176, 206, 236), Grass2 = rgb(192, 218, 244), Rock = rgb(66, 108, 184), Path = rgb(160, 200, 240), Path2 = rgb(124, 170, 222),
		Trees = { { "Pine", rgb(110, 196, 232) }, { "Pine", rgb(206, 238, 252) }, { "Birch", rgb(160, 220, 250) }, { "Round", rgb(140, 210, 248) } },
		Accent = rgb(70, 214, 255), Accent2 = rgb(116, 110, 255), Brick = rgb(112, 134, 184), Wood = rgb(82, 72, 122), Water = rgb(110, 230, 255), Mushroom = rgb(84, 140, 255),
		Lighting = { ClockTime = 9.4, Brightness = 1.9, Ambient = rgb(66, 74, 104), OutdoorAmbient = rgb(98, 112, 146) },
		Atmosphere = { Density = 0.3, Offset = 0.1, Color = rgb(212, 234, 255), Decay = rgb(134, 168, 220), Haze = 1.4, Glare = 0.1 },
		Tint = rgb(242, 249, 255), Saturation = 0.16,
	},
	Canyon = {
		Grass = rgb(238, 158, 62), Grass2 = rgb(250, 176, 80), Rock = rgb(206, 74, 36), Path = rgb(250, 212, 132), Path2 = rgb(222, 170, 98), Lid = rgb(246, 170, 70),
		Trees = { { "Cactus", rgb(62, 168, 74) }, { "Cactus", rgb(84, 190, 80) }, { "Round", rgb(214, 170, 40) } },
		Accent = rgb(64, 236, 255), Accent2 = rgb(255, 72, 72), Brick = rgb(190, 118, 88), Wood = rgb(126, 58, 40), Water = rgb(70, 220, 255), Mushroom = rgb(255, 120, 52),
		Lighting = { ClockTime = 17.2, Brightness = 2.4, Ambient = rgb(98, 62, 72), OutdoorAmbient = rgb(140, 100, 104) },
		Atmosphere = { Density = 0.3, Offset = 0.2, Color = rgb(255, 196, 150), Decay = rgb(226, 104, 84), Haze = 1.6, Glare = 0.4 },
		Tint = rgb(255, 246, 236), Saturation = 0.18,
	},
}
MapForge.ThemeOrder = { "Meadow", "Blossom", "Frost", "Canyon" }
MapForge.PropOrder = { "Tree", "Cliff", "Crystal", "Fountain", "Lamp", "Stall", "Tower", "Mushroom", "Fence", "EggStand", "Portal", "Library", "Board" }
MapForge.PropSizes = {
	Tree = V(16, 22, 16), Cliff = V(36, 26, 14), Crystal = V(8, 9, 8), Fountain = V(28, 22, 28), Lamp = V(4, 13, 4), Stall = V(20, 19, 12),
	Tower = V(6, 22, 6), Mushroom = V(8, 9, 8), Fence = V(20, 4.5, 1.6), EggStand = V(11, 13, 11), Portal = V(20, 22, 4), Library = V(40, 20, 22), Board = V(13, 17, 3),
}

-- Studs in the editor. A running game gets them from SkinClient.
local function skin()
	if not RunService:IsRunning() then
		Skin.start()
	end
end

local infos: { [Instance]: any } = {}

-- The ModuleScript that draws a prop, its usual size, and whether it can look different every time.
local function generatorOf(kind: string): (ModuleScript, Vector3, boolean)
	local custom = ReplicatedStorage:FindFirstChild("SkillForgeCustomProps")
	local generator = Props:FindFirstChild(kind) or (custom and custom:FindFirstChild(kind))
	assert(generator and kind ~= "PropUtil", `MapForge: unknown prop "{kind}"`)
	local info = infos[generator]
	if not info then
		-- a copy, because require would give back an older text of a prop you are still changing
		info = require(if generator.Parent == custom then generator:Clone() else generator) :: any
		infos[generator] = info
	end
	return generator, MapForge.PropSizes[kind] or info.Size or V(10, 10, 10), info.Attributes ~= nil and info.Attributes.Seed ~= nil
end

-- cf is where the bottom centre of the prop goes.
function MapForge.prop(kind: string, cf: CFrame, size: Vector3?, attributes: { [string]: any }?, parent: Instance?): any
	local generator, usual = generatorOf(kind)
	skin()
	local model = Instance.new("ProceduralModel")
	model.Name = kind
	local s = size or usual
	model.Size = s
	for k, v in attributes or {} do
		model:SetAttribute(k, v)
	end
	model.Generator = generator
	model:PivotTo(cf * CFrame.new(0, s.Y / 2, 0))
	model.Parent = parent or workspace
	return model
end

function MapForge.applyLighting(theme: any)
	for k, v in theme.Lighting do
		(Lighting :: any)[k] = v
	end
	Lighting.GlobalShadows = true
	Lighting.LightingStyle = Enum.LightingStyle.Realistic
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.ShadowSoftness = 0.2
	local function effect(class: string, props: { [string]: any })
		local name = "SkillForge" .. class
		local e = Lighting:FindFirstChild(name) or Instance.new(class)
		e.Name = name
		for k, v in props do
			(e :: any)[k] = v
		end
		e.Parent = Lighting
	end
	effect("Atmosphere", theme.Atmosphere)
	effect("BloomEffect", { Intensity = 0.36, Size = 24, Threshold = 1.7 })
	effect("ColorCorrectionEffect", { Saturation = theme.Saturation, Contrast = 0.12, TintColor = theme.Tint })
	effect("SunRaysEffect", { Intensity = 0.06, Spread = 0.6 })
end

export type MapOptions = { Theme: any, Swap: { [string]: any }?, Extras: { any }?, Seed: number?, Radius: number?, Lighting: boolean?, Parent: Instance?, Eggs: { any }?, Colors: { [string]: Color3 }? }

-- the game systems look for these
local FIXED = { EggStand = true, Stall = true, Board = true }

function MapForge.build(options: MapOptions?): Folder
	local o: MapOptions = options or {}
	local theme = o.Theme
	if type(theme) == "table" then
		theme = table.clone(MapForge.Themes.Meadow)
		for key, value in o.Theme do
			theme[key] = value
		end
	else
		theme = MapForge.Themes[o.Theme or "Meadow"]
	end
	assert(theme, `MapForge: unknown theme "{o.Theme}"`)
	local swap = o.Swap or {}
	for kind in swap do
		assert(MapForge.PropSizes[kind] and not FIXED[kind], `MapForge: {kind} cannot be swapped`)
	end
	if o.Colors then
		-- your own colours over the ones of the theme: Grass, Rock, Path, Brick, Wood, Leaf, Accent, Accent2...
		theme = table.clone(theme)
		for key, color in o.Colors do
			theme[key] = color
		end
		theme.Grass2 = if o.Colors.Grass then U.shade(o.Colors.Grass, 1.14) else theme.Grass2
		theme.Path2 = if o.Colors.Path then U.shade(o.Colors.Path, 0.82) else theme.Path2
		theme.Lid = if o.Colors.Grass then nil else theme.Lid
		if o.Colors.Leaf then
			local trees = {}
			for i, t in theme.Trees do
				trees[i] = { t[1], U.shade(o.Colors.Leaf, 0.8 + i * 0.1) }
			end
			theme.Trees = trees
		end
	end
	skin()
	local seed = o.Seed or 1
	local rng = Random.new(seed)
	local R = math.clamp(o.Radius or 105, 80, 220)

	local map = Instance.new("Folder")
	map.Name = `SkillForgeMap_{if type(o.Theme) == "table" then theme.Name or "Own" else o.Theme or "Meadow"}`
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = map
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = map
	map.Parent = o.Parent or workspace

	local nextSeed = seed * 1000
	local function place(kind: string, cf: CFrame, size: Vector3?, attributes: { [string]: any }?): any
		if swap[kind] == false then
			return nil
		end
		local other, a = swap[kind], attributes or {}
		if type(other) == "table" then
			kind, size = other.Prop, other.Size or size
			for key, value in other.Attributes or {} do
				a[key] = value
			end
		else
			kind = other or kind
		end
		nextSeed += 1
		local _, _, varied = generatorOf(kind)
		if a.Seed == nil and varied then
			a.Seed = nextSeed
		end
		return MapForge.prop(kind, cf, size, a, scenery)
	end
	local function polar(deg: number, r: number): Vector3
		return V(math.sin(math.rad(deg)) * r, 0, math.cos(math.rad(deg)) * r)
	end
	-- a CFrame at that spot whose front (-Z) looks at the middle
	local function facing(deg: number, r: number, y: number?): CFrame
		local p = polar(deg, r) + V(0, y or 0, 0)
		return CFrame.lookAt(p, V(0, p.Y, 0))
	end

	-- ground: a layered island, round like a circle in pixel art
	local CELL, STUD = 4, 2 -- size of the ground blocks and of the squares on them
	U.round(ground, CFrame.new(0, -2, 0), R + 30, 4, CELL * 2, theme.Grass, { Name = "Grass", Cell = STUD })
	U.round(ground, CFrame.new(0, -8, 0), R + 28, 8, CELL * 2, U.shade(theme.Rock, 0.9), { Name = "Rock", Cell = STUD, Faces = "FBLR" })
	U.round(ground, CFrame.new(0, -18, 0), R + 14, 12, CELL * 4, U.shade(theme.Rock, 0.72), { Name = "Rock", Cell = STUD, Faces = "FBLR" })
	U.round(ground, CFrame.new(0, -32, 0), R * 0.8, 16, CELL * 4, U.shade(theme.Rock, 0.56), { Name = "Rock", Cell = STUD, Faces = "FBLR" })
	-- lighter squares of grass on the same grid
	local patches: { [string]: boolean } = {}
	for _ = 1, math.round(34 * (R / 105) ^ 2) do
		local p = polar(rng:NextNumber(0, 360), math.sqrt(rng:NextNumber()) * (R - 14))
		local w, d = rng:NextInteger(1, 4) * CELL * 2, rng:NextInteger(1, 3) * CELL * 2
		local x, z = math.round(p.X / 8) * 8, math.round(p.Z / 8) * 8
		if not patches[`{x} {z}`] then
			patches[`{x} {z}`] = true
			U.part(ground, V(w, 0.1, d), CFrame.new(x + w / 2, 0.01 + rng:NextInteger(0, 6) * 0.012, z + d / 2), theme.Grass2, { Name = "Patch", Cell = STUD, Faces = "T", CanCollide = false, CastShadow = false })
		end
	end

	-- plaza and paths of loose paving stones
	U.round(ground, CFrame.new(0, 0.1, 0), 28, 0.5, CELL, theme.Path2, { Name = "Plaza", Cell = STUD })
	U.round(ground, CFrame.new(0, 0.2, 0), 24, 0.6, CELL, theme.Path, { Name = "Plaza", Cell = STUD })
	local PORTAL, EGGS, SHOPS, SHELVES, BOARDS, GROVE = 180, 0, { 86, 274 }, { 49, 311 }, 126, 234
	for _, path in { { PORTAL, R - 6 }, { EGGS, 50 }, { SHOPS[1], 52 }, { SHOPS[2], 52 }, { SHELVES[1], 58 }, { SHELVES[2], 58 }, { BOARDS, 60 }, { GROVE, 56 } } do
		for r = 30, path[2], 4 do
			local wide = 0
			while wide < 11 do
				local w = math.min(rng:NextInteger(2, 4) * 2 - 1, 12 - wide)
				U.part(ground, V(w - 0.3, 0.5, 3.7), facing(path[1], r, 0.12) * CFrame.new(-6 + wide + w / 2, 0, 0), U.shade(if rng:NextNumber() < 0.5 then theme.Path else theme.Path2, rng:NextNumber(0.92, 1.06)), { Name = "Path", Cell = 2, Faces = "T" })
				wide += w
			end
		end
	end
	local spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Anchored, spawnPoint.Neutral, spawnPoint.Transparency = true, true, 1
	spawnPoint.CanCollide, spawnPoint.Duration = false, 0
	spawnPoint.Size = V(12, 1, 12)
	spawnPoint.CFrame = facing(PORTAL, 38, 0.6)
	spawnPoint.Parent = map
	task.wait()

	-- landmarks
	place("Fountain", CFrame.new(0, 0.4, 0), V(28, 22, 28), { Water = theme.Water, Crystal = theme.Water, Stone = U.shade(theme.Brick, 0.95) })
	place("Portal", facing(PORTAL, R - 8), V(22, 24, 4.4), { Glow = theme.Accent2, Stone = U.shade(theme.Brick, 0.9) })
	local eggs = o.Eggs
	if not eggs then
		eggs = {}
		local config = require(Kit.PetConfig) :: any
		for i, id in config.EggOrder do
			eggs[i] = { id, config.Eggs[id].Name, Color3.fromHex(config.Eggs[id].Colors[2]) }
		end
	end
	for i, e in eggs do
		local deg = EGGS - (i - (#eggs + 1) / 2) * math.min(20, 54 / math.max(1, #eggs - 1)) -- first egg on the left as you walk in
		place("EggStand", facing(deg, 58), V(12, 14, 12), { Egg = e[1], Title = e[2], Color = e[3], Stone = theme.Brick })
	end
	place("Stall", facing(SHOPS[1], 62), V(22, 20, 13), { Main = theme.Accent2, Wood = theme.Wood, Title = "SHOP", Shop = "Items" })
	place("Stall", facing(SHOPS[2], 62), V(22, 20, 13), { Main = theme.Accent, Wood = theme.Wood, Title = "UPGRADES", Shop = "Upgrades" })
	for _, d in { SHOPS[1] - 14, SHOPS[1] + 14, SHOPS[2] - 14, SHOPS[2] + 14 } do
		place("Tower", facing(d, 64), V(6, 23, 6), { Brick = theme.Brick, Crystal = theme.Accent })
	end
	for _, d in SHELVES do
		place("Library", facing(d, 75), V(40, 21, 22), { Wood = theme.Wood, Stone = theme.Brick, Glow = theme.Accent })
	end
	for i, stat in { "Money", "Time", "PerSecond" } do
		place("Board", facing(BOARDS, 68) * CFrame.new((2 - i) * 14.6, 0, 0), V(13, 17, 3), { Stat = stat, Wood = theme.Wood })
	end
	place("Crystal", facing(GROVE, 70), V(17, 22, 17), { Color = theme.Accent, Count = 7, Rock = U.shade(theme.Brick, 0.8) })
	for _, m in { -1, 1 } do
		place("Crystal", facing(GROVE + m * 11, 66), V(9, 10, 9), { Color = theme.Accent2, Rock = U.shade(theme.Brick, 0.8) })
	end
	for _, d in { 24, 62, 104, 146, 214, 256, 298, 340 } do
		place("Lamp", facing(d, 31), V(4, 13, 4), { Post = U.shade(theme.Brick, 0.8) })
	end
	for _, m in { -1, 1 } do
		for r = 50, R - 22, 16 do
			place("Lamp", CFrame.new(polar(PORTAL, r) + V(m * 9.5, 0, 0)), V(4, 13, 4), { Post = U.shade(theme.Brick, 0.8) })
		end
	end

	-- two rings of cliffs like the stands of an arena; the inner one is open at the portal
	local function ring(radius: number, segment: number, low: number, high: number, deep: number, cell: number, trees: number)
		local count = math.floor(2 * math.pi * radius / segment)
		local step = 360 / count
		for i = 0, count - 1 do
			local deg = PORTAL + i * step
			local h = rng:NextInteger(low, high) * cell + cell * 0.75
			local cf = facing(deg, radius + deep / 2)
			if i > 0 or cell > 4 then
				place("Cliff", cf, V(segment + deep * 0.35, h, deep), { Rock = theme.Rock, Grass = theme.Lid or theme.Grass, Cell = cell })
				for k = 1, trees do
					local t = theme.Trees[rng:NextInteger(1, #theme.Trees)]
					local th = rng:NextNumber(17, 29)
					local at = cf * CFrame.new((k - (trees + 1) / 2) * segment / trees + rng:NextNumber(-3, 3), h - 0.2, deep * rng:NextNumber(0.02, 0.22))
					place("Tree", at, V(th * 0.68, th, th * 0.68), { Style = t[1], Leaf = t[2] })
				end
			end
			if i % 2 == 0 then
				task.wait()
			end
		end
	end
	ring(R - 2, 34, 3, 5, 16, 4, 1)
	ring(R + 12, 56, 5, 7, 18, 6, 2)

	-- scattered nature, kept off the paths and landmarks
	local taken: { { any } } = {}
	local zones = {
		{ PORTAL, 17, R }, { EGGS, 34, 74 }, { SHOPS[1], 22, 76 }, { SHOPS[2], 22, 76 }, { SHELVES[1], 20, R }, { SHELVES[2], 20, R }, { BOARDS, 22, 74 }, { GROVE, 18, 80 },
	}
	local function free(p: Vector3, radius: number): boolean
		if p.Magnitude < 36 + radius or p.Magnitude > R - 6 - radius then
			return false
		end
		local deg = math.deg(math.atan2(p.X, p.Z)) % 360
		for _, zone in zones do
			local off = math.abs((deg - zone[1] + 180) % 360 - 180)
			if off < zone[2] and p.Magnitude < zone[3] + radius then
				return false
			end
		end
		for _, t in taken do
			if (t[1] - p).Magnitude < t[2] + radius then
				return false
			end
		end
		return true
	end
	local function scatter(amount: number, radius: number, make: (Vector3) -> ()): number
		local done, tries = 0, 0
		while done < amount and tries < amount * 40 do
			tries += 1
			local p = polar(rng:NextNumber(0, 360), math.sqrt(rng:NextNumber()) * R)
			if free(p, radius) then
				table.insert(taken, { p, radius })
				make(p)
				done += 1
				if done % 8 == 0 then
					task.wait()
				end
			end
		end
		return done
	end
	local area = (R / 105) ^ 2
	local function spin(p: Vector3): CFrame
		return CFrame.new(p) * CFrame.Angles(0, rng:NextInteger(0, 7) * math.pi / 4, 0)
	end
	-- first the props of the game itself, while there is room
	for _, e in o.Extras or {} do
		local _, usual = generatorOf(e.Prop)
		local s = e.Size or usual
		local wanted = math.round((e.Count or 6) * area)
		local done = scatter(wanted, (s.X + s.Z) / 4, function(p)
			place(e.Prop, spin(p), s * rng:NextNumber(0.85, 1.15), table.clone(e.Attributes or {}))
		end)
		if done < wanted then
			warn(`MapForge: there was only room for {done} of {wanted} {e.Prop}. Use a bigger Radius, a smaller Size or a lower Count`)
		end
	end
	scatter(math.round(12 * area), 6, function(p)
		local t = theme.Trees[rng:NextInteger(1, #theme.Trees)]
		local h = rng:NextNumber(17, 24)
		place("Tree", spin(p), V(h * 0.72, h, h * 0.72), { Style = t[1], Leaf = t[2] })
	end)
	scatter(math.round(7 * area), 3.5, function(p)
		place("Crystal", spin(p), V(7, rng:NextNumber(6, 10), 7), { Color = if rng:NextNumber() < 0.5 then theme.Accent else theme.Accent2, Rock = U.shade(theme.Brick, 0.8) })
	end)
	scatter(math.round(8 * area), 2.5, function(p)
		local h = rng:NextNumber(5, 9)
		place("Mushroom", spin(p), V(h * 0.95, h, h * 0.95), { Cap = theme.Mushroom })
	end)

	-- tufts of square grass and flowers
	local tufts = Instance.new("Folder")
	tufts.Name = "Tufts"
	tufts.Parent = map
	local plain = { Name = "Blade", Cell = false, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false }
	for i = 1, math.round(110 * area) do
		local p = polar(rng:NextNumber(0, 360), 30 + math.sqrt(rng:NextNumber()) * (R - 42))
		for k = 0, 2 do
			local h = rng:NextInteger(2, 5) * 0.5
			U.stand(tufts, V(0.5, h, 0.5), CFrame.new(math.round(p.X) + (k - 1) * 0.6, 0, math.round(p.Z) + k % 2 * 0.6), U.shade(theme.Grass, 0.78 + k * 0.1), plain)
			if k == 1 and i % 5 == 0 then
				U.stand(tufts, V(0.9, 0.5, 0.9), CFrame.new(math.round(p.X), h, math.round(p.Z) + 0.6), if i % 2 == 0 then theme.Accent else theme.Mushroom, plain)
			end
		end
		if i % 40 == 0 then
			task.wait()
		end
	end

	if o.Lighting ~= false then
		MapForge.applyLighting(theme)
	end
	return map
end

return MapForge