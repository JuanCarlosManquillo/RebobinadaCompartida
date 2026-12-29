-- Lo que se ve al rebobinar: estela, cinta VHS y el aviso de quién te robó.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local RewindPlayback = require(ReplicatedStorage.RewindPlayback)
local RewindStarted = ReplicatedStorage.Remotes.RewindStarted
local PlatformStolen = ReplicatedStorage.Remotes.PlatformStolen

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local baseFov = camera.FieldOfView

local BLUE = Color3.fromRGB(90, 200, 255)
local PINK = Color3.fromRGB(255, 110, 190)
local RED = Color3.fromRGB(255, 60, 80)
local WHITE = Color3.new(1, 1, 1)

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RewindEffects"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 5
screenGui.Parent = player:WaitForChild("PlayerGui")

---------------------------------------------------------------------------
-- Cinta VHS
---------------------------------------------------------------------------

local function newFrame(parent, size, position, color, transparency)
	local frame = Instance.new("Frame")
	frame.BorderSizePixel = 0
	frame.Size = size
	frame.Position = position
	frame.BackgroundColor3 = color
	frame.BackgroundTransparency = transparency
	frame.Parent = parent
	return frame
end

local function newLabel(parent, size, position, color, textSize)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = size
	label.Position = position
	label.Font = Enum.Font.Code
	label.TextColor3 = color
	label.TextScaled = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent
	local limit = Instance.new("UITextSizeConstraint")
	limit.MaxTextSize = textSize
	limit.Parent = label
	return label
end

local tape = newFrame(screenGui, UDim2.fromScale(1, 1), UDim2.new(), WHITE, 1)
tape.Name = "Tape"
tape.Visible = false

local SCANLINES = 70
for i = 0, SCANLINES - 1 do
	newFrame(tape, UDim2.new(1, 0, 0, 2), UDim2.fromScale(0, i / SCANLINES), Color3.new(0, 0, 0), 0.72)
end

local noiseBars = {}
for i = 1, 5 do
	noiseBars[i] = newFrame(tape, UDim2.fromScale(1, 0.01), UDim2.new(), WHITE, 0.6)
end

-- El texto se repite en rojo y cian desplazados para imitar la señal mal alineada
local tapeLabels = {}
for i, color in { RED, Color3.fromRGB(70, 255, 255), WHITE } do
	local shift = (i - 2) * 4 * (if i == 3 then 0 else 1)
	tapeLabels[i] = {
		title = newLabel(tape, UDim2.fromScale(0.5, 0.09), UDim2.new(0.06, shift, 0.14, 0), color, 64),
		counter = newLabel(tape, UDim2.fromScale(0.4, 0.06), UDim2.new(0.06, shift, 0.8, 0), color, 40),
	}
end

local tapeColor = Instance.new("ColorCorrectionEffect")
tapeColor.Name = "TapeColor"
tapeColor.Enabled = false
tapeColor.Saturation = -0.45
tapeColor.Contrast = 0.3
tapeColor.Parent = camera

local function playTape(seconds)
	local random = Random.new()
	local startedAt = os.clock()
	tape.Visible = true
	tapeColor.Enabled = true

	local halfway = TweenInfo.new(seconds / 2, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true)
	TweenService:Create(camera, halfway, { FieldOfView = baseFov + 22 }):Play()

	local connection
	connection = RunService.RenderStepped:Connect(function()
		local progress = (os.clock() - startedAt) / seconds
		if progress >= 1 then
			connection:Disconnect()
			tape.Visible = false
			tapeColor.Enabled = false
			camera.FieldOfView = baseFov
			return
		end
		for _, bar in noiseBars do
			bar.Position = UDim2.fromScale(random:NextNumber(-0.1, 0.1), random:NextNumber())
			bar.Size = UDim2.fromScale(1.1, random:NextNumber(0.002, 0.035))
			bar.BackgroundTransparency = random:NextNumber(0.55, 0.9)
		end
		tapeColor.Brightness = random:NextNumber(-0.04, 0.1)
		tapeColor.TintColor = if random:NextNumber() < 0.5
			then Color3.fromRGB(200, 225, 255)
			else Color3.fromRGB(255, 215, 235)
		local counter = string.format("-00:%05.2f", Config.RewindHistorySeconds * progress)
		for _, labels in tapeLabels do
			labels.title.Text = "◀◀ REBOBINANDO"
			labels.counter.Text = counter
		end
	end)
end

---------------------------------------------------------------------------
-- Aviso de robo
---------------------------------------------------------------------------

local banner = newFrame(screenGui, UDim2.fromScale(0.62, 0.1), UDim2.fromScale(-0.7, 0.2), RED, 0.1)
banner.Name = "StolenBanner"
banner.Rotation = -2
local bannerText = newLabel(banner, UDim2.fromScale(0.94, 0.76), UDim2.fromScale(0.03, 0.12), WHITE, 48)
bannerText.Font = Enum.Font.GothamBlack
bannerText.TextXAlignment = Enum.TextXAlignment.Center

local flash = newFrame(screenGui, UDim2.fromScale(1, 1), UDim2.new(), RED, 1)
flash.Name = "StolenFlash"

local bannerId = 0

local function showBanner(text, color)
	bannerId += 1
	local id = bannerId
	bannerText.Text = text
	banner.BackgroundColor3 = color
	banner.Position = UDim2.fromScale(-0.7, 0.2)
	TweenService:Create(
		banner,
		TweenInfo.new(0.3, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
		{ Position = UDim2.fromScale(0.19, 0.2) }
	):Play()
	task.delay(2, function()
		if bannerId == id then
			TweenService:Create(
				banner,
				TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Position = UDim2.fromScale(1.1, 0.2) }
			):Play()
		end
	end)
end

PlatformStolen.OnClientEvent:Connect(function(thiefName, victimName)
	if victimName == player.Name then
		showBanner("¡" .. thiefName .. " te robó la plataforma!", RED)
		flash.BackgroundTransparency = 0.55
		TweenService:Create(flash, TweenInfo.new(0.5), { BackgroundTransparency = 1 }):Play()
	elseif thiefName == player.Name then
		showBanner("¡Le robaste la plataforma a " .. victimName .. "!", Color3.fromRGB(40, 150, 110))
	end
end)

RewindStarted.OnClientEvent:Connect(function(who, path)
	if not who then
		return -- del fantasma se ocupa Ghost.client.lua
	end
	local character = who.Character
	if character then
		local color = if who:GetAttribute("Track") == 2 then PINK else BLUE
		RewindPlayback.play(character, path, Config.RewindPlaySeconds, color)
	end
	if who == player then
		playTape(Config.RewindPlaySeconds)
	end
end)
