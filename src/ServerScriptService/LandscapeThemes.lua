-- Qué forma y qué materiales tiene el paisaje de cada nivel (y del lobby).
-- TerrainArea.lua hace el terreno, Props.lua las piezas y Ambience.lua la luz.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Levels)

local Material = Enum.Material

local BLUE = Color3.fromRGB(90, 190, 255)
local PINK = Color3.fromRGB(255, 110, 190)

local function trackEnd(level)
	local layout = Levels.layout(level, 1)
	return layout[#level.path + 1].position.Z - level.origin.Z
end

-- Las funciones surface reciben: altura, planitud (1 = llano, 0 = pared),
-- patch y strata (ruido entre -0.5 y 0.5 para manchas y vetas)
local function valleySurface(snowY)
	return function(y, flatness, patch, strata)
		if y < -55 + 4 * patch then
			return if flatness > 0.75 then Material.Sand else Material.Slate
		end
		if y > snowY + 45 * patch and flatness > 0.44 then
			return Material.Snow
		end
		if flatness < 0.66 then
			if strata > 0.22 then
				return Material.Basalt
			end
			return if strata < -0.2 then Material.Slate else Material.Rock
		end
		if flatness < 0.77 then
			return if patch > 0.05 then Material.Ground else Material.Rock
		end
		return if patch > 0.12 then Material.LeafyGrass else Material.Grass
	end
end

local function ashSurface(y, flatness, patch, strata)
	if y > 210 + 60 * patch and flatness > 0.5 then
		return Material.Snow -- ceniza clara
	end
	if flatness < 0.7 then
		return if strata > 0.12 then Material.Slate else Material.Basalt
	end
	if patch > 0.2 then
		return Material.Rock
	end
	return if patch < -0.15 then Material.Basalt else Material.Ground
end

local function iceSurface(y, flatness, patch, strata)
	if flatness < 0.6 then
		if strata > 0.1 then
			return Material.Glacier
		end
		return if strata < -0.2 then Material.Slate else Material.Rock
	end
	if flatness < 0.76 then
		return if patch > 0 then Material.Glacier else Material.Snow
	end
	return if y < -50 and patch > 0.15 then Material.Ice else Material.Snow
end

-- offset: distancia lateral al centro; along: 0 = salida, 1 = meta
return {
	Lobby = {
		origin = Levels.lobbyOrigin,
		trackEndZ = -200,
		halfSize = 620,
		seedShift = 57,
		surface = valleySurface(120),
		hero = { x = 170, z = -560, height = 300, radius = 400 },
		seaStacks = 0,
		islandMaterials = { top = Material.Grass, soil = Material.Ground, rock = Material.Rock, vein = Material.Slate },
		islands = {
			-- La plaza va encima de la primera
			{ offset = 0, along = 0.5, y = 38, radius = 80, flatRadius = 52, depth = 0.85, waterfall = true },
			{ offset = -170, along = 0.1, y = 66, radius = 32, waterfall = true },
			{ offset = 180, along = 0.35, y = 78, radius = 36, waterfall = true },
			{ offset = -190, along = 1.05, y = 92, radius = 38, waterfall = true },
			{ offset = 130, along = 1.5, y = 58, radius = 30, waterfall = true },
		},
		forest = { kind = "Pine", near = 90, far = 90 },
		islandTree = "Round",
		crystalColors = { BLUE, PINK },
		waterfallColor = Color3.fromRGB(235, 245, 255),
		motes = { color = Color3.fromRGB(255, 230, 170), rate = 18, size = 0.35, rise = 0 },
	},

	Clock = {
		origin = Levels.get("Clock").origin,
		trackEndZ = trackEnd(Levels.get("Clock")),
		halfSize = 880,
		seedShift = 0,
		surface = valleySurface(135),
		hero = { x = 190, z = -610, height = 330, radius = 430 },
		seaStacks = 11,
		islandMaterials = { top = Material.Grass, soil = Material.Ground, rock = Material.Rock, vein = Material.Slate },
		islands = {
			{ offset = -150, along = 0.12, y = 26, radius = 36, waterfall = true },
			{ offset = 168, along = 0.24, y = 52, radius = 42, waterfall = true },
			{ offset = -205, along = 0.66, y = 84, radius = 50, waterfall = true },
			{ offset = 128, along = 0.66, y = 14, radius = 27 },
			{ offset = -138, along = 1.1, y = 34, radius = 29 },
			{ offset = 215, along = 1.08, y = 100, radius = 46, waterfall = true },
			{ offset = -34, along = 1.42, y = 62, radius = 38, waterfall = true },
		},
		forest = { kind = "Pine", near = 150, far = 170 },
		islandTree = "Round",
		crystalColors = { BLUE, PINK },
		waterfallColor = Color3.fromRGB(235, 245, 255),
		motes = { color = Color3.fromRGB(255, 214, 150), rate = 28, size = 0.35, rise = 0 },
	},

	Volcano = {
		origin = Levels.get("Volcano").origin,
		trackEndZ = trackEnd(Levels.get("Volcano")),
		halfSize = 720,
		seedShift = 23,
		surface = ashSurface,
		lake = Material.CrackedLava,
		hero = { x = 110, z = -470, height = 370, radius = 400, crater = 62, lava = Material.CrackedLava },
		seaStacks = 13,
		islandMaterials = { top = Material.Ground, soil = Material.Basalt, rock = Material.Basalt, vein = Material.Slate },
		islands = {
			{ offset = -145, along = 0.2, y = 40, radius = 34, waterfall = true },
			{ offset = 165, along = 0.35, y = 62, radius = 40, waterfall = true },
			{ offset = -190, along = 0.75, y = 88, radius = 42, waterfall = true },
			{ offset = 150, along = 0.95, y = 30, radius = 28 },
			{ offset = -120, along = 1.35, y = 56, radius = 32, waterfall = true },
		},
		forest = { kind = "Dead", near = 90, far = 50 },
		islandTree = "Dead",
		crystalColors = { Color3.fromRGB(255, 150, 50), Color3.fromRGB(255, 80, 60) },
		waterfallColor = Color3.fromRGB(255, 130, 40),
		waterfallGlow = true,
		motes = { color = Color3.fromRGB(255, 140, 50), rate = 55, size = 0.4, rise = 7 },
	},

	Ice = {
		origin = Levels.get("Ice").origin,
		trackEndZ = trackEnd(Levels.get("Ice")),
		halfSize = 720,
		seedShift = 41,
		surface = iceSurface,
		lake = Material.Ice,
		hero = { x = 180, z = -480, height = 350, radius = 390 },
		seaStacks = 15,
		islandMaterials = { top = Material.Snow, soil = Material.Glacier, rock = Material.Glacier, vein = Material.Ice },
		islands = {
			{ offset = -150, along = 0.15, y = 34, radius = 36, waterfall = true },
			{ offset = 160, along = 0.4, y = 58, radius = 40 },
			{ offset = -195, along = 0.68, y = 80, radius = 44, waterfall = true },
			{ offset = 140, along = 0.92, y = 26, radius = 28 },
			{ offset = -60, along = 1.45, y = 54, radius = 34, waterfall = true },
		},
		forest = { kind = "SnowPine", near = 120, far = 110 },
		islandTree = "SnowPine",
		crystalColors = { Color3.fromRGB(120, 225, 255), Color3.fromRGB(190, 160, 255) },
		waterfallColor = Color3.fromRGB(225, 244, 255),
		motes = { color = Color3.fromRGB(255, 255, 255), rate = 90, size = 0.45, rise = -6 },
	},
}
