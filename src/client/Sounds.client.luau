-- Sound effects, played only on this screen (ids: Shared.SoundIds):
--   round start whistle, round end buzzer, a slap when someone gets tagged,
--   and a sound when you use a skill or when someone stops time on you.
local ContentProvider = game:GetService("ContentProvider")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local SkillDefinitions = require(ReplicatedStorage.Shared.SkillDefinitions)
local SoundIds = require(ReplicatedStorage.Shared.SoundIds)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local VOLUME = 0.5

local Phases = TagAttributes.Phases
local player = Players.LocalPlayer

-- Sound objects live in a folder so they load once and can be played many times
local folder = Instance.new("Folder")
folder.Name = "TagSounds"
folder.Parent = SoundService

local function makeSound(name: string, soundId: string): Sound
	local sound = Instance.new("Sound")
	sound.Name = name
	sound.SoundId = soundId
	sound.Volume = VOLUME
	sound.Parent = folder
	return sound
end

local roundStartSound = makeSound("RoundStart", SoundIds.RoundStart)
local roundEndSound = makeSound("RoundEnd", SoundIds.RoundEnd)
local taggedSound = makeSound("Tagged", SoundIds.Tagged)

-- skill id -> its sound
local skillSounds: { [string]: Sound } = {}
for _, skill in SkillDefinitions do
	local soundId = SoundIds.Skills[skill.id]
	if soundId then
		skillSounds[skill.id] = makeSound(skill.id, soundId)
	else
		warn(`[Sounds] no sound for skill "{skill.id}"`)
	end
end

-- Load them now, so the first play is not late or silent
task.spawn(function()
	ContentProvider:PreloadAsync(folder:GetChildren())
end)

local function play(sound: Sound)
	-- PlayLocalSound plays it once, without a position (same volume everywhere)
	SoundService:PlayLocalSound(sound)
end

-- Round start / end --------------------------------------------------------------
local lastPhase = ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase)
ReplicatedStorage:GetAttributeChangedSignal(TagAttributes.RoundPhase):Connect(function()
	local phase = ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase)
	if phase == Phases.Playing then
		play(roundStartSound)
	elseif lastPhase == Phases.Playing then
		play(roundEndSound)
	end
	lastPhase = phase
end)

-- Tags ------------------------------------------------------------------------------
-- The first "it" is chosen just before the round starts, so only changes during
-- a round are real tags. lastPhase (not the attribute itself) is used because both
-- changes can arrive together; lastPhase is still the old phase when this runs.
local function watchTags(other: Player)
	other:GetAttributeChangedSignal(TagAttributes.PlayerIsIt):Connect(function()
		if other:GetAttribute(TagAttributes.PlayerIsIt) == true and lastPhase == Phases.Playing then
			play(taggedSound)
		end
	end)
end

for _, other in Players:GetPlayers() do
	watchTags(other)
end
Players.PlayerAdded:Connect(watchTags)

-- Skills ----------------------------------------------------------------------------
-- The server sets "ReadyAt_<id>" when your skill really starts (cooldown passed),
-- so a press that the server refused makes no sound
for skillId, sound in skillSounds do
	local attribute = TagAttributes.PlayerSkillReadyPrefix .. skillId
	player:GetAttributeChangedSignal(attribute):Connect(function()
		if typeof(player:GetAttribute(attribute)) == "number" then
			play(sound)
		end
	end)
end

-- Someone else stopped time: you hear it too
local timeStopSound = skillSounds.TimeStop
player:GetAttributeChangedSignal(TagAttributes.PlayerTimeStopped):Connect(function()
	if timeStopSound and player:GetAttribute(TagAttributes.PlayerTimeStopped) == true then
		play(timeStopSound)
	end
end)
