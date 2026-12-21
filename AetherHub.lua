-- Aether Hub | Creado por: n0xV1rus (MM2 - Server Hop Real, Fake Ban UI, Ghost Clone 0.5, Clean Teleport)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local VirtualUser = game:GetService("VirtualUser")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera

local SPLASH_ASSET_ID = 70613974234768
local DISCORD_INVITE_LINK = "https://discord.gg/RccwDkAeX"
local RAW_SCRIPT_URL = "https://raw.githubusercontent.com/neoncubic2-eng/AetherHubmm2.lua/refs/heads/main/AetherHub.lua"

local existingGui = playerGui:FindFirstChild("AetherHub_n0xV1rus")
if existingGui then
	existingGui:Destroy()
end

-- Estados (siempre inician apagados salvo Anti-Ban)
local menuOpen = false
local flying = false
local noclip = false
local speedActive = false
local jumpActive = false
local invisibleActive = false
local ghostGuardActive = false

local killAuraActive = false
local flingMurderActive = false
local autoShotActive = false
local bringFrontActive = false
local gunReturnBusy = false

local espActive = false
local tracersActive = false
local spectateActive = false
local spectateIndex = 1
local autoCoinsActive = false
local fullbrightActive = false
local antiAfkActive = false
local antiBanActive = true
local hopInProgress = false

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
				if fallbackLabel and fallbackLabel.Parent then fallbackLabel.Visible = false end
				return
			end
		end
		if imageLabel and imageLabel.Parent then imageLabel.Image = "" end
		if fallbackLabel and fallbackLabel.Parent then fallbackLabel.Visible = true end
	end)
end

local function copyToClipboard(text)
	local setter = rawget(_G, "setclipboard") or rawget(_G, "toclipboard")
	if type(setter) == "function" then
		local ok = pcall(setter, text)
		if ok then return true end
	end
	if type(setclipboard) == "function" then
		local ok = pcall(setclipboard, text)
		if ok then return true end
	end
	return false
end

local function queueCleanReloadOnTeleport()
	local queueFn = rawget(_G, "queue_on_teleport") or rawget(_G, "queueteleport")
	if type(queueFn) ~= "function" and type(queue_on_teleport) == "function" then
		queueFn = queue_on_teleport
	end
	if type(queueFn) == "function" then
		pcall(queueFn, string.format([[
			task.spawn(function()
				if not game:IsLoaded() then game.Loaded:Wait() end
				task.wait(1.5)
				local ok, code = pcall(function()
					return game:HttpGet("%s?hop=" .. tostring(os.clock()))
				end)
				if ok and type(code) == "string" and #code > 0 then
					local fn = loadstring(code)
					if fn then fn() end
				end
			end)
		]], RAW_SCRIPT_URL))
	end
end

-- Pantalla simulada de baneo (solo cuando Anti-Ban está OFF al hacer Server Hop)
local banOverlay = Instance.new("Frame")
banOverlay.Size = UDim2.fromScale(1, 1)
banOverlay.BackgroundColor3 = Color3.fromRGB(12, 12, 15)
banOverlay.BorderSizePixel = 0
banOverlay.Visible = false
banOverlay.ZIndex = 300
banOverlay.Parent = screenGui

local banCard = Instance.new("Frame")
banCard.AnchorPoint = Vector2.new(0.5, 0.5)
banCard.Position = UDim2.fromScale(0.5, 0.5)
banCard.Size = UDim2.new(0, 420, 0, 220)
banCard.BackgroundColor3 = Color3.fromRGB(24, 25, 32)
banCard.Parent = banOverlay
Instance.new("UICorner", banCard).CornerRadius = UDim.new(0, 12)

local banTitle = Instance.new("TextLabel")
banTitle.Size = UDim2.new(1, -24, 0, 44)
banTitle.Position = UDim2.new(0, 12, 0, 14)
banTitle.BackgroundTransparency = 1
banTitle.Text = "Disconnected from Experience"
banTitle.TextColor3 = Color3.fromRGB(240, 70, 85)
banTitle.Font = Enum.Font.GothamBlack
banTitle.TextSize = 20
banTitle.Parent = banCard

local banDesc = Instance.new("TextLabel")
banDesc.Size = UDim2.new(1, -28, 0, 96)
banDesc.Position = UDim2.new(0, 14, 0, 62)
banDesc.BackgroundTransparency = 1
banDesc.Text = "You have been banned from this experience.\nAnti-Ban was disabled during Server Hop.\nReason: Security flag (Local simulation)."
banDesc.TextColor3 = Color3.fromRGB(225, 228, 240)
banDesc.Font = Enum.Font.GothamSemibold
banDesc.TextSize = 13
banDesc.TextWrapped = true
banDesc.Parent = banCard

local banDismissBtn = Instance.new("TextButton")
banDismissBtn.Size = UDim2.new(0, 160, 0, 34)
banDismissBtn.AnchorPoint = Vector2.new(0.5, 0)
banDismissBtn.Position = UDim2.new(0.5, 0, 1, -48)
banDismissBtn.BackgroundColor3 = Color3.fromRGB(76, 30, 224)
banDismissBtn.Text = "Cerrar aviso"
banDismissBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
banDismissBtn.Font = Enum.Font.GothamBold
banDismissBtn.TextSize = 12
banDismissBtn.Parent = banCard
Instance.new("UICorner", banDismissBtn).CornerRadius = UDim.new(0, 8)

banDismissBtn.MouseButton1Click:Connect(function()
	banOverlay.Visible = false
end)

-- 0. SPLASH (5s)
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
Instance.new("UICorner", splashImage).CornerRadius = UDim.new(0, 18)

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
splashCreator.Text = "Creado por: n0xV1rus  •  MM2"
splashCreator.TextColor3 = Color3.fromRGB(235, 65, 85)
splashCreator.TextTransparency = 1
splashCreator.Font = Enum.Font.GothamBold
splashCreator.TextSize = 14
splashCreator.ZIndex = 102
splashCreator.Parent = splashContainer

-- 1. BOTÓN FLOTANTE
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

-- Toast
local toastLabel = Instance.new("TextLabel")
toastLabel.AnchorPoint = Vector2.new(0.5, 0)
toastLabel.Position = UDim2.new(0.5, 0, 0.04, 0)
toastLabel.Size = UDim2.new(0, 280, 0, 34)
toastLabel.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
toastLabel.Text = ""
toastLabel.TextColor3 = Color3.fromRGB(80, 235, 130)
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 12
toastLabel.Visible = false
toastLabel.ZIndex = 120
toastLabel.Parent = screenGui
Instance.new("UICorner", toastLabel).CornerRadius = UDim.new(0, 8)
local toastStroke = Instance.new("UIStroke")
toastStroke.Color = Color3.fromRGB(80, 235, 130)
toastStroke.Thickness = 1.2
toastStroke.Parent = toastLabel

local function showToast(msg, isError)
	toastLabel.Text = msg
	toastLabel.TextColor3 = isError and Color3.fromRGB(240, 85, 100) or Color3.fromRGB(80, 235, 130)
	toastStroke.Color = isError and Color3.fromRGB(240, 85, 100) or Color3.fromRGB(80, 235, 130)
	toastLabel.Visible = true
	task.delay(2.4, function()
		if toastLabel and toastLabel.Parent and toastLabel.Text == msg then
			toastLabel.Visible = false
		end
	end)
end

-- 2. MENÚ PRINCIPAL
local targetSize = UDim2.new(0, 660, 0, 415)
local targetPos = UDim2.new(0.5, -330, 0.5, -207)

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
leftPanel.Size = UDim2.new(0, 198, 1, -16)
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
artImage.Size = UDim2.new(1, -16, 0, 126)
artImage.Position = UDim2.new(0, 8, 0, 8)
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

local discordLabel = Instance.new("TextLabel")
discordLabel.Size = UDim2.new(1, -16, 0, 22)
discordLabel.Position = UDim2.new(0, 8, 0, 140)
discordLabel.BackgroundColor3 = Color3.fromRGB(48, 54, 130)
discordLabel.Text = "Discord server"
discordLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
discordLabel.Font = Enum.Font.GothamBold
discordLabel.TextSize = 12
discordLabel.Parent = leftPanel
Instance.new("UICorner", discordLabel).CornerRadius = UDim.new(0, 7)

local copyLinkBtn = Instance.new("TextButton")
copyLinkBtn.Size = UDim2.new(1, -16, 0, 30)
copyLinkBtn.Position = UDim2.new(0, 8, 0, 166)
copyLinkBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
copyLinkBtn.Text = "Copy link"
copyLinkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyLinkBtn.Font = Enum.Font.GothamBlack
copyLinkBtn.TextSize = 12
copyLinkBtn.Parent = leftPanel
Instance.new("UICorner", copyLinkBtn).CornerRadius = UDim.new(0, 7)

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(1, -16, 0, 104)
statusLabel.Position = UDim2.new(0, 8, 0, 204)
statusLabel.BackgroundColor3 = Color3.fromRGB(28, 25, 42)
statusLabel.Text = "Murder: -\nSheriff: -\nArma: NO\nAnti-Ban: ON"
statusLabel.TextColor3 = Color3.fromRGB(235, 238, 248)
statusLabel.Font = Enum.Font.GothamBold
statusLabel.TextSize = 11
statusLabel.TextWrapped = true
statusLabel.Parent = leftPanel
Instance.new("UICorner", statusLabel).CornerRadius = UDim.new(0, 8)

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
rightPanel.Size = UDim2.new(1, -222, 1, -16)
rightPanel.Position = UDim2.new(0, 214, 0, 8)
rightPanel.BackgroundColor3 = Color3.fromRGB(18, 19, 27)
rightPanel.BorderSizePixel = 0
rightPanel.Parent = mainFrame
Instance.new("UICorner", rightPanel).CornerRadius = UDim.new(0, 12)

local rightStroke = Instance.new("UIStroke")
rightStroke.Color = Color3.fromRGB(58, 62, 82)
rightStroke.Thickness = 1.2
rightStroke.Parent = rightPanel

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 40)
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
minBtn.Size = UDim2.new(0, 28, 0, 24)
minBtn.Position = UDim2.new(1, -66, 0, 8)
minBtn.BackgroundColor3 = Color3.fromRGB(48, 52, 70)
minBtn.Text = "-"
minBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
minBtn.Font = Enum.Font.GothamBold
minBtn.TextSize = 15
minBtn.Parent = topBar
Instance.new("UICorner", minBtn).CornerRadius = UDim.new(0, 7)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 24)
closeBtn.Position = UDim2.new(1, -34, 0, 8)
closeBtn.BackgroundColor3 = Color3.fromRGB(210, 45, 65)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 13
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 7)

-- Pestañas
local tabBar = Instance.new("Frame")
tabBar.Size = UDim2.new(1, -12, 0, 32)
tabBar.Position = UDim2.new(0, 6, 0, 44)
tabBar.BackgroundTransparency = 1
tabBar.Parent = rightPanel

local tabLayout = Instance.new("UIListLayout")
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding = UDim.new(0, 5)
tabLayout.Parent = tabBar

local tabs, pages = {}, {}

local function createTab(name)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(0.2, -4, 1, 0)
	btn.BackgroundColor3 = Color3.fromRGB(32, 35, 50)
	btn.Text = name
	btn.TextColor3 = Color3.fromRGB(220, 224, 240)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.Parent = tabBar
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)

	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, -12, 1, -84)
	page.Position = UDim2.new(0, 6, 0, 80)
	page.BackgroundTransparency = 1
	page.ScrollBarThickness = 5
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.AutomaticCanvasSize = Enum.AutomaticSize.Y
	page.Visible = false
	page.Parent = rightPanel

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = page

	tabs[name] = btn
	pages[name] = page

	btn.MouseButton1Click:Connect(function()
		for k, p in pairs(pages) do
			p.Visible = (k == name)
			tabs[k].BackgroundColor3 = (k == name) and Color3.fromRGB(116, 52, 255) or Color3.fromRGB(32, 35, 50)
		end
	end)
	return page
end

local playerPage = createTab("Player")
local combatPage = createTab("Combate")
local espPage = createTab("ESP")
local miscPage = createTab("Misc")
local serverPage = createTab("Server")

pages["Player"].Visible = true
tabs["Player"].BackgroundColor3 = Color3.fromRGB(116, 52, 255)

local function addSwitch(parent, labelText, defaultVal, order)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 38)
	row.BackgroundColor3 = Color3.fromRGB(27, 29, 40)
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Parent = parent
	Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.58, -10, 1, 0)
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

local function addButton(parent, text, color, order)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -8, 0, 34)
	btn.BackgroundColor3 = color or Color3.fromRGB(76, 30, 224)
	btn.Text = text
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.LayoutOrder = order
	btn.Parent = parent
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	return btn
end

local function setSwitchVisual(btn, knob, state)
	if not btn or not knob then return end
	TweenService:Create(knob, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Position = state and UDim2.new(1, -21, 0.5, -9) or UDim2.new(0, 3, 0.5, -9)
	}):Play()
	TweenService:Create(btn, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		BackgroundColor3 = state and Color3.fromRGB(116, 52, 255) or Color3.fromRGB(65, 70, 88)
	}):Play()
end

-- PLAYER
local flyToggle, flyKnob = addSwitch(playerPage, "VOLAR (FLY)", nil, 1)
local noclipToggle, noclipKnob = addSwitch(playerPage, "NOCLIP (ATRAVESAR)", nil, 2)
local speedToggle, speedKnob, speedBox = addSwitch(playerPage, "VELOCIDAD", customSpeed, 3)
local jumpToggle, jumpKnob, jumpBox = addSwitch(playerPage, "SALTO", customJump, 4)
local invisToggle, invisKnob = addSwitch(playerPage, "INVISIBLE (CLON 0.5 + ABAJO)", nil, 5)
local ghostGuardToggle, ghostGuardKnob = addSwitch(playerPage, "GUARDIA ANTI-MUERTE (LOCAL)", nil, 6)
local btnTpGunReturn = addButton(playerPage, "TP al Arma y Volver (Auto)", Color3.fromRGB(36, 98, 210), 7)
local btnTpLobby = addButton(playerPage, "TP al Lobby / Spawn", Color3.fromRGB(48, 138, 88), 8)

-- COMBATE
local autoShotToggle, autoShotKnob = addSwitch(combatPage, "AUTO SHOT (SI TIENES ARMA)", nil, 1)
local killAuraToggle, killAuraKnob = addSwitch(combatPage, "KILL AURA", nil, 2)
local flingMurderToggle, flingMurderKnob = addSwitch(combatPage, "FLING MURDER (CONTINUO)", nil, 3)
local btnFlingOnce = addButton(combatPage, "Fling Murder (Impulso)", Color3.fromRGB(198, 42, 62), 4)
local bringFrontToggle, bringFrontKnob = addSwitch(combatPage, "TRAER TODOS ENFRENTE (LOCAL)", nil, 5)
local btnTpMurderer = addButton(combatPage, "TP al Asesino", Color3.fromRGB(150, 36, 56), 6)
local btnTpSheriff = addButton(combatPage, "TP al Sheriff", Color3.fromRGB(36, 98, 210), 7)

-- ESP
local espToggle, espKnob = addSwitch(espPage, "ESP ROLES (ROJO/AZUL/VERDE)", nil, 1)
local tracersToggle, tracersKnob = addSwitch(espPage, "MARCAS DE NOMBRE Y ROL", nil, 2)
local spectateToggle, spectateKnob = addSwitch(espPage, "ESPIAR JUGADORES", nil, 3)
local btnPrevSpec = addButton(espPage, "Espiar: Jugador Anterior", Color3.fromRGB(52, 58, 84), 4)
local btnNextSpec = addButton(espPage, "Espiar: Siguiente Jugador", Color3.fromRGB(52, 58, 84), 5)
local btnRefreshEsp = addButton(espPage, "Refrescar Roles ESP", Color3.fromRGB(95, 50, 190), 6)

-- MISC
local chancesCard = Instance.new("Frame")
chancesCard.Size = UDim2.new(1, -8, 0, 82)
chancesCard.BackgroundColor3 = Color3.fromRGB(25, 27, 40)
chancesCard.BorderSizePixel = 0
chancesCard.LayoutOrder = 1
chancesCard.Parent = miscPage
Instance.new("UICorner", chancesCard).CornerRadius = UDim.new(0, 8)

local chancesStroke = Instance.new("UIStroke")
chancesStroke.Color = Color3.fromRGB(116, 52, 255)
chancesStroke.Thickness = 1.2
chancesStroke.Parent = chancesCard

local chancesLabel = Instance.new("TextLabel")
chancesLabel.Size = UDim2.new(1, -16, 1, -8)
chancesLabel.Position = UDim2.new(0, 8, 0, 4)
chancesLabel.BackgroundTransparency = 1
chancesLabel.Text = "Posibilidades de roles:\nMurder: --%  |  Sheriff: --%  |  Innocent: --%"
chancesLabel.TextColor3 = Color3.fromRGB(240, 242, 252)
chancesLabel.Font = Enum.Font.GothamBold
chancesLabel.TextSize = 12
chancesLabel.TextWrapped = true
chancesLabel.Parent = chancesCard

local btnMurderChance = addButton(miscPage, "Murder: Ver posibilidad", Color3.fromRGB(198, 42, 62), 2)
local btnSheriffChance = addButton(miscPage, "Sheriff: Ver posibilidad", Color3.fromRGB(36, 98, 210), 3)
local btnInnocentChance = addButton(miscPage, "Innocent: Ver posibilidad", Color3.fromRGB(48, 158, 92), 4)
local coinsToggle, coinsKnob = addSwitch(miscPage, "AUTO MONEDAS (MEJORADO)", nil, 5)
local fullbrightToggle, fullbrightKnob = addSwitch(miscPage, "FULLBRIGHT", nil, 6)
local antiAfkToggle, antiAfkKnob = addSwitch(miscPage, "ANTI-AFK", nil, 7)

-- SERVER
local antiBanToggle, antiBanKnob = addSwitch(serverPage, "ANTI-BAN (RECONEXIÓN / GUARD)", nil, 1)
local btnRejoin = addButton(serverPage, "Reentrar al Servidor", Color3.fromRGB(76, 30, 224), 2)
local btnServerHop = addButton(serverPage, "Cambiar de Servidor (Hop)", Color3.fromRGB(52, 58, 84), 3)
local btnPanicStop = addButton(serverPage, "Apagar ESP / Espiar / Combate", Color3.fromRGB(130, 35, 55), 4)

applyImageWithFallback(splashImage, SPLASH_ASSET_ID, splashFallback)
applyImageWithFallback(artImage, SPLASH_ASSET_ID, artFallback)
setSwitchVisual(antiBanToggle, antiBanKnob, antiBanActive)

-- Discord copy
copyLinkBtn.MouseButton1Click:Connect(function()
	local copied = copyToClipboard(DISCORD_INVITE_LINK)
	if copied then
		copyLinkBtn.Text = "Link copied successfully"
		copyLinkBtn.BackgroundColor3 = Color3.fromRGB(46, 160, 96)
		showToast("Link copied successfully", false)
	else
		copyLinkBtn.Text = "Clipboard N/A"
		copyLinkBtn.BackgroundColor3 = Color3.fromRGB(185, 55, 70)
		showToast("Clipboard not available", true)
	end
	task.delay(2.2, function()
		if copyLinkBtn and copyLinkBtn.Parent then
			copyLinkBtn.Text = "Copy link"
			copyLinkBtn.BackgroundColor3 = Color3.fromRGB(88, 101, 242)
		end
	end)
end)

-- Animaciones menú
local function openMenuAnim()
	menuOpen = true
	mainFrame.Visible = true
	mainFrame.Size = UDim2.new(0, 0, 0, 0)
	mainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	TweenService:Create(mainFrame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = targetSize, Position = targetPos
	}):Play()
end

local function closeMenuAnim()
	menuOpen = false
	local tween = TweenService:Create(mainFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Size = UDim2.new(0, 0, 0, 0), Position = UDim2.new(0.5, 0, 0.5, 0)
	})
	tween:Play()
	tween.Completed:Connect(function()
		if not menuOpen and mainFrame.Parent then mainFrame.Visible = false end
	end)
end

openMenuBtn.MouseButton1Click:Connect(function()
	if menuOpen then closeMenuAnim() else openMenuAnim() end
end)
minBtn.MouseButton1Click:Connect(closeMenuAnim)

-- Clon fantasma local (0.5 transparencia) + cuerpo abajo del mapa
local ghostClone = nil
local savedSurfaceCf = nil

local function destroyGhostClone()
	if ghostClone and ghostClone.Parent then
		ghostClone:Destroy()
	end
	ghostClone = nil
end

local function createGhostClone(char)
	destroyGhostClone()
	if not char then return end
	local ok, clone = pcall(function()
		char.Archivable = true
		return char:Clone()
	end)
	if not ok or not clone then return end
	clone.Name = "Aether_GhostClone_Local"
	for _, obj in ipairs(clone:GetDescendants()) do
		if obj:IsA("Script") or obj:IsA("LocalScript") or obj:IsA("BillboardGui") then
			obj:Destroy()
		elseif obj:IsA("BasePart") then
			obj.Anchored = true
			obj.CanCollide = false
			obj.Transparency = (obj.Name == "HumanoidRootPart") and 1 or 0.5
			obj.LocalTransparencyModifier = 0
		elseif obj:IsA("Decal") or obj:IsA("Texture") then
			obj.Transparency = 0.5
		end
	end
	clone.Parent = workspace
	ghostClone = clone
end

local function setInvisibleGhostMode(state)
	invisibleActive = state
	setSwitchVisual(invisToggle, invisKnob, state)
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not char or not hrp then
		destroyGhostClone()
		return
	end

	if state then
		savedSurfaceCf = hrp.CFrame
		createGhostClone(char)
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.LocalTransparencyModifier = 1
			end
		end
		local underCf = CFrame.new(hrp.Position.X, -140, hrp.Position.Z)
		hrp.CFrame = underCf
		if ghostClone and ghostClone.PrimaryPart then
			ghostClone:SetPrimaryPartCFrame(savedSurfaceCf)
		elseif ghostClone then
			local gHrp = ghostClone:FindFirstChild("HumanoidRootPart")
			if gHrp then gHrp.CFrame = savedSurfaceCf end
		end
	else
		destroyGhostClone()
		if savedSurfaceCf and hrp.Parent then
			hrp.CFrame = savedSurfaceCf + Vector3.new(0, 3, 0)
		end
		for _, obj in ipairs(char:GetDescendants()) do
			if obj:IsA("BasePart") then
				obj.LocalTransparencyModifier = (obj.Name == "HumanoidRootPart") and 1 or 0
			end
		end
	end
end

-- Server Hop real usando API pública de servidores (con respaldo)
local function performServerHop()
	if hopInProgress then return end
	hopInProgress = true

	if not antiBanActive then
		banOverlay.Visible = true
		hopInProgress = false
		return
	end

	queueCleanReloadOnTeleport()
	showToast("Buscando otro servidor...", false)

	local targetJobId = nil
	local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
	local okHttp, body = pcall(function()
		return game:HttpGet(url)
	end)
	if okHttp and type(body) == "string" then
		local okJson, decoded = pcall(function()
			return HttpService:JSONDecode(body)
		end)
		if okJson and decoded and type(decoded.data) == "table" then
			for _, srv in ipairs(decoded.data) do
				if type(srv) == "table" and srv.id ~= game.JobId and (tonumber(srv.playing) or 0) < (tonumber(srv.maxPlayers) or 20) then
					targetJobId = srv.id
					break
				end
			end
		end
	end

	if targetJobId then
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, player)
		end)
	else
		pcall(function()
			TeleportService:Teleport(game.PlaceId, player)
		end)
	end

	task.delay(5, function()
		hopInProgress = false
	end)
end

-- Probabilidades
local function getRoleChances()
	local count = math.max(#Players:GetPlayers(), 1)
	local murderPct = math.clamp((1 / count) * 100, 1, 100)
	local sheriffPct = math.clamp((1 / count) * 100, 1, 100)
	local innocentPct = math.clamp(100 - math.min(murderPct + sheriffPct, 99), 0, 100)
	return murderPct, sheriffPct, innocentPct
end

local function findGunTool(plr)
	for _, c in ipairs({ plr:FindFirstChildOfClass("Backpack"), plr.Character }) do
		if c then
			for _, item in ipairs(c:GetChildren()) do
				if item:IsA("Tool") then
					local n = string.lower(item.Name)
					if string.find(n, "gun", 1, true) or string.find(n, "revolver", 1, true) or string.find(n, "sheriff", 1, true) then
						return item
					end
				end
			end
		end
	end
	return nil
end

local function hasKnifeTool(plr)
	for _, c in ipairs({ plr:FindFirstChildOfClass("Backpack"), plr.Character }) do
		if c then
			for _, item in ipairs(c:GetChildren()) do
				if item:IsA("Tool") then
					local n = string.lower(item.Name)
					if string.find(n, "knife", 1, true) or string.find(n, "cuchillo", 1, true) then
						return true
					end
				end
			end
		end
	end
	return false
end

local function getPlayerRole(plr)
	if hasKnifeTool(plr) then return "Murderer", Color3.fromRGB(235, 45, 65) end
	if findGunTool(plr) then return "Sheriff", Color3.fromRGB(45, 130, 255) end
	return "Innocent", Color3.fromRGB(55, 220, 110)
end

local function clearEspForPlayer(plr)
	local char = plr.Character
	if not char then return end
	local hl = char:FindFirstChild("Aether_ESP_Highlight")
	if hl then hl:Destroy() end
	local head = char:FindFirstChild("Head")
	local tag = head and head:FindFirstChild("Aether_ESP_Tag")
	if tag then tag:Destroy() end
end

local function clearAllEsp()
	for _, plr in ipairs(Players:GetPlayers()) do clearEspForPlayer(plr) end
end

local function updateStatusAndEsp()
	local murdererName, sheriffName = "-", "-"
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
				if lbl then lbl.Text = plr.Name .. " [" .. role .. "]" lbl.TextColor3 = color end
			elseif tag then tag:Destroy() end
		end
	end

	local hasGun = findGunTool(player) ~= nil
	statusLabel.Text = string.format("Murder: %s\nSheriff: %s\nArma: %s\nAnti-Ban: %s", murdererName, sheriffName, hasGun and "SI" or "NO", antiBanActive and "ON" or "OFF")

	local mPct, sPct, iPct = getRoleChances()
	chancesLabel.Text = string.format("Posibilidades de roles:\nMurder: %.1f%%  |  Sheriff: %.1f%%\nInnocent: %.1f%%", mPct, sPct, iPct)
	btnMurderChance.Text = string.format("Murder: %.1f%% probabilidad", mPct)
	btnSheriffChance.Text = string.format("Sheriff: %.1f%% probabilidad", sPct)
	btnInnocentChance.Text = string.format("Innocent: %.1f%% probabilidad", iPct)
end

-- TP arma + volver
local function tpGunAndReturn()
	if gunReturnBusy then return end
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or findGunTool(player) then return end
	local gunDrop = workspace:FindFirstChild("GunDrop", true)
	if not gunDrop then return end
	local gunPart = gunDrop:IsA("BasePart") and gunDrop or gunDrop:FindFirstChildWhichIsA("BasePart", true)
	if not gunPart then return end
	gunReturnBusy = true
	local oldCf = hrp.CFrame
	task.spawn(function()
		local elapsed = 0
		while elapsed < 4 and findGunTool(player) == nil and gunPart and gunPart.Parent do
			if hrp and hrp.Parent then
				hrp.CFrame = gunPart.CFrame + Vector3.new(0, 1.5, 0)
				if type(firetouchinterest) == "function" then
					pcall(function() firetouchinterest(hrp, gunPart, 0) firetouchinterest(hrp, gunPart, 1) end)
				end
			end
			elapsed += task.wait(0.08)
		end
		if hrp and hrp.Parent then hrp.CFrame = oldCf end
		gunReturnBusy = false
		updateStatusAndEsp()
	end)
end

-- Fling Murder
local function flingMurderOnce()
	local myChar = player.Character
	local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myHrp then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and getPlayerRole(plr) == "Murderer" then
			local targetHrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
			if targetHrp then
				local oldCf = myHrp.CFrame
				for _ = 1, 6 do
					if not targetHrp.Parent or not myHrp.Parent then break end
					myHrp.CFrame = targetHrp.CFrame * CFrame.new(0, 0, -1.2)
					myHrp.AssemblyAngularVelocity = Vector3.new(0, 9999, 0)
					myHrp.AssemblyLinearVelocity = Vector3.new(0, 260, 0)
					pcall(function() targetHrp.AssemblyLinearVelocity = (targetHrp.Position - myHrp.Position).Unit * 320 + Vector3.new(0, 180, 0) end)
					task.wait(0.05)
				end
				myHrp.AssemblyAngularVelocity = Vector3.zero
				myHrp.AssemblyLinearVelocity = Vector3.zero
				myHrp.CFrame = oldCf
				break
			end
		end
	end
end

-- Auto Shot
local function runAutoShot()
	local char = player.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local gun = findGunTool(player)
	if not gun then return end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if gun.Parent ~= char and hum then
		pcall(function() hum:EquipTool(gun) end)
		task.wait(0.05)
	end
	local murdererHrp
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and getPlayerRole(plr) == "Murderer" and plr.Character then
			murdererHrp = plr.Character:FindFirstChild("HumanoidRootPart")
			if murdererHrp then break end
		end
	end
	if not murdererHrp then return end
	hrp.CFrame = CFrame.lookAt(hrp.Position, Vector3.new(murdererHrp.Position.X, hrp.Position.Y, murdererHrp.Position.Z))
	pcall(function() gun:Activate() end)
end

local function updateBringFront()
	if not bringFrontActive then return end
	local myHrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not myHrp then return end
	local idx = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == player then continue end
		local tHrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
		if tHrp then
			idx += 1
			local offset = Vector3.new((idx - 1.5) * 3.5, 0, -9)
			pcall(function() tHrp.CFrame = myHrp.CFrame * CFrame.new(offset) tHrp.AssemblyLinearVelocity = Vector3.zero end)
		end
	end
end

-- Fly / Noclip / Velocidad / Salto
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
	pcall(function() hum.UseJumpPower = true hum.JumpPower = jumpActive and customJump or normalJump end)
end

local function applySpectate()
	if not spectateActive then
		local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
		if hum and camera then camera.CameraSubject = hum end
		return
	end
	local others = {}
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid") then table.insert(others, plr) end
	end
	if #others == 0 then return end
	spectateIndex = ((spectateIndex - 1) % #others) + 1
	local targetHum = others[spectateIndex].Character:FindFirstChildOfClass("Humanoid")
	if targetHum and camera then camera.CameraSubject = targetHum end
end

local function setFullbright(state)
	fullbrightActive = state
	setSwitchVisual(fullbrightToggle, fullbrightKnob, state)
	if state then
		Lighting.Brightness = 2.5 Lighting.ClockTime = 14 Lighting.FogEnd = 100000 Lighting.GlobalShadows = false
	else
		Lighting.Brightness = savedLighting.Brightness Lighting.ClockTime = savedLighting.ClockTime Lighting.FogEnd = savedLighting.FogEnd Lighting.GlobalShadows = savedLighting.GlobalShadows
	end
end

local function restoreAll()
	flying, noclip, speedActive, jumpActive, invisibleActive, ghostGuardActive = false, false, false, false, false, false
	killAuraActive, flingMurderActive, autoShotActive, bringFrontActive = false, false, false, false
	espActive, tracersActive, spectateActive, autoCoinsActive, antiAfkActive = false, false, false, false, false
	for _, pair in ipairs({
		{flyToggle, flyKnob}, {noclipToggle, noclipKnob}, {speedToggle, speedKnob}, {jumpToggle, jumpKnob},
		{invisToggle, invisKnob}, {ghostGuardToggle, ghostGuardKnob}, {autoShotToggle, autoShotKnob},
		{killAuraToggle, killAuraKnob}, {flingMurderToggle, flingMurderKnob}, {bringFrontToggle, bringFrontKnob},
		{espToggle, espKnob}, {tracersToggle, tracersKnob}, {spectateToggle, spectateKnob},
		{coinsToggle, coinsKnob}, {antiAfkToggle, antiAfkKnob}
	}) do setSwitchVisual(pair[1], pair[2], false) end
	setInvisibleGhostMode(false)
	setFullbright(false)
	clearAllEsp()
	clearFlyForces()
	applySpectate()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.PlatformStand = false hum.WalkSpeed = normalSpeed
		pcall(function() hum.UseJumpPower = true hum.JumpPower = normalJump end)
	end
	restoreCollisions(char)
	updateStatusAndEsp()
end

-- Conexiones
flyToggle.MouseButton1Click:Connect(function()
	flying = not flying
	if flying and not enableFly(player.Character) then flying = false end
	setSwitchVisual(flyToggle, flyKnob, flying)
	if not flying then clearFlyForces() local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid") if hum then hum.PlatformStand = false end end
end)
noclipToggle.MouseButton1Click:Connect(function() noclip = not noclip setSwitchVisual(noclipToggle, noclipKnob, noclip) if not noclip then restoreCollisions(player.Character) end end)
speedToggle.MouseButton1Click:Connect(function() speedActive = not speedActive setSwitchVisual(speedToggle, speedKnob, speedActive) applySpeed() end)
speedBox.FocusLost:Connect(function() if speedActive then applySpeed() end end)
jumpToggle.MouseButton1Click:Connect(function() jumpActive = not jumpActive setSwitchVisual(jumpToggle, jumpKnob, jumpActive) applyJump() end)
jumpBox.FocusLost:Connect(function() if jumpActive then applyJump() end end)
invisToggle.MouseButton1Click:Connect(function() setInvisibleGhostMode(not invisibleActive) end)
ghostGuardToggle.MouseButton1Click:Connect(function()
	ghostGuardActive = not ghostGuardActive
	setSwitchVisual(ghostGuardToggle, ghostGuardKnob, ghostGuardActive)
end)
btnTpGunReturn.MouseButton1Click:Connect(tpGunAndReturn)
btnTpLobby.MouseButton1Click:Connect(function()
	local sp = workspace:FindFirstChildOfClass("SpawnLocation")
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if sp and hrp then hrp.CFrame = sp.CFrame + Vector3.new(0, 3, 0) end
end)

autoShotToggle.MouseButton1Click:Connect(function() autoShotActive = not autoShotActive setSwitchVisual(autoShotToggle, autoShotKnob, autoShotActive) end)
killAuraToggle.MouseButton1Click:Connect(function() killAuraActive = not killAuraActive setSwitchVisual(killAuraToggle, killAuraKnob, killAuraActive) end)
flingMurderToggle.MouseButton1Click:Connect(function() flingMurderActive = not flingMurderActive setSwitchVisual(flingMurderToggle, flingMurderKnob, flingMurderActive) end)
btnFlingOnce.MouseButton1Click:Connect(flingMurderOnce)
bringFrontToggle.MouseButton1Click:Connect(function() bringFrontActive = not bringFrontActive setSwitchVisual(bringFrontToggle, bringFrontKnob, bringFrontActive) updateBringFront() end)
btnTpMurderer.MouseButton1Click:Connect(function()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if getPlayerRole(plr) == "Murderer" and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			hrp.CFrame = plr.Character.HumanoidRootPart.CFrame + Vector3.new(0, 3, 0) break
		end
	end
end)
btnTpSheriff.MouseButton1Click:Connect(function()
	local hrp = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	for _, plr in ipairs(Players:GetPlayers()) do
		if getPlayerRole(plr) == "Sheriff" and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
			hrp.CFrame = plr.Character.HumanoidRootPart.CFrame + Vector3.new(0, 3, 0) break
		end
	end
end)

espToggle.MouseButton1Click:Connect(function() espActive = not espActive setSwitchVisual(espToggle, espKnob, espActive) updateStatusAndEsp() end)
tracersToggle.MouseButton1Click:Connect(function() tracersActive = not tracersActive setSwitchVisual(tracersToggle, tracersKnob, tracersActive) updateStatusAndEsp() end)
spectateToggle.MouseButton1Click:Connect(function() spectateActive = not spectateActive setSwitchVisual(spectateToggle, spectateKnob, spectateActive) applySpectate() end)
btnPrevSpec.MouseButton1Click:Connect(function() spectateIndex -= 1 spectateActive = true setSwitchVisual(spectateToggle, spectateKnob, true) applySpectate() end)
btnNextSpec.MouseButton1Click:Connect(function() spectateIndex += 1 spectateActive = true setSwitchVisual(spectateToggle, spectateKnob, true) applySpectate() end)
btnRefreshEsp.MouseButton1Click:Connect(updateStatusAndEsp)

btnMurderChance.MouseButton1Click:Connect(updateStatusAndEsp)
btnSheriffChance.MouseButton1Click:Connect(updateStatusAndEsp)
btnInnocentChance.MouseButton1Click:Connect(updateStatusAndEsp)
coinsToggle.MouseButton1Click:Connect(function() autoCoinsActive = not autoCoinsActive setSwitchVisual(coinsToggle, coinsKnob, autoCoinsActive) end)
fullbrightToggle.MouseButton1Click:Connect(function() setFullbright(not fullbrightActive) end)
antiAfkToggle.MouseButton1Click:Connect(function() antiAfkActive = not antiAfkActive setSwitchVisual(antiAfkToggle, antiAfkKnob, antiAfkActive) end)

antiBanToggle.MouseButton1Click:Connect(function() antiBanActive = not antiBanActive setSwitchVisual(antiBanToggle, antiBanKnob, antiBanActive) updateStatusAndEsp() end)
btnRejoin.MouseButton1Click:Connect(function()
	queueCleanReloadOnTeleport()
	pcall(function() TeleportService:Teleport(game.PlaceId, player) end)
end)
btnServerHop.MouseButton1Click:Connect(performServerHop)
btnPanicStop.MouseButton1Click:Connect(restoreAll)
presetBtn.MouseButton1Click:Connect(restoreAll)

local errorConn = GuiService.ErrorMessageChanged:Connect(function(msg)
	if not antiBanActive then return end
	if type(msg) == "string" and (string.find(string.lower(msg), "kick", 1, true) or string.find(string.lower(msg), "disconnect", 1, true)) then
		queueCleanReloadOnTeleport()
		task.delay(2, function() pcall(function() TeleportService:Teleport(game.PlaceId, player) end) end)
	end
end)

player.Idled:Connect(function()
	if antiAfkActive then VirtualUser:CaptureController() VirtualUser:ClickButton2(Vector2.zero) end
end)

local accum = 0
local steppedConn = RunService.Stepped:Connect(function(_, dt)
	camera = workspace.CurrentCamera
	local char = player.Character
	if not char then return end

	if ghostGuardActive then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and hum.Health < hum.MaxHealth then
			pcall(function() hum.Health = hum.MaxHealth end)
		end
	end

	if noclip or invisibleActive then
		for _, part in ipairs(char:GetDescendants()) do
			if part:IsA("BasePart") and part.CanCollide then
				if savedCollide[part] == nil then savedCollide[part] = true end
				part.CanCollide = false
			end
		end
	end

	if invisibleActive then
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			if not savedSurfaceCf then savedSurfaceCf = hrp.CFrame end
			if not ghostClone or not ghostClone.Parent then createGhostClone(char) end
			hrp.CFrame = CFrame.new(hrp.Position.X, -140, hrp.Position.Z)
			if ghostClone then
				local gHrp = ghostClone:FindFirstChild("HumanoidRootPart")
				if gHrp then gHrp.CFrame = savedSurfaceCf end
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
					else velocity = moveDir.Unit * flySpeed end
				end
				if UserInputService:IsKeyDown(Enum.KeyCode.Space) then velocity += Vector3.new(0, flySpeed * 0.75, 0) end
				if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then velocity -= Vector3.new(0, flySpeed * 0.75, 0) end
				bodyVelocity.Velocity = velocity
			end
		end
	end

	accum += dt
	if accum >= 0.35 then
		accum = 0
		updateStatusAndEsp()
		if autoShotActive then runAutoShot() end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		if hrp then
			if killAuraActive then
				local tool = char:FindFirstChildOfClass("Tool")
				if tool then
					for _, plr in ipairs(Players:GetPlayers()) do
						if plr ~= player and plr.Character and plr.Character:FindFirstChild("HumanoidRootPart") then
							if (plr.Character.HumanoidRootPart.Position - hrp.Position).Magnitude <= 14 then pcall(function() tool:Activate() end) end
						end
					end
				end
			end
			if flingMurderActive then flingMurderOnce() end
			if autoCoinsActive and not gunReturnBusy then
				local nearestCoin, bestDist = nil, 220
				for _, obj in ipairs(workspace:GetDescendants()) do
					if obj:IsA("BasePart") and string.find(string.lower(obj.Name), "coin", 1, true) then
						local d = (obj.Position - hrp.Position).Magnitude
						if d < bestDist then bestDist = d nearestCoin = obj end
						if d < 180 and type(firetouchinterest) == "function" then
							pcall(function() firetouchinterest(hrp, obj, 0) firetouchinterest(hrp, obj, 1) end)
						end
					end
				end
				if nearestCoin and bestDist > 4 then hrp.CFrame = nearestCoin.CFrame + Vector3.new(0, 2, 0) end
			end
		end
	end
end)

local charAddedConn = player.CharacterAdded:Connect(function(newChar)
	clearFlyForces()
	table.clear(savedCollide)
	destroyGhostClone()
	local hum = newChar:WaitForChild("Humanoid", 5)
	if not hum then return end
	if flying then task.wait(0.1) enableFly(newChar) end
	if speedActive then hum.WalkSpeed = customSpeed end
	if jumpActive then pcall(function() hum.UseJumpPower = true hum.JumpPower = customJump end) end
	if invisibleActive then task.wait(0.15) setInvisibleGhostMode(true) end
	if spectateActive then applySpectate() end
	updateStatusAndEsp()
end)

closeBtn.MouseButton1Click:Connect(function()
	restoreAll()
	destroyGhostClone()
	if steppedConn then steppedConn:Disconnect() end
	if charAddedConn then charAddedConn:Disconnect() end
	if errorConn then errorConn:Disconnect() end
	screenGui:Destroy()
end)

-- 5. SPLASH (5s)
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
	updateStatusAndEsp()
end)
