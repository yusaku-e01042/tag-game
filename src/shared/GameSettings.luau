-- Numbers that tune the game. Both server and client read them.
return {
	-- A round starts only when at least this many players are in the server
	MinPlayers = 2,
	-- Countdown before each round (players vote for the round length meanwhile), in seconds
	IntermissionSeconds = 15,
	-- Round lengths players can vote for, in minutes. The first one is used when nobody votes.
	RoundMinuteOptions = { 5, 10, 15 },
	-- The first "it" cannot move for this long, so runners can get away
	ItFreezeSeconds = 3,
}
