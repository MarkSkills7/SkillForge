-- Shop with a zigzag awning and block letters. The counter faces -Z. Shop is the window it opens:
-- "Items", "Upgrades", or "" for none.
local CollectionService = game:GetService("CollectionService")
local U = require(script.Parent.PropUtil)
local V = Vector3.new
local rgb = Color3.fromRGB
local G = {}
G.Attributes = { Main = rgb(60, 96, 255), Stripe = rgb(255, 255, 255), Wood = rgb(104, 58, 40), Title = "SHOP", Shop = "Items" }

function G.OnGenerate(params: any, out: Instance)
	local a, s = params.Attributes, params.Size
	local W, H, D, y0 = s.X, s.Y, s.Z, -s.Y / 2
	local dark = U.shade(a.Wood, 0.62)
	local function at(x: number, y: number, z: number): CFrame
		return CFrame.new(x * W, y0 + y * H, z * D)
	end
	U.stand(out, V(W, H * 0.05, D), at(0, 0, 0), dark)
	U.stand(out, V(W * 0.92, H * 0.54, 1), at(0, 0.05, 0.4), U.shade(a.Wood, 0.8))
	-- counter: three framed panels
	local counter = U.stand(out, V(W * 0.92, H * 0.2, 2), at(0, 0.05, -0.3), a.Wood, { Name = "Counter" })
	if a.Shop ~= "" then
		counter:SetAttribute("Shop", a.Shop)
		CollectionService:AddTag(counter, "SkillForgeShop")
	end
	U.stand(out, V(W * 0.98, H * 0.04, 3), at(0, 0.25, -0.3), U.shade(a.Wood, 1.35))
	for i = -1, 1 do
		U.part(out, V(W * 0.24, H * 0.14, 0.3), at(i * 0.3, 0.15, -0.3) * CFrame.new(0, 0, -1.05), a.Main, { Cell = H * 0.14 })
		U.part(out, V(W * 0.08, W * 0.08, 0.3), at(i * 0.3, 0.15, -0.3) * CFrame.new(0, 0, -1.25) * CFrame.Angles(0, 0, math.pi / 4), U.Gold, { Cell = false })
	end
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			U.stand(out, V(1.4, H * 0.6, 1.4), at(x * 0.45, 0, z * 0.4), dark)
		end
		U.part(out, V(1.7, H * 0.03, 1.7), at(x * 0.45, 0.4, -0.4), U.Gold, { Cell = false })
		-- goods on the counter
		U.stand(out, V(2, 2, 2), at(x * 0.24, 0.29, -0.3), if x == 1 then rgb(255, 84, 120) else rgb(96, 220, 90))
	end
	params:Pause()
	-- stepped awning, with teeth of two lengths along the front
	for i = 0, 3 do
		U.part(out, V(W * 1.08, H * 0.05, D * 0.32), at(0, 0.72 - i * 0.035, 0.32 - i * 0.29), if i % 2 == 0 then a.Main else a.Stripe)
	end
	local n = math.max(6, math.round(W / 2))
	for i = 1, n do
		local w = W * 1.08 / n
		local h = H * (if i % 2 == 0 then 0.1 else 0.06)
		U.part(out, V(w, h, 0.8), at(0, 0.6, -0.72) * CFrame.new(-W * 0.54 + (i - 0.5) * w, -h / 2 + H * 0.03, 0), if i % 2 == 0 then a.Main else a.Stripe, { CanCollide = false })
	end
	-- sign
	local sign = at(0, 0.87, -0.5)
	local len = math.min(1, (#a.Title * 6 + 2) * 0.03)
	U.part(out, V(W * len, H * 0.22, 0.8), sign * CFrame.new(0, 0, 0.7), dark)
	U.part(out, V(W * len + 0.8, H * 0.03, 1.1), sign * CFrame.new(0, H * 0.12, 0.7), U.Gold, { Cell = false })
	U.part(out, V(W * len + 0.8, H * 0.03, 1.1), sign * CFrame.new(0, -H * 0.12, 0.7), U.Gold, { Cell = false })
	for _, x in { -1, 1 } do
		U.part(out, V(0.9, H * 0.16, 0.9), sign * CFrame.new(x * W * len * 0.36, -H * 0.2, 0.7), dark, { Cell = false })
	end
	U.letters(out, sign, a.Title, W * (len - 0.05), H * 0.15, a.Stripe)
	U.light(U.part(out, V(W * 0.5, 0.4, 0.6), at(0, 0.58, 0.1), rgb(255, 224, 150), { Material = Enum.Material.Neon }), rgb(255, 214, 140), 18, 0.7)
end

return G