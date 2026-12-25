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

local FACE_NORMALS = {
	[Enum.NormalId.Front] = Vector3.new(0, 0, -1),
	[Enum.NormalId.Back] = Vector3.new(0, 0, 1),
	[Enum.NormalId.Right] = Vector3.new(1, 0, 0),
	[Enum.NormalId.Left] = Vector3.new(-1, 0, 0),
}

local function bestInwardFace(toCenter)
	local bestFace, bestDot = Enum.NormalId.Front, -math.huge
	for face, normal in pairs(FACE_NORMALS) do
		local dot = normal:Dot(toCenter)
		if dot > bestDot then
			bestDot = dot
			bestFace = face
		end
	end
	return bestFace
end

local function addWindows(building, toCenter)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = bestInwardFace(toCenter)
	surfaceGui.PixelsPerStud = 16
	surfaceGui.LightInfluence = 0
	surfaceGui.Parent = building

	local grid = Instance.new("UIGridLayout")
	grid.CellSize = UDim2.fromOffset(6, 6)
	grid.CellPadding = UDim2.fromOffset(5, 5)
	grid.SortOrder = Enum.SortOrder.LayoutOrder
	grid.Parent = surfaceGui

	local cols = math.clamp(math.floor(building.Size.X / 8), 2, 6)
	local rows = math.clamp(math.floor(building.Size.Y / 10), 4, 18)

	for _ = 1, rows * cols do
		local window = Instance.new("Frame")
		window.BorderSizePixel = 0
		if math.random() < 0.35 then
			window.BackgroundColor3 = Color3.fromRGB(255, 205, 130)
		else
			window.BackgroundColor3 = Color3.fromRGB(8, 8, 14)
		end
		window.Parent = surfaceGui
	end
end

local center, extent = getTrackBounds()
local ringRadius = math.max(extent.X, extent.Z) / 2 + 450

local skyline = Instance.new("Folder")
skyline.Name = "Skyline"
skyline.Parent = workspace

local BUILDING_COUNT = 26
for i = 1, BUILDING_COUNT do
	local angle = (i / BUILDING_COUNT) * math.pi * 2
	local distance = ringRadius + math.random(-60, 140)
	local height = math.random(60, 170)

	local building = Instance.new("Part")
	building.Name = "Building"
	building.Anchored = true
	building.CanCollide = false
	building.CanQuery = false
	building.Material = Enum.Material.SmoothPlastic
	building.Color = Color3.fromRGB(26, 26, 42):Lerp(Color3.fromRGB(46, 36, 72), math.random())
	building.Size = Vector3.new(math.random(26, 48), height, math.random(26, 48))

	local x = center.X + math.cos(angle) * distance
	local z = center.Z + math.sin(angle) * distance
	building.Position = Vector3.new(x, center.Y - 20 + height / 2, z)
	building.Parent = skyline

	local toCenter = (Vector3.new(center.X, 0, center.Z) - Vector3.new(x, 0, z)).Unit
	addWindows(building, toCenter)
end

local ISLAND_COUNT = 5
for _ = 1, ISLAND_COUNT do
	local angle = math.random() * math.pi * 2
	local distance = ringRadius * 0.55 + math.random(-30, 30)
	local height = center.Y + math.random(50, 170)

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
