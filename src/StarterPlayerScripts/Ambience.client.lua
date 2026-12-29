-- Al cambiar de zona: pantalla en negro con el nombre del nivel, se cambia la luz y
-- se vuelve a mostrar cuando el personaje ya llegó.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Ambience = require(ReplicatedStorage.Ambience)
local CurrentLevel = require(ReplicatedStorage.CurrentLevel)
local Levels = require(ReplicatedStorage.Levels)

local LOBBY_AMBIENCE = "Day"
local ARRIVAL_DISTANCE = 700
local ARRIVAL_TIMEOUT = 7
local FADE = TweenInfo.new(0.6)

local player = Players.LocalPlayer

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "Transition"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 20
screenGui.Parent = player:WaitForChild("PlayerGui")

local curtain = Instance.new("Frame")
curtain.Name = "Curtain"
curtain.Size = UDim2.fromScale(1, 1)
curtain.BorderSizePixel = 0
curtain.BackgroundColor3 = Color3.fromRGB(10, 8, 20)
curtain.BackgroundTransparency = 1
curtain.Parent = screenGui

local function newText(name, position, size, font)
	local label = Instance.new("TextLabel")
	label.Name = name
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTransparency = 1
	label.Parent = curtain
	return label
end

local title = newText("Title", UDim2.fromScale(0.1, 0.36), UDim2.fromScale(0.8, 0.14), Enum.Font.GothamBlack)
local rule = newText("Rule", UDim2.fromScale(0.18, 0.53), UDim2.fromScale(0.64, 0.1), Enum.Font.GothamMedium)

local function setTransparency(value)
	curtain.BackgroundTransparency = value
	title.TextTransparency = value
	rule.TextTransparency = value
end

local function waitForArrival(position)
	local deadline = os.clock() + ARRIVAL_TIMEOUT
	while os.clock() < deadline do
		local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
		if root and (root.Position - position).Magnitude < ARRIVAL_DISTANCE then
			return
		end
		task.wait(0.1)
	end
end

local changeId = 0
local isFirst = true

CurrentLevel.observe(function(level)
	changeId += 1
	local id = changeId
	if isFirst and not level then
		isFirst = false
		Ambience.apply(LOBBY_AMBIENCE)
		return
	end
	isFirst = false

	title.Text = if level then level.name else ""
	title.TextColor3 = if level then level.color else Color3.new(1, 1, 1)
	rule.Text = if level then level.rule else ""
	setTransparency(0)
	Ambience.apply(if level then level.ambience else LOBBY_AMBIENCE)

	waitForArrival(if level then level.origin else Levels.lobbyCenter)
	task.wait(if level then 1.2 else 0.3)
	if changeId ~= id then
		return
	end
	TweenService:Create(curtain, FADE, { BackgroundTransparency = 1 }):Play()
	TweenService:Create(title, FADE, { TextTransparency = 1 }):Play()
	TweenService:Create(rule, FADE, { TextTransparency = 1 }):Play()
end)
