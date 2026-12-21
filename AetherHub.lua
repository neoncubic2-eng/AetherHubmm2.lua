-- Aether Hub | Creado por: n0xV1rus (Edición Murder Mystery)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local SPLASH_ASSET_ID = 70613974234768

-- Evita interfaces duplicadas si re-ejecutas el script
local existingGui = playerGui:FindFirstChild("AetherHub_n0xV1rus")
if existingGui then
	existingGui:Destroy()
end

-- Estados generales
local flying = false
local noclip = false
local speedActive = false
local jumpActive = false
local menuOpen = false

-- Estados Murder Mystery
local espActive = false
local spectateActive = false
local spectateIndex = 1
local autoCoinsActive = false
local fullbrightActive = false
local antiAfkActive = false
local tracersActive = false
local xrayMapActive = false

local flySpeed = 60
local customSpeed = 50
local customJump = 100
local normalSpeed = 16
local normalJump = 50

local savedLighting = {
	Brightness = Lighting.Brightness,
	ClockTime = Lighting.ClockTime,
	FogEnd = Lighting.FogEnd,
	GlobalShadows = Lighting.GlobalShadows,
}

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "AetherHub_n0xV1rus"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local function applyImageWithFallback(imageLabel, assetId, fallbackLabel)
	local candidates = {
		"rbxassetid://" .. tostring(assetId),
		string.format("rbxthumb://type=Asset&id=%d&w=420&h=420", assetId),
	}

	task.spawn(function()
		for _, uri in ipairs(candidates) do
			if not imageLabel or not imageLabel.Parent then return end
			imageLabel.Image = uri
			local ok = pcall(function()
				ContentProvider:PreloadAsync({ imageLabel })
			end)

			local elapsed = 0
			while elapsed < 2.5 and imageLabel.Parent and not imageLabel.IsLoaded do
				elapsed += task.wait(0.1)
			end

			if ok and imageLabel.Parent and imageLabel.IsLoaded then
				if fallbackLabel and fallbackLabel.Parent then
					fallbackLabel.Visible = false
				end
				return
			end
		end

		if imageLabel and imageLabel.Parent then imageLabel.Image = "" end
		if fallbackLabel and fallbackLabel.Parent then fallbackLabel.Visible = true end
	end)
end

-- 0. PANTALLA COMPLETA NEGRA INICIAL (5 SEGUNDOS)
local splashFrame = Instance.new("Frame")
splashFrame.Size = UDim2.fromScale(1, 1)
splashFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
splashFrame.BackgroundTransparency = 1
splashFrame.BorderSizePixel = 0
splashFrame.ZIndex = 100
splashFrame.Parent = screenGui

local splashContainer = Instance.new("Frame")
splashContainer.AnchorPoint = Vector2.new(0.5, 0.5)
splashContainer.Position = UDim2.fromScale(0.5, 0.5)
splashContainer.Size = UDim2.new(0, 320, 0, 320)
splashContainer.BackgroundTransparency = 1
splashContainer.ZIndex = 101
splashContainer.Parent = splashFrame

local splashScale = Instance.new("UIScale")
splashScale.Scale = 0.75
splashScale.Parent = splashContainer

local splashImage = Instance.new("ImageLabel")
splashImage.AnchorPoint = Vector2.new(0.5, 0.5)
splashImage.Position = UDim2.new(0.5, 0, 0.4, 0)
splashImage.Size = UDim2.new(0, 175, 0, 175)
splashImage.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
splashImage.BackgroundTransparency = 0.35
splashImage.ImageTransparency = 1
splashImage.ScaleType = Enum.ScaleType.Fit
splashImage.ZIndex = 102
splashImage.Parent = splashContainer

local splashCorner = Instance.new("UICorner")
splashCorner.CornerRadius = UDim.new(0, 18)
splashCorner.Parent = splashImage

local splashStroke = Instance.new("UIStroke")
splashStroke.Color = Color3.fromRGB(220, 45, 65)
splashStroke.Thickness = 2
splashStroke.Transparency = 1
splashStroke.Parent = splashImage

local splashFallback = Instance.new("TextLabel")
splashFallback.Size = UDim2.fromScale(1, 1)
splashFallback.BackgroundTransparency = 1
splashFallback.Text = "AETHER\nHUB"
splashFallback.TextColor3 = Color3.fromRGB(235, 65, 85)
splashFallback.Font = Enum.Font.GothamBlack
splashFallback.TextSize = 24
splashFallback.Visible = false
splashFallback.ZIndex = 103
splashFallback.Parent = splashImage

local splashTitle = Instance.new("TextLabel")
splashTitle.AnchorPoint = Vector2.new(0.5, 0)
splashTitle.Position = UDim2.new(0.5, 0, 0.73, 0)
splashTitle.Size = UDim2.new(1, -20, 0, 38)
splashTitle.BackgroundTransparency = 1
splashTitle.Text = "AETHER HUB"
splashTitle.TextColor3 = Color3.fromRGB(255, 255, 255)
splashTitle.TextTransparency = 1
splashTitle.Font = Enum.Font.GothamBlack
splashTitle.TextSize = 28
splashTitle.ZIndex = 102
splashTitle.Parent = splashContainer

local splashCreator = Instance.new("TextLabel")
splashCreator.AnchorPoint = Vector2.new(0.5, 0)
splashCreator.Position = UDim2.new(0.5, 0, 0.85, 0)
splashCreator.Size = UDim2.new(1, -20, 0, 24)
splashCreator.BackgroundTransparency = 1
splashCreator.Text = "Creado por: n0xV1rus  •  Murder Mystery"
splashCreator.TextColor3 = Color3.fromRGB(235, 65, 85)
splashCreator.TextTransparency = 1
splashCreator.Font = Enum.Font.GothamBold
splashCreator.TextSize = 14
splashCreator.ZIndex = 102
splashCreator.Parent = splashContainer

-- 1. BOTÓN FLOTANTE ARRASTRABLE
local floatBar = Instance.new("Frame")
floatBar.Size = UDim2.new(0, 165, 0, 36)
floatBar.Position = UDim2.new(0.03, 0, 0.14, 0)
floatBar.BackgroundColor3 = Color3.fromRGB(16, 17, 24)
floatBar.BorderSizePixel = 0
floatBar.Visible = false
floatBar.Active = true
floatBar.Draggable = true
floatBar.Parent = screenGui

Instance.new("UICorner", floatBar).CornerRadius = UDim.new(0, 10)
local floatStroke = Instance.new("UIStroke")
floatStroke.Color = Color3.fromRGB(130, 70, 255)
floatStroke.Thickness = 1.6
floatStroke.Parent = floatBar

local moveIcon = Instance.new("TextLabel")
moveIcon.Size = UDim2.new(0, 28, 1, 0)
moveIcon.Position = UDim2.new(0, 4, 0, 0)
moveIcon.BackgroundTransparency = 1
moveIcon.Text = "✥"
moveIcon.TextColor3 = Color3.fromRGB(235, 65, 85)
moveIcon.Font = Enum.Font.GothamBold
moveIcon.TextSize = 16
moveIcon.Parent = floatBar

local openMenuBtn = Instance.new("TextButton")
openMenuBtn.Size = UDim2.new(1, -34, 1, 0)
openMenuBtn.Position = UDim2.new(0, 30, 0, 0)
openMenuBtn.BackgroundTransparency = 1
openMenuBtn.Text = "Aether MM Hub"
openMenuBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
openMenuBtn.Font = Enum.Font.GothamBold
openMenuBtn.TextSize = 13
openMenuBtn.TextXAlignment = Enum.TextXAlignment.Left
openMenuBtn.Parent = floatBar

-- 2. MENÚ PRINCIPAL DIVIDIDO
local targetSize = UDim2.new(0, 620, 0, 360)
local targetPos = UDim2.new(0.5, -310, 0.5, -180)

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 0, 0, 0)
mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
mainFrame.BackgroundColor3 = Color3.fromRGB(13, 14, 20)
mainFrame.BorderSizePixel = 0
mainFrame.Active = true
mainFrame.Draggable = true
mainFrame.ClipsDescendants = true
mainFrame.Visible = false
mainFrame.Parent = screenGui

Instance.new("UICorner", mainFrame).CornerRadius = UDim.new(0, 14)
local mainStroke = Instance.new("UIStroke")
mainStroke.Color = Color3.fromRGB(125, 65, 255)
mainStroke.Thickness = 2
mainStroke.Parent = mainFrame

-- Panel izquierdo
local leftPanel = Instance.new("Frame")
leftPanel.Size = UDim2.new(0, 195, 1, -16)
leftPanel.Position = UDim2.new(0, 8, 0, 8)
leftPanel.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
leftPanel.BorderSizePixel = 0
leftPanel.Parent = mainFrame

Instance.new("UICorner", leftPanel).CornerRadius = UDim.new(0, 12)
local leftStroke = Instance.new("UIStroke")
leftStroke.Color = Color3.fromRGB(220, 45, 65)
leftStroke.Thickness = 1.4
leftStroke.Parent = leftPanel

local artImage = Instance.new("ImageLabel")
artImage.Size = UDim2.new(1, -16, 0, 155)
artImage.Position = UDim2.new(0, 8, 0, 10)
artImage.BackgroundColor3 = Color3.fromRGB(10, 10, 15)
artImage.ScaleType = Enum.ScaleType.Crop
artImage.Parent = leftPanel
Instance.new("UICorner", artImage).CornerRadius = UDim.new(0, 10)

local artFallback = Instance.new("TextLabel")
artFallback.Size = UDim2.fromScale(1, 1)
artFallback.BackgroundTransparency = 1
artFallback.Text = "AETHER HUB\nID NO DISPONIBLE"
artFallback.TextColor3 = Color3.fromRGB(235, 65, 85)
artFallback.Font = Enum.Font.GothamBold
artFallback.TextSize = 12
artFallback.Visible = false
artFallback.Parent = artImage

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 62)
statusLabel.Position = UDim2.new(0, 8, 0, 173)
statusLabel.BackgroundColor3 = Color3.fromRGB(28, 25, 42)
statusLabel.Text = "Asesino: -\nSheriff: -\nEspiando: OFF"
statusLabel.TextColor3 = Color3.fromRGB(235, 238, 248)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 11
statusLabel.TextWrapped = true
statusLabel.Parent = leftPanel
Instance.new("UICorner", statusLabel).CornerRadius = UDim.new(0, 8)

local legendLabel = Instance.new("TextLabel")
legendLabel.Size = UDim2.new(1, -16, 0, 44)
legendLabel.Position = UDim2.new(0, 8, 0, 242)
legendLabel.BackgroundTransparency = 1
legendLabel.Text = "ESP: Rojo=Asesino\nAzul=Sheriff | Verde=Inocente"
legendLabel.TextColor3 = Color3.fromRGB(185, 190, 210)
legendLabel.Font = Enum.Font.GothamSemibold
legendLabel.TextSize = 10
legendLabel.Parent = leftPanel

local presetBtn = Instance.new("TextButton")
presetBtn.Size = UDim2.new(1, -16, 0, 34)
presetBtn.Position = UDim2.new(0, 8, 1, -44)
presetBtn.BackgroundColor3 = Color3.fromRGB(34, 36, 50)
presetBtn.Text = "RESTAURAR TODO"
presetBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
presetBtn.Font = Enum.Font.GothamBold
presetBtn.TextSize = 12
presetBtn.Parent = leftPanel
Instance.new("UICorner", presetBtn).CornerRadius = UDim.new(0, 8)

-- Panel derecho
local rightPanel = Instance.new("Frame")
rightPanel.Size = UDim2.new(1, -219, 1, -16)
rightPanel.Position = UDim2.new(0, 211, 0, 8)
rightPanel.BackgroundColor3 = Color3.fromRGB(18, 19, 27)
rightPanel.BorderSizePixel = 0
rightPanel.Parent = mainFrame

Instance.new("UICorner", rightPanel).CornerRadius = UDim.new(0, 12)
local rightStroke = Instance.new("UIStroke")
rightStroke.Color = Color3.fromRGB(58, 62, 82)
rightStroke.Thickness = 1.2
rightStroke.Parent = rightPanel

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(24, 26, 36)
topBar.BorderSizePixel = 0
topBar.Parent = rightPanel
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 12)

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -80, 1, 0)
title.Position = UDim2.new(0, 14, 0, 0)
title.BackgroundTransparency = 1
title.Text = "Aether Hub  •  Murder Mystery"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = topBar

local minBtn = Instance.new("TextButton")
minBtn.Size = UDim2.new(0, 28, 0, 26)
minBtn.Position = UDim2.new(1, -66, 0, 8)
minBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 70)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 26)
closeBtn.Position = UDim2.new(1, -34, 0, 8)
closeBtn.BackgroundColor3 = Color3.fromRGB(210, 45, 65)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

local scrollList = Instance.new("ScrollingFrame")
scrollList.Size = UDim2.new(1, -12, 1, -52)
scrollList.Position = UDim2.new(0, 6, 0, 48)
scrollList.BackgroundTransparency = 1
scrollList.ScrollBarThickness = 5
scrollList.CanvasSize = UDim2.new(0, 0, 0, 0)
scrollList.AutomaticCanvasSize = Enum.AutomaticSize.Y
scrollList.Parent = rightPanel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 6)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = scrollList

local function createSwitchRow(labelText, defaultVal, order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 38)
	row.BackgroundColor3 = Color3.fromRGB(27, 29, 40)
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = scrollList
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.56, -10, 1, 0)
	label.Position = UDim2.new(0, 12, 0, 0)
	label.BackgroundTransparency = 1
	label.Text = labelText
	label.TextColor3 = Color3.fromRGB(230, 234, 244)
	label.Font = Enum.Font.GothamBold
	label.TextSize = 12
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local box
	if defaultVal ~= nil then
		box = Instance.new("TextBox")
		box.Size = UDim2.new(0, 56, 0, 24)
		box.Position = UDim2.new(1, -118, 0.5, -12)
		box.BackgroundColor3 = Color3.fromRGB(17, 19, 27)
		box.Text = tostring(defaultVal)
		box.TextColor3 = Color3.fromRGB(235, 65, 85)
		box.Font = Enum.Font.GothamBold
		box.TextSize = 12
		box.ClearTextOnFocus = false
		box.Parent = row
		Instance.new("UICorner", box).CornerRadius = UDim.new(0, 6)
	end

	local toggleBtn = Instance.new("TextButton")
	toggleBtn.Size = UDim2.new(0, 48, 0, 24)
	toggleBtn.Position = UDim2.new(1, -56, 0.5, -12)
	toggleBtn.BackgroundColor3 = Color3.fromRGB(65, 70, 88)
	toggleBtn.Text = ""
	toggleBtn.Parent = row
	Instance.new("UICorner", toggleBtn).CornerRadius = UDim.new(1, 0)

	local knob = Instance.new("Frame")
	knob.Size = UDim2.new(0, 18, 0, 18)
	knob.Position = UDim2.new(0, 3, 0.5, -9)
	knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	knob.Parent = toggleBtn
	Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

	return toggleBtn, knob, box
end

local function createActionButton(text, color, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -8, 0, 34)
	btn.BackgroundColor3 = color or Color3.fromRGB(76, 30, 224)
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.LayoutOrder = order
	btn.Parent = scrollList
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	return btn
end

-- Switches principales
local espToggle, espKnob = createSwitchRow("ESP ROLES (ROJO/AZUL/VERDE)", nil, 1)
local spectateToggle, spectateKnob = createSwitchRow("ESPIAR JUGADORES", nil, 2)
local flyToggle, flyKnob = createSwitchRow("VOLAR (FLY)", nil, 3)
local noclipToggle, noclipKnob = createSwitchRow("NOCLIP (ATRAVESAR)", nil, 4)
local speedToggle, speedKnob, speedBox = createSwitchRow("VELOCIDAD", customSpeed, 5)
local jumpToggle, jumpKnob, jumpBox = createSwitchRow("SALTO", customJump, 6)

-- 12 botones extra (cumple y supera los 10 botones solicitados)
local btnPrevSpec = createActionButton("1. Espiar: Jugador Anterior", Color3.fromRGB(52, 58, 84), 7)
local btnNextSpec = createActionButton("2. Espiar: Siguiente Jugador", Color3.fromRGB(52, 58, 84), 8)
local btnTpGun = createActionButton("3. TP al Arma Caída (Sheriff)", Color3.fromRGB(36, 98, 210), 9)
local btnTpSheriff = createActionButton("4. TP al Sheriff", Color3.fromRGB(36, 98, 210), 10)
local btnTpMurderer = createActionButton("5. TP al Asesino", Color3.fromRGB(198, 42, 62), 11)
local btnTpLobby = createActionButton("6. TP al Lobby / Spawn", Color3.fromRGB(48, 138, 88), 12)
local btnAutoCoins = createActionButton("7. Auto Recoger Monedas: OFF", Color3.fromRGB(76, 30, 224), 13)
local btnFullbright = createActionButton("8. Fullbright (Ver Oscuro): OFF", Color3.fromRGB(76, 30, 224), 14)
local btnAntiAfk = createActionButton("9. Anti-AFK: OFF", Color3.fromRGB(76, 30, 224), 15)
local btnRefreshEsp = createActionButton("10. Refrescar Roles ESP", Color3.fromRGB(95, 50, 190), 16)
local btnTracers = createActionButton("11. Marcas de Nombre/Rol: OFF", Color3.fromRGB(76, 30, 224), 17)
local btnPanicStop = createActionButton("12. Apagar ESP y Espiar", Color3.fromRGB(130, 35, 55), 18)

applyImageWithFallback(splashImage, SPLASH_ASSET_ID, splashFallback)
applyImageWithFallback(artImage, SPLASH_ASSET_ID, artFallback)

local function setSwitchVisual(btn, knob, state)
	TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	}):Play()
	TweenService:Create(btn, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = state and Color3.fromRGB(116, 52, 255) or Color3.fromRGB(65, 70, 88)
	}):Play()
end

-- Animaciones menú
local function openMenuAnim()
	menuOpen = true
	mainFrame.Visible = true
	mainFrame.Size = UDim2.new(0, 0, 0, 0)
	mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	TweenService:Create(mainFrame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = targetSize,
		Position = targetPos
	}):Play()
end

local function closeMenuAnim()
	menuOpen = false
	local tween = TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 0, 0, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0)
	})
	tween:Play()
	tween.Completed:Connect(function()
		if not menuOpen and mainFrame.Parent then
			mainFrame.Visible = false
		end
	end)
end

openMenuBtn.MouseButton1Click:Connect(function()
	if menuOpen then closeMenuAnim() else openMenuAnim() end
end)
minBtn.MouseButton1Click:Connect(closeMenuAnim)

-- Detección de roles Murder Mystery
local function getPlayerRole(plr)
	local backpack = plr:FindFirstChildOfClass("Backpack")
	local char = plr.Character

	local function hasToolNamed(container, target)
		if not container then return false end
		for _, item in ipairs(container:GetChildren()) do
			if item:IsA("Tool") then
				local n = string.lower(item.Name)
				if string.find(n, target, 1, true) then
					return true
				end
			end
		end
		return false
	end

	if hasToolNamed(backpack, "knife") or hasToolNamed(char, "knife") or hasToolNamed(backpack, "cuchillo") or hasToolNamed(char, "cuchillo") then
		return "Murderer", Color3.fromRGB(235, 45, 65)
	end
	if hasToolNamed(backpack, "gun") or hasToolNamed(char, "gun") or hasToolNamed(backpack, "revolver") or hasToolNamed(char, "revolver") then
		return "Sheriff", Color3.fromRGB(45, 130, 255)
	end
	return "Innocent", Color3.fromRGB(55, 220, 110)
end

local function clearEspForPlayer(plr)
	local char = plr.Character
	if not char then return end
	local hl = char:FindFirstChild("Aether_ESP_Highlight")
	if hl then hl:Destroy() end
	local head = char:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("Aether_ESP_Tag")
		if tag then tag:Destroy() end
	end
end

local function clearAllEsp()
	for _, plr in ipairs(Players:GetPlayers()) do
		clearEspForPlayer(plr)
	end
end

local function updateEsp()
	local murdererName = "-"
	local sheriffName = "-"

	for _, plr in ipairs(Players:GetPlayers()) do
		local role, color = getPlayerRole(plr)
		if role == "Murderer" then murdererName = plr.Name end
		if role == "Sheriff" then sheriffName = plr.Name end

		if plr == player then continue end
		local char = plr.Character
		if not char then continue end

		if not espActive then
			clearEspForPlayer(plr)
			continue
		end

		local hl = char:FindFirstChild("Aether_ESP_Highlight")
		if not hl then
			hl = Instance.new("Highlight")
			hl.Name = "Aether_ESP_Highlight"
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.FillTransparency = 0.45
			hl.OutlineTransparency = 0
			hl.Parent = char
		end
		hl.FillColor = color
		hl.OutlineColor = color

		local head = char:FindFirstChild("Head")
		if head then
			local tag = head:FindFirstChild("Aether_ESP_Tag")
			if tracersActive then
				if not tag then
					tag = Instance.new("BillboardGui")
					tag.Name = "Aether_ESP_Tag"
					tag.Size = UDim2.new(0, 140, 0, 32)
					tag.StudsOffset = Vector3.new(0, 2.5, 0)
					tag.AlwaysOnTop = true
					tag.Parent = head

					local lbl = Instance.new("TextLabel")
					lbl.Name = "Label"
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundTransparency = 1
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 12
					lbl.TextStrokeTransparency = 0.2
					lbl.Parent = tag
				end
				local lbl = tag:FindFirstChild("Label")
				if lbl then
					lbl.Text = plr.Name .. " [" .. role .. "]"
					lbl.TextColor3 = color
				end
			elseif tag then
				tag:Destroy()
			end
		end
	end

	local specTarget = "OFF"
	if spectateActive then
		local others = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
				table.insert(others, plr)
			end
		end
		if #others > 0 then
			spectateIndex = ((spectateIndex - 1) % #others) + 1
			specTarget = others[spectateIndex].Name
		end
	end

	statusLabel.Text = string.format("Asesino: %s\nSheriff: %s\nEspiando: %s", murdererName, sheriffName, specTarget)
end

local function applySpectate()
	if not spectateActive then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and camera then camera.CameraSubject = hum end
		return
	end

	local others = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then
			table.insert(others, plr)
		end
	end
	if #others == 0 then return end
	spectateIndex = ((spectateIndex - 1) % #others) + 1
	local targetHum = others[spectateIndex].Character:FindFirstChildOfClass("Humanoid")
	if targetHum and camera then
		camera.CameraSubject = targetHum
	end
end

local function teleportToCFrame(cf)
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if hrp and cf then
		hrp.CFrame = cf + Vector3.new(0, 3, 0)
	end
end

-- Funciones Fly / Noclip / Velocidad / Salto
local bodyGyro, bodyVelocity
local savedCollide = {}

local function clearFlyForces()
	if bodyGyro then bodyGyro:Destroy() bodyGyro = nil end
	if bodyVelocity then bodyVelocity:Destroy() bodyVelocity = nil end
end

local function enableFly(char)
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then return false end
	clearFlyForces()
	hum.PlatformStand = true

	bodyGyro = Instance.new("BodyGyro")
	bodyGyro.P = 9e4
	bodyGyro.MaxTorque = Vector3.new(9e9, 9e9, 9e9)
	bodyGyro.CFrame = hrp.CFrame
	bodyGyro.Parent = hrp

	bodyVelocity = Instance.new("BodyVelocity")
	bodyVelocity.Velocity = Vector3.zero
	bodyVelocity.MaxForce = Vector3.new(9e9, 9e9, 9e9)
	bodyVelocity.Parent = hrp
	return true
end

local function restoreCollisions(char)
	for part, prev in pairs(savedCollide) do
		if part and part.Parent then part.CanCollide = prev end
	end
	table.clear(savedCollide)
	if char then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and (part.Name == "Torso" or part.Name == "UpperTorso" or part.Name == "LowerTorso" or part.Name == "Head") then
				part.CanCollide = true
			end
		end
	end
end

local function applySpeed()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local val = tonumber(speedBox.Text)
	if val and val > 0 then customSpeed = val else speedBox.Text = tostring(customSpeed) end
	hum.WalkSpeed = speedActive and customSpeed or normalSpeed
end

local function applyJump()
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if not hum then return end
	local val = tonumber(jumpBox.Text)
	if val and val > 0 then customJump = val else jumpBox.Text = tostring(customJump) end
	pcall(function()
		hum.UseJumpPower = true
		hum.JumpPower = jumpActive and customJump or normalJump
	end)
end

local function setFullbright(state)
	fullbrightActive = state
	btnFullbright.Text = "8. Fullbright (Ver Oscuro): " .. (state and "ON" or "OFF")
	if state then
		Lighting.Brightness = 2.5
		Lighting.ClockTime = 14
		Lighting.FogEnd = 100000
		Lighting.GlobalShadows = false
	else
		Lighting.Brightness = savedLighting.Brightness
		Lighting.ClockTime = savedLighting.ClockTime
		Lighting.FogEnd = savedLighting.FogEnd
		Lighting.GlobalShadows = savedLighting.GlobalShadows
	end
end

local function restoreAll()
	flying, noclip, speedActive, jumpActive = false, false, false, false
	espActive, spectateActive, autoCoinsActive, tracersActive = false, false, false, false
	setSwitchVisual(espToggle, espKnob, false)
	setSwitchVisual(spectateToggle, spectateKnob, false)
	setSwitchVisual(flyToggle, flyKnob, false)
	setSwitchVisual(noclipToggle, noclipKnob, false)
	setSwitchVisual(speedToggle, speedKnob, false)
	setSwitchVisual(jumpToggle, jumpKnob, false)
	btnAutoCoins.Text = "7. Auto Recoger Monedas: OFF"
	btnTracers.Text = "11. Marcas de Nombre/Rol: OFF"
	setFullbright(false)
	clearAllEsp()
	clearFlyForces()
	applySpectate()

	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false
		hum.WalkSpeed = normalSpeed
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = normalJump
		end)
	end
	restoreCollisions(char)
	updateEsp()
end

-- Conexiones UI
espToggle.MouseButton1Click:Connect(function()
	espActive = not espActive
	setSwitchVisual(espToggle, espKnob, espActive)
	updateEsp()
end)

spectateToggle.MouseButton1Click:Connect(function()
	spectateActive = not spectateActive
	setSwitchVisual(spectateToggle, spectateKnob, spectateActive)
	applySpectate()
	updateEsp()
end)

flyToggle.MouseButton1Click:Connect(function()
	flying = not flying
	if flying and not enableFly(player.Character) then flying = false end
	setSwitchVisual(flyToggle, flyKnob, flying)
	if not flying then
		clearFlyForces()
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum then hum.PlatformStand = false end
	end
end)

noclipToggle.MouseButton1Click:Connect(function()
	noclip = not noclip
	setSwitchVisual(noclipToggle, noclipKnob, noclip)
	if not noclip then restoreCollisions(player.Character) end
end)

speedToggle.MouseButton1Click:Connect(function()
	speedActive = not speedActive
	setSwitchVisual(speedToggle, speedKnob, speedActive)
	applySpeed()
end)
speedBox.FocusLost:Connect(function() if speedActive then applySpeed() end end)

jumpToggle.MouseButton1Click:Connect(function()
	jumpActive = not jumpActive
	setSwitchVisual(jumpToggle, jumpKnob, jumpActive)
	applyJump()
end)
jumpBox.FocusLost:Connect(function() if jumpActive then applyJump() end end)

btnPrevSpec.MouseButton1Click:Connect(function()
	spectateIndex -= 1
	spectateActive = true
	setSwitchVisual(spectateToggle, spectateKnob, true)
	applySpectate()
	updateEsp()
end)

btnNextSpec.MouseButton1Click:Connect(function()
	spectateIndex += 1
	spectateActive = true
	setSwitchVisual(spectateToggle, spectateKnob, true)
	applySpectate()
	updateEsp()
end)

btnTpGun.MouseButton1Click:Connect(function()
	local gun = workspace:FindFirstChild("GunDrop", true)
	if gun and gun:IsA("BasePart") then
		teleportToCFrame(gun.CFrame)
	end
end)

btnTpSheriff.MouseButton1Click:Connect(function()
	for _, plr in ipairs(Players:GetPlayers()) do
		if getPlayerRole(plr) == "Sheriff" and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			teleportToCFrame(plr.Character.HumanoidRootPart.CFrame)
			break
		end
	end
end)

btnTpMurderer.MouseButton1Click:Connect(function()
	for _, plr in ipairs(Players:GetPlayers()) do
		if getPlayerRole(plr) == "Murderer" and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			teleportToCFrame(plr.Character.HumanoidRootPart.CFrame)
			break
		end
	end
end)

btnTpLobby.MouseButton1Click:Connect(function()
	local spawn = workspace:FindFirstChildOfClass("SpawnLocation")
	if spawn then teleportToCFrame(spawn.CFrame) end
end)

btnAutoCoins.MouseButton1Click:Connect(function()
	autoCoinsActive = not autoCoinsActive
	btnAutoCoins.Text = "7. Auto Recoger Monedas: " .. (autoCoinsActive and "ON" or "OFF")
end)

btnFullbright.MouseButton1Click:Connect(function()
	setFullbright(not fullbrightActive)
end)

btnAntiAfk.MouseButton1Click:Connect(function()
	antiAfkActive = not antiAfkActive
	btnAntiAfk.Text = "9. Anti-AFK: " .. (antiAfkActive and "ON" or "OFF")
end)

btnRefreshEsp.MouseButton1Click:Connect(updateEsp)

btnTracers.MouseButton1Click:Connect(function()
	tracersActive = not tracersActive
	btnTracers.Text = "11. Marcas de Nombre/Rol: " .. (tracersActive and "ON" or "OFF")
	updateEsp()
end)

btnPanicStop.MouseButton1Click:Connect(function()
	espActive = false
	spectateActive = false
	tracersActive = false
	setSwitchVisual(espToggle, espKnob, false)
	setSwitchVisual(spectateToggle, spectateKnob, false)
	btnTracers.Text = "11. Marcas de Nombre/Rol: OFF"
	clearAllEsp()
	applySpectate()
	updateEsp()
end)

presetBtn.MouseButton1Click:Connect(restoreAll)

player.Idled:Connect(function()
	if antiAfkActive then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.zero)
	end
end)

-- Loop principal
local accum = 0
local steppedConn = RunService.Stepped:Connect(function(_, dt)
	camera = workspace.CurrentCamera
	local char = player.Character
	if not char then return end

	if noclip then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				if savedCollide[part] == nil then savedCollide[part] = true end
				part.CanCollide = false
			end
		end
	end

	if flying then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hrp and hum then
			if not bodyGyro or not bodyVelocity or bodyGyro.Parent ~= hrp then enableFly(char) end
			if bodyGyro and bodyVelocity and camera then
				bodyGyro.CFrame = camera.CFrame
				local moveDir = hum.MoveDirection
				local velocity = Vector3.zero
				if moveDir.Magnitude > 0 then
					local flatMove = Vector3.new(moveDir.X, 0, moveDir.Z)
					local camFlatForward = Vector3.new(camera.CFrame.LookVector.X, 0, camera.CFrame.LookVector.Z)
					if camFlatForward.Magnitude > 0 then
						camFlatForward = camFlatForward.Unit
						local forwardComponent = camFlatForward:Dot(flatMove)
						velocity = (camera.CFrame.LookVector * math.max(forwardComponent, 0)) + (flatMove - camFlatForward * forwardComponent)
						if velocity.Magnitude > 0 then velocity = velocity.Unit * flySpeed end
					else
						velocity = moveDir.Unit * flySpeed
					end
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then velocity += Vector3.new(0, flySpeed * 0.75, 0) end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then velocity -= Vector3.new(0, flySpeed * 0.75, 0) end
				bodyVelocity.Velocity = velocity
			end
		end
	end

	accum += dt
	if accum >= 1 then
		accum = 0
		updateEsp()
		if autoCoinsActive then
			local hrp = char:FindFirstChild("HumanoidRootPart")
			if hrp then
				for _, obj in ipairs(workspace:GetDescendants()) do
					if obj:IsA("BasePart") and string.find(string.lower(obj.Name), "coin", 1, true) then
						if (obj.Position - hrp.Position).Magnitude < 180 then
							firetouchinterest(hrp, obj, 0)
							firetouchinterest(hrp, obj, 1)
						end
					end
				end
			end
		end
	end
end)

local charAddedConn = player.CharacterAdded:Connect(function(newChar)
	clearFlyForces()
	table.clear(savedCollide)
	local hum = newChar:WaitForChild("Humanoid", 5)
	if not hum then return end
	if flying then task.wait(0.1) enableFly(newChar) end
	if speedActive then hum.WalkSpeed = customSpeed end
	if jumpActive then
		pcall(function()
			hum.UseJumpPower = true
			hum.JumpPower = customJump
		end)
	end
	if spectateActive then applySpectate() end
end)

closeBtn.MouseButton1Click:Connect(function()
	restoreAll()
	if steppedConn then steppedConn:Disconnect() end
	if charAddedConn then charAddedConn:Disconnect() end
	screenGui:Destroy()
end)

-- 5. SECUENCIA DE BIENVENIDA (5s)
task.spawn(function()
	TweenService:Create(splashFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
	TweenService:Create(splashScale, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	TweenService:Create(splashImage, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {ImageTransparency = 0}):Play()
	TweenService:Create(splashStroke, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Transparency = 0}):Play()
	TweenService:Create(splashTitle, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()
	TweenService:Create(splashCreator, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {TextTransparency = 0}):Play()

	task.wait(5)

	TweenService:Create(splashScale, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.In), {Scale = 0.55}):Play()
	TweenService:Create(splashImage, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {ImageTransparency = 1}):Play()
	TweenService:Create(splashStroke, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {Transparency = 1}):Play()
	TweenService:Create(splashTitle, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {TextTransparency = 1}):Play()
	TweenService:Create(splashCreator, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {TextTransparency = 1}):Play()
	local fadeOutBg = TweenService:Create(splashFrame, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
	fadeOutBg:Play()

	fadeOutBg.Completed:Wait()
	if splashFrame and splashFrame.Parent then splashFrame:Destroy() end

	floatBar.Visible = true
	openMenuAnim()
	updateEsp()
end)
