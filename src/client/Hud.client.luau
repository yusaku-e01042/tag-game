-- Screen UI: round status with countdown, your role ("it" or runner),
-- and short messages from the server (tags, round results).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameSettings = require(ReplicatedStorage.Shared.GameSettings)
local TagAttributes = require(ReplicatedStorage.Shared.TagAttributes)

local announce = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Announce") :: RemoteEvent

local STATUS_TEXT_SIZE = 26
local ROLE_TEXT_SIZE = 30
local TOAST_TEXT_SIZE = 22
local TOAST_SECONDS = 4
local IT_COLOR = Color3.fromRGB(255, 80, 80)
local RUNNER_COLOR = Color3.fromRGB(120, 220, 255)

local Phases = TagAttributes.Phases

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "TagHud"
-- Keep the HUD when the character respawns
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local function makeLabel(name: string, size: UDim2, position: UDim2, textSize: number): TextLabel
	local label = Instance.new("TextLabel")
	label.Name = name
	label.Size = size
	label.Position = position
	label.AnchorPoint = Vector2.new(0.5, 0)
	label.BackgroundColor3 = Color3.new(0, 0, 0)
	label.BackgroundTransparency = 0.4
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextSize = textSize
	-- Shrink the text automatically when it does not fit (narrow phone screens)
	label.TextScaled = true
	label.Visible = false
	label.Parent = screenGui
	return label
end

local statusLabel = makeLabel("Status", UDim2.new(0.6, 0, 0, 44), UDim2.new(0.5, 0, 0, 10), STATUS_TEXT_SIZE)
local roleLabel = makeLabel("Role", UDim2.new(0.6, 0, 0, 44), UDim2.new(0.5, 0, 0, 60), ROLE_TEXT_SIZE)
local toastLabel = makeLabel("Toast", UDim2.new(0.8, 0, 0, 40), UDim2.new(0.5, 0, 1, -110), TOAST_TEXT_SIZE)

local function secondsLeft(): number
	local endsAt = ReplicatedStorage:GetAttribute(TagAttributes.PhaseEndsAt)
	if typeof(endsAt) ~= "number" then
		return 0
	end
	return math.max(0, math.ceil(endsAt - workspace:GetServerTimeNow()))
end

local function updateStatus()
	local phase = ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase)
	if phase == Phases.Waiting then
		local missing = GameSettings.MinPlayers - #Players:GetPlayers()
		statusLabel.Text = `あと {math.max(missing, 1)} 人そろうと始まるよ`
	elseif phase == Phases.Intermission then
		statusLabel.Text = `次のラウンドまで {secondsLeft()} 秒`
	elseif phase == Phases.Playing then
		statusLabel.Text = `残り {secondsLeft()} 秒`
	else
		statusLabel.Visible = false
		return
	end
	statusLabel.Visible = true
end

local function updateRole()
	local phase = ReplicatedStorage:GetAttribute(TagAttributes.RoundPhase)
	if phase ~= Phases.Playing then
		roleLabel.Visible = false
		return
	end

	if player:GetAttribute(TagAttributes.PlayerIsIt) == true then
		roleLabel.Text = "あなたが鬼！だれかにタッチしよう"
		roleLabel.TextColor3 = IT_COLOR
	else
		local itName = ReplicatedStorage:GetAttribute(TagAttributes.ItName)
		local itText = if typeof(itName) == "string" then itName else "?"
		roleLabel.Text = `逃げろ！ 鬼: {itText}`
		roleLabel.TextColor3 = RUNNER_COLOR
	end
	roleLabel.Visible = true
end

local toastVersion = 0
local function showToast(message: string)
	-- A newer message replaces the old one; only the latest one hides itself
	toastVersion += 1
	local myVersion = toastVersion
	toastLabel.Text = message
	toastLabel.Visible = true
	task.delay(TOAST_SECONDS, function()
		if toastVersion == myVersion then
			toastLabel.Visible = false
		end
	end)
end

announce.OnClientEvent:Connect(function(message: unknown)
	if typeof(message) ~= "string" then
		return
	end
	showToast(message)
end)

-- Runs every frame so the countdown stays current
RunService.RenderStepped:Connect(function()
	updateStatus()
	updateRole()
end)
