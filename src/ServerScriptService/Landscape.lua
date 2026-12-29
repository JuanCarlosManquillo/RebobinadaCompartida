-- Genera los paisajes del lobby y de los niveles.
--
-- Al dar Play lo llama Decoration.server.lua. Para verlos SIN dar Play, pega esto en
-- la barra de comandos de Studio (Ver > Barra de comandos):
--   require(game.ServerScriptService.Landscape:Clone()).preview("Volcano")
-- Nombres: "Lobby", "Clock", "Volcano", "Ice". Sin nombre los genera todos.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerScriptService = game:GetService("ServerScriptService")
local ServerStorage = game:GetService("ServerStorage")

-- En modo edición Studio recuerda la primera versión que leyó de cada módulo;
-- con una copia lee siempre la actual
local function load(module)
	return require(if RunService:IsRunning() then module else module:Clone())
end

local Ambience = load(ReplicatedStorage.Ambience)
local Config = load(ReplicatedStorage.Config)
local Props = load(ServerScriptService.Props)
local TerrainArea = load(ServerScriptService.TerrainArea)
local themes = load(ServerScriptService.LandscapeThemes)

local FOLDER_NAME = "Landscapes"
local BUILD_ORDER = { "Lobby", "Clock", "Volcano", "Ice" }
local AMBIENCE_OF = { Lobby = "Day", Clock = "Sunset", Volcano = "Ember", Ice = "Frost" }

local noise = math.noise

local Landscape = {}

-- Reparte el trabajo entre frames para que el servidor no se congele
local function newYielder()
	local started = os.clock()
	return function()
		if os.clock() - started > 0.02 then
			task.wait()
			started = os.clock()
		end
	end
end

local function plantForest(area, folder, random, breathe)
	local forest = area.theme.forest
	local near, far = 0, 0
	for _ = 1, 14000 do
		if near >= forest.near and far >= forest.far then
			break
		end
		local x = TerrainArea.CENTER_X + random:NextNumber(-520, 520)
		local z = area.centerZ + random:NextNumber(-560, 560)
		local distance = area.distanceToTracks(x, z)
		local isFar = distance > 330
		local isFull = if isFar then far >= forest.far else near >= forest.near
		local height, flatness = area.sample(x, z)
		local grove = noise(x / 75, z / 75, area.seed + 40) -- agrupa los árboles en bosquecitos
		local isGoodSoil = height and height > TerrainArea.WATER_Y + 7 and height < 115 and flatness > 0.74
		-- Lejos de las pistas: en las rocas del lago un árbol llegaría a las plataformas
		if isGoodSoil and not isFull and distance > 110 and grove > 0 then
			local position = area.toWorld(x, height - 1, z)
			local size = random:NextNumber(22, 42)
			local tree = if forest.kind == "Dead"
				then Props.newDeadTree(position, size * 0.8, isFar, random)
				else Props.newPine(position, size, isFar, forest.kind == "SnowPine", random)
			tree.Parent = folder
			if isFar then
				far += 1
			else
				near += 1
			end
			breathe()
		end
	end
end

local function plantShoreCrystals(area, folder, random)
	local planted = 0
	for _ = 1, 4000 do
		if planted >= 12 then
			break
		end
		local x = TerrainArea.CENTER_X + random:NextNumber(-300, 300)
		local z = random:NextNumber(area.trackEndZ - 220, 60)
		local height = area.sample(x, z)
		if height and height > TerrainArea.WATER_Y - 3 and height < TerrainArea.WATER_Y + 8 then
			local color = area.theme.crystalColors[if x < TerrainArea.CENTER_X then 1 else 2]
			local position = area.toWorld(x, math.max(height, TerrainArea.WATER_Y) - 1, z)
			Props.newCrystalCluster(position, random:NextNumber(13, 24), color, random).Parent = folder
			planted += 1
		end
	end
end

local function newIslandTree(kind, position, leaves, random)
	if kind == "Round" then
		return Props.newRoundTree(position, random:NextNumber(13, 21), leaves, random)
	elseif kind == "Dead" then
		return Props.newDeadTree(position, random:NextNumber(10, 17), false, random)
	end
	return Props.newPine(position, random:NextNumber(13, 22), false, true, random)
end

-- Busca el borde de la isla que mira a las pistas y deja caer ahí la cascada
local function addIslandWaterfall(area, island, folder)
	local center = area.islandCenter(island)
	local towardTracks = if island.offset > 0 then -1 else 1
	local edgeX, edgeY = center.X, center.Y
	for step = 0, island.radius * 1.5, 2 do
		local x = center.X + towardTracks * step
		local top, _, reach = area.islandColumn(island, x, center.Z)
		if not top or reach > 0.93 then
			break
		end
		edgeX, edgeY = x, top
	end
	Props.addWaterfall(
		area.toWorld(edgeX + towardTracks * 3, edgeY, center.Z),
		TerrainArea.WATER_Y,
		area.theme.waterfallColor,
		area.theme.waterfallGlow == true,
		folder
	)
end

local function decorateIsland(area, island, folder, random)
	local center = area.islandCenter(island)
	local color = area.theme.crystalColors[if island.offset < 0 then 1 else 2]
	local leaves = color:Lerp(Color3.fromRGB(255, 190, 170), 0.35)
	local count = math.floor(island.radius / (if island.flatRadius then 3 else 7))
	for i = 1, count do
		local angle = i * 2.4 + random:NextNumber(-0.3, 0.3)
		local distance = island.radius * 0.62 * math.sqrt(i / count)
		if island.flatRadius then
			distance = island.flatRadius + random:NextNumber(4, 16) -- alrededor de la plaza
		end
		local x, z = center.X + math.cos(angle) * distance, center.Z + math.sin(angle) * distance
		local top, _, reach = area.islandColumn(island, x, z)
		if top and reach < 0.86 then
			local position = area.toWorld(x, top - 1, z)
			if i % 4 == 0 then
				Props.newCrystalCluster(position, random:NextNumber(8, 13), color, random).Parent = folder
			else
				newIslandTree(area.theme.islandTree, position, leaves, random).Parent = folder
			end
		end
	end
	if island.waterfall then
		addIslandWaterfall(area, island, folder)
	end
end

local function addAir(area, folder)
	local theme = area.theme
	local length = -area.trackEndZ + 60
	Props.addMotes(area.toWorld(TerrainArea.CENTER_X, 24, area.centerZ), Vector3.new(150, 60, length), theme.motes, folder)
	if theme.hero.crater then
		local x, z = TerrainArea.CENTER_X + theme.hero.x, area.centerZ + theme.hero.z
		Props.addSmokePlume(area.toWorld(x, area.sample(x, z) + 10, z), theme.hero.crater, folder)
	end
end

-- El Baseplate de la plantilla taparía los valles: se guarda en ServerStorage.
-- Su SpawnLocation queda invisible; el que se usa es el del lobby.
local function hideTemplateParts()
	local baseplate = workspace:FindFirstChild("Baseplate")
	if baseplate then
		baseplate.Parent = ServerStorage
	end
	local spawnLocation = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawnLocation then
		spawnLocation.Transparency = 1
		spawnLocation.CanCollide = false
		for _, child in spawnLocation:GetChildren() do
			if child:IsA("Decal") then
				child.Transparency = 1
			end
		end
	end
end

local function build(name, parent)
	local started = os.clock()
	local breathe = newYielder()
	local area = TerrainArea.new(themes[name])
	local random = Random.new(Config.LandscapeSeed + area.theme.seedShift)

	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent

	area.build(breathe)
	for _, island in area.theme.islands do
		decorateIsland(area, island, folder, random)
		breathe()
	end
	plantForest(area, folder, random, breathe)
	plantShoreCrystals(area, folder, random)
	addAir(area, folder)
	print(string.format("[Landscape] %s listo en %.1f s", name, os.clock() - started))
end

-- Borra TODO el Terrain del lugar, incluido lo esculpido a mano
function Landscape.clear()
	for _, name in { FOLDER_NAME, "Landscape" } do -- "Landscape" era la versión de un solo nivel
		local previous = workspace:FindFirstChild(name)
		if previous then
			previous:Destroy()
		end
	end
	workspace.Terrain:Clear()
end

function Landscape.isSaved(name)
	local folder = workspace:FindFirstChild(FOLDER_NAME)
	return folder ~= nil and folder:FindFirstChild(name) ~= nil
end

-- onReady(name) se llama cuando cada zona queda terminada
function Landscape.generate(names, onReady)
	Landscape.clear()
	hideTemplateParts()
	local parent = Instance.new("Folder")
	parent.Name = FOLDER_NAME
	parent.Parent = workspace
	for _, name in names do
		local ok, message = pcall(build, name, parent)
		if not ok then
			warn("[Landscape] " .. name .. " falló: " .. tostring(message))
		end
		if onReady then
			onReady(name) -- aunque falle el paisaje, el nivel se puede jugar
		end
	end
end

function Landscape.generateAll(onReady)
	Landscape.generate(BUILD_ORDER, onReady)
end

function Landscape.preview(name)
	Ambience.apply(AMBIENCE_OF[name] or "Day")
	Landscape.generate(if name then { name } else BUILD_ORDER)
end

return Landscape
