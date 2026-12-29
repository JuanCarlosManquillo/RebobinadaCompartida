-- Rival para quien juega solo. Aquí se decide qué hace el fantasma (saltar, caerse,
-- rebobinar); Ghost.client.lua solo lo dibuja con lo que se anuncia con match.move.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local HOP_SECONDS = 0.7
local FALL_SECONDS = 1.1
local FALL_DEPTH = 45
local OBSTACLE_EXTRA_RISK = 0.08

local Ghost = {}

-- match es lo que Match.lua le deja ver y hacer:
--   track, state, roundId(), isRoundActive(), opponentProgress(), finish(), rewind(path), move(...)
function Ghost.start(match)
	local platforms = match.track.platforms
	local lastIndex = match.track.lastIndex
	local state = match.state
	local random = Random.new()
	local alive = true

	local function footPoint(index)
		local platform = platforms[index]
		return platform.part.Position + Vector3.new(0, platform.size.Y / 2, 0)
	end

	local function isSolid(index)
		return platforms[index].part.CanCollide
	end

	local function placeAt(index)
		state.progress = index
		local point = footPoint(index)
		match.move("Place", point, point, 0)
	end

	local function solidIndexAtOrBefore(index)
		while index > 0 and not isSolid(index) do
			index -= 1
		end
		return math.max(index, 0)
	end

	local function fall(from, toward)
		local bottom = from:Lerp(toward, 0.55) - Vector3.new(0, FALL_DEPTH, 0)
		match.move("Fall", from, bottom, FALL_SECONDS)
		return bottom
	end

	local function playRound(round)
		local function isPlaying()
			return alive and match.roundId() == round and match.isRoundActive()
		end

		local function recover(from, bottom)
			task.wait(FALL_SECONDS * 0.8)
			if not isPlaying() then
				return
			end
			if os.clock() < state.cooldownUntil then
				placeAt(solidIndexAtOrBefore(state.progress - Config.FallPenaltyPlatforms))
				return
			end
			local index = solidIndexAtOrBefore(state.progress)
			match.rewind({ CFrame.new(bottom), CFrame.new(from), CFrame.new(footPoint(index)) })
			task.wait(Config.RewindPlaySeconds)
			if isPlaying() then
				state.progress = index
			end
		end

		placeAt(0)
		while alive and match.roundId() == round and not match.isRoundActive() do
			task.wait(0.1) -- cuenta atrás
		end
		while isPlaying() and match.opponentProgress() == 0 do
			task.wait(0.1) -- no sale hasta que tú salgas
		end

		while isPlaying() do
			-- Afloja si va ganando y aprieta si va perdiendo
			local lead = state.progress - match.opponentProgress()
			task.wait(math.clamp(0.4 + lead * 0.2 + random:NextNumber(-0.15, 0.25), 0.15, 1.6))
			if not isPlaying() then
				return
			end

			local index = state.progress
			local from = footPoint(index)
			local nextIndex = index + 1

			if not isSolid(index) then
				recover(from, fall(from, from)) -- se la robaron bajo los pies
			elseif nextIndex > lastIndex then
				match.move("Hop", from, footPoint(nextIndex), HOP_SECONDS)
				task.wait(HOP_SECONDS)
				if isPlaying() then
					match.finish()
				end
				return
			elseif isSolid(nextIndex) then
				local target = footPoint(nextIndex)
				local risk = Config.GhostFallChance + (if platforms[nextIndex].obstacle then OBSTACLE_EXTRA_RISK else 0)
				if random:NextNumber() < risk then
					recover(from, fall(from, target))
				else
					match.move("Hop", from, target, HOP_SECONDS)
					task.wait(HOP_SECONDS)
					if not isPlaying() then
						return
					end
					state.progress = nextIndex
				end
			end
		end
	end

	task.spawn(function()
		while alive do
			local round = match.roundId()
			playRound(round)
			while alive and match.roundId() == round do
				task.wait(0.1)
			end
		end
	end)

	return function()
		alive = false
		match.move("Hide")
	end
end

return Ghost
