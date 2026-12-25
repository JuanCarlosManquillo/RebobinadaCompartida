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
local ringRadius = math.max(extent.X, extent.Z) / 2 + 450

print(string.format(
	"[Decoration] Centro de las pistas: (%.0f, %.0f, %.0f) — coloca los edificios reales a unos %.0f studs de distancia alrededor de ese punto.",
	center.X, center.Y, center.Z, ringRadius
))

local skyline = Instance.new("Folder")
skyline.Name = "Skyline"
skyline.Parent = workspace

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
