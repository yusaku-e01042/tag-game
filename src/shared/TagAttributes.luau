-- Attribute names and round phase names shared by server and client scripts.
-- Keeping them in one place prevents typos between files.
return {
	-- String on ReplicatedStorage: the current round phase (one of Phases below)
	RoundPhase = "RoundPhase",
	-- Number on ReplicatedStorage: server time (workspace:GetServerTimeNow()) when the phase ends.
	-- nil while waiting for players.
	PhaseEndsAt = "PhaseEndsAt",
	-- String on ReplicatedStorage: display name of the player who is "it" (nil outside a round)
	ItName = "ItName",
	-- Prefix of number attributes on ReplicatedStorage: votes for each round length,
	-- e.g. "Votes5" = how many players voted for 5 minutes
	VotesPrefix = "Votes",

	-- Boolean on a Player: true while they are "it"
	PlayerIsIt = "IsIt",
	-- Number on a Player: the round length (minutes) they voted for (nil = no vote)
	PlayerVote = "Vote",
	-- Boolean on a Player: true while the "invisible" skill is on
	PlayerInvisible = "Invisible",
	-- Boolean on a Player: true while someone else's "time stop" skill holds them
	PlayerTimeStopped = "TimeStopped",
	-- Number on a Player: server time until which they can see everyone through walls
	PlayerRevealUntil = "RevealUntil",
	-- Prefix of number attributes on a Player: server time when each skill can be used again,
	-- e.g. "ReadyAt_Invisible"
	PlayerSkillReadyPrefix = "ReadyAt_",

	Phases = {
		-- Not enough players in the server
		Waiting = "Waiting",
		-- Countdown before the next round
		Intermission = "Intermission",
		-- A round is running
		Playing = "Playing",
	},
}
