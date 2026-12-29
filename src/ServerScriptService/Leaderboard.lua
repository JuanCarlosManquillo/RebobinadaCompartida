-- La tabla de puntuaciones de la plaza: más victorias y mejores rachas.

local Players = game:GetService("Players")

local Scores = require(script.Parent.Scores)

local ROWS = 8
local REFRESH_SECONDS = 60

local BOARD_COLOR = Color3.fromRGB(40, 36, 56)
local GOLD = Color3.fromRGB(255, 196, 84)
local ORANGE = Color3.fromRGB(255, 140, 70)
local WHITE = Color3.new(1, 1, 1)
local PLACE_COLORS = { GOLD, Color3.fromRGB(214, 222, 236), Color3.fromRGB(224, 150, 96) }

local Leaderboard = {}

local columns = {} -- { kind, format, rows }
local names = {} -- por UserId

local function newLabel(parent, text, position, size, color, font, alignment)
	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Position = position
	label.Size = size
	label.Font = font
	label.TextScaled = true
	label.TextColor3 = color
	label.TextXAlignment = alignment
	label.Text = text
	label.Parent = parent
	return label
end

local function buildColumn(surface, x, title, color, kind, format)
	newLabel(surface, title, UDim2.fromScale(x, 0.17), UDim2.fromScale(0.43, 0.09), color, Enum.Font.GothamBold, Enum.TextXAlignment.Left)
	local column = { kind = kind, format = format, rows = {} }
	for i = 1, ROWS do
		local y = 0.28 + (i - 1) * 0.085
		local rowColor = PLACE_COLORS[i] or WHITE
		column.rows[i] = {
			name = newLabel(surface, "", UDim2.fromScale(x, y), UDim2.fromScale(0.32, 0.066), rowColor, Enum.Font.GothamMedium, Enum.TextXAlignment.Left),
			value = newLabel(surface, "", UDim2.fromScale(x + 0.33, y), UDim2.fromScale(0.1, 0.066), rowColor, Enum.Font.GothamBold, Enum.TextXAlignment.Right),
		}
	end
	table.insert(columns, column)
end

function Leaderboard.build(parent, cframe)
	local board = Instance.new("Part")
	board.Name = "Leaderboard"
	board.Anchored = true
	board.Size = Vector3.new(24, 15, 1)
	board.CFrame = cframe
	board.Color = BOARD_COLOR
	board.Material = Enum.Material.SmoothPlastic
	board.Parent = parent

	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Front
	surface.CanvasSize = Vector2.new(1200, 750)
	surface.LightInfluence = 0
	surface.Parent = board
	newLabel(surface, "MEJORES JUGADORES", UDim2.fromScale(0.05, 0.03), UDim2.fromScale(0.9, 0.12), WHITE, Enum.Font.GothamBlack, Enum.TextXAlignment.Center)
	buildColumn(surface, 0.04, "MÁS VICTORIAS", GOLD, "wins", "%d")
	buildColumn(surface, 0.53, "MEJOR RACHA", ORANGE, "best", "🔥 %d")
end

local function nameOf(userId)
	if not names[userId] then
		local player = Players:GetPlayerByUserId(userId)
		if player then
			names[userId] = player.Name
		else
			local ok, name = pcall(Players.GetNameFromUserIdAsync, Players, userId)
			if not ok then
				return "Jugador"
			end
			names[userId] = name
		end
	end
	return names[userId]
end

-- Vuelve a escribir la tabla con lo último que se sabe
function Leaderboard.refresh()
	for _, column in columns do
		local top = Scores.top(column.kind, ROWS)
		for i, row in column.rows do
			local entry = top[i]
			row.name.Text = if entry then i .. ". " .. nameOf(entry.userId) else i .. ". ---"
			row.value.Text = if entry then string.format(column.format, entry.value) else ""
		end
	end
end

function Leaderboard.start()
	task.spawn(function()
		while true do
			Scores.fetchTop(ROWS)
			Leaderboard.refresh()
			task.wait(REFRESH_SECONDS)
		end
	end)
end

return Leaderboard
