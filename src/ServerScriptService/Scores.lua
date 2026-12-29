-- Victorias y rachas: las guarda entre sesiones y las publica como atributos del
-- jugador ("Wins", "Streak") y en la lista de jugadores.
--
-- Guardar solo funciona en un juego publicado. En Studio hay que activar además
-- "Enable Studio Access to API Services"; si no, se juega igual pero no se guarda.

local DataStoreService = game:GetService("DataStoreService")

local ATTEMPTS = 3
local RETRY_SECONDS = 1.5

local Scores = {}

local sessions = {} -- por jugador: { wins, streak, best, canSave }
local pendingSaves = 0

-- GetDataStore da error si el lugar no está publicado
local function openStore(method, name)
	local ok, store = pcall(DataStoreService[method], DataStoreService, name)
	return if ok then store else nil
end

local playerStore = openStore("GetDataStore", "Jugadores_v1")
local topStores = {
	wins = openStore("GetOrderedDataStore", "TopVictorias_v1"),
	best = openStore("GetOrderedDataStore", "TopRachas_v1"),
}

local function try(action)
	local ok, result
	for attempt = 1, ATTEMPTS do
		ok, result = pcall(action)
		if ok then
			return true, result
		end
		if attempt < ATTEMPTS then
			task.wait(RETRY_SECONDS)
		end
	end
	return false, result
end

local function publish(player, session)
	player:SetAttribute("Wins", session.wins)
	player:SetAttribute("Streak", session.streak)
	local leaderstats = player:FindFirstChild("leaderstats")
	if leaderstats then
		leaderstats.Victorias.Value = session.wins
		leaderstats.Racha.Value = session.streak
	end
end

local function save(player, session)
	if not session.canSave then
		return
	end
	local key = tostring(player.UserId)
	local data = { wins = session.wins, streak = session.streak, best = session.best }
	pendingSaves += 1
	task.spawn(function()
		local ok, message = try(function()
			playerStore:SetAsync(key, data)
			if topStores.wins and data.wins > 0 then
				topStores.wins:SetAsync(key, data.wins)
			end
			if topStores.best and data.best > 0 then
				topStores.best:SetAsync(key, data.best)
			end
		end)
		if not ok then
			warn("[Scores] No se pudo guardar a " .. player.Name .. ": " .. tostring(message))
		end
		pendingSaves -= 1
	end)
end

function Scores.load(player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	for _, name in { "Victorias", "Racha" } do
		local value = Instance.new("IntValue")
		value.Name = name
		value.Parent = leaderstats
	end
	leaderstats.Parent = player

	local session = { wins = 0, streak = 0, best = 0, canSave = false }
	sessions[player] = session
	publish(player, session)

	-- Los jugadores de prueba de Studio tienen UserId negativo: no se guardan
	if not playerStore or player.UserId < 1 then
		return
	end
	local ok, data = try(function()
		return playerStore:GetAsync(tostring(player.UserId))
	end)
	if not ok then
		return -- sin poder leer no se guarda, para no borrar lo que ya tenía
	end
	-- Pudo terminar una partida mientras cargaba: se suma a lo guardado
	data = data or {}
	session.wins += data.wins or 0
	session.streak += data.streak or 0
	session.best = math.max(session.best, data.best or 0, session.streak)
	session.canSave = true
	publish(player, session)
end

function Scores.win(player)
	local session = sessions[player]
	if session then
		session.wins += 1
		session.streak += 1
		session.best = math.max(session.best, session.streak)
		publish(player, session)
		save(player, session)
	end
end

function Scores.lose(player)
	local session = sessions[player]
	if session and session.streak > 0 then
		session.streak = 0
		publish(player, session)
		save(player, session)
	end
end

function Scores.unload(player)
	sessions[player] = nil
end

local savedTop = { wins = {}, best = {} }

-- Lee del almacén los mejores de todos los servidores. Tiene límite de consultas por
-- minuto, así que se llama cada cierto tiempo y no en cada partida.
function Scores.fetchTop(count)
	for kind, store in topStores do
		local ok, page = pcall(function()
			return store:GetSortedAsync(false, count):GetCurrentPage()
		end)
		if ok then
			savedTop[kind] = page
		end
	end
end

-- Los mejores en "wins" o "best": lista de { userId, value }, de mayor a menor.
-- Mezcla lo guardado con los de este servidor, que están más al día.
function Scores.top(kind, count)
	local values = {}
	for _, entry in savedTop[kind] do
		values[tonumber(entry.key)] = entry.value
	end
	for player, session in sessions do
		if session[kind] > 0 then
			values[player.UserId] = session[kind]
		end
	end

	local list = {}
	for userId, value in values do
		table.insert(list, { userId = userId, value = value })
	end
	table.sort(list, function(a, b)
		if a.value ~= b.value then
			return a.value > b.value
		end
		return a.userId < b.userId
	end)
	while #list > count do
		table.remove(list)
	end
	return list
end

-- Al apagarse el servidor, espera a que terminen de guardarse las últimas partidas
game:BindToClose(function()
	local deadline = os.clock() + 15
	while pendingSaves > 0 and os.clock() < deadline do
		task.wait(0.1)
	end
end)

return Scores
