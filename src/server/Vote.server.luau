-- Round length voting. During the countdown each player picks one of
-- GameSettings.RoundMinuteOptions; Round.server.luau reads the totals when the round starts.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local voteTime = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("VoteTime") :: RemoteEvent

local Phases = TagAttributes.Phases

local function isOption(minutes: number): boolean
	return table.find(GameSettings.RoundMinuteOptions, minutes) ~= nil
end

-- Counts every player's vote again and writes the totals to ReplicatedStorage
local function recount()
	local counts: { [number]: number } = {}
	for _, player in Players:GetPlayers() do
		local vote = player:GetAttribute(TagAttributes.PlayerVote)
		if typeof(vote) == "number" then
			counts[vote] = (counts[vote] or 0) + 1
		end
	end
	for _, minutes in GameSettings.RoundMinuteOptions do
		ReplicatedStorage:SetAttribute(TagAttributes.VotesPrefix .. minutes, counts[minutes] or 0)
	end
end

local function clearVotes()
	for _, player in Players:GetPlayers() do
		player:SetAttribute(TagAttributes.PlayerVote, nil)
	end
	recount()
end

local function onVote(player: Player, minutes: unknown)
	-- Anything can arrive from a client, so check the type and the value
	if typeof(minutes) ~= "number" or not isOption(minutes) then
		return
	end
	if ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase) ~= Phases.Intermission then
		return
	end
	player:SetAttribute(TagAttributes.PlayerVote, minutes)
	recount()
end

local function onPhaseChanged()
	-- Fresh votes for every countdown
	if ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase) == Phases.Intermission then
		clearVotes()
	end
end

local function onPlayerRemoving(player: Player)
	-- The leaving player is still in the list here, so drop their vote first
	player:SetAttribute(TagAttributes.PlayerVote, nil)
	recount()
end

voteTime.OnServerEvent:Connect(onVote)
ReplicatedStorage:GetAttributeChangedSignal(TagAttributes.RoundPhase):Connect(onPhaseChanged)
Players.PlayerRemoving:Connect(onPlayerRemoving)
recount()
