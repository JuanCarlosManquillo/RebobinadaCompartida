-- Los obstáculos del nivel. Su posición depende solo de un reloj común, así que los
-- dos jugadores los ven igual, y cuando alguien rebobina retroceden en las dos
-- pistas. Se dibujan en cada cliente para que se muevan suaves.
-- Dónde va cada uno se decide en Levels.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local CurrentLevel = require(ReplicatedStorage.CurrentLevel)
local Levels = require(ReplicatedStorage.Levels)
local RewindStarted = ReplicatedStorage.Remotes.RewindStarted

local player = Players.LocalPlayer

local DARK = Color3.fromRGB(38, 32, 58)
local LASER = Color3.fromRGB(255, 50, 70)

local ROOT_HEIGHT = 3 -- del suelo al centro del personaje
local STUN_SECONDS = 0.5
local HIT_PAUSE = 1
local TELEPORT_DISTANCE = 10 -- un salto así en un frame es una reaparición o un rebobinado
local TELEPORT_IMMUNITY = 1.5

local folder = Instance.new("Folder")
folder.Name = "TimeObstacles"
folder.Parent = workspace

---------------------------------------------------------------------------
-- Reloj de los obstáculos
---------------------------------------------------------------------------

local REWIND_SHIFT = Config.RewindHistorySeconds + Config.RewindPlaySeconds
local clockOffset = 0
local rewindStartedAt = nil

local function obstacleTime()
	local now = workspace:GetServerTimeNow()
	local offset = clockOffset
	if rewindStartedAt then
		offset += REWIND_SHIFT * math.clamp((now - rewindStartedAt) / Config.RewindPlaySeconds, 0, 1)
	end
	return now - offset
end

RewindStarted.OnClientEvent:Connect(function(_, _, startedAt, offsetBefore)
	clockOffset = offsetBefore
	rewindStartedAt = startedAt
end)

---------------------------------------------------------------------------
-- Tipos de obstáculo
-- Reciben la plataforma, la anterior (de Levels.layout) y el color del nivel.
-- Devuelven update(t) y hit(rootPosition), que da la dirección del golpe o nil
---------------------------------------------------------------------------

local function newPart(model, size, color, material, shape)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Shape = shape or Enum.PartType.Block
	part.Size = size
	part.Color = color
	part.Material = material
	part.Parent = model
	return part
end

local FACING_TRACK = CFrame.Angles(0, math.pi / 2, 0) -- cara plana del cilindro hacia el jugador
local FACING_UP = CFrame.Angles(0, 0, math.pi / 2)

local builders = {}

-- Péndulo de reloj que cruza el hueco entre dos plataformas
function builders.Pendulum(model, platform, previous, color)
	local LENGTH, PERIOD, SWING, RADIUS = 16, 2.8, math.rad(65), 2.4
	local middle = previous.position:Lerp(platform.position, 0.5)
	local pivot = CFrame.new(middle + Vector3.new(0, 24, 0))

	newPart(model, Vector3.new(3, 1.2, 3), DARK, Enum.Material.Slate).CFrame = pivot
	local rod = newPart(model, Vector3.new(0.35, LENGTH, 0.35), color, Enum.Material.Metal)
	local disc = newPart(model, Vector3.new(1, RADIUS * 2, RADIUS * 2), color, Enum.Material.Neon, Enum.PartType.Cylinder)
	local core = newPart(model, Vector3.new(1.2, RADIUS * 1.3, RADIUS * 1.3), DARK, Enum.Material.Slate, Enum.PartType.Cylinder)

	local center, side = pivot.Position, 1
	return {
		update = function(t)
			local phase = t / PERIOD * 2 * math.pi
			local arm = pivot * CFrame.Angles(0, 0, SWING * math.sin(phase))
			rod.CFrame = arm * CFrame.new(0, -LENGTH / 2, 0)
			local bob = arm * CFrame.new(0, -LENGTH, 0)
			disc.CFrame = bob * FACING_TRACK
			core.CFrame = bob * FACING_TRACK
			center = bob.Position
			side = if math.cos(phase) >= 0 then 1 else -1
		end,
		hit = function(position)
			if (position - center).Magnitude < RADIUS + 1.6 then
				return Vector3.new(side, 0, 0)
			end
			return nil
		end,
	}
end

-- Aguja de reloj que barre una plataforma grande. La punta va más despacio que un
-- jugador corriendo: se puede rodear por el borde, saltar o esperar en el centro
function builders.Spinner(model, platform, _, color)
	local PERIOD, SAFE_CENTER, TAIL = 3.6, 1.4, 1.6
	local radius = platform.size.X / 2 - 0.4
	local top = platform.position + Vector3.new(0, platform.size.Y / 2, 0)

	local face = newPart(model, Vector3.new(0.12, radius * 2, radius * 2), DARK, Enum.Material.Slate, Enum.PartType.Cylinder)
	face.CFrame = CFrame.new(top + Vector3.new(0, 0.07, 0)) * FACING_UP
	local hub = newPart(model, Vector3.new(0.4, 2, 2), color, Enum.Material.Metal, Enum.PartType.Cylinder)
	hub.CFrame = CFrame.new(top + Vector3.new(0, 0.2, 0)) * FACING_UP
	for hour = 1, 12 do
		local length = if hour % 3 == 0 then 1.3 else 0.7
		local mark = newPart(model, Vector3.new(length, 0.1, 0.25), color, Enum.Material.Neon)
		mark.CFrame = CFrame.new(top + Vector3.new(0, 0.15, 0))
			* CFrame.Angles(0, hour * math.pi / 6, 0)
			* CFrame.new(radius - 0.3 - length / 2, 0, 0)
	end
	local hand = newPart(model, Vector3.new(radius + TAIL, 1, 0.8), color, Enum.Material.Neon)

	local pose = CFrame.new(top)
	return {
		isOnPlatform = true,
		update = function(t)
			pose = CFrame.new(top + Vector3.new(0, 1, 0)) * CFrame.Angles(0, -(t / PERIOD * 2 * math.pi) % (2 * math.pi), 0)
			hand.CFrame = pose * CFrame.new((radius - TAIL) / 2, 0, 0)
		end,
		hit = function(position)
			local feet = position.Y - ROOT_HEIGHT - top.Y
			local relative = pose:PointToObjectSpace(Vector3.new(position.X, pose.Position.Y, position.Z))
			local touchesHand = relative.X > SAFE_CENTER and relative.X < radius + 0.4 and math.abs(relative.Z) < 1.1
			if touchesHand and feet > -1 and feet < 1.4 then
				return pose:VectorToWorldSpace(Vector3.new(0, 0, 1))
			end
			return nil
		end,
	}
end

-- Rejilla láser que se enciende y apaga; parpadea justo antes de encenderse
function builders.Laser(model, platform)
	local PERIOD, ON_SECONDS, WARNING = 2.7, 1.1, 0.45
	local width = platform.size.X + 1
	local top = platform.position + Vector3.new(0, platform.size.Y / 2, 0)

	for _, x in { -width / 2, width / 2 } do
		newPart(model, Vector3.new(0.6, 5.6, 0.6), DARK, Enum.Material.Metal).CFrame = CFrame.new(top + Vector3.new(x, 2.8, 0))
	end
	local beams = {}
	for i = 1, 3 do
		beams[i] = newPart(model, Vector3.new(width, 0.25, 0.25), LASER, Enum.Material.Neon)
		beams[i].CFrame = CFrame.new(top + Vector3.new(0, i * 1.6 - 0.5, 0))
	end

	local isOn = false
	return {
		isOnPlatform = true,
		update = function(t)
			local phase = t % PERIOD
			isOn = phase < ON_SECONDS
			local isWarning = phase > PERIOD - WARNING
			local transparency = if isOn then 0 elseif isWarning and phase % 0.15 < 0.075 then 0.6 else 1
			for _, beam in beams do
				beam.Transparency = transparency
			end
		end,
		hit = function(position)
			local relative = position - top
			local feet = relative.Y - ROOT_HEIGHT
			if isOn and math.abs(relative.Z) < 1 and math.abs(relative.X) < width / 2 and feet > -1 and feet < 5 then
				return Vector3.new(0, 0, 1) -- de vuelta hacia la salida
			end
			return nil
		end,
	}
end

-- Chorro de lava en el centro de la plataforma: se rodea o se espera
function builders.Geyser(model, platform, _, color)
	local PERIOD, ON_SECONDS, WARNING, RADIUS, HEIGHT = 3.4, 1.3, 0.7, 1.7, 26
	local top = platform.position + Vector3.new(0, platform.size.Y / 2, 0)

	local vent = newPart(model, Vector3.new(0.3, RADIUS * 2.6, RADIUS * 2.6), DARK, Enum.Material.Basalt, Enum.PartType.Cylinder)
	vent.CFrame = CFrame.new(top + Vector3.new(0, 0.1, 0)) * FACING_UP
	local jet = newPart(model, Vector3.new(1, RADIUS * 2, RADIUS * 2), color, Enum.Material.Neon, Enum.PartType.Cylinder)

	local isOn = false
	return {
		isOnPlatform = true,
		update = function(t)
			local phase = t % PERIOD
			isOn = phase < ON_SECONDS
			local height = 0.5
			if isOn then
				-- Sube y baja rápido en los extremos del chorro
				height = HEIGHT * math.clamp(math.min(phase, ON_SECONDS - phase) / 0.15, 0.2, 1)
			elseif phase > PERIOD - WARNING then
				height = 1.2 + 0.7 * math.sin(phase * 30)
			end
			jet.Size = Vector3.new(height, RADIUS * 2, RADIUS * 2)
			jet.CFrame = CFrame.new(top + Vector3.new(0, height / 2, 0)) * FACING_UP
		end,
		hit = function(position)
			local relative = position - top
			local outward = Vector3.new(relative.X, 0, relative.Z)
			local feet = relative.Y - ROOT_HEIGHT
			if isOn and outward.Magnitude < RADIUS + 0.9 and feet > -1 and feet < HEIGHT - 6 then
				return if outward.Magnitude > 0.1 then outward.Unit else Vector3.new(0, 0, 1)
			end
			return nil
		end,
	}
end

-- Bloque de hielo que va de un lado a otro: se pasa por el lado contrario
function builders.Slider(model, platform)
	local PERIOD, WIDTH, HEIGHT, DEPTH = 4, 2.8, 4.6, 2.4
	local swing = platform.size.X / 2
	local top = platform.position + Vector3.new(0, platform.size.Y / 2, 0)

	local block = newPart(model, Vector3.new(WIDTH, HEIGHT, DEPTH), Color3.fromRGB(150, 215, 255), Enum.Material.Ice)
	block.Transparency = 0.15

	local x, side = 0, 1
	return {
		isOnPlatform = true,
		update = function(t)
			local phase = t / PERIOD * 2 * math.pi
			x = swing * math.sin(phase)
			side = if math.cos(phase) >= 0 then 1 else -1
			block.CFrame = CFrame.new(top + Vector3.new(x, HEIGHT / 2, 0))
		end,
		hit = function(position)
			local relative = position - top
			local feet = relative.Y - ROOT_HEIGHT
			if math.abs(relative.X - x) < WIDTH / 2 + 0.7 and math.abs(relative.Z) < DEPTH / 2 + 0.7 and feet > -1 and feet < HEIGHT then
				return Vector3.new(side, 0, 0)
			end
			return nil
		end,
	}
end

-- Marea de lava de todo el nivel: en reposo está escondida bajo el lago, y al subir
-- cubre las plataformas más bajas
local function buildSurge(model, level, layout)
	local THICKNESS = 8
	local RISE, HOLD, FALL = 2.5, 1.2, 2
	local surge = level.surge
	local rest, peak = level.origin.Y + surge.rest, level.origin.Y + surge.peak
	local calm = surge.period - RISE - HOLD - FALL
	local length = layout[0].position.Z - layout[#layout].position.Z

	local sea = newPart(model, Vector3.new(760, THICKNESS, length + 460), Color3.fromRGB(255, 96, 28), Enum.Material.CrackedLava)
	local center = level.origin + Vector3.new(28, 0, -length / 2)

	local surface = rest
	return {
		update = function(t)
			local phase = t % surge.period - calm
			local amount = 0
			if phase > RISE + HOLD then
				amount = 1 - (phase - RISE - HOLD) / FALL
			elseif phase > RISE then
				amount = 1
			elseif phase > 0 then
				amount = phase / RISE
			end
			amount = amount * amount * (3 - 2 * amount)
			surface = rest + (peak - rest) * amount
			sea.CFrame = CFrame.new(center.X, surface - THICKNESS / 2, center.Z)
		end,
		hit = function(position)
			-- Solo cuando llega arriba: quien ya se cayó no debe rebotar en ella
			if surface > peak - 6 and position.Y - ROOT_HEIGHT < surface - 0.3 then
				return Vector3.new(0, 0.6, 0)
			end
			return nil
		end,
	}
end

local obstacles = {} -- los del nivel actual

local function addObstacle(name, build, track, platformName)
	local model = Instance.new("Model")
	model.Name = name
	local obstacle = build(model)
	obstacle.model = model
	obstacle.track = track
	obstacle.platformName = platformName
	table.insert(obstacles, obstacle)
end

CurrentLevel.observe(function(level, arena)
	for _, obstacle in obstacles do
		obstacle.model:Destroy()
	end
	obstacles = {}
	if not level then
		return
	end

	clockOffset = arena:GetAttribute("TimeOffset") or 0
	rewindStartedAt = nil
	for trackNumber = 1, 2 do
		local layout = Levels.layout(level, trackNumber)
		local track = arena:WaitForChild("Track" .. trackNumber)
		for index, step in layout do
			local builder = builders[step.obstacle]
			if builder then
				addObstacle(step.obstacle .. index, function(model)
					return builder(model, step, layout[index - 1], level.color)
				end, track, "Platform" .. index)
			end
		end
	end
	if level.surge then
		addObstacle("Surge", function(model)
			return buildSurge(model, level, Levels.layout(level, 1))
		end)
	end
end)

---------------------------------------------------------------------------
-- Golpes: cada cliente revisa solo a su propio personaje
---------------------------------------------------------------------------

local immuneUntil = 0
local lastPosition = Vector3.zero

local function knock(character, root, direction)
	immuneUntil = os.clock() + HIT_PAUSE
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid then
		humanoid.PlatformStand = true -- si no, el Humanoid frena el empujón
		task.delay(STUN_SECONDS, function()
			humanoid.PlatformStand = false
		end)
	end
	root.AssemblyLinearVelocity = direction * 48 + Vector3.new(0, 28, 0)

	local sound = Instance.new("Sound")
	sound.SoundId = Config.DestroySoundId
	sound.Volume = 0.5
	sound.PlayOnRemove = true
	sound.Parent = root
	sound:Destroy()
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local position = root and root.Position
	if position then
		if root.Anchored or (position - lastPosition).Magnitude > TELEPORT_DISTANCE then
			immuneUntil = os.clock() + TELEPORT_IMMUNITY
		end
		lastPosition = position
	end

	local t = obstacleTime()
	for _, obstacle in obstacles do
		-- Los que van sobre una plataforma desaparecen con ella si la roban
		local platform = obstacle.isOnPlatform and obstacle.track:FindFirstChild(obstacle.platformName)
		local isActive = not platform or platform.CanCollide
		local parent = if isActive then folder else nil
		if obstacle.model.Parent ~= parent then
			obstacle.model.Parent = parent
		end
		if isActive then
			obstacle.update(t)
			local direction = position and os.clock() >= immuneUntil and obstacle.hit(position)
			if direction then
				knock(character, root, direction)
			end
		end
	end
end)
