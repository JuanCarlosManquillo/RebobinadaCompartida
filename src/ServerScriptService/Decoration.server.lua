-- Genera los paisajes al arrancar. Los portales del lobby se abren cuando su nivel
-- está listo (atributo "Ready<id>" del Workspace).

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Landscape = require(script.Parent.Landscape)
local Levels = require(ReplicatedStorage.Levels)

local function markReady(name)
	workspace:SetAttribute("Ready" .. name, true)
end

-- Si están todos guardados en el lugar (ver Landscape.preview), no se regeneran
local isSaved = Landscape.isSaved("Lobby")
for _, level in Levels.list do
	isSaved = isSaved and Landscape.isSaved(level.id)
end

if isSaved then
	for _, level in Levels.list do
		markReady(level.id)
	end
else
	Landscape.generateAll(markReady)
end
