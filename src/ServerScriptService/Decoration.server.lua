local function getTrackBounds()
	local track1 = workspace:WaitForChild("Track1")
	local track2 = workspace:WaitForChild("Track2")

	local minPos, maxPos
	for _, folder in ipairs({ track1, track2 }) do
		for _, part in ipairs(folder:GetChildren()) do
			if part:IsA("BasePart") then
				local pos = part.Position
				if not minPos then
					minPos, maxPos = pos, pos
				else
					minPos = Vector3.new(math.min(minPos.X, pos.X), math.min(minPos.Y, pos.Y), math.min(minPos.Z, pos.Z))
					maxPos = Vector3.new(math.max(maxPos.X, pos.X), math.max(maxPos.Y, pos.Y), math.max(maxPos.Z, pos.Z))
				end
			end
		end
	end

	return (minPos + maxPos) / 2, maxPos - minPos
end

local center, extent = getTrackBounds()
local ringRadius = math.max(extent.X, extent.Z) / 2 + 220

local skyline = Instance.new("Folder")
skyline.Name = "Skyline"
skyline.Parent = workspace

local BUILDING_COUNT = 36
for i = 1, BUILDING_COUNT do
	local angle = (i / BUILDING_COUNT) * math.pi * 2
	local distance = ringRadius + math.random(-40, 80)
	local height = math.random(60, 220)

	local building = Instance.new("Part")
	building.Name = "Building"
	building.Anchored = true
	building.CanCollide = false
	building.CanQuery = false
	building.Material = Enum.Material.SmoothPlastic
	building.Color = Color3.fromRGB(10, 10, 22):Lerp(Color3.fromRGB(28, 18, 48), math.random())
	building.Size = Vector3.new(math.random(20, 45), height, math.random(20, 45))

	local x = center.X + math.cos(angle) * distance
	local z = center.Z + math.sin(angle) * distance
	building.Position = Vector3.new(x, center.Y - 20 + height / 2, z)
	building.Parent = skyline

	if math.random() < 0.4 then
		local glow = Instance.new("Part")
		glow.Name = "Window"
		glow.Anchored = true
		glow.CanCollide = false
		glow.CanQuery = false
		glow.Material = Enum.Material.Neon
		glow.Color = Color3.fromRGB(255, 200, 120)
		glow.Size = Vector3.new(building.Size.X + 0.2, 2, building.Size.Z + 0.2)
		glow.Position = building.Position + Vector3.new(0, math.random(-10, 10), 0)
		glow.Parent = skyline
	end
end

local ISLAND_COUNT = 6
for i = 1, ISLAND_COUNT do
	local angle = math.random() * math.pi * 2
	local distance = ringRadius * 0.6 + math.random(-30, 30)
	local height = center.Y + math.random(40, 160)

	local island = Instance.new("Part")
	island.Name = "FloatingIsland"
	island.Anchored = true
	island.CanCollide = false
	island.CanQuery = false
	island.Material = Enum.Material.Slate
	island.Color = Color3.fromRGB(45, 40, 60)
	island.Size = Vector3.new(math.random(16, 32), math.random(6, 10), math.random(16, 32))
	island.Position = Vector3.new(
		center.X + math.cos(angle) * distance,
		height,
		center.Z + math.sin(angle) * distance
	)
	island.Parent = skyline

	local underGlow = Instance.new("Part")
	underGlow.Name = "IslandGlow"
	underGlow.Anchored = true
	underGlow.CanCollide = false
	underGlow.CanQuery = false
	underGlow.Material = Enum.Material.Neon
	underGlow.Color = Color3.fromRGB(120, 180, 255)
	underGlow.Size = Vector3.new(island.Size.X * 0.6, 1, island.Size.Z * 0.6)
	underGlow.Position = island.Position - Vector3.new(0, island.Size.Y / 2 + 0.5, 0)
	underGlow.Parent = skyline
end
