local Lighting = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

if Config.BackgroundMusicId ~= "" then
	local music = Instance.new("Sound")
	music.Name = "BackgroundMusic"
	music.SoundId = Config.BackgroundMusicId
	music.Volume = Config.BackgroundMusicVolume
	music.Looped = true
	music.Parent = SoundService
	music:Play()
end

Lighting.Ambient = Color3.fromRGB(40, 40, 60)
Lighting.OutdoorAmbient = Color3.fromRGB(80, 90, 120)
Lighting.Brightness = 2.5
Lighting.ClockTime = 19.5
Lighting.FogColor = Color3.fromRGB(20, 20, 40)
Lighting.FogEnd = 500

if not Lighting:FindFirstChildOfClass("Atmosphere") then
	local atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.3
	atmosphere.Color = Color3.fromRGB(150, 170, 255)
	atmosphere.Decay = Color3.fromRGB(100, 120, 200)
	atmosphere.Glare = 0.2
	atmosphere.Haze = 1
	atmosphere.Parent = Lighting
end

if not Lighting:FindFirstChildOfClass("BloomEffect") then
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.6
	bloom.Size = 24
	bloom.Threshold = 1.5
	bloom.Parent = Lighting
end

if not Lighting:FindFirstChildOfClass("ColorCorrectionEffect") then
	local colorCorrection = Instance.new("ColorCorrectionEffect")
	colorCorrection.Contrast = 0.1
	colorCorrection.Saturation = 0.15
	colorCorrection.Parent = Lighting
end

if not Lighting:FindFirstChildOfClass("SunRaysEffect") then
	local sunRays = Instance.new("SunRaysEffect")
	sunRays.Intensity = 0.15
	sunRays.Spread = 0.5
	sunRays.Parent = Lighting
end
