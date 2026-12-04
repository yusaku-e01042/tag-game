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
	-- Boolean on a Player: true while they are "it"
	PlayerIsIt = "IsIt",

	Phases = {
		-- Not enough players in the server
		Waiting = "Waiting",
		-- Countdown before the next round
		Intermission = "Intermission",
		-- A round is running
		Playing = "Playing",
	},
}
