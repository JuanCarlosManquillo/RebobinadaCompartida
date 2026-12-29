-- Dibuja al rival fantasma (una copia de tu propio personaje).
-- Sus decisiones se toman en ServerScriptService/Ghost.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local CurrentLevel = require(ReplicatedStorage.CurrentLevel)
local GhostModel = require(ReplicatedStorage.GhostModel)
local RewindPlayback = require(ReplicatedStorage.RewindPlayback)
local GhostMoved = ReplicatedStorage.Remotes.GhostMoved
local RewindStarted = ReplicatedStorage.Remotes.RewindStarted

local player = Players.LocalPlayer

local COLOR = Color3.fromRGB(190, 150, 255)
local HOP_HEIGHT = 7

local ghost -- { model, root, rootHeight, idle, jump }
local motion -- { kind, from, to, seconds, startedAt }

local function loadAnimation(animator, animateScript, name)
	local folder = animateScript and animateScript:FindFirstChild(name)
	local animation = folder and folder:FindFirstChildOfClass("Animation")
	return if animation then animator:LoadAnimation(animation) else nil
end

local function createGhost()
	local character = player.Character
	local model = character and GhostModel.copy(character, COLOR, 0.45)
	local humanoid = model and model:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return nil
	end
	model.Name = "Ghost"
	humanoid.EvaluateStateMachine = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None

	local root = model.HumanoidRootPart
	root.Anchored = true

	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(120, 26)
	tag.StudsOffset = Vector3.new(0, 4, 0)
	tag.Adornee = root
	tag.Parent = root
	local text = Instance.new("TextLabel")
	text.BackgroundTransparency = 1
	text.Size = UDim2.fromScale(1, 1)
	text.Font = Enum.Font.GothamBold
	text.TextScaled = true
	text.TextColor3 = COLOR
	text.TextStrokeTransparency = 0.3
	text.Text = "FANTASMA"
	text.Parent = tag

	model.Parent = workspace

	-- Se usan las animaciones de tu avatar, sea R6 o R15
	local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator")
	animator.Parent = humanoid
	local animateScript = character:FindFirstChild("Animate")
	local isR6 = humanoid.RigType == Enum.HumanoidRigType.R6
	local created = {
		model = model,
		root = root,
		rootHeight = if isR6 then 3 else humanoid.HipHeight + root.Size.Y / 2,
		idle = loadAnimation(animator, animateScript, "idle"),
		jump = loadAnimation(animator, animateScript, "jump"),
	}
	if created.idle then
		created.idle.Looped = true
		created.idle:Play()
	end
	return created
end

local function removeGhost()
	if ghost then
		ghost.model:Destroy()
		ghost = nil
	end
	motion = nil
end

CurrentLevel.observe(function(level)
	if not level then
		removeGhost()
	end
end)

GhostMoved.OnClientEvent:Connect(function(kind, from, to, seconds)
	if kind == "Hide" then
		removeGhost()
		return
	end
	ghost = ghost or createGhost()
	motion = { kind = kind, from = from, to = to, seconds = seconds, startedAt = os.clock() }
	if ghost and kind ~= "Place" and ghost.jump then
		ghost.jump:Play(0.1)
	end
end)

RewindStarted.OnClientEvent:Connect(function(who, path)
	if who or not ghost then
		return
	end
	motion = nil
	local raised = {}
	for i, point in path do
		raised[i] = point + Vector3.new(0, ghost.rootHeight, 0)
	end
	RewindPlayback.play(ghost.model, raised, Config.RewindPlaySeconds, COLOR)
end)

local function footPosition(progress)
	local from, to = motion.from, motion.to
	if motion.kind == "Fall" then
		-- Sube un poco, avanza y cae
		local height = 4 * progress * (1 - progress) * HOP_HEIGHT
		return Vector3.new(
			from.X + (to.X - from.X) * progress,
			from.Y + (to.Y - from.Y) * progress ^ 2 + height,
			from.Z + (to.Z - from.Z) * progress
		)
	end
	return from:Lerp(to, progress) + Vector3.new(0, 4 * progress * (1 - progress) * HOP_HEIGHT, 0)
end

RunService.RenderStepped:Connect(function()
	if not (ghost and motion) then
		return
	end
	local progress = if motion.seconds > 0 then math.min((os.clock() - motion.startedAt) / motion.seconds, 1) else 1
	ghost.root.CFrame = CFrame.new(footPosition(progress) + Vector3.new(0, ghost.rootHeight, 0))
end)
