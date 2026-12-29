-- Luz, cielo y colores de terreno de cada ambiente. Lo aplica cada cliente por su
-- cuenta (Ambience.client.lua), así cada jugador ve el del nivel en el que está.

local Lighting = game:GetService("Lighting")

local Material = Enum.Material

local Ambience = {}

local GREEN_TERRAIN = {
	[Material.Grass] = Color3.fromRGB(112, 152, 84),
	[Material.LeafyGrass] = Color3.fromRGB(86, 130, 84),
	[Material.Ground] = Color3.fromRGB(148, 118, 92),
	[Material.Rock] = Color3.fromRGB(146, 132, 146),
	[Material.Slate] = Color3.fromRGB(118, 110, 134),
	[Material.Basalt] = Color3.fromRGB(90, 82, 106),
	[Material.Sand] = Color3.fromRGB(226, 194, 160),
	[Material.Snow] = Color3.fromRGB(240, 238, 250),
}

-- skyBody dice hacia dónde queda el sol o la luna: la abertura de la cordillera.
-- Con direction.X negativo, clockTime tiene que ser de la tarde (más de 12).
local PRESETS = {
	Sunset = {
		skyBody = { clockTime = 17.2, direction = Vector3.new(-0.5, 0.13, -0.86) },
		lighting = {
			Brightness = 3,
			Ambient = Color3.fromRGB(92, 78, 110),
			OutdoorAmbient = Color3.fromRGB(128, 108, 148),
			ColorShift_Top = Color3.fromRGB(255, 160, 100),
			ColorShift_Bottom = Color3.fromRGB(60, 50, 110),
			ExposureCompensation = 0.1,
		},
		atmosphere = {
			Density = 0.31,
			Offset = 0.1,
			Color = Color3.fromRGB(236, 176, 176),
			Decay = Color3.fromRGB(116, 90, 160),
			Glare = 0.45,
			Haze = 1.7,
		},
		color = { Contrast = 0.1, Saturation = 0.18, TintColor = Color3.fromRGB(255, 242, 234) },
		clouds = { Cover = 0.58, Density = 0.45, Color = Color3.fromRGB(255, 196, 186) },
		water = Color3.fromRGB(46, 74, 128),
		terrain = GREEN_TERRAIN,
	},
	Day = {
		skyBody = { clockTime = 14.6, direction = Vector3.new(-0.45, 0.55, -0.7) },
		lighting = {
			Brightness = 3,
			Ambient = Color3.fromRGB(104, 112, 132),
			OutdoorAmbient = Color3.fromRGB(138, 148, 170),
			ColorShift_Top = Color3.fromRGB(255, 226, 180),
			ColorShift_Bottom = Color3.fromRGB(70, 90, 130),
			ExposureCompensation = 0,
		},
		atmosphere = {
			Density = 0.29,
			Offset = 0.15,
			Color = Color3.fromRGB(202, 224, 246),
			Decay = Color3.fromRGB(116, 144, 190),
			Glare = 0.2,
			Haze = 1.4,
		},
		color = { Contrast = 0.08, Saturation = 0.2, TintColor = Color3.fromRGB(255, 252, 244) },
		clouds = { Cover = 0.55, Density = 0.5, Color = Color3.fromRGB(255, 255, 255) },
		water = Color3.fromRGB(36, 110, 150),
		terrain = GREEN_TERRAIN,
	},
	Night = {
		skyBody = { clockTime = 21, direction = Vector3.new(-0.45, 0.4, -0.8), isMoon = true },
		lighting = {
			Brightness = 2.4,
			Ambient = Color3.fromRGB(84, 92, 140),
			OutdoorAmbient = Color3.fromRGB(104, 116, 176),
			ColorShift_Top = Color3.fromRGB(90, 130, 220),
			ColorShift_Bottom = Color3.fromRGB(40, 40, 90),
			ExposureCompensation = 0.45,
		},
		atmosphere = {
			Density = 0.28,
			Offset = 0.1,
			Color = Color3.fromRGB(120, 140, 220),
			Decay = Color3.fromRGB(60, 62, 130),
			Glare = 0.2,
			Haze = 1.3,
		},
		color = { Contrast = 0.12, Saturation = 0.15, TintColor = Color3.fromRGB(236, 240, 255) },
		clouds = { Cover = 0.45, Density = 0.35, Color = Color3.fromRGB(120, 130, 190) },
		water = Color3.fromRGB(28, 48, 110),
		terrain = GREEN_TERRAIN,
	},
	Ember = {
		skyBody = { clockTime = 17.6, direction = Vector3.new(-0.5, 0.1, -0.86) },
		lighting = {
			Brightness = 2.4,
			Ambient = Color3.fromRGB(150, 104, 98),
			OutdoorAmbient = Color3.fromRGB(182, 124, 112),
			ColorShift_Top = Color3.fromRGB(255, 110, 60),
			ColorShift_Bottom = Color3.fromRGB(255, 90, 30),
			ExposureCompensation = 0.15,
		},
		atmosphere = {
			Density = 0.36,
			Offset = 0.05,
			Color = Color3.fromRGB(190, 96, 74),
			Decay = Color3.fromRGB(80, 34, 44),
			Glare = 0.5,
			Haze = 2.2,
		},
		color = { Contrast = 0.16, Saturation = 0.15, TintColor = Color3.fromRGB(255, 232, 220) },
		clouds = { Cover = 0.78, Density = 0.7, Color = Color3.fromRGB(120, 66, 62) },
		water = Color3.fromRGB(120, 40, 20),
		terrain = {
			[Material.CrackedLava] = Color3.fromRGB(255, 92, 24),
			[Material.Ground] = Color3.fromRGB(158, 128, 120),
			[Material.Rock] = Color3.fromRGB(176, 146, 140),
			[Material.Slate] = Color3.fromRGB(138, 114, 122),
			[Material.Basalt] = Color3.fromRGB(104, 88, 102),
			[Material.Sand] = Color3.fromRGB(78, 66, 70),
			[Material.Snow] = Color3.fromRGB(196, 176, 172), -- ceniza
			[Material.Grass] = Color3.fromRGB(104, 90, 78),
			[Material.LeafyGrass] = Color3.fromRGB(92, 78, 74),
		},
	},
	Frost = {
		skyBody = { clockTime = 16.6, direction = Vector3.new(-0.5, 0.2, -0.84) },
		lighting = {
			Brightness = 2.8,
			Ambient = Color3.fromRGB(104, 118, 160),
			OutdoorAmbient = Color3.fromRGB(132, 150, 196),
			ColorShift_Top = Color3.fromRGB(255, 206, 214),
			ColorShift_Bottom = Color3.fromRGB(90, 130, 200),
			ExposureCompensation = 0,
		},
		atmosphere = {
			Density = 0.33,
			Offset = 0.1,
			Color = Color3.fromRGB(206, 214, 246),
			Decay = Color3.fromRGB(126, 140, 206),
			Glare = 0.35,
			Haze = 1.9,
		},
		color = { Contrast = 0.08, Saturation = 0.12, TintColor = Color3.fromRGB(240, 247, 255) },
		clouds = { Cover = 0.5, Density = 0.4, Color = Color3.fromRGB(246, 226, 244) },
		water = Color3.fromRGB(60, 120, 170),
		terrain = {
			[Material.Snow] = Color3.fromRGB(236, 242, 254),
			[Material.Glacier] = Color3.fromRGB(150, 198, 232),
			[Material.Ice] = Color3.fromRGB(150, 206, 236),
			[Material.Rock] = Color3.fromRGB(120, 130, 158),
			[Material.Slate] = Color3.fromRGB(98, 110, 142),
			[Material.Basalt] = Color3.fromRGB(80, 90, 122),
			[Material.Ground] = Color3.fromRGB(170, 184, 212),
			[Material.Sand] = Color3.fromRGB(214, 224, 242),
			[Material.Grass] = Color3.fromRGB(214, 226, 240),
			[Material.LeafyGrass] = Color3.fromRGB(196, 212, 232),
		},
	},
}

-- Reutiliza el efecto que ya traiga el lugar: las plantillas de Studio vienen con
-- Atmosphere, Bloom y SunRays propios, y crear otro no cambia nada.
local function setEffect(parent, className, properties)
	local effect = parent:FindFirstChildOfClass(className) or Instance.new(className)
	for name, value in properties do
		effect[name] = value
	end
	effect.Parent = parent
end

-- Gira la trayectoria del sol (o la luna) hasta dejarlo donde se abre la cordillera
local function aimSkyBody(skyBody)
	Lighting.ClockTime = skyBody.clockTime
	local target = skyBody.direction.Unit
	local bestLatitude, bestMatch = 0, -math.huge
	for latitude = -88, 88, 2 do
		Lighting.GeographicLatitude = latitude
		local direction = if skyBody.isMoon then Lighting:GetMoonDirection() else Lighting:GetSunDirection()
		local match = direction:Dot(target)
		if match > bestMatch then
			bestLatitude, bestMatch = latitude, match
		end
	end
	Lighting.GeographicLatitude = bestLatitude
end

function Ambience.apply(name)
	local preset = PRESETS[name] or PRESETS.Sunset
	for property, value in preset.lighting do
		Lighting[property] = value
	end
	Lighting.GlobalShadows = true
	Lighting.EnvironmentDiffuseScale = 0.6
	Lighting.EnvironmentSpecularScale = 1
	Lighting.ShadowSoftness = 0.3
	aimSkyBody(preset.skyBody)

	setEffect(Lighting, "Atmosphere", preset.atmosphere)
	setEffect(Lighting, "ColorCorrectionEffect", preset.color)
	setEffect(Lighting, "BloomEffect", { Intensity = 0.55, Size = 28, Threshold = 1.6 })
	setEffect(Lighting, "SunRaysEffect", { Intensity = 0.09, Spread = 0.7 })

	local terrain = workspace.Terrain
	setEffect(terrain, "Clouds", preset.clouds)
	terrain.WaterColor = preset.water
	terrain.WaterReflectance = 0.85
	terrain.WaterTransparency = 0.35
	terrain.WaterWaveSize = 0.12
	terrain.WaterWaveSpeed = 8
	for material, color in preset.terrain do
		terrain:SetMaterialColor(material, color)
	end
end

return Ambience
