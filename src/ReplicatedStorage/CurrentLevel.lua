-- Avisa a los scripts del cliente cuando el jugador entra o sale de un nivel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Levels)

local CurrentLevel = {}

-- callback(level, arena): los datos del nivel y su carpeta, o nil si está en el lobby.
-- Se llama también una vez al empezar.
function CurrentLevel.observe(callback)
	local player = Players.LocalPlayer
	local function update()
		local level = Levels.get(player:GetAttribute("Level"))
		callback(level, level and workspace:WaitForChild("Arenas"):WaitForChild(level.id))
	end
	player:GetAttributeChangedSignal("Level"):Connect(update)
	update()
end

return CurrentLevel
