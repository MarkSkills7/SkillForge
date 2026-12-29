-- Shared helpers for the prop generators.
local CollectionService = game:GetService("CollectionService")

local U = {}

local V = Vector3.new

U.Gold = Color3.fromRGB(255, 190, 40)
U.Ink = Color3.fromRGB(34, 22, 40)
U.Ghost = { CanCollide = false, CanQuery = false, CanTouch = false }
U.Neon = { Material = Enum.Material.Neon, CanCollide = false }

function U.shade(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

-- Rounds a length to whole cells, at least one.
function U.snap(x: number, cell: number): number
	return math.max(1, math.round(x / cell)) * cell
end

-- One block. Solid blocks get square studs from Skin. Extra props: Cell (size of a stud square,
-- false for a plain part) and Faces (which faces get studs: T top, F front, B back, L, R).
function U.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?): any
	local o = props or {}
	local class = o.Class or "Part"
	local p = Instance.new(class)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	for k, v in o do
		if k ~= "Class" and k ~= "Cell" and k ~= "Faces" then
			p[k] = v
		end
	end
	if class == "Part" and o.Cell ~= false and not o.Shape and p.Material ~= Enum.Material.Neon and p.Transparency < 0.1 then
		if o.Cell then
			p:SetAttribute("Cell", o.Cell)
		end
		if o.Faces then
			p:SetAttribute("Faces", o.Faces)
		end
		CollectionService:AddTag(p, "SkillForgeBlock")
	end
	p.Parent = parent
	return p
end

-- A block standing on `cf` instead of being centred on it.
function U.stand(parent: Instance, size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?): any
	return U.part(parent, size, cf * CFrame.new(0, size.Y / 2, 0), color, props)
end

-- A square with its corners cut off: two crossed blocks. The second is a little lower, so the
-- two tops never flicker.
function U.plus(parent: Instance, cf: CFrame, width: number, height: number, color: Color3, props: { [string]: any }?, inner: number?)
	local k = inner or 0.62
	U.part(parent, V(width, height, width * k), cf, color, props)
	U.part(parent, V(width * k, height * 0.94, width * 0.995), cf, color, props)
end

-- A round slab made of rows of blocks, like a circle in pixel art. Rows never overlap.
function U.round(parent: Instance, cf: CFrame, radius: number, height: number, cell: number, color: Color3, props: { [string]: any }?)
	local rows = math.max(3, math.round(2 * radius / cell))
	local depth = 2 * radius / rows
	local from, width = 0, -1
	local function flush(to: number)
		if width > 0 and to > from then
			local z = -radius + (from + to) / 2 * depth
			U.part(parent, V(width, height, (to - from) * depth), cf * CFrame.new(0, 0, z), color, props)
		end
	end
	for i = 0, rows - 1 do
		local z = -radius + (i + 0.5) * depth
		local w = math.max(1, math.round(2 * math.sqrt(math.max(0, radius * radius - z * z)) / (2 * depth))) * 2 * depth
		if w ~= width then
			flush(i)
			from, width = i, w
		end
	end
	flush(rows)
end

-- Four corner wedges forming a pyramid on the top face of a square block.
function U.pyramid(parent: Instance, cf: CFrame, width: number, height: number, color: Color3, props: { [string]: any }?)
	local o = table.clone(props or {})
	o.Class = "CornerWedgePart"
	for i = 0, 3 do
		-- a corner wedge peaks over its (+X, -Z) bottom corner
		U.part(parent, V(width / 2, height, width / 2), cf * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(-width / 4, height / 2, width / 4), color, o)
	end
end

-- A floating cut gem with its middle on `cf`.
function U.gem(parent: Instance, cf: CFrame, width: number, height: number, color: Color3)
	U.pyramid(parent, cf, width, height * 0.62, color, U.Neon)
	U.pyramid(parent, cf * CFrame.Angles(math.pi, 0, 0), width, height * 0.38, U.shade(color, 0.78), U.Neon)
end

function U.light(parent: Instance, color: Color3, range: number, brightness: number)
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = color, math.min(range, 60), brightness, false
	light.Parent = parent
end

-- Glowing square sparks that rise from an invisible box.
function U.sparks(parent: Instance, size: Vector3, cf: CFrame, color: Color3, rate: number)
	local box = U.part(parent, size, cf, color, { Transparency = 1, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false })
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = ""
	dust.Color, dust.LightEmission = ColorSequence.new(U.shade(color, 1.25)), 1
	dust.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(1, 0) })
	dust.Rate, dust.Lifetime, dust.Speed = rate, NumberRange.new(1.6, 3.2), NumberRange.new(1, 2.6)
	dust.EmissionDirection, dust.SpreadAngle = Enum.NormalId.Top, Vector2.new(25, 25)
	dust.RotSpeed = NumberRange.new(-90, 90)
	dust.Parent = box
	return box
end

-- Text on the front (-Z) face of a part.
function U.label(part: BasePart, text: string, color: Color3?, props: { [string]: any }?): TextLabel
	local gui = part:FindFirstChildOfClass("SurfaceGui")
	if not gui then
		gui = Instance.new("SurfaceGui")
		gui.Face, gui.SizingMode, gui.PixelsPerStud = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
		gui.Parent = part
	end
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency, label.Size = 1, UDim2.fromScale(1, 1)
	label.Font, label.Text, label.TextScaled, label.TextColor3 = Enum.Font.FredokaOne, text, true, color or Color3.new(1, 1, 1)
	for k, v in props or {} do
		(label :: any)[k] = v
	end
	label.Parent = gui
	local stroke = Instance.new("UIStroke")
	stroke.Thickness, stroke.Color = 4, U.Ink
	stroke.Parent = label
	return label
end

-- 5 x 7 letters, one number per row
local FONT: { [string]: { number } } = {
	A = { 14, 17, 17, 31, 17, 17, 17 }, B = { 30, 17, 17, 30, 17, 17, 30 }, C = { 14, 17, 16, 16, 16, 17, 14 }, D = { 30, 17, 17, 17, 17, 17, 30 },
	E = { 31, 16, 16, 30, 16, 16, 31 }, F = { 31, 16, 16, 30, 16, 16, 16 }, G = { 14, 17, 16, 23, 17, 17, 14 }, H = { 17, 17, 17, 31, 17, 17, 17 },
	I = { 14, 4, 4, 4, 4, 4, 14 }, J = { 7, 2, 2, 2, 2, 18, 12 }, K = { 17, 18, 20, 24, 20, 18, 17 }, L = { 16, 16, 16, 16, 16, 16, 31 },
	M = { 17, 27, 21, 21, 17, 17, 17 }, N = { 17, 17, 25, 21, 19, 17, 17 }, O = { 14, 17, 17, 17, 17, 17, 14 }, P = { 30, 17, 17, 30, 16, 16, 16 },
	Q = { 14, 17, 17, 17, 21, 18, 13 }, R = { 30, 17, 17, 30, 20, 18, 17 }, S = { 15, 16, 16, 14, 1, 1, 30 }, T = { 31, 4, 4, 4, 4, 4, 4 },
	U = { 17, 17, 17, 17, 17, 17, 14 }, V = { 17, 17, 17, 17, 17, 10, 4 }, W = { 17, 17, 17, 21, 21, 21, 10 }, X = { 17, 17, 10, 4, 10, 17, 17 },
	Y = { 17, 17, 10, 4, 4, 4, 4 }, Z = { 31, 1, 2, 4, 8, 16, 31 },
	["0"] = { 14, 17, 19, 21, 25, 17, 14 }, ["1"] = { 4, 12, 4, 4, 4, 4, 14 }, ["2"] = { 14, 17, 1, 2, 4, 8, 31 }, ["3"] = { 31, 2, 4, 2, 1, 17, 14 },
	["4"] = { 2, 6, 10, 18, 31, 2, 2 }, ["5"] = { 31, 16, 30, 1, 1, 17, 14 }, ["6"] = { 6, 8, 16, 30, 17, 17, 14 }, ["7"] = { 31, 1, 2, 4, 8, 8, 8 },
	["8"] = { 14, 17, 17, 14, 17, 17, 14 }, ["9"] = { 14, 17, 17, 15, 1, 2, 12 }, ["!"] = { 4, 4, 4, 4, 4, 0, 4 },
}

-- Block letters that face -Z, at most `width` wide and `height` tall, with their middle on `cf`.
function U.letters(parent: Instance, cf: CFrame, text: string, width: number, height: number, color: Color3)
	local s = string.upper(text)
	local px = math.min(height / 7, width / math.max(1, #s * 6 - 1))
	local left = (#s * 6 - 1) * px / 2 -- seen from the front, +X is on the left
	for i = 1, #s do
		local glyph = FONT[string.sub(s, i, i)]
		local used: { [number]: boolean } = {}
		local function on(r: number, c: number): boolean
			return r <= 7 and bit32.btest(glyph[r], bit32.lshift(1, 4 - c)) and not used[r * 8 + c]
		end
		for r = 1, if glyph then 7 else 0 do
			for c = 0, 4 do
				if on(r, c) then
					local w, h = 1, 1
					while c + w <= 4 and on(r, c + w) do
						w += 1
					end
					if w == 1 then
						while on(r + h, c) do
							h += 1
						end
					end
					for a = r, r + h - 1 do
						for b = c, c + w - 1 do
							used[a * 8 + b] = true
						end
					end
					local x, y = left - ((i - 1) * 6 + c + w / 2) * px, (3.5 - (r - 1) - h / 2) * px
					U.part(parent, V(w * px, h * px, px * 1.2), cf * CFrame.new(x, y, 0), color, { Cell = false, CanCollide = false, CastShadow = false })
				end
			end
		end
	end
end

return U