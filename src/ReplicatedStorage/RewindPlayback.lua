-- Mueve un personaje hacia atrás por un recorrido y va dejando siluetas detrás.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local GhostModel = require(ReplicatedStorage.GhostModel)

local AFTERIMAGES = 9
local AFTERIMAGE_SECONDS = 0.7

local RewindPlayback = {}

local function leaveAfterimage(character, color)
	local image = GhostModel.copy(character, color, 0.55)
	if not image then
		return
	end
	image.Name = "Afterimage"
	local humanoid = image:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid:Destroy()
	end
	local fade = TweenInfo.new(AFTERIMAGE_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	for _, part in image:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = true
			TweenService:Create(part, fade, { Transparency = 1 }):Play()
		end
	end
	image.Parent = workspace
	Debris:AddItem(image, AFTERIMAGE_SECONDS)
end

function RewindPlayback.pointAt(path, progress)
	local position = 1 + math.clamp(progress, 0, 1) * (#path - 1)
	local index = math.min(math.floor(position), #path - 1)
	return path[index]:Lerp(path[index + 1], position - index)
end

function RewindPlayback.play(character, path, seconds, color)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end

	local startedAt = os.clock()
	local imagesMade = 0
	local connection
	connection = RunService.RenderStepped:Connect(function()
		local progress = math.min((os.clock() - startedAt) / seconds, 1)
		if not root.Parent then
			connection:Disconnect()
			return
		end
		root.CFrame = RewindPlayback.pointAt(path, TweenService:GetValue(progress, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut))
		if progress * AFTERIMAGES >= imagesMade then
			imagesMade += 1
			leaveAfterimage(character, color)
		end
		if progress >= 1 then
			connection:Disconnect()
		end
	end)
end

return RewindPlayback
