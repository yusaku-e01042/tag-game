-- Skills players can use during a round (list: Shared.SkillDefinitions).
-- The server checks the cooldown, then turns the effect on with attributes:
--   Invisible: Player "Invisible" = true. Every client hides that character (Skills.client.luau).
--   TimeStop:  everyone else's root part is anchored, and "TimeStopped" = true for their screen tint.
--   Reveal:    Player "RevealUntil" = end time. Only that player's client shows everyone through walls.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SkillDefinitions = require(ReplicatedStorage.Shared.SkillDefinitions)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local useSkill = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UseSkill") :: RemoteEvent

local Phases = TagAttributes.Phases

local skillsById: { [string]: SkillDefinitions.Skill } = {}
for _, skill in SkillDefinitions do
	skillsById[skill.id] = skill
end

-- Each effect gets a new number when it starts. A timer only turns the effect off
-- if no newer effect started meanwhile (same idea as toastVersion in the HUD).
local invisibleVersion: { [Player]: number } = {}
local timeStopVersion: { [Player]: number } = {}

local function now(): number
	return workspace:GetServerTimeNow()
end

local function isPlaying(): boolean
	return ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase) == Phases.Playing
end

local function getHumanoid(player: Player): Humanoid?
	local character = player.Character
	return if character then character:FindFirstChildOfClass("Humanoid") else nil
end

local function getRootPart(player: Player): BasePart?
	local character = player.Character
	return if character then character:FindFirstChild("HumanoidRootPart") :: BasePart? else nil
end

local function bumpVersion(versions: { [Player]: number }, player: Player): number
	local version = (versions[player] or 0) + 1
	versions[player] = version
	return version
end

local function setInvisible(player: Player, on: boolean)
	player:SetAttribute(TagAttributes.PlayerInvisible, if on then true else nil)
	-- Also hide the name above the head
	local humanoid = getHumanoid(player)
	if humanoid then
		humanoid.DisplayDistanceType = if on
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
	end
end

local function setTimeStopped(player: Player, on: boolean)
	player:SetAttribute(TagAttributes.PlayerTimeStopped, if on then true else nil)
	-- An anchored root part cannot move, whatever the player's own computer says
	local root = getRootPart(player)
	if root then
		root.Anchored = on
	end
end

local function startInvisible(player: Player, seconds: number)
	local version = bumpVersion(invisibleVersion, player)
	setInvisible(player, true)
	task.delay(seconds, function()
		if invisibleVersion[player] == version and player.Parent then
			setInvisible(player, false)
		end
	end)
end

local function startTimeStop(user: Player, seconds: number)
	for _, player in Players:GetPlayers() do
		if player == user then
			continue
		end
		local version = bumpVersion(timeStopVersion, player)
		setTimeStopped(player, true)
		task.delay(seconds, function()
			if timeStopVersion[player] == version and player.Parent then
				setTimeStopped(player, false)
			end
		end)
	end
end

local function activate(player: Player, skill: SkillDefinitions.Skill)
	if skill.id == "Invisible" then
		startInvisible(player, skill.durationSeconds)
	elseif skill.id == "TimeStop" then
		startTimeStop(player, skill.durationSeconds)
	elseif skill.id == "Reveal" then
		player:SetAttribute(TagAttributes.PlayerRevealUntil, now() + skill.durationSeconds)
	else
		warn(`[Skills] no effect for skill "{skill.id}"`)
	end
end

local function onUseSkill(player: Player, skillId: unknown)
	-- Anything can arrive from a client, so check the type and the value
	if typeof(skillId) ~= "string" then
		return
	end
	local skill = skillsById[skillId]
	if not skill or not isPlaying() then
		return
	end
	-- A stopped player cannot act until time moves again
	if player:GetAttribute(TagAttributes.PlayerTimeStopped) == true then
		return
	end

	local readyAttribute = TagAttributes.PlayerSkillReadyPrefix .. skill.id
	local readyAt = player:GetAttribute(readyAttribute)
	if typeof(readyAt) == "number" and now() < readyAt then
		return
	end
	player:SetAttribute(readyAttribute, now() + skill.cooldownSeconds)
	activate(player, skill)
end

-- Turns off every effect on a player (round over, or a new character)
local function clearEffects(player: Player)
	bumpVersion(invisibleVersion, player)
	bumpVersion(timeStopVersion, player)
	setInvisible(player, false)
	setTimeStopped(player, false)
	player:SetAttribute(TagAttributes.PlayerRevealUntil, nil)
end

local function onPhaseChanged()
	for _, player in Players:GetPlayers() do
		clearEffects(player)
		-- Every round starts with all skills ready
		for _, skill in SkillDefinitions do
			player:SetAttribute(TagAttributes.PlayerSkillReadyPrefix .. skill.id, nil)
		end
	end
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function()
		-- The new body starts normal: not invisible and not stopped
		clearEffects(player)
	end)
end

local function onPlayerRemoving(player: Player)
	invisibleVersion[player] = nil
	timeStopVersion[player] = nil
end

for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
useSkill.OnServerEvent:Connect(onUseSkill)
ReplicatedStorage:GetAttributeChangedSignal(TagAttributes.RoundPhase):Connect(onPhaseChanged)
