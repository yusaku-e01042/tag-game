-- Skill buttons (also keys Q / E / R) and the effects that only show on screens:
--   Invisible: hides invisible players' bodies; your own body turns see-through for you
--   TimeStop:  a blue tint while you are stopped
--   Reveal:    yellow outlines through walls on every other player while it lasts
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local SkillDefinitions = require(ReplicatedStorage.Shared.SkillDefinitions)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local useSkill = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("UseSkill") :: RemoteEvent

local BUTTON_WIDTH = 150
local BUTTON_HEIGHT = 36
local BUTTON_GAP = 8
local BUTTON_TEXT_SIZE = 15
local NOTICE_TEXT_SIZE = 26
local READY_COLOR = Color3.fromRGB(70, 120, 220)
local WAIT_COLOR = Color3.fromRGB(80, 80, 80)
local STOP_TINT_COLOR = Color3.fromRGB(80, 140, 255)
local STOP_TINT_TRANSPARENCY = 0.7
local REVEAL_COLOR = Color3.fromRGB(255, 220, 0)
-- How see-through your own body looks to you while you are invisible (1 = gone)
local SELF_INVISIBLE_TRANSPARENCY = 0.6
local OTHERS_INVISIBLE_TRANSPARENCY = 1
local REVEAL_FOLDER_NAME = "RevealHighlights"

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "SkillUi"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

-- Blue tint over the whole screen while time is stopped for you
local stopTint = Instance.new("TextLabel")
stopTint.Name = "TimeStopTint"
stopTint.Size = UDim2.fromScale(1, 1)
stopTint.BackgroundColor3 = STOP_TINT_COLOR
stopTint.BackgroundTransparency = STOP_TINT_TRANSPARENCY
stopTint.TextColor3 = Color3.new(1, 1, 1)
stopTint.TextStrokeTransparency = 0.3
stopTint.Font = Enum.Font.GothamBold
stopTint.TextSize = NOTICE_TEXT_SIZE
stopTint.Text = "時が止まっている…"
stopTint.Visible = false
stopTint.Parent = screenGui

local panel = Instance.new("Frame")
panel.Name = "Buttons"
panel.Size = UDim2.fromOffset(BUTTON_WIDTH, #SkillDefinitions * (BUTTON_HEIGHT + BUTTON_GAP))
-- Bottom right, above the phone jump button area
panel.Position = UDim2.new(1, -16, 1, -180)
panel.AnchorPoint = Vector2.new(1, 1)
panel.BackgroundTransparency = 1
panel.Visible = false
panel.Parent = screenGui

local function now(): number
	return workspace:GetServerTimeNow()
end

local function isPlaying(): boolean
	return ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase) == TagAttributes.Phases.Playing
end

-- Seconds until the skill can be used again (0 = ready)
local function cooldownLeft(skill: SkillDefinitions.Skill): number
	local readyAt = player:GetAttribute(TagAttributes.PlayerSkillReadyPrefix .. skill.id)
	if typeof(readyAt) ~= "number" then
		return 0
	end
	return math.max(0, math.ceil(readyAt - now()))
end

-- Buttons -----------------------------------------------------------------------
local buttons: { [string]: TextButton } = {}
local skillByKey: { [Enum.KeyCode]: SkillDefinitions.Skill } = {}

for index, skill in SkillDefinitions do
	local button = Instance.new("TextButton")
	button.Name = skill.id
	button.Size = UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT)
	button.Position = UDim2.fromOffset(0, (index - 1) * (BUTTON_HEIGHT + BUTTON_GAP))
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = BUTTON_TEXT_SIZE
	button.Parent = panel
	button.Activated:Connect(function()
		useSkill:FireServer(skill.id)
	end)
	buttons[skill.id] = button
	skillByKey[skill.key] = skill
end

UserInputService.InputBegan:Connect(function(input: InputObject, gameProcessed: boolean)
	-- gameProcessed is true while typing in the chat box and similar
	if gameProcessed then
		return
	end
	local skill = skillByKey[input.KeyCode]
	if skill and isPlaying() then
		useSkill:FireServer(skill.id)
	end
end)

local function updateButtons()
	panel.Visible = isPlaying()
	if not panel.Visible then
		return
	end
	for _, skill in SkillDefinitions do
		local button = buttons[skill.id]
		local left = cooldownLeft(skill)
		-- KeyCode.Q.Name is "Q"
		local label = `[{skill.key.Name}] {skill.name}`
		button.Text = if left > 0 then `{label} {left}` else label
		button.BackgroundColor3 = if left > 0 then WAIT_COLOR else READY_COLOR
	end
end

-- Invisible -----------------------------------------------------------------------
-- LocalTransparencyModifier only changes how a part looks on this screen.
-- Other players' characters we hid, so we can show them again when the skill ends.
local hiddenCharacters: { [Model]: boolean } = {}
-- Your own body's values from before the skill. The camera scripts also change them
-- (your body is hidden in first person), so we put back exactly what was there.
local savedSelfParts: { [BasePart]: number } = {}
local savedSelfDecals: { [Decal]: number } = {}
local selfHidden = false

local function setCharacterLocalTransparency(character: Model, value: number)
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") or descendant:IsA("Decal") then
			descendant.LocalTransparencyModifier = value
		end
	end
end

local function hideSelf(character: Model)
	for _, descendant in character:GetDescendants() do
		if descendant:IsA("BasePart") then
			if savedSelfParts[descendant] == nil then
				savedSelfParts[descendant] = descendant.LocalTransparencyModifier
			end
			-- Never less see-through than the camera wants (first person hides it completely)
			descendant.LocalTransparencyModifier =
				math.max(savedSelfParts[descendant], SELF_INVISIBLE_TRANSPARENCY)
		elseif descendant:IsA("Decal") then
			if savedSelfDecals[descendant] == nil then
				savedSelfDecals[descendant] = descendant.LocalTransparencyModifier
			end
			descendant.LocalTransparencyModifier =
				math.max(savedSelfDecals[descendant], SELF_INVISIBLE_TRANSPARENCY)
		end
	end
	selfHidden = true
end

local function showSelf()
	for part, value in savedSelfParts do
		part.LocalTransparencyModifier = value
	end
	for decal, value in savedSelfDecals do
		decal.LocalTransparencyModifier = value
	end
	table.clear(savedSelfParts)
	table.clear(savedSelfDecals)
	selfHidden = false
end

local function updateInvisible()
	local myCharacter = player.Character
	if myCharacter and player:GetAttribute(TagAttributes.PlayerInvisible) == true then
		hideSelf(myCharacter)
	elseif selfHidden then
		showSelf()
	end

	local stillHidden: { [Model]: boolean } = {}
	for _, other in Players:GetPlayers() do
		local character = other.Character
		if other ~= player and character and other:GetAttribute(TagAttributes.PlayerInvisible) == true then
			setCharacterLocalTransparency(character, OTHERS_INVISIBLE_TRANSPARENCY)
			stillHidden[character] = true
		end
	end
	-- Show again the ones whose skill just ended
	for character in hiddenCharacters do
		if not stillHidden[character] and character.Parent then
			setCharacterLocalTransparency(character, 0)
		end
	end
	hiddenCharacters = stillHidden
end

-- Reveal ---------------------------------------------------------------------------
-- Outlines live in the camera, which exists only on this screen
local revealFolder = Instance.new("Folder")
revealFolder.Name = REVEAL_FOLDER_NAME
revealFolder.Parent = workspace.CurrentCamera

-- character -> its outline
local revealHighlights: { [Model]: Highlight } = {}

local function isRevealing(): boolean
	local revealUntil = player:GetAttribute(TagAttributes.PlayerRevealUntil)
	return typeof(revealUntil) == "number" and now() < revealUntil
end

local function updateReveal()
	local wanted: { [Model]: boolean } = {}
	if isRevealing() then
		for _, other in Players:GetPlayers() do
			if other ~= player and other.Character then
				wanted[other.Character] = true
			end
		end
	end

	for character, highlight in revealHighlights do
		if not wanted[character] then
			highlight:Destroy()
			revealHighlights[character] = nil
		end
	end
	for character in wanted do
		if not revealHighlights[character] then
			local highlight = Instance.new("Highlight")
			highlight.Adornee = character
			highlight.FillColor = REVEAL_COLOR
			highlight.FillTransparency = 0.6
			highlight.OutlineColor = REVEAL_COLOR
			-- Seen through walls
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.Parent = revealFolder
			revealHighlights[character] = highlight
		end
	end
end

-- Every frame ----------------------------------------------------------------------
local function updateTimeStop()
	stopTint.Visible = player:GetAttribute(TagAttributes.PlayerTimeStopped) == true
end

-- Runs after the camera scripts, which also change your own body's transparency
RunService:BindToRenderStep("TagSkills", Enum.RenderPriority.Camera.Value + 1, function()
	updateButtons()
	updateInvisible()
	updateReveal()
	updateTimeStop()
end)
