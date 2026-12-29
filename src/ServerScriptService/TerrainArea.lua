--!native
-- El terreno de una zona: valle con lago, cordillera, pico principal e islas flotantes.
-- Trabaja en coordenadas locales (la pista 1 empieza en 0, 0) y suma theme.origin al
-- escribir, así todas las zonas usan las mismas cuentas estén donde estén.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Config)

local Material = Enum.Material
local noise = math.noise
local clamp = math.clamp

local VOXEL = 4 -- tamaño fijo de un vóxel de Terrain
local CHUNK = 16 -- columnas por bloque escrito
local WATER_Y = -60 -- múltiplo de 4 para que el lago quede plano
local LAKE_FLOOR_Y = -104
local CENTER_X = 28 -- punto medio entre las dos pistas

-- Hacia donde se pone el sol la cordillera se abre (ver skyBody en Ambience.lua)
local SUN_ANGLE = math.atan2(-0.86, -0.5)

local TerrainArea = { WATER_Y = WATER_Y, CENTER_X = CENTER_X }

local function smoothstep(a, b, x)
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

local function fbm(x, z, layer, octaves)
	local sum, amplitude = 0, 0.5
	for _ = 1, octaves do
		sum += noise(x, z, layer) * amplitude
		x, z, amplitude = x * 2.03 + 17.1, z * 2.03 - 9.7, amplitude * 0.5
	end
	return sum
end

-- Ruido "de crestas": da filos y barrancos en vez de lomas redondas
local function ridged(x, z, layer, octaves)
	local sum, amplitude, previous = 0, 0.5, 1
	for _ = 1, octaves do
		-- El +0.008 redondea un poco la cresta; sin él salen picos como agujas
		local ridge = 1 - math.min(math.sqrt(noise(x, z, layer) ^ 2 + 0.008) * 1.75, 1)
		ridge *= ridge
		sum += ridge * amplitude * previous
		previous = ridge
		x, z, amplitude = x * 2.07 + 31.7, z * 2.07 + 11.3, amplitude * 0.5
	end
	return sum
end

local function newVoxelArrays(sizeX, sizeY, sizeZ)
	local materials, solids, liquids = table.create(sizeX), table.create(sizeX), table.create(sizeX)
	for ix = 1, sizeX do
		materials[ix], solids[ix], liquids[ix] = table.create(sizeY), table.create(sizeY), table.create(sizeY)
		for iy = 1, sizeY do
			materials[ix][iy] = table.create(sizeZ, Material.Air)
			solids[ix][iy] = table.create(sizeZ, 0)
			liquids[ix][iy] = table.create(sizeZ, 0)
		end
	end
	return materials, solids, liquids
end

function TerrainArea.new(theme)
	local trackEndZ = theme.trackEndZ
	local centerZ = math.round(trackEndZ / 2 / VOXEL) * VOXEL
	local originX, originZ = CENTER_X - theme.halfSize, centerZ - theme.halfSize
	local grid = theme.halfSize * 2 / VOXEL
	local seed = (Config.LandscapeSeed + theme.seedShift) * 17.31
	local worldOffset = Vector3.new(theme.origin.X, 0, theme.origin.Z)
	local hero = { x = CENTER_X + theme.hero.x, z = centerZ + theme.hero.z }
	local heights -- [columnaX][columnaZ], con un borde extra para calcular pendientes

	local area = { centerZ = centerZ, trackEndZ = trackEndZ, seed = seed, theme = theme }

	local function writeVoxels(corner, sizeX, sizeY, sizeZ, materials, solids, liquids)
		corner += worldOffset
		local region = Region3.new(corner, corner + Vector3.new(sizeX, sizeY, sizeZ) * VOXEL)
		workspace.Terrain:WriteVoxelChannels(region, VOXEL, {
			SolidMaterial = materials,
			SolidOccupancy = solids,
			LiquidOccupancy = liquids,
		})
	end

	function area.distanceToTracks(x, z)
		local dx = math.max(math.abs(x - CENTER_X) - 28, 0)
		local dz = math.max(z, trackEndZ - z, 0)
		return math.sqrt(dx * dx + dz * dz)
	end
	local distanceToTracks = area.distanceToTracks

	-------------------------------------------------------------------
	-- Forma
	-------------------------------------------------------------------

	-- Agujas de roca que salen del lago
	local seaStacks = {}
	do
		local random = Random.new((Config.LandscapeSeed + theme.seedShift) * 101)
		for i = 1, theme.seaStacks do
			local side = if i % 2 == 0 then 1 else -1
			table.insert(seaStacks, {
				x = CENTER_X + side * random:NextNumber(8, 125),
				z = random:NextNumber(trackEndZ - 70, 10),
				radius = random:NextNumber(11, 20),
				top = random:NextNumber(-46, -16),
			})
		end
	end

	-- El volcán: un cono limpio con cráter
	local function volcanoHeight(distance, x, z)
		local reach = distance / theme.hero.radius
		local height = theme.hero.height * (1 - reach) ^ 1.45 * (1 + 0.16 * noise(x / 60, z / 60, seed + 9))
		local crater = theme.hero.crater
		if distance < crater then
			height -= 60 * smoothstep(0, 1, 1 - distance / crater)
		end
		return height
	end

	local function heightAt(x, z)
		local warpX = x + 70 * noise(x / 240, z / 240, seed + 3.1)
		local warpZ = z + 70 * noise(x / 240, z / 240, seed + 8.7)
		local distance = distanceToTracks(warpX, warpZ)

		-- Fondo del lago -> orilla -> colinas
		local height = LAKE_FLOOR_Y + (WATER_Y + 10 - LAKE_FLOOR_Y) * smoothstep(120, 235, distance)
		height += 10 * fbm(x / 70, z / 70, seed + 1.3, 3)
		height += smoothstep(200, 430, distance) * (62 + 70 * fbm(x / 190, z / 190, seed + 5.5, 4))

		-- Pico principal
		local isVolcano = theme.hero.crater ~= nil
		local heroX, heroZ = warpX - hero.x, warpZ - hero.z
		if isVolcano then
			heroX, heroZ = x - hero.x, z - hero.z
		end
		local heroDistance = math.sqrt(heroX * heroX + heroZ * heroZ)
		local heroReach = 1 - heroDistance / theme.hero.radius

		-- Cordillera, más baja donde se pone el sol y alrededor del volcán
		local angle = math.atan2(z - centerZ, x - CENTER_X) - SUN_ANGLE
		angle = math.atan2(math.sin(angle), math.cos(angle))
		local amount = 1 - 0.86 * math.exp(-(angle / 0.3) ^ 2)
		if isVolcano then
			amount *= 1 - smoothstep(-0.1, 0.35, heroReach)
		end
		local mountains = smoothstep(255, 600, distance)
		if mountains > 0 then
			local ridges = ridged(warpX / 430, warpZ / 430, seed + 2.2, 6)
			height += mountains * amount * (30 + 490 * ridges ^ 1.3)
		end

		if heroReach > 0 then
			if isVolcano then
				height += volcanoHeight(heroDistance, x, z)
			else
				local crags = ridged(warpX / 210, warpZ / 210, seed + 6.4, 5)
				height += theme.hero.height * heroReach ^ 1.5 * (0.72 + 0.62 * crags)
			end
		end

		for _, stack in seaStacks do
			local dx, dz = x - stack.x, z - stack.z
			local reach = math.sqrt(dx * dx + dz * dz) / (stack.radius * (1 + 0.5 * noise(x / 13, z / 13, seed)))
			if reach < 1.6 then
				local top = stack.top + 6 * noise(x / 9, z / 9, seed + 4)
				height = math.max(height, top - (reach ^ 2.6) * 34)
			end
		end

		return height
	end

	-- Cráter y ríos de lava que bajan por el cono
	local function isLavaFlow(x, z)
		local dx, dz = x - hero.x, z - hero.z
		local distance = math.sqrt(dx * dx + dz * dz)
		if distance < theme.hero.crater * 0.72 then
			return true
		end
		if distance > theme.hero.radius * 0.95 then
			return false
		end
		local wobble = 0.35 * noise(x / 45, z / 45, seed + 15)
		local river = noise(dx / distance * 1.5 + wobble, dz / distance * 1.5, seed + 2)
		return math.abs(river) < 0.055
	end

	local function surfaceMaterial(x, y, z, flatness)
		if theme.hero.lava and isLavaFlow(x, z) then
			return theme.hero.lava
		end
		local patch = noise(x / 46, z / 46, seed + 12.5)
		local strata = noise(x / 160, y / 17, z / 160 + seed)
		return theme.surface(y, flatness, patch, strata)
	end

	-------------------------------------------------------------------
	-- Mapa de alturas
	-------------------------------------------------------------------

	-- Altura y "planitud" (1 = llano, 0 = pared) de una columna
	local function sampleColumn(ix, iz)
		local slopeX = (heights[ix + 2][iz + 1] - heights[ix][iz + 1]) / (2 * VOXEL)
		local slopeZ = (heights[ix + 1][iz + 2] - heights[ix + 1][iz]) / (2 * VOXEL)
		return heights[ix + 1][iz + 1], 1 / math.sqrt(1 + slopeX * slopeX + slopeZ * slopeZ)
	end

	function area.sample(x, z)
		local ix = math.floor((x - originX) / VOXEL) + 1
		local iz = math.floor((z - originZ) / VOXEL) + 1
		if ix < 1 or iz < 1 or ix > grid or iz > grid then
			return nil
		end
		return sampleColumn(ix, iz)
	end

	local function buildHeightmap(breathe)
		heights = table.create(grid + 2)
		for ix = 0, grid + 1 do
			local column = table.create(grid + 2)
			local x = originX + (ix - 0.5) * VOXEL
			for iz = 0, grid + 1 do
				column[iz + 1] = heightAt(x, originZ + (iz - 0.5) * VOXEL)
			end
			heights[ix + 1] = column
			breathe()
		end
	end

	local function writeGroundChunk(startX, startZ)
		local sizeX = math.min(CHUNK, grid - startX + 1)
		local sizeZ = math.min(CHUNK, grid - startZ + 1)

		-- Se incluyen las columnas vecinas para no dejar grietas entre bloques
		local lowest, highest = math.huge, -math.huge
		for ix = startX - 1, startX + sizeX do
			for iz = startZ - 1, startZ + sizeZ do
				local height = heights[ix + 1][iz + 1]
				lowest, highest = math.min(lowest, height), math.max(highest, height)
			end
		end

		local bottom = math.floor((lowest - 10) / VOXEL) * VOXEL
		local top = math.ceil((math.max(highest, WATER_Y) + 6) / VOXEL) * VOXEL
		local sizeY = (top - bottom) / VOXEL
		local materials, solids, liquids = newVoxelArrays(sizeX, sizeY, sizeZ)

		for cx = 1, sizeX do
			local x = originX + (startX + cx - 1.5) * VOXEL
			for cz = 1, sizeZ do
				local z = originZ + (startZ + cz - 1.5) * VOXEL
				local height, flatness = sampleColumn(startX + cx - 1, startZ + cz - 1)
				for cy = 1, sizeY do
					local y = bottom + (cy - 0.5) * VOXEL
					local solid = clamp(0.5 + (height - y) * flatness / VOXEL, 0, 1)
					if solid > 0 then
						materials[cx][cy][cz] = surfaceMaterial(x, y, z, flatness)
						solids[cx][cy][cz] = solid
					end
					if solid < 1 and y < WATER_Y then
						if theme.lake then -- lago sólido: lava o hielo
							materials[cx][cy][cz] = theme.lake
							solids[cx][cy][cz] = 1
						else
							liquids[cx][cy][cz] = 1
						end
					end
				end
			end
		end

		writeVoxels(
			Vector3.new(originX + (startX - 1) * VOXEL, bottom, originZ + (startZ - 1) * VOXEL),
			sizeX, sizeY, sizeZ, materials, solids, liquids
		)
	end

	-------------------------------------------------------------------
	-- Islas flotantes
	-------------------------------------------------------------------

	function area.islandCenter(island)
		return Vector3.new(CENTER_X + island.offset, island.y, trackEndZ * island.along)
	end

	-- Devuelve techo y fondo de la isla en ese punto, o nil si está fuera
	function area.islandColumn(island, x, z)
		local center = area.islandCenter(island)
		local dx, dz = x - center.X, z - center.Z
		local distance = math.sqrt(dx * dx + dz * dz)
		local outline = island.radius * (1 + 0.55 * noise(x / 34, z / 34, seed + island.y))
		local reach = distance / outline
		if reach >= 1 then
			return nil
		end
		local top = center.Y + 7 * (1 - reach * reach) + 7 * noise(x / 22, z / 22, seed + 20)
		if island.flatRadius then
			top = center.Y + 3 * noise(x / 22, z / 22, seed + 20) * smoothstep(island.flatRadius, island.flatRadius + 12, distance)
		end
		local spikes = 0.62 + 0.75 * math.abs(noise(x / 11, z / 11, seed + 30)) + 0.3 * noise(x / 25, z / 25, seed + 31)
		local depth = island.radius * (island.depth or 1.5) * (1 - reach) ^ 0.8 * spikes
		return top, center.Y - 1 - depth, reach
	end

	local function writeIsland(island)
		local looks = theme.islandMaterials
		local center = area.islandCenter(island)
		local reachXZ = math.ceil(island.radius * 1.4 / VOXEL) * VOXEL
		local below = math.ceil(island.radius * 2 / VOXEL) * VOXEL
		local corner = Vector3.new(
			math.floor((center.X - reachXZ) / VOXEL) * VOXEL,
			math.max(math.floor((center.Y - below) / VOXEL) * VOXEL, WATER_Y + 2 * VOXEL),
			math.floor((center.Z - reachXZ) / VOXEL) * VOXEL
		)
		local sizeXZ = reachXZ * 2 / VOXEL + 1
		local sizeY = math.ceil((center.Y + 20 - corner.Y) / VOXEL)
		local materials, solids, liquids = newVoxelArrays(sizeXZ, sizeY, sizeXZ)

		for cx = 1, sizeXZ do
			local x = corner.X + (cx - 0.5) * VOXEL
			for cz = 1, sizeXZ do
				local z = corner.Z + (cz - 0.5) * VOXEL
				local top, bottom = area.islandColumn(island, x, z)
				local ground, flatness = area.sample(x, z)
				for cy = 1, sizeY do
					local y = corner.Y + (cy - 0.5) * VOXEL
					-- Esta escritura reemplaza lo que hubiera: se repone la ladera si asoma aquí
					local groundSolid = clamp(0.5 + (ground - y) * flatness / VOXEL, 0, 1)
					if groundSolid > 0 then
						materials[cx][cy][cz] = surfaceMaterial(x, y, z, flatness)
						solids[cx][cy][cz] = groundSolid
					end
					if top then
						local solid = clamp(0.5 + math.min(top - y, (y - bottom) * 0.6) / VOXEL, 0, 1)
						if solid > groundSolid then
							local material = looks.rock
							if y > top - 5 then
								material = looks.top
							elseif y > top - 10 then
								material = looks.soil
							elseif noise(x / 60, y / 12, z / 60) > 0.1 then
								material = looks.vein
							end
							materials[cx][cy][cz] = material
							solids[cx][cy][cz] = solid
						end
					end
				end
			end
		end

		writeVoxels(corner, sizeXZ, sizeY, sizeXZ, materials, solids, liquids)
	end

	function area.toWorld(x, y, z)
		return Vector3.new(x, y, z) + worldOffset
	end

	-- Escribe todo el terreno. breathe() reparte el trabajo entre frames.
	function area.build(breathe)
		buildHeightmap(breathe)
		for startX = 1, grid, CHUNK do
			for startZ = 1, grid, CHUNK do
				writeGroundChunk(startX, startZ)
				breathe()
			end
		end
		for _, island in theme.islands do
			writeIsland(island)
			breathe()
		end
	end

	return area
end

return TerrainArea
