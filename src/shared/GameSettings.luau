-- Numbers that tune the game. Both server and client read them.
return {
	-- A round starts only when at least this many players are in the server
	MinPlayers = 2,
	-- Countdown before each round, in seconds
	IntermissionSeconds = 10,
	-- Length of one round, in seconds
	RoundSeconds = 90,
	-- The first "it" cannot move for this long, so runners can get away
	ItFreezeSeconds = 3,
}
