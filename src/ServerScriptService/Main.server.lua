-- Une todo: crea una partida por nivel, abre el lobby y mueve a cada jugador
-- entre los dos. La mecánica está en Match.lua y los portales en Lobby.lua.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Config)
local Levels = require(ReplicatedStorage.Levels)
local Leaderboard = require(script.Parent.Leaderboard)
local Lobby = require(script.Parent.Lobby)
local Match = require(script.Parent.Match)
local Scores = require(script.Parent.Scores)
local Remotes = ReplicatedStorage.Remotes

local arenas = Instance.new("Folder")
arenas.Name = "Arenas"
arenas.Parent = workspace

local matches = {} -- por id de nivel

local function matchOf(player)
	for _, match in matches do
		if match.has(player) then
			return match
		end
	end
	return nil
end

local function returnToLobby(player)
	player:SetAttribute("Level", nil)
	player:SetAttribute("Track", nil)
	Lobby.place(player)
end

local callbacks = {
	onResult = function(winner, losers, isAgainstGhost)
		if isAgainstGhost and not Config.GhostWinsCount then
			return
		end
		if winner then
			Scores.win(winner)
		end
		for _, player in losers do
			Scores.lose(player)
		end
		task.spawn(Leaderboard.refresh)
	end,
	onFinished = function(players)
		for _, player in players do
			task.spawn(returnToLobby, player)
		end
	end,
}

for _, level in Levels.list do
	matches[level.id] = Match.new(level, arenas, callbacks)
end

Lobby.start({
	isWaiting = function(player)
		return matchOf(player) == nil
	end,
	isFree = function(level)
		return not matches[level.id].isBusy()
	end,
	startMatch = function(level, players)
		matches[level.id].start(players)
	end,
})

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(function(character)
		character:WaitForChild("HumanoidRootPart")
		RunService.Heartbeat:Wait() -- Roblox lo coloca en el SpawnLocation justo después de este evento
		local match = matchOf(player)
		if match then
			match.onCharacterAdded(player)
		end
	end)

	Scores.load(player)
	Leaderboard.refresh()
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

Players.PlayerRemoving:Connect(function(player)
	local match = matchOf(player)
	if match then
		match.remove(player)
	end
	Scores.unload(player)
end)

Remotes.RequestRewind.OnServerEvent:Connect(function(player)
	local match = matchOf(player)
	if match then
		match.requestRewind(player)
	end
end)

Remotes.LeaveMatch.OnServerEvent:Connect(function(player)
	local match = matchOf(player)
	if match then
		match.remove(player)
		returnToLobby(player)
	end
end)

RunService.Heartbeat:Connect(function(deltaTime)
	for _, match in matches do
		match.update(deltaTime)
	end
	Lobby.catchFallen(function(player)
		return matchOf(player) == nil
	end)
end)
