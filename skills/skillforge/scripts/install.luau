-- Puts the SkillForge engine into the open place. Run it with execute_luau in the Edit data model.
local PARTS = "game" -- "game": pets, bag, shop, upgrades, leaderboards; "ui": only the UI kit; "kit": only the modules
local UPDATE = false -- true also replaces the scripts of an older SkillForge (settings and designs stay)
local URL = "https://raw.githubusercontent.com/MarkSkills7/SkillForge/main/skills/skillforge/assets/kit.json"

local HttpService = game:GetService("HttpService")
local ServerStorage = game:GetService("ServerStorage")

local was = HttpService.HttpEnabled
if not was then
	HttpService.HttpEnabled = true
end
local ok, text = pcall(HttpService.GetAsync, HttpService, URL)
if not was then
	HttpService.HttpEnabled = false
end
assert(ok, `Could not download the engine: {text}`)

local function make(node: any, parent: Instance)
	local item = Instance.new(node.class) :: any
	item.Name = node.name
	if node.source then
		item.Source = node.source
	end
	if node.off then
		item.Enabled = false
	end
	if node.context then
		item.RunContext = Enum.RunContext[node.context]
	end
	for _, child in node.children or {} do
		make(child, item)
	end
	item.Parent = parent
end

local old = ServerStorage:FindFirstChild("SkillForgeInstaller")
if old then
	old:Destroy()
end
local box = Instance.new("Folder")
box.Name = "SkillForgeInstaller"
box.Parent = ServerStorage
for _, node in HttpService:JSONDecode(text) do
	make(node, box)
end
local done, problem = pcall(function()
	(require(box:FindFirstChild("Installer")) :: any)[PARTS](UPDATE)
end)
box:Destroy()
assert(done, problem)

local kit = game.ReplicatedStorage.SkillForge
local config = kit:FindFirstChild("PetConfig")
return {
	-- PetConfig and ShopConfig belong to the developer, so an update does not touch them
	warning = if config and not string.find(config.Source, "SkillForgeDesign", 1, true) then "PetConfig is from SkillForge 1 and does not read SkillForgeDesign. Show the user its pets, move the ones they want to keep into the design module, then delete PetConfig and run this again." else nil,
	kit = #kit:GetChildren(),
	server = #game.ServerScriptService:GetChildren(),
	client = #game.StarterPlayer.StarterPlayerScripts:GetChildren(),
	settings = game.ReplicatedStorage:FindFirstChild("SkillForgeSettings") ~= nil,
}
