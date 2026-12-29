return {
	RewindHistorySeconds = 3,
	RewindCooldown = 7,
	RewindPlaySeconds = 0.8, -- cuánto dura la animación de rebobinar
	WarningSeconds = 1,
	PlatformRespawnSeconds = 3,
	FallPenaltyPlatforms = 3, -- plataformas que retrocedes si caes sin rebobinar
	FallGraceSeconds = 1, -- tiempo para pulsar R mientras caes
	CrackSeconds = 1.1, -- lo que aguanta el hielo claro desde que lo pisas

	WinsToWinMatch = 3,
	CountdownSeconds = 3, -- "3, 2, 1" al empezar cada ronda

	-- Lobby
	PairCountdownSeconds = 3, -- desde que hay dos personas en el portal
	SoloWaitSeconds = 12, -- si nadie llega, empiezas contra el fantasma

	GhostEnabled = true, -- false = siempre hay que esperar a otra persona
	GhostFallChance = 0.07, -- 0 = no se cae nunca, 1 = se cae siempre
	GhostWinsCount = true, -- false = contra el fantasma no se suman victorias ni racha

	LandscapeSeed = 1, -- cambia el número y salen otras montañas

	RewindSoundId = "rbxassetid://12222208",
	DestroySoundId = "rbxassetid://12222218",
	VictorySoundId = "rbxasset://sounds/electronicpingshort.wav",
}
