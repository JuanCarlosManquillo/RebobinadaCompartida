-- La racha de victorias que flota sobre cada personaje, visible para todos.
-- Scores.lua mantiene al día el atributo "Streak" de cada jugador.

local Players = game:GetService("Players")

-- La primera que alcance la racha, de mayor a menor
local TIERS = {
	{ streak = 10, color = Color3.fromRGB(255, 214, 80), size = 1.5 },
	{ streak = 5, color = Color3.fromRGB(214, 120, 255), size = 1.3 },
	{ streak = 3, color = Color3.fromRGB(255, 120, 50), size = 1.15 },
	{ streak = 1, color = Color3.new(1, 1, 1), size = 1 },
}

local function newTag(head)
	local tag = Instance.new("BillboardGui")
	tag.Name = "StreakTag"
	tag.StudsOffsetWorldSpace = Vector3.new(0, 3.4, 0) -- por encima del nombre
	tag.MaxDistance = 120
	tag.Adornee = head
	local label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.TextStrokeTransparency = 0.2
	label.Parent = tag
	tag.Parent = head
	return tag
end

local function updateTag(player)
	local head = player.Character and player.Character:FindFirstChild("Head")
	if not head then
		return
	end
	local tag = head:FindFirstChild("StreakTag") or newTag(head)
	local streak = player:GetAttribute("Streak") or 0
	tag.Enabled = streak > 0
	for _, tier in TIERS do
		if streak >= tier.streak then
			tag.Size = UDim2.fromScale(5 * tier.size, 1.4 * tier.size) -- en studs
			tag.Text.TextColor3 = tier.color
			tag.Text.Text = "🔥 " .. streak
			break
		end
	end
end

local function onPlayerAdded(player)
	player:GetAttributeChangedSignal("Streak"):Connect(function()
		updateTag(player)
	end)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("Head")
		updateTag(player)
	end)
	updateTag(player)
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end
