-- The skills every player can use during a round. Server and client read this list.
export type Skill = {
	-- Used in remotes and attribute names; never shown to players
	id: string,
	-- Shown on the button
	name: string,
	-- Keyboard key that uses the skill (buttons work too, for phones)
	key: Enum.KeyCode,
	-- How long the effect lasts, in seconds
	durationSeconds: number,
	-- Wait time before the skill can be used again, counted from when it was used
	cooldownSeconds: number,
}

local skills: { Skill } = {
	{
		-- Your character becomes see-through (you can still be tagged)
		id = "Invisible",
		name = "消える",
		key = Enum.KeyCode.Q,
		durationSeconds = 5,
		cooldownSeconds = 30,
	},
	{
		-- Everyone else stops moving
		id = "TimeStop",
		name = "時を止める",
		key = Enum.KeyCode.E,
		durationSeconds = 3,
		cooldownSeconds = 60,
	},
	{
		-- You see every other player through walls
		id = "Reveal",
		name = "場所がわかる",
		key = Enum.KeyCode.R,
		durationSeconds = 5,
		cooldownSeconds = 30,
	},
}

return skills
