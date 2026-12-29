--[[
	Puts the kit and the game scripts into the open place. The plugin panel and the skill both use
	it. The copies to install are in the Install folder next to this module.

		Installer.kit()    -- ReplicatedStorage.SkillForge
		Installer.ui()     -- the kit, and the script that animates UI saved in StarterGui
		Installer.game()   -- all of it: pets, bag, shop, upgrades, leaderboards and settings

	Pass true to update what is there already. Files the developer edits always stay as they are.
]]

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")
local StarterGui = game:GetService("StarterGui")
local StarterPlayerScripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")

local Install = script.Parent:WaitForChild("Install")
local Settings = require(Install.SkillForge.Settings)
local UIKit = require(Install.SkillForge.UIKit)

local Installer = {}

local KEEP = { PetConfig = true, ShopConfig = true, IconAssets = true }

local function copyInto(from: Instance, to: Instance)
	for _, item in from:GetChildren() do
		local existing = to:FindFirstChild(item.Name)
		if not existing then
			item:Clone().Parent = to
		elseif item:IsA("LuaSourceContainer") and existing.ClassName == item.ClassName then
			if not KEEP[item.Name] and (existing :: any).Source ~= (item :: any).Source then
				(existing :: any).Source = (item :: any).Source
			end
		else
			copyInto(item, existing)
		end
	end
end

function Installer.kit(update: boolean?): Instance
	local kit = ReplicatedStorage:FindFirstChild("SkillForge")
	if not kit then
		kit = Install.SkillForge:Clone()
		kit.Parent = ReplicatedStorage
	elseif update or not kit:FindFirstChild("Sfx") then
		-- also when the kit is from a version before this one
		copyInto(Install.SkillForge, kit)
	end
	assert(kit and kit:FindFirstChild("PetForge"), "ReplicatedStorage already has something else named SkillForge")
	-- scripts in the Install folder are switched off, so they do not run in Edit mode
	kit.SkinClient.Enabled = true
	return kit
end

local function installScript(from: Instance, to: Instance, update: boolean?)
	local existing = to:FindFirstChild(from.Name)
	if not existing then
		local copy = from:Clone() :: any
		if copy:IsA("BaseScript") then
			copy.Enabled = true
		end
		copy.Parent = to
	elseif update then
		(existing :: any).Source = (from :: any).Source
	end
end

function Installer.ui(update: boolean?)
	Installer.kit(update)
	installScript(Install.Client.SkillForgeUI, StarterPlayerScripts, update)
end

function Installer.game(update: boolean?)
	-- scripts from an older version cannot work with the new kit
	local old = ServerScriptService:FindFirstChild("SkillForgePets") ~= nil and not ServerScriptService:FindFirstChild("SkillForgeApi")
	Installer.ui(update or old)
	Settings.install()
	for _, item in Install.Server:GetChildren() do
		installScript(item, ServerScriptService, update or old)
	end
	for _, item in Install.Client:GetChildren() do
		installScript(item, StarterPlayerScripts, update or old)
	end
end

-- UI that was saved in StarterGui takes the look of the game.
function Installer.restyleSaved()
	UIKit.restyle(StarterGui, UIKit.gameLook())
end

-- Props draw themselves again when an attribute changes.
function Installer.redrawBoards()
	for _, prop in workspace:GetDescendants() do
		if prop:IsA("ProceduralModel") and prop:GetAttribute("Stat") then
			prop:SetAttribute("Drawn", (prop:GetAttribute("Drawn") or 0) + 1)
		end
	end
end

return Installer
