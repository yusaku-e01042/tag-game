-- Round length vote buttons ("5分", "10分", "15分"), shown during the countdown.
-- Each button shows how many players chose it; your own choice is highlighted.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local voteTime = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("VoteTime") :: RemoteEvent

local BUTTON_WIDTH = 90
local BUTTON_HEIGHT = 36
local BUTTON_GAP = 10
local BUTTON_TEXT_SIZE = 16
local TITLE_TEXT_SIZE = 16
local TITLE_HEIGHT = 26
local BUTTON_COLOR = Color3.fromRGB(70, 70, 80)
local CHOSEN_COLOR = Color3.fromRGB(60, 180, 90)

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VoteUi"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local options = GameSettings.RoundMinuteOptions
local panelWidth = #options * BUTTON_WIDTH + (#options - 1) * BUTTON_GAP

local panel = Instance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.fromOffset(panelWidth, TITLE_HEIGHT + BUTTON_HEIGHT)
panel.Position = UDim2.new(0.5, 0, 0, 46)
panel.AnchorPoint = Vector2.new(0.5, 0)
panel.BackgroundTransparency = 1
panel.Visible = false
panel.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, TITLE_HEIGHT)
title.BackgroundTransparency = 1
title.TextColor3 = Color3.new(1, 1, 1)
title.TextStrokeTransparency = 0.5
title.Font = Enum.Font.GothamBold
title.TextSize = TITLE_TEXT_SIZE
title.Text = "制限時間をえらんでね"
title.Parent = panel

-- minutes -> its button
local buttons: { [number]: TextButton } = {}

for index, minutes in options do
	local button = Instance.new("TextButton")
	button.Name = `Vote{minutes}`
	button.Size = UDim2.fromOffset(BUTTON_WIDTH, BUTTON_HEIGHT)
	button.Position = UDim2.fromOffset((index - 1) * (BUTTON_WIDTH + BUTTON_GAP), TITLE_HEIGHT)
	button.BackgroundColor3 = BUTTON_COLOR
	button.TextColor3 = Color3.new(1, 1, 1)
	button.Font = Enum.Font.GothamBold
	button.TextSize = BUTTON_TEXT_SIZE
	button.Parent = panel
	button.Activated:Connect(function()
		voteTime:FireServer(minutes)
	end)
	buttons[minutes] = button
end

local function update()
	local phase = ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase)
	panel.Visible = phase == TagAttributes.Phases.Intermission
	if not panel.Visible then
		return
	end

	local myVote = player:GetAttribute(TagAttributes.PlayerVote)
	for minutes, button in buttons do
		local votes = ReplicatedStorage:GetAttribute(TagAttributes.VotesPrefix .. minutes)
		local count = if typeof(votes) == "number" then votes else 0
		button.Text = `{minutes}分 ({count}票)`
		button.BackgroundColor3 = if myVote == minutes then CHOSEN_COLOR else BUTTON_COLOR
	end
end

ReplicatedStorage:GetAttributeChangedSignal(TagAttributes.RoundPhase):Connect(update)
player:GetAttributeChangedSignal(TagAttributes.PlayerVote):Connect(update)
for _, minutes in options do
	ReplicatedStorage:GetAttributeChangedSignal(TagAttributes.VotesPrefix .. minutes):Connect(update)
end
update()
