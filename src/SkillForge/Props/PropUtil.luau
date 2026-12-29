-- Shared helpers for the prop generators.
local U = {}

local V = Vector3.new

function U.shade(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end

function U.part(parent: Instance, size: Vector3, cf: CFrame, color: Color3, props: { [string]: any }?): any
	local class = (props and props.Class) or "Part"
	local p = Instance.new(class)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	p.Size = size
	p.CFrame = cf
	p.Color = color
	for k, v in props or {} do
		if k ~= "Class" then
			p[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- Upright cylinder.
function U.disc(parent: Instance, at: Vector3, radius: number, height: number, color: Color3, props: { [string]: any }?): any
	local p = U.part(parent, V(height, radius * 2, radius * 2), CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90)), color, props)
	p.Shape = Enum.PartType.Cylinder
	return p
end

function U.ball(parent: Instance, at: Vector3, d: number, color: Color3, props: { [string]: any }?): any
	local p = U.part(parent, V(d, d, d), CFrame.new(at), color, props)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Upright prism with 2 * k sides, made of k crossed blocks.
function U.prism(parent: Instance, cf: CFrame, radius: number, height: number, k: number, color: Color3, props: { [string]: any }?)
	local width = 2 * radius * math.tan(math.pi / (2 * k))
	for i = 0, k - 1 do
		U.part(parent, V(radius * 2, height, width), cf * CFrame.Angles(0, i * math.pi / k, 0), color, props)
	end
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

U.Ghost = { CanCollide = false, CanQuery = false, CanTouch = false }

return U