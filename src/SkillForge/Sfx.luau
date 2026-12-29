--[[
	Sfx - UI and game sounds for the player's own ears.

		Sfx.play("Buy")
		Sfx.play("EggShake", { Speed = 1.3, Volume = 0.5 })
		Sfx.mute(true)                                  -- for your own settings window

	The names and the asset ids are in Settings, group Sounds. The ids there at the start are free
	sounds by Roblox; put in your own and the game uses them right away. Call it from LocalScripts.
	In the editor and on the server it does nothing, so UIKit can be used anywhere.

	A button plays "Click". Give the button an attribute Sound with another name, or "" for none.
]]

local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local Settings = require(script.Parent.Settings)

local Sfx = {}

local ACTIVE = RunService:IsClient() and RunService:IsRunning()
local MAX_VOICES = 4 -- the same sound, on top of itself

type Voice = { Player: AudioPlayer, Started: number }
local voices: { [string]: { Voice } } = {}
local last: { [string]: number } = {}
local fader: AudioFader?
local folder: Folder?
local muted = false

local function wire(from: Instance, to: Instance)
	local w = Instance.new("Wire")
	w.SourceInstance, w.TargetInstance = from, to
	w.Parent = to
end

local function volume(): number
	return if muted or not Settings.get("Sounds", "On") then 0 else Settings.get("Sounds", "Volume")
end

local function addVoice(name: string): Voice
	local player = Instance.new("AudioPlayer")
	player.Name = name
	player.Asset = Settings.get("Sounds", name)
	player.Parent = folder
	wire(player, fader :: AudioFader)
	local voice = { Player = player, Started = 0 }
	table.insert(voices[name], voice)
	return voice
end

-- Makes the output and loads every sound, so the first click is heard at once.
local function start()
	if folder then
		return
	end
	local f = Instance.new("Folder")
	f.Name = "SkillForgeSfx"
	folder = f
	local output = Instance.new("AudioDeviceOutput")
	output.Parent = f
	local mix = Instance.new("AudioFader")
	mix.Volume = volume()
	mix.Parent = f
	fader = mix
	wire(mix, output)
	f.Parent = SoundService
	for _, sound in Settings.Sounds do
		voices[sound.Id] = {}
		if Settings.get("Sounds", sound.Id) ~= "" then
			addVoice(sound.Id)
		end
	end
	Settings.changed("Sounds", function()
		mix.Volume = volume()
		for name, list in voices do
			for _, voice in list do
				voice.Player.Asset = Settings.get("Sounds", name)
			end
		end
	end)
end

function Sfx.play(name: string, options: { Speed: number?, Volume: number? }?)
	if not ACTIVE then
		return
	end
	start()
	local list = voices[name]
	assert(list, `SkillForge Sfx: there is no sound "{name}" in Settings.Sounds`)
	local asset = Settings.get("Sounds", name)
	local now = os.clock()
	-- one press can ask for the same sound twice, and a window that opens closes the one before it
	if asset == "" or volume() == 0 or now - (last[name] or -1) < 0.03 or (name == "Close" and now - (last.Open or -1) < 0.1) then
		return
	end
	last[name] = now
	local pick: Voice?
	for _, voice in list do
		if not voice.Player.IsPlaying then
			pick = voice
			break
		end
	end
	if not pick and #list < MAX_VOICES then
		pick = addVoice(name)
	end
	if not pick then
		pick = list[1]
		for _, voice in list do
			if voice.Started < (pick :: Voice).Started then
				pick = voice
			end
		end
	end
	local voice = pick :: Voice
	local o = options or {}
	voice.Started = now
	voice.Player.PlaybackSpeed = o.Speed or 1
	-- the free sounds come at different levels; your own sounds play as loud as you made them
	local level = if asset == Settings.default("Sounds", name) then Settings.field("Sounds", name).Level else 1
	voice.Player.Volume = level * (o.Volume or 1)
	voice.Player.TimePosition = 0
	voice.Player:Play()
end

function Sfx.mute(on: boolean)
	muted = on
	if fader then
		fader.Volume = volume()
	end
end

if ACTIVE then
	task.spawn(start)
end

return Sfx
