-- ANOSE STEAL | Compact Dark Obsidian + Red GUI
-- Features: Instant Steal, Fast Base Fly (Noclip), ESP, No Walk Anim, Toggleable GUI

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local CoreGui = game:GetService("CoreGui")
local Workspace = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait(0.05)
	LocalPlayer = Players.LocalPlayer
end

local function getUiParent()
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		return pg
	end
	if typeof(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui then
			return hui
		end
	end
	local okCore, core = pcall(function()
		return CoreGui
	end)
	if okCore and core then
		return core
	end
	return LocalPlayer
end

local UiParent = getUiParent()

pcall(function()
	for _, parent in ipairs({ UiParent, LocalPlayer:FindFirstChildOfClass("PlayerGui"), CoreGui }) do
		if parent then
			local oldGui = parent:FindFirstChild("AnoseStealGui")
			if oldGui then oldGui:Destroy() end
			local oldEsp = parent:FindFirstChild("AnoseStealEsp")
			if oldEsp then oldEsp:Destroy() end
		end
	end
end)

local State = {
	InstantSteal = true,
	BaseFly = false,
	EspEnabled = false,
	NoWalkAnim = false,
	BaseCFrame = nil,
	FlySpeed = 135,
}

local savedCollisions = {}
local savedAnimTracks = {}
local espFolder = Instance.new("Folder")
espFolder.Name = "AnoseStealEsp"
espFolder.Parent = UiParent

local function getCharacter()
	return LocalPlayer.Character
end

local function getRoot()
	local char = getCharacter()
	if not char then return nil end
	return char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
end

local function getHumanoid()
	local char = getCharacter()
	if not char then return nil end
	return char:FindFirstChildOfClass("Humanoid")
end

--// INSTANT STEAL (ProximityPrompts)
local function triggerPromptInstant(prompt)
	if not State.InstantSteal or not prompt or not prompt:IsA("ProximityPrompt") then
		return
	end
	pcall(function()
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = math.max(prompt.MaxActivationDistance, 22)
		if typeof(fireproximityprompt) == "function" then
			fireproximityprompt(prompt)
		else
			prompt:InputHoldBegin()
			task.defer(function()
				if prompt and prompt.Parent then
					prompt:InputHoldEnd()
				end
			end)
		end
	end)
end

ProximityPromptService.PromptShown:Connect(function(prompt)
	if State.InstantSteal then
		triggerPromptInstant(prompt)
	end
end)

ProximityPromptService.PromptTriggered:Connect(function(prompt)
	if State.InstantSteal then
		pcall(function()
			prompt.HoldDuration = 0
		end)
	end
end)

for _, desc in ipairs(Workspace:GetDescendants()) do
	if desc:IsA("ProximityPrompt") then
		pcall(function()
			desc.HoldDuration = 0
		end)
	end
end

Workspace.DescendantAdded:Connect(function(desc)
	if desc:IsA("ProximityPrompt") and State.InstantSteal then
		pcall(function()
			desc.HoldDuration = 0
		end)
	end
end)

--// BASE LOCATION FINDER
local function findAutoBaseCFrame()
	local keywords = { "base", "plot", "home", "vault", "drop", "zone", "claim" }
	local playerNameLow = LocalPlayer.Name:lower()
	local displayNameLow = LocalPlayer.DisplayName:lower()

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			local nLow = obj.Name:lower()
			local pLow = obj.Parent and obj.Parent.Name:lower() or ""
			local matchesPlayer = nLow:find(playerNameLow, 1, true)
				or pLow:find(playerNameLow, 1, true)
				or nLow:find(displayNameLow, 1, true)
				or pLow:find(displayNameLow, 1, true)

			if matchesPlayer then
				for _, kw in ipairs(keywords) do
					if nLow:find(kw, 1, true) or pLow:find(kw, 1, true) then
						return obj.CFrame + Vector3.new(0, 3.5, 0)
					end
				end
			end
		end
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			local nLow = obj.Name:lower()
			if nLow:find("mybase", 1, true) or nLow:find("playerbase", 1, true) or nLow:find("stealzone", 1, true) then
				return obj.CFrame + Vector3.new(0, 3.5, 0)
			end
		end
	end

	return nil
end

local function getTargetBaseCFrame()
	if typeof(State.BaseCFrame) == "CFrame" then
		return State.BaseCFrame
	end
	local autoCf = findAutoBaseCFrame()
	if autoCf then
		State.BaseCFrame = autoCf
		return autoCf
	end
	return nil
end

--// FAST WALL-CLIPPING FLIGHT TO BASE
local function setCharacterNoClip(enabled)
	local char = getCharacter()
	if not char then return end

	if enabled then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") then
				if savedCollisions[part] == nil then
					savedCollisions[part] = part.CanCollide
				end
				part.CanCollide = false
			end
		end
	else
		for part, oldCollide in pairs(savedCollisions) do
			if part and part.Parent then
				pcall(function()
					part.CanCollide = oldCollide
				end)
			end
		end
		table.clear(savedCollisions)
	end
end

local function clearFlyForces(root)
	if not root then return end
	for _, name in ipairs({ "AnoseFlyBV", "AnoseFlyBG" }) do
		local old = root:FindFirstChild(name)
		if old then
			pcall(function() old:Destroy() end)
		end
	end
end

local function ensureFlyForces(root)
	local bv = root:FindFirstChild("AnoseFlyBV")
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.Name = "AnoseFlyBV"
		bv.MaxForce = Vector3.new(1e7, 1e7, 1e7)
		bv.Velocity = Vector3.zero
		bv.Parent = root
	end

	local bg = root:FindFirstChild("AnoseFlyBG")
	if not bg then
		bg = Instance.new("BodyGyro")
		bg.Name = "AnoseFlyBG"
		bg.MaxTorque = Vector3.new(1e7, 1e7, 1e7)
		bg.P = 15000
		bg.CFrame = root.CFrame
		bg.Parent = root
	end

	return bv, bg
end

--// NO WALK ANIMATION
local function applyNoWalkAnim(enabled)
	local hum = getHumanoid()
	if not hum then return end

	if enabled then
		local animator = hum:FindFirstChildOfClass("Animator")
		if animator then
			for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
				local animName = (track.Animation and track.Animation.Name or ""):lower()
				if animName:find("walk") or animName:find("run") or animName:find("stride") or hum.MoveDirection.Magnitude > 0.05 then
					savedAnimTracks[track] = track.WeightTarget
					pcall(function()
						track:Stop(0.05)
					end)
				end
			end
		end

		local char = getCharacter()
		local animateScript = char and char:FindFirstChild("Animate")
		if animateScript and animateScript:IsA("LocalScript") then
			pcall(function()
				animateScript.Disabled = true
			end)
		end
	else
		local char = getCharacter()
		local animateScript = char and char:FindFirstChild("Animate")
		if animateScript and animateScript:IsA("LocalScript") then
			pcall(function()
				animateScript.Disabled = false
			end)
		end
		table.clear(savedAnimTracks)
	end
end

--// ESP
local function clearEsp()
	for _, child in ipairs(espFolder:GetChildren()) do
		pcall(function() child:Destroy() end)
	end
end

local function createPlayerEsp(plr)
	if plr == LocalPlayer or not plr.Character then return end
	local char = plr.Character
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
	if not root then return end

	local hl = Instance.new("Highlight")
	hl.Name = "AnoseHl_" .. plr.Name
	hl.Adornee = char
	hl.FillColor = Color3.fromRGB(225, 35, 55)
	hl.OutlineColor = Color3.fromRGB(255, 95, 110)
	hl.FillTransparency = 0.55
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = espFolder

	local bbg = Instance.new("BillboardGui")
	bbg.Name = "AnoseTag_" .. plr.Name
	bbg.Adornee = root
	bbg.Size = UDim2.new(0, 110, 0, 22)
	bbg.StudsOffset = Vector3.new(0, 3.2, 0)
	bbg.AlwaysOnTop = true
	bbg.Parent = espFolder

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, 0, 1, 0)
	lbl.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
	lbl.BackgroundTransparency = 0.25
	lbl.BorderSizePixel = 0
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 10
	lbl.TextColor3 = Color3.fromRGB(255, 110, 125)
	lbl.Text = plr.DisplayName
	lbl.Parent = bbg

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = lbl

	local stroke = Instance.new("UIStroke")
	stroke.Color = Color3.fromRGB(220, 35, 55)
	stroke.Thickness = 1
	stroke.Parent = lbl
end

local function refreshEsp()
	clearEsp()
	if not State.EspEnabled then return end

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			createPlayerEsp(plr)
		end
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("ProximityPrompt") and obj.Enabled then
			local parentPart = obj.Parent and (obj.Parent:IsA("BasePart") and obj.Parent or obj.Parent:FindFirstChildWhichIsA("BasePart", true))
			if parentPart then
				local bbg = Instance.new("BillboardGui")
				bbg.Name = "AnosePromptEsp"
				bbg.Adornee = parentPart
				bbg.Size = UDim2.new(0, 88, 0, 16)
				bbg.StudsOffset = Vector3.new(0, 2.2, 0)
				bbg.AlwaysOnTop = true
				bbg.Parent = espFolder

				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, 0, 1, 0)
				lbl.BackgroundColor3 = Color3.fromRGB(24, 10, 12)
				lbl.BackgroundTransparency = 0.2
				lbl.BorderSizePixel = 0
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 9
				lbl.TextColor3 = Color3.fromRGB(255, 80, 95)
				lbl.Text = (obj.ObjectText ~= "" and obj.ObjectText) or (obj.ActionText ~= "" and obj.ActionText) or "STEAL"
				lbl.Parent = bbg
				Instance.new("UICorner", lbl).CornerRadius = UDim.new(0, 3)
			end
		end
	end
end

--// COMPACT DARK OBSIDIAN + RED GUI
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AnoseStealGui"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = UiParent

-- Tiny floating Open/Close toggle pill (always accessible)
local TogglePill = Instance.new("TextButton")
TogglePill.Name = "TogglePill"
TogglePill.Size = UDim2.new(0, 96, 0, 28)
TogglePill.Position = UDim2.new(0, 12, 0, 120)
TogglePill.BackgroundColor3 = Color3.fromRGB(15, 15, 19)
TogglePill.BorderSizePixel = 0
TogglePill.Font = Enum.Font.GothamBlack
TogglePill.TextSize = 11
TogglePill.TextColor3 = Color3.fromRGB(255, 75, 90)
TogglePill.Text = "ANOSE STEAL"
TogglePill.Parent = ScreenGui
Instance.new("UICorner", TogglePill).CornerRadius = UDim.new(0, 7)

local pillStroke = Instance.new("UIStroke")
pillStroke.Color = Color3.fromRGB(220, 35, 55)
pillStroke.Thickness = 1.3
pillStroke.Parent = TogglePill

-- Tiny compact main panel
local MainFrame = Instance.new("Frame")
MainFrame.Name = "MainFrame"
MainFrame.Size = UDim2.new(0, 186, 0, 214)
MainFrame.Position = UDim2.new(0, 12, 0, 154)
MainFrame.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Parent = ScreenGui
Instance.new("UICorner", MainFrame).CornerRadius = UDim.new(0, 8)

local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(215, 32, 52)
mainStroke.Thickness = 1.4
mainStroke.Parent = MainFrame

local Header = Instance.new("Frame")
Header.Size = UDim2.new(1, 0, 0, 26)
Header.BackgroundColor3 = Color3.fromRGB(22, 11, 14)
Header.BorderSizePixel = 0
Header.Parent = MainFrame
Instance.new("UICorner", Header).CornerRadius = UDim.new(0, 8)

local TitleLabel = Instance.new("TextLabel")
TitleLabel.Size = UDim2.new(1, -28, 1, 0)
TitleLabel.Position = UDim2.new(0, 8, 0, 0)
TitleLabel.BackgroundTransparency = 1
TitleLabel.Font = Enum.Font.GothamBlack
TitleLabel.TextSize = 11
TitleLabel.TextXAlignment = Enum.TextXAlignment.Left
TitleLabel.TextColor3 = Color3.fromRGB(255, 70, 86)
TitleLabel.Text = "ANOSE STEAL"
TitleLabel.Parent = Header

local HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 20, 0, 20)
HideBtn.Position = UDim2.new(1, -23, 0, 3)
HideBtn.BackgroundColor3 = Color3.fromRGB(175, 25, 42)
HideBtn.BorderSizePixel = 0
HideBtn.Font = Enum.Font.GothamBold
HideBtn.TextSize = 11
HideBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
HideBtn.Text = "—"
HideBtn.Parent = Header
Instance.new("UICorner", HideBtn).CornerRadius = UDim.new(0, 5)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -12, 0, 16)
StatusLbl.Position = UDim2.new(0, 6, 0, 28)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 9
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextTruncate = Enum.TextTruncate.AtEnd
StatusLbl.TextColor3 = Color3.fromRGB(190, 190, 200)
StatusLbl.Text = "Ready • Base: Auto"
StatusLbl.Parent = MainFrame

local Body = Instance.new("Frame")
Body.Size = UDim2.new(1, -12, 1, -50)
Body.Position = UDim2.new(0, 6, 0, 46)
Body.BackgroundTransparency = 1
Body.Parent = MainFrame

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 5)
layout.FillDirection = Enum.FillDirection.Vertical
layout.Parent = Body

local function makeToggleRow(labelText, initialState, onToggle)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 0, 25)
	btn.BackgroundColor3 = initialState and Color3.fromRGB(155, 22, 38) or Color3.fromRGB(22, 22, 27)
	btn.BorderSizePixel = 0
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 10
	btn.TextColor3 = initialState and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(215, 215, 225)
	btn.Text = string.format("%s: %s", labelText, initialState and "ON" or "OFF")
	btn.Parent = Body
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)

	local stroke = Instance.new("UIStroke")
	stroke.Color = initialState and Color3.fromRGB(255, 70, 90) or Color3.fromRGB(52, 52, 62)
	stroke.Thickness = 1
	stroke.Parent = btn

	local active = initialState
	btn.MouseButton1Click:Connect(function()
		active = not active
		btn.BackgroundColor3 = active and Color3.fromRGB(155, 22, 38) or Color3.fromRGB(22, 22, 27)
		btn.TextColor3 = active and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(215, 215, 225)
		stroke.Color = active and Color3.fromRGB(255, 70, 90) or Color3.fromRGB(52, 52, 62)
		btn.Text = string.format("%s: %s", labelText, active and "ON" or "OFF")
		onToggle(active)
	end)

	return btn
end

makeToggleRow("Instant Steal", State.InstantSteal, function(v)
	State.InstantSteal = v
	StatusLbl.Text = v and "Instant Steal ON" or "Instant Steal OFF"
end)

local flyBtn = makeToggleRow("Base Fly (Wall Clip)", State.BaseFly, function(v)
	State.BaseFly = v
	setCharacterNoClip(v)
	if not v then
		clearFlyForces(getRoot())
		StatusLbl.Text = "Base Fly OFF"
	else
		local target = getTargetBaseCFrame()
		StatusLbl.Text = target and "Flying through walls to base..." or "Tap 'Set Base Here' first!"
	end
end)

makeToggleRow("ESP", State.EspEnabled, function(v)
	State.EspEnabled = v
	refreshEsp()
	StatusLbl.Text = v and "ESP ON" or "ESP OFF"
end)

makeToggleRow("No Walk Anim", State.NoWalkAnim, function(v)
	State.NoWalkAnim = v
	applyNoWalkAnim(v)
	StatusLbl.Text = v and "No Walk Anim ON" or "No Walk Anim OFF"
end)

local SetBaseBtn = Instance.new("TextButton")
SetBaseBtn.Size = UDim2.new(1, 0, 0, 24)
SetBaseBtn.BackgroundColor3 = Color3.fromRGB(34, 15, 19)
SetBaseBtn.BorderSizePixel = 0
SetBaseBtn.Font = Enum.Font.GothamBold
SetBaseBtn.TextSize = 10
SetBaseBtn.TextColor3 = Color3.fromRGB(255, 95, 110)
SetBaseBtn.Text = "Set Base Here"
SetBaseBtn.Parent = Body
Instance.new("UICorner", SetBaseBtn).CornerRadius = UDim.new(0, 6)

local baseStroke = Instance.new("UIStroke")
baseStroke.Color = Color3.fromRGB(185, 30, 48)
baseStroke.Thickness = 1
baseStroke.Parent = SetBaseBtn

SetBaseBtn.MouseButton1Click:Connect(function()
	local root = getRoot()
	if root then
		State.BaseCFrame = root.CFrame
		StatusLbl.Text = "Base position saved!"
	end
end)

--// CLOSE & REOPEN GUI
local function setGuiVisible(visible)
	MainFrame.Visible = visible
	TogglePill.Text = visible and "HIDE ANOSE" or "ANOSE STEAL"
end

HideBtn.MouseButton1Click:Connect(function()
	setGuiVisible(false)
end)

TogglePill.MouseButton1Click:Connect(function()
	setGuiVisible(not MainFrame.Visible)
end)

UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == Enum.KeyCode.RightShift then
		setGuiVisible(not MainFrame.Visible)
	end
end)

--// DRAGGABLE UI
local function makeDraggable(dragHandle, targetFrame)
	local dragging = false
	local dragStart = nil
	local startPos = nil

	dragHandle.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch == input.UserInputType.Touch then
			dragging = true
			dragStart = input.Position
			startPos = targetFrame.Position
		end
	end)

	UserInputService.InputChanged:Connect(function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType.Touch == input.UserInputType.Touch) then
			local delta = input.Position - dragStart
			targetFrame.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end)

	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType.Touch == input.UserInputType.Touch then
			dragging = false
		end
	end)
end

makeDraggable(Header, MainFrame)
makeDraggable(TogglePill, TogglePill)

--// MAIN LOOP
local lastEspRefresh = 0
RunService.Heartbeat:Connect(function()
	local root = getRoot()

	if State.BaseFly and root then
		setCharacterNoClip(true)
		local goal = getTargetBaseCFrame()
		if goal then
			local bv, bg = ensureFlyForces(root)
			local diff = goal.Position - root.Position
			local dist = diff.Magnitude

			if dist <= 5.5 then
				State.BaseFly = false
				flyBtn.BackgroundColor3 = Color3.fromRGB(22, 22, 27)
				flyBtn.TextColor3 = Color3.fromRGB(215, 215, 225)
				flyBtn.Text = "Base Fly (Wall Clip): OFF"
				clearFlyForces(root)
				setCharacterNoClip(false)
				root.CFrame = goal
				StatusLbl.Text = "Arrived at base!"
			else
				local dir = diff.Unit
				local speed = math.min(State.FlySpeed, math.max(55, dist * 6))
				bv.Velocity = dir * speed
				bg.CFrame = CFrame.lookAt(root.Position, Vector3.new(goal.X, root.Position.Y, goal.Z))
			end
		end
	elseif root then
		clearFlyForces(root)
	end

	if State.NoWalkAnim then
		applyNoWalkAnim(true)
	end

	if State.EspEnabled and (os.clock() - lastEspRefresh >= 1.2) then
		lastEspRefresh = os.clock()
		refreshEsp()
	end
end)

Players.PlayerAdded:Connect(function(plr)
	plr.CharacterAdded:Connect(function()
		if State.EspEnabled then
			task.wait(0.3)
			refreshEsp()
		end
	end)
end)

for _, plr in ipairs(Players:GetPlayers()) do
	if plr ~= LocalPlayer then
		plr.CharacterAdded:Connect(function()
			if State.EspEnabled then
				task.wait(0.3)
				refreshEsp()
			end
		end)
	end
end

LocalPlayer.CharacterAdded:Connect(function()
	task.wait(0.25)
	clearFlyForces(getRoot())
	if State.BaseFly then
		setCharacterNoClip(true)
	end
	if State.NoWalkAnim then
		applyNoWalkAnim(true)
	end
	if State.EspEnabled then
		refreshEsp()
	end
end)
