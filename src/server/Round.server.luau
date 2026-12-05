-- The round loop of the tag game:
-- wait for players -> countdown (players vote for the round length) -> round (one random player is "it",
-- touching someone passes "it" on) -> when time runs out, "it" loses and
-- everyone else gets +1 "逃げ切り" on the player list.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce") :: RemoteEvent

-- How close (in studs) "it" must get to someone to tag them
local TAG_DISTANCE = 5
-- After a tag, the new "it" must wait this long before tagging (no instant tag-back)
local TAG_COOLDOWN_SECONDS = 2
local RUNNER_SPEED = 16
local IT_SPEED = 18
local IT_COLOR = Color3.fromRGB(255, 60, 60)
local HIGHLIGHT_NAME = "ItHighlight"
local WINS_STAT_NAME = "逃げ切り"
local PLAYER_CHECK_SECONDS = 1

local Phases = TagAttributes.Phases

local currentIt: Player? = nil
-- Server time until which "it" cannot tag anyone
local canTagAt = 0
-- Server time until which "it" cannot move (start of the round)
local frozenUntil = 0

local function now(): number
	return workspace:GetServerTimeNow()
end

local function hasEnoughPlayers(): boolean
	return #Players:GetPlayers() >= GameSettings.MinPlayers
end

local function setPhase(phase: string, seconds: number?)
	ReplicatedStorage:SetAttribute(TagAttributes.RoundPhase, phase)
	ReplicatedStorage:SetAttribute(TagAttributes.PhaseEndsAt, if seconds then now() + seconds else nil)
end

-- Returns the root part of a living character, or nil
local function getRootPart(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	return character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

-- Red outline and speed for "it", normal look and speed for everyone else
local function applyRoleToCharacter(player: Player)
	local character = player.Character
	if not character then
		return
	end

	local isIt = player == currentIt
	local highlight = character:FindFirstChild(HIGHLIGHT_NAME)
	if isIt and not highlight then
		local newHighlight = Instance.new("Highlight")
		newHighlight.Name = HIGHLIGHT_NAME
		newHighlight.FillColor = IT_COLOR
		newHighlight.OutlineColor = IT_COLOR
		-- Hidden behind walls, so hiding in the building works (the "reveal" skill shows everyone)
		newHighlight.DepthMode = Enum.HighlightDepthMode.Occluded
		newHighlight.Parent = character
		highlight = newHighlight
	elseif not isIt and highlight then
		highlight:Destroy()
		highlight = nil
	end
	-- The red outline would give away an invisible "it"
	if highlight and highlight:IsA("Highlight") then
		highlight.Enabled = player:GetAttribute(TagAttributes.PlayerInvisible) ~= true
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid then
		return
	end
	if not isIt then
		humanoid.WalkSpeed = RUNNER_SPEED
	elseif now() < frozenUntil then
		humanoid.WalkSpeed = 0
	else
		humanoid.WalkSpeed = IT_SPEED
	end
end

local function setIt(newIt: Player?)
	local oldIt = currentIt
	currentIt = newIt

	if oldIt and oldIt.Parent then
		oldIt:SetAttribute(TagAttributes.PlayerIsIt, nil)
		applyRoleToCharacter(oldIt)
	end
	if newIt then
		newIt:SetAttribute(TagAttributes.PlayerIsIt, true)
		applyRoleToCharacter(newIt)
	end

	ReplicatedStorage:SetAttribute(TagAttributes.ItName, if newIt then newIt.DisplayName else nil)
	-- A frozen "it" must not tag anyone either
	canTagAt = math.max(now() + TAG_COOLDOWN_SECONDS, frozenUntil)
end

local function pickRandomPlayer(): Player?
	local players = Players:GetPlayers()
	if #players == 0 then
		return nil
	end
	return players[math.random(#players)]
end

-- Called every frame during a round: did "it" touch anyone?
local function checkTag()
	local it = currentIt
	if not it or now() < canTagAt then
		return
	end
	-- An "it" held by someone's "time stop" skill cannot tag
	if it:GetAttribute(TagAttributes.PlayerTimeStopped) == true then
		return
	end
	local itRoot = getRootPart(it)
	if not itRoot then
		return
	end

	for _, player in Players:GetPlayers() do
		if player == it then
			continue
		end
		local root = getRootPart(player)
		if root and (root.Position - itRoot.Position).Magnitude <= TAG_DISTANCE then
			setIt(player)
			announce:FireAllClients(`{it.DisplayName} が {player.DisplayName} をタッチ！`)
			return
		end
	end
end

local function addWin(player: Player)
	local leaderstats = player:FindFirstChild("leaderstats")
	local wins = leaderstats and leaderstats:FindFirstChild(WINS_STAT_NAME)
	if wins and wins:IsA("IntValue") then
		wins.Value += 1
	end
end

-- Round length (seconds) with the most votes. Ties are broken at random; no votes = the first option.
local function pickRoundSeconds(): number
	local options = GameSettings.RoundMinuteOptions
	local best: { number } = {}
	local bestVotes = 0
	for _, minutes in options do
		local votes = ReplicatedStorage:GetAttribute(TagAttributes.VotesPrefix .. minutes)
		local count = if typeof(votes) == "number" then votes else 0
		if count > bestVotes then
			best = { minutes }
			bestVotes = count
		elseif count == bestVotes and count > 0 then
			table.insert(best, minutes)
		end
	end
	local minutes = if #best > 0 then best[math.random(#best)] else options[1]
	return minutes * 60
end

-- Waits for the current phase to end. Returns false if players left and it was cut short.
local function waitPhase(seconds: number): boolean
	local endsAt = now() + seconds
	while now() < endsAt do
		if not hasEnoughPlayers() then
			return false
		end
		task.wait(PLAYER_CHECK_SECONDS)
	end
	return true
end

local function playRound(roundSeconds: number)
	local firstIt = pickRandomPlayer()
	if not firstIt then
		return
	end

	frozenUntil = now() + GameSettings.ItFreezeSeconds
	setIt(firstIt)
	announce:FireAllClients(
		`制限時間 {roundSeconds // 60} 分。鬼は {firstIt.DisplayName}！{GameSettings.ItFreezeSeconds}秒後に動き出すよ`
	)
	task.delay(GameSettings.ItFreezeSeconds, function()
		-- End the freeze here instead of comparing clocks, which may differ slightly
		frozenUntil = 0
		if currentIt then
			applyRoleToCharacter(currentIt)
		end
	end)

	setPhase(Phases.Playing, roundSeconds)
	local endsAt = now() + roundSeconds
	while now() < endsAt do
		if not hasEnoughPlayers() then
			setIt(nil)
			announce:FireAllClients("人数が足りなくなったので、ラウンド中止")
			return
		end
		if not currentIt then
			-- "it" left the game; pick someone else
			local newIt = pickRandomPlayer()
			setIt(newIt)
			if newIt then
				announce:FireAllClients(`鬼がいなくなったので、新しい鬼は {newIt.DisplayName}！`)
			end
		end
		checkTag()
		RunService.Heartbeat:Wait()
	end

	local loser = currentIt
	setIt(nil)
	for _, player in Players:GetPlayers() do
		if player ~= loser then
			addWin(player)
		end
	end
	if loser then
		announce:FireAllClients(`時間切れ！最後の鬼は {loser.DisplayName}。ほかのみんなは逃げ切り！`)
	end
end

local function runGameLoop()
	while true do
		setPhase(Phases.Waiting)
		while not hasEnoughPlayers() do
			task.wait(PLAYER_CHECK_SECONDS)
		end

		setPhase(Phases.Intermission, GameSettings.IntermissionSeconds)
		if not waitPhase(GameSettings.IntermissionSeconds) then
			continue
		end

		playRound(pickRoundSeconds())
	end
end

local function onCharacterAdded(player: Player, character: Model)
	-- The Humanoid may not exist yet the moment the character appears
	character:WaitForChild("Humanoid")
	applyRoleToCharacter(player)
end

local function onPlayerAdded(player: Player)
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	local wins = Instance.new("IntValue")
	wins.Name = WINS_STAT_NAME
	wins.Parent = leaderstats
	leaderstats.Parent = player

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	-- Hide or show the red outline when the "invisible" skill turns on or off
	player:GetAttributeChangedSignal(TagAttributes.PlayerInvisible):Connect(function()
		applyRoleToCharacter(player)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	if player == currentIt then
		-- The round loop sees currentIt == nil and picks a new "it"
		currentIt = nil
		ReplicatedStorage:SetAttribute(TagAttributes.ItName, nil)
	end
end

for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)
task.spawn(runGameLoop)
