-- La plaza donde aparecen los jugadores y los portales que forman parejas.
-- Dos personas en un portal empiezan juntas; una sola, tras un rato, va contra el fantasma.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)
local Levels = require(ReplicatedStorage.Levels)
local Leaderboard = require(script.Parent.Leaderboard)

local PLAZA_RADIUS = 48
local PORTAL_DISTANCE = 34
local PORTAL_SPREAD = math.rad(42)
local PAD_RADIUS = 7
local FALL_DEPTH = 25
local STREAM_TIMEOUT = 5

local STONE = Color3.fromRGB(150, 142, 160)
local DARK_STONE = Color3.fromRGB(70, 64, 86)
local GOLD = Color3.fromRGB(255, 196, 84)
local WHITE = Color3.new(1, 1, 1)

local center = Levels.lobbyCenter
local arrival = CFrame.new(center + Vector3.new(0, 4, 24))

local Lobby = {}

local function newPart(parent, name, size, cframe, color, material, shape)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

local FLAT = CFrame.Angles(0, 0, math.pi / 2) -- cilindro acostado: la cara redonda hacia arriba

local function newDisc(parent, name, radius, height, position, color, material)
	local size = Vector3.new(height, radius * 2, radius * 2)
	return newPart(parent, name, size, CFrame.new(position) * FLAT, color, material, Enum.PartType.Cylinder)
end

local function newText(parent, text, position, size, color, font)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextScaled = true
	label.TextWrapped = true
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.4
	label.Text = text
	label.Parent = parent
	return label
end

local function buildPlaza(folder)
	newDisc(folder, "Plaza", PLAZA_RADIUS, 3, center - Vector3.new(0, 1.5, 0), STONE, Enum.Material.Slate)
	newDisc(folder, "Ring", 14, 0.2, center + Vector3.new(0, 0.05, 0), DARK_STONE, Enum.Material.Slate)

	-- El centro es la esfera de un reloj
	for hour = 1, 12 do
		local length = if hour % 3 == 0 then 3 else 1.6
		newPart(
			folder,
			"HourMark",
			Vector3.new(length, 0.2, 0.6),
			CFrame.new(center + Vector3.new(0, 0.12, 0))
				* CFrame.Angles(0, hour * math.pi / 6, 0)
				* CFrame.new(12.5 - length / 2, 0, 0),
			GOLD,
			Enum.Material.Neon
		)
	end

	for i = 1, 12 do
		local angle = (i + 0.5) * math.pi / 6
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * (PLAZA_RADIUS - 3)
		newPart(folder, "LampPost", Vector3.new(1, 8, 1), CFrame.new(center + offset + Vector3.new(0, 4, 0)), DARK_STONE, Enum.Material.Slate)
		local lamp = newPart(
			folder,
			"Lamp",
			Vector3.new(1.8, 1.8, 1.8),
			CFrame.new(center + offset + Vector3.new(0, 8.8, 0)),
			GOLD,
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		local light = Instance.new("PointLight")
		light.Color = GOLD
		light.Range = 22
		light.Brightness = 1.2
		light.Parent = lamp
	end

	local spawnLocation = Instance.new("SpawnLocation")
	spawnLocation.Name = "LobbySpawn"
	spawnLocation.Anchored = true
	spawnLocation.Neutral = true
	spawnLocation.Duration = 0
	spawnLocation.Transparency = 1
	spawnLocation.CanCollide = false
	spawnLocation.Size = Vector3.new(16, 1, 10)
	spawnLocation.CFrame = CFrame.new(center + Vector3.new(0, 0.5, 24))
	spawnLocation.Parent = folder
	-- El de la plantilla de Studio ya no se usa
	for _, child in workspace:GetChildren() do
		if child:IsA("SpawnLocation") then
			child.Enabled = false
		end
	end
end

local function buildSign(folder)
	local board = newPart(
		folder,
		"HowToPlay",
		Vector3.new(22, 11, 1),
		CFrame.lookAt(center + Vector3.new(-35, 7, -7), center + Vector3.new(0, 5, 24)),
		DARK_STONE,
		Enum.Material.Slate
	)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(1100, 550)
	surface.LightInfluence = 0
	surface.Parent = board
	newText(surface, "REBOBINADA COMPARTIDA", UDim2.fromScale(0.05, 0.05), UDim2.fromScale(0.9, 0.2), GOLD, Enum.Font.GothamBlack)
	newText(
		surface,
		"1. Entra a un portal con otra persona.\n2. Gana quien llegue primero a la META tres veces.\n3. Si caes, pulsa R: te salvas, pero le robas a tu rival la plataforma que tiene delante.",
		UDim2.fromScale(0.05, 0.3),
		UDim2.fromScale(0.9, 0.62),
		WHITE,
		Enum.Font.GothamMedium
	)
end

local function buildPortal(folder, level, index, count)
	local angle = (index - (count + 1) / 2) * PORTAL_SPREAD
	local facing = CFrame.new(center) * CFrame.Angles(0, -angle, 0)
	local gate = facing * CFrame.new(0, 0, -PORTAL_DISTANCE - 5)
	local padPosition = (facing * CFrame.new(0, 0.15, -PORTAL_DISTANCE + 4)).Position

	local model = Instance.new("Model")
	model.Name = "Portal" .. level.id
	model.Parent = folder

	for _, x in { -6.5, 6.5 } do
		newPart(model, "Pillar", Vector3.new(2.4, 15, 2.4), gate * CFrame.new(x, 7.5, 0), DARK_STONE, Enum.Material.Slate)
	end
	newPart(model, "Lintel", Vector3.new(17, 2.4, 3), gate * CFrame.new(0, 16, 0), DARK_STONE, Enum.Material.Slate)
	local veil = newPart(model, "Veil", Vector3.new(10.6, 14.6, 0.4), gate * CFrame.new(0, 7.4, 0), level.color, Enum.Material.Neon)
	veil.Transparency = 0.35
	veil.CanCollide = false
	local light = Instance.new("PointLight")
	light.Color = level.color
	light.Range = 30
	light.Brightness = 2
	light.Parent = veil
	newDisc(model, "Pad", PAD_RADIUS, 0.3, padPosition, level.color, Enum.Material.Neon).Transparency = 0.3

	local billboard = Instance.new("BillboardGui")
	billboard.Size = UDim2.fromScale(18, 8) -- en studs
	billboard.StudsOffsetWorldSpace = Vector3.new(0, 15, 0)
	billboard.MaxDistance = 220
	billboard.Adornee = veil
	billboard.Parent = veil
	newText(billboard, level.name, UDim2.fromScale(0, 0), UDim2.fromScale(1, 0.42), level.color, Enum.Font.GothamBlack)
	local status = newText(billboard, "", UDim2.fromScale(0, 0.46), UDim2.fromScale(1, 0.34), WHITE, Enum.Font.GothamBold)
	status.Name = "Status"

	return {
		level = level,
		status = status,
		position = padPosition,
		waiting = {}, -- en orden de llegada, máximo dos
		startsAt = nil,
	}
end

local function getRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function isOnPad(portal, player)
	local root = getRoot(player)
	if not root then
		return false
	end
	local offset = root.Position - portal.position
	return math.sqrt(offset.X ^ 2 + offset.Z ^ 2) <= PAD_RADIUS and math.abs(offset.Y) < 12
end

local function updatePortal(portal, isWaiting, isFree, startMatch)
	local waiting = portal.waiting
	local previousCount = #waiting
	for i = #waiting, 1, -1 do
		local player = waiting[i]
		if player.Parent ~= Players or not isWaiting(player) or not isOnPad(portal, player) then
			table.remove(waiting, i)
			player:SetAttribute("Waiting", nil)
		end
	end
	for _, player in Players:GetPlayers() do
		if #waiting < 2 and isWaiting(player) and not table.find(waiting, player) and isOnPad(portal, player) then
			table.insert(waiting, player)
			player:SetAttribute("Waiting", true) -- cambia la música
		end
	end

	local now = os.clock()
	if not workspace:GetAttribute("Ready" .. portal.level.id) then
		portal.startsAt = nil
		portal.status.Text = "Preparando el nivel..."
		return
	end
	if not isFree(portal.level) then
		portal.startsAt = nil
		portal.status.Text = "Partida en curso"
		return
	end
	if #waiting == 0 then
		portal.startsAt = nil
		portal.status.Text = "Entra al círculo  ·  0/2"
		return
	end

	if #waiting ~= previousCount or not portal.startsAt then
		local seconds = if #waiting == 2 then Config.PairCountdownSeconds else Config.SoloWaitSeconds
		portal.startsAt = now + seconds
	end
	local remaining = math.max(math.ceil(portal.startsAt - now), 0)
	if #waiting == 2 then
		portal.status.Text = "¡Empieza en " .. remaining .. "!"
	elseif Config.GhostEnabled then
		portal.status.Text = "1/2  ·  Contra el fantasma en " .. remaining
	else
		portal.status.Text = "1/2  ·  Esperando rival"
		return
	end

	if now >= portal.startsAt then
		portal.startsAt = nil
		portal.waiting = {}
		for _, player in waiting do
			player:SetAttribute("Waiting", nil)
		end
		startMatch(portal.level, waiting)
	end
end

-- options: isWaiting(player), isFree(level), startMatch(level, players)
function Lobby.start(options)
	local folder = Instance.new("Folder")
	folder.Name = "Lobby"
	folder.Parent = workspace
	buildPlaza(folder)
	buildSign(folder)
	Leaderboard.build(folder, CFrame.lookAt(center + Vector3.new(35, 8.5, -7), center + Vector3.new(0, 6, 24)))
	Leaderboard.start()

	local portals = {}
	for index, level in Levels.list do
		portals[index] = buildPortal(folder, level, index, #Levels.list)
	end

	task.spawn(function()
		while true do
			for _, portal in portals do
				updatePortal(portal, options.isWaiting, options.isFree, options.startMatch)
			end
			task.wait(0.2)
		end
	end)
end

function Lobby.place(player)
	local root = getRoot(player)
	if not root then
		return -- al reaparecer sale en el SpawnLocation de la plaza
	end
	root.Anchored = true
	pcall(player.RequestStreamAroundAsync, player, arrival.Position, STREAM_TIMEOUT)
	if root.Parent then
		root.CFrame = arrival
		root.AssemblyLinearVelocity = Vector3.zero
		root.Anchored = false
		root:SetNetworkOwner(player)
	end
end

-- Quien se cae de la plaza vuelve a ella
function Lobby.catchFallen(isInLobby)
	for _, player in Players:GetPlayers() do
		local root = getRoot(player)
		if root and not root.Anchored and root.Position.Y < center.Y - FALL_DEPTH and isInLobby(player) then
			root.CFrame = arrival
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end
end

return Lobby
