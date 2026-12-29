-- Una partida en un nivel: dos pistas, rondas, caídas, rebobinado y robos.
-- Main crea una por nivel y la reutiliza; Lobby decide quién entra.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Config = require(ReplicatedStorage.Config)
local Levels = require(ReplicatedStorage.Levels)
local Ghost = require(script.Parent.Ghost)
local Remotes = ReplicatedStorage.Remotes

local MAX_PATH_POINTS = 24
local ROUND_END_SECONDS = 4
local STREAM_TIMEOUT = 5
local LOST_DISTANCE = 250 -- más lejos que esto de su plataforma, algo lo sacó de la pista
local SINK_SPEED, SINK_RISE_SPEED, SINK_DEPTH = 3.5, 7, 8

local TRACK_COLORS = { Color3.fromRGB(70, 180, 255), Color3.fromRGB(255, 90, 180) }
local FINISH_COLOR = Color3.fromRGB(80, 255, 140)
local STOLEN_COLOR = Color3.fromRGB(255, 60, 60)
local CRACK_COLOR = Color3.fromRGB(120, 170, 220)

local GHOST = { Name = "Fantasma" } -- ocupa el lugar del rival cuando juegas solo

local Match = {}

---------------------------------------------------------------------------
-- Construcción de las pistas
---------------------------------------------------------------------------

local function addLabel(part, text, color)
	local label = Instance.new("BillboardGui")
	label.Name = "Label"
	label.Size = UDim2.fromOffset(110, 26)
	label.StudsOffset = Vector3.new(0, 3, 0)
	label.MaxDistance = 90
	label.Adornee = part
	label.Parent = part
	local textLabel = Instance.new("TextLabel")
	textLabel.BackgroundTransparency = 1
	textLabel.Size = UDim2.fromScale(1, 1)
	textLabel.Font = Enum.Font.GothamBold
	textLabel.TextScaled = true
	textLabel.TextColor3 = color
	textLabel.TextStrokeTransparency = 0
	textLabel.Text = text
	textLabel.Parent = label
end

local function stylePlatform(part, step, level, trackColor)
	local style = level.style
	if style.neon then
		part.Material = Enum.Material.Neon
		part.Color = trackColor
		return
	end
	local look = style.behaviors[step.behavior] or style
	part.Material = look.material
	part.Color = look.color
	if style.slippery then
		part.CustomPhysicalProperties = PhysicalProperties.new(0.9, 0.02, 0, 100, 0)
	end
	-- Borde con el color de la pista
	local edge = Instance.new("SelectionBox")
	edge.Name = "Edge"
	edge.Color3 = trackColor
	edge.LineThickness = 0.12
	edge.Adornee = part
	edge.Parent = part
end

local function buildTrack(level, trackNumber, parent)
	local folder = Instance.new("Folder")
	folder.Name = "Track" .. trackNumber
	folder.Parent = parent

	local trackColor = TRACK_COLORS[trackNumber]
	local lastIndex = #level.path
	local platforms = {} -- [0] salida ... [lastIndex + 1] meta
	for index, step in Levels.layout(level, trackNumber) do
		local part = Instance.new("Part")
		part.Anchored = true
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Size = step.size
		part.CFrame = CFrame.new(step.position)
		if index == 0 then
			part.Name = "Spawn"
			part.Material = Enum.Material.Neon
			part.Color = trackColor
			addLabel(part, "PISTA " .. trackNumber, Color3.new(1, 1, 1))
		elseif index > lastIndex then
			part.Name = "Finish"
			part.Material = Enum.Material.Neon
			part.Color = FINISH_COLOR
			addLabel(part, "META", Color3.fromRGB(120, 255, 170))
		else
			part.Name = "Platform" .. index
			stylePlatform(part, step, level, trackColor)
		end
		part.Parent = folder
		platforms[index] = {
			part = part,
			home = step.position,
			size = step.size,
			color = part.Color,
			behavior = step.behavior,
			obstacle = step.obstacle,
			sunk = 0,
			-- ticket identifica la desaparición en curso; reason dice por qué
			ticket = nil,
			reason = nil,
			tween = nil,
		}
	end
	return { platforms = platforms, lastIndex = lastIndex }
end

---------------------------------------------------------------------------
-- Plataformas que desaparecen (robadas o rotas)
---------------------------------------------------------------------------

local function restorePlatform(platform)
	platform.ticket = nil
	if platform.tween then
		platform.tween:Cancel()
		platform.tween = nil
	end
	local part = platform.part
	part.CanCollide = true
	part.Size = platform.size
	part.Transparency = 0
	part.Color = platform.color
end

local function tweenPlatform(platform, style, direction, goal)
	platform.tween = TweenService:Create(platform.part, TweenInfo.new(0.4, style, direction), goal)
	platform.tween:Play()
end

local function playEffect(part, color)
	local sound = Instance.new("Sound")
	sound.SoundId = Config.DestroySoundId
	sound.Volume = 0.7
	sound.Parent = part
	sound:Play()
	Debris:AddItem(sound, 3)

	local burst = Instance.new("ParticleEmitter")
	burst.Color = ColorSequence.new(color)
	burst.Size = NumberSequence.new(1.2, 0)
	burst.Lifetime = NumberRange.new(0.4, 0.7)
	burst.Rate = 0
	burst.Speed = NumberRange.new(8, 14)
	burst.SpreadAngle = Vector2.new(180, 180)
	burst.Parent = part
	burst:Emit(40)
	Debris:AddItem(burst, 1)
end

local function vanishPlatform(platform, reason, warningSeconds, warningColor)
	if platform.ticket then
		return
	end
	local ticket = {}
	platform.ticket = ticket
	platform.reason = reason
	local part = platform.part

	task.spawn(function()
		local blink = 0.075
		for _ = 1, math.ceil(warningSeconds / (blink * 2)) do
			part.Color = warningColor
			task.wait(blink)
			if platform.ticket ~= ticket then
				return
			end
			part.Color = platform.color
			task.wait(blink)
			if platform.ticket ~= ticket then
				return
			end
		end

		part.CanCollide = false
		playEffect(part, warningColor)
		tweenPlatform(platform, Enum.EasingStyle.Back, Enum.EasingDirection.In, {
			Size = Vector3.new(0.1, 0.1, 0.1),
			Transparency = 1,
		})

		task.wait(0.4 + Config.PlatformRespawnSeconds)
		if platform.ticket ~= ticket then
			return
		end
		platform.ticket = nil
		part.CanCollide = true
		tweenPlatform(platform, Enum.EasingStyle.Back, Enum.EasingDirection.Out, {
			Size = platform.size,
			Transparency = 0,
		})
	end)
end

---------------------------------------------------------------------------
-- Partida
---------------------------------------------------------------------------

local function getRoot(player)
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart")
end

local function heightAbove(platform, position)
	return position.Y - (platform.part.Position.Y + platform.size.Y / 2)
end

local function isStandingOn(position, platform)
	if not platform.part.CanCollide then
		return false
	end
	local center = platform.part.Position
	local height = heightAbove(platform, position)
	return math.abs(position.X - center.X) <= platform.size.X / 2
		and math.abs(position.Z - center.Z) <= platform.size.Z / 2
		and height >= -1
		and height <= 6
end

-- callbacks:
--   onResult(winner, losers, isAgainstGhost) en cuanto se decide la partida.
--     winner es nil si ganó el fantasma
--   onFinished(players) cuando hay que devolver a todos al lobby
function Match.new(level, parent, callbacks)
	local folder = Instance.new("Folder")
	folder.Name = level.id
	folder.Parent = parent

	local tracks = { buildTrack(level, 1, folder), buildTrack(level, 2, folder) }
	local match = {}
	local states = {} -- por jugador; el fantasma también tiene la suya
	local isBusy = false
	local isDecided = false -- ya hay ganador; solo falta volver al lobby
	local roundActive = false
	local roundId = 0 -- cambia en cada ronda; lo pendiente de otra se descarta
	local wins = { 0, 0 }
	local stopGhost = nil

	local function send(remote, ...)
		for player in states do
			if player ~= GHOST then
				remote:FireClient(player, ...)
			end
		end
	end

	local function publishWins()
		folder:SetAttribute("Wins1", wins[1])
		folder:SetAttribute("Wins2", wins[2])
	end

	local function partnerOf(player)
		for other in states do
			if other ~= player then
				return other
			end
		end
		return nil
	end

	local function platformsOf(state)
		return tracks[state.track].platforms
	end

	local function groundedIndex(state, position)
		local track = tracks[state.track]
		for index = 0, track.lastIndex + 1 do
			if isStandingOn(position, track.platforms[index]) then
				return index
			end
		end
		return nil
	end

	-- La plataforma "index" o, si no está, la anterior que siga en pie
	local function solidIndexAtOrBefore(state, index)
		local platforms = platformsOf(state)
		while index > 0 and not platforms[index].part.CanCollide do
			index -= 1
		end
		return math.max(index, 0)
	end

	local function placeOnPlatform(state, root, index, cframe, height)
		local platform = platformsOf(state)[index]
		local top = platform.part.Position + Vector3.new(0, platform.size.Y / 2, 0)
		if cframe then
			-- La plataforma pudo subir o bajar desde que se guardó ese momento
			root.CFrame = cframe + Vector3.new(0, top.Y + height - cframe.Position.Y, 0)
		else
			root.CFrame = CFrame.new(top + Vector3.new(0, 3.5, 0))
		end
		root.AssemblyLinearVelocity = Vector3.zero
		state.progress = index
		state.history = {} -- así no se puede rebobinar para deshacer el castigo
		state.fallingSince = nil
	end

	local function release(player, root)
		root.Anchored = false
		root:SetNetworkOwner(player)
	end

	local function setCooldown(player, seconds)
		states[player].cooldownUntil = os.clock() + seconds
		if player ~= GHOST then
			player:SetAttribute("RewindReadyAt", workspace:GetServerTimeNow() + seconds)
		end
	end

	-----------------------------------------------------------------------
	-- Rondas
	-----------------------------------------------------------------------

	local function startRound()
		roundId += 1
		roundActive = false
		for _, track in tracks do
			for _, platform in track.platforms do
				restorePlatform(platform)
				platform.sunk = 0
				platform.part.CFrame = CFrame.new(platform.home)
			end
		end
		for player, state in states do
			state.rewinding = nil
			setCooldown(player, 0)
			local root = getRoot(player)
			if root then
				root.Anchored = true
				placeOnPlatform(state, root, 0)
			end
			state.progress = 0
		end
		folder:SetAttribute("StartsAt", workspace:GetServerTimeNow() + Config.CountdownSeconds)

		local round = roundId
		task.delay(Config.CountdownSeconds, function()
			if roundId ~= round then
				return
			end
			roundActive = true
			for player in states do
				local root = getRoot(player)
				if root then
					release(player, root)
				end
			end
		end)
	end

	-- Anota el resultado una sola vez por partida
	local function decide(winner, losers)
		if isDecided then
			return
		end
		isDecided = true
		callbacks.onResult(if winner ~= GHOST then winner else nil, losers, states[GHOST] ~= nil)
	end

	local function endMatch()
		local players = {}
		for player in states do
			if player ~= GHOST then
				table.insert(players, player)
			end
		end
		if stopGhost then
			stopGhost()
			stopGhost = nil
		end
		roundId += 1
		roundActive = false
		states = {}
		isBusy = false
		callbacks.onFinished(players)
	end

	local function finishRound(player)
		if not roundActive then
			return
		end
		roundActive = false
		local winnerTrack = states[player].track
		wins[winnerTrack] += 1
		publishWins()
		local matchWon = wins[winnerTrack] >= Config.WinsToWinMatch
		send(Remotes.RoundResult, player.Name, matchWon)
		if matchWon then
			local partner = partnerOf(player)
			decide(player, if partner and partner ~= GHOST then { partner } else {})
		end

		local round = roundId
		task.delay(ROUND_END_SECONDS, function()
			if roundId ~= round then
				return
			end
			if matchWon then
				endMatch()
			else
				startRound()
			end
		end)
	end

	-----------------------------------------------------------------------
	-- Caídas
	-----------------------------------------------------------------------

	-- Caer sin rebobinar cuesta varias plataformas
	local function punishFall(state, root)
		placeOnPlatform(state, root, solidIndexAtOrBefore(state, state.progress - Config.FallPenaltyPlatforms))
	end

	local function updatePlayer(player, state, root)
		if state.rewinding or root.Anchored then
			return
		end
		local now = os.clock()
		local position = root.Position
		local platforms = platformsOf(state)

		if (position - platforms[state.progress].home).Magnitude > LOST_DISTANCE then
			placeOnPlatform(state, root, solidIndexAtOrBefore(state, state.progress))
			return
		end

		local index = groundedIndex(state, position)
		if index then
			state.progress = math.min(index, tracks[state.track].lastIndex)
			if index > tracks[state.track].lastIndex then
				finishRound(player)
			elseif platforms[index].behavior == "Crack" and roundActive then
				vanishPlatform(platforms[index], "Cracked", Config.CrackSeconds, CRACK_COLOR)
			end
		end

		-- index queda en nil mientras está en el aire: esos momentos sirven para dibujar
		-- el recorrido, pero no como destino (te dejarían cayendo otra vez)
		table.insert(state.history, {
			time = now,
			cframe = root.CFrame,
			index = index,
			height = index and heightAbove(platforms[index], position),
		})
		while now - state.history[1].time > Config.RewindHistorySeconds do
			table.remove(state.history, 1)
		end

		-- Cae si está por debajo de la plataforma de la que salió y de la que sigue
		local lowest = math.min(
			platforms[state.progress].part.Position.Y,
			platforms[state.progress + 1].part.Position.Y
		)
		if index or position.Y >= lowest - 2 then
			state.fallingSince = nil
		elseif not state.fallingSince then
			state.fallingSince = now
		elseif now - state.fallingSince > Config.FallGraceSeconds then
			punishFall(state, root)
		end
	end

	-- Las plataformas "Sink" bajan mientras alguien las pisa y suben al quedar libres
	local function updateSinking(deltaTime)
		for trackNumber, track in tracks do
			for index, platform in track.platforms do
				if platform.behavior == "Sink" then
					local isPressed = false
					for player, state in states do
						local root = player ~= GHOST and state.track == trackNumber and getRoot(player)
						if root and isStandingOn(root.Position, platform) then
							isPressed = true
						end
					end
					local speed = if isPressed then SINK_SPEED else -SINK_RISE_SPEED
					local sunk = math.clamp(platform.sunk + speed * deltaTime, 0, SINK_DEPTH)
					if sunk ~= platform.sunk then
						platform.sunk = sunk
						platform.part.CFrame = CFrame.new(platform.home - Vector3.new(0, sunk, 0))
					end
				end
			end
		end
	end

	-----------------------------------------------------------------------
	-- Rebobinado
	-----------------------------------------------------------------------

	-- Los clientes dibujan el recorrido y hacen retroceder los obstáculos.
	-- TimeOffset es cuánto se ha retrasado en total el reloj de los obstáculos.
	local function announceRewind(player, path)
		local offset = folder:GetAttribute("TimeOffset") or 0
		folder:SetAttribute("TimeOffset", offset + Config.RewindHistorySeconds + Config.RewindPlaySeconds)
		local who = if player == GHOST then false else player
		send(Remotes.RewindStarted, who, path, workspace:GetServerTimeNow(), offset)

		-- El tiempo también retrocede para el hielo roto
		for _, track in tracks do
			for _, platform in track.platforms do
				if platform.ticket and platform.reason == "Cracked" then
					restorePlatform(platform)
				end
			end
		end
	end

	-- El precio de salvarte lo paga tu rival: pierde un momento la plataforma de delante
	local function stealFromPartner(player)
		local partner = partnerOf(player)
		if not (partner and roundActive) then
			return
		end
		local state = states[partner]
		local nextIndex = math.min(state.progress + 1, tracks[state.track].lastIndex)
		local platform = platformsOf(state)[nextIndex]
		if platform.ticket then
			restorePlatform(platform) -- si ya se estaba rompiendo, el robo manda
		end
		vanishPlatform(platform, "Stolen", Config.WarningSeconds, STOLEN_COLOR)
		send(Remotes.PlatformStolen, player.Name, partner.Name)
	end

	-- El momento más antiguo sobre una plataforma que siga en pie (te la pudieron robar)
	local function findRewindTarget(state)
		local platforms = platformsOf(state)
		for position, moment in ipairs(state.history) do
			if moment.index and moment.index <= tracks[state.track].lastIndex and platforms[moment.index].part.CanCollide then
				return position, moment.index, moment
			end
		end
		return #state.history + 1, solidIndexAtOrBefore(state, state.progress), nil
	end

	local function buildRewindPath(state, root, targetPosition, targetCFrame)
		local path = { root.CFrame }
		local step = math.max(math.ceil((#state.history - targetPosition) / MAX_PATH_POINTS), 1)
		for position = #state.history, targetPosition + 1, -step do
			table.insert(path, state.history[position].cframe)
		end
		table.insert(path, targetCFrame)
		return path
	end

	function match.requestRewind(player)
		local state = states[player]
		local root = getRoot(player)
		if not (state and root and roundActive) or state.rewinding or os.clock() < state.cooldownUntil then
			return
		end

		local position, index, moment = findRewindTarget(state)
		local target = if moment
			then moment.cframe
			else CFrame.new(platformsOf(state)[index].part.Position + Vector3.new(0, 4, 0))
		local path = buildRewindPath(state, root, position, target)
		local wasFalling = state.fallingSince ~= nil

		-- El servidor lo congela y cada cliente lo mueve hacia atrás por el recorrido
		local ticket = {}
		state.rewinding = ticket
		root.Anchored = true
		announceRewind(player, path)
		setCooldown(player, Config.RewindCooldown)

		local sound = Instance.new("Sound")
		sound.SoundId = Config.RewindSoundId
		sound.Volume = 0.6
		sound.Parent = root
		sound:Play()
		Debris:AddItem(sound, 3)

		-- Solo se roba si el rebobinado te salvó de una caída; si no, bastaría con
		-- quedarse quieto pulsando R para bloquear al rival
		if wasFalling then
			stealFromPartner(player)
		end

		task.delay(Config.RewindPlaySeconds, function()
			-- Si la ronda se reinició o el personaje cambió, ya no toca moverlo
			if state.rewinding ~= ticket or not root.Parent then
				return
			end
			state.rewinding = nil
			local solidIndex = solidIndexAtOrBefore(state, index)
			if moment and solidIndex == index then
				placeOnPlatform(state, root, index, moment.cframe, moment.height)
			else
				placeOnPlatform(state, root, solidIndex)
			end
			release(player, root)
		end)
	end

	-----------------------------------------------------------------------
	-- Entrar y salir
	-----------------------------------------------------------------------

	local function addState(player, trackNumber)
		states[player] = { track = trackNumber, progress = 0, history = {}, cooldownUntil = 0 }
	end

	local function addGhost()
		addState(GHOST, 2)
		stopGhost = Ghost.start({
			track = tracks[2],
			state = states[GHOST],
			roundId = function()
				return roundId
			end,
			isRoundActive = function()
				return roundActive
			end,
			opponentProgress = function()
				local partner = partnerOf(GHOST)
				return if partner then states[partner].progress else 0
			end,
			finish = function()
				finishRound(GHOST)
			end,
			rewind = function(path)
				setCooldown(GHOST, Config.RewindCooldown)
				announceRewind(GHOST, path)
				stealFromPartner(GHOST)
			end,
			move = function(...)
				send(Remotes.GhostMoved, ...)
			end,
		})
	end

	-- Congela al personaje, carga la zona del nivel en su cliente y lo pone en la salida
	local function bringToTrack(player)
		local state = states[player]
		local start = platformsOf(state)[0].home
		local root = getRoot(player)
		if root then
			root.Anchored = true
		end
		pcall(player.RequestStreamAroundAsync, player, start, STREAM_TIMEOUT)
		if states[player] ~= state then
			return
		end
		root = getRoot(player)
		if root then
			root.Anchored = true
			placeOnPlatform(state, root, 0)
		end
	end

	function match.isBusy()
		return isBusy
	end

	function match.has(player)
		return states[player] ~= nil
	end

	function match.start(players)
		isBusy = true
		isDecided = false
		wins = { 0, 0 }
		publishWins()
		folder:SetAttribute("StartsAt", nil)
		for trackNumber, player in players do
			addState(player, trackNumber)
			player:SetAttribute("Track", trackNumber)
			player:SetAttribute("Level", level.id)
		end
		if #players == 1 then
			addGhost()
		end

		roundId += 1
		local arrival = roundId
		local pending = #players
		for _, player in players do
			task.spawn(function()
				bringToTrack(player)
				pending -= 1
			end)
		end
		task.spawn(function()
			while pending > 0 do
				task.wait(0.1)
			end
			if roundId == arrival then
				startRound()
			end
		end)
	end

	-- El personaje se reinició en plena partida
	function match.onCharacterAdded(player)
		local state = states[player]
		local root = getRoot(player)
		if state and root then
			state.rewinding = nil
			placeOnPlatform(state, root, solidIndexAtOrBefore(state, state.progress - Config.FallPenaltyPlatforms))
			root.Anchored = not roundActive
		end
	end

	-- Alguien se fue (del juego o con el botón). Cuenta como derrota, y si queda una
	-- persona, gana la partida.
	function match.remove(player)
		if not states[player] then
			return
		end
		local partner = partnerOf(player)
		local wasDecided = isDecided
		decide(partner, { player })
		states[player] = nil
		if not partner or partner == GHOST then
			endMatch()
			return
		end
		if wasDecided then
			return -- ya había ganador: el que queda vuelve al lobby cuando tocaba
		end
		roundId += 1
		roundActive = false
		send(Remotes.RoundResult, partner.Name, true, true)
		local round = roundId
		task.delay(ROUND_END_SECONDS, function()
			if roundId == round then
				endMatch()
			end
		end)
	end

	function match.update(deltaTime)
		if not isBusy then
			return
		end
		updateSinking(deltaTime)
		for player, state in states do
			local root = player ~= GHOST and getRoot(player)
			if root then
				updatePlayer(player, state, root)
			end
		end
	end

	publishWins()
	return match
end

return Match
