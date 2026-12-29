--[[
	Shows the leaderboards that SkillForgeBoards sends: on every Board prop in the world and in
	the window behind the Tops button.
]]

local CollectionService = game:GetService("CollectionService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Kit = ReplicatedStorage:WaitForChild("SkillForge")
local Menu = require(Kit:WaitForChild("Menu"))
local Settings = require(Kit:WaitForChild("Settings"))
local UIKit = require(Kit:WaitForChild("UIKit"))
local tops = ReplicatedStorage:WaitForChild("SkillForgeTops", 1e8)
local me = Players.LocalPlayer :: Player

local function rowsOf(stat: string): { any }
	local ok, rows = pcall(HttpService.JSONDecode, HttpService, tops:GetAttribute(stat) or "[]")
	return if ok then rows else {}
end

local function format(stat: string, value: number): string
	return if stat == "Time" then UIKit.duration(value) elseif stat == "PerSecond" then `{UIKit.short(value)}/s` else UIKit.short(value)
end

local function headOf(userId: number): string
	return if Settings.get("Boards", "Heads") and userId > 0 then `rbxthumb://type=AvatarHeadShot&id={userId}&w=48&h=48` else ""
end

-- ───────── boards in the world ─────────

local function fill(screen: Instance)
	local stat = screen:GetAttribute("Stat")
	local gui = screen:FindFirstChildOfClass("SurfaceGui") :: any
	if not stat or not gui then
		return
	end
	local rows = rowsOf(stat)
	for i = 1, 10 do
		local row = rows[i]
		local name, value, head = gui:FindFirstChild(`Row{i}`), gui:FindFirstChild(`Value{i}`), gui:FindFirstChild(`Head{i}`)
		if name and value and head then
			name.Text = if row then row.Name else "-"
			value.Text = if row then format(stat, row.Value) else ""
			head.Image = if row then headOf(row.Id) else ""
		end
	end
end

local function eachBoard(fn: (Instance) -> ())
	for _, screen in CollectionService:GetTagged("SkillForgeBoard") do
		if screen:IsDescendantOf(workspace) then
			fn(screen)
		end
	end
end
CollectionService:GetInstanceAddedSignal("SkillForgeBoard"):Connect(function(screen)
	task.wait() -- its labels arrive together with it, but after the tag
	fill(screen)
end)

-- ───────── the window ─────────

local window, body = Menu.window({ Title = "Leaderboards", Icon = "Trophy", Color = "Gold", Size = UDim2.fromOffset(640, 560) })
local content = UIKit.new("Frame", { Name = "Content", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = body })
local current = "Money"
local list: Frame?

local function drawList()
	if list then
		list:Destroy()
	end
	local holder = UIKit.new("Frame", { Name = "Rows", BackgroundTransparency = 1, Position = UDim2.fromOffset(14, 74), Size = UDim2.new(1, -28, 1, -84), ZIndex = 2, Parent = content })
	list = holder
	UIKit.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder, Parent = holder })
	local rows = rowsOf(current)
	if #rows == 0 then
		UIKit.text({ Text = "Nobody is here yet", TextSize = 26, Size = UDim2.new(1, 0, 0, 80), ZIndex = 3, Parent = holder })
	end
	for i, row in rows do
		local color = if row.Id == me.UserId then "Green" elseif i == 1 then "Gold" elseif i == 2 then "Gray" elseif i == 3 then "Orange" else "Purple"
		local _, face = UIKit.slab({ Name = `Place{i}`, Color = color, Size = UDim2.new(1, 0, 0.1, -4), Radius = 10, Line = 3, Depth = 2, Shine = false, LayoutOrder = i, ZIndex = 2, Parent = holder })
		UIKit.text({ Text = tostring(i), TextSize = 21, Size = UDim2.new(0, 46, 1, 0), ZIndex = 3, Parent = face })
		UIKit.new("ImageLabel", { BackgroundTransparency = 1, Image = headOf(row.Id), Position = UDim2.fromOffset(48, 0), Size = UDim2.new(0, 34, 1, 0), ScaleType = Enum.ScaleType.Fit, ZIndex = 3, Parent = face })
		UIKit.text({ Text = row.Name, TextSize = 21, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(94, 0), Size = UDim2.new(1, -260, 1, 0), ZIndex = 3, Parent = face })
		UIKit.text({ Text = format(current, row.Value), TextSize = 21, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 0), Size = UDim2.new(0, 150, 1, 0), ZIndex = 3, Parent = face })
	end
end

local ICONS = { Money = "Coins", Time = "Clock", PerSecond = "Speed" }
local tabRow: Frame?
local function drawTabs()
	if tabRow then
		tabRow:Destroy()
	end
	local tabs = {}
	for _, t in Settings.Tops do
		if Settings.get("Boards", `{t.Id}Show`) then
			table.insert(tabs, { Id = t.Id, Text = Settings.get("Boards", `{t.Id}Title`), Icon = ICONS[t.Id] })
		end
	end
	if #tabs == 0 then
		return
	end
	local row, pick = UIKit.tabs({ Tabs = tabs, Color = "Orange", TextSize = 18, Position = UDim2.fromOffset(10, 12), Size = UDim2.new(1, -20, 0, 54), Parent = content, OnPick = function(id)
		current = id
		drawList()
	end })
	tabRow = row
	pick(if Settings.get("Boards", `{current}Show`) then current else tabs[1].Id)
end
drawTabs()

Menu.add({ Id = "Tops", OnClick = Menu.toggle(window) })

tops.AttributeChanged:Connect(function(stat)
	eachBoard(function(screen)
		if screen:GetAttribute("Stat") == stat then
			fill(screen)
		end
	end)
	if stat == current and window.Visible then
		drawList()
	end
end)
window:GetPropertyChangedSignal("Visible"):Connect(function()
	if window.Visible then
		drawList()
	end
end)
Settings.changed("Boards", function()
	drawTabs()
	eachBoard(function(screen)
		for _, t in Settings.Tops do
			local title = if t.Id == screen:GetAttribute("Stat") then screen:FindFirstChild("Title", true) else nil
			if title and not screen:GetAttribute("OwnTitle") then
				(title :: TextLabel).Text, (title :: TextLabel).TextColor3 = Settings.get("Boards", `{t.Id}Title`), Settings.get("Boards", `{t.Id}Color`)
			end
		end
		fill(screen)
	end)
end)
eachBoard(fill)
