--!native
--[[
	Icons - the SkillForge icon set, usable without uploading anything.

		Icons.apply(imageLabel, "Gem")
		local label = Icons.label("Gem", { Size = UDim2.fromOffset(64, 64), Parent = frame })

	The two sprite sheets are stored in the IconData modules and decoded once into an
	EditableImage. Once the sheets are uploaded to your own account, put their ids in
	IconAssets and the decoding is skipped.
]]

local AssetService = game:GetService("AssetService")
local EncodingService = game:GetService("EncodingService")
local RunService = game:GetService("RunService")

local List = require(script.Parent.IconList)
local Assets = require(script.Parent.IconAssets)

local Icons = {}
Icons.Names = table.clone(List.Names)
-- your own icons, by name: from IconAssets, and from the design of a game made with the skill
local own: { [string]: string } = table.clone((Assets :: any).Custom or {})
local design = script.Parent.Parent:FindFirstChild("SkillForgeDesign")
for name, id in if design then (require(design) :: any).Icons or {} else {} do
	own[name] = id
end
for name in own do
	if not table.find(Icons.Names, name) then
		table.insert(Icons.Names, name)
	end
end

local PER_SHEET = List.Grid * List.Grid
local SHEET = List.Cell * List.Grid

local indexOf: { [string]: number } = {}
for i, name in List.Names do
	indexOf[name] = i - 1
end

local contents: { [number]: Content } = {}
-- labels that still show the editable sheet, until it has been moved to DataModel content
local waiting: { [number]: { [any]: boolean } } = {}

-- Returns sheet n as an EditableImage.
function Icons.sheetImage(n: number): EditableImage
	local text = {}
	for _, k in List.Sheets[n] do
		table.insert(text, require(script.Parent[`IconData{k}`]))
	end
	local raw = EncodingService:DecompressBuffer(EncodingService:Base64Decode(buffer.fromstring(table.concat(text))), Enum.CompressionAlgorithm.Zstd)
	-- 256 RGBA palette entries, then one index per pixel
	local palette = table.create(256)
	for i = 0, 255 do
		palette[i + 1] = buffer.readu32(raw, i * 4)
	end
	local count = SHEET * SHEET
	local pixels = buffer.create(count * 4)
	for i = 0, count - 1 do
		buffer.writeu32(pixels, i * 4, palette[buffer.readu8(raw, 1024 + i) + 1])
	end
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(SHEET, SHEET) })
	assert(image, "SkillForge Icons: out of EditableImage memory. Upload the sheets and fill in IconAssets.")
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(SHEET, SHEET), pixels)
	return image
end

function Icons.sheetCount(): number
	return #List.Sheets
end

-- Clients have a small memory budget for editable images, so in a running game each sheet is
-- moved to DataModel content right after it is first shown.
local function release(n: number, content: Content)
	local ok, result, stored = pcall(AssetService.CreateDataModelContentAsync, AssetService, content)
	local labels = waiting[n]
	waiting[n] = nil
	if not ok or result ~= Enum.CreateContentResult.Success then
		return
	end
	contents[n] = stored
	for label in labels do
		if label.ImageContent == content then
			label.ImageContent = stored
		end
	end
end

local function sheetContent(n: number, target: any): Content
	if not contents[n] then
		local id = Assets[n]
		if id and id ~= "" then
			contents[n] = Content.fromUri(id)
		else
			local content = Content.fromObject(Icons.sheetImage(n))
			contents[n] = content
			if RunService:IsRunning() then
				waiting[n] = {}
				task.defer(release, n, content)
			end
		end
	end
	if waiting[n] then
		waiting[n][target] = true
	end
	return contents[n]
end

function Icons.has(name: string): boolean
	return indexOf[name] ~= nil or own[name] ~= nil
end

function Icons.apply(target: any, name: string)
	if own[name] then
		target.ImageContent = Content.fromUri(own[name])
		target.ImageRectOffset, target.ImageRectSize = Vector2.zero, Vector2.zero
		return
	end
	local i = indexOf[name]
	if not i then
		warn(`SkillForge Icons: no icon named "{name}"`)
		return
	end
	local slot = i % PER_SHEET
	target.ImageContent = sheetContent(i // PER_SHEET + 1, target)
	target.ImageRectOffset = Vector2.new(slot % List.Grid, slot // List.Grid) * List.Cell
	target.ImageRectSize = Vector2.new(List.Cell, List.Cell)
end

function Icons.label(name: string, props: { [string]: any }?): ImageLabel
	local label = Instance.new("ImageLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromOffset(64, 64)
	label.ScaleType = Enum.ScaleType.Fit
	Icons.apply(label, name)
	local parent
	for k, v in props or {} do
		if k == "Parent" then
			parent = v
		else
			(label :: any)[k] = v
		end
	end
	label.Parent = parent
	return label
end

return Icons
