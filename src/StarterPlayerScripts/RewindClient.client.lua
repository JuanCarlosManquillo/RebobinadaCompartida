local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local RequestRewind = ReplicatedStorage.Remotes.RequestRewind
local RoundResult = ReplicatedStorage.Remotes.RoundResult

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera
local cooldownUntil = 0

local function shakeCamera()
	local baseFov = camera.FieldOfView
	local tweenInfo = TweenInfo.new(0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.Out, 0, true)
	TweenService:Create(camera, tweenInfo, { FieldOfView = baseFov - 15 }):Play()
end

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "RewindGui"
screenGui.ResetOnSpawn = false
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
	local now = os.clock()
	if now < cooldownUntil then
		return
	end
	cooldownUntil = now + Config.RewindCooldown
	shakeCamera()
	RequestRewind:FireServer()
end

button.MouseButton1Click:Connect(requestRewind)

local introFrame = Instance.new("Frame")
introFrame.Size = UDim2.new(0, 520, 0, 110)
introFrame.AnchorPoint = Vector2.new(0.5, 0)
introFrame.Position = UDim2.new(0.5, 0, 0, 24)
introFrame.BackgroundColor3 = Color3.fromRGB(15, 15, 25)
introFrame.BackgroundTransparency = 0.25
introFrame.Parent = screenGui

local introCorner = Instance.new("UICorner")
introCorner.CornerRadius = UDim.new(0, 12)
introCorner.Parent = introFrame

local introText = Instance.new("TextLabel")
introText.BackgroundTransparency = 1
introText.Size = UDim2.fromScale(0.9, 0.9)
introText.Position = UDim2.fromScale(0.05, 0.05)
introText.Font = Enum.Font.GothamBold
introText.TextScaled = true
introText.TextColor3 = Color3.new(1, 1, 1)
introText.TextWrapped = true
introText.Text = "Llega a la META saltando entre plataformas.\nSi caes, pulsa R para rebobinar... pero le ROBAS una plataforma a tu compañero (vuelve en unos segundos)."
introText.Parent = introFrame

task.delay(8, function()
	TweenService:Create(introFrame, TweenInfo.new(0.6), { BackgroundTransparency = 1 }):Play()
	TweenService:Create(introText, TweenInfo.new(0.6), { TextTransparency = 1 }):Play()
	task.wait(0.6)
	introFrame:Destroy()
end)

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

RoundResult.OnClientEvent:Connect(function(winnerName, track1Wins, track2Wins, matchWon)
	track1Score.Text = "PISTA 1: " .. track1Wins
	track2Score.Text = "PISTA 2: " .. track2Wins

	local isLocalWinner = winnerName == player.Name
	if matchWon then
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

RunService.RenderStepped:Connect(function()
	local remaining = cooldownUntil - os.clock()
	if remaining > 0 then
		button.Text = string.format("REBOBINANDO... %.0fs", remaining)
		button.BackgroundColor3 = Color3.fromRGB(90, 90, 90)
	else
		button.Text = "REBOBINAR (R)"
		button.BackgroundColor3 = Color3.fromRGB(60, 140, 255)
	end
end)
