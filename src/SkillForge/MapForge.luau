--[[
	MapForge - builds a complete lobby map out of the procedural props.

		MapForge.build({ Theme = "Meadow", Seed = 1 })            -- into Workspace
		MapForge.prop("Tree", CFrame.new(0, 0, 0), Vector3.new(14, 20, 14), { Style = "Pine" })

	Every prop is a ProceduralModel: resize it or change its attributes and it rebuilds.
]]

local Lighting = game:GetService("Lighting")

local Props = script.Parent.Props
local U = require(Props.PropUtil)

local MapForge = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local V = Vector3.new

MapForge.Themes = {
	Meadow = {
		Grass = rgb(88, 190, 66), Grass2 = rgb(112, 208, 80), Rock = rgb(172, 82, 66), Path = rgb(222, 196, 152), Path2 = rgb(198, 164, 120),
		Trees = { { "Round", rgb(72, 198, 82) }, { "Round", rgb(104, 218, 84) }, { "Pine", rgb(48, 168, 98) } },
		Accent = rgb(255, 92, 224), Accent2 = rgb(150, 92, 255), Brick = rgb(158, 112, 124), Water = rgb(74, 226, 255), Mushroom = rgb(255, 78, 92),
		Lighting = { ClockTime = 14.2, Brightness = 2.2, Ambient = rgb(58, 56, 78), OutdoorAmbient = rgb(92, 96, 118) },
		Atmosphere = { Density = 0.27, Offset = 0.1, Color = rgb(206, 232, 255), Decay = rgb(140, 176, 230), Haze = 1.1, Glare = 0.2 },
		Tint = rgb(255, 252, 244), Saturation = 0.1,
	},
	Blossom = {
		Grass = rgb(196, 118, 226), Grass2 = rgb(222, 146, 240), Rock = rgb(112, 72, 156), Path = rgb(226, 190, 218), Path2 = rgb(200, 154, 198),
		Trees = { { "Blossom", rgb(255, 138, 208) }, { "Blossom", rgb(255, 170, 224) }, { "Pine", rgb(226, 92, 204) } },
		Accent = rgb(92, 236, 255), Accent2 = rgb(255, 112, 214), Brick = rgb(136, 96, 168), Water = rgb(120, 220, 255), Mushroom = rgb(140, 84, 255),
		Lighting = { ClockTime = 16.2, Brightness = 2, Ambient = rgb(74, 54, 92), OutdoorAmbient = rgb(112, 86, 136) },
		Atmosphere = { Density = 0.34, Offset = 0.15, Color = rgb(255, 208, 246), Decay = rgb(176, 112, 220), Haze = 1.7, Glare = 0.3 },
		Tint = rgb(255, 244, 254), Saturation = 0.1,
	},
	Frost = {
		Grass = rgb(196, 218, 240), Grass2 = rgb(214, 232, 248), Rock = rgb(96, 130, 186), Path = rgb(170, 206, 240), Path2 = rgb(140, 182, 226),
		Trees = { { "Pine", rgb(120, 200, 226) }, { "Pine", rgb(206, 238, 250) }, { "Round", rgb(150, 214, 246) } },
		Accent = rgb(70, 214, 255), Accent2 = rgb(126, 120, 255), Brick = rgb(120, 146, 190), Water = rgb(110, 230, 255), Mushroom = rgb(96, 160, 255),
		Lighting = { ClockTime = 9.4, Brightness = 1.8, Ambient = rgb(56, 66, 92), OutdoorAmbient = rgb(84, 100, 132) },
		Atmosphere = { Density = 0.33, Offset = 0.1, Color = rgb(212, 234, 255), Decay = rgb(134, 168, 220), Haze = 1.6, Glare = 0.1 },
		Tint = rgb(242, 249, 255), Saturation = 0.08,
	},
}
MapForge.ThemeOrder = { "Meadow", "Blossom", "Frost" }
MapForge.PropOrder = { "Tree", "Cliff", "Crystal", "Fountain", "Lamp", "Stall", "Tower", "Mushroom", "Fence", "EggStand", "Portal" }
MapForge.PropSizes = {
	Tree = V(16, 22, 16), Cliff = V(36, 26, 14), Crystal = V(8, 9, 8), Fountain = V(28, 16, 28), Lamp = V(3, 12, 3), Stall = V(18, 15, 12),
	Tower = V(8, 24, 8), Mushroom = V(8, 9, 8), Fence = V(20, 4.5, 1.2), EggStand = V(11, 12, 11), Portal = V(18, 20, 4),
}

-- cf is where the bottom centre of the prop goes.
function MapForge.prop(kind: string, cf: CFrame, size: Vector3?, attributes: { [string]: any }?, parent: Instance?): any
	local generator = Props:FindFirstChild(kind)
	assert(generator, `MapForge: unknown prop "{kind}"`)
	local model = Instance.new("ProceduralModel")
	model.Name = kind
	local s = size or MapForge.PropSizes[kind]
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
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ShadowSoftness = 0.25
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
	effect("BloomEffect", { Intensity = 0.35, Size = 26, Threshold = 1.8 })
	effect("ColorCorrectionEffect", { Saturation = theme.Saturation, Contrast = 0.08, TintColor = theme.Tint })
	effect("SunRaysEffect", { Intensity = 0.05, Spread = 0.6 })
end

export type MapOptions = { Theme: string?, Seed: number?, Radius: number?, Lighting: boolean?, Parent: Instance?, Eggs: { any }? }

function MapForge.build(options: MapOptions?): Folder
	local o: MapOptions = options or {}
	local theme = MapForge.Themes[o.Theme or "Meadow"]
	assert(theme, `MapForge: unknown theme "{o.Theme}"`)
	local seed = o.Seed or 1
	local rng = Random.new(seed)
	local R = math.clamp(o.Radius or 105, 80, 220)

	local map = Instance.new("Folder")
	map.Name = `SkillForgeMap_{o.Theme or "Meadow"}`
	local ground = Instance.new("Folder")
	ground.Name = "Ground"
	ground.Parent = map
	local scenery = Instance.new("Folder")
	scenery.Name = "Scenery"
	scenery.Parent = map
	map.Parent = o.Parent or workspace

	local nextSeed = seed * 1000
	local function place(kind: string, cf: CFrame, size: Vector3?, attributes: { [string]: any }?): any
		local a = attributes or {}
		nextSeed += 1
		if a.Seed == nil and (kind == "Tree" or kind == "Cliff" or kind == "Crystal" or kind == "Tower" or kind == "Mushroom") then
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

	-- ground: a layered island
	U.disc(ground, V(0, -2, 0), R + 16, 4, theme.Grass, { Name = "Grass" })
	U.disc(ground, V(0, -7, 0), R + 14, 6, U.shade(theme.Rock, 0.9), { Name = "Rock" })
	U.disc(ground, V(0, -15, 0), R + 4, 10, U.shade(theme.Rock, 0.72), { Name = "Rock" })
	U.disc(ground, V(0, -26, 0), R * 0.8, 12, U.shade(theme.Rock, 0.58), { Name = "Rock" })
	for _ = 1, 26 do
		local p = polar(rng:NextNumber(0, 360), math.sqrt(rng:NextNumber()) * (R - 14))
		U.disc(ground, p + V(0, 0.02 + rng:NextNumber(0, 0.03), 0), rng:NextNumber(3, 9), 0.1, theme.Grass2, { Name = "Patch", CanCollide = false, CastShadow = false })
	end

	-- plaza and paths
	U.disc(ground, V(0, 0.1, 0), 27, 0.3, theme.Path2, { Name = "Plaza" })
	U.disc(ground, V(0, 0.16, 0), 25, 0.3, theme.Path, { Name = "Plaza" })
	local PORTAL, EGGS, SHOPS = 180, 0, { 82, 278 }
	for _, deg in { PORTAL, EGGS, SHOPS[1], SHOPS[2] } do
		local reach = if deg == PORTAL then R - 6 elseif deg == EGGS then 50 else 52
		for r = 29, reach, 5 do
			local cf = facing(deg, r, 0.12) * CFrame.Angles(0, rng:NextNumber(-0.08, 0.08), 0)
			U.part(ground, V(11 + rng:NextNumber(-1, 1), 0.34, 4.4), cf, if (r // 5) % 2 == 0 then theme.Path else theme.Path2, { Name = "Path" })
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
	place("Fountain", CFrame.new(0, 0.3, 0), V(26, 15, 26), { Water = theme.Water, Crystal = theme.Accent })
	place("Portal", facing(PORTAL, R - 8), V(20, 22, 4.4), { Glow = theme.Accent2, Stone = U.shade(theme.Brick, 0.9) })
	local eggs = o.Eggs or {
		{ "Meadow", "Meadow Egg", rgb(95, 208, 104) }, { "Blossom", "Blossom Egg", rgb(255, 108, 196) }, { "Ember", "Ember Egg", rgb(255, 122, 31) },
	}
	for i, e in eggs do
		local deg = EGGS - (i - (#eggs + 1) / 2) * 20 -- first egg on the left as you walk in
		place("EggStand", facing(deg, 58), V(11, 13, 11), { Egg = e[1], Title = e[2], Color = e[3] })
	end
	place("Stall", facing(SHOPS[1], 60), V(20, 16, 12), { Main = theme.Accent2, Title = "SHOP" })
	place("Stall", facing(SHOPS[2], 60), V(20, 16, 12), { Main = theme.Accent, Title = "UPGRADES" })
	for _, d in { SHOPS[1] - 14, SHOPS[1] + 14, SHOPS[2] - 14, SHOPS[2] + 14 } do
		place("Tower", facing(d, 62), V(7, 23, 7), { Brick = theme.Brick, Crystal = theme.Accent })
	end
	for _, d in { 45, 135, 225, 315 } do
		place("Lamp", facing(d, 28), V(3, 12, 3))
	end
	for _, m in { -1, 1 } do
		for r = 50, R - 22, 16 do
			place("Lamp", CFrame.new(polar(PORTAL, r) + V(m * 9.5, 0, 0)), V(3, 12, 3))
		end
	end

	-- cliff ring, open at the portal
	local segment = 34
	local count = math.floor(2 * math.pi * R / segment)
	local step = 360 / count
	for i = 0, count - 1 do
		local deg = i * step
		local away = math.abs((deg - PORTAL + 180) % 360 - 180)
		if away < step * 0.75 then
			continue
		end
		local high = rng:NextNumber(18, 30)
		local cf = facing(deg, R + 4)
		place("Cliff", cf, V(segment + 5, high, 15), { Rock = theme.Rock, Grass = theme.Grass })
		-- trees on top of the cliffs
		for k = 1, 2 do
			local t = theme.Trees[rng:NextInteger(1, #theme.Trees)]
			local h = rng:NextNumber(17, 27)
			local at = cf * CFrame.new((k - 1.5) * 17 + rng:NextNumber(-3, 3), high * 0.86, 3 + rng:NextNumber(0, 2))
			place("Tree", CFrame.new(at.Position) * CFrame.Angles(0, rng:NextNumber(0, 6), 0), V(h * 0.72, h, h * 0.72), { Style = t[1], Leaf = t[2] })
		end
		if i % 2 == 0 then
			task.wait()
		end
	end

	-- scattered nature, kept off the paths and landmarks
	local taken: { { any } } = {}
	local function free(p: Vector3, radius: number): boolean
		if p.Magnitude < 33 + radius or p.Magnitude > R - 9 - radius then
			return false
		end
		local deg = math.deg(math.atan2(p.X, p.Z)) % 360
		for _, zone in { { PORTAL, 24 }, { EGGS, 42 }, { SHOPS[1], 27 }, { SHOPS[2], 27 } } do
			local off = math.abs((deg - zone[1] + 180) % 360 - 180)
			if off < zone[2] and (zone[1] == PORTAL or p.Magnitude < 76 + radius) then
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
	local function scatter(amount: number, radius: number, make: (Vector3) -> ())
		local done, tries = 0, 0
		while done < amount and tries < amount * 30 do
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
	end
	local area = (R / 105) ^ 2
	local function spin(p: Vector3): CFrame
		return CFrame.new(p) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
	end
	scatter(math.round(16 * area), 6, function(p)
		local t = theme.Trees[rng:NextInteger(1, #theme.Trees)]
		local h = rng:NextNumber(18, 26)
		place("Tree", spin(p), V(h * 0.76, h, h * 0.76), { Style = t[1], Leaf = t[2] })
	end)
	scatter(math.round(9 * area), 4, function(p)
		place("Crystal", spin(p), V(7, rng:NextNumber(6, 11), 7), { Color = if rng:NextNumber() < 0.5 then theme.Accent else theme.Accent2 })
	end)
	scatter(math.round(8 * area), 3, function(p)
		local h = rng:NextNumber(5, 10)
		place("Mushroom", spin(p), V(h * 0.95, h, h * 0.95), { Cap = theme.Mushroom })
	end)
	local tufts = Instance.new("Folder")
	tufts.Name = "Tufts"
	tufts.Parent = map
	for i = 1, math.round(70 * area) do
		local p = polar(rng:NextNumber(0, 360), math.sqrt(rng:NextNumber()) * (R - 10))
		if p.Magnitude > 29 then
			for k = 0, 1 do
				local h = rng:NextNumber(0.9, 1.9)
				U.part(tufts, V(0.35, h, 0.35), CFrame.new(p) * CFrame.Angles(0, i + k * 2.6, 0) * CFrame.Angles(0, 0, 0.3) * CFrame.new(0, h / 2, 0), U.shade(theme.Grass2, 0.95 + k * 0.07), { Name = "Blade", CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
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
