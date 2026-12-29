--[[
	Stage - looks at your own designs in Studio, while you are making them.

		local Stage = require(game.ReplicatedStorage.SkillForge.Stage)
		Stage.show()                                     -- every pet of SkillForgeDesign
		Stage.show({ Pets = { "CoralCrab" }, Props = { "Lighthouse" } })
		Stage.map({ Theme = myTheme, Radius = 105 })     -- takes the place of the map with the same name
		Stage.clear()

	show puts them on plates high above the map. It returns a camera position for each, and a list of
	mistakes in the pets, props, odds, prices and icons. It always uses the newest text of your modules.
]]

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local kit = script.Parent
local AT = Vector3.new(0, 600, 0)
local Stage = {}

-- modules are cached by Studio; a copy always has the newest text
local function fresh(module: Instance): any
	local copy = module:Clone()
	copy.Parent = module.Parent
	local ok, result = pcall(require, copy)
	copy:Destroy()
	assert(ok, `{module.Name} has an error: {result}`)
	return result
end

local function designs(): any
	local module = ReplicatedStorage:FindFirstChild("SkillForgeDesign")
	return if module then fresh(module) else {}
end

function Stage.clear()
	local old = workspace:FindFirstChild("SkillForgeStage")
	if old then
		old:Destroy()
	end
end

function Stage.map(options: any): any
	local o = table.clone(options)
	local name = `SkillForgeMap_{if type(o.Theme) == "table" then o.Theme.Name or "Own" else o.Theme or "Meadow"}`
	local old = workspace:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local design = designs()
	if not o.Eggs and design.EggOrder then
		o.Eggs = {}
		for i, id in design.EggOrder do
			o.Eggs[i] = { id, design.Eggs[id].Name, Color3.fromHex(design.Eggs[id].Colors[2]) }
		end
	end
	return fresh(kit.MapForge).build(o)
end

function Stage.show(settings: any?): any
	local options = settings or {}
	Stage.clear()
	local PetForge, MapForge = fresh(kit.PetForge), fresh(kit.MapForge)
	local design = designs()
	local problems, cameras = {}, {}
	-- everything looks towards the sun, so that no face is in the shade
	local sun = Lighting:GetSunDirection()
	local TURN = CFrame.lookAt(Vector3.zero, if math.abs(sun.X) + math.abs(sun.Z) < 0.05 then -Vector3.zAxis else Vector3.new(sun.X, 0, sun.Z))

	local stage = Instance.new("Folder")
	stage.Name = "SkillForgeStage"
	stage.Parent = workspace

	local function plate(x: number, wide: number)
		local p = Instance.new("Part")
		p.Anchored, p.Size, p.Position = true, Vector3.new(wide, 1, wide), AT + Vector3.new(x, -0.5, 0)
		p.Color, p.Material = Color3.fromRGB(96, 104, 132), Enum.Material.SmoothPlastic
		p.Parent = stage
	end

	local function camera(name: string, x: number, size: Vector3)
		local r = math.max(size.X, size.Y, size.Z)
		local look = AT + Vector3.new(x, size.Y * 0.48, 0)
		local from = look + TURN * Vector3.new(-0.6, 0.3, -1).Unit * (r * 1.25 + 0.6)
		cameras[name] = { camera_position = { from.X, from.Y, from.Z }, look_at_position = { look.X, look.Y, look.Z }, size = string.format("%.1f x %.1f x %.1f", size.X, size.Y, size.Z) }
	end

	local ids = options.Pets or "all"
	if ids == "all" then
		ids = {}
		for id in design.Pets or {} do
			table.insert(ids, id)
		end
		table.sort(ids)
	end
	local x = 0
	for _, id in ids do
		local pet = (design.Pets or {})[id]
		local ok, model = pcall(PetForge.build, if pet then pet.Species else id)
		if not ok then
			table.insert(problems, `{id}: {model}`)
			continue
		end
		model.Name = id
		model:PivotTo(CFrame.new(AT + Vector3.new(x, 0, 0)))
		model.Parent = stage
		local low, high = Vector3.one * math.huge, -Vector3.one * math.huge
		for _, p in model:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local half = p.Size / 2
				for i = 0, 7 do
					local corner = p.CFrame * (half * Vector3.new(if i % 2 == 0 then 1 else -1, if i // 2 % 2 == 0 then 1 else -1, if i // 4 == 0 then 1 else -1))
					low, high = low:Min(corner), high:Max(corner)
				end
			end
		end
		local size = high - low
		model:PivotTo(CFrame.new(AT + Vector3.new(x, 0, 0)) * TURN)
		plate(x, 12)
		camera(id, x, size)
		local triangles = model:GetAttribute("Triangles")
		cameras[id].triangles = triangles
		if triangles > 9000 then
			table.insert(problems, `{id}: {triangles} triangles, keep it under 9000`)
		end
		if math.max(size.X, size.Y, size.Z) > 14 then
			table.insert(problems, `{id}: it is {cameras[id].size} studs, so one of its numbers is far too big`)
		end
		local bottom = low.Y - AT.Y
		if math.abs(bottom) > 0.35 then
			table.insert(problems, string.format("%s: the lowest point is %.2f studs %s the ground", id, math.abs(bottom), if bottom > 0 then "above" else "under"))
		end
		x += 14
		task.wait()
	end
	for _, name in options.Props or {} do
		local ok, prop = pcall(function()
			return MapForge.prop(name, CFrame.new(AT + Vector3.new(x + 20, 0, 0)) * TURN, nil, nil, stage)
		end)
		if not ok then
			table.insert(problems, `{name}: {prop}`)
			continue
		end
		local t = os.clock()
		repeat
			task.wait(0.1)
		until prop:FindFirstChild("Generated") and #prop.Generated:GetChildren() > 0 or os.clock() - t > 5
		local parts = 0
		for _, p in prop:GetDescendants() do
			parts += if p:IsA("BasePart") then 1 else 0
		end
		if parts == 0 then
			table.insert(problems, `{name}: draws nothing; look at the output for its error`)
		elseif parts > 250 then
			table.insert(problems, `{name}: {parts} parts, keep a prop that is used often under 60`)
		end
		plate(x + 20, math.max(prop.Size.X, prop.Size.Z) + 6)
		camera(name, x + 20, prop.Size)
		cameras[name].parts = parts
		x += prop.Size.X + 30
	end

	-- the numbers of the game
	for id, egg in design.Eggs or {} do
		local sum = 0
		for _, e in egg.Pets do
			sum += e[2]
			if not (design.Pets or {})[e[1]] then
				table.insert(problems, `egg {id}: there is no pet {e[1]}`)
			end
		end
		if math.abs(sum - 100) > 0.001 then
			table.insert(problems, `egg {id}: the odds add up to {sum}, not 100`)
		end
		if not table.find(design.EggOrder or {}, id) then
			table.insert(problems, `egg {id} is not in EggOrder`)
		end
	end
	for _, list in { { "Items", "ItemOrder" }, { "Upgrades", "UpgradeOrder" } } do
		for id in design[list[1]] or {} do
			if not table.find(design[list[2]] or {}, id) then
				table.insert(problems, `{id} is not in {list[2]}`)
			end
		end
	end
	local Icons = fresh(kit.Icons)
	for _, group in { design.Items or {}, design.Upgrades or {} } do
		for id, item in group do
			if not Icons.has(item.Icon) and not (design.Icons or {})[item.Icon] then
				table.insert(problems, `{id}: there is no icon {item.Icon}`)
			end
		end
	end
	return { problems = problems, cameras = cameras }
end

return Stage
