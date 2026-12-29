-- Copias translúcidas de un personaje: la estela del rebobinado y el rival fantasma.

local GhostModel = {}

local REMOVED_CLASSES = { "LuaSourceContainer", "Decal", "SurfaceAppearance", "Clothing", "ShirtGraphic", "ForceField", "Sound", "LayerCollector" }

local function shouldRemove(instance)
	for _, className in REMOVED_CLASSES do
		if instance:IsA(className) then
			return true
		end
	end
	return false
end

-- Devuelve la copia sin Parent, o nil si el personaje todavía no está listo
function GhostModel.copy(character, color, transparency)
	if not character:FindFirstChild("HumanoidRootPart") then
		return nil
	end
	character.Archivable = true -- los personajes vienen con esto apagado y Clone daría nil
	local copy = character:Clone()

	for _, instance in copy:GetDescendants() do
		if shouldRemove(instance) then
			instance:Destroy()
		elseif instance:IsA("BasePart") then
			instance.CanCollide = false
			instance.CanTouch = false
			instance.CanQuery = false
			instance.CastShadow = false
			instance.Color = color
			instance.Material = Enum.Material.Neon
			if instance:IsA("MeshPart") then
				instance.TextureID = ""
			end
			if instance.Transparency < 1 then
				instance.Transparency = transparency
			end
		elseif instance:IsA("SpecialMesh") then
			instance.TextureId = ""
		end
	end
	return copy
end

return GhostModel
