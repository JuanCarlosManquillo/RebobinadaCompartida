-- Pone la música y el ambiente de la zona en la que estás, con cambio suave.
-- Qué suena en cada una se elige en ReplicatedStorage/Sounds.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local Sounds = require(ReplicatedStorage.Sounds)
local RewindStarted = ReplicatedStorage.Remotes.RewindStarted

local FADE = TweenInfo.new(1.2)
local SLOWED_SPEED = 0.35

local player = Players.LocalPlayer
local channels = { music = { sounds = {} }, ambient = { sounds = {} } }

-- Las que dejan de sonar quedan en pausa: al volver al lobby la música sigue donde iba
local function fade(sound, volume)
	if volume > 0 then
		sound.Playing = true
	end
	local tween = TweenService:Create(sound, FADE, { Volume = volume })
	tween:Play()
	if volume == 0 then
		tween.Completed:Once(function(state)
			if state == Enum.PlaybackState.Completed then
				sound.Playing = false
			end
		end)
	end
end

local function play(channel, choice)
	if channel.current == choice.id and channel.volume == choice.volume then
		return
	end
	local previous = channel.sounds[channel.current]
	if previous and channel.current ~= choice.id then
		fade(previous, 0)
	end

	local sound = channel.sounds[choice.id]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Zone"
		sound.SoundId = choice.id
		sound.Looped = true
		sound.Volume = 0
		sound.Parent = SoundService
		channel.sounds[choice.id] = sound
	end
	channel.current = choice.id
	channel.volume = choice.volume
	fade(sound, choice.volume)
end

local function update()
	local zone = player:GetAttribute("Level") or (if player:GetAttribute("Waiting") then "Waiting" else "Lobby")
	local choices = Sounds[zone] or Sounds.Lobby
	play(channels.music, choices.music)
	play(channels.ambient, choices.ambient)
end

player:GetAttributeChangedSignal("Level"):Connect(update)
player:GetAttributeChangedSignal("Waiting"):Connect(update)
update()

-- Al rebobinar, la música se frena como una cinta y vuelve
RewindStarted.OnClientEvent:Connect(function(who)
	local sound = channels.music.sounds[channels.music.current]
	if who == player and sound then
		local halfway = TweenInfo.new(Config.RewindPlaySeconds / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true)
		sound.PlaybackSpeed = 1
		TweenService:Create(sound, halfway, { PlaybackSpeed = SLOWED_SPEED }):Play()
	end
end)
