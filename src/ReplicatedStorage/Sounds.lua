-- Música y sonido de ambiente de cada zona. Todos son de la Creator Store de Roblox
-- (APM, Pro Sound Effects y DistroKid). Para cambiar uno: Toolbox > Audio, clic derecho
-- > Copiar ID del recurso.

return {
	Lobby = {
		music = { id = "rbxassetid://1835893953", volume = 0.35 }, -- Explorer
		ambient = { id = "rbxassetid://9112762216", volume = 0.25 }, -- pájaros en el bosque
	},
	-- Mientras esperas dentro del círculo de un portal
	Waiting = {
		music = { id = "rbxassetid://1840907056", volume = 0.4 }, -- Bossa Lounge
		ambient = { id = "rbxassetid://9112762216", volume = 0.15 },
	},
	Clock = {
		music = { id = "rbxassetid://128302967622735", volume = 0.35 }, -- EPIC CHASE SCENE
		ambient = { id = "rbxassetid://9043366221", volume = 0.2 }, -- tictac
	},
	Volcano = {
		music = { id = "rbxassetid://1836101644", volume = 0.4 }, -- Epic Adventure Cartoon Chase
		ambient = { id = "rbxassetid://9125615158", volume = 0.35 }, -- magma burbujeando
	},
	Ice = {
		music = { id = "rbxassetid://93669974952670", volume = 0.4 }, -- Snow All Around
		ambient = { id = "rbxassetid://9114057128", volume = 0.35 }, -- viento con ráfagas
	},
}
