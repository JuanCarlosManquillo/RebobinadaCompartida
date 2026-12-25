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

local BILLBOARD_COLORS = {
	Color3.fromRGB(80, 180, 255),
	Color3.fromRGB(255, 90, 180),
	Color3.fromRGB(255, 220, 90),
	Color3.fromRGB(90, 255, 220),
	Color3.fromRGB(255, 140, 60),
}

local function addBillboards(building, face)
	local normal = FACE_NORMALS[face]
	local isSideFace = math.abs(normal.X) > 0.5
	local lateralVector = isSideFace and Vector3.new(0, 0, 1) or Vector3.new(1, 0, 0)
	local depthHalf = (isSideFace and building.Size.X or building.Size.Z) / 2
	local lateralSize = isSideFace and building.Size.Z or building.Size.X

	for _ = 1, math.random(1, 3) do
		local panel = Instance.new("Part")
		panel.Name = "Billboard"
		panel.Anchored = true
		panel.CanCollide = false
		panel.CanQuery = false
		panel.Material = Enum.Material.Neon
		panel.Color = BILLBOARD_COLORS[math.random(1, #BILLBOARD_COLORS)]

		local width = lateralSize * (0.25 + math.random() * 0.2)
		local height = building.Size.Y * (0.08 + math.random() * 0.08)
		panel.Size = isSideFace and Vector3.new(0.6, height, width) or Vector3.new(width, height, 0.6)

		local verticalOffset = (math.random() - 0.5) * building.Size.Y * 0.7
		local lateralOffset = (math.random() - 0.5) * lateralSize * 0.4
		local basePos = building.Position + normal * (depthHalf * 1.02)

		panel.Position = basePos + Vector3.new(0, verticalOffset, 0) + lateralVector * lateralOffset
		panel.Parent = workspace.Skyline
	end
end

local function addWindows(building, toCenter)
	local face = bestInwardFace(toCenter)
	local surfaceGui = Instance.new("SurfaceGui")
	surfaceGui.Face = face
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

	return face
end

local function addRooftop(building, parent)
	if math.random() < 0.65 then
		local cap = Instance.new("Part")
		cap.Name = "RoofCap"
		cap.Anchored = true
		cap.CanCollide = false
		cap.CanQuery = false
		cap.Material = Enum.Material.SmoothPlastic
		cap.Color = building.Color:Lerp(Color3.new(1, 1, 1), 0.18)
		local capHeight = math.random(15, 40)
		cap.Size = Vector3.new(building.Size.X * (0.45 + math.random() * 0.3), capHeight, building.Size.Z * (0.45 + math.random() * 0.3))
		cap.Position = building.Position + Vector3.new(0, building.Size.Y / 2 + capHeight / 2, 0)
		cap.Parent = parent
	end

	if math.random() < 0.3 then
		local spireHeight = math.random(15, 35)
		local spire = Instance.new("Part")
		spire.Name = "Antenna"
		spire.Anchored = true
		spire.CanCollide = false
		spire.CanQuery = false
		spire.Material = Enum.Material.Metal
		spire.Color = Color3.fromRGB(70, 70, 80)
		spire.Size = Vector3.new(2, spireHeight, 2)
		local topY = building.Position.Y + building.Size.Y / 2
		spire.Position = Vector3.new(building.Position.X, topY + spireHeight / 2, building.Position.Z)
		spire.Parent = parent

		local tipLight = Instance.new("Part")
		tipLight.Name = "WarningLight"
		tipLight.Shape = Enum.PartType.Ball
		tipLight.Anchored = true
		tipLight.CanCollide = false
		tipLight.CanQuery = false
		tipLight.Material = Enum.Material.Neon
		tipLight.Color = Color3.fromRGB(255, 60, 60)
		tipLight.Size = Vector3.new(3, 3, 3)
		tipLight.Position = spire.Position + Vector3.new(0, spireHeight / 2 + 1, 0)
		tipLight.Parent = parent
	end
end

local function createPortal(position, center, radius, color)
	local xAxis = (Vector3.new(center.X, 0, center.Z) - Vector3.new(position.X, 0, position.Z)).Unit
	local cf = CFrame.lookAt(position, position + xAxis) * CFrame.Angles(0, math.rad(90), 0)

	local disk = Instance.new("Part")
	disk.Name = "PortalCore"
	disk.Shape = Enum.PartType.Cylinder
	disk.Anchored = true
	disk.CanCollide = false
	disk.CanQuery = false
	disk.Material = Enum.Material.Neon
	disk.Color = color
	disk.Transparency = 0.35
	disk.Size = Vector3.new(6, radius * 2, radius * 2)
	disk.CFrame = cf
	disk.Parent = workspace.Skyline

	local rim = Instance.new("Part")
	rim.Name = "PortalRim"
	rim.Shape = Enum.PartType.Cylinder
	rim.Anchored = true
	rim.CanCollide = false
	rim.CanQuery = false
	rim.Material = Enum.Material.Neon
	rim.Color = color
	rim.Size = Vector3.new(3, radius * 2 + 10, radius * 2 + 10)
	rim.CFrame = cf * CFrame.new(-5, 0, 0)
	rim.Parent = workspace.Skyline
end

local center, extent = getTrackBounds()
local ringRadius = math.max(extent.X, extent.Z) / 2 + 450

local skyline = Instance.new("Folder")
skyline.Name = "Skyline"
skyline.Parent = workspace

local BUILDING_COUNT = 24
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
	local face = addWindows(building, toCenter)
	addBillboards(building, face)
	addRooftop(building, skyline)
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

createPortal(
	Vector3.new(center.X - ringRadius * 0.8, center.Y + 180, center.Z + ringRadius * 0.3),
	center,
	45,
	Color3.fromRGB(70, 180, 255)
)
createPortal(
	Vector3.new(center.X + ringRadius * 0.8, center.Y + 210, center.Z - ringRadius * 0.4),
	center,
	45,
	Color3.fromRGB(255, 90, 180)
)
