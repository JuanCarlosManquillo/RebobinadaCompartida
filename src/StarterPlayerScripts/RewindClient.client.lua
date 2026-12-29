local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local CurrentLevel = require(ReplicatedStorage.CurrentLevel)
local RequestRewind = ReplicatedStorage.Remotes.RequestRewind
local RoundResult = ReplicatedStorage.Remotes.RoundResult
local LeaveMatch = ReplicatedStorage.Remotes.LeaveMatch

local player = Players.LocalPlayer
local arena = nil -- carpeta del nivel en el que está; nil en el lobby
-- La recarga la lleva el servidor y llega como atributo
local function cooldownRemaining()
	return (player:GetAttribute("RewindReadyAt") or 0) - workspace:GetServerTimeNow()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RewindGui"
screenGui.ResetOnSpawn = false
screenGui.Enabled = false
screenGui.Parent = player:WaitForChild("PlayerGui")

local button = Instance.new("TextButton")
button.Name = "RewindButton"
button.AnchorPoint = Vector2.new(0.5, 1)
button.Size = UDim2.fromOffset(180, 56)
button.Position = UDim2.new(0.5, 0, 1, -40)
button.Font = Enum.Font.GothamBold
button.TextScaled = true
button.Text = "REBOBINAR (R)"
button.BackgroundColor3 = Color3.fromRGB(60, 140, 255)
button.TextColor3 = Color3.new(1, 1, 1)
button.Parent = screenGui

local function requestRewind()
	if arena and cooldownRemaining() <= 0 then
		RequestRewind:FireServer()
	end
end

button.MouseButton1Click:Connect(requestRewind)

local leaveButton = Instance.new("TextButton")
leaveButton.Name = "LeaveButton"
leaveButton.AnchorPoint = Vector2.new(1, 0)
leaveButton.Size = UDim2.fromOffset(130, 36)
leaveButton.Position = UDim2.new(1, -20, 0, 20)
leaveButton.Font = Enum.Font.GothamBold
leaveButton.TextSize = 16
leaveButton.Text = "Salir al lobby"
leaveButton.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
leaveButton.BackgroundTransparency = 0.25
leaveButton.TextColor3 = Color3.new(1, 1, 1)
leaveButton.Parent = screenGui
local leaveCorner = Instance.new("UICorner")
leaveCorner.CornerRadius = UDim.new(0, 10)
leaveCorner.Parent = leaveButton
leaveButton.MouseButton1Click:Connect(function()
	LeaveMatch:FireServer()
end)

local countdown = Instance.new("TextLabel")
countdown.Name = "Countdown"
countdown.AnchorPoint = Vector2.new(0.5, 0.5)
countdown.Size = UDim2.fromScale(0.4, 0.26)
countdown.Position = UDim2.fromScale(0.5, 0.38)
countdown.BackgroundTransparency = 1
countdown.Font = Enum.Font.GothamBlack
countdown.TextScaled = true
countdown.TextColor3 = Color3.new(1, 1, 1)
countdown.TextStrokeTransparency = 0
countdown.Text = ""
countdown.Parent = screenGui

UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed then
		return
	end
	if input.KeyCode == Enum.KeyCode.R then
		requestRewind()
	end
end)

local winnerBanner = Instance.new("TextLabel")
winnerBanner.AnchorPoint = Vector2.new(0.5, 0.5)
winnerBanner.Size = UDim2.fromOffset(600, 90)
winnerBanner.Position = UDim2.fromScale(0.5, 0.35)
winnerBanner.BackgroundTransparency = 1
winnerBanner.Font = Enum.Font.GothamBlack
winnerBanner.TextScaled = true
winnerBanner.TextTransparency = 1
winnerBanner.TextStrokeTransparency = 1
winnerBanner.Visible = false
winnerBanner.Parent = screenGui

local CONFETTI_COLORS = {
	Color3.fromRGB(255, 99, 150),
	Color3.fromRGB(100, 200, 255),
	Color3.fromRGB(255, 220, 100),
	Color3.fromRGB(140, 255, 150),
	Color3.fromRGB(200, 140, 255),
}

local function spawnConfetti()
	for _ = 1, 40 do
		local piece = Instance.new("Frame")
		piece.Size = UDim2.fromOffset(10, 16)
		piece.AnchorPoint = Vector2.new(0.5, 0)
		piece.Position = UDim2.new(math.random(), 0, -0.05, 0)
		piece.Rotation = math.random(0, 360)
		piece.BackgroundColor3 = CONFETTI_COLORS[math.random(1, #CONFETTI_COLORS)]
		piece.BorderSizePixel = 0
		piece.Parent = screenGui

		local fallTime = 1.4 + math.random() * 0.8
		local tween = TweenService:Create(
			piece,
			TweenInfo.new(fallTime, Enum.EasingStyle.Linear),
			{ Position = UDim2.new(piece.Position.X.Scale, 0, 1.05, 0), Rotation = piece.Rotation + math.random(180, 540) }
		)
		tween:Play()
		tween.Completed:Once(function()
			piece:Destroy()
		end)
	end
end

local victorySound = Instance.new("Sound")
victorySound.SoundId = Config.VictorySoundId
victorySound.Volume = 0.8
victorySound.Parent = screenGui

local scoreboard = Instance.new("Frame")
scoreboard.Size = UDim2.fromOffset(220, 56)
scoreboard.Position = UDim2.new(0, 20, 0, 20)
scoreboard.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
scoreboard.BackgroundTransparency = 0.25
scoreboard.Parent = screenGui

local scoreboardCorner = Instance.new("UICorner")
scoreboardCorner.CornerRadius = UDim.new(0, 10)
scoreboardCorner.Parent = scoreboard

local track1Score = Instance.new("TextLabel")
track1Score.Size = UDim2.new(0.5, 0, 1, 0)
track1Score.BackgroundTransparency = 1
track1Score.Font = Enum.Font.GothamBold
track1Score.TextScaled = true
track1Score.TextColor3 = Color3.fromRGB(70, 180, 255)
track1Score.Text = "PISTA 1: 0"
track1Score.Parent = scoreboard

local track2Score = Instance.new("TextLabel")
track2Score.Size = UDim2.new(0.5, 0, 1, 0)
track2Score.Position = UDim2.new(0.5, 0, 0, 0)
track2Score.BackgroundTransparency = 1
track2Score.Font = Enum.Font.GothamBold
track2Score.TextScaled = true
track2Score.TextColor3 = Color3.fromRGB(255, 90, 180)
track2Score.Text = "PISTA 2: 0"
track2Score.Parent = scoreboard

CurrentLevel.observe(function(_, newArena)
	arena = newArena
	screenGui.Enabled = arena ~= nil
	winnerBanner.TextTransparency = 1
	winnerBanner.TextStrokeTransparency = 1
end)

RoundResult.OnClientEvent:Connect(function(winnerName, matchWon, opponentLeft)
	local isLocalWinner = winnerName == player.Name
	if opponentLeft then
		winnerBanner.Text = "Tu rival se fue. ¡GANASTE!"
	elseif matchWon then
		winnerBanner.Text = isLocalWinner and "¡GANASTE LA PARTIDA!" or (winnerName .. " GANÓ LA PARTIDA")
	else
		winnerBanner.Text = isLocalWinner and "¡GANASTE LA RONDA!" or (winnerName .. " llegó primero")
	end
	winnerBanner.TextColor3 = isLocalWinner and Color3.fromRGB(120, 255, 170) or Color3.fromRGB(255, 200, 120)
	winnerBanner.Visible = true
	winnerBanner.TextTransparency = 0
	winnerBanner.TextStrokeTransparency = 0

	spawnConfetti()
	victorySound:Play()

	task.delay(3, function()
		local fade = TweenService:Create(winnerBanner, TweenInfo.new(0.6), { TextTransparency = 1, TextStrokeTransparency = 1 })
		fade:Play()
	end)
end)

local function updateCountdown()
	local startsAt = arena:GetAttribute("StartsAt")
	local remaining = startsAt and startsAt - workspace:GetServerTimeNow()
	if remaining and remaining > 0 then
		countdown.Text = tostring(math.ceil(remaining))
	elseif remaining and remaining > -0.8 then
		countdown.Text = "¡YA!"
	else
		countdown.Text = ""
	end
end

RunService.RenderStepped:Connect(function()
	if not arena then
		return
	end
	track1Score.Text = "PISTA 1: " .. (arena:GetAttribute("Wins1") or 0)
	track2Score.Text = "PISTA 2: " .. (arena:GetAttribute("Wins2") or 0)
	updateCountdown()

	local remaining = cooldownRemaining()
	if remaining > 0 then
		button.Text = string.format("RECARGANDO... %.0fs", math.ceil(remaining))
		button.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
	else
		button.Text = "REBOBINAR (R)"
		button.BackgroundColor3 = Color3.fromRGB(60, 140, 255)
	end
end)
