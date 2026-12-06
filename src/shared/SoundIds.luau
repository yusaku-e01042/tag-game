-- Sound effects (free Roblox Creator Store sounds by Pro Sound Effects).
-- Change an id here to swap a sound; the numbers come from the store page URL.
local SoundIds = {
	RoundStart = "rbxassetid://9118113825", -- Referee Whistle 2
	RoundEnd = "rbxassetid://9119561249", -- Stadium Buzzer 2
	Tagged = "rbxassetid://9113511790", -- Body Hit Slap 9

	-- One per skill id in SkillDefinitions
	Skills = {
		Invisible = "rbxassetid://9125647212", -- Magic Whooshes Pass Bys Metallic Shimmering
		TimeStop = "rbxassetid://9117869243", -- Power Down 1
		Reveal = "rbxassetid://9125981410", -- Spaceship Sonar Low And High Pitch
	} :: { [string]: string },
}

return SoundIds
