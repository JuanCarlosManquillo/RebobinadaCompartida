-- Los niveles. Para crear uno nuevo: copia un bloque, cámbiale id, origin y path,
-- y dale un paisaje en LandscapeThemes.lua y un ambiente en Ambience.lua.
--
-- Cada paso de path es una plataforma:
--   gap      hueco a saltar desde la anterior (más de 10 casi no se puede)
--   height   altura respecto a la salida (subir más de 6 de golpe no se puede)
--   side     desvío lateral (la pista 2 va en espejo)
--   width, depth   tamaño; si faltan se usa platformSize
--   obstacle "Pendulum" (cruza el salto que llega a ella), "Spinner", "Laser",
--            "Geyser" o "Slider" (van encima)
--   behavior "Sink" (se hunde al pisarla) o "Crack" (se rompe al pisarla)

local Levels = {}

local TRACK_SEPARATION = 55

Levels.list = {
	{
		id = "Clock",
		name = "Valle del Reloj",
		rule = "Rebobinar hace retroceder péndulos y agujas en las dos pistas.",
		origin = Vector3.new(0, 20, 0),
		ambience = "Sunset",
		color = Color3.fromRGB(255, 196, 84),
		platformSize = 6,
		style = { neon = true },
		finish = { gap = 9, height = 0 },
		path = {
			{ gap = 6, height = 2 },
			{ gap = 7, height = 1 },
			{ gap = 8, height = -1 },
			{ gap = 8, height = -2, obstacle = "Pendulum" },
			{ gap = 9, height = 0 },
			{ gap = 9, height = 2, obstacle = "Spinner", width = 13, depth = 13 },
			{ gap = 9, height = 1 },
			{ gap = 9, height = -2, obstacle = "Laser" },
			{ gap = 9, height = -1 },
			{ gap = 10, height = -1, obstacle = "Pendulum" },
			{ gap = 9, height = 1 },
			{ gap = 9, height = 0, obstacle = "Spinner", width = 13, depth = 13 },
			{ gap = 10, height = -2 },
			{ gap = 9, height = -1 },
		},
	},
	{
		id = "Volcano",
		name = "Volcán Inquieto",
		rule = "La lava sube cada pocos segundos y rebobinar la hace bajar. ¡Las rocas agrietadas se hunden!",
		origin = Vector3.new(4000, 20, 0),
		ambience = "Ember",
		color = Color3.fromRGB(255, 110, 50),
		platformSize = 7,
		-- En reposo queda escondida bajo el lago; peak es respecto a la salida
		surge = { period = 11, rest = -84, peak = -2 },
		style = {
			material = Enum.Material.Basalt,
			color = Color3.fromRGB(172, 156, 164),
			behaviors = {
				Sink = { material = Enum.Material.CrackedLava, color = Color3.fromRGB(255, 130, 70) },
			},
		},
		finish = { gap = 8, height = 2 },
		path = {
			{ gap = 6, height = -1, side = 4, width = 8, depth = 8 },
			{ gap = 6, height = -4, side = -3 },
			{ gap = 7, height = -4, side = 4 },
			{ gap = 6, height = 0, side = -2, width = 10, depth = 10, obstacle = "Geyser" },
			{ gap = 7, height = 3, side = 5, behavior = "Sink" },
			{ gap = 7, height = 5, side = -1, behavior = "Sink" },
			{ gap = 8, height = 1, side = -7, width = 8, depth = 8 },
			{ gap = 7, height = -4, side = 0 },
			{ gap = 7, height = -4, side = 7 },
			{ gap = 6, height = 0, side = 2, width = 10, depth = 10, obstacle = "Geyser" },
			{ gap = 7, height = 3, side = -5, behavior = "Sink" },
			{ gap = 7, height = 6, side = 1, behavior = "Sink" },
			{ gap = 8, height = 3, side = 0, width = 8, depth = 8 },
		},
	},
	{
		id = "Ice",
		name = "Glaciar Roto",
		rule = "El hielo claro se rompe al pisarlo. Rebobinar lo repara en las dos pistas.",
		origin = Vector3.new(-4000, 20, 0),
		ambience = "Frost",
		color = Color3.fromRGB(130, 220, 255),
		platformSize = 6,
		style = {
			material = Enum.Material.Glacier,
			color = Color3.fromRGB(110, 160, 205),
			slippery = true,
			behaviors = {
				Crack = { material = Enum.Material.Ice, color = Color3.fromRGB(214, 240, 255) },
			},
		},
		finish = { gap = 8, height = -8 },
		path = {
			{ gap = 6, height = -1, width = 10 },
			{ gap = 7, height = -2, width = 5, depth = 12 },
			{ gap = 8, height = -2, width = 9, depth = 9, obstacle = "Slider" },
			{ gap = 7, height = -4, behavior = "Crack" },
			{ gap = 7, height = -3, side = 5, behavior = "Crack" },
			{ gap = 7, height = -4, side = -3, behavior = "Crack" },
			{ gap = 8, height = -6, width = 10, depth = 10, obstacle = "Slider" },
			{ gap = 8, height = -5, width = 4, depth = 14, obstacle = "Pendulum" },
			{ gap = 8, height = -7, side = 5, behavior = "Crack" },
			{ gap = 7, height = -8, side = -3, behavior = "Crack" },
			{ gap = 8, height = -6, width = 10, depth = 10, obstacle = "Slider" },
			{ gap = 9, height = -8, width = 5, depth = 5, behavior = "Crack" },
			{ gap = 9, height = -9, width = 5, depth = 5, behavior = "Crack" },
			{ gap = 8, height = -8, width = 10 },
		},
	},
}

-- Centro de la plaza del lobby
Levels.lobbyCenter = Vector3.new(28, 40, 3900)
Levels.lobbyOrigin = Vector3.new(0, 20, 4000)

function Levels.get(id)
	for _, level in Levels.list do
		if level.id == id then
			return level
		end
	end
	return nil
end

-- Posición y tamaño de cada plataforma. [0] es la salida y [#path + 1] la meta.
function Levels.layout(level, trackNumber)
	local base = level.origin + Vector3.new((trackNumber - 1) * TRACK_SEPARATION, 0, 0)
	local mirror = if trackNumber == 1 then 1 else -1
	local size = level.platformSize
	local layout = { [0] = { position = base, size = Vector3.new(8, 1, 8) } }

	local z = -4
	local function add(index, step, width, depth)
		z -= step.gap + depth / 2
		layout[index] = {
			position = base + Vector3.new((step.side or 0) * mirror, step.height, z),
			size = Vector3.new(width, 1, depth),
			obstacle = step.obstacle,
			behavior = step.behavior,
		}
		z -= depth / 2
	end

	for index, step in level.path do
		add(index, step, step.width or size, step.depth or size)
	end
	add(#level.path + 1, level.finish, 10, 10)
	return layout
end

return Levels
