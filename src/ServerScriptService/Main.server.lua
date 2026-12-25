local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage.Config)
local RequestRewind = ReplicatedStorage.Remotes.RequestRewind
local RoundResult = ReplicatedStorage.Remotes.RoundResult

local TRACK_LENGTH = Config.TrackLength
local HISTORY_SECONDS = Config.RewindHistorySeconds
local COOLDOWN_SECONDS = Config.RewindCooldown
local WARNING_SECONDS = Config.WarningSeconds
local RESPAWN_SECONDS = Config.PlatformRespawnSeconds

local PLATFORM_SIZE = Vector3.new(6, 1, 6)
local TRACK_SEPARATION = 55
local SPAWN_HEIGHT = 20

local function platformSpacing(index)
	return 12 + math.min(index - 1, 6)
end

local function platformHeightOffset(index)
	return math.sin(index * 1.3) * 2
end

local TRACK_THEMES = {
	[1] = Color3.fromRGB(70, 180, 255),
	[2] = Color3.fromRGB(255, 90, 180),
}

local tracks = {}
local playerState = {}

local function buildTrack(trackNumber)
	local folder = Instance.new("Folder")
	folder.Name = "Track" .. trackNumber
	folder.Parent = workspace

	local baseX = (trackNumber - 1) * TRACK_SEPARATION
	local accentColor = TRACK_THEMES[trackNumber]

	local spawnPad = Instance.new("Part")
	spawnPad.Name = "Spawn"
	spawnPad.Anchored = true
	spawnPad.Material = Enum.Material.Neon
	spawnPad.Size = Vector3.new(8, 1, 8)
	spawnPad.Position = Vector3.new(baseX, SPAWN_HEIGHT, 0)
	spawnPad.Color = accentColor
	spawnPad.Parent = folder

	local spawnLabel = Instance.new("BillboardGui")
	spawnLabel.Name = "Label"
	spawnLabel.Size = UDim2.fromOffset(110, 26)
	spawnLabel.StudsOffset = Vector3.new(0, 3, 0)
	spawnLabel.MaxDistance = 60
	spawnLabel.Adornee = spawnPad
	spawnLabel.Parent = spawnPad
	local spawnText = Instance.new("TextLabel")
	spawnText.BackgroundTransparency = 1
	spawnText.Size = UDim2.fromScale(1, 1)
	spawnText.Font = Enum.Font.GothamBold
	spawnText.TextScaled = true
	spawnText.TextColor3 = Color3.new(1, 1, 1)
	spawnText.TextStrokeTransparency = 0
	spawnText.Text = "PISTA " .. trackNumber
	spawnText.Parent = spawnLabel

	local currentZ = 0
	local platforms = {}
	for i = 1, TRACK_LENGTH do
		currentZ -= platformSpacing(i)
		local platform = Instance.new("Part")
		platform.Name = "Platform" .. i
		platform.Anchored = true
		platform.Material = Enum.Material.Neon
		platform.Size = PLATFORM_SIZE
		platform.Position = Vector3.new(baseX, SPAWN_HEIGHT + platformHeightOffset(i), currentZ)
		platform.Color = accentColor
		platform.Parent = folder
		platforms[i] = platform
	end

	currentZ -= platformSpacing(TRACK_LENGTH + 1)
	local finishPad = Instance.new("Part")
	finishPad.Name = "Finish"
	finishPad.Anchored = true
	finishPad.Material = Enum.Material.Neon
	finishPad.Size = Vector3.new(8, 1, 8)
	finishPad.Position = Vector3.new(baseX, SPAWN_HEIGHT, currentZ)
	finishPad.Color = Color3.fromRGB(80, 255, 140)
	finishPad.Parent = folder

	local finishLabel = Instance.new("BillboardGui")
	finishLabel.Name = "Label"
	finishLabel.Size = UDim2.fromOffset(110, 26)
	finishLabel.StudsOffset = Vector3.new(0, 3, 0)
	finishLabel.MaxDistance = 60
	finishLabel.Adornee = finishPad
	finishLabel.Parent = finishPad
	local finishText = Instance.new("TextLabel")
	finishText.BackgroundTransparency = 1
	finishText.Size = UDim2.fromScale(1, 1)
	finishText.Font = Enum.Font.GothamBold
	finishText.TextScaled = true
	finishText.TextColor3 = Color3.fromRGB(120, 255, 170)
	finishText.TextStrokeTransparency = 0
	finishText.Text = "META"
	finishText.Parent = finishLabel

	return {
		folder = folder,
		platforms = platforms,
		finishPad = finishPad,
		spawnCFrame = CFrame.new(spawnPad.Position + Vector3.new(0, 4, 0)),
	}
end

tracks[1] = buildTrack(1)
tracks[2] = buildTrack(2)

local roundActive = true
local wins = { 0, 0 }

local function isStandingOn(humanoidRootPart, platform)
	local relative = platform.CFrame:PointToObjectSpace(humanoidRootPart.Position)
	local halfSize = platform.Size / 2
	local withinFootprint = math.abs(relative.X) <= halfSize.X - 0.5 and math.abs(relative.Z) <= halfSize.Z - 0.5
	local nearTop = humanoidRootPart.Position.Y >= platform.Position.Y + halfSize.Y - 1
	return withinFootprint and nearTop
end

local function wireTrackTouches(trackNumber)
	local track = tracks[trackNumber]
	for index, platform in ipairs(track.platforms) do
		platform.Touched:Connect(function(hit)
			local character = hit:FindFirstAncestorOfClass("Model")
			local player = character and Players:GetPlayerFromCharacter(character)
			local state = player and playerState[player]
			if not state or index <= state.progress then
				return
			end
			local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
			if humanoidRootPart and isStandingOn(humanoidRootPart, platform) then
				state.progress = index
			end
		end)
	end
end

wireTrackTouches(1)
wireTrackTouches(2)

local function partnerOf(player)
	local state = playerState[player]
	if not state then
		return nil
	end
	for otherPlayer, otherState in pairs(playerState) do
		if otherPlayer ~= player and otherState.track ~= state.track then
			return otherPlayer
		end
	end
	return nil
end

local function assignTrack()
	local track1Taken, track2Taken = false, false
	for _, state in pairs(playerState) do
		if state.track == 1 then
			track1Taken = true
		end
		if state.track == 2 then
			track2Taken = true
		end
	end
	if not track1Taken then
		return 1
	end
	if not track2Taken then
		return 2
	end
	return 1
end

local function respawnPlayer(player)
	local state = playerState[player]
	local character = player.Character
	if not (state and character) then
		return
	end
	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		return
	end

	local track = tracks[state.track]
	local targetCFrame = track.spawnCFrame
	local platform = state.progress > 0 and track.platforms[state.progress]
	if platform then
		targetCFrame = CFrame.new(platform.Position + Vector3.new(0, 4, 0))
	end
	humanoidRootPart.CFrame = targetCFrame
	humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
end

local function destroyPlatformWithWarning(trackNumber, index)
	local platform = tracks[trackNumber].platforms[index]
	if not platform or not platform.CanCollide then
		return
	end

	local accentColor = TRACK_THEMES[trackNumber]

	task.spawn(function()
		local elapsed = 0
		local blinkInterval = 0.15
		while elapsed < WARNING_SECONDS do
			platform.Color = Color3.fromRGB(255, 60, 60)
			task.wait(blinkInterval / 2)
			platform.Color = accentColor
			task.wait(blinkInterval / 2)
			elapsed += blinkInterval
		end

		platform.CanCollide = false

		local destroySound = Instance.new("Sound")
		destroySound.SoundId = Config.DestroySoundId
		destroySound.Volume = 0.7
		destroySound.Parent = platform
		destroySound:Play()
		Debris:AddItem(destroySound, 3)

		local burst = Instance.new("ParticleEmitter")
		burst.Color = ColorSequence.new(Color3.fromRGB(255, 80, 80))
		burst.Size = NumberSequence.new(1.2, 0)
		burst.Lifetime = NumberRange.new(0.4, 0.7)
		burst.Rate = 0
		burst.Speed = NumberRange.new(8, 14)
		burst.SpreadAngle = Vector2.new(180, 180)
		burst.Parent = platform
		burst:Emit(40)
		Debris:AddItem(burst, 1)

		local shrink = TweenService:Create(
			platform,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In),
			{ Size = Vector3.new(0.1, 0.1, 0.1), Transparency = 1 }
		)
		shrink:Play()
		shrink.Completed:Wait()

		task.wait(RESPAWN_SECONDS)

		platform.CanCollide = true
		local regrow = TweenService:Create(
			platform,
			TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
			{ Size = PLATFORM_SIZE, Transparency = 0 }
		)
		regrow:Play()
	end)
end

local function recordHistory(player, state)
	local character = player.Character
	local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		return
	end

	local now = os.clock()
	table.insert(state.history, { time = now, cframe = humanoidRootPart.CFrame })
	while #state.history > 0 and now - state.history[1].time > HISTORY_SECONDS do
		table.remove(state.history, 1)
	end
end

local function onRewindRequested(player)
	local state = playerState[player]
	local character = player.Character
	if not (state and character) then
		return
	end

	local now = os.clock()
	if now < state.cooldownUntil then
		return
	end

	local sample = state.history[1]
	if not sample then
		return
	end

	local humanoidRootPart = character:FindFirstChild("HumanoidRootPart")
	if not humanoidRootPart then
		return
	end

	local rewindFromIndex = state.progress
	humanoidRootPart.CFrame = sample.cframe
	humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	state.cooldownUntil = now + COOLDOWN_SECONDS
	state.history = {}

	local rewindSound = Instance.new("Sound")
	rewindSound.SoundId = Config.RewindSoundId
	rewindSound.Volume = 0.6
	rewindSound.Parent = humanoidRootPart
	rewindSound:Play()
	Debris:AddItem(rewindSound, 3)

	local partner = partnerOf(player)
	if partner and rewindFromIndex > 0 then
		destroyPlatformWithWarning(playerState[partner].track, rewindFromIndex)
	end
end

RequestRewind.OnServerEvent:Connect(onRewindRequested)

local function resetRound()
	for trackNumber, track in ipairs(tracks) do
		local accentColor = TRACK_THEMES[trackNumber]
		for _, platform in ipairs(track.platforms) do
			platform.CanCollide = true
			platform.Size = PLATFORM_SIZE
			platform.Transparency = 0
			platform.Color = accentColor
		end
	end

	for player, state in pairs(playerState) do
		state.progress = 0
		state.cooldownUntil = 0
		state.history = {}

		local character = player.Character
		local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
		if humanoidRootPart then
			humanoidRootPart.CFrame = tracks[state.track].spawnCFrame
			humanoidRootPart.AssemblyLinearVelocity = Vector3.zero
		end
	end

	roundActive = true
end

local function wireFinishTouches(trackNumber)
	local finishPad = tracks[trackNumber].finishPad
	finishPad.Touched:Connect(function(hit)
		if not roundActive then
			return
		end
		local character = hit:FindFirstAncestorOfClass("Model")
		local player = character and Players:GetPlayerFromCharacter(character)
		if not (player and playerState[player]) then
			return
		end

		roundActive = false
		local winnerTrack = playerState[player].track
		wins[winnerTrack] += 1
		local matchWon = wins[winnerTrack] >= Config.WinsToWinMatch
		RoundResult:FireAllClients(player.Name, wins[1], wins[2], matchWon)
		if matchWon then
			wins[1] = 0
			wins[2] = 0
		end
		task.delay(4, resetRound)
	end)
end

wireFinishTouches(1)
wireFinishTouches(2)

Players.PlayerAdded:Connect(function(player)
	local trackNumber = assignTrack()
	playerState[player] = {
		track = trackNumber,
		progress = 0,
		history = {},
		cooldownUntil = 0,
	}

	player.CharacterAdded:Connect(function(character)
		local humanoidRootPart = character:WaitForChild("HumanoidRootPart")
		humanoidRootPart.CFrame = tracks[trackNumber].spawnCFrame
	end)
end)

Players.PlayerRemoving:Connect(function(player)
	playerState[player] = nil
end)

RunService.Heartbeat:Connect(function()
	for player, state in pairs(playerState) do
		recordHistory(player, state)

		local character = player.Character
		local humanoidRootPart = character and character:FindFirstChild("HumanoidRootPart")
		if humanoidRootPart and humanoidRootPart.Position.Y < SPAWN_HEIGHT - 15 then
			respawnPlayer(player)
		end
	end
end)
