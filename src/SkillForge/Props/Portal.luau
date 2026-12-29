-- Stone gate with a glowing surface. Faces -Z.
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Stone = rgb(120, 104, 158), Glow = rgb(176, 84, 255), Gold = U.Gold }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	local cell = math.clamp(W / 14, 0.8, 1.6)
	local solid = { Cell = cell }
	for i = 0, 2 do
		U.stand(out, V(W * (1.04 - i * 0.08), H * 0.045, D * (2.4 - i * 0.5)), CFrame.new(0, y0 + i * H * 0.045, 0), U.shade(a.Stone, 0.62 + i * 0.12), solid)
	end
	local base = y0 + H * 0.135
	local rows = 6
	local h = H * 0.6 / rows
	for _, m in { -1, 1 } do
		params:Pause()
		for r = 0, rows - 1 do
			U.stand(out, V(W * (if r % 2 == 0 then 0.2 else 0.17), h, D * (if r % 2 == 0 then 1 else 0.86)), CFrame.new(m * W * 0.4, base + r * h, 0), U.shade(a.Stone, if r % 2 == 0 then 1.08 else 0.88), solid)
		end
		U.stand(out, V(W * 0.23, H * 0.03, D * 1.12), CFrame.new(m * W * 0.4, base + h * 2, 0), a.Gold, { Cell = false })
		U.stand(out, V(W * 0.23, H * 0.03, D * 1.12), CFrame.new(m * W * 0.4, base + h * 5, 0), a.Gold, { Cell = false })
		-- stepped shoulders of the arch
		U.stand(out, V(W * 0.22, H * 0.09, D), CFrame.new(m * W * 0.34, base + rows * h, 0), U.shade(a.Stone, 1.08), solid)
		U.stand(out, V(W * 0.22, H * 0.09, D), CFrame.new(m * W * 0.22, base + rows * h + H * 0.07, 0), U.shade(a.Stone, 0.94), solid)
		U.gem(out, CFrame.new(m * W * 0.42, base + H * 0.78, 0) * CFrame.Angles(0, math.pi / 4, 0), W * 0.09, H * 0.12, a.Glow)
	end
	U.stand(out, V(W * 0.4, H * 0.14, D * 1.1), CFrame.new(0, base + H * 0.67, 0), U.shade(a.Stone, 1.14), solid)
	U.gem(out, CFrame.new(0, base + H * 0.76, -D * 0.6), W * 0.12, H * 0.13, a.Glow)
	local face = U.stand(out, V(W * 0.64, H * 0.64, D * 0.16), CFrame.new(0, base, 0), a.Glow, { Material = Enum.Material.Neon, Transparency = 0.25, CanCollide = false })
	-- square rings getting smaller, like the inside of a pixel portal
	for i = 1, 3 do
		U.part(out, V(W * (0.6 - i * 0.14), H * (0.6 - i * 0.14), D * (0.16 + i * 0.05)), face.CFrame, U.shade(a.Glow, 1 + i * 0.25), { Material = Enum.Material.Neon, Transparency = 0.45, CanCollide = false })
	end
	U.sparks(out, V(W * 0.6, 1, D), CFrame.new(0, base, 0), a.Glow, 16)
	U.light(face, a.Glow, 30, 0.9)
end

return G