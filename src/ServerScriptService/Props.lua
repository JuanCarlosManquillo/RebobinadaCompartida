-- Piezas del paisaje: árboles, cristales, cascadas y partículas.

local Material = Enum.Material

local Props = {}

local function newPart(className, size, cframe, color, material, parent)
	local part = Instance.new(className)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Size = size
	part.CFrame = cframe
	part.Color = color
	part.Material = material
	part.Parent = parent
	return part
end

-- Pirámide de 4 CornerWedge; base centrada en cframe
local function addPyramid(parent, cframe, width, height, color, material)
	local size = Vector3.new(width / 2, height, width / 2)
	for quarter = 0, 3 do
		local offset = CFrame.Angles(0, quarter * math.pi / 2, 0) * CFrame.new(-width / 4, height / 2, width / 4)
		newPart("CornerWedgePart", size, cframe * offset, color, material, parent)
	end
end

local PINE_COLORS = {
	Color3.fromRGB(46, 98, 80),
	Color3.fromRGB(60, 116, 82),
	Color3.fromRGB(84, 134, 80),
}

-- isSnowy: copos blancos en las ramas
function Props.newPine(position, height, isFar, isSnowy, random)
	local color = PINE_COLORS[random:NextInteger(1, #PINE_COLORS)]
	local tipColor = if isSnowy then Color3.fromRGB(246, 250, 255) else Color3.fromRGB(150, 176, 130)
	local tipAmount = if isSnowy then 0.85 else 0.3
	if isSnowy then
		color = color:Lerp(tipColor, 0.45)
	end
	local model = Instance.new("Model")
	model.Name = "Pine"
	local base = CFrame.new(position) * CFrame.Angles(0, random:NextNumber(0, math.pi), 0)
	local tiers = if isFar then 2 else 3
	local width = height * random:NextNumber(0.42, 0.52)

	if not isFar then
		local trunk = Vector3.new(height * 0.07, height * 0.3, height * 0.07)
		newPart("Part", trunk, base * CFrame.new(0, height * 0.1, 0), Color3.fromRGB(78, 56, 48), Material.Wood, model)
	end
	for tier = 0, tiers - 1 do
		local t = tier / tiers
		addPyramid(
			model,
			base * CFrame.new(0, height * (0.16 + 0.8 * t), 0) * CFrame.Angles(0, tier * 0.7, 0),
			width * (1 - 0.72 * t),
			height * (if tier == tiers - 1 then 0.84 * (1 - t) else 0.5),
			color:Lerp(tipColor, t * tipAmount),
			Material.Grass
		)
	end
	return model
end

function Props.newRoundTree(position, height, color, random)
	local model = Instance.new("Model")
	model.Name = "Tree"
	local lean = CFrame.Angles(random:NextNumber(-0.12, 0.12), random:NextNumber(0, 6), random:NextNumber(-0.12, 0.12))
	local base = CFrame.new(position) * lean
	local trunk = Vector3.new(height * 0.09, height * 0.7, height * 0.09)
	newPart("Part", trunk, base * CFrame.new(0, height * 0.3, 0), Color3.fromRGB(92, 66, 62), Material.Wood, model)

	for i = 1, 5 do
		local angle = i * 2.4
		local spread = if i == 1 then 0 else height * 0.2
		local size = height * (if i == 1 then 0.52 else random:NextNumber(0.3, 0.42))
		local offset = CFrame.new(
			math.cos(angle) * spread,
			height * (if i == 1 then 0.78 else random:NextNumber(0.6, 0.78)),
			math.sin(angle) * spread
		)
		local leaves = newPart(
			"Part",
			Vector3.new(size, size, size),
			base * offset,
			color:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.22)),
			Material.Grass,
			model
		)
		leaves.Shape = Enum.PartType.Ball
	end
	return model
end

function Props.newCrystalCluster(position, scale, color, random)
	local model = Instance.new("Model")
	model.Name = "Crystals"
	for i = 1, 4 do
		local length = scale * (if i == 1 then 1 else random:NextNumber(0.4, 0.7))
		local width = length * 0.2
		local tilt = if i == 1 then 0.08 else random:NextNumber(0.3, 0.6)
		local base = CFrame.new(position) * CFrame.Angles(0, i * 1.7, 0) * CFrame.Angles(tilt, 0.6, 0)
		local shade = color:Lerp(Color3.new(1, 1, 1), random:NextNumber(0, 0.25))
		local body = newPart(
			"Part",
			Vector3.new(width, length, width),
			base * CFrame.new(0, length * 0.4, 0),
			shade,
			Material.Neon,
			model
		)
		addPyramid(model, base * CFrame.new(0, length * 0.9, 0), width, width * 1.3, shade, Material.Neon)
		if i == 1 then
			local light = Instance.new("PointLight")
			light.Color = color
			light.Brightness = 3
			light.Range = math.min(scale * 2.5, 50)
			light.Shadows = false
			light.Parent = body
		end
	end
	return model
end

-- Tronco quemado con ramas peladas
function Props.newDeadTree(position, height, isFar, random)
	local model = Instance.new("Model")
	model.Name = "DeadTree"
	local color = Color3.fromRGB(46, 38, 42):Lerp(Color3.fromRGB(80, 64, 62), random:NextNumber())
	local base = CFrame.new(position) * CFrame.Angles(random:NextNumber(-0.15, 0.15), random:NextNumber(0, 6), random:NextNumber(-0.15, 0.15))
	local thickness = height * 0.07
	newPart("Part", Vector3.new(thickness, height * 0.8, thickness), base * CFrame.new(0, height * 0.35, 0), color, Material.Wood, model)
	for i = 1, if isFar then 2 else 5 do
		local length = height * random:NextNumber(0.25, 0.42)
		local joint = base
			* CFrame.new(0, height * random:NextNumber(0.35, 0.74), 0)
			* CFrame.Angles(0, i * 2.4, 0)
			* CFrame.Angles(0, 0, random:NextNumber(0.6, 1.1))
		newPart(
			"Part",
			Vector3.new(thickness * 0.5, length, thickness * 0.5),
			joint * CFrame.new(0, length / 2, 0),
			color,
			Material.Wood,
			model
		)
	end
	return model
end

local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"

local function newEmitter(parent, properties)
	local emitter = Instance.new("ParticleEmitter")
	for name, value in properties do
		emitter[name] = value
	end
	emitter.Parent = parent
	return emitter
end

local function newEmitterPart(name, size, position, parent)
	local part = newPart("Part", size, CFrame.new(position), Color3.new(1, 1, 1), Material.SmoothPlastic, parent)
	part.Name = name
	part.Transparency = 1
	return part
end

-- Cascada desde position hasta bottomY. isGlowing: lava en vez de agua.
function Props.addWaterfall(position, bottomY, color, isGlowing, parent)
	local gravity = 36
	local fall = math.sqrt(2 * (position.Y - bottomY) / gravity)
	local glow = if isGlowing then 1 else 0.25
	local lightInfluence = if isGlowing then 0 else 0.6

	newEmitter(newEmitterPart("Waterfall", Vector3.new(3, 1, 9), position, parent), {
		Texture = SMOKE_TEXTURE,
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(3.5, 8),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.5),
			NumberSequenceKeypoint.new(0.8, 0.7),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(fall * 0.95, fall),
		Rate = 60,
		Speed = NumberRange.new(0.5, 1.5),
		Acceleration = Vector3.new(0, -gravity, 0),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = lightInfluence,
		LightEmission = glow,
	})

	local splash = Vector3.new(position.X, bottomY + 2, position.Z)
	newEmitter(newEmitterPart("WaterfallMist", Vector3.new(14, 1, 18), splash, parent), {
		Texture = SMOKE_TEXTURE,
		Color = ColorSequence.new(color),
		Size = NumberSequence.new(8, 22),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.75),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(2.5, 4),
		Rate = 10,
		Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(50, 50),
		Rotation = NumberRange.new(0, 360),
		LightInfluence = lightInfluence,
		LightEmission = glow * 0.6,
	})
end

-- Motas en el aire: luciérnagas (rise 0), brasas (rise > 0) o nieve (rise < 0)
function Props.addMotes(center, size, motes, parent)
	newEmitter(newEmitterPart("Motes", size, center, parent), {
		Color = ColorSequence.new(motes.color),
		Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.2, motes.size),
			NumberSequenceKeypoint.new(1, 0),
		}),
		Lifetime = NumberRange.new(5, 9),
		Rate = motes.rate,
		Speed = NumberRange.new(0.4, 1.6),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = Vector3.new(0, motes.rise * 0.4, 0),
		LightEmission = if motes.rise < 0 then 0.3 else 1,
		LightInfluence = 0,
	})
end

-- Columna de humo del volcán
function Props.addSmokePlume(position, width, parent)
	newEmitter(newEmitterPart("SmokePlume", Vector3.new(width, 1, width), position, parent), {
		Texture = SMOKE_TEXTURE,
		Color = ColorSequence.new(Color3.fromRGB(150, 74, 56), Color3.fromRGB(46, 38, 44)),
		Size = NumberSequence.new(45, 150),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.15, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Lifetime = NumberRange.new(12, 18),
		Rate = 4,
		Speed = NumberRange.new(14, 22),
		SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(-1.5, 0, 0),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-8, 8),
		LightInfluence = 0.5,
	})
end

return Props
