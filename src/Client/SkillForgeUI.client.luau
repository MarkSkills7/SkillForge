--[[
	Brings UI placed with the SkillForge plugin to life:
	  tag SkillForgeIcon    shows the icon named in the Icon attribute
	  tag SkillForgeButton  hover and press animation. The Opens attribute can name a window in
	                        the same ScreenGui to toggle; Closes = true hides the button's window.
	  tag SkillForgeScreen  a ScreenGui that shrinks to fit phones
]]

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Icons = require(Kit:WaitForChild("Icons"))
local UIKit = require(Kit:WaitForChild("UIKit"))

local playerGui = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui")

local function bind(tag: string, set: (any) -> ())
	local function add(inst: Instance)
		if inst:IsDescendantOf(playerGui) then
			set(inst)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	for _, inst in CollectionService:GetTagged(tag) do
		task.spawn(add, inst)
	end
end

UIKit.follow() -- change this UI too when the Look settings change

bind("SkillForgeScreen", UIKit.fitScreen)

bind("SkillForgeIcon", function(label)
	Icons.apply(label, label:GetAttribute("Icon") or label.Name)
end)

bind("SkillForgeButton", function(button)
	UIKit.pressable(button, button:WaitForChild("Face"), 6, function()
		if button:GetAttribute("Closes") then
			local window = button:FindFirstAncestorWhichIsA("GuiObject")
			if window then
				window.Visible = false
			end
		end
		local name = button:GetAttribute("Opens")
		local gui = name and button:FindFirstAncestorWhichIsA("LayerCollector")
		local window = gui and gui:FindFirstChild(name, true)
		if window and window:IsA("GuiObject") then
			window.Visible = not window.Visible
		end
	end)
end)