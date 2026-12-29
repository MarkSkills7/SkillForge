--[[
	Skin - puts the square studs on every block of the kit.

	Props tag their blocks SkillForgeBlock. SkinClient runs Skin.start() in the game, and the
	plugin and MapForge run it in Studio, so any part with that tag gets studs:

		CollectionService:AddTag(part, "SkillForgeBlock")
		part:SetAttribute("Cell", 4)      -- size of one stud square, 1.5 if you leave it out
		part:SetAttribute("Faces", "TF")  -- only top and front; all but the bottom if you leave it out

	The studs are a see-through picture made by code, so the part keeps its own colour.
]]

local AssetService = game:GetService("AssetService")
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local Skin = {}
Skin.Tag = "SkillForgeBlock"
Skin.Cell = 1.5

local PIXELS = 128
local EDGE, BEVEL = 0.2, 0.075 -- where the raised square starts and how wide its slope is
local PER_FRAME = 120

local function height(u: number, v: number): number
	return math.clamp(math.min(u - EDGE, 1 - EDGE - u, v - EDGE, 1 - EDGE - v) / BEVEL, 0, 1)
end

-- Light from above: the upper slopes are white, the lower ones black, with a soft shadow around.
local function draw(): EditableImage
	local pixels = buffer.create(PIXELS * PIXELS * 4)
	local step = 1 / PIXELS
	for y = 0, PIXELS - 1 do
		for x = 0, PIXELS - 1 do
			local u, v = (x + 0.5) * step, (y + 0.5) * step
			local gx, gy = height(u + step, v) - height(u - step, v), height(u, v + step) - height(u, v - step)
			local tone, alpha = 0, 0
			if gx ~= 0 or gy ~= 0 then
				local light = (gx * 0.45 + gy * 0.9) * 3.4
				tone = if light > 0 then 255 else 0
				alpha = if light > 0 then math.min(light * 0.75, 0.5) else math.min(-light * 0.65, 0.42)
			elseif height(u, v) >= 1 then
				tone, alpha = 255, 0.07
			else
				local d = math.max(EDGE - u, u - 1 + EDGE, EDGE - v, v - 1 + EDGE, 0)
				alpha = 0.16 * (1 - math.clamp(d / 0.09, 0, 1))
			end
			buffer.writeu32(pixels, (y * PIXELS + x) * 4, tone * 0x010101 + math.round(alpha * 255) * 0x1000000)
		end
	end
	local size = Vector2.new(PIXELS, PIXELS)
	local image = AssetService:CreateEditableImage({ Size = size })
	assert(image, "SkillForge Skin: out of EditableImage memory")
	image:WritePixelsBuffer(Vector2.zero, size, pixels)
	return image
end

local template: Texture?
local function getTemplate(): Texture
	if not template then
		local content = Content.fromObject(draw())
		if RunService:IsRunning() then
			-- DataModel content does not count towards the client's small image budget
			local ok, result, stored = pcall(AssetService.CreateDataModelContentAsync, AssetService, content)
			if ok and result == Enum.CreateContentResult.Success then
				content = stored
			end
		end
		local t = Instance.new("Texture")
		t.Name = "Stud"
		t.ColorMapContent = content
		template = t
	end
	return template :: Texture
end

local FACES = {
	{ Enum.NormalId.Top, "X", "Z", "T" }, { Enum.NormalId.Front, "X", "Y", "F" }, { Enum.NormalId.Back, "X", "Y", "B" },
	{ Enum.NormalId.Left, "Z", "Y", "L" }, { Enum.NormalId.Right, "Z", "Y", "R" },
}

function Skin.apply(part: any)
	if part:FindFirstChild("Stud") then
		return
	end
	local cell = part:GetAttribute("Cell") or Skin.Cell
	local only = part:GetAttribute("Faces")
	local size = part.Size
	for _, face in FACES do
		if only and not string.find(only, face[4], 1, true) then
			continue
		end
		local du, dv = size[face[2]], size[face[3]]
		local c = math.min(cell, du, dv)
		if c >= cell * 0.45 then
			-- a whole number of squares on every face, so none is cut at an edge
			local t = getTemplate():Clone()
			t.Face = face[1]
			t.StudsPerTileU, t.StudsPerTileV = du / math.max(1, math.round(du / c)), dv / math.max(1, math.round(dv / c))
			t.Archivable = false -- never saved in the place, it is made again when needed
			t.Parent = part
		end
	end
end

function Skin.clear(part: Instance)
	for _, item in part:GetChildren() do
		if item.Name == "Stud" and item:IsA("Texture") then
			item:Destroy()
		end
	end
end

local started = false
function Skin.start()
	if started then
		return
	end
	started = true
	local queue, first, last, busy = {}, 1, 0, false
	local function work()
		if busy then
			return
		end
		busy = true
		while first <= last do
			for _ = 1, math.min(PER_FRAME, last - first + 1) do
				local part = queue[first]
				queue[first] = nil
				first += 1
				if part.Parent then
					Skin.apply(part)
				end
			end
			task.wait()
		end
		busy = false
	end
	local function add(part: Instance)
		if part:IsA("Part") then
			last += 1
			queue[last] = part
			if not busy then
				task.defer(work)
			end
		end
	end
	-- in Studio, blocks you tag yourself keep whole squares while you resize them
	local watched: { [Instance]: { RBXScriptConnection } } = {}
	local function watch(part: any)
		if RunService:IsRunning() or watched[part] or part:FindFirstAncestorWhichIsA("ProceduralModel") then
			return
		end
		local function redraw()
			Skin.clear(part)
			add(part)
		end
		watched[part] = {
			part:GetPropertyChangedSignal("Size"):Connect(redraw),
			part:GetAttributeChangedSignal("Cell"):Connect(redraw),
			part:GetAttributeChangedSignal("Faces"):Connect(redraw),
		}
	end
	CollectionService:GetInstanceAddedSignal(Skin.Tag):Connect(function(part)
		add(part)
		watch(part)
	end)
	CollectionService:GetInstanceRemovedSignal(Skin.Tag):Connect(function(part)
		for _, connection in watched[part] or {} do
			connection:Disconnect()
		end
		watched[part] = nil
		if part.Parent then
			Skin.clear(part)
		end
	end)
	for _, part in CollectionService:GetTagged(Skin.Tag) do
		add(part)
		watch(part)
	end
end

return Skin