local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ProximityPromptService = game:GetService("ProximityPromptService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- Stable, bounded camera zoom: prevent accidental infinite zoom in/out.
player.CameraMode = Enum.CameraMode.Classic
player.CameraMinZoomDistance = 7
player.CameraMaxZoomDistance = 24

-- Keep a visible boot diagnostic instead of leaving players in an empty world.
local bootGui = Instance.new("ScreenGui")
bootGui.Name = "NestRaidersBootDiagnostic"
bootGui.ResetOnSpawn = false
bootGui.DisplayOrder = 1000
bootGui.Parent = playerGui

local bootCard = Instance.new("Frame")
bootCard.AnchorPoint = Vector2.new(0.5, 0.5)
bootCard.Position = UDim2.fromScale(0.5, 0.5)
bootCard.Size = UDim2.new(0.9, 0, 0, 132)
local bootCardSize = Instance.new("UISizeConstraint")
bootCardSize.MinSize = Vector2.new(260, 132)
bootCardSize.MaxSize = Vector2.new(420, 132)
bootCardSize.Parent = bootCard
bootCard.BackgroundColor3 = Color3.fromRGB(27, 39, 48)
bootCard.BorderSizePixel = 0
bootCard.Parent = bootGui
local bootCorner = Instance.new("UICorner")
bootCorner.CornerRadius = UDim.new(0, 14)
bootCorner.Parent = bootCard
local bootText = Instance.new("TextLabel")
bootText.BackgroundTransparency = 1
bootText.Position = UDim2.fromOffset(18, 14)
bootText.Size = UDim2.new(1, -36, 1, -28)
bootText.Font = Enum.Font.GothamBold
bootText.TextSize = 16
bootText.TextWrapped = true
bootText.TextColor3 = Color3.fromRGB(245, 242, 226)
bootText.Text = "NEST RAIDERS\nПодключаем игровые системы..."
bootText.Parent = bootCard

local remotes = ReplicatedStorage:WaitForChild("NestRaidersRemotes", 20)
if not remotes then
    bootText.Text = "NEST RAIDERS\nСервер не запустил игровые службы. Открой View → Output в Roblox Studio и проверь красные ошибки."
    warn("[NEST RAIDERS] Boot failed: NestRaidersRemotes was not created by the server.")
    return
end

local function waitRemote(name)
    local remote = remotes:WaitForChild(name, 20)
    if not remote then
        bootText.Text = "NEST RAIDERS\nНе создана серверная функция: " .. name .. ". Проверь ошибки в Output."
        warn("[NEST RAIDERS] Boot failed: missing RemoteFunction " .. name)
    end
    return remote
end

local inventoryRemote = waitRemote("CompanionInventory")
local shopRemote = waitRemote("EggShop")
local collectionRemote = waitRemote("CollectionBook")
local bondJournalRemote = waitRemote("BondJournal")
local nestRemote = waitRemote("NestUpgrade")
local displayRemote = waitRemote("DisplayPets")
local decorRemote = waitRemote("NestDecor")
local buildRemote = waitRemote("NestBuild")
local visitRemote = waitRemote("IslandVisit")
local contestRemote = waitRemote("IslandContest")
local publicProfileRemote = waitRemote("PublicProfile")
local raidRemote = waitRemote("RaidBoard")
local hatchRevealRemote = remotes:WaitForChild("HatchReveal", 20)

if not (inventoryRemote and shopRemote and collectionRemote and bondJournalRemote and nestRemote and displayRemote
    and decorRemote and buildRemote and visitRemote and contestRemote and publicProfileRemote and raidRemote
    and hatchRevealRemote and hatchRevealRemote:IsA("RemoteEvent")) then
    bootText.Text = "NEST RAIDERS\nНе запущена система вылупления питомцев. Проверь EggService в ServerScriptService."
    warn("[NEST RAIDERS] Boot failed: missing HatchReveal RemoteEvent.")
    return
end

bootGui:Destroy()

local gui = Instance.new("ScreenGui")
gui.Name = "NestRaidersHUD"
gui.ResetOnSpawn = false
gui:SetAttribute("ClientReady", false)
gui.Parent = playerGui

-- Scale the complete HUD to the available viewport, especially on phones.
local hudScale = Instance.new("UIScale")
hudScale.Name = "ResponsiveHudScale"
hudScale.Parent = gui
local cameraViewportConnection
local function updateHudScale()
    local currentCamera = Workspace.CurrentCamera
    local viewport = currentCamera and currentCamera.ViewportSize or Vector2.new(1280, 720)
    local widthScale = viewport.X / 900
    local heightScale = viewport.Y / 620
    local scale = math.min(widthScale, heightScale, 1)
    local compactFit = math.min(viewport.X / 300, viewport.Y / 340, 1)
    local minimumScale = (viewport.X < 300 or viewport.Y < 360)
        and math.clamp(compactFit, 0.68, 0.9)
        or (viewport.X < 600 and 0.9 or 0.82)
    hudScale.Scale = math.clamp(scale, minimumScale, 1)
end

local function bindHudCamera()
    if cameraViewportConnection then
        cameraViewportConnection:Disconnect()
        cameraViewportConnection = nil
    end
    updateHudScale()
    local currentCamera = Workspace.CurrentCamera
    if currentCamera then
        cameraViewportConnection = currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateHudScale)
    end
end

bindHudCamera()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindHudCamera)

local function addCorner(parent, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = parent
end

local function addStroke(parent, color, thickness)
    local stroke = Instance.new("UIStroke")
    stroke.Color = color
    stroke.Thickness = thickness
    stroke.Parent = parent
end

local panel = Instance.new("Frame")
panel.Name = "StatusPanel"
panel.Position = UDim2.fromOffset(18, 18)
panel.Size = UDim2.fromOffset(250, 132)
panel.BackgroundColor3 = Color3.fromRGB(28, 45, 55)
panel.BackgroundTransparency = 0.08
panel.BorderSizePixel = 0
panel.Parent = gui
addCorner(panel, 16)
addStroke(panel, Color3.fromRGB(123, 211, 163), 2)

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1
title.Position = UDim2.fromOffset(14, 7)
title.Size = UDim2.new(1, -28, 0, 25)
title.Font = Enum.Font.GothamBlack
title.Text = "NEST RAIDERS"
title.TextColor3 = Color3.fromRGB(255, 224, 135)
title.TextSize = 18
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = panel

local stats = Instance.new("TextLabel")
stats.Name = "Stats"
stats.BackgroundTransparency = 1
stats.Position = UDim2.fromOffset(14, 36)
stats.Size = UDim2.new(1, -28, 0, 84)
stats.Font = Enum.Font.GothamBold
stats.TextColor3 = Color3.fromRGB(241, 247, 236)
stats.TextSize = 15
stats.TextXAlignment = Enum.TextXAlignment.Left
stats.TextYAlignment = Enum.TextYAlignment.Top
stats.Text = "Загрузка гнезда..."
stats.Parent = panel

-- Compact live island strip: synced in-game time, day/night phase and weather.
local worldInfo = Instance.new("Frame")
worldInfo.Name = "WorldInfo"
worldInfo.AnchorPoint = Vector2.new(0.5, 0)
worldInfo.Position = UDim2.new(0.5, 0, 0, 14)
worldInfo.Size = UDim2.fromOffset(252, 34)
worldInfo.BackgroundColor3 = Color3.fromRGB(28, 45, 55)
worldInfo.BackgroundTransparency = 0.08
worldInfo.BorderSizePixel = 0
worldInfo.Parent = gui
addCorner(worldInfo, 12)
addStroke(worldInfo, Color3.fromRGB(123, 211, 163), 1.4)

local worldInfoText = Instance.new("TextLabel")
worldInfoText.Name = "WorldInfoText"
worldInfoText.BackgroundTransparency = 1
worldInfoText.Position = UDim2.fromOffset(8, 0)
worldInfoText.Size = UDim2.new(1, -16, 1, 0)
worldInfoText.Font = Enum.Font.GothamBold
worldInfoText.Text = "14:00  ·  ДЕНЬ  ·  ЯСНО"
worldInfoText.TextColor3 = Color3.fromRGB(241, 247, 236)
worldInfoText.TextSize = 11
worldInfoText.TextXAlignment = Enum.TextXAlignment.Center
worldInfoText.Parent = worldInfo

local function updateWorldInfo()
    local clockTime = Lighting.ClockTime
    local hour = math.floor(clockTime) % 24
    local minute = math.floor((clockTime % 1) * 60)
    local worldFolder = Workspace:FindFirstChild("NestRaidersWorld")
    local phase = worldFolder and worldFolder:GetAttribute("WorldTimeLabel") or ((hour >= 19 or hour < 6) and "Ночь" or "День")
    local weather = worldFolder and worldFolder:GetAttribute("WorldWeatherLabel") or "Ясно"
    worldInfoText.Text = string.format("%02d:%02d  ·  %s  ·  %s", hour, minute, string.upper(tostring(phase)), tostring(weather))
end

local function bindWorldInfo()
    local worldFolder = Workspace:FindFirstChild("NestRaidersWorld")
    if worldFolder then
        worldFolder:GetAttributeChangedSignal("WorldTimeLabel"):Connect(updateWorldInfo)
        worldFolder:GetAttributeChangedSignal("WorldWeatherLabel"):Connect(updateWorldInfo)
    end
    updateWorldInfo()
end
Workspace.ChildAdded:Connect(function(child)
    if child.Name == "NestRaidersWorld" then
        task.defer(bindWorldInfo)
    end
end)
Lighting:GetPropertyChangedSignal("ClockTime"):Connect(updateWorldInfo)
bindWorldInfo()

local inventoryButton = Instance.new("TextButton")
inventoryButton.Name = "InventoryButton"
inventoryButton.Position = UDim2.fromOffset(18, 162)
inventoryButton.Size = UDim2.fromOffset(250, 46)
inventoryButton.BackgroundColor3 = Color3.fromRGB(64, 132, 105)
inventoryButton.Text = "МОИ ПИТОМЦЫ"
inventoryButton.TextColor3 = Color3.fromRGB(255, 255, 245)
inventoryButton.TextSize = 15
inventoryButton.Font = Enum.Font.GothamBlack
inventoryButton.AutoButtonColor = true
inventoryButton.Parent = gui
addCorner(inventoryButton, 12)
addStroke(inventoryButton, Color3.fromRGB(155, 226, 178), 1.5)

local shopButton = Instance.new("TextButton")
shopButton.Name = "EggShopButton"
shopButton.Position = UDim2.fromOffset(18, 216)
shopButton.Size = UDim2.fromOffset(250, 46)
shopButton.BackgroundColor3 = Color3.fromRGB(197, 143, 62)
shopButton.Text = "МАГАЗИН ЯИЦ"
shopButton.TextColor3 = Color3.fromRGB(255, 255, 245)
shopButton.TextSize = 15
shopButton.Font = Enum.Font.GothamBlack
shopButton.Parent = gui
addCorner(shopButton, 12)
addStroke(shopButton, Color3.fromRGB(255, 213, 133), 1.5)

local shopPanel = Instance.new("Frame")
shopPanel.Name = "EggShopPanel"
shopPanel.AnchorPoint = Vector2.new(0.5, 0.5)
shopPanel.Position = UDim2.fromScale(0.5, 0.5)
shopPanel.Size = UDim2.new(0.94, 0, 0.82, 0)
shopPanel.BackgroundColor3 = Color3.fromRGB(27, 40, 52)
shopPanel.BorderSizePixel = 0
shopPanel.Visible = false
shopPanel.Parent = gui
addCorner(shopPanel, 20)
addStroke(shopPanel, Color3.fromRGB(229, 184, 104), 2)
local shopGradient = Instance.new("UIGradient")
shopGradient.Color = ColorSequence.new(
    Color3.fromRGB(49, 63, 72),
    Color3.fromRGB(24, 36, 49)
)
shopGradient.Rotation = 90
shopGradient.Parent = shopPanel

local shopSize = Instance.new("UISizeConstraint")
shopSize.MinSize = Vector2.new(300, 340)
shopSize.MaxSize = Vector2.new(620, 680)
shopSize.Parent = shopPanel

local shopTitle = Instance.new("TextLabel")
shopTitle.BackgroundTransparency = 1
shopTitle.Position = UDim2.fromOffset(18, 12)
shopTitle.Size = UDim2.new(1, -76, 0, 30)
shopTitle.Font = Enum.Font.GothamBlack
shopTitle.Text = "ЛАВКА ЯИЦ"
shopTitle.TextColor3 = Color3.fromRGB(255, 220, 145)
shopTitle.TextSize = 18
shopTitle.TextXAlignment = Enum.TextXAlignment.Left
shopTitle.Parent = shopPanel

local shopSubtitle = Instance.new("TextLabel")
shopSubtitle.Name = "ShopSubtitle"
shopSubtitle.BackgroundTransparency = 1
shopSubtitle.Position = UDim2.fromOffset(18, 36)
shopSubtitle.Size = UDim2.new(1, -76, 0, 15)
shopSubtitle.Font = Enum.Font.GothamMedium
shopSubtitle.Text = "ЯЙЦА ИЗ ОТКРЫТЫХ БИОМОВ · В КАЖДОМ ТРИ ВИДА"
shopSubtitle.TextColor3 = Color3.fromRGB(189, 208, 195)
shopSubtitle.TextSize = 8
shopSubtitle.TextXAlignment = Enum.TextXAlignment.Left
shopSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
shopSubtitle.Parent = shopPanel

local shopDivider = Instance.new("Frame")
shopDivider.Name = "ShopHeaderAccent"
shopDivider.Position = UDim2.fromOffset(16, 56)
shopDivider.Size = UDim2.new(1, -32, 0, 2)
shopDivider.BackgroundColor3 = Color3.fromRGB(207, 164, 91)
shopDivider.BorderSizePixel = 0
shopDivider.Parent = shopPanel
addCorner(shopDivider, 2)

local shopClose = Instance.new("TextButton")
shopClose.AnchorPoint = Vector2.new(1, 0)
shopClose.Position = UDim2.new(1, -12, 0, 10)
shopClose.Size = UDim2.fromOffset(36, 34)
shopClose.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
shopClose.Text = "✕"
shopClose.TextColor3 = Color3.new(1, 1, 1)
shopClose.TextSize = 18
shopClose.Font = Enum.Font.GothamBold
shopClose.Parent = shopPanel
addCorner(shopClose, 10)

local shopBalance = Instance.new("TextLabel")
shopBalance.BackgroundTransparency = 1
shopBalance.Position = UDim2.fromOffset(16, 64)
shopBalance.Size = UDim2.new(1, -32, 0, 25)
shopBalance.BackgroundColor3 = Color3.fromRGB(48, 70, 68)
shopBalance.BackgroundTransparency = 0.05
shopBalance.Font = Enum.Font.GothamBold
shopBalance.TextColor3 = Color3.fromRGB(230, 243, 211)
shopBalance.TextSize = 11
shopBalance.TextXAlignment = Enum.TextXAlignment.Left
shopBalance.Parent = shopPanel
addCorner(shopBalance, 8)
local shopBalancePadding = Instance.new("UIPadding")
shopBalancePadding.PaddingLeft = UDim.new(0, 10)
shopBalancePadding.Parent = shopBalance

local shopList = Instance.new("ScrollingFrame")
shopList.Position = UDim2.fromOffset(12, 98)
shopList.Size = UDim2.new(1, -24, 1, -110)
shopList.BackgroundTransparency = 1
shopList.BorderSizePixel = 0
shopList.ScrollBarThickness = 4
shopList.ScrollingDirection = Enum.ScrollingDirection.Y
shopList.AutomaticCanvasSize = Enum.AutomaticSize.Y
shopList.CanvasSize = UDim2.new()
shopList.Parent = shopPanel

local shopLayout = Instance.new("UIListLayout")
shopLayout.Padding = UDim.new(0, 9)
shopLayout.SortOrder = Enum.SortOrder.LayoutOrder
shopLayout.Parent = shopList

local collectionButton = Instance.new("TextButton")
collectionButton.Name = "CollectionBookButton"
collectionButton.Position = UDim2.fromOffset(18, 270)
collectionButton.Size = UDim2.fromOffset(250, 46)
collectionButton.BackgroundColor3 = Color3.fromRGB(91, 111, 157)
collectionButton.Text = "КНИГА КОЛЛЕКЦИОНЕРА"
collectionButton.TextColor3 = Color3.fromRGB(255, 255, 245)
collectionButton.TextSize = 14
collectionButton.Font = Enum.Font.GothamBlack
collectionButton.Parent = gui
addCorner(collectionButton, 12)
addStroke(collectionButton, Color3.fromRGB(167, 190, 238), 1.5)

local bondJournalButton = Instance.new("TextButton")
bondJournalButton.Name = "BondJournalButton"
bondJournalButton.Position = UDim2.fromOffset(18, 324)
bondJournalButton.Size = UDim2.fromOffset(250, 46)
bondJournalButton.BackgroundColor3 = Color3.fromRGB(92, 116, 91)
bondJournalButton.Text = "ДНЕВНИК ДРУЖБЫ"
bondJournalButton.TextColor3 = Color3.fromRGB(255, 255, 245)
bondJournalButton.TextSize = 14
bondJournalButton.Font = Enum.Font.GothamBlack
bondJournalButton.Parent = gui
addCorner(bondJournalButton, 12)
addStroke(bondJournalButton, Color3.fromRGB(178, 211, 145), 1.5)

local nestButton = Instance.new("TextButton")
nestButton.Name = "NestUpgradeButton"
nestButton.Position = UDim2.fromOffset(18, 324)
nestButton.Size = UDim2.fromOffset(250, 46)
nestButton.BackgroundColor3 = Color3.fromRGB(91, 143, 111)
nestButton.Text = "УЛУЧШИТЬ ГНЕЗДО"
nestButton.TextColor3 = Color3.fromRGB(255, 255, 245)
nestButton.TextSize = 14
nestButton.Font = Enum.Font.GothamBlack
nestButton.Parent = gui
addCorner(nestButton, 12)
addStroke(nestButton, Color3.fromRGB(164, 220, 169), 1.5)

local nestPanel = Instance.new("Frame")
nestPanel.Name = "NestUpgradePanel"
nestPanel.AnchorPoint = Vector2.new(0.5, 0.5)
nestPanel.Position = UDim2.fromScale(0.5, 0.5)
nestPanel.Size = UDim2.new(0.9, 0, 0.78, 0)
nestPanel.BackgroundColor3 = Color3.fromRGB(24, 43, 46)
nestPanel.BorderSizePixel = 0
nestPanel.Visible = false
nestPanel.Parent = gui
addCorner(nestPanel, 20)
addStroke(nestPanel, Color3.fromRGB(143, 206, 157), 2)
local nestGradient = Instance.new("UIGradient")
nestGradient.Color = ColorSequence.new(Color3.fromRGB(37, 67, 65), Color3.fromRGB(22, 36, 47))
nestGradient.Rotation = 90
nestGradient.Parent = nestPanel

local nestSize = Instance.new("UISizeConstraint")
nestSize.MinSize = Vector2.new(290, 360)
nestSize.MaxSize = Vector2.new(460, 500)
nestSize.Parent = nestPanel

local nestTitle = Instance.new("TextLabel")
nestTitle.BackgroundTransparency = 1
nestTitle.Position = UDim2.fromOffset(18, 13)
nestTitle.Size = UDim2.new(1, -76, 0, 30)
nestTitle.Font = Enum.Font.GothamBlack
nestTitle.Text = "МОЁ ГНЕЗДО"
nestTitle.TextColor3 = Color3.fromRGB(203, 239, 190)
nestTitle.TextSize = 18
nestTitle.TextXAlignment = Enum.TextXAlignment.Left
nestTitle.Parent = nestPanel

local nestClose = Instance.new("TextButton")
nestClose.AnchorPoint = Vector2.new(1, 0)
nestClose.Position = UDim2.new(1, -12, 0, 10)
nestClose.Size = UDim2.fromOffset(38, 34)
nestClose.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
nestClose.Text = "✕"
nestClose.TextColor3 = Color3.new(1, 1, 1)
nestClose.TextSize = 18
nestClose.Font = Enum.Font.GothamBold
nestClose.Parent = nestPanel
addCorner(nestClose, 10)

local nestLevel = Instance.new("TextLabel")
nestLevel.BackgroundTransparency = 1
nestLevel.Position = UDim2.fromOffset(18, 54)
nestLevel.Size = UDim2.new(1, -36, 0, 32)
nestLevel.Font = Enum.Font.GothamBlack
nestLevel.Text = "Уровень гнезда · 1 / 5"
nestLevel.TextColor3 = Color3.fromRGB(255, 231, 176)
nestLevel.TextSize = 20
nestLevel.TextXAlignment = Enum.TextXAlignment.Left
nestLevel.Parent = nestPanel

local nestDescription = Instance.new("TextLabel")
nestDescription.BackgroundTransparency = 1
nestDescription.Position = UDim2.fromOffset(18, 88)
nestDescription.Size = UDim2.new(1, -36, 0, 42)
nestDescription.Font = Enum.Font.GothamMedium
nestDescription.Text = "Твоё личное пространство: заботься о питомцах, украшай остров и развивай гнездо."
nestDescription.TextColor3 = Color3.fromRGB(203, 220, 209)
nestDescription.TextSize = 12
nestDescription.TextWrapped = true
nestDescription.TextXAlignment = Enum.TextXAlignment.Left
nestDescription.TextYAlignment = Enum.TextYAlignment.Top
nestDescription.Parent = nestPanel

local nestStats = Instance.new("Frame")
nestStats.Name = "NestOverviewStats"
nestStats.Position = UDim2.fromOffset(14, 128)
nestStats.Size = UDim2.new(1, -28, 0, 64)
nestStats.BackgroundColor3 = Color3.fromRGB(31, 54, 58)
nestStats.BorderSizePixel = 0
nestStats.Parent = nestPanel
addCorner(nestStats, 12)
local nestStatsLayout = Instance.new("UIListLayout")
nestStatsLayout.FillDirection = Enum.FillDirection.Horizontal
nestStatsLayout.HorizontalAlignment = Enum.HorizontalAlignment.Center
nestStatsLayout.VerticalAlignment = Enum.VerticalAlignment.Center
nestStatsLayout.Padding = UDim.new(0, 4)
nestStatsLayout.Parent = nestStats

local function makeNestStat(name, initial, color)
    local item = Instance.new("Frame")
    item.Name = name
    item.Size = UDim2.new(1 / 3, -6, 1, -10)
    item.BackgroundColor3 = Color3.fromRGB(40, 69, 70)
    item.BorderSizePixel = 0
    item.Parent = nestStats
    addCorner(item, 9)
    local value = Instance.new("TextLabel")
    value.Name = "Value"
    value.BackgroundTransparency = 1
    value.Position = UDim2.fromOffset(4, 7)
    value.Size = UDim2.new(1, -8, 0, 23)
    value.Font = Enum.Font.GothamBlack
    value.Text = initial
    value.TextColor3 = color
    value.TextSize = 16
    value.Parent = item
    local caption = Instance.new("TextLabel")
    caption.BackgroundTransparency = 1
    caption.Position = UDim2.fromOffset(3, 31)
    caption.Size = UDim2.new(1, -6, 0, 18)
    caption.Font = Enum.Font.GothamMedium
    caption.Text = name
    caption.TextColor3 = Color3.fromRGB(194, 216, 207)
    caption.TextSize = 9
    caption.Parent = item
    return value
end
local nestCoinsValue = makeNestStat("МОНЕТЫ", "0", Color3.fromRGB(255, 218, 130))
local nestPetsValue = makeNestStat("ПИТОМЦЫ", "0", Color3.fromRGB(175, 221, 255))
local nestIncomeValue = makeNestStat("ДОХОД / 10 СЕК.", "—", Color3.fromRGB(155, 238, 185))
player:GetAttributeChangedSignal("Coins"):Connect(function()
    nestCoinsValue.Text = tostring(player:GetAttribute("Coins") or 0)
end)
player:GetAttributeChangedSignal("CompanionCount"):Connect(function()
    nestPetsValue.Text = tostring(player:GetAttribute("CompanionCount") or 0)
end)

local nestShortcutsTitle = Instance.new("TextLabel")
nestShortcutsTitle.BackgroundTransparency = 1
nestShortcutsTitle.Position = UDim2.fromOffset(18, 198)
nestShortcutsTitle.Size = UDim2.new(1, -36, 0, 22)
nestShortcutsTitle.Font = Enum.Font.GothamBlack
nestShortcutsTitle.Text = "УПРАВЛЕНИЕ ГНЕЗДОМ"
nestShortcutsTitle.TextColor3 = Color3.fromRGB(219, 235, 221)
nestShortcutsTitle.TextSize = 12
nestShortcutsTitle.TextXAlignment = Enum.TextXAlignment.Left
nestShortcutsTitle.Parent = nestPanel

local nestShortcutGrid = Instance.new("Frame")
nestShortcutGrid.BackgroundTransparency = 1
nestShortcutGrid.Position = UDim2.fromOffset(14, 224)
nestShortcutGrid.Size = UDim2.new(1, -28, 0, 76)
nestShortcutGrid.Parent = nestPanel
local nestShortcutLayout = Instance.new("UIGridLayout")
nestShortcutLayout.CellSize = UDim2.new(0.5, -5, 0, 34)
nestShortcutLayout.CellPadding = UDim2.fromOffset(8, 6)
nestShortcutLayout.SortOrder = Enum.SortOrder.LayoutOrder
nestShortcutLayout.Parent = nestShortcutGrid

local function makeNestShortcut(name, label, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.Text = label
    button.TextColor3 = Color3.fromRGB(248, 250, 244)
    button.TextSize = 11
    button.Font = Enum.Font.GothamBlack
    button.Parent = nestShortcutGrid
    addCorner(button, 10)
    return button
end
local nestDisplayShortcut = makeNestShortcut("NestDisplayShortcut", "ПИТОМЦЫ НА ВИТРИНАХ", Color3.fromRGB(72, 119, 153))
local nestDecorShortcut = makeNestShortcut("NestDecorShortcut", "УКРАШЕНИЯ", Color3.fromRGB(139, 91, 132))
local nestBuildShortcut = makeNestShortcut("NestBuildShortcut", "СТРОИТЕЛЬСТВО", Color3.fromRGB(133, 105, 69))
local nestUpgradeShortcut = makeNestShortcut("NestUpgradeShortcut", "УЛУЧШИТЬ ГНЕЗДО", Color3.fromRGB(70, 135, 92))

local nestUpgrade = Instance.new("TextButton")
nestUpgrade.Position = UDim2.new(0, 18, 1, -52)
nestUpgrade.Size = UDim2.new(1, -36, 0, 40)
nestUpgrade.BackgroundColor3 = Color3.fromRGB(83, 151, 103)
nestUpgrade.Text = "УЛУЧШИТЬ"
nestUpgrade.TextColor3 = Color3.fromRGB(255, 255, 245)
nestUpgrade.TextSize = 15
nestUpgrade.Font = Enum.Font.GothamBlack
nestUpgrade.Parent = nestPanel
addCorner(nestUpgrade, 11)

local displayButton = Instance.new("TextButton")
displayButton.Name = "DisplayPetsButton"
displayButton.Position = UDim2.fromOffset(18, 376)
displayButton.Size = UDim2.fromOffset(250, 46)
displayButton.BackgroundColor3 = Color3.fromRGB(104, 133, 170)
displayButton.Text = "ПИТОМЦЫ НА ВИТРИНАХ"
displayButton.TextColor3 = Color3.fromRGB(255, 255, 245)
displayButton.TextSize = 13
displayButton.Font = Enum.Font.GothamBlack
displayButton.Parent = gui
addCorner(displayButton, 12)
addStroke(displayButton, Color3.fromRGB(177, 207, 239), 1.5)

local displayPanel = Instance.new("Frame")
displayPanel.Name = "DisplayPetsPanel"
displayPanel.AnchorPoint = Vector2.new(0.5, 0.5)
displayPanel.Position = UDim2.fromScale(0.5, 0.5)
displayPanel.Size = UDim2.new(0.9, 0, 0.76, 0)
displayPanel.BackgroundColor3 = Color3.fromRGB(31, 45, 59)
displayPanel.BorderSizePixel = 0
displayPanel.Visible = false
displayPanel.Parent = gui
addCorner(displayPanel, 18)
addStroke(displayPanel, Color3.fromRGB(148, 190, 227), 2)

local displaySize = Instance.new("UISizeConstraint")
displaySize.MinSize = Vector2.new(290, 330)
displaySize.MaxSize = Vector2.new(480, 580)
displaySize.Parent = displayPanel

local displayTitle = Instance.new("TextLabel")
displayTitle.BackgroundTransparency = 1
displayTitle.Position = UDim2.fromOffset(18, 12)
displayTitle.Size = UDim2.new(1, -76, 0, 30)
displayTitle.Font = Enum.Font.GothamBlack
displayTitle.Text = "ПИТОМЦЫ В ГНЕЗДЕ"
displayTitle.TextColor3 = Color3.fromRGB(213, 232, 255)
displayTitle.TextSize = 18
displayTitle.TextXAlignment = Enum.TextXAlignment.Left
displayTitle.Parent = displayPanel

local displayClose = Instance.new("TextButton")
displayClose.AnchorPoint = Vector2.new(1, 0)
displayClose.Position = UDim2.new(1, -12, 0, 10)
displayClose.Size = UDim2.fromOffset(38, 34)
displayClose.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
displayClose.Text = "✕"
displayClose.TextColor3 = Color3.new(1, 1, 1)
displayClose.TextSize = 18
displayClose.Font = Enum.Font.GothamBold
displayClose.Parent = displayPanel
addCorner(displayClose, 10)

local displayIncome = Instance.new("TextLabel")
displayIncome.BackgroundTransparency = 1
displayIncome.Position = UDim2.fromOffset(18, 48)
displayIncome.Size = UDim2.new(1, -36, 0, 44)
displayIncome.Font = Enum.Font.GothamMedium
displayIncome.TextColor3 = Color3.fromRGB(199, 222, 212)
displayIncome.TextSize = 13
displayIncome.TextWrapped = true
displayIncome.TextXAlignment = Enum.TextXAlignment.Left
displayIncome.Parent = displayPanel

local collectDisplay = Instance.new("TextButton")
collectDisplay.Position = UDim2.fromOffset(14, 94)
collectDisplay.Size = UDim2.new(1, -28, 0, 38)
collectDisplay.BackgroundColor3 = Color3.fromRGB(185, 143, 65)
collectDisplay.Text = "СОБРАТЬ МОНЕТЫ"
collectDisplay.TextColor3 = Color3.fromRGB(255, 255, 245)
collectDisplay.TextSize = 14
collectDisplay.Font = Enum.Font.GothamBlack
collectDisplay.Parent = displayPanel
addCorner(collectDisplay, 10)

local displayList = Instance.new("ScrollingFrame")
displayList.Position = UDim2.fromOffset(12, 142)
displayList.Size = UDim2.new(1, -24, 1, -154)
displayList.BackgroundTransparency = 1
displayList.BorderSizePixel = 0
displayList.ScrollBarThickness = 6
displayList.AutomaticCanvasSize = Enum.AutomaticSize.Y
displayList.Parent = displayPanel

local displayLayout = Instance.new("UIListLayout")
displayLayout.Padding = UDim.new(0, 8)
displayLayout.SortOrder = Enum.SortOrder.LayoutOrder
displayLayout.Parent = displayList

local decorButton = Instance.new("TextButton")
decorButton.Name = "NestDecorButton"
decorButton.Position = UDim2.fromOffset(18, 430)
decorButton.Size = UDim2.fromOffset(250, 46)
decorButton.BackgroundColor3 = Color3.fromRGB(169, 111, 157)
decorButton.Text = "УКРАСИТЬ ГНЕЗДО"
decorButton.TextColor3 = Color3.fromRGB(255, 255, 245)
decorButton.TextSize = 14
decorButton.Font = Enum.Font.GothamBlack
decorButton.Parent = gui
addCorner(decorButton, 12)
addStroke(decorButton, Color3.fromRGB(226, 174, 214), 1.5)

local buildButton = Instance.new("TextButton")
buildButton.Name = "IslandBuildButton"
buildButton.Position = UDim2.fromOffset(18, 484)
buildButton.Size = UDim2.fromOffset(250, 46)
buildButton.BackgroundColor3 = Color3.fromRGB(77, 132, 165)
buildButton.Text = "СТРОИТЬ ОСТРОВ"
buildButton.TextColor3 = Color3.fromRGB(255, 255, 245)
buildButton.TextSize = 14
buildButton.Font = Enum.Font.GothamBlack
buildButton.Parent = gui
addCorner(buildButton, 12)
addStroke(buildButton, Color3.fromRGB(153, 207, 234), 1.5)

local buildPanel = Instance.new("Frame")
buildPanel.Name = "IslandBuildPanel"
buildPanel.AnchorPoint = Vector2.new(0.5, 0.5)
buildPanel.Position = UDim2.fromScale(0.5, 0.5)
buildPanel.Size = UDim2.new(0.9, 0, 0.76, 0)
buildPanel.BackgroundColor3 = Color3.fromRGB(43, 51, 64)
buildPanel.BorderSizePixel = 0
buildPanel.Visible = false
buildPanel.Parent = gui
addCorner(buildPanel, 18)
addStroke(buildPanel, Color3.fromRGB(135, 190, 220), 2)
local buildSize = Instance.new("UISizeConstraint")
buildSize.MinSize = Vector2.new(290, 340)
buildSize.MaxSize = Vector2.new(480, 570)
buildSize.Parent = buildPanel

local buildTitle = Instance.new("TextLabel")
buildTitle.BackgroundTransparency = 1
buildTitle.Position = UDim2.fromOffset(18, 12)
buildTitle.Size = UDim2.new(1, -76, 0, 30)
buildTitle.Font = Enum.Font.GothamBlack
buildTitle.Text = "СТРОИТЕЛЬСТВО ОСТРОВА"
buildTitle.TextColor3 = Color3.fromRGB(191, 226, 248)
buildTitle.TextSize = 16
buildTitle.TextXAlignment = Enum.TextXAlignment.Left
buildTitle.Parent = buildPanel

local buildClose = Instance.new("TextButton")
buildClose.AnchorPoint = Vector2.new(1, 0)
buildClose.Position = UDim2.new(1, -12, 0, 10)
buildClose.Size = UDim2.fromOffset(38, 34)
buildClose.BackgroundColor3 = Color3.fromRGB(83, 91, 108)
buildClose.Text = "✕"
buildClose.TextColor3 = Color3.new(1, 1, 1)
buildClose.TextSize = 18
buildClose.Font = Enum.Font.GothamBold
buildClose.Parent = buildPanel
addCorner(buildClose, 10)

local buildBalance = Instance.new("TextLabel")
buildBalance.BackgroundTransparency = 1
buildBalance.Position = UDim2.fromOffset(18, 48)
buildBalance.Size = UDim2.new(1, -36, 0, 24)
buildBalance.Font = Enum.Font.GothamMedium
buildBalance.TextColor3 = Color3.fromRGB(218, 225, 235)
buildBalance.TextSize = 13
buildBalance.TextXAlignment = Enum.TextXAlignment.Left
buildBalance.Parent = buildPanel

local buildList = Instance.new("ScrollingFrame")
buildList.Position = UDim2.fromOffset(12, 80)
buildList.Size = UDim2.new(1, -24, 1, -94)
buildList.BackgroundTransparency = 1
buildList.BorderSizePixel = 0
buildList.ScrollBarThickness = 6
buildList.AutomaticCanvasSize = Enum.AutomaticSize.Y
buildList.Parent = buildPanel
local buildLayout = Instance.new("UIListLayout")
buildLayout.Padding = UDim.new(0, 8)
buildLayout.SortOrder = Enum.SortOrder.LayoutOrder
buildLayout.Parent = buildList

local visitButton = Instance.new("TextButton")
visitButton.Name = "VisitIslandsButton"
visitButton.Position = UDim2.fromOffset(18, 538)
visitButton.Size = UDim2.fromOffset(250, 46)
visitButton.BackgroundColor3 = Color3.fromRGB(102, 130, 183)
visitButton.Text = "ПОСЕТИТЬ ОСТРОВЫ"
visitButton.TextColor3 = Color3.fromRGB(255, 255, 245)
visitButton.TextSize = 14
visitButton.Font = Enum.Font.GothamBlack
visitButton.Parent = gui
addCorner(visitButton, 12)
addStroke(visitButton, Color3.fromRGB(170, 196, 238), 1.5)

local visitPanel = Instance.new("Frame")
visitPanel.Name = "IslandVisitPanel"
visitPanel.AnchorPoint = Vector2.new(0.5, 0.5)
visitPanel.Position = UDim2.fromScale(0.5, 0.5)
visitPanel.Size = UDim2.new(0.9, 0, 0.66, 0)
visitPanel.BackgroundColor3 = Color3.fromRGB(43, 51, 64)
visitPanel.BorderSizePixel = 0
visitPanel.Visible = false
visitPanel.Parent = gui
addCorner(visitPanel, 18)
addStroke(visitPanel, Color3.fromRGB(150, 178, 225), 2)
local visitSize = Instance.new("UISizeConstraint")
visitSize.MinSize = Vector2.new(290, 280)
visitSize.MaxSize = Vector2.new(440, 480)
visitSize.Parent = visitPanel

local visitTitle = Instance.new("TextLabel")
visitTitle.BackgroundTransparency = 1
visitTitle.Position = UDim2.fromOffset(18, 12)
visitTitle.Size = UDim2.new(1, -76, 0, 30)
visitTitle.Font = Enum.Font.GothamBlack
visitTitle.Text = "ОСТРОВА ИГРОКОВ"
visitTitle.TextColor3 = Color3.fromRGB(201, 218, 255)
visitTitle.TextSize = 16
visitTitle.TextXAlignment = Enum.TextXAlignment.Left
visitTitle.Parent = visitPanel

local visitClose = Instance.new("TextButton")
visitClose.AnchorPoint = Vector2.new(1, 0)
visitClose.Position = UDim2.new(1, -12, 0, 10)
visitClose.Size = UDim2.fromOffset(38, 34)
visitClose.BackgroundColor3 = Color3.fromRGB(83, 91, 108)
visitClose.Text = "✕"
visitClose.TextColor3 = Color3.new(1, 1, 1)
visitClose.TextSize = 18
visitClose.Font = Enum.Font.GothamBold
visitClose.Parent = visitPanel
addCorner(visitClose, 10)

local visitStatus = Instance.new("TextLabel")
visitStatus.BackgroundTransparency = 1
visitStatus.Position = UDim2.fromOffset(18, 48)
visitStatus.Size = UDim2.new(1, -150, 0, 24)
visitStatus.Font = Enum.Font.GothamMedium
visitStatus.Text = "Выбери остров для посещения"
visitStatus.TextColor3 = Color3.fromRGB(218, 225, 235)
visitStatus.TextSize = 12
visitStatus.TextXAlignment = Enum.TextXAlignment.Left
visitStatus.Parent = visitPanel

local showFavoriteIslandsOnly = false
local visitFilterButton = Instance.new("TextButton")
visitFilterButton.Position = UDim2.new(1, -128, 0, 45)
visitFilterButton.Size = UDim2.fromOffset(110, 28)
visitFilterButton.BackgroundColor3 = Color3.fromRGB(89, 103, 136)
visitFilterButton.Text = "ВСЕ ОСТРОВА"
visitFilterButton.TextColor3 = Color3.new(1, 1, 1)
visitFilterButton.TextSize = 9
visitFilterButton.Font = Enum.Font.GothamBlack
visitFilterButton.Parent = visitPanel
addCorner(visitFilterButton, 8)

local visitList = Instance.new("ScrollingFrame")
visitList.Position = UDim2.fromOffset(12, 80)
visitList.Size = UDim2.new(1, -24, 1, -94)
visitList.BackgroundTransparency = 1
visitList.BorderSizePixel = 0
visitList.ScrollBarThickness = 6
visitList.AutomaticCanvasSize = Enum.AutomaticSize.Y
visitList.Parent = visitPanel
local visitLayout = Instance.new("UIListLayout")
visitLayout.Padding = UDim.new(0, 8)
visitLayout.SortOrder = Enum.SortOrder.LayoutOrder
visitLayout.Parent = visitList

local raidButton = Instance.new("TextButton")
raidButton.Name = "RaidBoardButton"
raidButton.Position = UDim2.fromOffset(18, 586)
raidButton.Size = UDim2.fromOffset(250, 44)
raidButton.BackgroundColor3 = Color3.fromRGB(159, 83, 76)
raidButton.Text = "РЕЙДЫ НА ГНЁЗДА"
raidButton.TextColor3 = Color3.fromRGB(255, 245, 235)
raidButton.TextSize = 13
raidButton.Font = Enum.Font.GothamBlack
raidButton.Parent = gui
addCorner(raidButton, 12)
addStroke(raidButton, Color3.fromRGB(235, 154, 128), 1.5)

local raidPanel = Instance.new("Frame")
raidPanel.Name = "RaidBoardPanel"
raidPanel.AnchorPoint = Vector2.new(0.5, 0.5)
raidPanel.Position = UDim2.fromScale(0.5, 0.5)
raidPanel.Size = UDim2.new(0.92, 0, 0.82, 0)
raidPanel.BackgroundColor3 = Color3.fromRGB(43, 39, 52)
raidPanel.BorderSizePixel = 0
raidPanel.Visible = false
raidPanel.Parent = gui
addCorner(raidPanel, 18)
addStroke(raidPanel, Color3.fromRGB(225, 145, 112), 2)
local raidSize = Instance.new("UISizeConstraint")
raidSize.MinSize = Vector2.new(280, 340)
raidSize.MaxSize = Vector2.new(500, 610)
raidSize.Parent = raidPanel

local raidTitle = Instance.new("TextLabel")
raidTitle.BackgroundTransparency = 1
raidTitle.Position = UDim2.fromOffset(16, 10)
raidTitle.Size = UDim2.new(1, -70, 0, 28)
raidTitle.Font = Enum.Font.GothamBlack
raidTitle.Text = "ДОСКА РЕЙДОВ"
raidTitle.TextColor3 = Color3.fromRGB(255, 211, 177)
raidTitle.TextSize = 17
raidTitle.TextXAlignment = Enum.TextXAlignment.Left
raidTitle.Parent = raidPanel

local raidClose = Instance.new("TextButton")
raidClose.AnchorPoint = Vector2.new(1, 0)
raidClose.Position = UDim2.new(1, -10, 0, 8)
raidClose.Size = UDim2.fromOffset(36, 34)
raidClose.BackgroundColor3 = Color3.fromRGB(83, 78, 91)
raidClose.Text = "✕"
raidClose.TextColor3 = Color3.new(1, 1, 1)
raidClose.TextSize = 18
raidClose.Font = Enum.Font.GothamBold
raidClose.Parent = raidPanel
addCorner(raidClose, 9)

local raidStatus = Instance.new("TextLabel")
raidStatus.Name = "RaidStatus"
raidStatus.BackgroundTransparency = 1
raidStatus.Position = UDim2.fromOffset(16, 44)
raidStatus.Size = UDim2.new(1, -32, 0, 43)
raidStatus.Font = Enum.Font.GothamMedium
raidStatus.Text = "Загрузка правил рейда..."
raidStatus.TextColor3 = Color3.fromRGB(225, 218, 215)
raidStatus.TextSize = 11
raidStatus.TextWrapped = true
raidStatus.TextXAlignment = Enum.TextXAlignment.Left
raidStatus.TextYAlignment = Enum.TextYAlignment.Top
raidStatus.Parent = raidPanel

local raidAttackToggle = Instance.new("TextButton")
raidAttackToggle.Position = UDim2.fromOffset(14, 91)
raidAttackToggle.Size = UDim2.new(0.5, -20, 0, 40)
raidAttackToggle.BackgroundColor3 = Color3.fromRGB(137, 83, 67)
raidAttackToggle.Text = "ГОТОВ К РЕЙДУ"
raidAttackToggle.TextColor3 = Color3.new(1, 1, 1)
raidAttackToggle.TextSize = 10
raidAttackToggle.Font = Enum.Font.GothamBlack
raidAttackToggle.Parent = raidPanel
addCorner(raidAttackToggle, 9)

local raidDefenseToggle = Instance.new("TextButton")
raidDefenseToggle.Position = UDim2.new(0.5, 6, 0, 91)
raidDefenseToggle.Size = UDim2.new(0.5, -20, 0, 40)
raidDefenseToggle.BackgroundColor3 = Color3.fromRGB(72, 119, 93)
raidDefenseToggle.Text = "ОТКРЫТЬ ГНЕЗДО"
raidDefenseToggle.TextColor3 = Color3.new(1, 1, 1)
raidDefenseToggle.TextSize = 10
raidDefenseToggle.Font = Enum.Font.GothamBlack
raidDefenseToggle.Parent = raidPanel
addCorner(raidDefenseToggle, 9)

local raidIncoming = Instance.new("Frame")
raidIncoming.Name = "IncomingRaidChallenge"
local raidTestAccess = Instance.new("TextButton")
raidTestAccess.Name = "RaidStudioAccessTest"
raidTestAccess.Position = UDim2.fromOffset(12, 139)
raidTestAccess.Size = UDim2.new(1, -24, 0, 28)
raidTestAccess.BackgroundColor3 = Color3.fromRGB(104, 90, 135)
raidTestAccess.Text = "ТЕСТ: ОТКРЫТЬ ДОСТУП К РЕЙДАМ"
raidTestAccess.TextColor3 = Color3.new(1, 1, 1)
raidTestAccess.TextSize = 10
raidTestAccess.Font = Enum.Font.GothamBlack
raidTestAccess.Visible = RunService:IsStudio()
raidTestAccess.Parent = raidPanel
addCorner(raidTestAccess, 8)

raidIncoming.Position = UDim2.fromOffset(12, 175)
raidIncoming.Size = UDim2.new(1, -24, 0, 82)
raidIncoming.BackgroundColor3 = Color3.fromRGB(77, 60, 66)
raidIncoming.BorderSizePixel = 0
raidIncoming.Visible = false
raidIncoming.Parent = raidPanel
addCorner(raidIncoming, 10)

local raidIncomingText = Instance.new("TextLabel")
raidIncomingText.BackgroundTransparency = 1
raidIncomingText.Position = UDim2.fromOffset(10, 7)
raidIncomingText.Size = UDim2.new(1, -20, 0, 28)
raidIncomingText.Font = Enum.Font.GothamBold
raidIncomingText.Text = "Входящий вызов"
raidIncomingText.TextColor3 = Color3.fromRGB(255, 228, 207)
raidIncomingText.TextSize = 11
raidIncomingText.TextWrapped = true
raidIncomingText.TextXAlignment = Enum.TextXAlignment.Left
raidIncomingText.Parent = raidIncoming

local raidAccept = Instance.new("TextButton")
raidAccept.Position = UDim2.new(0, 10, 1, -35)
raidAccept.Size = UDim2.new(0.5, -14, 0, 28)
raidAccept.BackgroundColor3 = Color3.fromRGB(73, 143, 100)
raidAccept.Text = "ПРИНЯТЬ"
raidAccept.TextColor3 = Color3.new(1, 1, 1)
raidAccept.TextSize = 10
raidAccept.Font = Enum.Font.GothamBlack
raidAccept.Parent = raidIncoming
addCorner(raidAccept, 8)

local raidDecline = Instance.new("TextButton")
raidDecline.Position = UDim2.new(0.5, 4, 1, -35)
raidDecline.Size = UDim2.new(0.5, -14, 0, 28)
raidDecline.BackgroundColor3 = Color3.fromRGB(145, 78, 80)
raidDecline.Text = "ОТКЛОНИТЬ"
raidDecline.TextColor3 = Color3.new(1, 1, 1)
raidDecline.TextSize = 10
raidDecline.Font = Enum.Font.GothamBlack
raidDecline.Parent = raidIncoming
addCorner(raidDecline, 8)

local raidListTitle = Instance.new("TextLabel")
raidListTitle.BackgroundTransparency = 1
raidListTitle.Position = UDim2.fromOffset(16, 265)
raidListTitle.Size = UDim2.new(1, -32, 0, 22)
raidListTitle.Font = Enum.Font.GothamBlack
raidListTitle.Text = "ОТКРЫТЫЕ ДЛЯ РЕЙДА ГНЁЗДА"
raidListTitle.TextColor3 = Color3.fromRGB(255, 211, 177)
raidListTitle.TextSize = 11
raidListTitle.TextXAlignment = Enum.TextXAlignment.Left
raidListTitle.Parent = raidPanel

local raidList = Instance.new("ScrollingFrame")
raidList.Name = "RaidTargetList"
raidList.Position = UDim2.fromOffset(12, 291)
raidList.Size = UDim2.new(1, -24, 1, -303)
raidList.BackgroundTransparency = 1
raidList.BorderSizePixel = 0
raidList.ScrollBarThickness = 6
raidList.AutomaticCanvasSize = Enum.AutomaticSize.Y
raidList.Parent = raidPanel
local raidLayout = Instance.new("UIListLayout")
raidLayout.Padding = UDim.new(0, 7)
raidLayout.SortOrder = Enum.SortOrder.LayoutOrder
raidLayout.Parent = raidList

-- Compact live raid controls stay visible while the players are inside the arena.
local raidArenaHud = Instance.new("Frame")
raidArenaHud.Name = "RaidArenaHUD"
raidArenaHud.AnchorPoint = Vector2.new(1, 0)
raidArenaHud.Position = UDim2.new(1, -16, 0, 16)
raidArenaHud.Size = UDim2.new(0.9, 0, 0, 286)
raidArenaHud.BackgroundColor3 = Color3.fromRGB(35, 42, 52)
raidArenaHud.BorderSizePixel = 0
raidArenaHud.Visible = false
raidArenaHud.ZIndex = 60
raidArenaHud.Parent = gui
addCorner(raidArenaHud, 14)
addStroke(raidArenaHud, Color3.fromRGB(235, 158, 102), 2)
local raidArenaSize = Instance.new("UISizeConstraint")
raidArenaSize.MinSize = Vector2.new(280, 286)
raidArenaSize.MaxSize = Vector2.new(420, 286)
raidArenaSize.Parent = raidArenaHud

local raidArenaRole = Instance.new("TextLabel")
raidArenaRole.Name = "Role"
raidArenaRole.BackgroundTransparency = 1
raidArenaRole.Position = UDim2.fromOffset(12, 8)
raidArenaRole.Size = UDim2.new(1, -24, 0, 24)
raidArenaRole.Font = Enum.Font.GothamBlack
raidArenaRole.Text = "РЕЙД"
raidArenaRole.TextColor3 = Color3.fromRGB(255, 211, 177)
raidArenaRole.TextSize = 16
raidArenaRole.TextXAlignment = Enum.TextXAlignment.Left
raidArenaRole.ZIndex = 61
raidArenaRole.Parent = raidArenaHud

local raidArenaObjective = Instance.new("TextLabel")
raidArenaObjective.Name = "Objective"
raidArenaObjective.BackgroundTransparency = 1
raidArenaObjective.Position = UDim2.fromOffset(12, 34)
raidArenaObjective.Size = UDim2.new(1, -24, 0, 22)
raidArenaObjective.Font = Enum.Font.GothamBold
raidArenaObjective.Text = "ЯДРО ГНЕЗДА · 100 / 100"
raidArenaObjective.TextColor3 = Color3.fromRGB(237, 235, 224)
raidArenaObjective.TextSize = 13
raidArenaObjective.TextXAlignment = Enum.TextXAlignment.Left
raidArenaObjective.ZIndex = 61
raidArenaObjective.Parent = raidArenaHud

local raidArenaCombatStatus = Instance.new("TextLabel")
raidArenaCombatStatus.Name = "CombatStatus"
raidArenaCombatStatus.BackgroundTransparency = 1
raidArenaCombatStatus.Position = UDim2.fromOffset(12, 57)
raidArenaCombatStatus.Size = UDim2.new(1, -24, 0, 18)
raidArenaCombatStatus.Font = Enum.Font.GothamBold
raidArenaCombatStatus.Text = "ТЫ 100 / 100  ·  СОПЕРНИК 100 / 100"
raidArenaCombatStatus.TextColor3 = Color3.fromRGB(205, 222, 235)
raidArenaCombatStatus.TextSize = 10
raidArenaCombatStatus.TextXAlignment = Enum.TextXAlignment.Left
raidArenaCombatStatus.ZIndex = 61
raidArenaCombatStatus.Parent = raidArenaHud

local raidArenaDefenseStatus = Instance.new("TextLabel")
raidArenaDefenseStatus.Name = "DefenseStatus"
raidArenaDefenseStatus.BackgroundTransparency = 1
raidArenaDefenseStatus.Position = UDim2.fromOffset(12, 76)
raidArenaDefenseStatus.Size = UDim2.new(1, -24, 0, 16)
raidArenaDefenseStatus.Font = Enum.Font.GothamBold
raidArenaDefenseStatus.Text = "ОБОРОНА ГНЕЗДА · НЕТ СООРУЖЕНИЙ"
raidArenaDefenseStatus.TextColor3 = Color3.fromRGB(189, 215, 196)
raidArenaDefenseStatus.TextSize = 10
raidArenaDefenseStatus.TextXAlignment = Enum.TextXAlignment.Left
raidArenaDefenseStatus.ZIndex = 61
raidArenaDefenseStatus.Parent = raidArenaHud

local raidArenaPetStatus = Instance.new("TextLabel")
raidArenaPetStatus.Name = "PetAbilityStatus"
raidArenaPetStatus.BackgroundTransparency = 1
raidArenaPetStatus.Position = UDim2.fromOffset(12, 94)
raidArenaPetStatus.Size = UDim2.new(1, -24, 0, 16)
raidArenaPetStatus.Font = Enum.Font.GothamBold
raidArenaPetStatus.Text = "БОЕВОЙ ПИТОМЕЦ · НЕ ВЫБРАН"
raidArenaPetStatus.TextColor3 = Color3.fromRGB(194, 216, 225)
raidArenaPetStatus.TextSize = 9
raidArenaPetStatus.TextXAlignment = Enum.TextXAlignment.Left
raidArenaPetStatus.TextTruncate = Enum.TextTruncate.AtEnd
raidArenaPetStatus.ZIndex = 61
raidArenaPetStatus.Parent = raidArenaHud

local raidArenaSynergyStatus = Instance.new("TextLabel")
raidArenaSynergyStatus.Name = "TeamSynergyStatus"
raidArenaSynergyStatus.BackgroundTransparency = 1
raidArenaSynergyStatus.Position = UDim2.fromOffset(12, 111)
raidArenaSynergyStatus.Size = UDim2.new(1, -24, 0, 15)
raidArenaSynergyStatus.Font = Enum.Font.GothamBold
raidArenaSynergyStatus.Text = "СИНЕРГИЯ · НЕТ · нужны 2 разные роли"
raidArenaSynergyStatus.TextColor3 = Color3.fromRGB(185, 190, 198)
raidArenaSynergyStatus.TextSize = 9
raidArenaSynergyStatus.TextXAlignment = Enum.TextXAlignment.Left
raidArenaSynergyStatus.TextTruncate = Enum.TextTruncate.AtEnd
raidArenaSynergyStatus.ZIndex = 61
raidArenaSynergyStatus.Parent = raidArenaHud

local raidArenaStrike = Instance.new("TextButton")
raidArenaStrike.Name = "StrikeOpponent"
raidArenaStrike.Position = UDim2.fromOffset(10, 132)
raidArenaStrike.Size = UDim2.new(0.5, -15, 0, 36)
raidArenaStrike.BackgroundColor3 = Color3.fromRGB(173, 89, 72)
raidArenaStrike.Text = "УДАР СОПЕРНИКА"
raidArenaStrike.TextColor3 = Color3.new(1, 1, 1)
raidArenaStrike.TextSize = 10
raidArenaStrike.Font = Enum.Font.GothamBlack
raidArenaStrike.ZIndex = 61
raidArenaStrike.Parent = raidArenaHud
addCorner(raidArenaStrike, 9)

local raidArenaGuard = Instance.new("TextButton")
raidArenaGuard.Name = "RaiseGuard"
raidArenaGuard.Position = UDim2.new(0.5, 5, 0, 132)
raidArenaGuard.Size = UDim2.new(0.5, -15, 0, 36)
raidArenaGuard.BackgroundColor3 = Color3.fromRGB(69, 126, 157)
raidArenaGuard.Text = "ПАРИРОВАТЬ"
raidArenaGuard.TextColor3 = Color3.new(1, 1, 1)
raidArenaGuard.TextSize = 10
raidArenaGuard.Font = Enum.Font.GothamBlack
raidArenaGuard.ZIndex = 61
raidArenaGuard.Parent = raidArenaHud
addCorner(raidArenaGuard, 9)

local raidArenaAttack = Instance.new("TextButton")
raidArenaAttack.Name = "AttackCore"
raidArenaAttack.Position = UDim2.fromOffset(10, 174)
raidArenaAttack.Size = UDim2.new(0.5, -15, 0, 34)
raidArenaAttack.BackgroundColor3 = Color3.fromRGB(177, 83, 66)
raidArenaAttack.Text = "УДАРИТЬ ЯДРО"
raidArenaAttack.TextColor3 = Color3.new(1, 1, 1)
raidArenaAttack.TextSize = 13
raidArenaAttack.Font = Enum.Font.GothamBlack
raidArenaAttack.ZIndex = 61
raidArenaAttack.Parent = raidArenaHud
addCorner(raidArenaAttack, 9)

local raidArenaRepair = Instance.new("TextButton")
raidArenaRepair.Name = "ReinforceCore"
raidArenaRepair.Position = UDim2.fromOffset(10, 174)
raidArenaRepair.Size = UDim2.new(0.5, -15, 0, 34)
raidArenaRepair.BackgroundColor3 = Color3.fromRGB(66, 139, 108)
raidArenaRepair.Text = "УКРЕПИТЬ ЯДРО"
raidArenaRepair.TextColor3 = Color3.new(1, 1, 1)
raidArenaRepair.TextSize = 13
raidArenaRepair.Font = Enum.Font.GothamBlack
raidArenaRepair.ZIndex = 61
raidArenaRepair.Visible = false
raidArenaRepair.Parent = raidArenaHud
addCorner(raidArenaRepair, 9)

local raidArenaDefenseAttack = Instance.new("TextButton")
raidArenaDefenseAttack.Name = "AttackDefense"
raidArenaDefenseAttack.Position = UDim2.new(0.5, 5, 0, 174)
raidArenaDefenseAttack.Size = UDim2.new(0.5, -15, 0, 34)
raidArenaDefenseAttack.BackgroundColor3 = Color3.fromRGB(130, 103, 68)
raidArenaDefenseAttack.Text = "АТАКОВАТЬ ОБОРОНУ"
raidArenaDefenseAttack.TextColor3 = Color3.new(1, 1, 1)
raidArenaDefenseAttack.TextSize = 9
raidArenaDefenseAttack.Font = Enum.Font.GothamBlack
raidArenaDefenseAttack.ZIndex = 61
raidArenaDefenseAttack.Visible = false
raidArenaDefenseAttack.Parent = raidArenaHud
addCorner(raidArenaDefenseAttack, 9)

local raidArenaDefenseRepair = Instance.new("TextButton")
raidArenaDefenseRepair.Name = "RepairDefense"
raidArenaDefenseRepair.Position = UDim2.new(0.5, 5, 0, 174)
raidArenaDefenseRepair.Size = UDim2.new(0.5, -15, 0, 34)
raidArenaDefenseRepair.BackgroundColor3 = Color3.fromRGB(77, 135, 104)
raidArenaDefenseRepair.Text = "ПОЧИНИТЬ ОБОРОНУ"
raidArenaDefenseRepair.TextColor3 = Color3.new(1, 1, 1)
raidArenaDefenseRepair.TextSize = 9
raidArenaDefenseRepair.Font = Enum.Font.GothamBlack
raidArenaDefenseRepair.ZIndex = 61
raidArenaDefenseRepair.Visible = false
raidArenaDefenseRepair.Parent = raidArenaHud
addCorner(raidArenaDefenseRepair, 9)

local raidArenaPetAbility = Instance.new("TextButton")
raidArenaPetAbility.Name = "UsePetAbility"
raidArenaPetAbility.Position = UDim2.fromOffset(10, 214)
raidArenaPetAbility.Size = UDim2.new(1, -20, 0, 34)
raidArenaPetAbility.BackgroundColor3 = Color3.fromRGB(88, 126, 111)
raidArenaPetAbility.Text = "БОЕВАЯ СПОСОБНОСТЬ ПИТОМЦА"
raidArenaPetAbility.TextColor3 = Color3.new(1, 1, 1)
raidArenaPetAbility.TextSize = 10
raidArenaPetAbility.Font = Enum.Font.GothamBlack
raidArenaPetAbility.ZIndex = 61
raidArenaPetAbility.Visible = false
raidArenaPetAbility.Parent = raidArenaHud
addCorner(raidArenaPetAbility, 9)

local raidArenaExit = Instance.new("TextButton")
raidArenaExit.Name = "Forfeit"
raidArenaExit.Position = UDim2.fromOffset(10, 254)
raidArenaExit.Size = UDim2.new(1, -20, 0, 24)
raidArenaExit.BackgroundColor3 = Color3.fromRGB(78, 78, 88)
raidArenaExit.Text = "ЗАВЕРШИТЬ РЕЙД БЕЗ НАГРАДЫ"
raidArenaExit.TextColor3 = Color3.fromRGB(238, 230, 225)
raidArenaExit.TextSize = 10
raidArenaExit.Font = Enum.Font.GothamBold
raidArenaExit.ZIndex = 61
raidArenaExit.Parent = raidArenaHud
addCorner(raidArenaExit, 8)

local contestButton = Instance.new("TextButton")
contestButton.Name = "IslandContestButton"
contestButton.Position = UDim2.fromOffset(18, 592)
contestButton.Size = UDim2.fromOffset(250, 44)
contestButton.BackgroundColor3 = Color3.fromRGB(166, 119, 66)
contestButton.Text = "КОНКУРС ОСТРОВОВ"
contestButton.TextColor3 = Color3.fromRGB(255, 245, 220)
contestButton.TextSize = 13
contestButton.Font = Enum.Font.GothamBlack
contestButton.Parent = gui
addCorner(contestButton, 12)
addStroke(contestButton, Color3.fromRGB(231, 190, 111), 1.5)

local hallButton = Instance.new("TextButton")
hallButton.Name = "IslandHallOfFameButton"
hallButton.Position = UDim2.fromOffset(18, 642)
hallButton.Size = UDim2.fromOffset(250, 42)
hallButton.BackgroundColor3 = Color3.fromRGB(90, 101, 145)
hallButton.Text = "ЗАЛ СЛАВЫ"
hallButton.TextColor3 = Color3.fromRGB(255, 245, 220)
hallButton.TextSize = 13
hallButton.Font = Enum.Font.GothamBlack
hallButton.Parent = gui
addCorner(hallButton, 12)
addStroke(hallButton, Color3.fromRGB(171, 184, 230), 1.5)

local materialsPanel
local artifactsPanel
local gearPanel
local materialsButton = Instance.new("TextButton")
materialsButton.Name = "MaterialsInventoryButton"
materialsButton.Position = UDim2.fromOffset(18, 644)
materialsButton.Size = UDim2.fromOffset(250, 42)
materialsButton.BackgroundColor3 = Color3.fromRGB(91, 112, 145)
materialsButton.Text = "МОИ МАТЕРИАЛЫ"
materialsButton.TextColor3 = Color3.fromRGB(255, 255, 245)
materialsButton.TextSize = 13
materialsButton.Font = Enum.Font.GothamBlack
materialsButton.Parent = gui
addCorner(materialsButton, 12)
addStroke(materialsButton, Color3.fromRGB(176, 202, 239), 1.5)

local artifactsButton = Instance.new("TextButton")
artifactsButton.Name = "ArtifactsButton"
artifactsButton.Size = UDim2.fromOffset(250, 42)
artifactsButton.BackgroundColor3 = Color3.fromRGB(113, 87, 145)
artifactsButton.Text = "АРТЕФАКТЫ"
artifactsButton.TextColor3 = Color3.fromRGB(255, 255, 245)
artifactsButton.TextSize = 13
artifactsButton.Font = Enum.Font.GothamBlack
artifactsButton.Parent = gui
addCorner(artifactsButton, 12)
addStroke(artifactsButton, Color3.fromRGB(210, 180, 255), 1.5)

local gearButton = Instance.new("TextButton")
gearButton.Name = "GearEquipmentButton"
gearButton.Size = UDim2.fromOffset(250, 42)
gearButton.BackgroundColor3 = Color3.fromRGB(91, 104, 151)
gearButton.Text = "СНАРЯЖЕНИЕ"
gearButton.TextColor3 = Color3.fromRGB(255, 255, 245)
gearButton.TextSize = 13
gearButton.Font = Enum.Font.GothamBlack
gearButton.Parent = gui
addCorner(gearButton, 12)
addStroke(gearButton, Color3.fromRGB(177, 190, 255), 1.5)

local profileButton = Instance.new("TextButton")
profileButton.Name = "MyPublicProfileButton"
profileButton.Position = UDim2.fromOffset(18, 692)
profileButton.Size = UDim2.fromOffset(250, 42)
profileButton.BackgroundColor3 = Color3.fromRGB(91, 132, 119)
profileButton.Text = "МОЙ ПРОФИЛЬ"
profileButton.TextColor3 = Color3.fromRGB(255, 255, 245)
profileButton.TextSize = 13
profileButton.Font = Enum.Font.GothamBlack
profileButton.Parent = gui
addCorner(profileButton, 12)
addStroke(profileButton, Color3.fromRGB(160, 220, 192), 1.5)

-- Compact responsive navigation: keep every feature reachable on desktop and mobile.
-- Previously the last buttons were fixed at Y=692 and disappeared off small screens.
local menuButtons = {
    inventoryButton, shopButton, collectionButton, nestButton, displayButton,
    decorButton, buildButton, visitButton, raidButton, contestButton, hallButton, materialsButton, artifactsButton, gearButton, bondJournalButton, profileButton,
}
local navToggle = Instance.new("TextButton")
navToggle.Name = "MenuToggle"
navToggle.Position = UDim2.fromOffset(12, 162)
navToggle.Size = UDim2.fromOffset(184, 44)
navToggle.BackgroundColor3 = Color3.fromRGB(35, 61, 66)
navToggle.TextColor3 = Color3.fromRGB(255, 236, 183)
navToggle.TextSize = 14
navToggle.Font = Enum.Font.GothamBlack
navToggle.Text = "МЕНЮ"
navToggle.Parent = gui
addCorner(navToggle, 12)

local navScroll = Instance.new("ScrollingFrame")
navScroll.Name = "FeatureMenu"
navScroll.Position = UDim2.fromOffset(12, 212)
navScroll.Size = UDim2.fromOffset(250, 350)
navScroll.BackgroundColor3 = Color3.fromRGB(28, 45, 55)
navScroll.BackgroundTransparency = 0.12
navScroll.BorderSizePixel = 0
navScroll.ScrollBarThickness = 4
navScroll.ScrollingDirection = Enum.ScrollingDirection.Y
navScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
navScroll.Visible = false
navScroll.Parent = gui
addCorner(navScroll, 16)
addStroke(navScroll, Color3.fromRGB(112, 169, 151), 1.5)
local navGradient = Instance.new("UIGradient")
navGradient.Color = ColorSequence.new(
    Color3.fromRGB(39, 59, 67),
    Color3.fromRGB(25, 39, 50)
)
navGradient.Rotation = 90
navGradient.Parent = navScroll
local navPadding = Instance.new("UIPadding")
navPadding.PaddingTop = UDim.new(0, 8)
navPadding.PaddingBottom = UDim.new(0, 8)
navPadding.PaddingLeft = UDim.new(0, 8)
navPadding.PaddingRight = UDim.new(0, 8)
navPadding.Parent = navScroll
local navLayout = Instance.new("UIListLayout")
navLayout.SortOrder = Enum.SortOrder.LayoutOrder
navLayout.Padding = UDim.new(0, 6)
navLayout.Parent = navScroll

local navHeader = Instance.new("Frame")
navHeader.Name = "NavigationHeader"
navHeader.LayoutOrder = 0
navHeader.Size = UDim2.new(1, -2, 0, 52)
navHeader.BackgroundColor3 = Color3.fromRGB(52, 78, 78)
navHeader.BorderSizePixel = 0
navHeader.Parent = navScroll
addCorner(navHeader, 11)
local navHeaderGradient = Instance.new("UIGradient")
navHeaderGradient.Color = ColorSequence.new(
    Color3.fromRGB(67, 105, 93),
    Color3.fromRGB(43, 70, 76)
)
navHeaderGradient.Rotation = 0
navHeaderGradient.Parent = navHeader

local navHeaderTitle = Instance.new("TextLabel")
navHeaderTitle.BackgroundTransparency = 1
navHeaderTitle.Position = UDim2.fromOffset(12, 7)
navHeaderTitle.Size = UDim2.new(1, -24, 0, 19)
navHeaderTitle.Font = Enum.Font.GothamBlack
navHeaderTitle.Text = "ЦЕНТР ОСТРОВА"
navHeaderTitle.TextColor3 = Color3.fromRGB(255, 235, 184)
navHeaderTitle.TextSize = 13
navHeaderTitle.TextXAlignment = Enum.TextXAlignment.Left
navHeaderTitle.Parent = navHeader

local navHeaderSubtitle = Instance.new("TextLabel")
navHeaderSubtitle.BackgroundTransparency = 1
navHeaderSubtitle.Position = UDim2.fromOffset(12, 28)
navHeaderSubtitle.Size = UDim2.new(1, -24, 0, 15)
navHeaderSubtitle.Font = Enum.Font.GothamMedium
navHeaderSubtitle.Text = "УПРАВЛЕНИЕ · ПРИКЛЮЧЕНИЯ · КОЛЛЕКЦИЯ"
navHeaderSubtitle.TextColor3 = Color3.fromRGB(205, 224, 211)
navHeaderSubtitle.TextSize = 8
navHeaderSubtitle.TextXAlignment = Enum.TextXAlignment.Left
navHeaderSubtitle.TextTruncate = Enum.TextTruncate.AtEnd
navHeaderSubtitle.Parent = navHeader

local setNavigationOpen

local menuIconStyles = {
    { Color = Color3.fromRGB(90, 166, 132), Kind = "paw" },
    { Color = Color3.fromRGB(205, 151, 74), Kind = "egg" },
    { Color = Color3.fromRGB(115, 137, 196), Kind = "book" },
    { Color = Color3.fromRGB(116, 164, 113), Kind = "nest" },
    { Color = Color3.fromRGB(173, 133, 92), Kind = "star" },
    { Color = Color3.fromRGB(153, 119, 173), Kind = "flower" },
    { Color = Color3.fromRGB(115, 142, 164), Kind = "hammer" },
    { Color = Color3.fromRGB(95, 154, 168), Kind = "arrow" },
    { Color = Color3.fromRGB(187, 104, 88), Kind = "swords" },
    { Color = Color3.fromRGB(166, 127, 76), Kind = "trophy" },
    { Color = Color3.fromRGB(112, 129, 180), Kind = "podium" },
    { Color = Color3.fromRGB(91, 139, 173), Kind = "gem" },
    { Color = Color3.fromRGB(145, 111, 185), Kind = "crystal" },
    { Color = Color3.fromRGB(125, 139, 192), Kind = "armor" },
    { Color = Color3.fromRGB(116, 164, 113), Kind = "heart" },
    { Color = Color3.fromRGB(90, 151, 130), Kind = "profile" },
}

local function addIconShape(parent, name, x, y, width, height, rotation, color, roundness)
    local shape = Instance.new("Frame")
    shape.Name = name
    shape.AnchorPoint = Vector2.new(0.5, 0.5)
    shape.Position = UDim2.fromOffset(x, y)
    shape.Size = UDim2.fromOffset(width, height)
    shape.Rotation = rotation or 0
    shape.BackgroundColor3 = color or Color3.fromRGB(255, 255, 255)
    shape.BorderSizePixel = 0
    shape.ZIndex = parent.ZIndex + 1
    shape.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(1, 0)
    corner.Parent = shape
    return shape
end

local function drawMenuIcon(parent, kind)
    local white = Color3.fromRGB(255, 255, 246)
    if kind == "paw" then
        addIconShape(parent, "PawPad", 14, 17, 13, 10, -8, white)
        for _, point in ipairs({ {7, 10}, {12, 6}, {18, 6}, {22, 10} }) do
            addIconShape(parent, "PawToe", point[1], point[2], 5, 5, 0, white)
        end
    elseif kind == "egg" then
        addIconShape(parent, "EggBody", 14, 14, 12, 18, -12, white)
        addIconShape(parent, "EggHighlight", 11, 11, 3, 5, -12, Color3.fromRGB(205, 151, 74))
    elseif kind == "book" then
        addIconShape(parent, "BookLeft", 9, 14, 9, 16, -5, white, 3)
        addIconShape(parent, "BookRight", 19, 14, 9, 16, 5, white, 3)
        addIconShape(parent, "BookSpine", 14, 14, 2, 17, 0, Color3.fromRGB(115, 137, 196))
    elseif kind == "heart" then
        local heart = Instance.new("TextLabel")
        heart.Name = "FriendshipHeart"
        heart.BackgroundTransparency = 1
        heart.Position = UDim2.fromOffset(1, 0)
        heart.Size = UDim2.fromOffset(26, 27)
        heart.Font = Enum.Font.GothamBlack
        heart.Text = "♥"
        heart.TextColor3 = white
        heart.TextSize = 22
        heart.ZIndex = parent.ZIndex + 1
        heart.Parent = parent
    elseif kind == "nest" then
        addIconShape(parent, "NestRimTop", 14, 13, 19, 3, -12, white)
        addIconShape(parent, "NestRimMid", 14, 17, 21, 3, 0, white)
        addIconShape(parent, "NestRimBottom", 14, 21, 17, 3, 12, white)
        addIconShape(parent, "NestEgg", 14, 8, 7, 8, 0, Color3.fromRGB(255, 226, 156))
    elseif kind == "star" then
        addIconShape(parent, "DisplayStar", 14, 14, 13, 13, 45, white)
        addIconShape(parent, "DisplayStarCore", 14, 14, 5, 5, 45, Color3.fromRGB(173, 133, 92))
    elseif kind == "flower" then
        for _, point in ipairs({ {14, 7}, {21, 14}, {14, 21}, {7, 14} }) do
            addIconShape(parent, "FlowerPetal", point[1], point[2], 7, 7, 0, white)
        end
        addIconShape(parent, "FlowerCenter", 14, 14, 6, 6, 0, Color3.fromRGB(255, 214, 130))
    elseif kind == "hammer" then
        addIconShape(parent, "HammerHead", 11, 9, 14, 5, -35, white)
        addIconShape(parent, "HammerHandle", 16, 18, 4, 16, -35, white)
    elseif kind == "arrow" then
        addIconShape(parent, "VisitArrowShaft", 12, 16, 17, 3, -45, white)
        addIconShape(parent, "VisitArrowHeadA", 20, 8, 8, 3, 0, white)
        addIconShape(parent, "VisitArrowHeadB", 20, 8, 8, 3, 90, white)
    elseif kind == "swords" then
        addIconShape(parent, "RaidSwordA", 11, 14, 3, 19, -42, white)
        addIconShape(parent, "RaidSwordB", 17, 14, 3, 19, 42, white)
        addIconShape(parent, "RaidGuardA", 7, 20, 9, 3, -42, Color3.fromRGB(255, 211, 145))
        addIconShape(parent, "RaidGuardB", 21, 20, 9, 3, 42, Color3.fromRGB(255, 211, 145))
    elseif kind == "trophy" then
        addIconShape(parent, "TrophyCup", 14, 11, 12, 10, 0, white, 3)
        addIconShape(parent, "TrophyHandleA", 6, 10, 5, 8, 0, white)
        addIconShape(parent, "TrophyHandleB", 22, 10, 5, 8, 0, white)
        addIconShape(parent, "TrophyStem", 14, 20, 3, 6, 0, white)
        addIconShape(parent, "TrophyBase", 14, 25, 12, 3, 0, white)
    elseif kind == "podium" then
        addIconShape(parent, "PodiumFirst", 7, 18, 6, 10, 0, white, 2)
        addIconShape(parent, "PodiumSecond", 14, 14, 6, 18, 0, white, 2)
        addIconShape(parent, "PodiumThird", 21, 20, 6, 6, 0, white, 2)
    elseif kind == "gem" then
        addIconShape(parent, "MaterialGemA", 8, 14, 8, 8, 45, white)
        addIconShape(parent, "MaterialGemB", 15, 10, 8, 8, 45, white)
        addIconShape(parent, "MaterialGemC", 20, 18, 7, 7, 45, white)
    elseif kind == "crystal" then
        addIconShape(parent, "ArtifactCrystal", 14, 14, 11, 17, 45, white)
        addIconShape(parent, "ArtifactCrystalCore", 14, 14, 3, 13, 0, Color3.fromRGB(145, 111, 185))
    elseif kind == "armor" then
        addIconShape(parent, "ArmorChest", 14, 17, 15, 17, 0, white, 3)
        addIconShape(parent, "ArmorShoulderA", 5, 11, 8, 7, -24, white, 3)
        addIconShape(parent, "ArmorShoulderB", 23, 11, 8, 7, 24, white, 3)
        addIconShape(parent, "ArmorCore", 14, 17, 5, 7, 0, Color3.fromRGB(125, 139, 192), 2)
    elseif kind == "profile" then
        addIconShape(parent, "ProfileHead", 14, 9, 8, 8, 0, white)
        addIconShape(parent, "ProfileBody", 14, 21, 17, 10, 0, white)
    end
end

local sectionLabels = {
    { Text = "МОЙ ОСТРОВ", Order = 1 },
    { Text = "ПРИКЛЮЧЕНИЯ", Order = 55 },
    { Text = "КОЛЛЕКЦИЯ И ПРОФИЛЬ", Order = 120 },
    { Text = "ПЕРСОНАЖ", Order = 135 },
}
for _, section in ipairs(sectionLabels) do
    local label = Instance.new("TextLabel")
    label.Name = "MenuSection_" .. tostring(section.Order)
    label.LayoutOrder = section.Order
    label.Size = UDim2.new(1, -2, 0, 17)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBlack
    label.Text = section.Text
    label.TextColor3 = Color3.fromRGB(169, 194, 185)
    label.TextSize = 9
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Parent = navScroll
end

for index, button in ipairs(menuButtons) do
    button.Parent = navScroll
    button.LayoutOrder = index <= 5 and (index * 10) or (index <= 11 and (index * 10 + 5) or (index * 10 + 5))
    button.Position = UDim2.new()
    button.Size = UDim2.new(1, -2, 0, 42)
    button.TextXAlignment = Enum.TextXAlignment.Left
    button.TextTruncate = Enum.TextTruncate.AtEnd
    button.TextSize = 12
    button.Font = Enum.Font.GothamBold
    button.BackgroundColor3 = Color3.fromRGB(42, 59, 67)
    button.BackgroundTransparency = 0.04
    button.AutoButtonColor = false

    local buttonGradient = Instance.new("UIGradient")
    buttonGradient.Color = ColorSequence.new(
        Color3.fromRGB(55, 75, 82),
        Color3.fromRGB(36, 52, 61)
    )
    buttonGradient.Rotation = 90
    buttonGradient.Parent = button

    local buttonStroke = button:FindFirstChildOfClass("UIStroke")
    local iconStyle = menuIconStyles[index]
    if buttonStroke and iconStyle then
        buttonStroke.Color = iconStyle.Color
        buttonStroke.Thickness = 1
        buttonStroke.Transparency = 0.48
    end

    local padding = Instance.new("UIPadding")
    padding.PaddingLeft = UDim.new(0, 44)
    padding.PaddingRight = UDim.new(0, 8)
    padding.Parent = button

    if iconStyle then
        local iconBadge = Instance.new("Frame")
        iconBadge.Name = "MenuIconBadge"
        iconBadge.Position = UDim2.new(0, 7, 0.5, -14)
        iconBadge.Size = UDim2.fromOffset(28, 28)
        iconBadge.BackgroundColor3 = iconStyle.Color
        iconBadge.BackgroundTransparency = 0.08
        iconBadge.BorderSizePixel = 0
        iconBadge.ZIndex = button.ZIndex + 1
        iconBadge.Parent = button
        addCorner(iconBadge, 9)
        drawMenuIcon(iconBadge, iconStyle.Kind)
    end

    button.MouseEnter:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(67, 91, 91),
        }):Play()
    end)
    button.MouseLeave:Connect(function()
        TweenService:Create(button, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(42, 59, 67),
        }):Play()
    end)

    -- Close the menu after choosing any feature; existing Activated handlers still run.
    button.Activated:Connect(function()
        setNavigationOpen(false)
    end)
end

local navTogglePadding = Instance.new("UIPadding")
navTogglePadding.PaddingLeft = UDim.new(0, 48)
navTogglePadding.Parent = navToggle
navToggle.TextXAlignment = Enum.TextXAlignment.Left
navToggle.BackgroundColor3 = Color3.fromRGB(38, 68, 69)
navToggle.AutoButtonColor = false
addStroke(navToggle, Color3.fromRGB(127, 194, 159), 1.5)

local menuGlyph = Instance.new("Frame")
menuGlyph.Name = "MenuGlyph"
menuGlyph.BackgroundTransparency = 1
menuGlyph.Position = UDim2.fromOffset(13, 10)
menuGlyph.Size = UDim2.fromOffset(24, 22)
menuGlyph.ZIndex = navToggle.ZIndex + 1
menuGlyph.Parent = navToggle
for i = 1, 3 do
    local bar = Instance.new("Frame")
    bar.Name = "MenuGlyphBar" .. i
    bar.Position = UDim2.fromOffset(2, 3 + (i - 1) * 7)
    bar.Size = UDim2.fromOffset(i == 2 and 15 or 20, 3)
    bar.BackgroundColor3 = Color3.fromRGB(255, 235, 184)
    bar.BorderSizePixel = 0
    bar.ZIndex = menuGlyph.ZIndex + 1
    bar.Parent = menuGlyph
    addCorner(bar, 2)
end

setNavigationOpen = function(open)
    navScroll.Visible = open
    navToggle.Text = open and "ЗАКРЫТЬ" or "МЕНЮ"
    local bars = {
        menuGlyph:FindFirstChild("MenuGlyphBar1"),
        menuGlyph:FindFirstChild("MenuGlyphBar2"),
        menuGlyph:FindFirstChild("MenuGlyphBar3"),
    }
    if open then
        if bars[1] then bars[1].Rotation = 45; bars[1].Position = UDim2.fromOffset(4, 9); bars[1].Size = UDim2.fromOffset(18, 3) end
        if bars[2] then bars[2].Visible = false end
        if bars[3] then bars[3].Rotation = -45; bars[3].Position = UDim2.fromOffset(4, 9); bars[3].Size = UDim2.fromOffset(18, 3) end
        TweenService:Create(navToggle, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(66, 91, 78),
        }):Play()
    else
        if bars[1] then bars[1].Rotation = 0; bars[1].Position = UDim2.fromOffset(2, 3); bars[1].Size = UDim2.fromOffset(20, 3) end
        if bars[2] then bars[2].Visible = true end
        if bars[3] then bars[3].Rotation = 0; bars[3].Position = UDim2.fromOffset(2, 17); bars[3].Size = UDim2.fromOffset(20, 3) end
        TweenService:Create(navToggle, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            BackgroundColor3 = Color3.fromRGB(38, 68, 69),
        }):Play()
    end
end

navToggle.Activated:Connect(function()
    setNavigationOpen(not navScroll.Visible)
end)

local function resizeNavigation()
    local viewport = Workspace.CurrentCamera and Workspace.CurrentCamera.ViewportSize or Vector2.new(900, 650)
    local narrow = viewport.X < 600
    panel.Position = narrow and UDim2.fromOffset(12, 8) or UDim2.fromOffset(18, 18)
    panel.Size = narrow and UDim2.fromOffset(206, 112) or UDim2.fromOffset(250, 132)
    worldInfo.Size = UDim2.fromOffset(narrow and 188 or 252, 32)
    worldInfo.Position = UDim2.new(0.5, 0, 0, narrow and 8 or 14)
    worldInfoText.TextSize = narrow and 9 or 11
    title.TextSize = narrow and 15 or 18
    stats.TextSize = narrow and 12 or 15
    stats.Position = narrow and UDim2.fromOffset(12, 32) or UDim2.fromOffset(14, 36)
    navToggle.Position = UDim2.fromOffset(narrow and 12 or 18, narrow and 126 or 162)
    navToggle.Size = UDim2.fromOffset(narrow and 206 or 250, 42)
    navScroll.Position = UDim2.fromOffset(narrow and 12 or 18, narrow and 172 or 210)
    navScroll.Size = UDim2.fromOffset(narrow and 206 or 250, math.max(110, math.min(460, viewport.Y - (narrow and 190 or 228))))
    navHeaderSubtitle.TextSize = narrow and 7 or 8
end
local navigationViewportConnection
local function bindNavigationCamera()
    if navigationViewportConnection then
        navigationViewportConnection:Disconnect()
        navigationViewportConnection = nil
    end
    resizeNavigation()
    local currentCamera = Workspace.CurrentCamera
    if currentCamera then
        navigationViewportConnection = currentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(resizeNavigation)
    end
end
bindNavigationCamera()
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(bindNavigationCamera)

local profilePanel = Instance.new("Frame")
profilePanel.Name = "PublicProfilePanel"
profilePanel.AnchorPoint = Vector2.new(0.5, 0.5)
profilePanel.Position = UDim2.fromScale(0.5, 0.5)
profilePanel.Size = UDim2.new(0.9, 0, 0.78, 0)
profilePanel.BackgroundColor3 = Color3.fromRGB(38, 51, 62)
profilePanel.BorderSizePixel = 0
profilePanel.Visible = false
profilePanel.Parent = gui
addCorner(profilePanel, 18)
addStroke(profilePanel, Color3.fromRGB(150, 213, 183), 2)
local profileSize = Instance.new("UISizeConstraint")
profileSize.MinSize = Vector2.new(290, 340)
profileSize.MaxSize = Vector2.new(470, 560)
profileSize.Parent = profilePanel

local profileTitle = Instance.new("TextLabel")
profileTitle.BackgroundTransparency = 1
profileTitle.Position = UDim2.fromOffset(18, 12)
profileTitle.Size = UDim2.new(1, -76, 0, 30)
profileTitle.Font = Enum.Font.GothamBlack
profileTitle.Text = "ПРОФИЛЬ ИГРОКА"
profileTitle.TextColor3 = Color3.fromRGB(191, 239, 210)
profileTitle.TextSize = 16
profileTitle.TextXAlignment = Enum.TextXAlignment.Left
profileTitle.Parent = profilePanel

local profileClose = Instance.new("TextButton")
profileClose.AnchorPoint = Vector2.new(1, 0)
profileClose.Position = UDim2.new(1, -12, 0, 10)
profileClose.Size = UDim2.fromOffset(38, 34)
profileClose.BackgroundColor3 = Color3.fromRGB(83, 91, 108)
profileClose.Text = "✕"
profileClose.TextColor3 = Color3.new(1, 1, 1)
profileClose.TextSize = 18
profileClose.Font = Enum.Font.GothamBold
profileClose.Parent = profilePanel
addCorner(profileClose, 10)

local profileList = Instance.new("ScrollingFrame")
profileList.Position = UDim2.fromOffset(12, 52)
profileList.Size = UDim2.new(1, -24, 1, -64)
profileList.BackgroundTransparency = 1
profileList.BorderSizePixel = 0
profileList.ScrollBarThickness = 6
profileList.AutomaticCanvasSize = Enum.AutomaticSize.Y
profileList.Parent = profilePanel
local profileLayout = Instance.new("UIListLayout")
profileLayout.Padding = UDim.new(0, 7)
profileLayout.SortOrder = Enum.SortOrder.LayoutOrder
profileLayout.Parent = profileList

local contestPanel = Instance.new("Frame")
contestPanel.Name = "IslandContestPanel"
contestPanel.AnchorPoint = Vector2.new(0.5, 0.5)
contestPanel.Position = UDim2.fromScale(0.5, 0.5)
contestPanel.Size = UDim2.new(0.9, 0, 0.8, 0)
contestPanel.BackgroundColor3 = Color3.fromRGB(44, 48, 65)
contestPanel.BorderSizePixel = 0
contestPanel.Visible = false
contestPanel.Parent = gui
addCorner(contestPanel, 18)
addStroke(contestPanel, Color3.fromRGB(222, 184, 112), 2)
local contestSize = Instance.new("UISizeConstraint")
contestSize.MinSize = Vector2.new(290, 340)
contestSize.MaxSize = Vector2.new(480, 570)
contestSize.Parent = contestPanel

local contestTitle = Instance.new("TextLabel")
contestTitle.BackgroundTransparency = 1
contestTitle.Position = UDim2.fromOffset(18, 12)
contestTitle.Size = UDim2.new(1, -76, 0, 28)
contestTitle.Font = Enum.Font.GothamBlack
contestTitle.Text = "ЕЖЕНЕДЕЛЬНЫЙ КОНКУРС"
contestTitle.TextColor3 = Color3.fromRGB(255, 220, 151)
contestTitle.TextSize = 15
contestTitle.TextXAlignment = Enum.TextXAlignment.Left
contestTitle.Parent = contestPanel

local contestClose = Instance.new("TextButton")
contestClose.AnchorPoint = Vector2.new(1, 0)
contestClose.Position = UDim2.new(1, -12, 0, 10)
contestClose.Size = UDim2.fromOffset(38, 34)
contestClose.BackgroundColor3 = Color3.fromRGB(83, 91, 108)
contestClose.Text = "✕"
contestClose.TextColor3 = Color3.new(1, 1, 1)
contestClose.TextSize = 18
contestClose.Font = Enum.Font.GothamBold
contestClose.Parent = contestPanel
addCorner(contestClose, 10)

local contestWeek = Instance.new("TextLabel")
contestWeek.BackgroundTransparency = 1
contestWeek.Position = UDim2.fromOffset(18, 42)
contestWeek.Size = UDim2.new(1, -36, 0, 22)
contestWeek.Font = Enum.Font.GothamMedium
contestWeek.Text = "Загрузка недели..."
contestWeek.TextColor3 = Color3.fromRGB(213, 218, 231)
contestWeek.TextSize = 11
contestWeek.TextXAlignment = Enum.TextXAlignment.Left
contestWeek.Parent = contestPanel

local contestTabs = Instance.new("Frame")
contestTabs.BackgroundTransparency = 1
contestTabs.Position = UDim2.fromOffset(12, 70)
contestTabs.Size = UDim2.new(1, -24, 0, 34)
contestTabs.Parent = contestPanel
local contestTabLayout = Instance.new("UIListLayout")
contestTabLayout.FillDirection = Enum.FillDirection.Horizontal
contestTabLayout.Padding = UDim.new(0, 6)
contestTabLayout.SortOrder = Enum.SortOrder.LayoutOrder
contestTabLayout.Parent = contestTabs

local contestList = Instance.new("ScrollingFrame")
contestList.Position = UDim2.fromOffset(12, 112)
contestList.Size = UDim2.new(1, -24, 1, -124)
contestList.BackgroundTransparency = 1
contestList.BorderSizePixel = 0
contestList.ScrollBarThickness = 6
contestList.AutomaticCanvasSize = Enum.AutomaticSize.Y
contestList.Parent = contestPanel
local contestListLayout = Instance.new("UIListLayout")
contestListLayout.Padding = UDim.new(0, 7)
contestListLayout.SortOrder = Enum.SortOrder.LayoutOrder
contestListLayout.Parent = contestList

local decorPanel = Instance.new("Frame")
decorPanel.Name = "NestDecorPanel"
decorPanel.AnchorPoint = Vector2.new(0.5, 0.5)
decorPanel.Position = UDim2.fromScale(0.5, 0.5)
decorPanel.Size = UDim2.new(0.9, 0, 0.76, 0)
decorPanel.BackgroundColor3 = Color3.fromRGB(48, 43, 61)
decorPanel.BorderSizePixel = 0
decorPanel.Visible = false
decorPanel.Parent = gui
addCorner(decorPanel, 18)
addStroke(decorPanel, Color3.fromRGB(222, 165, 208), 2)

local decorSize = Instance.new("UISizeConstraint")
decorSize.MinSize = Vector2.new(290, 330)
decorSize.MaxSize = Vector2.new(470, 560)
decorSize.Parent = decorPanel

local decorTitle = Instance.new("TextLabel")
decorTitle.BackgroundTransparency = 1
decorTitle.Position = UDim2.fromOffset(18, 12)
decorTitle.Size = UDim2.new(1, -76, 0, 30)
decorTitle.Font = Enum.Font.GothamBlack
decorTitle.Text = "УЮТНОЕ ГНЕЗДО"
decorTitle.TextColor3 = Color3.fromRGB(255, 213, 237)
decorTitle.TextSize = 18
decorTitle.TextXAlignment = Enum.TextXAlignment.Left
decorTitle.Parent = decorPanel

local decorClose = Instance.new("TextButton")
decorClose.AnchorPoint = Vector2.new(1, 0)
decorClose.Position = UDim2.new(1, -12, 0, 10)
decorClose.Size = UDim2.fromOffset(38, 34)
decorClose.BackgroundColor3 = Color3.fromRGB(83, 75, 99)
decorClose.Text = "✕"
decorClose.TextColor3 = Color3.new(1, 1, 1)
decorClose.TextSize = 18
decorClose.Font = Enum.Font.GothamBold
decorClose.Parent = decorPanel
addCorner(decorClose, 10)

local decorBalance = Instance.new("TextLabel")
decorBalance.BackgroundTransparency = 1
decorBalance.Position = UDim2.fromOffset(18, 48)
decorBalance.Size = UDim2.new(1, -36, 0, 24)
decorBalance.Font = Enum.Font.GothamMedium
decorBalance.TextColor3 = Color3.fromRGB(224, 213, 232)
decorBalance.TextSize = 13
decorBalance.TextXAlignment = Enum.TextXAlignment.Left
decorBalance.Parent = decorPanel

local decorList = Instance.new("ScrollingFrame")
decorList.Position = UDim2.fromOffset(12, 78)
decorList.Size = UDim2.new(1, -24, 1, -130)
decorList.BackgroundTransparency = 1
decorList.BorderSizePixel = 0
decorList.ScrollBarThickness = 6
decorList.AutomaticCanvasSize = Enum.AutomaticSize.Y
decorList.Parent = decorPanel

local dragHint = Instance.new("TextLabel")
dragHint.Name = "PlacementHint"
dragHint.BackgroundColor3 = Color3.fromRGB(54, 104, 85)
dragHint.BackgroundTransparency = 0.08
dragHint.AnchorPoint = Vector2.new(0.5, 1)
dragHint.Position = UDim2.new(0.5, 0, 1, -58)
dragHint.Size = UDim2.fromOffset(320, 28)
dragHint.Font = Enum.Font.GothamBold
dragHint.Text = "Режим размещения"
dragHint.TextColor3 = Color3.new(1, 1, 1)
dragHint.TextSize = 10
dragHint.Visible = false
dragHint.Parent = gui
addCorner(dragHint, 8)

local dragRotateButton = Instance.new("TextButton")
dragRotateButton.Name = "PlacementRotate"
dragRotateButton.AnchorPoint = Vector2.new(1, 1)
dragRotateButton.Position = UDim2.new(1, -18, 1, -18)
dragRotateButton.Size = UDim2.fromOffset(112, 34)
dragRotateButton.BackgroundColor3 = Color3.fromRGB(112, 101, 164)
dragRotateButton.Text = "ПОВОРОТ ↻"
dragRotateButton.TextColor3 = Color3.new(1, 1, 1)
dragRotateButton.TextSize = 10
dragRotateButton.Font = Enum.Font.GothamBlack
dragRotateButton.Visible = false
dragRotateButton.Parent = gui
addCorner(dragRotateButton, 8)

local dragCancelButton = Instance.new("TextButton")
dragCancelButton.Name = "PlacementCancel"
dragCancelButton.AnchorPoint = Vector2.new(0, 1)
dragCancelButton.Position = UDim2.new(0, 18, 1, -18)
dragCancelButton.Size = UDim2.fromOffset(112, 34)
dragCancelButton.BackgroundColor3 = Color3.fromRGB(151, 86, 91)
dragCancelButton.Text = "ОТМЕНА"
dragCancelButton.TextColor3 = Color3.new(1, 1, 1)
dragCancelButton.TextSize = 10
dragCancelButton.Font = Enum.Font.GothamBlack
dragCancelButton.Visible = false
dragCancelButton.Parent = gui
addCorner(dragCancelButton, 8)

-- Forward declarations keep early button callbacks bound to the real editor state.
local buildHint, buildRotateButton, buildCancelButton, buildConfirmButton
local activeBuildPlacement = nil
local buildRotation = 0
local stopBuildPlacement

buildHint = Instance.new("TextLabel")
buildHint.Name = "BuildPlacementHint"
buildHint.AnchorPoint = Vector2.new(0.5, 1)
buildHint.Position = UDim2.new(0.5, 0, 1, -58)
buildHint.Size = UDim2.fromOffset(320, 28)
buildHint.BackgroundColor3 = Color3.fromRGB(54, 104, 85)
buildHint.BackgroundTransparency = 0.08
buildHint.Font = Enum.Font.GothamBold
buildHint.Text = "Режим строительства"
buildHint.TextColor3 = Color3.new(1, 1, 1)
buildHint.TextSize = 10
buildHint.Visible = false
buildHint.Parent = gui
addCorner(buildHint, 8)

buildRotateButton = Instance.new("TextButton")
buildRotateButton.Name = "BuildPlacementRotate"
buildRotateButton.AnchorPoint = Vector2.new(0.5, 1)
buildRotateButton.Position = UDim2.new(0.5, 0, 1, -18)
buildRotateButton.Size = UDim2.fromOffset(112, 34)
buildRotateButton.BackgroundColor3 = Color3.fromRGB(112, 101, 164)
buildRotateButton.Text = "ПОВОРОТ ↻"
buildRotateButton.TextColor3 = Color3.new(1, 1, 1)
buildRotateButton.TextSize = 10
buildRotateButton.Font = Enum.Font.GothamBlack
buildRotateButton.Visible = false
buildRotateButton.Parent = gui
addCorner(buildRotateButton, 8)
buildRotateButton.Activated:Connect(function()
    if activeBuildPlacement then buildRotation = (buildRotation + 15) % 360 end
end)

buildCancelButton = Instance.new("TextButton")
buildCancelButton.Name = "BuildPlacementCancel"
buildCancelButton.AnchorPoint = Vector2.new(0, 1)
buildCancelButton.Position = UDim2.new(0, 18, 1, -18)
buildCancelButton.Size = UDim2.fromOffset(112, 34)
buildCancelButton.BackgroundColor3 = Color3.fromRGB(151, 86, 91)
buildCancelButton.Text = "ОТМЕНА"
buildCancelButton.TextColor3 = Color3.new(1, 1, 1)
buildCancelButton.TextSize = 10
buildCancelButton.Font = Enum.Font.GothamBlack
buildCancelButton.Visible = false
buildCancelButton.Parent = gui
addCorner(buildCancelButton, 8)
buildCancelButton.Activated:Connect(function()
    if activeBuildPlacement then stopBuildPlacement(true) end
end)

buildConfirmButton = Instance.new("TextButton")
buildConfirmButton.Name = "BuildPlacementConfirm"
buildConfirmButton.AnchorPoint = Vector2.new(1, 1)
buildConfirmButton.Position = UDim2.new(1, -18, 1, -18)
buildConfirmButton.Size = UDim2.fromOffset(112, 34)
buildConfirmButton.BackgroundColor3 = Color3.fromRGB(62, 145, 112)
buildConfirmButton.Text = "ПОСТАВИТЬ ✓"
buildConfirmButton.TextColor3 = Color3.new(1, 1, 1)
buildConfirmButton.TextSize = 10
buildConfirmButton.Font = Enum.Font.GothamBlack
buildConfirmButton.Visible = false
buildConfirmButton.Parent = gui
addCorner(buildConfirmButton, 8)

local decorLayout = Instance.new("UIListLayout")
decorLayout.Padding = UDim.new(0, 8)
decorLayout.SortOrder = Enum.SortOrder.LayoutOrder
decorLayout.Parent = decorList

local pickerPanel = Instance.new("Frame")
pickerPanel.Name = "DisplayPetPicker"
pickerPanel.AnchorPoint = Vector2.new(0.5, 0.5)
pickerPanel.Position = UDim2.fromScale(0.5, 0.5)
pickerPanel.Size = UDim2.new(0.86, 0, 0.68, 0)
pickerPanel.BackgroundColor3 = Color3.fromRGB(39, 50, 67)
pickerPanel.BorderSizePixel = 0
pickerPanel.Visible = false
pickerPanel.Parent = gui
addCorner(pickerPanel, 16)
addStroke(pickerPanel, Color3.fromRGB(169, 194, 231), 2)

local pickerTitle = Instance.new("TextLabel")
pickerTitle.BackgroundTransparency = 1
pickerTitle.Position = UDim2.fromOffset(16, 10)
pickerTitle.Size = UDim2.new(1, -70, 0, 30)
pickerTitle.Font = Enum.Font.GothamBlack
pickerTitle.Text = "ВЫБЕРИ ПИТОМЦА"
pickerTitle.TextColor3 = Color3.fromRGB(221, 231, 255)
pickerTitle.TextSize = 16
pickerTitle.TextXAlignment = Enum.TextXAlignment.Left
pickerTitle.Parent = pickerPanel

local pickerClose = Instance.new("TextButton")
pickerClose.AnchorPoint = Vector2.new(1, 0)
pickerClose.Position = UDim2.new(1, -10, 0, 8)
pickerClose.Size = UDim2.fromOffset(36, 32)
pickerClose.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
pickerClose.Text = "✕"
pickerClose.TextColor3 = Color3.new(1, 1, 1)
pickerClose.TextSize = 17
pickerClose.Font = Enum.Font.GothamBold
pickerClose.Parent = pickerPanel
addCorner(pickerClose, 9)

local pickerList = Instance.new("ScrollingFrame")
pickerList.Position = UDim2.fromOffset(10, 48)
pickerList.Size = UDim2.new(1, -20, 1, -58)
pickerList.BackgroundTransparency = 1
pickerList.BorderSizePixel = 0
pickerList.ScrollBarThickness = 6
pickerList.AutomaticCanvasSize = Enum.AutomaticSize.Y
pickerList.Parent = pickerPanel

local pickerLayout = Instance.new("UIListLayout")
pickerLayout.Padding = UDim.new(0, 7)
pickerLayout.SortOrder = Enum.SortOrder.LayoutOrder
pickerLayout.Parent = pickerList

local bookPanel = Instance.new("Frame")
bookPanel.Name = "CollectionBookPanel"
bookPanel.AnchorPoint = Vector2.new(0.5, 0.5)
bookPanel.Position = UDim2.fromScale(0.5, 0.5)
bookPanel.Size = UDim2.new(0.9, 0, 0.76, 0)
bookPanel.BackgroundColor3 = Color3.fromRGB(27, 39, 58)
bookPanel.BorderSizePixel = 0
bookPanel.Visible = false
bookPanel.Parent = gui
addCorner(bookPanel, 18)
addStroke(bookPanel, Color3.fromRGB(147, 173, 224), 2)

local bookSize = Instance.new("UISizeConstraint")
bookSize.MinSize = Vector2.new(290, 320)
bookSize.MaxSize = Vector2.new(480, 590)
bookSize.Parent = bookPanel

local bookTitle = Instance.new("TextLabel")
bookTitle.BackgroundTransparency = 1
bookTitle.Position = UDim2.fromOffset(18, 12)
bookTitle.Size = UDim2.new(1, -76, 0, 30)
bookTitle.Font = Enum.Font.GothamBlack
bookTitle.Text = "КНИГА КОЛЛЕКЦИОНЕРА"
bookTitle.TextColor3 = Color3.fromRGB(226, 213, 255)
bookTitle.TextSize = 17
bookTitle.TextXAlignment = Enum.TextXAlignment.Left
bookTitle.Parent = bookPanel

local bookClose = Instance.new("TextButton")
bookClose.AnchorPoint = Vector2.new(1, 0)
bookClose.Position = UDim2.new(1, -12, 0, 10)
bookClose.Size = UDim2.fromOffset(38, 34)
bookClose.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
bookClose.Text = "✕"
bookClose.TextColor3 = Color3.new(1, 1, 1)
bookClose.TextSize = 18
bookClose.Font = Enum.Font.GothamBold
bookClose.Parent = bookPanel
addCorner(bookClose, 10)

local bookProgress = Instance.new("TextLabel")
bookProgress.BackgroundTransparency = 1
bookProgress.Position = UDim2.fromOffset(18, 46)
bookProgress.Size = UDim2.new(1, -36, 0, 24)
bookProgress.Font = Enum.Font.GothamBold
bookProgress.TextColor3 = Color3.fromRGB(196, 211, 245)
bookProgress.TextSize = 14
bookProgress.TextXAlignment = Enum.TextXAlignment.Left
bookProgress.Parent = bookPanel

local bookSearch = Instance.new("TextBox")
bookSearch.Name = "CollectionSearch"
bookSearch.Position = UDim2.fromOffset(12, 76)
bookSearch.Size = UDim2.new(1, -24, 0, 32)
bookSearch.BackgroundColor3 = Color3.fromRGB(37, 52, 74)
bookSearch.BorderSizePixel = 0
bookSearch.ClearTextOnFocus = false
bookSearch.PlaceholderText = "Поиск питомца или редкости..."
bookSearch.PlaceholderColor3 = Color3.fromRGB(145, 160, 187)
bookSearch.Text = ""
bookSearch.TextColor3 = Color3.fromRGB(240, 244, 255)
bookSearch.TextSize = 12
bookSearch.Font = Enum.Font.GothamMedium
bookSearch.TextXAlignment = Enum.TextXAlignment.Left
bookSearch.Parent = bookPanel
addCorner(bookSearch, 9)
local bookSearchPadding = Instance.new("UIPadding")
bookSearchPadding.PaddingLeft = UDim.new(0, 10)
bookSearchPadding.PaddingRight = UDim.new(0, 10)
bookSearchPadding.Parent = bookSearch

local bookFilter = "Все"
local bookFilterButtons = {}
local filterDefinitions = {
    { Id = "Все", Label = "ВСЕ", Color = Color3.fromRGB(75, 105, 148) },
    { Id = "Открытые", Label = "ОТКРЫТЫЕ", Color = Color3.fromRGB(66, 127, 104) },
    { Id = "Не найдены", Label = "НЕ НАЙДЕНЫ", Color = Color3.fromRGB(93, 79, 119) },
}
for index, definition in ipairs(filterDefinitions) do
    local filterButton = Instance.new("TextButton")
    filterButton.Name = "Filter" .. string.gsub(definition.Id, " ", "")
    filterButton.Position = UDim2.new((index - 1) / 3, 4, 0, 114)
    filterButton.Size = UDim2.new(1 / 3, -8, 0, 28)
    filterButton.BackgroundColor3 = definition.Color
    filterButton.BackgroundTransparency = 0.2
    filterButton.BorderSizePixel = 0
    filterButton.Text = definition.Label
    filterButton.TextColor3 = Color3.fromRGB(245, 247, 255)
    filterButton.TextSize = 9
    filterButton.Font = Enum.Font.GothamBlack
    filterButton.Parent = bookPanel
    addCorner(filterButton, 8)
    bookFilterButtons[definition.Id] = filterButton
end

local bookList = Instance.new("ScrollingFrame")
bookList.Position = UDim2.fromOffset(12, 150)
bookList.Size = UDim2.new(1, -24, 1, -164)
bookList.BackgroundTransparency = 1
bookList.BorderSizePixel = 0
bookList.ScrollBarThickness = 6
bookList.AutomaticCanvasSize = Enum.AutomaticSize.Y
bookList.Parent = bookPanel

local bookLayout = Instance.new("UIListLayout")
bookLayout.Padding = UDim.new(0, 8)
bookLayout.SortOrder = Enum.SortOrder.LayoutOrder
bookLayout.Parent = bookList

local bondJournalPanel = Instance.new("Frame")
bondJournalPanel.Name = "BondJournalPanel"
bondJournalPanel.AnchorPoint = Vector2.new(0.5, 0.5)
bondJournalPanel.Position = UDim2.fromScale(0.5, 0.5)
bondJournalPanel.Size = UDim2.new(0.9, 0, 0.76, 0)
bondJournalPanel.BackgroundColor3 = Color3.fromRGB(29, 43, 47)
bondJournalPanel.BorderSizePixel = 0
bondJournalPanel.Visible = false
bondJournalPanel.Parent = gui
addCorner(bondJournalPanel, 18)
addStroke(bondJournalPanel, Color3.fromRGB(157, 194, 139), 2)
local bondJournalSize = Instance.new("UISizeConstraint")
bondJournalSize.MinSize = Vector2.new(290, 320)
bondJournalSize.MaxSize = Vector2.new(480, 590)
bondJournalSize.Parent = bondJournalPanel

local bondJournalTitle = Instance.new("TextLabel")
bondJournalTitle.BackgroundTransparency = 1
bondJournalTitle.Position = UDim2.fromOffset(18, 12)
bondJournalTitle.Size = UDim2.new(1, -76, 0, 30)
bondJournalTitle.Font = Enum.Font.GothamBlack
bondJournalTitle.Text = "ДНЕВНИК ДРУЖБЫ"
bondJournalTitle.TextColor3 = Color3.fromRGB(215, 238, 184)
bondJournalTitle.TextSize = 17
bondJournalTitle.TextXAlignment = Enum.TextXAlignment.Left
bondJournalTitle.Parent = bondJournalPanel

local bondJournalClose = Instance.new("TextButton")
bondJournalClose.AnchorPoint = Vector2.new(1, 0)
bondJournalClose.Position = UDim2.new(1, -12, 0, 10)
bondJournalClose.Size = UDim2.fromOffset(38, 34)
bondJournalClose.BackgroundColor3 = Color3.fromRGB(74, 91, 83)
bondJournalClose.Text = "✕"
bondJournalClose.TextColor3 = Color3.new(1, 1, 1)
bondJournalClose.TextSize = 18
bondJournalClose.Font = Enum.Font.GothamBold
bondJournalClose.Parent = bondJournalPanel
addCorner(bondJournalClose, 10)

local bondJournalProgress = Instance.new("TextLabel")
bondJournalProgress.BackgroundTransparency = 1
bondJournalProgress.Position = UDim2.fromOffset(18, 48)
bondJournalProgress.Size = UDim2.new(1, -36, 0, 24)
bondJournalProgress.Font = Enum.Font.GothamBold
bondJournalProgress.TextColor3 = Color3.fromRGB(197, 218, 183)
bondJournalProgress.TextSize = 13
bondJournalProgress.TextXAlignment = Enum.TextXAlignment.Left
bondJournalProgress.Parent = bondJournalPanel

local bondJournalHint = Instance.new("TextLabel")
bondJournalHint.BackgroundTransparency = 1
bondJournalHint.Position = UDim2.fromOffset(18, 74)
bondJournalHint.Size = UDim2.new(1, -36, 0, 34)
bondJournalHint.Font = Enum.Font.GothamMedium
bondJournalHint.Text = "Знакомь питомцев, наблюдай за их дружбой и открывай редкие моменты."
bondJournalHint.TextColor3 = Color3.fromRGB(171, 193, 171)
bondJournalHint.TextSize = 11
bondJournalHint.TextWrapped = true
bondJournalHint.TextXAlignment = Enum.TextXAlignment.Left
bondJournalHint.Parent = bondJournalPanel

local bondJournalList = Instance.new("ScrollingFrame")
bondJournalList.Name = "BondJournalEntries"
bondJournalList.Position = UDim2.fromOffset(12, 112)
bondJournalList.Size = UDim2.new(1, -24, 1, -124)
bondJournalList.BackgroundTransparency = 1
bondJournalList.BorderSizePixel = 0
bondJournalList.ScrollBarThickness = 5
bondJournalList.AutomaticCanvasSize = Enum.AutomaticSize.Y
bondJournalList.CanvasSize = UDim2.new()
bondJournalList.Parent = bondJournalPanel
local bondJournalLayout = Instance.new("UIListLayout")
bondJournalLayout.Padding = UDim.new(0, 8)
bondJournalLayout.SortOrder = Enum.SortOrder.LayoutOrder
bondJournalLayout.Parent = bondJournalList

local inventoryPanel = Instance.new("Frame")
inventoryPanel.Name = "CompanionInventory"
inventoryPanel.AnchorPoint = Vector2.new(0.5, 0.5)
inventoryPanel.Position = UDim2.fromScale(0.5, 0.5)
inventoryPanel.Size = UDim2.new(0.94, 0, 0.82, 0)
inventoryPanel.BackgroundColor3 = Color3.fromRGB(25, 42, 52)
inventoryPanel.BorderSizePixel = 0
inventoryPanel.Visible = false
inventoryPanel.Parent = gui
addCorner(inventoryPanel, 20)
addStroke(inventoryPanel, Color3.fromRGB(123, 211, 163), 2)
local inventoryGradient = Instance.new("UIGradient")
inventoryGradient.Color = ColorSequence.new(
    Color3.fromRGB(37, 64, 70),
    Color3.fromRGB(22, 35, 48)
)
inventoryGradient.Rotation = 90
inventoryGradient.Parent = inventoryPanel

local sizeLimit = Instance.new("UISizeConstraint")
sizeLimit.MinSize = Vector2.new(300, 340)
sizeLimit.MaxSize = Vector2.new(560, 660)
sizeLimit.Parent = inventoryPanel

local inventoryTitle = Instance.new("TextLabel")
inventoryTitle.BackgroundTransparency = 1
inventoryTitle.Position = UDim2.fromOffset(18, 12)
inventoryTitle.Size = UDim2.new(1, -76, 0, 30)
inventoryTitle.Font = Enum.Font.GothamBlack
inventoryTitle.Text = "КОЛЛЕКЦИЯ ПИТОМЦЕВ"
inventoryTitle.TextColor3 = Color3.fromRGB(255, 224, 135)
inventoryTitle.TextSize = 17
inventoryTitle.TextXAlignment = Enum.TextXAlignment.Left
inventoryTitle.Parent = inventoryPanel

local inventoryHeaderLine = Instance.new("Frame")
inventoryHeaderLine.Name = "HeaderAccent"
inventoryHeaderLine.Position = UDim2.fromOffset(16, 41)
inventoryHeaderLine.Size = UDim2.new(1, -32, 0, 2)
inventoryHeaderLine.BackgroundColor3 = Color3.fromRGB(120, 193, 154)
inventoryHeaderLine.BorderSizePixel = 0
inventoryHeaderLine.Parent = inventoryPanel
addCorner(inventoryHeaderLine, 2)

local closeButton = Instance.new("TextButton")
closeButton.AnchorPoint = Vector2.new(1, 0)
closeButton.Position = UDim2.new(1, -12, 0, 10)
closeButton.Size = UDim2.fromOffset(38, 34)
closeButton.BackgroundColor3 = Color3.fromRGB(74, 91, 101)
closeButton.Text = "✕"
closeButton.TextColor3 = Color3.new(1, 1, 1)
closeButton.TextSize = 18
closeButton.Font = Enum.Font.GothamBold
closeButton.Parent = inventoryPanel
addCorner(closeButton, 10)

local inventorySummaryFrame = Instance.new("Frame")
inventorySummaryFrame.Name = "TeamSummary"
inventorySummaryFrame.Position = UDim2.fromOffset(16, 49)
inventorySummaryFrame.Size = UDim2.new(1, -32, 0, 24)
inventorySummaryFrame.BackgroundColor3 = Color3.fromRGB(43, 70, 69)
inventorySummaryFrame.BorderSizePixel = 0
inventorySummaryFrame.Parent = inventoryPanel
addCorner(inventorySummaryFrame, 8)

local inventorySummary = Instance.new("TextLabel")
inventorySummary.Name = "TeamSummaryText"
inventorySummary.BackgroundTransparency = 1
inventorySummary.Position = UDim2.fromOffset(10, 0)
inventorySummary.Size = UDim2.new(1, -20, 1, 0)
inventorySummary.Font = Enum.Font.GothamBold
inventorySummary.Text = "В КОМАНДЕ · 0 / 3"
inventorySummary.TextColor3 = Color3.fromRGB(222, 244, 220)
inventorySummary.TextSize = 11
inventorySummary.TextXAlignment = Enum.TextXAlignment.Left
inventorySummary.Parent = inventorySummaryFrame

local geneticsHint = Instance.new("TextLabel")
geneticsHint.Name = "GeneticOdds"
geneticsHint.BackgroundTransparency = 1
geneticsHint.Position = UDim2.fromOffset(18, 76)
geneticsHint.Size = UDim2.new(1, -36, 0, 15)
geneticsHint.Font = Enum.Font.GothamMedium
geneticsHint.Text = "ГЕНЕТИКА  ·  Естеств. 72%  ·  Изумруд 18%  ·  Свет 8%  ·  Призма 2%"
geneticsHint.TextColor3 = Color3.fromRGB(171, 205, 191)
geneticsHint.TextSize = 8
geneticsHint.TextXAlignment = Enum.TextXAlignment.Left
geneticsHint.TextTruncate = Enum.TextTruncate.AtEnd
geneticsHint.Parent = inventoryPanel

local incubatorSummary = Instance.new("TextLabel")
incubatorSummary.Name = "IncubatorSummary"
incubatorSummary.BackgroundTransparency = 1
local incubatorFrame = Instance.new("Frame")
incubatorFrame.Name = "IncubatorStatus"
incubatorFrame.Position = UDim2.fromOffset(16, 96)
incubatorFrame.Size = UDim2.new(1, -32, 0, 36)
incubatorFrame.BackgroundColor3 = Color3.fromRGB(62, 59, 53)
incubatorFrame.BackgroundTransparency = 0.12
incubatorFrame.BorderSizePixel = 0
incubatorFrame.Parent = inventoryPanel
addCorner(incubatorFrame, 9)

incubatorSummary.Position = UDim2.fromOffset(10, 3)
incubatorSummary.Size = UDim2.new(1, -20, 1, -6)
incubatorSummary.Font = Enum.Font.GothamMedium
incubatorSummary.Text = "ИНКУБАТОР · Яиц пока нет"
incubatorSummary.TextColor3 = Color3.fromRGB(255, 220, 166)
incubatorSummary.TextSize = 9
incubatorSummary.TextXAlignment = Enum.TextXAlignment.Left
incubatorSummary.TextWrapped = true
incubatorSummary.Parent = incubatorFrame

local list = Instance.new("ScrollingFrame")
list.Name = "CompanionList"
list.Position = UDim2.fromOffset(12, 140)
list.Size = UDim2.new(1, -24, 1, -154)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 6
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Parent = inventoryPanel

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 8)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = list

local emptyLabel = Instance.new("TextLabel")
emptyLabel.Name = "EmptyState"
emptyLabel.Size = UDim2.new(1, -12, 0, 92)
emptyLabel.BackgroundColor3 = Color3.fromRGB(40, 61, 65)
emptyLabel.BackgroundTransparency = 0.08
emptyLabel.Font = Enum.Font.GothamMedium
emptyLabel.Text = "ПОКА НЕТ ПИТОМЦЕВ\nНайди яйцо на острове и вылупи своего первого друга!"
emptyLabel.TextColor3 = Color3.fromRGB(218, 232, 220)
emptyLabel.TextSize = 13
emptyLabel.TextWrapped = true
emptyLabel.TextXAlignment = Enum.TextXAlignment.Center
emptyLabel.Visible = false
emptyLabel.Parent = list
addCorner(emptyLabel, 14)
addStroke(emptyLabel, Color3.fromRGB(106, 156, 132), 1)

-- Unified saved-material inventory: one source of truth for all gathered biome resources.
materialsPanel = Instance.new("Frame")
materialsPanel.Name = "MaterialsInventoryPanel"
materialsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
materialsPanel.Position = UDim2.fromScale(0.5, 0.5)
materialsPanel.Size = UDim2.new(0.88, 0, 0.66, 0)
materialsPanel.BackgroundColor3 = Color3.fromRGB(27, 39, 58)
materialsPanel.BorderSizePixel = 0
materialsPanel.Visible = false
materialsPanel.Parent = gui
addCorner(materialsPanel, 18)
addStroke(materialsPanel, Color3.fromRGB(176, 202, 239), 2)
local materialsSize = Instance.new("UISizeConstraint")
materialsSize.MinSize = Vector2.new(290, 320)
materialsSize.MaxSize = Vector2.new(500, 430)
materialsSize.Parent = materialsPanel

local materialsTitle = Instance.new("TextLabel")
materialsTitle.BackgroundTransparency = 1
materialsTitle.Position = UDim2.fromOffset(18, 14)
materialsTitle.Size = UDim2.new(1, -76, 0, 30)
materialsTitle.Font = Enum.Font.GothamBlack
materialsTitle.Text = "МОИ МАТЕРИАЛЫ"
materialsTitle.TextColor3 = Color3.fromRGB(238, 245, 255)
materialsTitle.TextSize = 18
materialsTitle.TextXAlignment = Enum.TextXAlignment.Left
materialsTitle.Parent = materialsPanel

local materialsClose = Instance.new("TextButton")
materialsClose.Position = UDim2.new(1, -48, 0, 10)
materialsClose.Size = UDim2.fromOffset(36, 36)
materialsClose.BackgroundColor3 = Color3.fromRGB(143, 68, 68)
materialsClose.Text = "×"
materialsClose.TextColor3 = Color3.fromRGB(255, 255, 255)
materialsClose.TextSize = 24
materialsClose.Font = Enum.Font.GothamBold
materialsClose.Parent = materialsPanel
addCorner(materialsClose, 10)

local materialsHint = Instance.new("TextLabel")
materialsHint.BackgroundTransparency = 1
materialsHint.Position = UDim2.fromOffset(18, 48)
materialsHint.Size = UDim2.new(1, -36, 0, 34)
materialsHint.Font = Enum.Font.Gotham
materialsHint.Text = "Ресурсы сохраняются в профиле и используются для рецептов и открытий."
materialsHint.TextColor3 = Color3.fromRGB(177, 197, 218)
materialsHint.TextSize = 11
materialsHint.TextWrapped = true
materialsHint.TextXAlignment = Enum.TextXAlignment.Left
materialsHint.Parent = materialsPanel

local materialsList = Instance.new("Frame")
materialsList.BackgroundTransparency = 1
materialsList.Position = UDim2.fromOffset(14, 88)
materialsList.Size = UDim2.new(1, -28, 1, -102)
materialsList.Parent = materialsPanel
local materialsLayout = Instance.new("UIListLayout")
materialsLayout.Padding = UDim.new(0, 7)
materialsLayout.SortOrder = Enum.SortOrder.LayoutOrder
materialsLayout.Parent = materialsList

local materialRows = {}
local materialDefinitions = {
    { Id = "Elderwood", Attribute = "Elderwood", Name = "Древесная эссенция", Detail = "Древние корни и мастерская", Color = Color3.fromRGB(173, 218, 145) },
    { Id = "Moonpetal", Attribute = "Moonpetal", Name = "Лунные лепестки", Detail = "Секретные тайники Шепчущей рощи", Color = Color3.fromRGB(211, 186, 255) },
    { Id = "Starshard", Attribute = "Starshard", Name = "Звёздные осколки", Detail = "Пещера и Граница пустоты", Color = Color3.fromRGB(255, 218, 143) },
    { Id = "CrystalShard", Attribute = "CrystalShards", Name = "Кристальные осколки", Detail = "Жилы Хрустального королевства", Color = Color3.fromRGB(151, 222, 255) },
    { Id = "AshCrystal", Attribute = "AshCrystals", Name = "Пепельные кристаллы", Detail = "Последствия извержений Эмберлендс", Color = Color3.fromRGB(255, 177, 126) },
}
for index, definition in ipairs(materialDefinitions) do
    local row = Instance.new("Frame")
    row.Name = definition.Id .. "MaterialRow"
    row.LayoutOrder = index
    row.Size = UDim2.new(1, 0, 0, 48)
    row.BackgroundColor3 = Color3.fromRGB(39, 55, 75)
    row.BorderSizePixel = 0
    row.Parent = materialsList
    addCorner(row, 10)
    local name = Instance.new("TextLabel")
    name.BackgroundTransparency = 1
    name.Position = UDim2.fromOffset(12, 5)
    name.Size = UDim2.new(1, -100, 0, 20)
    name.Font = Enum.Font.GothamBold
    name.Text = definition.Name
    name.TextColor3 = definition.Color
    name.TextSize = 13
    name.TextXAlignment = Enum.TextXAlignment.Left
    name.Parent = row
    local detail = Instance.new("TextLabel")
    detail.BackgroundTransparency = 1
    detail.Position = UDim2.fromOffset(12, 26)
    detail.Size = UDim2.new(1, -100, 0, 15)
    detail.Font = Enum.Font.Gotham
    detail.Text = definition.Detail
    detail.TextColor3 = Color3.fromRGB(174, 191, 211)
    detail.TextSize = 10
    detail.TextXAlignment = Enum.TextXAlignment.Left
    detail.Parent = row
    local amount = Instance.new("TextLabel")
    amount.Name = "Amount"
    amount.BackgroundTransparency = 1
    amount.AnchorPoint = Vector2.new(1, 0.5)
    amount.Position = UDim2.new(1, -12, 0.5, 0)
    amount.Size = UDim2.fromOffset(78, 28)
    amount.Font = Enum.Font.GothamBlack
    amount.Text = "0"
    amount.TextColor3 = Color3.fromRGB(255, 255, 255)
    amount.TextSize = 19
    amount.TextXAlignment = Enum.TextXAlignment.Right
    amount.Parent = row
    materialRows[definition.Attribute] = amount
end

local function updateMaterialsInventory()
    for attribute, label in pairs(materialRows) do
        label.Text = tostring(math.max(0, math.floor(tonumber(player:GetAttribute(attribute)) or 0)))
    end
end
for _, definition in ipairs(materialDefinitions) do
    player:GetAttributeChangedSignal(definition.Attribute):Connect(updateMaterialsInventory)
end
player:GetAttributeChangedSignal("ProfileLoaded"):Connect(updateMaterialsInventory)
materialsClose.Activated:Connect(function() materialsPanel.Visible = false end)
updateMaterialsInventory()

-- Artifact collection and two-slot equipment. Crafting is server-validated at the Ancient Heights workshop.
-- Forward declarations: UI callbacks below run after these helpers are assigned.
local showNotice, invokeInventory, renderArtifacts, renderGear
artifactsPanel = Instance.new("Frame")
artifactsPanel.Name = "ArtifactsPanel"
artifactsPanel.AnchorPoint = Vector2.new(0.5, 0.5)
artifactsPanel.Position = UDim2.fromScale(0.5, 0.5)
artifactsPanel.Size = UDim2.new(0.92, 0, 0.82, 0)
artifactsPanel.BackgroundColor3 = Color3.fromRGB(31, 35, 58)
artifactsPanel.BorderSizePixel = 0
artifactsPanel.Visible = false
artifactsPanel.Parent = gui
addCorner(artifactsPanel, 18)
addStroke(artifactsPanel, Color3.fromRGB(204, 174, 255), 2)
local artifactsSize = Instance.new("UISizeConstraint")
artifactsSize.MinSize = Vector2.new(280, 320)
artifactsSize.MaxSize = Vector2.new(520, 620)
artifactsSize.Parent = artifactsPanel

local artifactsTitle = Instance.new("TextLabel")
artifactsTitle.BackgroundTransparency = 1
artifactsTitle.Position = UDim2.fromOffset(18, 12)
artifactsTitle.Size = UDim2.new(1, -76, 0, 30)
artifactsTitle.Font = Enum.Font.GothamBlack
artifactsTitle.Text = "КОЛЛЕКЦИЯ АРТЕФАКТОВ"
artifactsTitle.TextColor3 = Color3.fromRGB(238, 225, 255)
artifactsTitle.TextSize = 17
artifactsTitle.TextXAlignment = Enum.TextXAlignment.Left
artifactsTitle.Parent = artifactsPanel

local artifactsClose = Instance.new("TextButton")
artifactsClose.Position = UDim2.new(1, -48, 0, 10)
artifactsClose.Size = UDim2.fromOffset(36, 36)
artifactsClose.BackgroundColor3 = Color3.fromRGB(143, 68, 88)
artifactsClose.Text = "×"
artifactsClose.TextColor3 = Color3.fromRGB(255, 255, 255)
artifactsClose.TextSize = 24
artifactsClose.Font = Enum.Font.GothamBold
artifactsClose.Parent = artifactsPanel
addCorner(artifactsClose, 10)

local artifactsHint = Instance.new("TextLabel")
artifactsHint.BackgroundTransparency = 1
artifactsHint.Position = UDim2.fromOffset(18, 48)
artifactsHint.Size = UDim2.new(1, -36, 0, 48)
artifactsHint.Font = Enum.Font.Gotham
artifactsHint.Text = "Экипируй до 2 артефактов: они усиливают доход, добычу, опыт и шанс питомца высшей редкости. Создание доступно у мастерской Древних высот."
artifactsHint.TextColor3 = Color3.fromRGB(190, 190, 220)
artifactsHint.TextSize = 11
artifactsHint.TextWrapped = true
artifactsHint.TextXAlignment = Enum.TextXAlignment.Left
artifactsHint.Parent = artifactsPanel

local artifactsCraft = Instance.new("TextButton")
artifactsCraft.Position = UDim2.fromOffset(16, 100)
artifactsCraft.Size = UDim2.new(1, -32, 0, 40)
artifactsCraft.BackgroundColor3 = Color3.fromRGB(112, 78, 157)
artifactsCraft.Text = "МАСТЕРСКАЯ ДРЕВНИХ ВЫСОТ · СЛУЧАЙНЫЙ АРТЕФАКТ"
artifactsCraft.TextColor3 = Color3.fromRGB(255, 248, 255)
artifactsCraft.TextSize = 10
artifactsCraft.TextWrapped = true
artifactsCraft.Font = Enum.Font.GothamBlack
artifactsCraft.Parent = artifactsPanel
addCorner(artifactsCraft, 10)

local voidForgeButtons = {}
local function makeVoidForgeButton(name, recipeId, y, label, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = UDim2.fromOffset(16, y)
    button.Size = UDim2.new(1, -32, 0, 32)
    button.BackgroundColor3 = color
    button.Text = label
    button.TextColor3 = Color3.fromRGB(250, 246, 255)
    button.TextSize = 9
    button.TextWrapped = true
    button.Font = Enum.Font.GothamBlack
    button.Visible = false
    button.Parent = artifactsPanel
    addCorner(button, 9)
    button.Activated:Connect(function()
        local data = invokeInventory({ Action = "CraftVoidArtifact", RecipeId = recipeId })
        if data then
            renderArtifacts(data)
            showNotice("Кузница создала выбранный артефакт!")
        end
    end)
    table.insert(voidForgeButtons, button)
end

makeVoidForgeButton("VoidHarvesterRecipe", "VoidHarvester", 144,
    "ЖЕЗЛ ЖИЛЫ · 24 ОСКОЛКА · 6 КРИСТАЛЛОВ · 1 200 МОНЕТ", Color3.fromRGB(85, 91, 143))
makeVoidForgeButton("RiftCompassRecipe", "RiftCompass", 179,
    "КОМПАС РАЗЛОМА · 18 ОСКОЛКОВ · 4 ПЕПЕЛЬНЫХ · 1 000 МОНЕТ", Color3.fromRGB(92, 79, 139))
makeVoidForgeButton("NebulaCharmRecipe", "NebulaCharm", 214,
    "АМУЛЕТ ТУМАННОСТИ · 30 ОСКОЛКОВ · 8 ЛЕПЕСТКОВ · 1 600 МОНЕТ", Color3.fromRGB(124, 79, 143))

local artifactsSlots = Instance.new("TextLabel")
artifactsSlots.BackgroundTransparency = 1
artifactsSlots.Position = UDim2.fromOffset(146, 146)
artifactsSlots.Size = UDim2.new(1, -36, 0, 42)
artifactsSlots.Font = Enum.Font.GothamBold
artifactsSlots.Text = "СЛОТЫ: 0 / 2"
artifactsSlots.TextColor3 = Color3.fromRGB(255, 221, 164)
artifactsSlots.TextSize = 9
artifactsSlots.TextWrapped = true
artifactsSlots.TextYAlignment = Enum.TextYAlignment.Center
artifactsSlots.TextXAlignment = Enum.TextXAlignment.Left
artifactsSlots.Parent = artifactsPanel

local artifactsList = Instance.new("ScrollingFrame")
artifactsList.Name = "ArtifactList"
artifactsList.Position = UDim2.fromOffset(192, 192)
artifactsList.Size = UDim2.new(1, -28, 1, -206)
artifactsList.BackgroundTransparency = 1
artifactsList.BorderSizePixel = 0
artifactsList.ScrollBarThickness = 5
artifactsList.AutomaticCanvasSize = Enum.AutomaticSize.Y
artifactsList.CanvasSize = UDim2.new()
artifactsList.Parent = artifactsPanel
local artifactsLayout = Instance.new("UIListLayout")
artifactsLayout.Padding = UDim.new(0, 8)
artifactsLayout.SortOrder = Enum.SortOrder.LayoutOrder
artifactsLayout.Parent = artifactsList

if RunService:IsStudio() then
    local artifactsTestButton = Instance.new("TextButton")
    artifactsTestButton.Name = "GathererArtifactTestButton"
    artifactsTestButton.LayoutOrder = -6
    artifactsTestButton.Size = UDim2.new(1, -8, 0, 36)
    artifactsTestButton.BackgroundColor3 = Color3.fromRGB(55, 105, 91)
    artifactsTestButton.Text = "ТЕСТ: ВЫДАТЬ ×3 СОБИРАТЕЛЕЙ"
    artifactsTestButton.TextColor3 = Color3.fromRGB(235, 255, 241)
    artifactsTestButton.TextSize = 10
    artifactsTestButton.Font = Enum.Font.GothamBlack
    artifactsTestButton.Parent = artifactsList
    addCorner(artifactsTestButton, 9)
    artifactsTestButton.Activated:Connect(function()
        local data = invokeInventory({ Action = "DevSeedGathererArtifacts" })
        if data then
            renderArtifacts(data)
            showNotice("Тестовые Собиратели добавлены: по 3 каждого вида.")
        end
    end)

    local researcherTestButton = Instance.new("TextButton")
    researcherTestButton.Name = "ResearcherArtifactTestButton"
    researcherTestButton.LayoutOrder = -5
    researcherTestButton.Size = UDim2.new(1, -8, 0, 36)
    researcherTestButton.BackgroundColor3 = Color3.fromRGB(81, 88, 135)
    researcherTestButton.Text = "ТЕСТ: ВЫДАТЬ ×3 ИССЛЕДОВАТЕЛЕЙ"
    researcherTestButton.TextColor3 = Color3.fromRGB(241, 239, 255)
    researcherTestButton.TextSize = 10
    researcherTestButton.Font = Enum.Font.GothamBlack
    researcherTestButton.Parent = artifactsList
    addCorner(researcherTestButton, 9)
    researcherTestButton.Activated:Connect(function()
        local data = invokeInventory({ Action = "DevSeedResearcherArtifacts" })
        if data then
            renderArtifacts(data)
            showNotice("Тестовые Исследователи добавлены: по 3 каждого вида.")
        end
    end)

    local hunterTestButton = Instance.new("TextButton")
    hunterTestButton.Name = "HunterArtifactTestButton"
    hunterTestButton.LayoutOrder = -4
    hunterTestButton.Size = UDim2.new(1, -8, 0, 36)
    hunterTestButton.BackgroundColor3 = Color3.fromRGB(128, 91, 63)
    hunterTestButton.Text = "ТЕСТ: ВЫДАТЬ ×3 ОХОТНИКОВ"
    hunterTestButton.TextColor3 = Color3.fromRGB(255, 244, 226)
    hunterTestButton.TextSize = 10
    hunterTestButton.Font = Enum.Font.GothamBlack
    hunterTestButton.Parent = artifactsList
    addCorner(hunterTestButton, 9)
    hunterTestButton.Activated:Connect(function()
        local data = invokeInventory({ Action = "DevSeedHunterArtifacts" })
        if data then
            renderArtifacts(data)
            showNotice("Тестовые Охотники добавлены: по 3 каждого вида.")
        end
    end)
end

if RunService:IsStudio() then
    local hunterSimulationButton = Instance.new("TextButton")
    hunterSimulationButton.Name = "HunterSimulationButton"
    hunterSimulationButton.LayoutOrder = -3
    hunterSimulationButton.Size = UDim2.new(1, -8, 0, 36)
    hunterSimulationButton.BackgroundColor3 = Color3.fromRGB(132, 91, 58)
    hunterSimulationButton.Text = "ТЕСТ: 7000 ВЫЛУПЛЕНИЙ БЕЗ НАГРАД"
    hunterSimulationButton.TextColor3 = Color3.fromRGB(255, 244, 226)
    hunterSimulationButton.TextSize = 10
    hunterSimulationButton.Font = Enum.Font.GothamBlack
    hunterSimulationButton.Parent = artifactsList
    addCorner(hunterSimulationButton, 9)
    hunterSimulationButton.Activated:Connect(function()
        local data, message = invokeInventory({ Action = "DevSimulateHatchBonus" })
        if data then
            renderArtifacts(data)
            showNotice(message or "Проверка шанса вылупления завершена.")
        end
    end)

    local simulateButton = Instance.new("TextButton")
    simulateButton.Name = "GathererSimulationButton"
    simulateButton.LayoutOrder = -1
    simulateButton.Size = UDim2.new(1, -8, 0, 36)
    simulateButton.BackgroundColor3 = Color3.fromRGB(52, 92, 122)
    simulateButton.Text = "ТЕСТ: 1000 СБОРОВ БЕЗ НАЧИСЛЕНИЯ"
    simulateButton.TextColor3 = Color3.fromRGB(235, 250, 255)
    simulateButton.TextSize = 10
    simulateButton.Font = Enum.Font.GothamBlack
    simulateButton.Parent = artifactsList
    addCorner(simulateButton, 9)
    simulateButton.Activated:Connect(function()
        local data, message = invokeInventory({ Action = "DevSimulateGatherBonus" })
        if data then
            renderArtifacts(data)
            showNotice(message or "Проверка бонуса завершена.")
        end
    end)

    local researcherSimulationButton = Instance.new("TextButton")
    researcherSimulationButton.Name = "ResearcherSimulationButton"
    researcherSimulationButton.LayoutOrder = -2
    researcherSimulationButton.Size = UDim2.new(1, -8, 0, 36)
    researcherSimulationButton.BackgroundColor3 = Color3.fromRGB(94, 78, 139)
    researcherSimulationButton.Text = "ТЕСТ: 1000 НАГРАД XP БЕЗ НАЧИСЛЕНИЯ"
    researcherSimulationButton.TextColor3 = Color3.fromRGB(245, 239, 255)
    researcherSimulationButton.TextSize = 10
    researcherSimulationButton.Font = Enum.Font.GothamBlack
    researcherSimulationButton.Parent = artifactsList
    addCorner(researcherSimulationButton, 9)
    researcherSimulationButton.Activated:Connect(function()
        local data, message = invokeInventory({ Action = "DevSimulateResearchBonus" })
        if data then
            renderArtifacts(data)
            showNotice(message or "Проверка бонуса опыта завершена.")
        end
    end)
end

renderArtifacts = function(data)
    for _, child in ipairs(artifactsList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
    local artifacts = data and data.Artifacts or {}
    artifactsSlots.Text = string.format("СЛОТЫ: %d / %d  ·  КОЛЛЕКЦИЯ: %d / 40\nДОХОД +%d%%  ·  ДОБЫЧА +%d%%\nОПЫТ +%d%%  ·  ОХОТА +%d%%",
        data and data.EquippedArtifactCount or 0, data and data.MaxEquippedArtifacts or 2, #artifacts,
        math.floor(((data and data.EquippedIncomeBonus) or 0) * 100 + 0.5),
        math.floor(((data and data.EquippedGatherBonus) or 0) * 100 + 0.5),
        math.floor(((data and data.EquippedResearchBonus) or 0) * 100 + 0.5),
        math.floor(((data and data.EquippedHatchBonus) or 0) * 100 + 0.5))
    if #artifacts == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 70)
        empty.BackgroundTransparency = 1
        empty.Text = "Артефактов пока нет. Создай первый у мастерской Древних высот!"
        empty.TextColor3 = Color3.fromRGB(195, 195, 218)
        empty.TextSize = 13
        empty.TextWrapped = true
        empty.Font = Enum.Font.GothamMedium
        empty.Parent = artifactsList
        return
    end

    local groups = {}
    for _, artifact in ipairs(artifacts) do
        if not artifact.Equipped then
            local key = tostring(artifact.Id) .. ":" .. tostring(artifact.Level or 1) .. ":" .. tostring(artifact.DevOnly == true)
            groups[key] = groups[key] or {}
            table.insert(groups[key], artifact)
        end
    end
    local mergeGroups = {}
    for key, group in pairs(groups) do
        if #group >= 3 and (group[1].Level or 1) < 6 then
            mergeGroups[key] = { group[1], group[2], group[3] }
        end
    end

    for index, artifact in ipairs(artifacts) do
        local card = Instance.new("Frame")
        card.Name = "Artifact_" .. tostring(artifact.InstanceId)
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 112)
        card.BackgroundColor3 = Color3.fromRGB(48, 48, 76)
        card.BorderSizePixel = 0
        card.Parent = artifactsList
        addCorner(card, 12)

        local level = math.clamp(math.floor(tonumber(artifact.Level) or 1), 1, 6)
        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(12, 8)
        name.Size = UDim2.new(1, -132, 0, 22)
        name.Font = Enum.Font.GothamBlack
        name.Text = (artifact.Name or artifact.Id) .. " · " .. (artifact.TierName or ("ур. " .. tostring(level))) .. (artifact.DevOnly and " · ТЕСТ" or "")
        name.TextColor3 = level >= 6 and Color3.fromRGB(255, 215, 125)
            or (level >= 4 and Color3.fromRGB(220, 169, 255)
            or (level >= 3 and Color3.fromRGB(130, 194, 255) or Color3.fromRGB(222, 222, 232)))
        name.TextSize = 12
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.Parent = card

        local detail = Instance.new("TextLabel")
        detail.BackgroundTransparency = 1
        detail.Position = UDim2.fromOffset(12, 34)
        detail.Size = UDim2.new(1, -132, 0, 66)
        detail.Font = Enum.Font.Gotham
        local effects = {}
        if (artifact.IncomeBonus or 0) > 0 then
            table.insert(effects, string.format("Доход +%d%%", math.floor(artifact.IncomeBonus * 100 + 0.5)))
        end
        if (artifact.GatherBonus or 0) > 0 then
            table.insert(effects, string.format("Добыча +%d%%", math.floor(artifact.GatherBonus * 100 + 0.5)))
        end
        if (artifact.ResearchBonus or 0) > 0 then
            table.insert(effects, string.format("Опыт +%d%%", math.floor(artifact.ResearchBonus * 100 + 0.5)))
        end
        if (artifact.HatchBonus or 0) > 0 then
            table.insert(effects, string.format("Охота +%d%%", math.floor(artifact.HatchBonus * 100 + 0.5)))
        end
        detail.Text = string.format("%s\n%s\n%s",
            artifact.Rarity or "", artifact.Description or "", table.concat(effects, " · "))
        detail.TextColor3 = Color3.fromRGB(190, 194, 214)
        detail.TextSize = 10
        detail.TextWrapped = true
        detail.TextXAlignment = Enum.TextXAlignment.Left
        detail.Parent = card

        local toggle = Instance.new("TextButton")
        toggle.AnchorPoint = Vector2.new(1, 0)
        toggle.Position = UDim2.new(1, -10, 0, 10)
        toggle.Size = UDim2.fromOffset(106, 34)
        toggle.BackgroundColor3 = artifact.Equipped and Color3.fromRGB(137, 77, 88) or Color3.fromRGB(89, 125, 103)
        toggle.Text = artifact.Equipped and "СНЯТЬ" or "ЭКИПИРОВАТЬ"
        toggle.TextColor3 = Color3.fromRGB(255, 255, 255)
        toggle.TextSize = 10
        toggle.Font = Enum.Font.GothamBlack
        toggle.Parent = card
        addCorner(toggle, 9)
        toggle.Activated:Connect(function()
            local updated = invokeInventory({
                Action = artifact.Equipped and "UnequipArtifact" or "EquipArtifact",
                ArtifactInstanceId = artifact.InstanceId,
            })
            if updated then renderArtifacts(updated) end
        end)

        local groupKey = tostring(artifact.Id) .. ":" .. tostring(level) .. ":" .. tostring(artifact.DevOnly == true)
        local mergeIds = mergeGroups[groupKey]
        if mergeIds and artifact.InstanceId == mergeIds[1].InstanceId then
            local mergeButton = Instance.new("TextButton")
            mergeButton.AnchorPoint = Vector2.new(1, 1)
            mergeButton.Position = UDim2.new(1, -10, 1, -9)
            mergeButton.Size = UDim2.fromOffset(106, 32)
            mergeButton.BackgroundColor3 = Color3.fromRGB(117, 83, 157)
            mergeButton.Text = "ОБЪЕДИНИТЬ ×3"
            mergeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
            mergeButton.TextSize = 9
            mergeButton.Font = Enum.Font.GothamBlack
            mergeButton.Parent = card
            addCorner(mergeButton, 9)
            mergeButton.Activated:Connect(function()
                if artifactsPanel:FindFirstChild("ArtifactMergeConfirm") then return end
                local overlay = Instance.new("Frame")
                overlay.Name = "ArtifactMergeConfirm"
                overlay.Size = UDim2.fromScale(1, 1)
                overlay.BackgroundColor3 = Color3.fromRGB(12, 15, 28)
                overlay.BackgroundTransparency = 0.18
                overlay.BorderSizePixel = 0
                overlay.Active = true
                overlay.ZIndex = 20
                overlay.Parent = artifactsPanel

                local dialog = Instance.new("Frame")
                dialog.AnchorPoint = Vector2.new(0.5, 0.5)
                dialog.Position = UDim2.fromScale(0.5, 0.5)
                dialog.Size = UDim2.new(0.88, 0, 0, 188)
                dialog.BackgroundColor3 = Color3.fromRGB(48, 43, 76)
                dialog.BorderSizePixel = 0
                dialog.ZIndex = 21
                dialog.Parent = overlay
                addCorner(dialog, 14)

                local nextTiers = { "II · Улучшенный", "III · Редкий", "IV · Эпический", "V · Легендарный", "VI · Мифический" }
                local preview = Instance.new("TextLabel")
                preview.BackgroundTransparency = 1
                preview.Position = UDim2.fromOffset(14, 12)
                preview.Size = UDim2.new(1, -28, 0, 82)
                preview.Font = Enum.Font.GothamBold
                preview.Text = string.format("ОБЪЕДИНИТЬ ТРИ АРТЕФАКТА?\n%s\nРезультат: %s · %s",
                    artifact.Name or artifact.Id, artifact.Name or artifact.Id, nextTiers[level] or "Максимальный уровень")
                preview.TextColor3 = Color3.fromRGB(245, 232, 255)
                preview.TextSize = 13
                preview.TextWrapped = true
                preview.ZIndex = 22
                preview.Parent = dialog

                local cancel = Instance.new("TextButton")
                cancel.Position = UDim2.new(0, 12, 1, -52)
                cancel.Size = UDim2.new(0.46, -8, 0, 38)
                cancel.BackgroundColor3 = Color3.fromRGB(87, 91, 111)
                cancel.Text = "ОТМЕНА"
                cancel.TextColor3 = Color3.fromRGB(255, 255, 255)
                cancel.TextSize = 11
                cancel.Font = Enum.Font.GothamBlack
                cancel.ZIndex = 22
                cancel.Parent = dialog
                addCorner(cancel, 9)
                cancel.Activated:Connect(function() overlay:Destroy() end)

                local confirm = Instance.new("TextButton")
                confirm.Position = UDim2.new(0.54, 0, 1, -52)
                confirm.Size = UDim2.new(0.46, -12, 0, 38)
                confirm.BackgroundColor3 = Color3.fromRGB(117, 83, 157)
                confirm.Text = "УЛУЧШИТЬ"
                confirm.TextColor3 = Color3.fromRGB(255, 255, 255)
                confirm.TextSize = 11
                confirm.Font = Enum.Font.GothamBlack
                confirm.ZIndex = 22
                confirm.Parent = dialog
                addCorner(confirm, 9)
                confirm.Activated:Connect(function()
                    confirm.Active = false
                    confirm.Text = "..."
                    local updated = invokeInventory({
                        Action = "MergeArtifacts",
                        ArtifactInstanceIds = {
                            mergeIds[1].InstanceId, mergeIds[2].InstanceId, mergeIds[3].InstanceId,
                        },
                    })
                    overlay:Destroy()
                    if updated then
                        renderArtifacts(updated)
                        showNotice("Артефакт успешно улучшен!")
                    end
                end)
            end)
        end
    end
end

local function refreshArtifacts()
    local data = invokeInventory({ Action = "Get" })
    if data then renderArtifacts(data) end
end
local function updateVoidForgeButtons()
    local visible = player:GetAttribute("CurrentBiome") == "VoidFrontier"
    artifactsCraft.Visible = not visible
    artifactsHint.Text = visible
        and "Кузница пустоты: выбери рецепт. Все материалы проверяются сервером до списания."
        or "Экипируй до 2 артефактов: они усиливают доход, добычу, опыт и шанс питомца высшей редкости. Создание доступно у мастерской Древних высот."
    for _, button in ipairs(voidForgeButtons) do button.Visible = visible end
    if visible then
        artifactsSlots.Position = UDim2.fromOffset(18, 250)
        artifactsList.Position = UDim2.fromOffset(14, 296)
        artifactsList.Size = UDim2.new(1, -28, 1, -310)
    else
        artifactsSlots.Position = UDim2.fromOffset(18, 146)
        artifactsList.Position = UDim2.fromOffset(14, 192)
        artifactsList.Size = UDim2.new(1, -28, 1, -206)
    end
end
player:GetAttributeChangedSignal("CurrentBiome"):Connect(updateVoidForgeButtons)
updateVoidForgeButtons()
artifactsButton.Activated:Connect(function()
    refreshArtifacts()
    artifactsPanel.Visible = true
end)
artifactsClose.Activated:Connect(function() artifactsPanel.Visible = false end)
artifactsCraft.Activated:Connect(function()
    local data = invokeInventory({ Action = "CraftArtifact" })
    if data then
        renderArtifacts(data)
        showNotice("Артефакт добавлен в коллекцию!")
    end
end)
player:GetAttributeChangedSignal("ProfileLoaded"):Connect(function()
    if artifactsPanel.Visible then refreshArtifacts() end
end)

-- Character equipment: four persistent slots, crafted at the Void Forge.
gearPanel = Instance.new("Frame")
gearPanel.Name = "GearEquipmentPanel"
gearPanel.AnchorPoint = Vector2.new(0.5, 0.5)
gearPanel.Position = UDim2.fromScale(0.5, 0.5)
gearPanel.Size = UDim2.new(0.92, 0, 0.82, 0)
gearPanel.BackgroundColor3 = Color3.fromRGB(29, 34, 57)
gearPanel.BorderSizePixel = 0
gearPanel.Visible = false
gearPanel.Parent = gui
addCorner(gearPanel, 18)
addStroke(gearPanel, Color3.fromRGB(157, 169, 232), 2)
local gearPanelSize = Instance.new("UISizeConstraint")
gearPanelSize.MinSize = Vector2.new(280, 350)
gearPanelSize.MaxSize = Vector2.new(540, 650)
gearPanelSize.Parent = gearPanel

local gearTitle = Instance.new("TextLabel")
gearTitle.BackgroundTransparency = 1
gearTitle.Position = UDim2.fromOffset(18, 12)
gearTitle.Size = UDim2.new(1, -76, 0, 30)
gearTitle.Font = Enum.Font.GothamBlack
gearTitle.Text = "ЭКИПИРОВКА ПУСТОТЫ"
gearTitle.TextColor3 = Color3.fromRGB(226, 229, 255)
gearTitle.TextSize = 17
gearTitle.TextXAlignment = Enum.TextXAlignment.Left
gearTitle.Parent = gearPanel

local gearClose = Instance.new("TextButton")
gearClose.Position = UDim2.new(1, -48, 0, 10)
gearClose.Size = UDim2.fromOffset(36, 36)
gearClose.BackgroundColor3 = Color3.fromRGB(143, 68, 88)
gearClose.Text = "×"
gearClose.TextColor3 = Color3.fromRGB(255, 255, 255)
gearClose.TextSize = 24
gearClose.Font = Enum.Font.GothamBold
gearClose.Parent = gearPanel
addCorner(gearClose, 10)

local gearHint = Instance.new("TextLabel")
gearHint.BackgroundTransparency = 1
gearHint.Position = UDim2.fromOffset(18, 48)
gearHint.Size = UDim2.new(1, -36, 0, 38)
gearHint.Font = Enum.Font.Gotham
gearHint.Text = "Четыре слота персонажа. Надетые предметы меняют характеристики и внешний вид."
gearHint.TextColor3 = Color3.fromRGB(190, 196, 224)
gearHint.TextSize = 11
gearHint.TextWrapped = true
gearHint.TextXAlignment = Enum.TextXAlignment.Left
gearHint.Parent = gearPanel

local gearCraftButtons = {}
local gearUpgradeButtons = {}
local function makeGearCraftButton(name, itemId, position, label, color)
    local button = Instance.new("TextButton")
    button.Name = name
    button.Position = position
    button.Size = UDim2.new(0.5, -22, 0, 42)
    button.BackgroundColor3 = color
    button.Text = label
    button.TextColor3 = Color3.fromRGB(250, 247, 255)
    button.TextSize = 9
    button.TextWrapped = true
    button.Font = Enum.Font.GothamBlack
    button.Visible = false
    button.Parent = gearPanel
    addCorner(button, 9)
    button.Activated:Connect(function()
        local remotes = ReplicatedStorage:FindFirstChild("NestRaidersRemotes")
        local remote = remotes and remotes:FindFirstChild("GearInventory")
        if not remote then showNotice("Система экипировки ещё загружается."); return end
        local ok, response = pcall(function() return remote:InvokeServer({ Action = "Craft", ItemId = itemId }) end)
        if not ok then showNotice("Не удалось связаться с кузницей."); return end
        if not response or response.Ok ~= true then
            showNotice(response and response.Message or "Не удалось создать предмет.")
            return
        end
        renderGear(response.Data)
        showNotice(response.Message or "Снаряжение создано!")
    end)
    table.insert(gearCraftButtons, button)
end

makeGearCraftButton("CraftRiftblade", "Riftblade", UDim2.fromOffset(16, 92),
    "КЛИНОК · 20 ОСКОЛКОВ · 8 КРИСТАЛЛОВ · 1 200", Color3.fromRGB(95, 78, 143))
makeGearCraftButton("CraftVoidplate", "Voidplate", UDim2.new(0.5, 6, 0, 92),
    "ДОСПЕХ · 28 ОСКОЛКОВ · 8 ПЕПЕЛЬНЫХ · 1 600", Color3.fromRGB(75, 88, 139))
makeGearCraftButton("CraftStarhelm", "Starhelm", UDim2.fromOffset(16, 140),
    "ШЛЕМ · 16 ОСКОЛКОВ · 8 ЛЕПЕСТКОВ · 900", Color3.fromRGB(132, 105, 73))
makeGearCraftButton("CraftNebulaCloak", "NebulaCloak", UDim2.new(0.5, 6, 0, 140),
    "ПЛАЩ · 24 ОСКОЛКА · 10 ДРЕВЕСИНЫ · 1 400", Color3.fromRGB(119, 78, 139))

local gearStats = Instance.new("TextLabel")
gearStats.BackgroundColor3 = Color3.fromRGB(41, 47, 76)
gearStats.BorderSizePixel = 0
gearStats.Position = UDim2.fromOffset(16, 190)
gearStats.Size = UDim2.new(1, -32, 0, 58)
gearStats.Font = Enum.Font.GothamBold
gearStats.Text = "ОРУЖИЕ · БРОНЯ · ШЛЕМ · АКСЕССУАР"
gearStats.TextColor3 = Color3.fromRGB(226, 220, 255)
gearStats.TextSize = 10
gearStats.TextWrapped = true
gearStats.Parent = gearPanel
addCorner(gearStats, 10)

local gearList = Instance.new("ScrollingFrame")
gearList.Name = "GearCollection"
gearList.Position = UDim2.fromOffset(14, 258)
gearList.Size = UDim2.new(1, -28, 1, -272)
gearList.BackgroundTransparency = 1
gearList.BorderSizePixel = 0
gearList.ScrollBarThickness = 5
gearList.AutomaticCanvasSize = Enum.AutomaticSize.Y
gearList.CanvasSize = UDim2.new()
gearList.Parent = gearPanel
local gearLayout = Instance.new("UIListLayout")
gearLayout.Padding = UDim.new(0, 8)
gearLayout.SortOrder = Enum.SortOrder.LayoutOrder
gearLayout.Parent = gearList

local function invokeGear(payload)
    local remotes = ReplicatedStorage:FindFirstChild("NestRaidersRemotes")
    local remote = remotes and remotes:FindFirstChild("GearInventory")
    if not remote then showNotice("Система экипировки ещё загружается."); return nil end
    local ok, response = pcall(function() return remote:InvokeServer(payload) end)
    if not ok or not response then showNotice("Не удалось получить данные экипировки."); return nil end
    if response.Ok ~= true then showNotice(response.Message or "Действие с экипировкой не выполнено."); return nil end
    return response.Data, response.Message
end

renderGear = function(data)
    gearUpgradeButtons = {}
    for _, child in ipairs(gearList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
    local stats = data and data.Stats or {}
    gearStats.Text = string.format(
        "СЛОТЫ: %d / 4%s\nУРОН +%d%% · ЗАЩИТА +%d%% · ЗДОРОВЬЕ +%d · СКОРОСТЬ +%d",
        stats.SetPieces or 0, stats.SetBonus and " · КОМПЛЕКТ АКТИВЕН" or "",
        math.floor((stats.DamageBonus or 0) * 100 + 0.5),
        math.floor((stats.DefenseBonus or 0) * 100 + 0.5),
        stats.MaxHealthBonus or 0, stats.WalkSpeedBonus or 0)
    local items = data and data.Items or {}
    if #items == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 70)
        empty.BackgroundTransparency = 1
        empty.Text = "Снаряжения пока нет. Создай первые предметы в Кузнице пустоты."
        empty.TextColor3 = Color3.fromRGB(195, 195, 218)
        empty.TextSize = 13
        empty.TextWrapped = true
        empty.Font = Enum.Font.GothamMedium
        empty.Parent = gearList
        return
    end
    local slotNames = { Weapon = "ОРУЖИЕ", Armor = "БРОНЯ", Helmet = "ШЛЕМ", Accessory = "АКСЕССУАР" }
    for index, item in ipairs(items) do
        local card = Instance.new("Frame")
        card.Name = "Gear_" .. tostring(item.InstanceId)
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 116)
        card.BackgroundColor3 = item.Equipped and Color3.fromRGB(58, 68, 103) or Color3.fromRGB(43, 48, 76)
        card.BorderSizePixel = 0
        card.Parent = gearList
        addCorner(card, 11)
        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(12, 8)
        name.Size = UDim2.new(1, -128, 0, 21)
        name.Font = Enum.Font.GothamBlack
        name.Text = item.Name .. " · " .. item.Rarity
        name.TextColor3 = item.Equipped and Color3.fromRGB(255, 224, 161) or Color3.fromRGB(232, 232, 255)
        name.TextSize = 12
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        name.Parent = card
        local detail = Instance.new("TextLabel")
        detail.BackgroundTransparency = 1
        detail.Position = UDim2.fromOffset(12, 32)
        detail.Size = UDim2.new(1, -132, 0, 78)
        detail.Font = Enum.Font.Gotham
        local upgradeCost = item.UpgradeCost
        local upgradeLine = upgradeCost
            and string.format("\nСлед. ур. %d: %d оск. · %d мат. · %d мон.",
                upgradeCost.NextLevel, upgradeCost.Starshard, upgradeCost.MaterialAmount, upgradeCost.Coins)
            or "\nМАКСИМАЛЬНЫЙ УРОВЕНЬ"
        detail.Text = slotNames[item.Slot] .. " · ур. " .. tostring(item.Level or 1) .. "/" .. tostring(item.MaxLevel or 5)
            .. " · " .. item.Description
            .. string.format("\nУрон +%d%% · Защита +%d%% · Здоровье +%d · Скорость +%d",
                math.floor((item.DamageBonus or 0) * 100 + 0.5),
                math.floor((item.DefenseBonus or 0) * 100 + 0.5),
                item.MaxHealthBonus or 0, item.WalkSpeedBonus or 0)
            .. upgradeLine
        detail.TextColor3 = Color3.fromRGB(190, 198, 222)
        detail.TextSize = 8
        detail.TextWrapped = true
        detail.TextXAlignment = Enum.TextXAlignment.Left
        detail.Parent = card
        local action = Instance.new("TextButton")
        action.AnchorPoint = Vector2.new(1, 0)
        action.Position = UDim2.new(1, -10, 0, 12)
        action.Size = UDim2.fromOffset(104, 32)
        action.BackgroundColor3 = item.Equipped and Color3.fromRGB(123, 82, 89) or Color3.fromRGB(83, 123, 111)
        action.Text = item.Equipped and "СНЯТЬ" or "НАДЕТЬ"
        action.TextColor3 = Color3.fromRGB(255, 255, 255)
        action.TextSize = 10
        action.Font = Enum.Font.GothamBlack
        action.Parent = card
        addCorner(action, 8)
        action.Activated:Connect(function()
            local updated = invokeGear({
                Action = item.Equipped and "Unequip" or "Equip",
                Slot = item.Slot, InstanceId = item.InstanceId,
            })
            if updated then renderGear(updated); showNotice(item.Equipped and "Предмет снят." or "Предмет надет.") end
        end)
        local upgrade = Instance.new("TextButton")
        upgrade.Name = "UpgradeGear"
        upgrade.AnchorPoint = Vector2.new(1, 0)
        upgrade.Position = UDim2.new(1, -10, 0, 56)
        upgrade.Size = UDim2.fromOffset(104, 32)
        upgrade.BackgroundColor3 = upgradeCost and Color3.fromRGB(105, 82, 153) or Color3.fromRGB(76, 80, 99)
        upgrade.Text = upgradeCost and "УЛУЧШИТЬ" or "МАКС. УР."
        upgrade.TextColor3 = Color3.fromRGB(255, 255, 255)
        upgrade.TextSize = 9
        upgrade.Font = Enum.Font.GothamBlack
        upgrade.AutoButtonColor = upgradeCost ~= nil
        upgrade.Active = upgradeCost ~= nil
        upgrade.Visible = player:GetAttribute("CurrentBiome") == "VoidFrontier"
        upgrade.Parent = card
        addCorner(upgrade, 8)
        table.insert(gearUpgradeButtons, upgrade)
        upgrade.Activated:Connect(function()
            if not upgradeCost then return end
            local updated, message = invokeGear({ Action = "Upgrade", InstanceId = item.InstanceId })
            if updated then renderGear(updated); showNotice(message or "Предмет улучшен.") end
        end)
    end
end

local function updateGearLayout()
    local inVoid = player:GetAttribute("CurrentBiome") == "VoidFrontier"
    for _, button in ipairs(gearCraftButtons) do button.Visible = inVoid end
    for _, button in ipairs(gearUpgradeButtons) do button.Visible = inVoid end
    if inVoid then
        gearStats.Position = UDim2.fromOffset(16, 190)
        gearList.Position = UDim2.fromOffset(14, 258)
        gearList.Size = UDim2.new(1, -28, 1, -272)
        gearHint.Text = "Кузница пустоты: создавай и улучшай экипировку до V уровня. Материалы списываются только после полной проверки."
    else
        gearStats.Position = UDim2.fromOffset(16, 96)
        gearList.Position = UDim2.fromOffset(14, 164)
        gearList.Size = UDim2.new(1, -28, 1, -178)
        gearHint.Text = "Четыре слота персонажа. Уровни экипировки усиливают характеристики. Крафт и улучшение доступны у Кузницы пустоты."
    end
end

local function refreshGear()
    local data = invokeGear({ Action = "Get" })
    if data then renderGear(data) end
end

gearClose.Activated:Connect(function() gearPanel.Visible = false end)
gearButton.Activated:Connect(function()
    updateGearLayout()
    refreshGear()
    gearPanel.Visible = true
end)
player:GetAttributeChangedSignal("CurrentBiome"):Connect(updateGearLayout)
player:GetAttributeChangedSignal("ProfileLoaded"):Connect(function()
    if gearPanel.Visible then refreshGear() end
end)
updateGearLayout()

ProximityPromptService.PromptTriggered:Connect(function(prompt)
    if prompt and prompt.Name == "OpenVoidForgePrompt"
        and player:GetAttribute("CurrentBiome") == "VoidFrontier" then
        updateGearLayout()
        refreshGear()
        gearPanel.Visible = true
        showNotice("Кузница пустоты открыта. Здесь можно создать экипировку.")
    end
end)
-- Keep panels mutually exclusive regardless of which gameplay action opens them.
-- Picker is the sole nested dialog and retains its companion display underneath.
local modalPanels = {
    shopPanel, nestPanel, displayPanel, buildPanel, visitPanel,
    profilePanel, contestPanel, decorPanel, pickerPanel, bookPanel, inventoryPanel, materialsPanel, artifactsPanel, gearPanel, raidPanel,
}
local closingOtherPanels = false
local closeAllButton = Instance.new("TextButton")
closeAllButton.Name = "CloseAllWindows"
closeAllButton.AnchorPoint = Vector2.new(1, 0)
closeAllButton.Position = UDim2.new(1, -12, 0, 12)
closeAllButton.Size = UDim2.fromOffset(132, 40)
closeAllButton.BackgroundColor3 = Color3.fromRGB(143, 68, 68)
closeAllButton.TextColor3 = Color3.fromRGB(255, 255, 255)
closeAllButton.Font = Enum.Font.GothamBold
closeAllButton.TextSize = 13
closeAllButton.Text = "ЗАКРЫТЬ ВСЁ"
closeAllButton.ZIndex = 50
closeAllButton.Visible = false
closeAllButton.Parent = gui
addCorner(closeAllButton, 10)

local function updateCloseAllButton()
    local anyVisible = false
    for _, modal in ipairs(modalPanels) do
        if modal.Visible then
            anyVisible = true
            break
        end
    end
    closeAllButton.Visible = anyVisible
end

for _, modal in ipairs(modalPanels) do
    modal:GetPropertyChangedSignal("Visible"):Connect(function()
        if closingOtherPanels then return end
        closingOtherPanels = true
        if modal.Visible then
            setNavigationOpen(false)
            for _, other in ipairs(modalPanels) do
                if other ~= modal and not (modal == pickerPanel and other == displayPanel) then
                    other.Visible = false
                end
            end
        end
        closingOtherPanels = false
        updateCloseAllButton()
    end)
end

closeAllButton.Activated:Connect(function()
    closingOtherPanels = true
    for _, modal in ipairs(modalPanels) do modal.Visible = false end
    closingOtherPanels = false
    updateCloseAllButton()
end)

-- Escape closes ordinary panels. Placement editors keep their own Escape behavior.
UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed or input.KeyCode ~= Enum.KeyCode.Escape then return end
    if buildHint.Visible or dragHint.Visible then return end
    if pickerPanel.Visible then
        pickerPanel.Visible = false
        return
    end
    if closeAllButton.Visible then
        closingOtherPanels = true
        for _, modal in ipairs(modalPanels) do modal.Visible = false end
        closingOtherPanels = false
        updateCloseAllButton()
    end
end)

showNotice = function(message)
    local notice = gui:FindFirstChild("Notice")
    if not notice then
        notice = Instance.new("TextLabel")
        notice.Name = "Notice"
        notice.AnchorPoint = Vector2.new(0.5, 0)
        notice.Position = UDim2.new(0.5, 0, 0, 28)
        notice.Size = UDim2.fromOffset(420, 44)
        notice.BackgroundColor3 = Color3.fromRGB(36, 65, 73)
        notice.BackgroundTransparency = 0.08
        notice.TextColor3 = Color3.fromRGB(255, 245, 220)
        notice.Font = Enum.Font.GothamBold
        notice.TextSize = 16
        notice.Visible = false
        notice.Parent = gui
        addCorner(notice, 12)
    end
    notice.Text = message
    notice.Visible = true
    task.delay(2.5, function()
        if notice.Parent and notice.Text == message then notice.Visible = false end
    end)
end

invokeInventory = function(payload)
    local success, response = pcall(function()
        return inventoryRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться с сервером.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Не удалось выполнить действие.")
        return nil
    end
    return response.Data, response.Message
end

local selectedBreedingId = nil
local selectedBreedingPartnerId = nil

local companionRarityColors = {
    ["Обычный"] = Color3.fromRGB(112, 151, 132),
    ["Необычный"] = Color3.fromRGB(83, 163, 154),
    ["Редкий"] = Color3.fromRGB(105, 145, 216),
    ["Эпический"] = Color3.fromRGB(169, 116, 207),
    ["Легендарный"] = Color3.fromRGB(220, 170, 87),
    ["Мифический"] = Color3.fromRGB(216, 112, 139),
}

local function addPetPortraitShape(parent, name, x, y, width, height, color, rotation, radius)
    local shape = Instance.new("Frame")
    shape.Name = name
    shape.AnchorPoint = Vector2.new(0.5, 0.5)
    shape.Position = UDim2.fromOffset(x, y)
    shape.Size = UDim2.fromOffset(width, height)
    shape.Rotation = rotation or 0
    shape.BackgroundColor3 = color
    shape.BorderSizePixel = 0
    shape.ZIndex = parent.ZIndex + 1
    shape.Parent = parent
    local corner = Instance.new("UICorner")
    corner.CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0)
    corner.Parent = shape
    return shape
end

local function drawCompanionPortrait(parent, companion, rarityColor)
    local id = string.lower(tostring(companion.Id or ""))
    local bodyColor = Color3.fromRGB(247, 231, 196)
    local accentColor = Color3.fromRGB(255, 247, 224)
    if string.find(id, "frost") or string.find(id, "snow") or string.find(id, "glacier") then
        bodyColor = Color3.fromRGB(195, 229, 244)
        accentColor = Color3.fromRGB(240, 251, 255)
    elseif string.find(id, "cinder") or string.find(id, "magma") or string.find(id, "ash") then
        bodyColor = Color3.fromRGB(238, 170, 112)
        accentColor = Color3.fromRGB(255, 226, 173)
    elseif string.find(id, "crystal") or string.find(id, "prism") or string.find(id, "heart") then
        bodyColor = Color3.fromRGB(221, 202, 250)
        accentColor = Color3.fromRGB(247, 237, 255)
    elseif string.find(id, "ancient") or string.find(id, "root") or string.find(id, "moss") then
        bodyColor = Color3.fromRGB(183, 218, 157)
        accentColor = Color3.fromRGB(234, 247, 205)
    end

    local isTurtle = string.find(id, "turtle") or string.find(id, "shell")
    local isWinged = string.find(id, "dragon") or string.find(id, "whelp")
        or string.find(id, "owl") or string.find(id, "phoenix")
        or string.find(id, "moth") or string.find(id, "bat")
        or string.find(id, "bird") or string.find(id, "serpent")
    local isDeer = string.find(id, "deer") or string.find(id, "stag")
    if isTurtle then
        addPetPortraitShape(parent, "PetShell", 34, 39, 39, 29, Color3.fromRGB(73, 128, 103), 0, 12)
        addPetPortraitShape(parent, "PetShellMark", 34, 39, 24, 17, Color3.fromRGB(115, 174, 129), 45, 5)
        addPetPortraitShape(parent, "PetHead", 52, 29, 17, 17, bodyColor)
        addPetPortraitShape(parent, "PetLegA", 20, 53, 10, 8, bodyColor)
        addPetPortraitShape(parent, "PetLegB", 46, 55, 10, 8, bodyColor)
    elseif isWinged then
        addPetPortraitShape(parent, "PetWingA", 16, 38, 15, 24, rarityColor, -28, 7)
        addPetPortraitShape(parent, "PetWingB", 52, 38, 15, 24, rarityColor, 28, 7)
        addPetPortraitShape(parent, "PetHead", 34, 37, 31, 29, bodyColor)
        addPetPortraitShape(parent, "PetEarA", 23, 20, 10, 17, accentColor, -22, 4)
        addPetPortraitShape(parent, "PetEarB", 45, 20, 10, 17, accentColor, 22, 4)
    elseif isDeer then
        addPetPortraitShape(parent, "PetAntlerA", 23, 20, 4, 20, accentColor, -25)
        addPetPortraitShape(parent, "PetAntlerB", 45, 20, 4, 20, accentColor, 25)
        addPetPortraitShape(parent, "PetHead", 34, 39, 30, 29, bodyColor)
        addPetPortraitShape(parent, "PetEarA", 20, 33, 10, 7, accentColor, -25)
        addPetPortraitShape(parent, "PetEarB", 48, 33, 10, 7, accentColor, 25)
    else
        addPetPortraitShape(parent, "PetEarA", 23, 25, 16, 18, bodyColor, -16, 4)
        addPetPortraitShape(parent, "PetEarB", 45, 25, 16, 18, bodyColor, 16, 4)
        addPetPortraitShape(parent, "PetEarInnerA", 23, 27, 7, 10, accentColor, -16, 3)
        addPetPortraitShape(parent, "PetEarInnerB", 45, 27, 7, 10, accentColor, 16, 3)
        addPetPortraitShape(parent, "PetHead", 34, 40, 35, 32, bodyColor)
    end
    addPetPortraitShape(parent, "PetEyeA", 28, 39, 4, 5, Color3.fromRGB(48, 54, 61))
    addPetPortraitShape(parent, "PetEyeB", 41, 39, 4, 5, Color3.fromRGB(48, 54, 61))
    addPetPortraitShape(parent, "PetMuzzle", 35, 49, 11, 7, accentColor)
    addPetPortraitShape(parent, "PetNose", 35, 47, 4, 3, Color3.fromRGB(98, 75, 75))
    addPetPortraitShape(parent, "PetSparkle", 55, 13, 6, 6, Color3.fromRGB(255, 247, 204), 45)
end

local function renderInventory(data)
    for _, child in ipairs(list:GetChildren()) do
        if child:IsA("Frame") or child == emptyLabel then
            if child ~= emptyLabel then child:Destroy() end
        end
    end

    if not data then return end
    local companions = data.Companions or {}
    inventorySummary.Text = string.format("В КОМАНДЕ · %d / %d     ВСЕГО · %d",
        data.ActiveCount or 0, data.MaxActive or 3, #companions)
    local eggs = data.Eggs or {}
    local breedingEggs = {}
    local regularEggCount = 0
    for _, egg in ipairs(eggs) do
        if egg.Origin == "Breeding" then
            table.insert(breedingEggs, egg)
        else
            regularEggCount += 1
        end
    end
    if #breedingEggs > 0 then
        local nextEgg = breedingEggs[1]
        local remaining = math.max(0, nextEgg.ReadyIn or 0)
        local timeText = remaining > 0
            and string.format("%d:%02d", math.floor(remaining / 60), remaining % 60)
            or "ГОТОВО К ВЫЛУПЛЕНИЮ"
        incubatorSummary.Text = string.format("ИНКУБАТОР · %d яиц потомства · %s · %s",
            #breedingEggs, timeText, nextEgg.OffspringName or "Неизвестный вид")
        if nextEgg.GeneticTrait then
            incubatorSummary.Text ..= " · " .. nextEgg.GeneticTrait
        end
    else
        incubatorSummary.Text = string.format("ИНКУБАТОР · Обычных яиц: %d · Яиц потомства: 0", regularEggCount)
    end
    emptyLabel.Visible = #companions == 0

    for index, companion in ipairs(companions) do
        local level = tonumber(companion.Level) or 1
        local hasAbility = companion.Ability ~= nil
        local canBreed = level >= 7
        local cardHeight = 176 + (hasAbility and 32 or 0) + (canBreed and 32 or 0)
        local rarityColor = companionRarityColors[companion.Rarity or "Обычный"] or companionRarityColors["Обычный"]

        local card = Instance.new("Frame")
        card.Name = "CompanionCard"
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, cardHeight)
        card.BackgroundColor3 = Color3.fromRGB(39, 58, 66)
        card.BorderSizePixel = 0
        card.Parent = list
        addCorner(card, 15)
        addStroke(card, rarityColor, 1.2)
        local cardGradient = Instance.new("UIGradient")
        cardGradient.Color = ColorSequence.new(
            Color3.fromRGB(52, 76, 79),
            Color3.fromRGB(32, 48, 60)
        )
        cardGradient.Rotation = 90
        cardGradient.Parent = card

        local portrait = Instance.new("Frame")
        portrait.Name = "PetPortrait"
        portrait.Position = UDim2.fromOffset(12, 12)
        portrait.Size = UDim2.fromOffset(66, 66)
        portrait.BackgroundColor3 = rarityColor
        portrait.BorderSizePixel = 0
        portrait.ZIndex = card.ZIndex + 1
        portrait.Parent = card
        addCorner(portrait, 15)
        addStroke(portrait, Color3.fromRGB(239, 238, 218), 1)
        local portraitGradient = Instance.new("UIGradient")
        portraitGradient.Color = ColorSequence.new(rarityColor, Color3.fromRGB(37, 48, 65))
        portraitGradient.Rotation = 90
        portraitGradient.Parent = portrait
        drawCompanionPortrait(portrait, companion, rarityColor)

        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(90, 10)
        name.Size = UDim2.new(1, -102, 0, 22)
        name.Font = Enum.Font.GothamBlack
        name.Text = companion.Name or companion.Id or "Питомец"
        name.TextColor3 = Color3.fromRGB(255, 239, 198)
        name.TextSize = 14
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        name.Parent = card

        local rarityPill = Instance.new("Frame")
        rarityPill.Name = "RarityPill"
        rarityPill.Position = UDim2.fromOffset(90, 35)
        rarityPill.Size = UDim2.fromOffset(124, 17)
        rarityPill.BackgroundColor3 = rarityColor
        rarityPill.BackgroundTransparency = 0.18
        rarityPill.BorderSizePixel = 0
        rarityPill.Parent = card
        addCorner(rarityPill, 7)

        local rarityLabel = Instance.new("TextLabel")
        rarityLabel.BackgroundTransparency = 1
        rarityLabel.Position = UDim2.fromOffset(6, 0)
        rarityLabel.Size = UDim2.new(1, -12, 1, 0)
        rarityLabel.Font = Enum.Font.GothamBold
        rarityLabel.Text = string.upper(companion.Rarity or "ОБЫЧНЫЙ")
            .. "  " .. string.rep("★", math.clamp(tonumber(companion.Stars) or 1, 1, 3))
        rarityLabel.TextColor3 = Color3.fromRGB(255, 255, 250)
        rarityLabel.TextSize = 8
        rarityLabel.TextXAlignment = Enum.TextXAlignment.Left
        rarityLabel.TextTruncate = Enum.TextTruncate.AtEnd
        rarityLabel.Parent = rarityPill

        local trait = companion.GeneticTrait or { Name = "Естественный" }
        local traitBonus = math.floor((tonumber(trait.IncomeBonus) or 0) * 100 + 0.5)
        local details = Instance.new("TextLabel")
        details.Name = "PetDetails"
        details.BackgroundTransparency = 1
        details.Position = UDim2.fromOffset(90, 56)
        details.Size = UDim2.new(1, -102, 0, 33)
        details.Font = Enum.Font.GothamMedium
        details.Text = string.format("УР. %d · %s\n%s +%d%% · %d мон./10 сек.",
            level, companion.GrowthStage or "Малыш",
            trait.Name or "Естественный", traitBonus, companion.Income or 0)
        if companion.Origin == "Breeding" then
            details.Text ..= "\nПотомство: " .. table.concat(companion.ParentNames or {}, " + ")
        end
        details.TextColor3 = Color3.fromRGB(205, 220, 211)
        details.TextSize = 9
        details.TextWrapped = true
        details.TextXAlignment = Enum.TextXAlignment.Left
        details.Parent = card

        local xpTrack = Instance.new("Frame")
        xpTrack.Name = "GrowthXPTrack"
        xpTrack.Position = UDim2.fromOffset(90, 92)
        xpTrack.Size = UDim2.new(1, -102, 0, 6)
        xpTrack.BackgroundColor3 = Color3.fromRGB(24, 36, 43)
        xpTrack.BorderSizePixel = 0
        xpTrack.Parent = card
        addCorner(xpTrack, 3)

        local xpGoal = tonumber(companion.GrowthXPToNext) or 0
        local xpCurrent = tonumber(companion.GrowthXP) or 0
        local xpProgress = xpGoal > 0 and math.clamp(xpCurrent / xpGoal, 0, 1) or 1
        local xpFill = Instance.new("Frame")
        xpFill.Name = "GrowthXPFill"
        xpFill.Size = UDim2.new(xpProgress, 0, 1, 0)
        xpFill.BackgroundColor3 = Color3.fromRGB(129, 211, 151)
        xpFill.BorderSizePixel = 0
        xpFill.Parent = xpTrack
        addCorner(xpFill, 3)

        local action = Instance.new("TextButton")
        action.Name = "EquipButton"
        action.Position = UDim2.fromOffset(12, 104)
        action.Size = UDim2.new(1, -24, 0, 30)
        action.BackgroundColor3 = companion.Equipped and Color3.fromRGB(125, 91, 70) or Color3.fromRGB(65, 143, 105)
        action.Text = companion.Equipped and "УБРАТЬ ИЗ КОМАНДЫ" or "ВЫСТАВИТЬ В КОМАНДУ"
        action.TextColor3 = Color3.fromRGB(255, 255, 245)
        action.TextSize = 10
        action.Font = Enum.Font.GothamBlack
        action.Parent = card
        addCorner(action, 9)
        addStroke(action, companion.Equipped and Color3.fromRGB(227, 177, 132) or Color3.fromRGB(143, 222, 165), 1)

        local mergeButton = Instance.new("TextButton")
        mergeButton.Name = "MergeButton"
        mergeButton.Position = UDim2.fromOffset(12, 140)
        mergeButton.Size = UDim2.new(0.5, -18, 0, 28)
        mergeButton.BackgroundColor3 = Color3.fromRGB(127, 91, 174)
        mergeButton.Text = "СЛИЯТЬ ×3"
        mergeButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        mergeButton.TextSize = 10
        mergeButton.Font = Enum.Font.GothamBlack
        mergeButton.Visible = (companion.MergeCount or 0) >= 3 and (companion.Stars or 1) < 3
        mergeButton.Parent = card
        addCorner(mergeButton, 8)

        local mergeArmed = false
        mergeButton.Activated:Connect(function()
            if not mergeArmed then
                mergeArmed = true
                mergeButton.Text = "ТОЧНО? −2"
                mergeButton.BackgroundColor3 = Color3.fromRGB(166, 104, 75)
                return
            end
            mergeButton.Active = false
            mergeButton.Text = "СЛИЯНИЕ..."
            local updated = invokeInventory({
                Action = "Merge",
                InstanceId = companion.InstanceId,
            })
            if updated then
                renderInventory(updated)
            else
                mergeButton.Active = true
                mergeButton.Text = "СЛИЯТЬ ×3"
                mergeButton.BackgroundColor3 = Color3.fromRGB(127, 91, 174)
                mergeArmed = false
            end
        end)

        local trainButton = Instance.new("TextButton")
        trainButton.Name = "TrainButton"
        trainButton.Position = UDim2.new(0.5, 2, 0, 140)
        trainButton.Size = UDim2.new(0.5, -14, 0, 28)
        trainButton.BackgroundColor3 = Color3.fromRGB(66, 137, 151)
        trainButton.Text = (level >= 10 and "МАКС. УРОВЕНЬ")
            or ("ТРЕНИРОВКА · " .. tostring(companion.TrainCost or 0) .. " мон.")
        trainButton.TextColor3 = Color3.fromRGB(255, 255, 255)
        trainButton.TextSize = 8
        trainButton.Font = Enum.Font.GothamBlack
        trainButton.TextTruncate = Enum.TextTruncate.AtEnd
        trainButton.Parent = card
        trainButton.Active = level < 10
        addCorner(trainButton, 8)
        trainButton.Activated:Connect(function()
            if level >= 10 then return end
            trainButton.Active = false
            trainButton.Text = "ТРЕНИРОВКА..."
            local updated = invokeInventory({
                Action = "Train",
                InstanceId = companion.InstanceId,
            })
            if updated then
                renderInventory(updated)
            else
                trainButton.Active = true
                trainButton.Text = "ТРЕНИРОВКА · " .. tostring(companion.TrainCost or 0) .. " мон."
            end
        end)

        if companion.Ability then
            local ability = companion.Ability
            local abilityButton = Instance.new("TextButton")
            abilityButton.Name = "AbilityButton"
            abilityButton.Position = UDim2.fromOffset(12, 174)
            abilityButton.Size = UDim2.new(1, -24, 0, 26)
            abilityButton.BackgroundColor3 = ability.Unlocked and (ability.ReadyIn or 0) <= 0
                and Color3.fromRGB(111, 133, 73) or Color3.fromRGB(75, 87, 96)
            abilityButton.TextColor3 = Color3.fromRGB(255, 255, 245)
            abilityButton.TextSize = 9
            abilityButton.Font = Enum.Font.GothamBlack
            abilityButton.TextTruncate = Enum.TextTruncate.AtEnd
            if not ability.Unlocked then
                abilityButton.Text = (ability.Name or "СПОСОБНОСТЬ") .. " · УР. " .. tostring(ability.UnlockLevel or 7)
            elseif (ability.ReadyIn or 0) > 0 then
                abilityButton.Text = (ability.Name or "СПОСОБНОСТЬ") .. " · " .. tostring(ability.ReadyIn) .. " СЕК."
            else
                abilityButton.Text = "✦ " .. (ability.Name or "СПОСОБНОСТЬ") .. " · ИСПОЛЬЗОВАТЬ"
            end
            abilityButton.Active = ability.Unlocked == true and (ability.ReadyIn or 0) <= 0 and companion.Equipped == true
            abilityButton.Parent = card
            addCorner(abilityButton, 8)
            abilityButton.Activated:Connect(function()
                if not abilityButton.Active then return end
                abilityButton.Active = false
                abilityButton.Text = "АКТИВАЦИЯ..."
                local updated = invokeInventory({
                    Action = "UseAbility",
                    InstanceId = companion.InstanceId,
                })
                if updated then
                    renderInventory(updated)
                else
                    abilityButton.Active = true
                    abilityButton.Text = "✦ " .. (ability.Name or "СПОСОБНОСТЬ") .. " · ИСПОЛЬЗОВАТЬ"
                end
            end)
        end

        if (companion.Level or 1) >= 7 then
            local breedButton = Instance.new("TextButton")
            breedButton.Name = "BreedButton"
            breedButton.Position = UDim2.fromOffset(12, companion.Ability and 206 or 174)
            breedButton.Size = UDim2.new(1, -24, 0, 26)
            breedButton.BackgroundColor3 = selectedBreedingId == companion.InstanceId
                and Color3.fromRGB(166, 104, 75) or Color3.fromRGB(111, 101, 151)
            breedButton.TextColor3 = Color3.fromRGB(255, 255, 255)
            breedButton.TextSize = 9
            breedButton.Font = Enum.Font.GothamBlack
            breedButton.TextTruncate = Enum.TextTruncate.AtEnd
            if (companion.BreedReadyIn or 0) > 0 then
                breedButton.Text = "РАЗВЕДЕНИЕ · " .. tostring(companion.BreedReadyIn) .. " СЕК."
                breedButton.Active = false
            elseif selectedBreedingPartnerId == companion.InstanceId then
                breedButton.Text = "ПОДТВЕРДИТЬ РАЗВЕДЕНИЕ"
            elseif selectedBreedingId == companion.InstanceId then
                breedButton.Text = "ВЫБРАН · ВЫБРАТЬ ДРУГОГО"
            else
                breedButton.Text = "♥ " .. (selectedBreedingId and "ВЫБРАТЬ В ПАРУ" or "ВЫБРАТЬ ДЛЯ РАЗВЕДЕНИЯ")
            end
            breedButton.Parent = card
            addCorner(breedButton, 8)
            breedButton.Activated:Connect(function()
                if (companion.BreedReadyIn or 0) > 0 then return end
                if not selectedBreedingId then
                    selectedBreedingId = companion.InstanceId
                    selectedBreedingPartnerId = nil
                    renderInventory(data)
                    return
                end
                if selectedBreedingId == companion.InstanceId then
                    selectedBreedingId = nil
                    selectedBreedingPartnerId = nil
                    renderInventory(data)
                    return
                end
                if selectedBreedingPartnerId ~= companion.InstanceId then
                    selectedBreedingPartnerId = companion.InstanceId
                    renderInventory(data)
                    return
                end
                breedButton.Active = false
                breedButton.Text = "РАЗВЕДЕНИЕ..."
                local updated = invokeInventory({
                    Action = "Breed",
                    InstanceId = selectedBreedingId,
                    PartnerInstanceId = selectedBreedingPartnerId,
                })
                if updated then
                    selectedBreedingId = nil
                    selectedBreedingPartnerId = nil
                    renderInventory(updated)
                else
                    breedButton.Active = true
                    breedButton.Text = "ПОДТВЕРДИТЬ РАЗВЕДЕНИЕ"
                end
            end)
        end

        action.Activated:Connect(function()
            action.Active = false
            local updated = invokeInventory({
                Action = companion.Equipped and "Unequip" or "Equip",
                InstanceId = companion.InstanceId,
            })
            if updated then renderInventory(updated) end
        end)
    end
end

local function invokeShop(payload)
    local success, response = pcall(function()
        return shopRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться с магазином.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Покупка не выполнена.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response.Data
end

local eggBiomeColors = {
    Meadow = Color3.fromRGB(229, 193, 93),
    EmeraldWilds = Color3.fromRGB(99, 190, 127),
    FrostHighlands = Color3.fromRGB(130, 201, 232),
    Emberlands = Color3.fromRGB(225, 119, 69),
    CrystalRealm = Color3.fromRGB(170, 133, 231),
    AncientHeights = Color3.fromRGB(198, 174, 107),
}
local eggRarityColors = {
    ["Обычное"] = Color3.fromRGB(121, 159, 132),
    ["Необычное"] = Color3.fromRGB(83, 168, 145),
    ["Редкое"] = Color3.fromRGB(100, 151, 218),
    ["Эпическое"] = Color3.fromRGB(166, 117, 209),
    ["Легендарное"] = Color3.fromRGB(218, 169, 91),
    ["Мифическое"] = Color3.fromRGB(219, 116, 143),
}

local function drawEggShopPortrait(parent, item, accent)
    local body = addPetPortraitShape(parent, "EggShell", 36, 39, 29, 41,
        Color3.fromRGB(255, 241, 205), -7, 15)
    addStroke(body, accent, 1.5)
    local shellGradient = Instance.new("UIGradient")
    shellGradient.Color = ColorSequence.new(Color3.fromRGB(255, 250, 229), accent)
    shellGradient.Rotation = 90
    shellGradient.Parent = body
    addPetPortraitShape(parent, "EggBand", 36, 40, 31, 7, accent, -7, 4)
    addPetPortraitShape(parent, "EggBandHighlight", 36, 38, 28, 2, Color3.fromRGB(255, 255, 242), -7, 2)
    addPetPortraitShape(parent, "EggRuneA", 27, 25, 5, 5, Color3.fromRGB(255, 255, 237), 45)
    addPetPortraitShape(parent, "EggRuneB", 47, 49, 4, 4, Color3.fromRGB(255, 255, 237), 45)
    addPetPortraitShape(parent, "EggSparkleA", 55, 13, 7, 7, Color3.fromRGB(255, 245, 197), 45)
    addPetPortraitShape(parent, "EggSparkleB", 15, 58, 4, 4, Color3.fromRGB(255, 245, 197), 45)
end

local function formatEggChance(value)
    local chance = math.max(0, tonumber(value) or 0)
    return chance < 10 and string.format("%.1f%%", chance) or string.format("%.0f%%", chance)
end

local function renderShop(data)
    if not data then return end
    shopBalance.Text = string.format("МОНЕТЫ  ·  %s       ЯЙЦА В СУМКЕ  ·  %d / %d",
        tostring(data.Coins or 0), data.EggCount or 0, data.EggCapacity or 20)
    for _, child in ipairs(shopList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for index, item in ipairs(data.Items or {}) do
        local rarityColor = eggRarityColors[item.Rarity or "Обычное"] or eggRarityColors["Обычное"]
        local biomeColor = eggBiomeColors[item.BiomeId] or rarityColor
        local card = Instance.new("Frame")
        card.Name = "EggShopCard_" .. tostring(item.Id)
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 238)
        card.BackgroundColor3 = Color3.fromRGB(40, 58, 67)
        card.BackgroundTransparency = item.Unlocked and 0.02 or 0.16
        card.BorderSizePixel = 0
        card.Parent = shopList
        addCorner(card, 15)
        addStroke(card, rarityColor, item.Unlocked and 1.4 or 1)
        local cardGradient = Instance.new("UIGradient")
        cardGradient.Color = ColorSequence.new(
            item.Unlocked and Color3.fromRGB(54, 76, 78) or Color3.fromRGB(55, 60, 69),
            Color3.fromRGB(29, 43, 55)
        )
        cardGradient.Rotation = 90
        cardGradient.Parent = card

        local portrait = Instance.new("Frame")
        portrait.Name = "EggPortrait"
        portrait.Position = UDim2.fromOffset(12, 13)
        portrait.Size = UDim2.fromOffset(72, 78)
        portrait.BackgroundColor3 = biomeColor
        portrait.BackgroundTransparency = item.Unlocked and 0.05 or 0.45
        portrait.BorderSizePixel = 0
        portrait.Parent = card
        addCorner(portrait, 15)
        addStroke(portrait, rarityColor, 1)
        local portraitGradient = Instance.new("UIGradient")
        portraitGradient.Color = ColorSequence.new(biomeColor, Color3.fromRGB(35, 47, 62))
        portraitGradient.Rotation = 90
        portraitGradient.Parent = portrait
        drawEggShopPortrait(portrait, item, biomeColor)

        local name = Instance.new("TextLabel")
        name.Name = "EggName"
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(94, 11)
        name.Size = UDim2.new(1, -106, 0, 23)
        name.Font = Enum.Font.GothamBlack
        name.Text = item.Name or "Яйцо"
        name.TextColor3 = Color3.fromRGB(255, 237, 197)
        name.TextSize = 13
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        name.Parent = card

        local rarityPill = Instance.new("Frame")
        rarityPill.Name = "EggRarityPill"
        rarityPill.Position = UDim2.fromOffset(94, 38)
        rarityPill.Size = UDim2.fromOffset(118, 18)
        rarityPill.BackgroundColor3 = rarityColor
        rarityPill.BackgroundTransparency = 0.12
        rarityPill.BorderSizePixel = 0
        rarityPill.Parent = card
        addCorner(rarityPill, 7)
        local rarityText = Instance.new("TextLabel")
        rarityText.BackgroundTransparency = 1
        rarityText.Position = UDim2.fromOffset(6, 0)
        rarityText.Size = UDim2.new(1, -12, 1, 0)
        rarityText.Font = Enum.Font.GothamBlack
        rarityText.Text = string.upper(item.Rarity or "ОБЫЧНОЕ")
        rarityText.TextColor3 = Color3.fromRGB(255, 255, 249)
        rarityText.TextSize = 8
        rarityText.TextXAlignment = Enum.TextXAlignment.Left
        rarityText.Parent = rarityPill

        local biome = Instance.new("TextLabel")
        biome.BackgroundTransparency = 1
        biome.Position = UDim2.fromOffset(94, 60)
        biome.Size = UDim2.new(1, -106, 0, 16)
        biome.Font = Enum.Font.GothamBold
        biome.Text = string.upper(item.BiomeName or "БИОМ")
        biome.TextColor3 = biomeColor
        biome.TextSize = 8
        biome.TextXAlignment = Enum.TextXAlignment.Left
        biome.TextTruncate = Enum.TextTruncate.AtEnd
        biome.Parent = card

        local description = Instance.new("TextLabel")
        description.BackgroundTransparency = 1
        description.Position = UDim2.fromOffset(94, 78)
        description.Size = UDim2.new(1, -106, 0, 28)
        description.Font = Enum.Font.GothamMedium
        description.Text = item.Description or ""
        description.TextColor3 = Color3.fromRGB(198, 216, 205)
        description.TextSize = 8
        description.TextWrapped = true
        description.TextXAlignment = Enum.TextXAlignment.Left
        description.TextYAlignment = Enum.TextYAlignment.Top
        description.Parent = card

        local oddsHeader = Instance.new("TextLabel")
        oddsHeader.Name = "OddsHeader"
        oddsHeader.BackgroundTransparency = 1
        oddsHeader.Position = UDim2.fromOffset(14, 108)
        oddsHeader.Size = UDim2.new(1, -28, 0, 15)
        oddsHeader.Font = Enum.Font.GothamBlack
        oddsHeader.Text = "ВОЗМОЖНЫЕ ПИТОМЦЫ"
        oddsHeader.TextColor3 = Color3.fromRGB(192, 209, 196)
        oddsHeader.TextSize = 8
        oddsHeader.TextXAlignment = Enum.TextXAlignment.Left
        oddsHeader.Parent = card

        for oddsIndex, outcome in ipairs(item.Odds or {}) do
            if oddsIndex <= 3 then
                local rowY = 126 + (oddsIndex - 1) * 17
                local outcomeColor = eggRarityColors[outcome.Rarity or "Обычное"] or rarityColor
                local dot = Instance.new("Frame")
                dot.Name = "OddsRarityDot"
                dot.Position = UDim2.fromOffset(16, rowY + 5)
                dot.Size = UDim2.fromOffset(6, 6)
                dot.BackgroundColor3 = outcomeColor
                dot.BorderSizePixel = 0
                dot.Parent = card
                addCorner(dot, 3)

                local outcomeText = Instance.new("TextLabel")
                outcomeText.Name = "Odds_" .. tostring(oddsIndex)
                outcomeText.BackgroundTransparency = 1
                outcomeText.Position = UDim2.fromOffset(29, rowY)
                outcomeText.Size = UDim2.new(1, -43, 0, 16)
                outcomeText.Font = Enum.Font.GothamMedium
                local chanceText = formatEggChance(outcome.Chance)
                local baseChance = tonumber(outcome.BaseChance)
                if baseChance and math.abs(baseChance - (tonumber(outcome.Chance) or 0)) > 0.05 then
                    chanceText ..= " · база " .. formatEggChance(baseChance)
                end
                outcomeText.Text = tostring(outcome.Name or "Неизвестный вид") .. "  ·  " .. chanceText
                outcomeText.TextColor3 = Color3.fromRGB(223, 231, 216)
                outcomeText.TextSize = 9
                outcomeText.TextXAlignment = Enum.TextXAlignment.Left
                outcomeText.TextTruncate = Enum.TextTruncate.AtEnd
                outcomeText.Parent = card
            end
        end

        local status = Instance.new("TextLabel")
        status.Name = "BuyStatus"
        status.BackgroundTransparency = 1
        status.Position = UDim2.fromOffset(13, 195)
        status.Size = UDim2.new(1, -164, 0, 32)
        status.Font = Enum.Font.GothamBold
        status.Text = item.BuyBlockReason or "ДОСТУПНО К ПОКУПКЕ"
        status.TextColor3 = item.Unlocked and Color3.fromRGB(206, 220, 197) or Color3.fromRGB(220, 177, 142)
        status.TextSize = 8
        status.TextWrapped = true
        status.TextXAlignment = Enum.TextXAlignment.Left
        status.TextYAlignment = Enum.TextYAlignment.Center
        status.Parent = card

        local buy = Instance.new("TextButton")
        buy.Name = "BuyEggButton"
        buy.AnchorPoint = Vector2.new(1, 1)
        buy.Position = UDim2.new(1, -12, 1, -10)
        buy.Size = UDim2.new(0.52, -8, 0, 34)
        buy.BackgroundColor3 = item.CanBuy and Color3.fromRGB(185, 137, 67) or Color3.fromRGB(76, 88, 91)
        buy.Text = item.CanBuy and ("КУПИТЬ · " .. tostring(item.Price) .. " мон.")
            or (not item.Unlocked and "ЗАКРЫТО" or ((data.EggCount or 0) >= (data.EggCapacity or 20)
                and "НЕТ МЕСТА" or "НЕ ХВАТАЕТ МОНЕТ"))
        buy.TextColor3 = Color3.fromRGB(255, 255, 245)
        buy.TextSize = 9
        buy.Font = Enum.Font.GothamBlack
        buy.TextTruncate = Enum.TextTruncate.AtEnd
        buy.AutoButtonColor = item.CanBuy == true
        buy.Active = item.CanBuy == true
        buy.Parent = card
        addCorner(buy, 9)
        addStroke(buy, item.CanBuy and Color3.fromRGB(255, 218, 143) or Color3.fromRGB(123, 135, 132), 1)

        if item.CanBuy then
            buy.Activated:Connect(function()
                if not item.CanBuy then return end
                buy.Active = false
                buy.Text = "ПОКУПАЕМ..."
                buy.BackgroundColor3 = Color3.fromRGB(111, 128, 84)
                local updated = invokeShop({ Action = "Buy", EggId = item.Id })
                if updated then
                    TweenService:Create(card, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                        BackgroundColor3 = Color3.fromRGB(69, 105, 79),
                    }):Play()
                    task.delay(0.14, function()
                        if shopPanel.Visible then renderShop(updated) end
                    end)
                else
                    buy.Active = true
                    buy.Text = "КУПИТЬ · " .. tostring(item.Price) .. " мон."
                    buy.BackgroundColor3 = Color3.fromRGB(185, 137, 67)
                end
            end)
        end
    end
end

local function openShop()
    shopPanel.Visible = true
    local data = invokeShop({ Action = "Get" })
    if data then renderShop(data) end
end

shopButton.Activated:Connect(openShop)
shopClose.Activated:Connect(function() shopPanel.Visible = false end)


-- Cosmetic hatch reveal. The server has already committed the pet before this
-- event arrives; skipping the animation only closes the presentation.
local hatchOverlay = Instance.new("Frame")
hatchOverlay.Name = "HatchRevealOverlay"
hatchOverlay.Size = UDim2.fromScale(1, 1)
hatchOverlay.BackgroundColor3 = Color3.fromRGB(8, 15, 21)
hatchOverlay.BackgroundTransparency = 0.28
hatchOverlay.BorderSizePixel = 0
hatchOverlay.Active = true
hatchOverlay.Visible = false
hatchOverlay.ZIndex = 150
hatchOverlay.Parent = gui

local hatchCard = Instance.new("Frame")
hatchCard.Name = "HatchRevealCard"
hatchCard.AnchorPoint = Vector2.new(0.5, 0.5)
hatchCard.Position = UDim2.fromScale(0.5, 0.5)
hatchCard.Size = UDim2.new(0.88, 0, 0, 350)
hatchCard.BackgroundColor3 = Color3.fromRGB(35, 52, 64)
hatchCard.BorderSizePixel = 0
hatchCard.ZIndex = 151
hatchCard.Parent = hatchOverlay
addCorner(hatchCard, 22)
local hatchCardSize = Instance.new("UISizeConstraint")
hatchCardSize.MinSize = Vector2.new(260, 330)
hatchCardSize.MaxSize = Vector2.new(390, 350)
hatchCardSize.Parent = hatchCard
local hatchCardGradient = Instance.new("UIGradient")
hatchCardGradient.Color = ColorSequence.new(
    Color3.fromRGB(60, 77, 84),
    Color3.fromRGB(27, 40, 54)
)
hatchCardGradient.Rotation = 90
hatchCardGradient.Parent = hatchCard
local hatchCardStroke = Instance.new("UIStroke")
hatchCardStroke.Color = Color3.fromRGB(229, 190, 111)
hatchCardStroke.Thickness = 2
hatchCardStroke.Parent = hatchCard

local hatchTitle = Instance.new("TextLabel")
hatchTitle.Name = "HatchTitle"
hatchTitle.BackgroundTransparency = 1
hatchTitle.Position = UDim2.fromOffset(16, 18)
hatchTitle.Size = UDim2.new(1, -32, 0, 28)
hatchTitle.Font = Enum.Font.GothamBlack
hatchTitle.Text = "ЯЙЦО ТРЕЩИТ..."
hatchTitle.TextColor3 = Color3.fromRGB(255, 231, 177)
hatchTitle.TextSize = 17
hatchTitle.TextXAlignment = Enum.TextXAlignment.Center
hatchTitle.ZIndex = 152
hatchTitle.Parent = hatchCard

local hatchSubtitle = Instance.new("TextLabel")
hatchSubtitle.Name = "HatchSubtitle"
hatchSubtitle.BackgroundTransparency = 1
hatchSubtitle.Position = UDim2.fromOffset(16, 48)
hatchSubtitle.Size = UDim2.new(1, -32, 0, 22)
hatchSubtitle.Font = Enum.Font.GothamMedium
hatchSubtitle.Text = "Кто же прячется внутри?"
hatchSubtitle.TextColor3 = Color3.fromRGB(203, 219, 207)
hatchSubtitle.TextSize = 11
hatchSubtitle.TextXAlignment = Enum.TextXAlignment.Center
hatchSubtitle.ZIndex = 152
hatchSubtitle.Parent = hatchCard

local hatchEggVisual = Instance.new("Frame")
hatchEggVisual.Name = "HatchEggVisual"
hatchEggVisual.AnchorPoint = Vector2.new(0.5, 0.5)
hatchEggVisual.Position = UDim2.fromScale(0.5, 0.48)
hatchEggVisual.Size = UDim2.fromOffset(112, 128)
hatchEggVisual.BackgroundColor3 = Color3.fromRGB(204, 159, 87)
hatchEggVisual.BorderSizePixel = 0
hatchEggVisual.ZIndex = 153
hatchEggVisual.Parent = hatchCard
addCorner(hatchEggVisual, 26)
local hatchEggGradient = Instance.new("UIGradient")
hatchEggGradient.Color = ColorSequence.new(Color3.fromRGB(255, 235, 174), Color3.fromRGB(158, 111, 58))
hatchEggGradient.Rotation = 90
hatchEggGradient.Parent = hatchEggVisual
addPetPortraitShape(hatchEggVisual, "RevealEggShell", 56, 65, 48, 70, Color3.fromRGB(255, 246, 218), -7, 24)
addPetPortraitShape(hatchEggVisual, "RevealEggBand", 56, 67, 51, 9, Color3.fromRGB(224, 179, 91), -7, 5)
addPetPortraitShape(hatchEggVisual, "RevealEggShine", 42, 42, 7, 18, Color3.fromRGB(255, 255, 245), -12, 4)
local hatchCrackA = addPetPortraitShape(hatchEggVisual, "RevealEggCrackA", 61, 63, 4, 28, Color3.fromRGB(104, 75, 49), 34, 2)
local hatchCrackB = addPetPortraitShape(hatchEggVisual, "RevealEggCrackB", 67, 77, 4, 20, Color3.fromRGB(104, 75, 49), -28, 2)
hatchCrackA.BackgroundTransparency = 1
hatchCrackB.BackgroundTransparency = 1

local hatchPetPortrait = Instance.new("Frame")
hatchPetPortrait.Name = "HatchPetPortrait"
hatchPetPortrait.AnchorPoint = Vector2.new(0.5, 0.5)
hatchPetPortrait.Position = UDim2.fromScale(0.5, 0.48)
hatchPetPortrait.Size = UDim2.fromOffset(112, 112)
hatchPetPortrait.BackgroundColor3 = Color3.fromRGB(93, 145, 115)
hatchPetPortrait.BorderSizePixel = 0
hatchPetPortrait.Visible = false
hatchPetPortrait.ZIndex = 153
hatchPetPortrait.Parent = hatchCard
addCorner(hatchPetPortrait, 24)
local hatchPetPortraitStroke = Instance.new("UIStroke")
hatchPetPortraitStroke.Color = Color3.fromRGB(246, 224, 170)
hatchPetPortraitStroke.Thickness = 2
hatchPetPortraitStroke.Parent = hatchPetPortrait

local hatchPetName = Instance.new("TextLabel")
hatchPetName.Name = "HatchPetName"
hatchPetName.BackgroundTransparency = 1
hatchPetName.Position = UDim2.fromOffset(14, 260)
hatchPetName.Size = UDim2.new(1, -28, 0, 26)
hatchPetName.Font = Enum.Font.GothamBlack
hatchPetName.Text = ""
hatchPetName.TextColor3 = Color3.fromRGB(255, 240, 202)
hatchPetName.TextSize = 17
hatchPetName.TextXAlignment = Enum.TextXAlignment.Center
hatchPetName.TextTruncate = Enum.TextTruncate.AtEnd
hatchPetName.Visible = false
hatchPetName.ZIndex = 154
hatchPetName.Parent = hatchCard

local hatchPetDetails = Instance.new("TextLabel")
hatchPetDetails.Name = "HatchPetDetails"
hatchPetDetails.BackgroundTransparency = 1
hatchPetDetails.Position = UDim2.fromOffset(14, 287)
hatchPetDetails.Size = UDim2.new(1, -28, 0, 28)
hatchPetDetails.Font = Enum.Font.GothamBold
hatchPetDetails.Text = ""
hatchPetDetails.TextColor3 = Color3.fromRGB(217, 228, 211)
hatchPetDetails.TextSize = 10
hatchPetDetails.TextXAlignment = Enum.TextXAlignment.Center
hatchPetDetails.TextWrapped = true
hatchPetDetails.Visible = false
hatchPetDetails.ZIndex = 154
hatchPetDetails.Parent = hatchCard

local hatchSkip = Instance.new("TextButton")
hatchSkip.Name = "HatchSkipButton"
hatchSkip.AnchorPoint = Vector2.new(0.5, 1)
hatchSkip.Position = UDim2.new(0.5, 0, 1, -14)
hatchSkip.Size = UDim2.new(1, -32, 0, 34)
hatchSkip.BackgroundColor3 = Color3.fromRGB(181, 133, 64)
hatchSkip.Text = "ПРОПУСТИТЬ АНИМАЦИЮ"
hatchSkip.TextColor3 = Color3.fromRGB(255, 255, 244)
hatchSkip.TextSize = 10
hatchSkip.Font = Enum.Font.GothamBlack
hatchSkip.ZIndex = 154
hatchSkip.Parent = hatchCard
addCorner(hatchSkip, 10)

local hatchRevealToken = 0
local hatchRevealFinished = false
local activeHatchPayload

local function closeHatchReveal()
    hatchRevealToken += 1
    hatchOverlay.Visible = false
    activeHatchPayload = nil
end

local function finishHatchReveal()
    if hatchRevealFinished or not activeHatchPayload then return end
    hatchRevealFinished = true
    local payload = activeHatchPayload
    local rarityColor = eggRarityColors[payload.Rarity or "Обычный"]
        or companionRarityColors[payload.Rarity or "Обычный"]
        or Color3.fromRGB(126, 164, 137)
    hatchTitle.Text = "НОВЫЙ ПИТОМЕЦ!"
    hatchSubtitle.Text = "Он уже добавлен в твою коллекцию"
    hatchCardStroke.Color = rarityColor
    hatchEggVisual.Visible = false
    hatchPetPortrait.Visible = true
    hatchPetPortrait.BackgroundColor3 = rarityColor
    hatchPetPortraitStroke.Color = rarityColor
    for _, child in ipairs(hatchPetPortrait:GetChildren()) do
        if child ~= hatchPetPortrait:FindFirstChildOfClass("UICorner")
            and child ~= hatchPetPortrait:FindFirstChildOfClass("UIStroke") then
            child:Destroy()
        end
    end
    drawCompanionPortrait(hatchPetPortrait, payload, rarityColor)
    hatchPetName.Text = payload.Name or "Новый питомец"
    hatchPetName.Visible = true
    hatchPetDetails.Text = string.upper(payload.Rarity or "ОБЫЧНЫЙ")
        .. "  ·  " .. tostring(payload.TraitName or "Естественный")
        .. "  ·  +" .. tostring(payload.Income or 0) .. " мон./10 сек."
    hatchPetDetails.Visible = true
    hatchSkip.Text = "ЗАБРАТЬ ПИТОМЦА"
    hatchSkip.BackgroundColor3 = rarityColor
    local pop = TweenService:Create(hatchPetPortrait,
        TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Size = UDim2.fromOffset(124, 124), Rotation = 0 })
    hatchPetPortrait.Size = UDim2.fromOffset(72, 72)
    pop:Play()
    for index = 1, 12 do
        local angle = math.rad(index * 30)
        local sparkle = Instance.new("Frame")
        sparkle.Name = "HatchSparkle"
        sparkle.AnchorPoint = Vector2.new(0.5, 0.5)
        sparkle.Position = UDim2.new(0.5, math.cos(angle) * 105, 0.48, math.sin(angle) * 100)
        sparkle.Size = UDim2.fromOffset(7, 7)
        sparkle.BackgroundColor3 = index % 3 == 0 and Color3.fromRGB(255, 232, 157) or rarityColor
        sparkle.BorderSizePixel = 0
        sparkle.ZIndex = 155
        sparkle.Parent = hatchCard
        addCorner(sparkle, 3)
        TweenService:Create(sparkle, TweenInfo.new(0.42, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = sparkle.Position + UDim2.fromOffset(math.cos(angle) * 22, math.sin(angle) * 22),
            BackgroundTransparency = 1,
            Rotation = 90,
        }):Play()
        task.delay(0.46, function()
            if sparkle.Parent then sparkle:Destroy() end
        end)
    end
end

hatchSkip.Activated:Connect(function()
    if not hatchOverlay.Visible then return end
    if not hatchRevealFinished then
        finishHatchReveal()
    else
        closeHatchReveal()
    end
end)

hatchRevealRemote.OnClientEvent:Connect(function(payload)
    if type(payload) ~= "table" then return end
    hatchRevealToken += 1
    local token = hatchRevealToken
    activeHatchPayload = payload
    hatchRevealFinished = false
    hatchTitle.Text = "ЯЙЦО ТРЕЩИТ..."
    hatchSubtitle.Text = "Кто же прячется внутри?"
    hatchEggVisual.Visible = true
    hatchEggVisual.Rotation = 0
    hatchEggVisual.Size = UDim2.fromOffset(112, 128)
    hatchCrackA.BackgroundTransparency = 1
    hatchCrackB.BackgroundTransparency = 1
    hatchPetPortrait.Visible = false
    hatchPetName.Visible = false
    hatchPetDetails.Visible = false
    hatchSkip.Text = "ПРОПУСТИТЬ АНИМАЦИЮ"
    hatchSkip.BackgroundColor3 = Color3.fromRGB(181, 133, 64)
    for _, child in ipairs(hatchPetPortrait:GetChildren()) do
        if child.Name ~= "UICorner" and child.Name ~= "UIStroke" then child:Destroy() end
    end
    hatchOverlay.Visible = true

    local shakeSequence = {
        { Rotation = -9 }, { Rotation = 8 }, { Rotation = -12 },
        { Rotation = 11 }, { Rotation = -5 }, { Rotation = 0 },
    }
    for index, pose in ipairs(shakeSequence) do
        if token ~= hatchRevealToken or not hatchOverlay.Visible then return end
        TweenService:Create(hatchEggVisual,
            TweenInfo.new(index == #shakeSequence and 0.16 or 0.11, Enum.EasingStyle.Quad, Enum.EasingDirection.InOut),
            pose):Play()
        if index == 3 then
            TweenService:Create(hatchCrackA, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
        elseif index == 5 then
            TweenService:Create(hatchCrackB, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
        end
        task.wait(0.12)
    end
    if token ~= hatchRevealToken or not hatchOverlay.Visible then return end
    TweenService:Create(hatchEggVisual, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
        Size = UDim2.fromOffset(12, 12),
        BackgroundTransparency = 1,
    }):Play()
    task.wait(0.18)
    if token == hatchRevealToken and hatchOverlay.Visible then
        finishHatchReveal()
    end
end)

local function invokeNest(payload)
    local success, response = pcall(function()
        return nestRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться с гнездом.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Улучшение недоступно.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response.Data
end

local refreshNestIncome
local function renderNest(data)
    if not data then return end
    nestLevel.Text = string.format("Уровень гнезда · %d / %d", data.Level or 1, data.MaxLevel or 5)
    nestCoinsValue.Text = tostring(data.Coins or player:GetAttribute("Coins") or 0)
    nestPetsValue.Text = tostring(player:GetAttribute("CompanionCount") or 0)
    if refreshNestIncome then refreshNestIncome() end
    if data.IsMaxLevel then
        nestDescription.Text = string.format("Максимальный уровень! Открыто мест на витринах: %d. Гнездо полностью развито.", data.DisplaySlots or 0)
        nestUpgrade.Text = "МАКСИМАЛЬНЫЙ УРОВЕНЬ"
        nestUpgrade.Active = false
        nestUpgrade.AutoButtonColor = false
        nestUpgrade.BackgroundColor3 = Color3.fromRGB(83, 101, 87)
        nestUpgradeShortcut.Text = "МАКСИМАЛЬНЫЙ УРОВЕНЬ"
        nestUpgradeShortcut.Active = false
        nestUpgradeShortcut.AutoButtonColor = false
    else
        nestDescription.Text = string.format("Следующее улучшение откроет новые места для питомцев. Сейчас доступно: %d.", data.DisplaySlots or 0)
        nestUpgrade.Text = "УЛУЧШИТЬ · " .. tostring(data.NextCost or 0) .. " мон."
        nestUpgrade.Active = true
        nestUpgrade.AutoButtonColor = true
        nestUpgrade.BackgroundColor3 = Color3.fromRGB(83, 151, 103)
        nestUpgradeShortcut.Text = "УЛУЧШИТЬ ГНЕЗДО"
        nestUpgradeShortcut.Active = true
        nestUpgradeShortcut.AutoButtonColor = true
    end
end

local function openNest()
    nestPanel.Visible = true
    local data = invokeNest({ Action = "Get" })
    if data then renderNest(data) end
end

nestButton.Activated:Connect(openNest)
nestClose.Activated:Connect(function() nestPanel.Visible = false end)
nestUpgrade.Activated:Connect(function()
    if not nestUpgrade.Active then return end
    nestUpgrade.Active = false
    local data = invokeNest({ Action = "Upgrade" })
    if data then renderNest(data) else nestUpgrade.Active = true end
end)

local function invokeDecor(payload)
    local success, response = pcall(function()
        return decorRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться с гнездом.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Действие не выполнено.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response.Data
end

local function clearDecorList()
    for _, child in ipairs(decorList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
end

local function renderDecor(data)
    if not data then return end
    decorBalance.Text = string.format("Монеты: %d  ·  Открыто мест: %d", data.Coins or 0, data.SlotLimit or 0)
    clearDecorList()

    local inventoryById = {}
    for _, item in ipairs(data.Inventory or {}) do inventoryById[item.Id] = item.Count end
    local occupiedBySlot = {}
    for _, item in ipairs(data.Placed or {}) do occupiedBySlot[item.Slot] = item end

    local styleHeading = Instance.new("TextLabel")
    styleHeading.LayoutOrder = 0
    styleHeading.Size = UDim2.new(1, -8, 0, 26)
    styleHeading.BackgroundTransparency = 1
    styleHeading.Text = "СТИЛЬ ТВОЕГО ОСТРОВА"
    styleHeading.TextColor3 = Color3.fromRGB(255, 220, 177)
    styleHeading.TextSize = 13
    styleHeading.Font = Enum.Font.GothamBlack
    styleHeading.TextXAlignment = Enum.TextXAlignment.Left
    styleHeading.Parent = decorList

    local styleColors = {
        Meadow = Color3.fromRGB(81, 139, 91),
        Arcane = Color3.fromRGB(75, 112, 158),
        Ancient = Color3.fromRGB(135, 113, 79),
        Royal = Color3.fromRGB(159, 126, 61),
    }
    for index, style in ipairs(data.Styles or {}) do
        local styleCard = Instance.new("Frame")
        styleCard.LayoutOrder = index
        styleCard.Size = UDim2.new(1, -8, 0, 66)
        styleCard.BackgroundColor3 = Color3.fromRGB(57, 54, 72)
        styleCard.BorderSizePixel = 0
        styleCard.Parent = decorList
        addCorner(styleCard, 10)

        local styleInfo = Instance.new("TextLabel")
        styleInfo.BackgroundTransparency = 1
        styleInfo.Position = UDim2.fromOffset(10, 6)
        styleInfo.Size = UDim2.new(1, -126, 1, -12)
        styleInfo.Text = string.format("%s\n%s", style.Name, style.Description or "")
        styleInfo.TextColor3 = Color3.fromRGB(246, 237, 247)
        styleInfo.TextSize = 10
        styleInfo.TextWrapped = true
        styleInfo.TextXAlignment = Enum.TextXAlignment.Left
        styleInfo.Font = Enum.Font.GothamMedium
        styleInfo.Parent = styleCard

        local choose = Instance.new("TextButton")
        choose.AnchorPoint = Vector2.new(1, 0.5)
        choose.Position = UDim2.new(1, -7, 0.5, 0)
        choose.Size = UDim2.fromOffset(104, 34)
        choose.BackgroundColor3 = style.IsSelected and Color3.fromRGB(79, 94, 91)
            or (style.Unlocked and (styleColors[style.Id] or Color3.fromRGB(83, 126, 111)) or Color3.fromRGB(76, 77, 86))
        choose.Text = style.IsSelected and "ВЫБРАНО"
            or (style.Unlocked and "ВЫБРАТЬ" or ("УРОВЕНЬ " .. tostring(style.UnlockLevel)))
        choose.TextColor3 = Color3.new(1, 1, 1)
        choose.TextSize = 9
        choose.Font = Enum.Font.GothamBlack
        choose.Active = style.Unlocked and not style.IsSelected
        choose.AutoButtonColor = choose.Active
        choose.Parent = styleCard
        addCorner(choose, 8)
        choose.Activated:Connect(function()
            if not style.Unlocked or style.IsSelected then return end
            choose.Active = false
            local updated = invokeDecor({ Action = "SetStyle", StyleId = style.Id })
            if updated then renderDecor(updated) else choose.Active = true end
        end)
    end

    local catalogHeading = Instance.new("TextLabel")
    catalogHeading.LayoutOrder = 9
    catalogHeading.Size = UDim2.new(1, -8, 0, 26)
    catalogHeading.BackgroundTransparency = 1
    catalogHeading.Text = "КАТАЛОГ УКРАШЕНИЙ"
    catalogHeading.TextColor3 = Color3.fromRGB(255, 220, 177)
    catalogHeading.TextSize = 13
    catalogHeading.Font = Enum.Font.GothamBlack
    catalogHeading.TextXAlignment = Enum.TextXAlignment.Left
    catalogHeading.Parent = decorList

    for index, item in ipairs(data.Catalog or {}) do
        local card = Instance.new("Frame")
        card.LayoutOrder = 10 + index
        card.Size = UDim2.new(1, -8, 0, 76)
        card.BackgroundColor3 = Color3.fromRGB(66, 57, 78)
        card.BorderSizePixel = 0
        card.Parent = decorList
        addCorner(card, 10)

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Position = UDim2.fromOffset(10, 6)
        info.Size = UDim2.new(1, -158, 1, -12)
        info.Text = string.format("%s\n%s\nВ наличии: %d", item.Name, item.Description or "", inventoryById[item.Id] or 0)
        info.TextColor3 = Color3.fromRGB(246, 237, 247)
        info.TextSize = 11
        info.TextWrapped = true
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Font = Enum.Font.GothamMedium
        info.Parent = card

        local buy = Instance.new("TextButton")
        buy.AnchorPoint = Vector2.new(1, 0)
        buy.Position = UDim2.new(1, -8, 0, 7)
        buy.Size = UDim2.fromOffset(92, 28)
        buy.BackgroundColor3 = Color3.fromRGB(181, 132, 69)
        buy.Text = "КУПИТЬ " .. tostring(item.Cost) .. "мон."
        buy.TextColor3 = Color3.new(1, 1, 1)
        buy.TextSize = 9
        buy.Font = Enum.Font.GothamBlack
        buy.Parent = card
        addCorner(buy, 8)
        buy.Activated:Connect(function()
            buy.Active = false
            local updated = invokeDecor({ Action = "Buy", DecorId = item.Id })
            if updated then renderDecor(updated) else buy.Active = true end
        end)

        local place = Instance.new("TextButton")
        place.AnchorPoint = Vector2.new(1, 0)
        place.Position = UDim2.new(1, -8, 0, 41)
        place.Size = UDim2.fromOffset(92, 28)
        place.BackgroundColor3 = Color3.fromRGB(83, 151, 103)
        place.Text = "ПОСТАВИТЬ"
        place.TextColor3 = Color3.new(1, 1, 1)
        place.TextSize = 9
        place.Font = Enum.Font.GothamBlack
        place.Parent = card
        addCorner(place, 8)
        place.Active = (inventoryById[item.Id] or 0) > 0
        place.AutoButtonColor = place.Active
        place.Activated:Connect(function()
            if not place.Active then return end
            local freeSlot = nil
            for slot = 1, data.SlotLimit or 0 do
                if not occupiedBySlot[slot] then freeSlot = slot break end
            end
            if not freeSlot then
                showNotice("Все места заняты. Сними украшение или улучши гнездо.")
                return
            end
            place.Active = false
            local updated = invokeDecor({ Action = "Place", DecorId = item.Id, Slot = freeSlot })
            if updated then renderDecor(updated) else place.Active = true end
        end)
    end

    local heading = Instance.new("TextLabel")
    heading.LayoutOrder = 20
    heading.Size = UDim2.new(1, -8, 0, 28)
    heading.BackgroundTransparency = 1
    heading.Text = "ТВОИ УКРАШЕНИЯ"
    heading.TextColor3 = Color3.fromRGB(255, 213, 237)
    heading.TextSize = 13
    heading.Font = Enum.Font.GothamBlack
    heading.TextXAlignment = Enum.TextXAlignment.Left
    heading.Parent = decorList

    for slot = 1, data.SlotLimit or 0 do
        local currentSlot = slot
        local item = occupiedBySlot[currentSlot]
        local currentItem = item
        local row = Instance.new("Frame")
        row.LayoutOrder = 20 + slot
        row.Size = UDim2.new(1, -8, 0, 76)
        row.BackgroundColor3 = Color3.fromRGB(58, 54, 72)
        row.BorderSizePixel = 0
        row.Parent = decorList
        addCorner(row, 8)

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Position = UDim2.fromOffset(10, 3)
        label.Size = UDim2.new(1, -112, 0, 30)
        label.Text = item and string.format("%s\nX:%d  Z:%d  ·  %d°", currentItem.Name, currentItem.X or 0, currentItem.Z or 0, currentItem.Rotation or 0) or ("Место " .. slot .. " · Свободно")
        label.TextWrapped = true
        label.TextColor3 = Color3.fromRGB(235, 229, 239)
        label.TextSize = 11
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.GothamMedium
        label.Parent = row

        if item then
            local controls = {
                { Text = "↑", X = 8, DX = 0, DZ = -2 },
                { Text = "←", X = 38, DX = -2, DZ = 0 },
                { Text = "↓", X = 68, DX = 0, DZ = 2 },
                { Text = "→", X = 98, DX = 2, DZ = 0 },
                { Text = "↻", X = 128, Rotate = 15 },
            }
            for _, control in ipairs(controls) do
                local currentControl = control
                local moveButton = Instance.new("TextButton")
                moveButton.Position = UDim2.fromOffset(currentControl.X, 43)
                moveButton.Size = UDim2.fromOffset(26, 25)
                moveButton.BackgroundColor3 = currentControl.Rotate and Color3.fromRGB(112, 101, 164) or Color3.fromRGB(77, 119, 139)
                moveButton.Text = currentControl.Text
                moveButton.TextColor3 = Color3.new(1, 1, 1)
                moveButton.TextSize = 14
                moveButton.Font = Enum.Font.GothamBlack
                moveButton.Parent = row
                addCorner(moveButton, 7)
                moveButton.Activated:Connect(function()
                    moveButton.Active = false
                    local updated = invokeDecor({
                        Action = "Move",
                        Slot = currentSlot,
                        X = (currentItem.X or 0) + (currentControl.DX or 0),
                        Z = (currentItem.Z or 0) + (currentControl.DZ or 0),
                        Rotation = (currentItem.Rotation or 0) + (currentControl.Rotate or 0),
                    })
                    if updated then renderDecor(updated) else moveButton.Active = true end
                end)
            end

            local dragButton = Instance.new("TextButton")
            dragButton.Position = UDim2.fromOffset(160, 43)
            dragButton.Size = UDim2.fromOffset(82, 25)
            dragButton.BackgroundColor3 = Color3.fromRGB(62, 145, 112)
            dragButton.Text = "ТАЩИТЬ"
            dragButton.TextColor3 = Color3.new(1, 1, 1)
            dragButton.TextSize = 9
            dragButton.Font = Enum.Font.GothamBlack
            dragButton.Parent = row
            addCorner(dragButton, 7)
            dragButton.Activated:Connect(function()
                startDecorDrag(currentSlot, currentItem)
            end)

            local remove = Instance.new("TextButton")
            remove.AnchorPoint = Vector2.new(1, 0.5)
            remove.Position = UDim2.new(1, -6, 0, 7)
            remove.Size = UDim2.fromOffset(92, 30)
            remove.BackgroundColor3 = Color3.fromRGB(151, 86, 91)
            remove.Text = "УБРАТЬ"
            remove.TextColor3 = Color3.new(1, 1, 1)
            remove.TextSize = 10
            remove.Font = Enum.Font.GothamBlack
            remove.Parent = row
            addCorner(remove, 8)
            remove.Activated:Connect(function()
                remove.Active = false
                local updated = invokeDecor({ Action = "Remove", Slot = currentSlot })
                if updated then renderDecor(updated) else remove.Active = true end
            end)
        end
    end
end

local function invokeBuild(payload)
    local success, response = pcall(function()
        return buildRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться со строительством.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Действие не выполнено.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response.Data
end

local renderBuild
local buildPreview = nil
local buildScreenPosition = nil
local buildInputConnections = {}

local function getBuildGrass()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local island = world and world:FindFirstChild("StarterIsland")
    local plots = island and island:FindFirstChild("PlayerPlots")
    if not plots then return nil end
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:GetAttribute("OwnerUserId") == player.UserId then
            return plot:FindFirstChild("PlotGrass")
        end
    end
    return nil
end

stopBuildPlacement = function(reopen)
    activeBuildPlacement = nil
    buildScreenPosition = nil
    if buildPreview then buildPreview:Destroy(); buildPreview = nil end
    for _, connection in ipairs(buildInputConnections) do connection:Disconnect() end
    table.clear(buildInputConnections)
    buildHint.Visible = false
    buildRotateButton.Visible = false
    buildCancelButton.Visible = false
    buildConfirmButton.Visible = false
    if reopen then
        buildPanel.Visible = true
        local latest = invokeBuild({ Action = "Get" })
        if latest then renderBuild(latest) end
    end
end

local function getBuildPlacement(screenPosition)
    if not activeBuildPlacement then return nil end
    local grass = activeBuildPlacement.Grass
    local camera = Workspace.CurrentCamera
    if not grass or not camera then return nil end
    local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { grass }
    local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    if not result then return nil end

    local center = grass.Position
    local x = math.clamp(math.floor((result.Position.X - center.X) / 2 + 0.5) * 2, -14, 14)
    local z = math.clamp(math.floor((result.Position.Z - center.Z) / 2 + 0.5) * 2, -14, 14)
    local footprint = activeBuildPlacement.Footprint
    local valid = math.abs(x) + footprint / 2 <= 15 and math.abs(z) + footprint / 2 <= 15
    for _, other in ipairs(activeBuildPlacement.Placed or {}) do
        if not (activeBuildPlacement.Mode == "Move" and other.Key == activeBuildPlacement.Key) then
            local gap = (footprint + (other.Footprint or 2)) / 2
            if math.abs(x - other.X) < gap and math.abs(z - other.Z) < gap then
                valid = false
                break
            end
        end
    end
    return {
        X = x, Z = z, Valid = valid,
        WorldPosition = Vector3.new(center.X + x, grass.Position.Y + grass.Size.Y / 2 + 0.16, center.Z + z),
    }
end

local function updateBuildPreview(screenPosition)
    if not activeBuildPlacement or not buildPreview then return end
    local placement = getBuildPlacement(screenPosition)
    if not placement then
        buildPreview.Transparency = 0.82
        return
    end
    buildPreview.CFrame = CFrame.new(placement.WorldPosition) * CFrame.Angles(0, math.rad(buildRotation), 0)
    buildPreview.Color = placement.Valid and Color3.fromRGB(93, 231, 153) or Color3.fromRGB(238, 91, 91)
    buildPreview.Transparency = 0.35
end

local function confirmBuildPlacement(screenPosition)
    if not activeBuildPlacement then return end
    local placement = getBuildPlacement(screenPosition)
    if not placement or not placement.Valid then
        showNotice("Это место занято или выходит за границы острова.")
        return
    end
    local state = activeBuildPlacement
    local payload = {
        Action = state.Mode,
        X = placement.X,
        Z = placement.Z,
        Rotation = buildRotation,
    }
    if state.Mode == "Place" then
        payload.BuildId = state.BuildId
    else
        payload.Key = state.Key
    end
    local updated = invokeBuild(payload)
    if updated then
        stopBuildPlacement(true)
        renderBuild(updated)
    end
end

buildConfirmButton.Activated:Connect(function()
    if activeBuildPlacement and buildScreenPosition then
        confirmBuildPlacement(buildScreenPosition)
    end
end)

local function startBuildPlacement(state)
    stopBuildPlacement(false)
    local grass = getBuildGrass()
    if not grass then
        showNotice("Не удалось найти твой остров.")
        return
    end
    activeBuildPlacement = state
    activeBuildPlacement.Grass = grass
    buildRotation = state.Rotation or 0
    buildScreenPosition = UserInputService.MouseEnabled and UserInputService:GetMouseLocation()
        or Vector2.new(Workspace.CurrentCamera.ViewportSize.X / 2, Workspace.CurrentCamera.ViewportSize.Y / 2)
    buildPanel.Visible = false

    buildPreview = Instance.new("Part")
    buildPreview.Name = "IslandBuildPlacementPreview"
    buildPreview.Size = Vector3.new(state.Footprint, 0.22, state.Footprint)
    buildPreview.Anchored = true
    buildPreview.CanCollide = false
    buildPreview.CanTouch = false
    buildPreview.CanQuery = false
    buildPreview.Material = Enum.Material.Neon
    buildPreview.Color = Color3.fromRGB(93, 231, 153)
    buildPreview.Transparency = 0.35
    buildPreview.Parent = Workspace
    updateBuildPreview(buildScreenPosition)

    buildHint.Text = "Выбери точку на острове · зелёный = можно · красный = занято"
    buildHint.Visible = true
    buildRotateButton.Visible = true
    buildCancelButton.Visible = true
    buildConfirmButton.Visible = true

    table.insert(buildInputConnections, UserInputService.InputChanged:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            buildScreenPosition = input.Position
            updateBuildPreview(buildScreenPosition)
        end
    end))
    table.insert(buildInputConnections, UserInputService.InputBegan:Connect(function(input, processed)
        if not activeBuildPlacement then return end
        if input.KeyCode == Enum.KeyCode.Escape then
            stopBuildPlacement(true)
            return
        elseif input.KeyCode == Enum.KeyCode.R then
            buildRotation = (buildRotation + 15) % 360
            return
        end
        if processed then return end
        if input.UserInputType == Enum.UserInputType.MouseButton1 then
            confirmBuildPlacement(UserInputService:GetMouseLocation())
        elseif input.UserInputType == Enum.UserInputType.Touch then
            -- Touch sets the desired position; confirmation is always explicit.
            buildScreenPosition = input.Position
            updateBuildPreview(buildScreenPosition)
        end
    end))
    table.insert(buildInputConnections, RunService.RenderStepped:Connect(function()
        if activeBuildPlacement then
            if UserInputService.MouseEnabled then
                buildScreenPosition = UserInputService:GetMouseLocation()
            end
            if buildScreenPosition then updateBuildPreview(buildScreenPosition) end
        end
    end))
    showNotice(state.Mode == "Place" and "Выбери место для новой постройки." or "Перемести постройку на острове.")
end

local function clearBuildList()
    for _, child in ipairs(buildList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
end

local function findBuildPosition(data, footprint)
    local occupied = {}
    for _, item in ipairs(data.Placed or {}) do
        occupied[#occupied + 1] = {
            X = item.X, Z = item.Z,
            Footprint = (item.Footprint or 2),
        }
    end
    for z = -14, 14, 2 do
        for x = -14, 14, 2 do
            local free = true
            for _, item in ipairs(occupied) do
                local gap = (footprint + item.Footprint) / 2
                if math.abs(x - item.X) < gap and math.abs(z - item.Z) < gap then
                    free = false
                    break
                end
            end
            if free then return x, z end
        end
    end
    return nil, nil
end

renderBuild = function(data)
    if not data then return end
    buildBalance.Text = string.format("Монеты: %d  ·  Постройки: %d / 100  ·  Оборона: %d / %d",
        data.Coins or 0, #(data.Placed or {}), data.DefenseCount or 0, data.DefenseLimit or 12)
    clearBuildList()
    local inventory = {}
    for _, item in ipairs(data.Inventory or {}) do inventory[item.Id] = item.Count end

    local section = Instance.new("TextLabel")
    section.LayoutOrder = 0
    section.Size = UDim2.new(1, -8, 0, 26)
    section.BackgroundTransparency = 1
    section.Text = "КАТАЛОГ"
    section.TextColor3 = Color3.fromRGB(191, 226, 248)
    section.TextSize = 13
    section.Font = Enum.Font.GothamBlack
    section.TextXAlignment = Enum.TextXAlignment.Left
    section.Parent = buildList

    for index, item in ipairs(data.Catalog or {}) do
        local card = Instance.new("Frame")
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 82)
        card.BackgroundColor3 = Color3.fromRGB(61, 70, 84)
        card.BorderSizePixel = 0
        card.Parent = buildList
        addCorner(card, 10)

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Position = UDim2.fromOffset(10, 6)
        info.Size = UDim2.new(1, -170, 1, -12)
        info.Text = string.format("%s%s\n%s\nВ наличии: %d", item.Category and ("[" .. item.Category .. "] ") or "", item.Name, item.Description or "", inventory[item.Id] or 0)
        info.TextColor3 = Color3.fromRGB(239, 241, 246)
        info.TextSize = 11
        info.TextWrapped = true
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Font = Enum.Font.GothamMedium
        info.Parent = card

        local buy = Instance.new("TextButton")
        buy.AnchorPoint = Vector2.new(1, 0)
        buy.Position = UDim2.new(1, -8, 0, 8)
        buy.Size = UDim2.fromOffset(102, 30)
        buy.BackgroundColor3 = Color3.fromRGB(183, 137, 67)
        buy.Text = "КУПИТЬ " .. tostring(item.Cost) .. "мон."
        buy.TextColor3 = Color3.new(1, 1, 1)
        buy.TextSize = 10
        buy.Font = Enum.Font.GothamBlack
        buy.Parent = card
        addCorner(buy, 8)
        buy.Activated:Connect(function()
            buy.Active = false
            local updated = invokeBuild({ Action = "Buy", BuildId = item.Id })
            if updated then renderBuild(updated) else buy.Active = true end
        end)

        local place = Instance.new("TextButton")
        place.AnchorPoint = Vector2.new(1, 0)
        place.Position = UDim2.new(1, -8, 0, 44)
        place.Size = UDim2.fromOffset(102, 30)
        place.BackgroundColor3 = Color3.fromRGB(67, 143, 112)
        place.Text = "ПОСТАВИТЬ"
        place.TextColor3 = Color3.new(1, 1, 1)
        place.TextSize = 10
        place.Font = Enum.Font.GothamBlack
        place.Parent = card
        addCorner(place, 8)
        place.Active = (inventory[item.Id] or 0) > 0
        place.AutoButtonColor = place.Active
        place.Activated:Connect(function()
            if not place.Active then return end
            startBuildPlacement({
                Mode = "Place",
                BuildId = item.Id,
                Footprint = item.Footprint or 2,
                Placed = data.Placed or {},
            })
        end)
    end

    local placedTitle = Instance.new("TextLabel")
    placedTitle.LayoutOrder = 20
    placedTitle.Size = UDim2.new(1, -8, 0, 26)
    placedTitle.BackgroundTransparency = 1
    placedTitle.Text = "ТВОИ ПОСТРОЙКИ"
    placedTitle.TextColor3 = Color3.fromRGB(191, 226, 248)
    placedTitle.TextSize = 13
    placedTitle.Font = Enum.Font.GothamBlack
    placedTitle.TextXAlignment = Enum.TextXAlignment.Left
    placedTitle.Parent = buildList

    for index, item in ipairs(data.Placed or {}) do
        local currentItem = item
        local row = Instance.new("Frame")
        row.LayoutOrder = 20 + index
        row.Size = UDim2.new(1, -8, 0, 74)
        row.BackgroundColor3 = Color3.fromRGB(55, 63, 77)
        row.BorderSizePixel = 0
        row.Parent = buildList
        addCorner(row, 9)

        local label = Instance.new("TextLabel")
        label.BackgroundTransparency = 1
        label.Position = UDim2.fromOffset(10, 5)
        label.Size = UDim2.new(1, -120, 0, 27)
        label.Text = string.format("%s · X:%d Z:%d", item.Name, item.X, item.Z)
        label.TextColor3 = Color3.fromRGB(238, 239, 245)
        label.TextSize = 10
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Font = Enum.Font.GothamMedium
        label.Parent = row

        local controls = {
            { Text = "←", X = 8, DX = -2 },
            { Text = "→", X = 40, DX = 2 },
            { Text = "↑", X = 72, DZ = -2 },
            { Text = "↓", X = 104, DZ = 2 },
            { Text = "↻", X = 136, Rotate = 15 },
        }
        for _, control in ipairs(controls) do
            local currentControl = control
            local move = Instance.new("TextButton")
            move.Position = UDim2.fromOffset(currentControl.X, 40)
            move.Size = UDim2.fromOffset(27, 25)
            move.BackgroundColor3 = Color3.fromRGB(76, 119, 145)
            move.Text = currentControl.Text
            move.TextColor3 = Color3.new(1, 1, 1)
            move.TextSize = 12
            move.Font = Enum.Font.GothamBlack
            move.Parent = row
            addCorner(move, 7)
            move.Activated:Connect(function()
                local updated = invokeBuild({
                    Action = "Move", Key = currentItem.Key,
                    X = currentItem.X + (currentControl.DX or 0),
                    Z = currentItem.Z + (currentControl.DZ or 0),
                    Rotation = (currentItem.Rotation or 0) + (currentControl.Rotate or 0),
                })
                if updated then renderBuild(updated) end
            end)
        end

        local movePlacement = Instance.new("TextButton")
        movePlacement.Position = UDim2.fromOffset(168, 40)
        movePlacement.Size = UDim2.fromOffset(76, 25)
        movePlacement.BackgroundColor3 = Color3.fromRGB(62, 145, 112)
        movePlacement.Text = "ТАЩИТЬ"
        movePlacement.TextColor3 = Color3.new(1, 1, 1)
        movePlacement.TextSize = 9
        movePlacement.Font = Enum.Font.GothamBlack
        movePlacement.Parent = row
        addCorner(movePlacement, 7)
        movePlacement.Activated:Connect(function()
            startBuildPlacement({
                Mode = "Move",
                Key = currentItem.Key,
                Footprint = currentItem.Footprint or 2,
                Rotation = currentItem.Rotation or 0,
                Placed = data.Placed or {},
            })
        end)

        local remove = Instance.new("TextButton")
        remove.AnchorPoint = Vector2.new(1, 0)
        remove.Position = UDim2.new(1, -7, 0, 7)
        remove.Size = UDim2.fromOffset(92, 27)
        remove.BackgroundColor3 = Color3.fromRGB(151, 86, 91)
        remove.Text = "УБРАТЬ"
        remove.TextColor3 = Color3.new(1, 1, 1)
        remove.TextSize = 10
        remove.Font = Enum.Font.GothamBlack
        remove.Parent = row
        addCorner(remove, 7)
        remove.Activated:Connect(function()
            local updated = invokeBuild({ Action = "Remove", Key = currentItem.Key })
            if updated then renderBuild(updated) end
        end)
    end
end

local function openBuild()
    buildPanel.Visible = true
    local data = invokeBuild({ Action = "Get" })
    if data then renderBuild(data) end
end

buildButton.Activated:Connect(openBuild)
buildClose.Activated:Connect(function() buildPanel.Visible = false end)

local function invokeVisit(payload)
    local success, response = pcall(function()
        return visitRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться со списком островов.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Переход не выполнен.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response
end

local function clearVisitList()
    for _, child in ipairs(visitList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
end

local function invokePublicProfile(payload)
    local success, response = pcall(function()
        return publicProfileRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось загрузить профиль.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Профиль недоступен.")
        return nil
    end
    return response.Data
end

local function clearProfileList()
    for _, child in ipairs(profileList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
end

local function addProfileLine(textValue, order, height, color, size)
    local label = Instance.new("TextLabel")
    label.LayoutOrder = order
    label.Size = UDim2.new(1, -8, 0, height or 28)
    label.BackgroundTransparency = 1
    label.Text = textValue
    label.TextColor3 = color or Color3.fromRGB(230, 237, 239)
    label.TextSize = size or 12
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.GothamMedium
    label.Parent = profileList
    return label
end

local function renderPublicProfile(data, isOwnProfile)
    clearProfileList()
    profileTitle.Text = data.DisplayName .. (isOwnProfile and " · МОЙ ПРОФИЛЬ" or "")
    local order = 1
    addProfileLine("@" .. tostring(data.Username) .. "   ·   Уровень " .. tostring(data.Level), order, 28, Color3.fromRGB(255, 222, 153), 14)
    order += 1
    addProfileLine(string.format("Питомцы: %d   ·   Виды: %d/%d (%d%%)", data.CompanionCount, data.UniqueCompanions, data.TotalSpecies, data.CollectionPercent), order, 30)
    order += 1
    addProfileLine(string.format("Гнездо: %d уровень   ·   Лайки: %d   ·   Кубки: %d", data.NestLevel, data.LikesReceived, data.TrophyCount), order, 30)
    order += 1
    addProfileLine("ДОСТИЖЕНИЯ", order, 24, Color3.fromRGB(174, 225, 195), 13)
    order += 1
    for _, achievement in ipairs(data.Achievements or {}) do
        local state = achievement.Unlocked and "✓" or "🔒"
        local color = achievement.Unlocked and Color3.fromRGB(255, 224, 151) or Color3.fromRGB(142, 153, 166)
        addProfileLine(state .. "  " .. achievement.Icon .. "  " .. achievement.Name .. " — " .. achievement.Description, order, 38, color, 11)
        order += 1
    end

    if isOwnProfile then
        addProfileLine("ТИТУЛ НАД ПЕРСОНАЖЕМ", order, 25, Color3.fromRGB(174, 225, 195), 13)
        order += 1
        local unequip = Instance.new("TextButton")
        unequip.LayoutOrder = order
        unequip.Size = UDim2.new(1, -8, 0, 34)
        unequip.BackgroundColor3 = data.EquippedTitle == "" and Color3.fromRGB(78, 116, 97) or Color3.fromRGB(75, 86, 99)
        unequip.Text = data.EquippedTitle == "" and "БЕЗ ТИТУЛА · ВЫБРАНО" or "СНЯТЬ ТИТУЛ"
        unequip.TextColor3 = Color3.new(1, 1, 1)
        unequip.TextSize = 10
        unequip.Font = Enum.Font.GothamBlack
        unequip.Parent = profileList
        addCorner(unequip, 8)
        unequip.Activated:Connect(function()
            local success, result = pcall(function()
                return publicProfileRemote:InvokeServer({ Action = "EquipTitle", TitleId = "" })
            end)
            if success and result and result.Ok then
                data.EquippedTitle = ""
                showNotice(result.Message or "Титул снят.")
                renderPublicProfile(data, true)
            else
                showNotice(result and result.Message or "Не удалось снять титул.")
            end
        end)
        order += 1

        for _, titleData in ipairs(data.AvailableTitles or {}) do
            local titleEntry = titleData
            local equipped = data.EquippedTitle == titleEntry.Id
            local button = Instance.new("TextButton")
            button.LayoutOrder = order
            button.Size = UDim2.new(1, -8, 0, 36)
            button.BackgroundColor3 = equipped and Color3.fromRGB(78, 116, 97) or Color3.fromRGB(72, 91, 108)
            button.Text = titleEntry.Icon .. "  " .. titleEntry.Name .. (equipped and " · ВЫБРАН" or " · НАДЕТЬ")
            button.TextColor3 = Color3.new(1, 1, 1)
            button.TextSize = 11
            button.Font = Enum.Font.GothamBold
            button.Parent = profileList
            addCorner(button, 8)
            button.Activated:Connect(function()
                local success, result = pcall(function()
                    return publicProfileRemote:InvokeServer({ Action = "EquipTitle", TitleId = titleEntry.Id })
                end)
                if success and result and result.Ok then
                    data.EquippedTitle = titleEntry.Id
                    showNotice(result.Message or "Титул установлен!")
                    renderPublicProfile(data, true)
                else
                    showNotice(result and result.Message or "Этот титул ещё не открыт.")
                end
            end)
            order += 1
        end
    end
    profilePanel.Visible = true
end

openPublicProfile = function(targetUserId)
    local data = invokePublicProfile({ Action = "Get", UserId = targetUserId })
    if data then renderPublicProfile(data, targetUserId == player.UserId) end
end

local openPublicProfile
local lastVisitResponse
local function renderVisitList(response)
    lastVisitResponse = response
    clearVisitList()
    local allIslands = response.Islands or {}
    local islands = {}
    for _, island in ipairs(allIslands) do
        if not showFavoriteIslandsOnly or island.IsFavoriteByMe then
            table.insert(islands, island)
        end
    end
    visitFilterButton.Text = showFavoriteIslandsOnly and "ИЗБРАННОЕ ★" or "ВСЕ ОСТРОВА"
    visitStatus.Text = showFavoriteIslandsOnly
        and ("В избранном: " .. #islands)
        or ("Доступно островов: " .. #allIslands)

    if response.Visiting then
        local returnCard = Instance.new("Frame")
        returnCard.LayoutOrder = 0
        returnCard.Size = UDim2.new(1, -8, 0, 64)
        returnCard.BackgroundColor3 = Color3.fromRGB(73, 111, 96)
        returnCard.BorderSizePixel = 0
        returnCard.Parent = visitList
        addCorner(returnCard, 10)
        local returnLabel = Instance.new("TextLabel")
        returnLabel.BackgroundTransparency = 1
        returnLabel.Position = UDim2.fromOffset(10, 5)
        returnLabel.Size = UDim2.new(1, -130, 1, -10)
        returnLabel.Text = "Ты в гостях\nВернись в своё гнездо"
        returnLabel.TextColor3 = Color3.new(1,1,1)
        returnLabel.TextSize = 12
        returnLabel.TextXAlignment = Enum.TextXAlignment.Left
        returnLabel.Font = Enum.Font.GothamBold
        returnLabel.Parent = returnCard
        local returnButton = Instance.new("TextButton")
        returnButton.AnchorPoint = Vector2.new(1, 0.5)
        returnButton.Position = UDim2.new(1, -8, 0.5, 0)
        returnButton.Size = UDim2.fromOffset(112, 38)
        returnButton.BackgroundColor3 = Color3.fromRGB(218, 174, 91)
        returnButton.Text = "МОЁ ГНЕЗДО"
        returnButton.TextColor3 = Color3.fromRGB(45, 48, 55)
        returnButton.TextSize = 10
        returnButton.Font = Enum.Font.GothamBlack
        returnButton.Parent = returnCard
        addCorner(returnButton, 8)
        returnButton.Activated:Connect(function()
            local result = invokeVisit({ Action = "Return" })
            if result then
                visitPanel.Visible = false
                visitButton.Text = "ПОСЕТИТЬ ОСТРОВЫ"
            end
        end)
    end

    if #islands == 0 then
        local empty = Instance.new("TextLabel")
        empty.LayoutOrder = 1
        empty.Size = UDim2.new(1, -8, 0, 54)
        empty.BackgroundTransparency = 1
        empty.Text = "Когда другие игроки появятся на сервере, их острова будут здесь."
        empty.TextColor3 = Color3.fromRGB(202, 210, 222)
        empty.TextSize = 12
        empty.TextWrapped = true
        empty.Font = Enum.Font.GothamMedium
        empty.Parent = visitList
    end

    for index, island in ipairs(islands) do
        local entry = island
        local card = Instance.new("Frame")
        card.LayoutOrder = index + 1
        card.Size = UDim2.new(1, -8, 0, 104)
        card.BackgroundColor3 = Color3.fromRGB(61, 70, 84)
        card.BorderSizePixel = 0
        card.Parent = visitList
        addCorner(card, 10)

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Position = UDim2.fromOffset(10, 6)
        info.Size = UDim2.new(1, -104, 1, -12)
        info.Text = string.format("%s\nУровень %d · Гостей %d/%d\n%s · ★ %d", entry.DisplayName, entry.Level or 1, entry.Visitors or 0, entry.Capacity or 8, entry.IsLocal and "ЭТОТ СЕРВЕР" or "ДРУГОЙ СЕРВЕР", entry.Likes or 0)
        info.TextColor3 = Color3.fromRGB(239, 241, 246)
        info.TextSize = 12
        info.TextWrapped = true
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Font = Enum.Font.GothamMedium
        info.Parent = card

        local visit = Instance.new("TextButton")
        visit.AnchorPoint = Vector2.new(1, 0.5)
        visit.Position = UDim2.new(1, -8, 0, 8)
        visit.Size = UDim2.fromOffset(76, 28)
        visit.BackgroundColor3 = Color3.fromRGB(91, 139, 188)
        visit.Text = "В ГОСТИ"
        visit.TextColor3 = Color3.new(1, 1, 1)
        visit.TextSize = 9
        visit.Font = Enum.Font.GothamBlack
        visit.Parent = card
        addCorner(visit, 8)
        visit.Activated:Connect(function()
            visit.Active = false
            local result = invokeVisit({
                Action = "VisitGlobal",
                UserId = entry.UserId,
                JobId = entry.JobId,
                PlaceId = entry.PlaceId,
            })
            if result then
                visitPanel.Visible = false
                visitButton.Text = "ВЕРНУТЬСЯ ДОМОЙ"
            else
                visit.Active = true
            end
        end)

        local likeButton = Instance.new("TextButton")
        likeButton.Position = UDim2.new(1, -8, 0, 42)
        likeButton.Size = UDim2.fromOffset(76, 25)
        likeButton.BackgroundColor3 = entry.IsLikedByMe and Color3.fromRGB(190, 116, 102) or Color3.fromRGB(90, 100, 116)
        likeButton.Text = entry.IsLikedByMe and "★ НРАВИТСЯ" or "☆ ЛАЙК"
        likeButton.TextColor3 = Color3.new(1, 1, 1)
        likeButton.TextSize = 8
        likeButton.Font = Enum.Font.GothamBlack
        likeButton.Parent = card
        addCorner(likeButton, 7)
        likeButton.Activated:Connect(function()
            likeButton.Active = false
            local result = invokeVisit({ Action = "Like", UserId = entry.UserId })
            if result then
                entry.IsLikedByMe = result.Liked
                entry.Likes = result.Likes
                likeButton.Text = result.Liked and "★ НРАВИТСЯ" or "☆ ЛАЙК"
                likeButton.BackgroundColor3 = result.Liked and Color3.fromRGB(190, 116, 102) or Color3.fromRGB(90, 100, 116)
                info.Text = string.format("%s\nУровень %d · Гостей %d/%d\n★ %d отметок", entry.DisplayName, entry.Level or 1, entry.Visitors or 0, entry.Capacity or 8, entry.Likes or 0)
            end
            likeButton.Active = true
        end)

        if entry.IsLocal then
            local publicProfile = Instance.new("TextButton")
            publicProfile.Position = UDim2.new(1, -8, 0, 100)
            publicProfile.Size = UDim2.fromOffset(76, 25)
            publicProfile.BackgroundColor3 = Color3.fromRGB(76, 126, 105)
            publicProfile.Text = "ПРОФИЛЬ"
            publicProfile.TextColor3 = Color3.new(1, 1, 1)
            publicProfile.TextSize = 8
            publicProfile.Font = Enum.Font.GothamBlack
            publicProfile.Parent = card
            addCorner(publicProfile, 7)
            publicProfile.Activated:Connect(function()
                openPublicProfile(entry.UserId)
            end)
        end

        local favoriteButton = Instance.new("TextButton")
        favoriteButton.Position = UDim2.new(1, -8, 0, 72)
        favoriteButton.Size = UDim2.fromOffset(76, 25)
        favoriteButton.BackgroundColor3 = entry.IsFavoriteByMe and Color3.fromRGB(184, 151, 82) or Color3.fromRGB(90, 100, 116)
        favoriteButton.Text = entry.IsFavoriteByMe and "★ СОХРАНЁН" or "☆ В ИЗБРАННОЕ"
        favoriteButton.TextColor3 = Color3.new(1, 1, 1)
        favoriteButton.TextSize = 7
        favoriteButton.Font = Enum.Font.GothamBlack
        favoriteButton.Parent = card
        addCorner(favoriteButton, 7)
        favoriteButton.Activated:Connect(function()
            favoriteButton.Active = false
            local result = invokeVisit({ Action = "Favorite", UserId = entry.UserId })
            if result then
                entry.IsFavoriteByMe = result.Favorite
                favoriteButton.Text = result.Favorite and "★ СОХРАНЁН" or "☆ В ИЗБРАННОЕ"
                favoriteButton.BackgroundColor3 = result.Favorite and Color3.fromRGB(184, 151, 82) or Color3.fromRGB(90, 100, 116)
                if showFavoriteIslandsOnly and not result.Favorite then
                    renderVisitList(lastVisitResponse)
                end
            end
            favoriteButton.Active = true
        end)
    end
end

visitFilterButton.Activated:Connect(function()
    showFavoriteIslandsOnly = not showFavoriteIslandsOnly
    if lastVisitResponse then renderVisitList(lastVisitResponse) end
end)

materialsButton.Activated:Connect(function()
    materialsPanel.Visible = not materialsPanel.Visible
end)
profileButton.Activated:Connect(function() openPublicProfile(player.UserId) end)
profileClose.Activated:Connect(function() profilePanel.Visible = false end)

local function openVisitPanel()
    local response = invokeVisit({ Action = "ListGlobal" })
    if response then
        renderVisitList(response)
        if response.DirectoryStatus == "Unavailable" then
            visitStatus.Text = response.DirectoryMessage or "Глобальный каталог недоступен."
        elseif response.DirectoryStatus == "StudioLocalOnly" then
            visitStatus.Text = "Studio: показаны острова текущего сервера"
        end
        visitPanel.Visible = true
    end
end

visitButton.Activated:Connect(function()
    if visitButton.Text == "ВЕРНУТЬСЯ ДОМОЙ" then
        local result = invokeVisit({ Action = "Return" })
        if result then visitButton.Text = "ПОСЕТИТЬ ОСТРОВЫ" end
    else
        openVisitPanel()
    end
end)
visitClose.Activated:Connect(function() visitPanel.Visible = false end)

local lastRaidSnapshot
local refreshRaidBoard
local function invokeRaid(payload, silent)
    local success, response = pcall(function()
        return raidRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        if not silent then showNotice("Не удалось связаться с доской рейдов.") end
        return nil
    end
    if not response.Ok then
        if not silent then showNotice(response.Message or "Действие рейда не выполнено.") end
        return nil
    end
    if response.Message and not silent then showNotice(response.Message) end
    return response
end

local function clearRaidList()
    for _, child in ipairs(raidList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") or child:IsA("TextButton") then child:Destroy() end
    end
end

local function raidTime(seconds)
    local safe = math.max(0, math.floor(tonumber(seconds) or 0))
    return string.format("%d:%02d", math.floor(safe / 60), safe % 60)
end

local function renderRaidBoard(response)
    if not response then return end
    lastRaidSnapshot = response
    local state = response.Self or {}
    if state.Protected then
        raidStatus.Text = "ЗАЩИТА НОВИЧКА\n" .. tostring(state.ProtectionReason or "Рейды пока недоступны.")
    elseif response.Match then
        if response.Match.State == "ACTIVE" then
            raidStatus.Text = "РЕЙД ИДЁТ · " .. tostring(response.Match.Opponent)
                .. "\nЯдро: " .. tostring(response.Match.CoreHealth or 100) .. " / 100 · осталось " .. raidTime(response.Match.ExpiresIn)
        else
            raidStatus.Text = "ВЫЗОВ ПОДТВЕРЖДЁН · " .. tostring(response.Match.Opponent)
                .. "\nАрена готовится: " .. raidTime(response.Match.ExpiresIn)
        end
    elseif response.Outgoing then
        raidStatus.Text = "ОЖИДАЕМ ОТВЕТА ОТ " .. tostring(response.Outgoing.DisplayName)
            .. "\nВызов истечёт через " .. raidTime(response.Outgoing.ExpiresIn) .. "."
    else
        raidStatus.Text = "Уровень " .. tostring(state.Level or 1)
            .. " · сервер: " .. tostring(response.ServerPlayers or 1) .. " игроков"
            .. "\nОкна добровольного участия действуют 10 минут."
    end

    raidTestAccess.Text = state.StudioAccessOverride and "ТЕСТ: ВЕРНУТЬ ЗАЩИТУ" or "ТЕСТ: ОТКРЫТЬ ДОСТУП К РЕЙДАМ"
    local canToggle = not state.Protected and not response.Match
    raidAttackToggle.Active = canToggle
    raidDefenseToggle.Active = canToggle
    raidAttackToggle.AutoButtonColor = canToggle
    raidDefenseToggle.AutoButtonColor = canToggle
    raidAttackToggle.BackgroundColor3 = state.AttackReady and Color3.fromRGB(58, 135, 97) or Color3.fromRGB(137, 83, 67)
    raidAttackToggle.Text = state.AttackReady and ("ГОТОВ · " .. raidTime(state.AttackSeconds)) or "ГОТОВ К РЕЙДУ"
    raidDefenseToggle.BackgroundColor3 = state.DefenseOpen and Color3.fromRGB(58, 135, 97) or Color3.fromRGB(72, 119, 93)
    raidDefenseToggle.Text = state.DefenseOpen and ("ГНЕЗДО ОТКРЫТО · " .. raidTime(state.DefenseSeconds)) or "ОТКРЫТЬ ГНЕЗДО"

    local incoming = response.Incoming
    raidIncoming.Visible = incoming ~= nil
    if incoming then
        raidIncomingText.Text = tostring(incoming.DisplayName) .. " вызывает тебя на добровольный рейд.\nОтветь за " .. raidTime(incoming.ExpiresIn) .. "."
    end
    raidAccept.Active = incoming ~= nil
    raidDecline.Active = incoming ~= nil

    clearRaidList()
    local order = 0
    if response.Match then
        local cancel = Instance.new("TextButton")
        cancel.LayoutOrder = order
        cancel.Size = UDim2.new(1, -6, 0, 38)
        cancel.BackgroundColor3 = Color3.fromRGB(142, 78, 81)
        cancel.Text = response.Match.State == "ACTIVE" and "ПОКИНУТЬ РЕЙД БЕЗ НАГРАДЫ" or "ОТМЕНИТЬ ПОДТВЕРЖДЁННЫЙ ВЫЗОВ"
        cancel.TextColor3 = Color3.new(1, 1, 1)
        cancel.TextSize = 10
        cancel.Font = Enum.Font.GothamBlack
        cancel.Parent = raidList
        addCorner(cancel, 9)
        cancel.Activated:Connect(function()
            invokeRaid({ Action = "CancelMatch" })
            refreshRaidBoard(true)
        end)
        return
    end

    if response.Outgoing then
        local cancel = Instance.new("TextButton")
        cancel.LayoutOrder = order
        cancel.Size = UDim2.new(1, -6, 0, 38)
        cancel.BackgroundColor3 = Color3.fromRGB(142, 78, 81)
        cancel.Text = "ОТМЕНИТЬ ВЫЗОВ"
        cancel.TextColor3 = Color3.new(1, 1, 1)
        cancel.TextSize = 11
        cancel.Font = Enum.Font.GothamBlack
        cancel.Parent = raidList
        addCorner(cancel, 9)
        cancel.Activated:Connect(function()
            invokeRaid({ Action = "CancelChallenge" })
            refreshRaidBoard(true)
        end)
        order += 1
    end

    if #((response.Targets) or {}) == 0 then
        local empty = Instance.new("TextLabel")
        empty.LayoutOrder = order
        empty.Size = UDim2.new(1, -6, 0, 54)
        empty.BackgroundTransparency = 1
        empty.Text = state.Protected
            and "После окончания защиты новичка здесь появятся доступные рейды."
            or (state.AttackReady and "Пока никто не открыл своё гнездо для рейда." or "Включи «ГОТОВ К РЕЙДУ», чтобы увидеть открытые гнёзда.")
        empty.TextColor3 = Color3.fromRGB(198, 190, 195)
        empty.TextSize = 11
        empty.TextWrapped = true
        empty.Font = Enum.Font.GothamMedium
        empty.Parent = raidList
        return
    end

    for index, target in ipairs(response.Targets) do
        local entry = target
        local row = Instance.new("Frame")
        row.LayoutOrder = order + index
        row.Size = UDim2.new(1, -6, 0, 58)
        row.BackgroundColor3 = Color3.fromRGB(61, 55, 69)
        row.BorderSizePixel = 0
        row.Parent = raidList
        addCorner(row, 9)

        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(10, 6)
        name.Size = UDim2.new(1, -126, 0, 22)
        name.Font = Enum.Font.GothamBold
        name.Text = tostring(entry.DisplayName)
        name.TextColor3 = Color3.fromRGB(255, 230, 211)
        name.TextSize = 12
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.Parent = row

        local detail = Instance.new("TextLabel")
        detail.BackgroundTransparency = 1
        detail.Position = UDim2.fromOffset(10, 29)
        detail.Size = UDim2.new(1, -126, 0, 18)
        detail.Font = Enum.Font.Gotham
        detail.Text = "Уровень " .. tostring(entry.Level) .. " · окно " .. raidTime(entry.SecondsRemaining)
        detail.TextColor3 = Color3.fromRGB(194, 190, 203)
        detail.TextSize = 10
        detail.TextXAlignment = Enum.TextXAlignment.Left
        detail.Parent = row

        local challenge = Instance.new("TextButton")
        challenge.AnchorPoint = Vector2.new(1, 0.5)
        challenge.Position = UDim2.new(1, -7, 0.5, 0)
        challenge.Size = UDim2.fromOffset(108, 38)
        challenge.BackgroundColor3 = Color3.fromRGB(170, 93, 73)
        challenge.Text = "ВЫЗВАТЬ"
        challenge.TextColor3 = Color3.new(1, 1, 1)
        challenge.TextSize = 10
        challenge.Font = Enum.Font.GothamBlack
        challenge.Active = state.AttackReady == true and response.Outgoing == nil
        challenge.Parent = row
        addCorner(challenge, 8)
        challenge.Activated:Connect(function()
            challenge.Active = false
            invokeRaid({ Action = "Challenge", TargetUserId = entry.UserId })
            refreshRaidBoard(true)
        end)
    end
end

refreshRaidBoard = function(silent)
    local response = invokeRaid({ Action = "Get" }, silent)
    if response then renderRaidBoard(response) end
    return response
end

raidTestAccess.Activated:Connect(function()
    if not RunService:IsStudio() then return end
    local state = lastRaidSnapshot and lastRaidSnapshot.Self
    local action = state and state.StudioAccessOverride and "DevResetAccess" or "DevGrantAccess"
    invokeRaid({ Action = action })
    refreshRaidBoard(true)
end)
raidAttackToggle.Activated:Connect(function()
    local current = lastRaidSnapshot and lastRaidSnapshot.Self
    if not current then refreshRaidBoard(true); return end
    invokeRaid({ Action = "SetAttackReady", Enabled = not current.AttackReady })
    refreshRaidBoard(true)
end)
raidDefenseToggle.Activated:Connect(function()
    local current = lastRaidSnapshot and lastRaidSnapshot.Self
    if not current then refreshRaidBoard(true); return end
    invokeRaid({ Action = "SetDefenseOpen", Enabled = not current.DefenseOpen })
    refreshRaidBoard(true)
end)
raidAccept.Activated:Connect(function()
    invokeRaid({ Action = "Accept" })
    refreshRaidBoard(true)
end)
raidDecline.Activated:Connect(function()
    invokeRaid({ Action = "Decline" })
    refreshRaidBoard(true)
end)
raidButton.Activated:Connect(function()
    raidPanel.Visible = true
    refreshRaidBoard(true)
end)
raidClose.Activated:Connect(function() raidPanel.Visible = false end)

local raidSynergyToast = Instance.new("Frame")
raidSynergyToast.Name = "RaidSynergyActivationToast"
raidSynergyToast.AnchorPoint = Vector2.new(0.5, 0)
raidSynergyToast.Position = UDim2.new(0.5, 0, 0, 14)
raidSynergyToast.Size = UDim2.new(0.85, 0, 0, 62)
raidSynergyToast.BackgroundColor3 = Color3.fromRGB(25, 34, 45)
raidSynergyToast.BackgroundTransparency = 1
raidSynergyToast.BorderSizePixel = 0
raidSynergyToast.Visible = false
raidSynergyToast.ZIndex = 100
raidSynergyToast.Parent = gui
addCorner(raidSynergyToast, 13)
local raidSynergyToastSize = Instance.new("UISizeConstraint")
raidSynergyToastSize.MinSize = Vector2.new(240, 62)
raidSynergyToastSize.MaxSize = Vector2.new(390, 62)
raidSynergyToastSize.Parent = raidSynergyToast
local raidSynergyToastStroke = Instance.new("UIStroke")
raidSynergyToastStroke.Color = Color3.fromRGB(255, 213, 151)
raidSynergyToastStroke.Thickness = 1.5
raidSynergyToastStroke.Transparency = 1
raidSynergyToastStroke.Parent = raidSynergyToast

local raidSynergyToastTitle = Instance.new("TextLabel")
raidSynergyToastTitle.BackgroundTransparency = 1
raidSynergyToastTitle.Position = UDim2.fromOffset(12, 7)
raidSynergyToastTitle.Size = UDim2.new(1, -24, 0, 17)
raidSynergyToastTitle.Font = Enum.Font.GothamBlack
raidSynergyToastTitle.Text = "СИНЕРГИЯ АКТИВИРОВАНА"
raidSynergyToastTitle.TextColor3 = Color3.fromRGB(255, 225, 177)
raidSynergyToastTitle.TextSize = 10
raidSynergyToastTitle.TextTransparency = 1
raidSynergyToastTitle.TextXAlignment = Enum.TextXAlignment.Center
raidSynergyToastTitle.ZIndex = 101
raidSynergyToastTitle.Parent = raidSynergyToast

local raidSynergyToastBody = Instance.new("TextLabel")
raidSynergyToastBody.BackgroundTransparency = 1
raidSynergyToastBody.Position = UDim2.fromOffset(12, 26)
raidSynergyToastBody.Size = UDim2.new(1, -24, 0, 27)
raidSynergyToastBody.Font = Enum.Font.GothamBold
raidSynergyToastBody.Text = "Триада"
raidSynergyToastBody.TextColor3 = Color3.fromRGB(245, 242, 226)
raidSynergyToastBody.TextSize = 11
raidSynergyToastBody.TextWrapped = true
raidSynergyToastBody.TextTransparency = 1
raidSynergyToastBody.TextXAlignment = Enum.TextXAlignment.Center
raidSynergyToastBody.ZIndex = 101
raidSynergyToastBody.Parent = raidSynergyToast

local raidSynergyToastToken = 0
local lastRaidSynergyPulse = ""
local raidSynergyToastColors = {
    LIVING_BASTION = Color3.fromRGB(126, 221, 198),
    ASSAULT_FORMATION = Color3.fromRGB(255, 164, 104),
    COORDINATED_ASSAULT = Color3.fromRGB(184, 160, 255),
    TRIAD = Color3.fromRGB(255, 213, 151),
}

local function showRaidSynergyToast(synergyId, synergyName, description)
    raidSynergyToastToken += 1
    local token = raidSynergyToastToken
    local accent = raidSynergyToastColors[synergyId] or Color3.fromRGB(255, 213, 151)
    raidSynergyToastStroke.Color = accent
    raidSynergyToastTitle.TextColor3 = accent
    raidSynergyToastBody.Text = synergyName .. " · " .. description
    raidSynergyToast.Visible = true
    raidSynergyToast.BackgroundTransparency = 1
    raidSynergyToastStroke.Transparency = 1
    raidSynergyToastTitle.TextTransparency = 1
    raidSynergyToastBody.TextTransparency = 1

    TweenService:Create(raidSynergyToast, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 0.1,
    }):Play()
    TweenService:Create(raidSynergyToastStroke, TweenInfo.new(0.2), { Transparency = 0.12 }):Play()
    TweenService:Create(raidSynergyToastTitle, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()
    TweenService:Create(raidSynergyToastBody, TweenInfo.new(0.2), { TextTransparency = 0 }):Play()

    task.delay(2.25, function()
        if token ~= raidSynergyToastToken or not raidSynergyToast.Parent then return end
        TweenService:Create(raidSynergyToast, TweenInfo.new(0.24), { BackgroundTransparency = 1 }):Play()
        TweenService:Create(raidSynergyToastStroke, TweenInfo.new(0.24), { Transparency = 1 }):Play()
        TweenService:Create(raidSynergyToastTitle, TweenInfo.new(0.24), { TextTransparency = 1 }):Play()
        TweenService:Create(raidSynergyToastBody, TweenInfo.new(0.24), { TextTransparency = 1 }):Play()
        task.delay(0.26, function()
            if token == raidSynergyToastToken and raidSynergyToast.Parent then
                raidSynergyToast.Visible = false
            end
        end)
    end)
end

local function updateRaidArenaHud()
    local active = player:GetAttribute("RaidArenaActive") == true
    raidArenaHud.Visible = active
    if not active then return end
    raidPanel.Visible = false
    local role = player:GetAttribute("RaidArenaRole")
    local opponent = player:GetAttribute("RaidArenaOpponentName") or "соперник"
    local health = math.clamp(math.floor(tonumber(player:GetAttribute("RaidArenaCoreHealth")) or 100), 0, 100)
    local remaining = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaTimeRemaining")) or 0))
    local selfHealth = math.clamp(math.floor(tonumber(player:GetAttribute("RaidArenaCombatHealth")) or 100), 0, 100)
    local opponentHealth = math.clamp(math.floor(tonumber(player:GetAttribute("RaidArenaOpponentCombatHealth")) or 100), 0, 100)
    local guardActive = player:GetAttribute("RaidArenaGuardActive") == true
    local guardCooldown = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaGuardCooldown")) or 0))
    raidArenaRole.Text = (role == "ATTACKER" and "АТАКА" or "ЗАЩИТА") .. " · " .. tostring(opponent)
    raidArenaObjective.Text = string.format("ЯДРО ГНЕЗДА · %d / 100     ВРЕМЯ · %s", health, raidTime(remaining))
    raidArenaCombatStatus.Text = string.format("ТЫ %d / 100  ·  СОПЕРНИК %d / 100", selfHealth, opponentHealth)
    local defenseCount = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaDefenseCount")) or 0))
    raidArenaDefenseStatus.Text = defenseCount > 0
        and ("ОБОРОНА ГНЕЗДА · " .. tostring(defenseCount) .. " СООРУЖЕНИЙ")
        or "ОБОРОНА ГНЕЗДА · НЕТ СООРУЖЕНИЙ"
    local petName = player:GetAttribute("RaidArenaPetName") or ""
    local petAbilityName = player:GetAttribute("RaidArenaPetAbilityName") or ""
    local petRole = player:GetAttribute("RaidArenaPetRole") or ""
    local petLevel = math.clamp(math.floor(tonumber(player:GetAttribute("RaidArenaPetLevel")) or 0), 0, 10)
    local petPowerLabel = player:GetAttribute("RaidArenaPetPowerLabel") or ""
    local synergyId = player:GetAttribute("RaidArenaSynergyId") or ""
    local synergyName = player:GetAttribute("RaidArenaSynergyName") or ""
    local synergyDescription = player:GetAttribute("RaidArenaSynergyDescription") or ""
    local synergyPulse = player:GetAttribute("RaidArenaSynergyPulse") or ""
    local petCooldown = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaPetCooldown")) or 0))
    local petShield = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaPetShield")) or 0))
    local petShieldSeconds = math.max(0, math.floor(tonumber(player:GetAttribute("RaidArenaPetShieldSeconds")) or 0))
    local roleLabel = petRole == "GUARDIAN" and "СТРАЖ" or (petRole == "HEALER" and "ЦЕЛИТЕЛЬ" or (petRole == "HUNTER" and "ОХОТНИК" or ""))
    raidArenaPetStatus.Text = petAbilityName ~= ""
        and string.format("СПУТНИК · %s · ур.%d · %s · %s%s", petName, petLevel, roleLabel, petPowerLabel,
            petShield > 0 and (" · ЩИТ " .. tostring(petShield) .. " / " .. tostring(petShieldSeconds) .. "с") or "")
        or "БОЕВОЙ ПИТОМЕЦ · НЕ ВЫБРАН"
    raidArenaSynergyStatus.Text = synergyName ~= ""
        and ("СИНЕРГИЯ · " .. synergyName .. " · " .. synergyDescription)
        or "СИНЕРГИЯ · НЕТ · нужны 2 разные роли"
    raidArenaSynergyStatus.TextColor3 = synergyName ~= ""
        and (raidSynergyToastColors[synergyId] or Color3.fromRGB(255, 213, 151))
        or Color3.fromRGB(185, 190, 198)
    if synergyPulse ~= "" and synergyName ~= "" and synergyPulse ~= lastRaidSynergyPulse then
        lastRaidSynergyPulse = synergyPulse
        showRaidSynergyToast(synergyId, synergyName, synergyDescription)
    end
    raidArenaPetAbility.Visible = petAbilityName ~= ""
    raidArenaPetAbility.Text = petCooldown > 0
        and ("НАВЫК · " .. tostring(petCooldown) .. " С")
        or ("ИСПОЛЬЗОВАТЬ · " .. petAbilityName)
    raidArenaPetAbility.BackgroundColor3 = petCooldown > 0
        and Color3.fromRGB(76, 84, 96) or Color3.fromRGB(88, 126, 111)
    raidArenaStrike.Visible = true
    raidArenaGuard.Visible = true
    raidArenaGuard.Text = guardActive and "БЛОК АКТИВЕН" or (guardCooldown > 0 and ("БЛОК · " .. tostring(guardCooldown) .. " С") or "ПАРИРОВАТЬ")
    raidArenaGuard.BackgroundColor3 = guardActive and Color3.fromRGB(66, 151, 176)
        or (guardCooldown > 0 and Color3.fromRGB(76, 83, 100) or Color3.fromRGB(69, 126, 157))
    local hasDefenses = defenseCount > 0
    raidArenaAttack.Visible = role == "ATTACKER"
    raidArenaRepair.Visible = role == "DEFENDER"
    raidArenaDefenseAttack.Visible = role == "ATTACKER" and hasDefenses
    raidArenaDefenseRepair.Visible = role == "DEFENDER" and hasDefenses
    raidArenaAttack.Size = hasDefenses and UDim2.new(0.5, -15, 0, 34) or UDim2.new(1, -20, 0, 34)
    raidArenaRepair.Size = hasDefenses and UDim2.new(0.5, -15, 0, 34) or UDim2.new(1, -20, 0, 34)
end

raidArenaStrike.Activated:Connect(function()
    invokeRaid({ Action = "StrikeOpponent" })
    updateRaidArenaHud()
end)
raidArenaGuard.Activated:Connect(function()
    invokeRaid({ Action = "RaiseGuard" })
    updateRaidArenaHud()
end)
raidArenaAttack.Activated:Connect(function()
    invokeRaid({ Action = "AttackCore" })
    updateRaidArenaHud()
end)
raidArenaRepair.Activated:Connect(function()
    invokeRaid({ Action = "ReinforceCore" })
    updateRaidArenaHud()
end)
raidArenaDefenseAttack.Activated:Connect(function()
    invokeRaid({ Action = "AttackDefense" })
    updateRaidArenaHud()
end)
raidArenaDefenseRepair.Activated:Connect(function()
    invokeRaid({ Action = "RepairDefense" })
    updateRaidArenaHud()
end)
raidArenaPetAbility.Activated:Connect(function()
    invokeRaid({ Action = "UsePetAbility" })
    updateRaidArenaHud()
end)
raidArenaExit.Activated:Connect(function()
    invokeRaid({ Action = "CancelMatch" })
    updateRaidArenaHud()
    refreshRaidBoard(true)
end)

for _, attribute in ipairs({
    "RaidArenaActive", "RaidArenaRole", "RaidArenaOpponentName",
    "RaidArenaCoreHealth", "RaidArenaTimeRemaining",
    "RaidArenaCombatHealth", "RaidArenaOpponentCombatHealth",
    "RaidArenaGuardActive", "RaidArenaGuardCooldown", "RaidArenaDefenseCount",
    "RaidArenaPetName", "RaidArenaPetAbilityName", "RaidArenaPetRole",
    "RaidArenaPetLevel", "RaidArenaPetPower", "RaidArenaPetPowerLabel",
    "RaidArenaSynergyId", "RaidArenaSynergyName", "RaidArenaSynergyDescription",
    "RaidArenaSynergyPulse", "RaidArenaPetCooldown", "RaidArenaPetShield", "RaidArenaPetShieldSeconds",
}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateRaidArenaHud)
end
updateRaidArenaHud()

task.spawn(function()
    while gui.Parent do
        task.wait(4)
        if raidPanel.Visible then refreshRaidBoard(true) end
    end
end)

local function invokeContest(payload)
    local success, response = pcall(function()
        return contestRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось загрузить конкурс островов.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Действие конкурса не выполнено.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response
end

local contestData
local selectedContestCategory = "Cozy"
local function clearContestList()
    for _, child in ipairs(contestList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
end

local function addContestLabel(text, order, height, color)
    local label = Instance.new("TextLabel")
    label.LayoutOrder = order
    label.Size = UDim2.new(1, -8, 0, height or 28)
    label.BackgroundTransparency = 1
    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(226, 231, 241)
    label.TextSize = 12
    label.TextWrapped = true
    label.TextXAlignment = Enum.TextXAlignment.Left
    label.Font = Enum.Font.GothamBold
    label.Parent = contestList
    return label
end

local function renderContest()
    if not contestData then return end
    clearContestList()
    for _, child in ipairs(contestTabs:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local category
    for _, item in ipairs(contestData.Categories or {}) do
        if item.Id == selectedContestCategory then category = item end
    end
    if not category then
        category = (contestData.Categories or {})[1]
        if not category then return end
        selectedContestCategory = category.Id
    end

    for index, item in ipairs(contestData.Categories or {}) do
        local categoryItem = item
        local tab = Instance.new("TextButton")
        tab.LayoutOrder = index
        tab.Size = UDim2.new(1/3, -5, 1, 0)
        tab.BackgroundColor3 = categoryItem.Id == selectedContestCategory and Color3.fromRGB(155, 112, 62) or Color3.fromRGB(75, 83, 103)
        tab.Text = categoryItem.Name
        tab.TextColor3 = Color3.new(1, 1, 1)
        tab.TextSize = 10
        tab.Font = Enum.Font.GothamBlack
        tab.Parent = contestTabs
        addCorner(tab, 8)
        tab.Activated:Connect(function()
            selectedContestCategory = categoryItem.Id
            renderContest()
        end)
    end

    local testNote = contestData.IsLocalTest and "Локальный тест" or "Общая таблица"
    contestWeek.Text = "Неделя " .. tostring(contestData.Week or "—") .. " · " .. testNote
    addContestLabel(category.Description, 1, 34, Color3.fromRGB(235, 213, 173))
    addContestLabel("ЛУЧШИЕ ОСТРОВА НЕДЕЛИ", 2, 24, Color3.fromRGB(255, 220, 151))

    local standings = category.Standings or {}
    if #standings == 0 then
        addContestLabel("Пока нет голосов. Стань первым участником!", 3, 42)
    else
        for index, entry in ipairs(standings) do
            local medal = index == 1 and "🥇" or (index == 2 and "🥈" or (index == 3 and "🥉" or tostring(index) .. "."))
            addContestLabel(string.format("%s  %s  —  %d голосов", medal, entry.DisplayName, entry.Votes or 0), index + 2, 28)
        end
    end

    local nomineeOrder = #standings + 4
    addContestLabel("ОСТРОВА ЭТОГО СЕРВЕРА", nomineeOrder, 24, Color3.fromRGB(255, 220, 151))
    local nominees = contestData.Nominees or {}
    if #nominees == 0 then
        addContestLabel("Другие игроки появятся здесь, когда присоединятся к серверу.", nomineeOrder + 1, 44)
    else
        for index, nominee in ipairs(nominees) do
            local nomineeEntry = nominee
            local row = Instance.new("Frame")
            row.LayoutOrder = nomineeOrder + index
            row.Size = UDim2.new(1, -8, 0, 54)
            row.BackgroundColor3 = Color3.fromRGB(62, 70, 88)
            row.BorderSizePixel = 0
            row.Parent = contestList
            addCorner(row, 9)

            local name = Instance.new("TextLabel")
            name.BackgroundTransparency = 1
            name.Position = UDim2.fromOffset(10, 5)
            name.Size = UDim2.new(1, -120, 1, -10)
            name.Text = nomineeEntry.DisplayName .. " · ур. " .. tostring(nomineeEntry.Level or 1)
            name.TextColor3 = Color3.fromRGB(240, 242, 248)
            name.TextSize = 11
            name.TextWrapped = true
            name.TextXAlignment = Enum.TextXAlignment.Left
            name.Font = Enum.Font.GothamMedium
            name.Parent = row

            local vote = Instance.new("TextButton")
            vote.AnchorPoint = Vector2.new(1, 0.5)
            vote.Position = UDim2.new(1, -7, 0.5, 0)
            vote.Size = UDim2.fromOffset(104, 36)
            vote.BackgroundColor3 = category.HasVoted and Color3.fromRGB(83, 91, 104) or Color3.fromRGB(93, 142, 112)
            vote.Text = category.HasVoted and "ГОЛОС ОТДАН" or "ГОЛОСОВАТЬ"
            vote.TextColor3 = Color3.new(1, 1, 1)
            vote.TextSize = 9
            vote.Font = Enum.Font.GothamBlack
            vote.Active = not category.HasVoted
            vote.Parent = row
            addCorner(vote, 8)
            vote.Activated:Connect(function()
                if category.HasVoted then return end
                vote.Active = false
                local result = invokeContest({
                    Action = "Vote",
                    Category = selectedContestCategory,
                    UserId = nomineeEntry.UserId,
                })
                if result then
                    category.HasVoted = true
                    renderContest()
                else
                    vote.Active = true
                end
            end)
        end
    end
end

local function openContestPanel()
    local response = invokeContest({ Action = "List" })
    if response then
        contestData = response
        contestPanel.Visible = true
        contestTabs.Visible = true
        contestTitle.Text = "ЕЖЕНЕДЕЛЬНЫЙ КОНКУРС"
        renderContest()
    end
end

local function openHallPanel()
    local response = invokeContest({ Action = "List" })
    if response then
        contestData = response
        contestPanel.Visible = true
        contestTabs.Visible = false
        contestTitle.Text = "ЗАЛ СЛАВЫ NEST RAIDERS"
        contestWeek.Text = "Победители прошлых недель · награды только за достижения"
        clearContestList()

        local history = response.History or {}
        if #history == 0 then
            addContestLabel("Пока нет завершённых конкурсов. Первые победители появятся после окончания недели!", 1, 64, Color3.fromRGB(255, 220, 151))
        else
            local order = 1
            for _, archive in ipairs(history) do
                addContestLabel("НЕДЕЛЯ " .. tostring(archive.Week), order, 25, Color3.fromRGB(255, 220, 151))
                order += 1
                local archiveWeek = archive.Week
                for _, categoryId in ipairs({"Cozy", "Nature", "Fantasy"}) do
                    local awardCategoryId = categoryId
                    local winners = archive.Categories and archive.Categories[awardCategoryId] or {}
                    local categoryNames = { Cozy = "Уют", Nature = "Природа", Fantasy = "Фэнтези" }
                    addContestLabel(categoryNames[awardCategoryId] or awardCategoryId, order, 21, Color3.fromRGB(208, 218, 238))
                    order += 1
                    if #winners == 0 then
                        addContestLabel("Нет призёров", order, 22)
                        order += 1
                    else
                        for _, winner in ipairs(winners) do
                            local winnerEntry = winner
                            local medal = winnerEntry.Place == 1 and "🥇" or (winnerEntry.Place == 2 and "🥈" or "🥉")
                            local awardKey = archiveWeek .. "_" .. awardCategoryId
                            local alreadyClaimed = response.ClaimedTrophies
                                and response.ClaimedTrophies[awardKey] ~= nil
                            local row = Instance.new("Frame")
                            row.LayoutOrder = order
                            row.Size = UDim2.new(1, -8, 0, 48)
                            row.BackgroundColor3 = Color3.fromRGB(62, 70, 88)
                            row.BorderSizePixel = 0
                            row.Parent = contestList
                            addCorner(row, 9)

                            local name = Instance.new("TextLabel")
                            name.BackgroundTransparency = 1
                            name.Position = UDim2.fromOffset(9, 4)
                            name.Size = UDim2.new(1, -112, 1, -8)
                            name.Text = string.format("%s %s · %d голосов", medal, winnerEntry.DisplayName, winnerEntry.Votes or 0)
                            name.TextColor3 = Color3.fromRGB(240, 242, 248)
                            name.TextSize = 10
                            name.TextWrapped = true
                            name.TextXAlignment = Enum.TextXAlignment.Left
                            name.Font = Enum.Font.GothamBold
                            name.Parent = row

                            if winnerEntry.UserId == player.UserId then
                                local claim = Instance.new("TextButton")
                                claim.AnchorPoint = Vector2.new(1, 0.5)
                                claim.Position = UDim2.new(1, -6, 0.5, 0)
                                claim.Size = UDim2.fromOffset(94, 34)
                                claim.BackgroundColor3 = alreadyClaimed and Color3.fromRGB(83, 91, 104) or Color3.fromRGB(166, 126, 64)
                                claim.Text = alreadyClaimed and "ПОЛУЧЕНО" or "ЗАБРАТЬ КУБОК"
                                claim.TextColor3 = Color3.new(1, 1, 1)
                                claim.TextSize = 8
                                claim.Font = Enum.Font.GothamBlack
                                claim.Active = not alreadyClaimed
                                claim.Parent = row
                                addCorner(claim, 8)
                                claim.Activated:Connect(function()
                                    if alreadyClaimed then return end
                                    claim.Active = false
                                    local result = invokeContest({
                                        Action = "ClaimTrophy",
                                        Week = archiveWeek,
                                        Category = awardCategoryId,
                                    })
                                    if result then
                                        response.ClaimedTrophies = response.ClaimedTrophies or {}
                                        response.ClaimedTrophies[awardKey] = {
                                            Week = archiveWeek,
                                            Category = awardCategoryId,
                                            Place = winnerEntry.Place,
                                        }
                                        claim.Text = "ПОЛУЧЕНО"
                                        claim.BackgroundColor3 = Color3.fromRGB(83, 91, 104)
                                        claim.Active = false
                                        showNotice(result.Message or "Кубок установлен в твоём гнезде!")
                                    else
                                        claim.Active = true
                                    end
                                end)
                            end
                            order += 1
                        end
                    end
                end
            end
        end
        contestPanel.Visible = true
    end
end

contestButton.Activated:Connect(openContestPanel)
hallButton.Activated:Connect(openHallPanel)
contestClose.Activated:Connect(function()
    contestPanel.Visible = false
    contestTabs.Visible = true
    contestTitle.Text = "ЕЖЕНЕДЕЛЬНЫЙ КОНКУРС"
end)

local activeDecorDrag = nil
local dragPreview = nil
local dragRotation = 0
local function getOwnedPlotGrass()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local island = world and world:FindFirstChild("StarterIsland")
    local plots = island and island:FindFirstChild("PlayerPlots")
    if not plots then return nil end
    for _, plot in ipairs(plots:GetChildren()) do
        if plot:GetAttribute("OwnerUserId") == player.UserId then
            return plot:FindFirstChild("PlotGrass")
        end
    end
    return nil
end

local function stopDecorDrag(reopenPanel)
    activeDecorDrag = nil
    dragRotation = 0
    if dragPreview then dragPreview:Destroy(); dragPreview = nil end
    if dragHint then dragHint.Visible = false end
    if dragRotateButton then dragRotateButton.Visible = false end
    if dragCancelButton then dragCancelButton.Visible = false end
    if reopenPanel then decorPanel.Visible = true end
end

local function startDecorDrag(slot, item)
    stopDecorDrag()
    local grass = getOwnedPlotGrass()
    if not grass then
        showNotice("Не удалось найти твоё гнездо.")
        return
    end
    activeDecorDrag = { Slot = slot, Item = item, Grass = grass }
    dragRotation = item.Rotation or 0
    decorPanel.Visible = false

    dragPreview = Instance.new("Part")
    dragPreview.Name = "NestDecorPlacementPreview"
    dragPreview.Size = Vector3.new(2.2, 0.25, 2.2)
    dragPreview.Anchored = true
    dragPreview.CanCollide = false
    dragPreview.CanTouch = false
    dragPreview.CanQuery = false
    dragPreview.Material = Enum.Material.Neon
    dragPreview.Color = Color3.fromRGB(105, 238, 176)
    dragPreview.Transparency = 0.38
    dragPreview.Parent = Workspace

    if dragHint then
        dragHint.Text = "Выбери место на своём острове · R — поворот · Esc — отмена"
        dragHint.Visible = true
    end
    if dragRotateButton then dragRotateButton.Visible = true end
    if dragCancelButton then dragCancelButton.Visible = true end
    showNotice("Режим размещения: нажми на остров, чтобы переместить украшение.")
end

local function getDecorPlacementFromScreen(screenPosition)
    if not activeDecorDrag or not activeDecorDrag.Grass then return nil end
    local camera = Workspace.CurrentCamera
    if not camera then return nil end
    local ray = camera:ScreenPointToRay(screenPosition.X, screenPosition.Y)
    local params = RaycastParams.new()
    params.FilterType = Enum.RaycastFilterType.Include
    params.FilterDescendantsInstances = { activeDecorDrag.Grass }
    local result = Workspace:Raycast(ray.Origin, ray.Direction * 1000, params)
    if not result then return nil end

    local center = activeDecorDrag.Grass.Position
    local x = math.clamp(math.floor((result.Position.X - center.X) / 2 + 0.5) * 2, -14, 14)
    local z = math.clamp(math.floor((result.Position.Z - center.Z) / 2 + 0.5) * 2, -14, 14)
    return {
        X = x,
        Z = z,
        WorldPosition = Vector3.new(center.X + x, activeDecorDrag.Grass.Position.Y + activeDecorDrag.Grass.Size.Y / 2 + 0.2, center.Z + z),
    }
end

local function updateDecorPreview(screenPosition)
    if not activeDecorDrag or not dragPreview then return nil end
    local placement = getDecorPlacementFromScreen(screenPosition)
    if placement then
        dragPreview.CFrame = CFrame.new(placement.WorldPosition) * CFrame.Angles(0, math.rad(dragRotation), 0)
        dragPreview.Transparency = 0.38
        return placement
    end
    dragPreview.Transparency = 0.78
    return nil
end

local function confirmDecorDrag(screenPosition)
    if not activeDecorDrag then return end
    local placement = getDecorPlacementFromScreen(screenPosition)
    if not placement then
        showNotice("Выбери поверхность своего острова.")
        return
    end
    local drag = activeDecorDrag
    local updated = invokeDecor({
        Action = "Move",
        Slot = drag.Slot,
        X = placement.X,
        Z = placement.Z,
        Rotation = dragRotation,
    })
    if updated then
        stopDecorDrag(true)
        renderDecor(updated)
    end
end

local function openDecor()
    decorPanel.Visible = true
    local data = invokeDecor({ Action = "Get" })
    if data then renderDecor(data) end
end

decorButton.Activated:Connect(openDecor)
decorClose.Activated:Connect(function() stopDecorDrag(false); decorPanel.Visible = false end)

UserInputService.InputChanged:Connect(function(input)
    if not activeDecorDrag then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement then
        updateDecorPreview(UserInputService:GetMouseLocation())
    elseif input.UserInputType == Enum.UserInputType.Touch then
        updateDecorPreview(input.Position)
    end
end)

dragRotateButton.Activated:Connect(function()
    if not activeDecorDrag then return end
    dragRotation = (dragRotation + 15) % 360
end)

dragCancelButton.Activated:Connect(function()
    stopDecorDrag(true)
end)

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if not activeDecorDrag then return end
    if input.KeyCode == Enum.KeyCode.Escape then
        stopDecorDrag(true)
        return
    end
    if input.KeyCode == Enum.KeyCode.R then
        dragRotation = (dragRotation + 15) % 360
        return
    end
    if gameProcessed then return end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        confirmDecorDrag(UserInputService:GetMouseLocation())
    elseif input.UserInputType == Enum.UserInputType.Touch then
        confirmDecorDrag(input.Position)
    end
end)

RunService.RenderStepped:Connect(function()
    if activeDecorDrag then
        updateDecorPreview(UserInputService:GetMouseLocation())
    end
end)



local selectedDisplaySlot = nil
local latestDisplayData = nil

local function invokeDisplay(payload)
    local success, response = pcall(function()
        return displayRemote:InvokeServer(payload)
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось связаться с гнездом.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Действие не выполнено.")
        return nil
    end
    if response.Message then showNotice(response.Message) end
    return response.Data
end

local renderDisplay

local function renderPicker(data)
    for _, child in ipairs(pickerList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
    if #(data.Available or {}) == 0 then
        local empty = Instance.new("TextLabel")
        empty.Size = UDim2.new(1, -8, 0, 56)
        empty.BackgroundTransparency = 1
        empty.Text = "Нет свободных питомцев. Сними питомца с команды или витрины."
        empty.TextColor3 = Color3.fromRGB(190, 204, 223)
        empty.TextWrapped = true
        empty.Font = Enum.Font.GothamMedium
        empty.TextSize = 13
        empty.Parent = pickerList
        return
    end
    for index, companion in ipairs(data.Available) do
        local card = Instance.new("Frame")
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 72)
        card.BackgroundColor3 = Color3.fromRGB(55, 70, 88)
        card.BorderSizePixel = 0
        card.Parent = pickerList
        addCorner(card, 10)

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Position = UDim2.fromOffset(10, 6)
        info.Size = UDim2.new(1, -122, 1, -12)
        info.Text = string.format("%s  %s\n%s · Ур. %d · +%d / 10 сек.", companion.Name, string.rep("★", companion.Stars or 1), companion.Rarity or "Обычный", companion.Level or 1, companion.Income or 0)
        info.TextColor3 = Color3.fromRGB(235, 239, 247)
        info.TextSize = 12
        info.TextWrapped = true
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Font = Enum.Font.GothamMedium
        info.Parent = card

        local choose = Instance.new("TextButton")
        choose.AnchorPoint = Vector2.new(1, 0.5)
        choose.Position = UDim2.new(1, -8, 0.5, 0)
        choose.Size = UDim2.fromOffset(104, 36)
        choose.BackgroundColor3 = Color3.fromRGB(83, 151, 103)
        choose.Text = "ПОСТАВИТЬ"
        choose.TextColor3 = Color3.new(1, 1, 1)
        choose.TextSize = 11
        choose.Font = Enum.Font.GothamBlack
        choose.Parent = card
        addCorner(choose, 8)
        choose.Activated:Connect(function()
            choose.Active = false
            local updated = invokeDisplay({ Action = "Place", Slot = selectedDisplaySlot, InstanceId = companion.InstanceId })
            if updated then
                pickerPanel.Visible = false
                latestDisplayData = updated
                renderDisplay(updated)
            else
                choose.Active = true
            end
        end)
    end
end

renderDisplay = function(data)
    if not data then return end
    latestDisplayData = data
    local filledSlots = 0
    for _, entry in ipairs(data.Displayed or {}) do
        if not entry.Empty then filledSlots += 1 end
    end
    displayIncome.Text = string.format("Занято витрин: %d / %d  ·  Доход: +%d монет каждые %d сек.\nНакоплено: %d монет", filledSlots, data.SlotLimit or 0, data.IncomePerTick or 0, data.TickSeconds or 10, data.StoredCoins or 0)
    collectDisplay.Text = "СОБРАТЬ · " .. tostring(data.StoredCoins or 0) .. " мон."
    collectDisplay.Active = (data.StoredCoins or 0) > 0
    collectDisplay.AutoButtonColor = collectDisplay.Active
    for _, child in ipairs(displayList:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then child:Destroy() end
    end
    for index, entry in ipairs(data.Displayed or {}) do
        local card = Instance.new("Frame")
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 210)
        card.BackgroundColor3 = Color3.fromRGB(49, 66, 83)
        card.BorderSizePixel = 0
        card.Parent = displayList
        addCorner(card, 10)

        local info = Instance.new("TextLabel")
        info.BackgroundTransparency = 1
        info.Position = UDim2.fromOffset(10, 7)
        info.Size = UDim2.new(1, -160, 1, -14)
        info.Text = entry.Empty and ("Витрина №" .. entry.Slot .. "\nСвободное место") or string.format("Витрина №%d · %s\n%s · +%d / 10 сек.\nХарактер: %s\nЛюбит: %s\nИгрушка: %s\n♥ %d%%  ·  🍖 %d%%  ·  ⚡ %d%%\n%s", entry.Slot, entry.Name, entry.Rarity or "Обычный", entry.Income or 0, entry.Personality or "Без характера", entry.FavoriteFood or "Обычный корм", entry.ToyName or "нет", entry.Mood or 50, entry.Hunger or 100, entry.Energy or 100, entry.IsSleeping and "Спит…" or "Бодрствует")
        info.TextColor3 = Color3.fromRGB(236, 241, 247)
        info.TextSize = 12
        info.TextWrapped = true
        info.TextXAlignment = Enum.TextXAlignment.Left
        info.Font = Enum.Font.GothamMedium
        info.Parent = card

        local action = Instance.new("TextButton")
        action.AnchorPoint = Vector2.new(1, 0.5)
        action.Position = UDim2.new(1, -8, 0, 10)
        action.AnchorPoint = Vector2.new(1, 0)
        action.Size = UDim2.fromOffset(102, 34)
        action.BackgroundColor3 = entry.Empty and Color3.fromRGB(83, 151, 103) or Color3.fromRGB(154, 91, 77)
        action.Text = entry.Empty and "ВЫБРАТЬ" or "СНЯТЬ"
        action.TextColor3 = Color3.new(1, 1, 1)
        action.TextSize = 11
        action.Font = Enum.Font.GothamBlack
        action.Parent = card
        addCorner(action, 8)
        action.Activated:Connect(function()
            if entry.Empty then
                selectedDisplaySlot = entry.Slot
                renderPicker(latestDisplayData)
                pickerPanel.Visible = true
            else
                action.Active = false
                local updated = invokeDisplay({ Action = "Remove", Slot = entry.Slot })
                if updated then renderDisplay(updated) else action.Active = true end
            end
        end)

        if not entry.Empty then
            local function addCareAction(label, interaction, xOffset, yOffset, color, width)
                local interact = Instance.new("TextButton")
                interact.AnchorPoint = Vector2.new(1, 0)
                interact.Position = UDim2.new(1, xOffset, 0, yOffset)
                interact.Size = UDim2.fromOffset(width or 68, 27)
                interact.BackgroundColor3 = color
                interact.Text = label
                interact.TextColor3 = Color3.new(1, 1, 1)
                interact.TextSize = 9
                interact.Font = Enum.Font.GothamBlack
                interact.Parent = card
                addCorner(interact, 8)
                interact.Activated:Connect(function()
                    interact.Active = false
                    local updated = invokeDisplay({
                        Action = "Interact",
                        Interaction = interaction,
                        InstanceId = entry.InstanceId,
                    })
                    if updated then renderDisplay(updated) else interact.Active = true end
                end)
            end
            addCareAction("ЛАСКА", "Pet", -80, 44, Color3.fromRGB(89, 143, 112))
            addCareAction("ИГРА", "Play", -8, 44, Color3.fromRGB(91, 126, 174))
            addCareAction("КОРМ 10мон.", "Feed", -80, 77, Color3.fromRGB(183, 139, 70))
            addCareAction("СОН", "Sleep", -8, 77, Color3.fromRGB(91, 104, 153))
            addCareAction("ЛАКОМСТВО 15мон.", "Treat", -8, 110, Color3.fromRGB(180, 115, 65), 140)
            addCareAction("ИГРАТЬ С ИГРУШКОЙ", "ToyPlay", -8, 143, Color3.fromRGB(91, 133, 173), 140)

            local toyChoices = {
                { Id = "MeadowBall", Label = "МЯЧ 25мон.", X = -152, Color = Color3.fromRGB(204, 111, 83) },
                { Id = "CozyPlush", Label = "ПЛЮШ 40мон.", X = -80, Color = Color3.fromRGB(139, 108, 185) },
                { Id = "WindSpinner", Label = "ВЕРТУШКА 35мон.", X = -8, Color = Color3.fromRGB(74, 159, 153) },
            }
            for _, toy in ipairs(toyChoices) do
                local toyButton = Instance.new("TextButton")
                toyButton.AnchorPoint = Vector2.new(1, 0)
                toyButton.Position = UDim2.new(1, toy.X, 0, 176)
                toyButton.Size = UDim2.fromOffset(68, 27)
                toyButton.BackgroundColor3 = toy.Color
                toyButton.Text = toy.Label
                toyButton.TextColor3 = Color3.new(1, 1, 1)
                toyButton.TextSize = 8
                toyButton.Font = Enum.Font.GothamBlack
                toyButton.Parent = card
                addCorner(toyButton, 8)
                toyButton.Activated:Connect(function()
                    toyButton.Active = false
                    local updated = invokeDisplay({
                        Action = "Interact",
                        Interaction = "EquipToy",
                        InstanceId = entry.InstanceId,
                        ToyId = toy.Id,
                    })
                    if updated then renderDisplay(updated) else toyButton.Active = true end
                end)
            end
        end
    end
end

local function openDisplay()
    displayPanel.Visible = true
    local data = invokeDisplay({ Action = "Get" })
    if data then renderDisplay(data) end
end

refreshNestIncome = function()
    local snapshot = invokeDisplay({ Action = "Get" })
    if not snapshot then
        nestIncomeValue.Text = "—"
        return
    end
    nestIncomeValue.Text = tostring(snapshot.IncomePerTick or 0)
end

nestDisplayShortcut.Activated:Connect(function()
    nestPanel.Visible = false
    openDisplay()
end)
nestDecorShortcut.Activated:Connect(function()
    nestPanel.Visible = false
    openDecor()
end)
nestBuildShortcut.Activated:Connect(function()
    nestPanel.Visible = false
    openBuild()
end)
nestUpgradeShortcut.Activated:Connect(function()
    if nestUpgradeShortcut.Active then nestUpgrade:Activate() end
end)

displayButton.Activated:Connect(openDisplay)
displayClose.Activated:Connect(function() displayPanel.Visible = false end)
pickerClose.Activated:Connect(function() pickerPanel.Visible = false end)
collectDisplay.Activated:Connect(function()
    collectDisplay.Active = false
    local data = invokeDisplay({ Action = "Collect" })
    if data then renderDisplay(data) else collectDisplay.Active = true end
end)

local function invokeCollectionBook()
    local success, response = pcall(function()
        return collectionRemote:InvokeServer({ Action = "Get" })
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось открыть книгу коллекционера.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Книга временно недоступна.")
        return nil
    end
    return response.Data
end

local latestCollectionData
local function renderCollectionBook(data)
    if not data then return end
    latestCollectionData = data
    bookProgress.Text = string.format("Открыто видов: %d / %d   ·   %d%%",
        data.Discovered or 0, data.Total or 0, data.CompletionPercent or 0)

    for _, child in ipairs(bookList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end

    for index, entry in ipairs(data.Entries or {}) do
        local query = string.lower(bookSearch.Text or "")
        -- Never let search reveal the identity of an undiscovered species.
        local searchable = string.lower(table.concat({
            tostring(entry.Discovered and entry.Name or ""),
            tostring(entry.Rarity or ""),
            tostring(entry.Discovered and entry.BiomeName or ""),
            tostring(entry.EggName or ""),
            tostring(entry.AcquisitionLabel or ""),
        }, " "))
        local matchesFilter = bookFilter == "Все"
            or (bookFilter == "Открытые" and entry.Discovered == true)
            or (bookFilter == "Не найдены" and entry.Discovered ~= true)
        if matchesFilter and (query == "" or string.find(searchable, query, 1, true)) then
        local card = Instance.new("Frame")
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 88)
        card.BackgroundColor3 = entry.Discovered and Color3.fromRGB(43, 64, 87) or Color3.fromRGB(35, 45, 61)
        card.BorderSizePixel = 0
        card.Parent = bookList
        addCorner(card, 11)
        local rarityColors = {
            ["Обычный"] = Color3.fromRGB(142, 157, 176),
            ["Необычный"] = Color3.fromRGB(104, 190, 132),
            ["Редкий"] = Color3.fromRGB(91, 157, 230),
            ["Эпический"] = Color3.fromRGB(170, 117, 224),
            ["Легендарный"] = Color3.fromRGB(239, 178, 78),
            ["Мифический"] = Color3.fromRGB(239, 112, 139),
            Common = Color3.fromRGB(142, 157, 176),
            Uncommon = Color3.fromRGB(104, 190, 132),
            Rare = Color3.fromRGB(91, 157, 230),
            Epic = Color3.fromRGB(170, 117, 224),
            Legendary = Color3.fromRGB(239, 178, 78),
            Mythic = Color3.fromRGB(239, 112, 139),
        }
        local rarityColor = rarityColors[entry.Rarity] or Color3.fromRGB(126, 151, 181)
        local accent = Instance.new("Frame")
        accent.Size = UDim2.new(0, 4, 1, -16)
        accent.Position = UDim2.fromOffset(5, 8)
        accent.BackgroundColor3 = rarityColor
        accent.BorderSizePixel = 0
        accent.Parent = card
        addCorner(accent, 3)

        local name = Instance.new("TextLabel")
        name.BackgroundTransparency = 1
        name.Position = UDim2.fromOffset(17, 8)
        name.Size = UDim2.new(1, -30, 0, 22)
        name.Font = Enum.Font.GothamBold
        name.Text = entry.Discovered and entry.Name or "???  ·  Не найден"
        name.TextColor3 = entry.Discovered and Color3.fromRGB(255, 231, 174) or Color3.fromRGB(153, 164, 184)
        name.TextSize = 14
        name.TextXAlignment = Enum.TextXAlignment.Left
        name.TextTruncate = Enum.TextTruncate.AtEnd
        name.Parent = card

        local rarity = Instance.new("TextLabel")
        rarity.BackgroundColor3 = rarityColor
        rarity.BackgroundTransparency = 0.12
        rarity.Position = UDim2.fromOffset(17, 33)
        rarity.Size = UDim2.fromOffset(78, 17)
        rarity.Font = Enum.Font.GothamBold
        rarity.Text = tostring(entry.Rarity or "Неизвестно"):upper()
        rarity.TextColor3 = Color3.fromRGB(20, 27, 38)
        rarity.TextSize = 9
        rarity.Parent = card
        addCorner(rarity, 6)

        local details = Instance.new("TextLabel")
        details.BackgroundTransparency = 1
        details.Position = UDim2.fromOffset(103, 31)
        details.Size = UDim2.new(1, -114, 0, 49)
        details.Font = Enum.Font.GothamMedium
        if entry.Discovered then
            local origin = entry.DiscoveredBiome and ("  ·  Найден: " .. tostring(entry.BiomeName)) or ""
            local oddsText = ""
            if not entry.BossExclusive and not entry.WorldExclusive and not entry.HybridOnly and (entry.HatchChance or 0) > 0 then
                local baseChance = tonumber(entry.BaseHatchChance)
                if baseChance and baseChance ~= entry.HatchChance then
                    oddsText = string.format("  ·  %s: %d%% (база %d%%)",
                        entry.EggName or "Яйцо", entry.HatchChance, baseChance)
                else
                    oddsText = string.format("  ·  %s: %d%%", entry.EggName or "Яйцо", entry.HatchChance)
                end
            end
            details.Text = string.format("%s  ·  В коллекции: %d  ·  +%d монет / 10 сек.%s%s",
                entry.Rarity, entry.OwnedCount, entry.Income, origin, oddsText)
        elseif entry.BossExclusive or entry.WorldExclusive then
            details.Text = string.format("%s  ·  %s", entry.Rarity,
                entry.AcquisitionLabel or "Только за особое достижение")
        elseif entry.HybridOnly then
            details.Text = string.format("%s  ·  Только через разведение", entry.Rarity)
        else
            local baseChance = tonumber(entry.BaseHatchChance)
            if baseChance and baseChance ~= entry.HatchChance then
                details.Text = string.format("%s  ·  %s: %d%% (база %d%%)",
                    entry.Rarity, entry.EggName or "Яйцо", entry.HatchChance or 0, baseChance)
            else
                details.Text = string.format("%s  ·  %s: %d%%",
                    entry.Rarity, entry.EggName or "Яйцо", entry.HatchChance or 0)
            end
        end
        details.TextColor3 = Color3.fromRGB(190, 204, 223)
        details.TextSize = 11
        details.TextWrapped = true
        details.TextYAlignment = Enum.TextYAlignment.Top
        details.TextXAlignment = Enum.TextXAlignment.Left
        details.Parent = card
        end
    end
end

bookSearch:GetPropertyChangedSignal("Text"):Connect(function()
    if latestCollectionData and bookPanel.Visible then renderCollectionBook(latestCollectionData) end
end)
for filterId, filterButton in pairs(bookFilterButtons) do
    filterButton.Activated:Connect(function()
        bookFilter = filterId
        for id, button in pairs(bookFilterButtons) do
            button.BackgroundTransparency = id == bookFilter and 0 or 0.35
        end
        if latestCollectionData then renderCollectionBook(latestCollectionData) end
    end)
end

local function openCollectionBook()
    bookPanel.Visible = true
    local data = invokeCollectionBook()
    if data then renderCollectionBook(data) end
end

collectionButton.Activated:Connect(openCollectionBook)
bookClose.Activated:Connect(function() bookPanel.Visible = false end)

local function invokeBondJournal()
    local success, response = pcall(function()
        return bondJournalRemote:InvokeServer({ Action = "Get" })
    end)
    if not success or type(response) ~= "table" then
        showNotice("Не удалось открыть дневник дружбы.")
        return nil
    end
    if not response.Ok then
        showNotice(response.Message or "Дневник дружбы временно недоступен.")
        return nil
    end
    return response.Data
end

local function renderBondJournal(data)
    if type(data) ~= "table" then return end
    bondJournalProgress.Text = string.format(
        "Открыто воспоминаний: %d / %d  ·  %d%%",
        data.Discovered or 0, data.Total or 0, data.CompletionPercent or 0
    )
    for _, child in ipairs(bondJournalList:GetChildren()) do
        if child:IsA("Frame") then child:Destroy() end
    end
    for index, entry in ipairs(data.Entries or {}) do
        local card = Instance.new("Frame")
        card.Name = "BondMoment_" .. tostring(index)
        card.LayoutOrder = index
        card.Size = UDim2.new(1, -8, 0, 94)
        card.BackgroundColor3 = entry.Discovered and Color3.fromRGB(47, 73, 59) or Color3.fromRGB(39, 53, 55)
        card.BorderSizePixel = 0
        card.Parent = bondJournalList
        addCorner(card, 11)
        local accent = Instance.new("Frame")
        accent.Size = UDim2.new(0, 4, 1, -16)
        accent.Position = UDim2.fromOffset(5, 8)
        accent.BackgroundColor3 = entry.Color or Color3.fromRGB(112, 126, 145)
        accent.BorderSizePixel = 0
        accent.Parent = card
        addCorner(accent, 3)
        local icon = Instance.new("TextLabel")
        icon.BackgroundTransparency = 1
        icon.Position = UDim2.fromOffset(15, 13)
        icon.Size = UDim2.fromOffset(42, 42)
        icon.Font = Enum.Font.GothamBlack
        icon.Text = entry.Icon or "🔒"
        icon.TextSize = 25
        icon.Parent = card
        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Position = UDim2.fromOffset(62, 9)
        title.Size = UDim2.new(1, -74, 0, 23)
        title.Font = Enum.Font.GothamBold
        title.Text = entry.Discovered and entry.Title or "???  ·  Секрет не открыт"
        title.TextColor3 = entry.Discovered and (entry.Color or Color3.fromRGB(215, 238, 184)) or Color3.fromRGB(165, 177, 169)
        title.TextSize = 13
        title.TextXAlignment = Enum.TextXAlignment.Left
        title.TextTruncate = Enum.TextTruncate.AtEnd
        title.Parent = card
        local rarity = Instance.new("TextLabel")
        rarity.BackgroundTransparency = 1
        rarity.Position = UDim2.fromOffset(62, 32)
        rarity.Size = UDim2.new(1, -74, 0, 16)
        rarity.Font = Enum.Font.GothamBlack
        rarity.Text = string.upper(tostring(entry.Rarity or "Секрет"))
        rarity.TextColor3 = entry.Color or Color3.fromRGB(145, 159, 148)
        rarity.TextSize = 9
        rarity.TextXAlignment = Enum.TextXAlignment.Left
        rarity.Parent = card
        local hint = Instance.new("TextLabel")
        hint.BackgroundTransparency = 1
        hint.Position = UDim2.fromOffset(62, 51)
        hint.Size = UDim2.new(1, -74, 0, 34)
        hint.Font = Enum.Font.GothamMedium
        hint.Text = entry.Hint or "Продолжай знакомить питомцев."
        hint.TextColor3 = Color3.fromRGB(189, 203, 188)
        hint.TextSize = 10
        hint.TextWrapped = true
        hint.TextXAlignment = Enum.TextXAlignment.Left
        hint.TextYAlignment = Enum.TextYAlignment.Top
        hint.Parent = card
    end
end

local function openBondJournal()
    bookPanel.Visible = false
    bondJournalPanel.Visible = true
    local data = invokeBondJournal()
    if data then renderBondJournal(data) end
end

bondJournalButton.Activated:Connect(openBondJournal)
bondJournalClose.Activated:Connect(function() bondJournalPanel.Visible = false end)

local function openInventory()
    inventoryPanel.Visible = true
    local data = invokeInventory({ Action = "Get" })
    if data then renderInventory(data) end
end

inventoryButton.Activated:Connect(openInventory)
closeButton.Activated:Connect(function() inventoryPanel.Visible = false end)

-- A hatched pet changes replicated CompanionCount. Keep already-open inventory
-- and collection windows synchronized without requiring players to close/reopen.
local refreshingCompanionWindows = false
player:GetAttributeChangedSignal("CompanionCount"):Connect(function()
    if not inventoryPanel.Visible and not bookPanel.Visible then return end
    if refreshingCompanionWindows then return end
    refreshingCompanionWindows = true
    task.defer(function()
        if inventoryPanel.Visible then
            local data = invokeInventory({ Action = "Get" })
            if data and inventoryPanel.Visible then renderInventory(data) end
        end
        if bookPanel.Visible then
            local data = invokeCollectionBook()
            if data and bookPanel.Visible then renderCollectionBook(data) end
        end
        refreshingCompanionWindows = false
    end)
end)

local function updateStats()
    if not player:GetAttribute("ProfileLoaded") then
        stats.Text = "Загрузка гнезда..."
        return
    end
    local persistence = player:GetAttribute("ProfilePersistence")
    local saveLabel = persistence == "SAVED" and "Сохранение: ВКЛ" or "Сохранение: ТЕСТ"
    stats.Text = string.format("Монеты: %d\nЯйца: %d / %d    Питомцы: %d\nУровень: %d\nГнездо: %s\n%s",
        player:GetAttribute("Coins") or 0,
        player:GetAttribute("EggCount") or 0,
        player:GetAttribute("EggCapacity") or 20,
        player:GetAttribute("CompanionCount") or 0,
        player:GetAttribute("Level") or 1,
        player:GetAttribute("PlotId") or "Назначается...",
        saveLabel)
end

for _, attribute in ipairs({"ProfileLoaded", "ProfilePersistence", "Coins", "EggCount", "EggCapacity", "CompanionCount", "Level", "PlotId"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateStats)
end

local lastNotice
player:GetAttributeChangedSignal("LastNotice"):Connect(function()
    local message = player:GetAttribute("LastNotice")
    if not message or message == lastNotice then return end
    lastNotice = message
    showNotice(message)
end)
updateStats()
-- First playable onboarding: guide the existing server-authoritative egg loop.
-- The client only highlights an object; it cannot grant eggs or hatch companions.
local guide = Instance.new("Frame")
guide.Name = "FirstPlayGuide"
guide.AnchorPoint = Vector2.new(1, 0)
guide.Position = UDim2.new(1, -12, 0, 66)
guide.Size = UDim2.fromOffset(236, 108)
guide.BackgroundColor3 = Color3.fromRGB(27, 51, 60)
guide.BackgroundTransparency = 0.06
guide.BorderSizePixel = 0
guide.Parent = gui
addCorner(guide, 13)
addStroke(guide, Color3.fromRGB(242, 201, 123), 1.5)

local guideText = Instance.new("TextLabel")
guideText.Name = "GuideText"
guideText.Position = UDim2.fromOffset(12, 8)
guideText.Size = UDim2.new(1, -24, 1, -16)
guideText.BackgroundTransparency = 1
guideText.Font = Enum.Font.GothamBold
guideText.TextSize = 13
guideText.TextColor3 = Color3.fromRGB(245, 236, 205)
guideText.TextWrapped = true
guideText.TextXAlignment = Enum.TextXAlignment.Left
guideText.TextYAlignment = Enum.TextYAlignment.Center
guideText.Parent = guide

-- The Emerald trial stays visible while exploring the second biome.
local trialPanel = Instance.new("Frame")
trialPanel.Name = "BiomeTrialPanel"
trialPanel.AnchorPoint = Vector2.new(1, 0)
trialPanel.Position = UDim2.new(1, -12, 0, 184)
trialPanel.Size = UDim2.fromOffset(236, 112)
trialPanel.BackgroundColor3 = Color3.fromRGB(30, 57, 51)
trialPanel.BackgroundTransparency = 0.04
trialPanel.BorderSizePixel = 0
trialPanel.Visible = false
trialPanel.Parent = gui
addCorner(trialPanel, 13)
addStroke(trialPanel, Color3.fromRGB(117, 225, 159), 1.5)

local trialTitle = Instance.new("TextLabel")
trialTitle.Position = UDim2.fromOffset(12, 8)
trialTitle.Size = UDim2.new(1, -24, 0, 22)
trialTitle.BackgroundTransparency = 1
trialTitle.Font = Enum.Font.GothamBlack
trialTitle.TextSize = 13
trialTitle.TextColor3 = Color3.fromRGB(188, 255, 202)
trialTitle.TextXAlignment = Enum.TextXAlignment.Left
trialTitle.Text = "ИСПЫТАНИЕ ДРЕВНЕЙ РОЩИ"
trialTitle.Parent = trialPanel

local trialDescription = Instance.new("TextLabel")
trialDescription.Position = UDim2.fromOffset(12, 33)
trialDescription.Size = UDim2.new(1, -24, 0, 38)
trialDescription.BackgroundTransparency = 1
trialDescription.Font = Enum.Font.GothamMedium
trialDescription.TextSize = 12
trialDescription.TextWrapped = true
trialDescription.TextYAlignment = Enum.TextYAlignment.Top
trialDescription.TextXAlignment = Enum.TextXAlignment.Left
trialDescription.TextColor3 = Color3.fromRGB(235, 245, 226)
trialDescription.Parent = trialPanel

local trialBarBack = Instance.new("Frame")
trialBarBack.Position = UDim2.fromOffset(12, 80)
trialBarBack.Size = UDim2.new(1, -24, 0, 9)
trialBarBack.BackgroundColor3 = Color3.fromRGB(18, 37, 34)
trialBarBack.BorderSizePixel = 0
trialBarBack.Parent = trialPanel
addCorner(trialBarBack, 5)

local trialBarFill = Instance.new("Frame")
trialBarFill.Size = UDim2.fromScale(0, 1)
trialBarFill.BackgroundColor3 = Color3.fromRGB(115, 235, 154)
trialBarFill.BorderSizePixel = 0
trialBarFill.Parent = trialBarBack
addCorner(trialBarFill, 5)

local trialStatus = Instance.new("TextLabel")
trialStatus.Position = UDim2.fromOffset(12, 92)
trialStatus.Size = UDim2.new(1, -24, 0, 14)
trialStatus.BackgroundTransparency = 1
trialStatus.Font = Enum.Font.GothamBold
trialStatus.TextSize = 10
trialStatus.TextColor3 = Color3.fromRGB(186, 226, 196)
trialStatus.TextXAlignment = Enum.TextXAlignment.Right
trialStatus.Parent = trialPanel

local bossBarBack = Instance.new("Frame")
bossBarBack.Position = UDim2.fromOffset(12, 112)
bossBarBack.Size = UDim2.new(1, -24, 0, 9)
bossBarBack.BackgroundColor3 = Color3.fromRGB(57, 28, 25)
bossBarBack.BorderSizePixel = 0
bossBarBack.Visible = false
bossBarBack.Parent = trialPanel
addCorner(bossBarBack, 5)

local bossBarFill = Instance.new("Frame")
bossBarFill.Size = UDim2.fromScale(1, 1)
bossBarFill.BackgroundColor3 = Color3.fromRGB(255, 111, 65)
bossBarFill.BorderSizePixel = 0
bossBarFill.Parent = bossBarBack
addCorner(bossBarFill, 5)

local bossStatus = Instance.new("TextLabel")
bossStatus.Position = UDim2.fromOffset(12, 124)
bossStatus.Size = UDim2.new(1, -24, 0, 14)
bossStatus.BackgroundTransparency = 1
bossStatus.Font = Enum.Font.GothamBold
bossStatus.TextSize = 10
bossStatus.TextColor3 = Color3.fromRGB(255, 190, 145)
bossStatus.TextXAlignment = Enum.TextXAlignment.Right
bossStatus.Visible = false
bossStatus.Parent = trialPanel

local function updateBiomeTrialPanel()
    local biomeId = player:GetAttribute("CurrentBiome")
    local isEmerald = biomeId == "EmeraldWilds"
    local isFrost = biomeId == "FrostHighlands"
    local isEmber = biomeId == "Emberlands"
    local isCrystal = biomeId == "CrystalRealm"
    local isAncient = biomeId == "AncientHeights"
    local isVoid = biomeId == "VoidFrontier"
    trialPanel.Visible = isEmerald or isFrost or isEmber or isCrystal or isAncient or isVoid
    if not trialPanel.Visible then return end

    local countAttribute = isVoid and "VoidTrialProgress"
        or (isAncient and "AncientTempleProgress"
        or (isCrystal and "CrystalTrialProgress"
        or (isFrost and "FrostTrialProgress" or (isEmber and "EmberTrialProgress" or "EmeraldTrialProgress"))))
    local completeAttribute = isVoid and "VoidTrialCompleted"
        or (isAncient and "AncientTempleCompleted"
        or (isCrystal and "CrystalTrialCompleted"
        or (isFrost and "FrostTrialCompleted" or (isEmber and "EmberTrialCompleted" or "EmeraldTrialCompleted"))))
    local count = math.clamp(tonumber(player:GetAttribute(countAttribute)) or 0, 0, 3)
    local completed = player:GetAttribute(completeAttribute) == true
    local bossCompleted = isAncient and player:GetAttribute("AncientTempleBossCompleted") == true
    local ancientBossActive = isAncient and count >= 3 and completed and not bossCompleted
    local groveRuneProgress = isAncient and math.clamp(
        tonumber(player:GetAttribute("WhisperingGroveRuneProgress")) or 0, 0, 4) or 0
    local groveCacheOpened = isAncient and player:GetAttribute("WhisperingGroveCacheOpened") == true
    local showGroveSecret = isAncient and (groveRuneProgress > 0 or groveCacheOpened)
    local caveCrystalProgress = isAncient and math.clamp(
        tonumber(player:GetAttribute("ForgottenCaveCrystalProgress")) or 0, 0, 3) or 0
    local caveCacheOpened = isAncient and player:GetAttribute("ForgottenCaveCacheOpened") == true
    local showCaveSecret = isAncient and (caveCrystalProgress > 0 or caveCacheOpened)
    local skyrootFragmentCount = isAncient and math.clamp(tonumber(player:GetAttribute("SkyrootFragmentCount")) or 0, 0, 4) or 0
    local skyrootCompleted = isAncient and player:GetAttribute("SkyrootObservatoryCompleted") == true
    local showSkyrootSecret = isAncient and (skyrootFragmentCount > 0 or skyrootCompleted)
    local caveBossUnlocked = isAncient and player:GetAttribute("ForgottenHeartBossUnlocked") == true
    local caveBossCompleted = isAncient and player:GetAttribute("ForgottenHeartBossCompleted") == true
    local voidBossCompleted = isVoid and player:GetAttribute("VoidBossCompleted") == true

    trialPanel.Position = (isEmber or isCrystal) and UDim2.new(1, -12, 0, 286)
        or (isAncient and UDim2.new(1, -12, 0, 196) or UDim2.new(1, -12, 0, 184))
    local secretRows = (showGroveSecret and 1 or 0) + (showCaveSecret and 1 or 0) + (showSkyrootSecret and 1 or 0)
    trialPanel.Size = UDim2.fromOffset(236,
        secretRows > 0 and (142 + secretRows * 20)
            or ((isVoid or isEmber or isCrystal or ancientBossActive or caveBossUnlocked) and 142 or 112))
    trialPanel.BackgroundColor3 = isVoid and Color3.fromRGB(39, 32, 62)
        or (isAncient and Color3.fromRGB(42, 61, 43)
        or (isCrystal and Color3.fromRGB(48, 39, 76)
        or (isEmber and Color3.fromRGB(62, 39, 34) or Color3.fromRGB(30, 57, 51))))

    trialTitle.Text = isVoid and "ГРАНИЦА ПУСТОТЫ"
        or (isAncient and "ХРАМ ДРЕВНЕГО ДРЕВА"
        or (isCrystal and "ИСПЫТАНИЕ ПРИЗМЫ"
        or (isEmber and "ИСПЫТАНИЕ ОГНЕННОГО СЕРДЦА"
        or (isFrost and "ИСПЫТАНИЕ СЕРДЦА ЗИМЫ" or "ИСПЫТАНИЕ ДРЕВНЕЙ РОЩИ"))))
    trialTitle.TextColor3 = isVoid and Color3.fromRGB(211, 187, 255)
        or (isAncient and Color3.fromRGB(220, 239, 179)
        or (isCrystal and Color3.fromRGB(216, 190, 255)
        or (isEmber and Color3.fromRGB(255, 183, 125)
        or (isFrost and Color3.fromRGB(190, 231, 255) or Color3.fromRGB(188, 255, 202)))))

    if isAncient then
        if bossCompleted then
            trialDescription.Text = "Страж повержен! Уникальный питомец уже добавлен в твою коллекцию."
        elseif ancientBossActive then
            trialDescription.Text = "Сокровище получено. Атакуй Стража и отходи во время предупреждения об ударе."
        elseif count >= 3 and not completed then
            trialDescription.Text = "Все руны отвечают. Забери сокровище из сундука, затем сразись со Стражем."
        else
            trialDescription.Text = "Пробуди руны в порядке: Корни → Река → Рассвет. Ошибка сбросит цепочку."
        end
        trialBarFill.BackgroundColor3 = Color3.fromRGB(174, 218, 133)
        trialBarFill.Size = UDim2.fromScale(count / 3, 1)
        trialStatus.Text = bossCompleted and "СТРАЖ ПОВЕРЖЕН"
            or (completed and "СОКРОВИЩЕ ПОЛУЧЕНО"
            or string.format("ПРОБУЖДЕНО РУН: %d / 3", count))
        if showGroveSecret then
            trialDescription.Text ..= groveCacheOpened
                and "\n\nСЕКРЕТ РОЩИ: ТАЙНИК ОТКРЫТ"
                or string.format("\n\nСЕКРЕТ РОЩИ: РУНЫ %d / 4", groveRuneProgress)
        end
        if showCaveSecret then
            trialDescription.Text ..= caveCacheOpened
                and "\nСЕРДЦЕ ПЕЩЕРЫ: СОКРОВИЩЕ НАЙДЕНО"
                or string.format("\nПЕЩЕРА: КРИСТАЛЛЫ %d / 3", caveCrystalProgress)
        end
        if showSkyrootSecret then
            trialDescription.Text ..= skyrootCompleted
                and "\nНЕБЕСНАЯ ОБСЕРВАТОРИЯ: ВОССТАНОВЛЕНА"
                or string.format("\nНЕБЕСНАЯ ОБСЕРВАТОРИЯ: %d / 4", skyrootFragmentCount)
        end
        bossBarBack.Visible = ancientBossActive
        bossStatus.Visible = count >= 3 and completed
        local bossHealth = math.clamp(tonumber(player:GetAttribute("AncientTempleBossHealth")) or 240, 0, 240)
        local bossPhase = tonumber(player:GetAttribute("AncientTempleBossPhase")) or 1
        bossBarFill.Size = UDim2.fromScale(bossHealth / 240, 1)
        bossBarFill.BackgroundColor3 = bossPhase == 2
            and Color3.fromRGB(255, 119, 91) or Color3.fromRGB(255, 111, 65)
        if player:GetAttribute("AncientTempleBossWindup") == true then
            local attackType = player:GetAttribute("AncientTempleBossAttackType")
            bossStatus.Text = attackType == "VineSlam"
                and "ТЯЖЁЛЫЙ УДАР! ОТОЙДИ ДАЛЬШЕ!"
                or (attackType == "ThornBurst"
                    and "ШИПЫ ДРЕВА! ОТОЙДИ ОТ СТРАЖА!"
                    or "ВОЛНА КОРНЕЙ! УХОДИ С АРЕНЫ!")
            bossStatus.TextColor3 = Color3.fromRGB(255, 190, 120)
        else
            bossStatus.Text = bossCompleted and "СТРАЖ ПОВЕРЖЕН"
                or (bossPhase == 2
                    and string.format("ФАЗА II · ЯРОСТЬ ДРЕВА · %d / 240", bossHealth)
                    or string.format("ЗДОРОВЬЕ СТРАЖА: %d / 240", bossHealth))
            bossStatus.TextColor3 = Color3.fromRGB(220, 239, 179)
        end
        if caveBossUnlocked then
            trialTitle.Text = "ХРАНИТЕЛЬ ЗАБЫТОГО СЕРДЦА"
            trialTitle.TextColor3 = Color3.fromRGB(185, 232, 255)
            trialDescription.Text = caveBossCompleted
                and "Хранитель повержен! Страж забытого сердца уже добавлен в твою коллекцию."
                or "Сокровищница пробудила Хранителя. Атакуй его и уклоняйся от голубых меток на земле."
            trialBarFill.BackgroundColor3 = Color3.fromRGB(119, 211, 245)
            trialBarFill.Size = UDim2.fromScale(1, 1)
            trialStatus.Text = caveBossCompleted and "ХРАНИТЕЛЬ ПОВЕРЖЕН" or string.format("СЕКРЕТНАЯ БИТВА · ФАЗА %d / II", tonumber(player:GetAttribute("ForgottenHeartBossPhase")) or 1)
            bossBarBack.Visible = true
            bossStatus.Visible = true
            local caveBossHealth = math.clamp(tonumber(player:GetAttribute("ForgottenHeartBossHealth")) or 360, 0, 360)
            local caveBossPhase = tonumber(player:GetAttribute("ForgottenHeartBossPhase")) or 1
            TweenService:Create(bossBarFill, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Size = UDim2.fromScale(caveBossHealth / 360, 1),
                BackgroundColor3 = caveBossPhase == 2
                    and Color3.fromRGB(190, 119, 255) or Color3.fromRGB(102, 213, 255),
            }):Play()
            if player:GetAttribute("ForgottenHeartBossWindup") == true then
                local attackType = player:GetAttribute("ForgottenHeartBossAttackType")
                bossStatus.Text = attackType == "EchoPulse"
                    and "ЭХО СЕРДЦА! ОТОЙДИ ОТ ХРАНИТЕЛЯ!"
                    or (attackType == "ShardRain"
                        and "КРИСТАЛЬНЫЙ ДОЖДЬ! УХОДИ С МЕТОК!"
                        or "КРИСТАЛЬНЫЙ УДАР! УВОРАЧИВАЙСЯ!")
                bossStatus.TextColor3 = Color3.fromRGB(153, 224, 255)
            else
                bossStatus.Text = caveBossCompleted and "НАГРАДА ПОЛУЧЕНА"
                    or string.format("ЗДОРОВЬЕ ХРАНИТЕЛЯ: %d / 360 · ФАЗА %d", caveBossHealth, caveBossPhase)
                bossStatus.TextColor3 = Color3.fromRGB(185, 232, 255)
            end
        end
    elseif isVoid then
        trialTitle.TextColor3 = Color3.fromRGB(211, 187, 255)
        trialDescription.Text = voidBossCompleted
            and "Пожиратель звёзд повержен! Звёздный Пожиратель уже добавлен в твою коллекцию."
            or (completed and "Три руны пробуждены. Войди на арену и победи Пожирателя звёзд."
                or "Пробуди руны по порядку: Разлом → Эхо → Звезда. Ошибка сбросит цепочку.")
        trialBarFill.BackgroundColor3 = Color3.fromRGB(181, 139, 255)
        trialBarFill.Size = UDim2.fromScale(completed and 1 or count / 3, 1)
        trialStatus.Text = voidBossCompleted and "ПОЖИРАТЕЛЬ ПОВЕРЖЕН"
            or (completed and "АРЕНА ОТКРЫТА" or string.format("ПРОБУЖДЕНО РУН: %d / 3", count))
        local voidBossHealth = math.clamp(tonumber(player:GetAttribute("VoidBossHealth")) or 540, 0, 540)
        local voidBossPhase = tonumber(player:GetAttribute("VoidBossPhase")) or 1
        bossBarBack.Visible = completed and not voidBossCompleted
        bossStatus.Visible = completed
        bossBarFill.Size = UDim2.fromScale(voidBossHealth / 540, 1)
        bossBarFill.BackgroundColor3 = voidBossPhase == 3 and Color3.fromRGB(255, 104, 164)
            or (voidBossPhase == 2 and Color3.fromRGB(183, 125, 255) or Color3.fromRGB(124, 166, 255))
        if player:GetAttribute("VoidBossWindup") == true then
            local attackType = player:GetAttribute("VoidBossAttackType")
            bossStatus.Text = attackType == "Collapse" and "КОЛЛАПС ПУСТОТЫ! БЕГИ!"
                or (attackType == "Starfall" and "ЗВЁЗДНЫЙ ДОЖДЬ! УХОДИ С МЕТОК!"
                or (attackType == "VoidPulse" and "ПУСТОТНАЯ ВОЛНА! ОТОЙДИ!" or "РАЗЛОМНЫЙ УДАР! УКЛОНЯЙСЯ!"))
            bossStatus.TextColor3 = Color3.fromRGB(220, 185, 255)
        else
            bossStatus.Text = voidBossCompleted and "НАГРАДА ПОЛУЧЕНА"
                or string.format("ПОЖИРАТЕЛЬ ЗВЁЗД · ФАЗА %d / III · %d / 540", voidBossPhase, voidBossHealth)
            bossStatus.TextColor3 = Color3.fromRGB(220, 202, 255)
        end
    elseif isCrystal then
        trialDescription.Text = completed and "Хранитель повержен! Путь к Древним высотам открыт. Осталось достичь 50 уровня."
            or (count >= 3 and "Три луча соединены! Атакуй Хранителя и уклоняйся от призматической волны."
                or "Настрой призмы по порядку: лазурная → розовая → золотая. Ошибка сбросит цепочку.")
        trialBarFill.BackgroundColor3 = Color3.fromRGB(186, 147, 255)
        trialBarFill.Size = UDim2.fromScale(count / 3, 1)
        trialStatus.Text = completed and "ИСПЫТАНИЕ ПРОЙДЕНО"
            or string.format("НАСТРОЕНО ПРИЗМ: %d / 3", count)
        bossBarBack.Visible = count >= 3 and not completed
        bossStatus.Visible = count >= 3
        local bossHealth = math.clamp(tonumber(player:GetAttribute("CrystalTrialBossHealth")) or 160, 0, 160)
        bossBarFill.Size = UDim2.fromScale(bossHealth / 160, 1)
        if player:GetAttribute("CrystalTrialBossWindup") == true then
            bossStatus.Text = "ПРИЗМАТИЧЕСКАЯ ВОЛНА! УВОРАЧИВАЙСЯ!"
            bossStatus.TextColor3 = Color3.fromRGB(255, 125, 220)
        else
            bossStatus.Text = completed and "ХРАНИТЕЛЬ ПОВЕРЖЕН"
                or string.format("ЗДОРОВЬЕ ХРАНИТЕЛЯ: %d / 160", bossHealth)
            bossStatus.TextColor3 = Color3.fromRGB(216, 190, 255)
        end
    elseif isEmber then
        trialDescription.Text = completed and "Огненный страж повержен! Ты выполнил испытание для Хрустального королевства. Осталось достичь 35 уровня."
            or (count >= 3 and "Руны пробуждены! Атакуй Огненного стража и уклоняйся от его огненной волны."
                or "Найди три руны на вершине вулкана. Затем сразись с Огненным стражем.")
        trialBarFill.BackgroundColor3 = Color3.fromRGB(255, 173, 91)
        trialBarFill.Size = UDim2.fromScale(count / 3, 1)
        trialStatus.Text = completed and "ИСПЫТАНИЕ ПРОЙДЕНО"
            or string.format("ПРОБУЖДЕНО РУН: %d / 3", count)
        bossBarBack.Visible = count >= 3 and not completed
        bossStatus.Visible = count >= 3
        local bossHealth = math.clamp(tonumber(player:GetAttribute("EmberTrialBossHealth")) or 100, 0, 100)
        bossBarFill.Size = UDim2.fromScale(bossHealth / 100, 1)
        if player:GetAttribute("EmberTrialBossWindup") == true then
            bossStatus.Text = "АТАКА СТРАЖА! УВОРАЧИВАЙСЯ!"
            bossStatus.TextColor3 = Color3.fromRGB(255, 105, 80)
        else
            bossStatus.Text = completed and "СТРАЖ ПОВЕРЖЕН"
                or string.format("ЗДОРОВЬЕ СТРАЖА: %d / 100", bossHealth)
            bossStatus.TextColor3 = Color3.fromRGB(255, 190, 145)
        end
    else
        bossBarBack.Visible = false
        bossStatus.Visible = false
        trialDescription.Text = isFrost
            and (completed and "Сердце зимы пробудилось. Испытание завершено!" or "Найди три ледяные руны и пробуди каждую.")
            or (completed and "Древняя роща признала тебя. Испытание завершено!" or "Найди три светящиеся руны и активируй каждую.")
        trialBarFill.BackgroundColor3 = isFrost and Color3.fromRGB(125, 211, 255) or Color3.fromRGB(115, 235, 154)
        trialBarFill.Size = UDim2.fromScale(count / 3, 1)
        trialStatus.Text = completed and "ИСПЫТАНИЕ ПРОЙДЕНО"
            or string.format("ПРОБУЖДЕНО РУН: %d / 3", count)
    end
end

for _, attribute in ipairs({
    "CurrentBiome", "EmeraldTrialProgress", "EmeraldTrialCompleted",
    "FrostTrialProgress", "FrostTrialCompleted", "EmberTrialProgress",
    "EmberTrialCompleted", "EmberTrialBossHealth", "EmberTrialBossWindup",
    "CrystalTrialProgress", "CrystalTrialCompleted", "CrystalTrialBossHealth", "CrystalTrialBossWindup",
    "AncientTempleProgress", "AncientTempleCompleted",
    "AncientTempleBossHealth", "AncientTempleBossCompleted", "AncientTempleBossWindup",
    "AncientTempleBossAttackType", "AncientTempleBossPhase",
    "WhisperingGroveRuneProgress", "WhisperingGroveCacheOpened",
    "SkyrootFragmentCount", "SkyrootObservatoryCompleted",
    "ForgottenCaveCrystalProgress", "ForgottenCaveCacheOpened",
    "ForgottenHeartBossHealth", "ForgottenHeartBossPhase", "ForgottenHeartBossCompleted",
    "ForgottenHeartBossUnlocked", "ForgottenHeartBossWindup", "ForgottenHeartBossAttackType",
    "ForgottenHeartBossRewardReveal",
    "VoidTrialProgress", "VoidTrialCompleted", "VoidBossHealth", "VoidBossPhase",
    "VoidBossCompleted", "VoidBossUnlocked", "VoidBossWindup", "VoidBossAttackType", "VoidBossRewardReveal",
}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateBiomeTrialPanel)
end
updateBiomeTrialPanel()

-- Guardian attack visuals are local-only: one player's boss phase never changes another player's view.
local guardianVisualGeneration = 0
local function getLocalGuardianParts()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local ancient = world and world:FindFirstChild("AncientHeights")
    local temple = ancient and ancient:FindFirstChild("AncientTreeTemple")
    local guardian = temple and temple:FindFirstChild("AncientTempleGuardian")
    local core = guardian and guardian:FindFirstChild("GuardianHeartCore")
    local light = core and core:FindFirstChildOfClass("PointLight")
    local attachment = core and core:FindFirstChild("GuardianEffectAttachment")
    local burst = attachment and attachment:FindFirstChild("GuardianWindupBurst")
    return core, light, burst
end

local function updateGuardianPhaseVisual()
    local core, light = getLocalGuardianParts()
    if not core then return end
    local phaseTwo = player:GetAttribute("AncientTempleBossPhase") == 2
    local color = phaseTwo and Color3.fromRGB(255, 145, 91) or Color3.fromRGB(190, 239, 133)
    if light then
        light.Color = color
        light.Brightness = phaseTwo and 2.5 or 2
        light.Range = phaseTwo and 32 or 28
    end
    TweenService:Create(core, TweenInfo.new(0.25, Enum.EasingStyle.Quad), {
        Size = Vector3.new(4, 4, 2),
        Color = color,
    }):Play()
end

local function playGuardianTelegraph()
    guardianVisualGeneration += 1
    local generation = guardianVisualGeneration
    local core, light, burst = getLocalGuardianParts()
    if not core then return end

    local phaseTwo = player:GetAttribute("AncientTempleBossPhase") == 2
    local attackType = player:GetAttribute("AncientTempleBossAttackType")
    local baseColor = phaseTwo and Color3.fromRGB(255, 145, 91) or Color3.fromRGB(190, 239, 133)
    local pulseColor = attackType == "ThornBurst"
        and Color3.fromRGB(255, 91, 104)
        or (phaseTwo and Color3.fromRGB(255, 188, 101) or Color3.fromRGB(235, 255, 190))
    local originalSize = Vector3.new(4, 4, 2)
    local pulseSize = attackType == "RootWave" and Vector3.new(5.8, 5.8, 3.2)
        or Vector3.new(5.2, 5.2, 2.8)

    if burst and burst:IsA("ParticleEmitter") then
        burst.Color = ColorSequence.new(baseColor, pulseColor)
        burst:Emit(phaseTwo and 36 or 22)
    end
    local pulse = TweenService:Create(core,
        TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
        { Size = pulseSize, Color = pulseColor })
    pulse:Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.32), {
            Brightness = phaseTwo and 6 or 4,
            Range = phaseTwo and 36 or 30,
            Color = pulseColor,
        }):Play()
    end

    task.delay(0.5, function()
        if generation ~= guardianVisualGeneration or not core.Parent then return end
        TweenService:Create(core, TweenInfo.new(0.4, Enum.EasingStyle.Quad), {
            Size = originalSize,
            Color = baseColor,
        }):Play()
        if light then
            TweenService:Create(light, TweenInfo.new(0.4), {
                Brightness = phaseTwo and 2.5 or 2,
                Range = phaseTwo and 32 or 28,
                Color = baseColor,
            }):Play()
        end
    end)
end

local function playGuardianVictoryEffect()
    guardianVisualGeneration += 1
    local generation = guardianVisualGeneration
    local core, light, burst = getLocalGuardianParts()
    if not core then return end
    local victoryColor = Color3.fromRGB(255, 218, 128)
    if burst and burst:IsA("ParticleEmitter") then
        burst.Color = ColorSequence.new(
            Color3.fromRGB(255, 247, 190),
            Color3.fromRGB(255, 181, 91)
        )
        burst:Emit(84)
    end
    TweenService:Create(core, TweenInfo.new(0.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = Vector3.new(6.5, 6.5, 3.4),
        Color = victoryColor,
    }):Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.45), {
            Brightness = 8,
            Range = 48,
            Color = victoryColor,
        }):Play()
    end
    task.delay(2.1, function()
        if generation ~= guardianVisualGeneration or not core.Parent then return end
        updateGuardianPhaseVisual()
    end)
end

player:GetAttributeChangedSignal("AncientTempleBossCompleted"):Connect(function()
    if player:GetAttribute("AncientTempleBossCompleted") == true then
        playGuardianVictoryEffect()
    end
end)
player:GetAttributeChangedSignal("AncientTempleBossPhase"):Connect(updateGuardianPhaseVisual)
player:GetAttributeChangedSignal("AncientTempleBossWindup"):Connect(function()
    if player:GetAttribute("AncientTempleBossWindup") == true then
        playGuardianTelegraph()
    else
        guardianVisualGeneration += 1
        updateGuardianPhaseVisual()
    end
end)
updateGuardianPhaseVisual()

-- The Forgotten Heart Guardian has client-local choreography so one player's fight
-- never changes another player's view of the shared arena model.
local forgottenBossVisualGeneration = 0
local forgottenBossAttackGeneration = 0
local forgottenBossBrokenCrystals = {}
local forgottenBossArmBaseCache = {}
local forgottenBossPhaseTwoPlayed = false

local function getForgottenBossModel()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local ancient = world and world:FindFirstChild("AncientHeights")
    local cave = ancient and ancient:FindFirstChild("ForgottenHeartCave")
    return cave and cave:FindFirstChild("ForgottenHeartGuardian"), cave
end

local function getForgottenBossVisual()
    local guardian = getForgottenBossModel()
    local core = guardian and guardian:FindFirstChild("ForgottenHeartCore")
    local light = core and core:FindFirstChildOfClass("PointLight")
    return core, light
end

local function getForgottenBossArms()
    local guardian = getForgottenBossModel()
    if not guardian then return nil end
    return guardian:FindFirstChild("GuardianArm_-1"), guardian:FindFirstChild("GuardianArm_1")
end

local function tweenForgottenBossArms(leftGoal, rightGoal, duration, style)
    local left, right = getForgottenBossArms()
    if left and leftGoal then
        TweenService:Create(left, TweenInfo.new(duration, style or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = leftGoal }):Play()
    end
    if right and rightGoal then
        TweenService:Create(right, TweenInfo.new(duration, style or Enum.EasingStyle.Back, Enum.EasingDirection.Out), { CFrame = rightGoal }):Play()
    end
end

local function getForgottenBossArmBases()
    local left, right = getForgottenBossArms()
    if left and forgottenBossArmBaseCache[left] == nil then
        forgottenBossArmBaseCache[left] = left.CFrame
    end
    if right and forgottenBossArmBaseCache[right] == nil then
        forgottenBossArmBaseCache[right] = right.CFrame
    end
    return left and forgottenBossArmBaseCache[left], right and forgottenBossArmBaseCache[right]
end

local function resetForgottenBossArms()
    local left, right = getForgottenBossArmBases()
    tweenForgottenBossArms(left, right, 0.32, Enum.EasingStyle.Quad)
end

local function updateForgottenBossPhaseVisual()
    local core, light = getForgottenBossVisual()
    if not core then return end
    local phaseTwo = player:GetAttribute("ForgottenHeartBossPhase") == 2
    local color = phaseTwo and Color3.fromRGB(190, 119, 255) or Color3.fromRGB(102, 213, 255)
    TweenService:Create(core, TweenInfo.new(0.3, Enum.EasingStyle.Quad), {
        Color = color,
        Size = Vector3.new(3.2, 3.2, 2.2),
    }):Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.3), {
            Color = color,
            Brightness = phaseTwo and 3.4 or 2.2,
            Range = phaseTwo and 30 or 24,
        }):Play()
    end
end

local createForgottenBossDebris

local forgottenBossShakeUntil = 0
local forgottenBossShakeStrength = 0
local forgottenBossShakeBound = false

local function requestForgottenBossCameraShake(duration, strength)
    forgottenBossShakeUntil = math.max(forgottenBossShakeUntil, os.clock() + duration)
    forgottenBossShakeStrength = math.max(forgottenBossShakeStrength, strength)
    if forgottenBossShakeBound then return end
    forgottenBossShakeBound = true
    RunService:BindToRenderStep("ForgottenHeartBossCameraShake", Enum.RenderPriority.Camera.Value + 1, function()
        local remaining = forgottenBossShakeUntil - os.clock()
        if remaining <= 0 then
            RunService:UnbindFromRenderStep("ForgottenHeartBossCameraShake")
            forgottenBossShakeBound = false
            forgottenBossShakeStrength = 0
            return
        end
        local cameraNow = Workspace.CurrentCamera
        if not cameraNow then return end
        local fade = math.clamp(remaining / 0.22, 0, 1)
        local amount = forgottenBossShakeStrength * fade
        cameraNow.CFrame *= CFrame.new(
            (math.random() - 0.5) * amount,
            (math.random() - 0.5) * amount,
            0
        ) * CFrame.Angles(
            math.rad((math.random() - 0.5) * amount * 1.8),
            math.rad((math.random() - 0.5) * amount * 1.8),
            0
        )
    end)
end

local lastForgottenBossHealth = tonumber(player:GetAttribute("ForgottenHeartBossHealth"))

local function showForgottenBossDamageNumber()
    local health = tonumber(player:GetAttribute("ForgottenHeartBossHealth"))
    if not health then return end
    if lastForgottenBossHealth == nil then
        lastForgottenBossHealth = health
        return
    end
    local damage = math.max(0, lastForgottenBossHealth - health)
    lastForgottenBossHealth = health
    if damage <= 0 then return end
    local core = getForgottenBossVisual()
    if not core then return end

    local billboard = Instance.new("BillboardGui")
    billboard.Name = "ForgottenHeartDamageNumber"
    billboard.Size = UDim2.fromOffset(112, 48)
    billboard.StudsOffset = Vector3.new(math.random(-12, 12) / 10, 4.5, 0)
    billboard.AlwaysOnTop = true
    billboard.LightInfluence = 0
    billboard.MaxDistance = 100
    billboard.Adornee = core
    billboard.Parent = playerGui

    local label = Instance.new("TextLabel")
    label.Size = UDim2.fromScale(1, 1)
    label.BackgroundTransparency = 1
    label.Font = Enum.Font.GothamBlack
    label.Text = "-" .. tostring(damage)
    label.TextColor3 = Color3.fromRGB(255, 239, 173)
    label.TextStrokeColor3 = Color3.fromRGB(40, 35, 57)
    label.TextStrokeTransparency = 0.15
    label.TextScaled = true
    label.Parent = billboard

    TweenService:Create(billboard, TweenInfo.new(0.78, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        StudsOffset = billboard.StudsOffset + Vector3.new(0, 2.2, 0),
    }):Play()
    TweenService:Create(label, TweenInfo.new(0.78, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        TextTransparency = 1,
        TextStrokeTransparency = 1,
    }):Play()
    game:GetService("Debris"):AddItem(billboard, 0.9)
end

player:GetAttributeChangedSignal("ForgottenHeartBossHealth"):Connect(function()
    showForgottenBossDamageNumber()
end)

local function playForgottenBossHitReaction()
    local guardian = getForgottenBossModel()
    local core, light = getForgottenBossVisual()
    if not guardian or not core then return end
    local body = guardian:FindFirstChild("GuardianBody")
    local head = guardian:FindFirstChild("GuardianHead")
    if body then
        local original = body.Size
        TweenService:Create(body, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = original * Vector3.new(1.12, 0.88, 1.12),
            Color = Color3.fromRGB(133, 164, 183),
        }):Play()
        task.delay(0.11, function()
            if body.Parent then
                TweenService:Create(body, TweenInfo.new(0.22, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {
                    Size = original,
                    Color = Color3.fromRGB(75, 94, 111),
                }):Play()
            end
        end)
    end
    if head then
        local original = head.CFrame
        TweenService:Create(head, TweenInfo.new(0.08, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            CFrame = original * CFrame.new(0, 0.35, -0.35),
        }):Play()
        task.delay(0.1, function()
            if head.Parent then
                TweenService:Create(head, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                    CFrame = original,
                }):Play()
            end
        end)
    end
    local originalColor = core.Color
    local originalSize = core.Size
    TweenService:Create(core, TweenInfo.new(0.08), {
        Color = Color3.fromRGB(255, 244, 206),
        Size = originalSize * 1.24,
    }):Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.08), {
            Brightness = 8,
            Range = 40,
        }):Play()
    end
    task.delay(0.12, function()
        if not core.Parent then return end
        TweenService:Create(core, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Color = originalColor,
            Size = originalSize,
        }):Play()
        if light then
            TweenService:Create(light, TweenInfo.new(0.24), {
                Brightness = player:GetAttribute("ForgottenHeartBossPhase") == 2 and 3.4 or 2.2,
                Range = player:GetAttribute("ForgottenHeartBossPhase") == 2 and 30 or 24,
            }):Play()
        end
    end)
    createForgottenBossDebris(core.Position, math.random(1, 8), 4)
    requestForgottenBossCameraShake(0.2, 0.16)
end

local damageFlash = Instance.new("Frame")
damageFlash.Name = "ForgottenHeartDamageFlash"
damageFlash.Size = UDim2.fromScale(1, 1)
damageFlash.BackgroundColor3 = Color3.fromRGB(255, 65, 82)
damageFlash.BackgroundTransparency = 1
damageFlash.BorderSizePixel = 0
damageFlash.ZIndex = 20
damageFlash.Parent = gui

local function playForgottenBossPlayerDamageFeedback()
    TweenService:Create(damageFlash, TweenInfo.new(0.07), {
        BackgroundTransparency = 0.68,
    }):Play()
    task.delay(0.09, function()
        if damageFlash.Parent then
            TweenService:Create(damageFlash, TweenInfo.new(0.32, Enum.EasingStyle.Quad), {
                BackgroundTransparency = 1,
            }):Play()
        end
    end)
    requestForgottenBossCameraShake(0.32, 0.32)
end

player:GetAttributeChangedSignal("ForgottenHeartBossHitPulse"):Connect(playForgottenBossHitReaction)
player:GetAttributeChangedSignal("ForgottenHeartBossDamagePulse"):Connect(playForgottenBossPlayerDamageFeedback)

createForgottenBossDebris = function(origin, index, count)
    local Debris = game:GetService("Debris")
    for shardIndex = 1, count do
        local shard = Instance.new("Part")
        shard.Name = "ForgottenHeartLocalDebris"
        shard.Size = Vector3.new(0.35 + shardIndex * 0.07, 0.65 + shardIndex * 0.08, 0.35 + shardIndex * 0.07)
        shard.Material = Enum.Material.Neon
        shard.Color = shardIndex % 2 == 0 and Color3.fromRGB(116, 213, 255) or Color3.fromRGB(180, 145, 239)
        shard.Anchored = true
        shard.CanCollide = false
        shard.CanTouch = false
        shard.CanQuery = false
        shard.CFrame = CFrame.new(origin + Vector3.new(0, 1.2, 0))
            * CFrame.Angles(math.rad(shardIndex * 19), math.rad(index * 31), math.rad(shardIndex * 37))
        shard.Parent = Workspace
        local angle = (shardIndex / count) * math.pi * 2 + index * 0.7
        local destination = origin + Vector3.new(math.cos(angle) * (2 + shardIndex * 0.45), 1.5 + shardIndex * 0.35, math.sin(angle) * (2 + shardIndex * 0.45))
        TweenService:Create(shard, TweenInfo.new(0.65 + shardIndex * 0.04, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Position = destination,
            Orientation = Vector3.new(shardIndex * 31, index * 23, shardIndex * 47),
            Transparency = 1,
        }):Play()
        Debris:AddItem(shard, 1.4)
    end
end

local function breakForgottenBossArenaCrystals()
    local _, cave = getForgottenBossModel()
    if not cave then return end
    for index = 1, 8 do
        local cluster = cave:FindFirstChild("ForgottenHeartArenaCrystal_" .. index)
        if cluster and not forgottenBossBrokenCrystals[cluster] then
            forgottenBossBrokenCrystals[cluster] = true
            local origin = cluster:GetPivot().Position
            createForgottenBossDebris(origin, index, 5)
            for _, piece in ipairs(cluster:GetDescendants()) do
                if piece:IsA("BasePart") then
                    TweenService:Create(piece, TweenInfo.new(0.24, Enum.EasingStyle.Quad), {
                        Transparency = 1,
                        Size = piece.Size * 0.18,
                    }):Play()
                end
            end
            task.delay(8, function()
                if not cluster.Parent then return end
                for _, piece in ipairs(cluster:GetDescendants()) do
                    if piece:IsA("BasePart") then
                        local originalSize = piece.Name == "CrystalCore" and Vector3.new(2.1, 5.2, 2.1) or Vector3.new(1.1, 2.8, 1.1)
                        piece.Transparency = 0
                        piece.Size = originalSize * 0.18
                        TweenService:Create(piece, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                            Size = originalSize,
                        }):Play()
                    end
                end
                forgottenBossBrokenCrystals[cluster] = nil
            end)
        end
    end
end

local function playForgottenBossTelegraph()
    forgottenBossVisualGeneration += 1
    forgottenBossAttackGeneration += 1
    local generation = forgottenBossVisualGeneration
    local attackGeneration = forgottenBossAttackGeneration
    local core, light = getForgottenBossVisual()
    if not core then return end
    local phaseTwo = player:GetAttribute("ForgottenHeartBossPhase") == 2
    local attackType = player:GetAttribute("ForgottenHeartBossAttackType")
    local color = attackType == "ShardRain"
        and Color3.fromRGB(255, 166, 220)
        or (attackType == "EchoPulse"
            and Color3.fromRGB(177, 146, 255)
            or Color3.fromRGB(125, 232, 255))
    TweenService:Create(core, TweenInfo.new(0.28, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Color = color,
        Size = phaseTwo and Vector3.new(5.2, 5.2, 3.5) or Vector3.new(4.5, 4.5, 3),
    }):Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.28), {
            Color = color,
            Brightness = 6,
            Range = phaseTwo and 38 or 31,
        }):Play()
    end

    local leftBase, rightBase = getForgottenBossArmBases()
    if leftBase and rightBase then
        if attackType == "CrystalSlam" then
            tweenForgottenBossArms(
                leftBase * CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(-32), 0, math.rad(-16)),
                rightBase * CFrame.new(0, 3.2, 0) * CFrame.Angles(math.rad(-32), 0, math.rad(16)),
                0.38
            )
            task.delay(0.82, function()
                if attackGeneration ~= forgottenBossAttackGeneration then return end
                tweenForgottenBossArms(
                    leftBase * CFrame.new(0, -0.8, -0.8) * CFrame.Angles(math.rad(48), 0, math.rad(-8)),
                    rightBase * CFrame.new(0, -0.8, -0.8) * CFrame.Angles(math.rad(48), 0, math.rad(8)),
                    0.16,
                    Enum.EasingStyle.Quad
                )
            end)
        elseif attackType == "EchoPulse" then
            tweenForgottenBossArms(
                leftBase * CFrame.new(-1.1, 0.8, 0) * CFrame.Angles(0, 0, math.rad(52)),
                rightBase * CFrame.new(1.1, 0.8, 0) * CFrame.Angles(0, 0, math.rad(-52)),
                0.5
            )
        elseif attackType == "ShardRain" then
            tweenForgottenBossArms(
                leftBase * CFrame.new(-0.3, 2.6, 0.3) * CFrame.Angles(math.rad(-42), 0, math.rad(-28)),
                rightBase * CFrame.new(0.3, 2.6, 0.3) * CFrame.Angles(math.rad(-42), 0, math.rad(28)),
                0.42
            )
            breakForgottenBossArenaCrystals()
        end
    end

    task.delay(0.65, function()
        if generation ~= forgottenBossVisualGeneration or not core.Parent then return end
        updateForgottenBossPhaseVisual()
    end)
end

local function playForgottenBossPhaseTwo()
    if forgottenBossPhaseTwoPlayed then return end
    forgottenBossPhaseTwoPlayed = true
    local core, light = getForgottenBossVisual()
    if core then
        local purple = Color3.fromRGB(198, 132, 255)
        TweenService:Create(core, TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Color = purple,
            Size = Vector3.new(5.6, 5.6, 3.8),
        }):Play()
        if light then
            TweenService:Create(light, TweenInfo.new(0.5), {
                Color = purple,
                Brightness = 8,
                Range = 44,
            }):Play()
        end
    end
    local leftBase, rightBase = getForgottenBossArmBases()
    if leftBase and rightBase then
        tweenForgottenBossArms(
            leftBase * CFrame.new(-1.5, 1.6, 0) * CFrame.Angles(0, 0, math.rad(68)),
            rightBase * CFrame.new(1.5, 1.6, 0) * CFrame.Angles(0, 0, math.rad(-68)),
            0.7
        )
    end
    breakForgottenBossArenaCrystals()
    task.delay(1.25, resetForgottenBossArms)
end

local function showForgottenHeartRewardReveal()
    local existing = playerGui:FindFirstChild("ForgottenHeartRewardReveal")
    if existing then existing:Destroy() end

    local screen = Instance.new("ScreenGui")
    screen.Name = "ForgottenHeartRewardReveal"
    screen.IgnoreGuiInset = true
    screen.ResetOnSpawn = false
    screen.DisplayOrder = 140
    screen.Parent = playerGui

    local dim = Instance.new("Frame")
    dim.Size = UDim2.fromScale(1, 1)
    dim.BackgroundColor3 = Color3.fromRGB(8, 13, 24)
    dim.BackgroundTransparency = 1
    dim.BorderSizePixel = 0
    dim.Parent = screen

    local card = Instance.new("Frame")
    card.AnchorPoint = Vector2.new(0.5, 0.5)
    card.Position = UDim2.fromScale(0.5, 0.53)
    card.Size = UDim2.fromScale(0.88, 0.46)
    card.BackgroundColor3 = Color3.fromRGB(31, 42, 61)
    card.BackgroundTransparency = 0.04
    card.BorderSizePixel = 0
    card.Parent = dim
    local cardConstraint = Instance.new("UISizeConstraint")
    cardConstraint.MinSize = Vector2.new(280, 270)
    cardConstraint.MaxSize = Vector2.new(500, 360)
    cardConstraint.Parent = card
    local cardCorner = Instance.new("UICorner")
    cardCorner.CornerRadius = UDim.new(0, 22)
    cardCorner.Parent = card
    local cardStroke = Instance.new("UIStroke")
    cardStroke.Color = Color3.fromRGB(146, 205, 255)
    cardStroke.Thickness = 2
    cardStroke.Transparency = 0.12
    cardStroke.Parent = card
    local gradient = Instance.new("UIGradient")
    gradient.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(37, 63, 88)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(42, 46, 76)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(67, 43, 82)),
    })
    gradient.Rotation = 25
    gradient.Parent = card

    local eyebrow = Instance.new("TextLabel")
    eyebrow.BackgroundTransparency = 1
    eyebrow.Position = UDim2.fromScale(0.08, 0.08)
    eyebrow.Size = UDim2.fromScale(0.84, 0.1)
    eyebrow.Font = Enum.Font.GothamBold
    eyebrow.Text = "ДРЕВНЯЯ СИЛА ПРИЗНАЛА ТЕБЯ"
    eyebrow.TextColor3 = Color3.fromRGB(174, 224, 255)
    eyebrow.TextScaled = true
    eyebrow.Parent = card

    local emblem = Instance.new("Frame")
    emblem.AnchorPoint = Vector2.new(0.5, 0.5)
    emblem.Position = UDim2.fromScale(0.5, 0.39)
    emblem.Size = UDim2.fromOffset(82, 82)
    emblem.BackgroundColor3 = Color3.fromRGB(83, 125, 160)
    emblem.BorderSizePixel = 0
    emblem.Parent = card
    local emblemCorner = Instance.new("UICorner")
    emblemCorner.CornerRadius = UDim.new(1, 0)
    emblemCorner.Parent = emblem
    local emblemStroke = Instance.new("UIStroke")
    emblemStroke.Color = Color3.fromRGB(190, 232, 255)
    emblemStroke.Thickness = 2
    emblemStroke.Parent = emblem
    local petViewport = Instance.new("ViewportFrame")
    petViewport.Size = UDim2.fromScale(1, 1)
    petViewport.BackgroundTransparency = 1
    petViewport.Ambient = Color3.fromRGB(170, 205, 238)
    petViewport.LightColor = Color3.fromRGB(225, 242, 255)
    petViewport.Parent = emblem
    local petWorld = Instance.new("WorldModel")
    petWorld.Parent = petViewport
    local petCamera = Instance.new("Camera")
    petCamera.CFrame = CFrame.lookAt(Vector3.new(0, 2.5, 7), Vector3.new(0, 1.7, 0))
    petCamera.Parent = petViewport
    petViewport.CurrentCamera = petCamera
    local petModel = Instance.new("Model")
    petModel.Name = "ForgottenHeartGuardianRewardPreview"
    petModel.Parent = petWorld
    local function previewPart(name, size, position, color, shape, material)
        local piece = Instance.new("Part")
        piece.Name = name
        piece.Size = size
        piece.Position = position
        piece.Anchored = true
        piece.CanCollide = false
        piece.Material = material or Enum.Material.Slate
        piece.Color = color
        if shape then piece.Shape = shape end
        piece.Parent = petModel
        return piece
    end
    previewPart("Body", Vector3.new(2.1, 2.0, 1.7), Vector3.new(0, 1.2, 0), Color3.fromRGB(78, 104, 127), Enum.PartType.Ball)
    previewPart("Head", Vector3.new(1.55, 1.4, 1.4), Vector3.new(0, 2.55, 0), Color3.fromRGB(103, 129, 151), Enum.PartType.Ball)
    previewPart("LeftArm", Vector3.new(0.75, 1.5, 0.75), Vector3.new(-1.25, 1.25, 0), Color3.fromRGB(78, 104, 127), Enum.PartType.Ball)
    previewPart("RightArm", Vector3.new(0.75, 1.5, 0.75), Vector3.new(1.25, 1.25, 0), Color3.fromRGB(78, 104, 127), Enum.PartType.Ball)
    previewPart("HeartCore", Vector3.new(0.75, 0.75, 0.45), Vector3.new(0, 1.45, 0.86), Color3.fromRGB(128, 224, 255), Enum.PartType.Ball, Enum.Material.Neon)
    previewPart("CrownCrystal", Vector3.new(0.45, 1.0, 0.45), Vector3.new(0, 3.65, 0), Color3.fromRGB(170, 142, 245), Enum.PartType.Wedge, Enum.Material.Neon)

    local rarity = Instance.new("TextLabel")
    rarity.BackgroundTransparency = 1
    rarity.Position = UDim2.fromScale(0.08, 0.59)
    rarity.Size = UDim2.fromScale(0.84, 0.09)
    rarity.Font = Enum.Font.GothamBlack
    rarity.Text = "МИФИЧЕСКИЙ ПИТОМЕЦ"
    rarity.TextColor3 = Color3.fromRGB(204, 165, 255)
    rarity.TextScaled = true
    rarity.Parent = card

    local petName = Instance.new("TextLabel")
    petName.BackgroundTransparency = 1
    petName.Position = UDim2.fromScale(0.06, 0.68)
    petName.Size = UDim2.fromScale(0.88, 0.1)
    petName.Font = Enum.Font.GothamBlack
    petName.Text = "СТРАЖ ЗАБЫТОГО СЕРДЦА"
    petName.TextColor3 = Color3.fromRGB(245, 247, 255)
    petName.TextScaled = true
    petName.Parent = card

    local rewardLine = Instance.new("TextLabel")
    rewardLine.BackgroundTransparency = 1
    rewardLine.Position = UDim2.fromScale(0.07, 0.79)
    rewardLine.Size = UDim2.fromScale(0.86, 0.06)
    rewardLine.Font = Enum.Font.GothamMedium
    rewardLine.Text = "+1 200 монет  ·  +5 осколков  ·  +800 опыта"
    rewardLine.TextColor3 = Color3.fromRGB(194, 216, 235)
    rewardLine.TextScaled = true
    rewardLine.Parent = card

    local close = Instance.new("TextButton")
    close.AnchorPoint = Vector2.new(0.5, 1)
    close.Position = UDim2.fromScale(0.5, 0.98)
    close.Size = UDim2.fromOffset(160, 34)
    close.BackgroundColor3 = Color3.fromRGB(116, 174, 211)
    close.TextColor3 = Color3.fromRGB(16, 28, 42)
    close.Font = Enum.Font.GothamBold
    close.TextSize = 14
    close.Text = "ЗАБРАТЬ НАГРАДУ"
    close.AutoButtonColor = true
    close.Parent = card
    local closeCorner = Instance.new("UICorner")
    closeCorner.CornerRadius = UDim.new(0, 11)
    closeCorner.Parent = close

    local closed = false
    local function dismiss()
        if closed then return end
        closed = true
        TweenService:Create(dim, TweenInfo.new(0.22), {BackgroundTransparency = 1}):Play()
        TweenService:Create(card, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
            Position = UDim2.fromScale(0.5, 0.58),
            BackgroundTransparency = 1,
        }):Play()
        task.delay(0.24, function()
            if screen.Parent then screen:Destroy() end
        end)
    end
    close.Activated:Connect(dismiss)

    card.Size = UDim2.fromScale(0.78, 0.4)
    TweenService:Create(dim, TweenInfo.new(0.25), {BackgroundTransparency = 0.28}):Play()
    TweenService:Create(card, TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = UDim2.fromScale(0.88, 0.46),
        Position = UDim2.fromScale(0.5, 0.5),
    }):Play()
    TweenService:Create(emblem, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Rotation = 360,
    }):Play()
    task.spawn(function()
        while screen.Parent and not closed do
            TweenService:Create(emblem, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                BackgroundColor3 = Color3.fromRGB(119, 151, 205),
            }):Play()
            task.wait(1.1)
            if not screen.Parent or closed then break end
            TweenService:Create(emblem, TweenInfo.new(1.1, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {
                BackgroundColor3 = Color3.fromRGB(83, 125, 160),
            }):Play()
            task.wait(1.1)
        end
    end)
end

local function playForgottenBossVictory()
    forgottenBossVisualGeneration += 1
    forgottenBossAttackGeneration += 1
    local generation = forgottenBossVisualGeneration
    local guardian = getForgottenBossModel()
    local core, light = getForgottenBossVisual()
    if not core or not guardian then return end
    local gold = Color3.fromRGB(255, 224, 151)
    TweenService:Create(core, TweenInfo.new(0.55, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Color = gold,
        Size = Vector3.new(6, 6, 4),
    }):Play()
    if light then
        TweenService:Create(light, TweenInfo.new(0.55), {
            Color = gold,
            Brightness = 8,
            Range = 46,
        }):Play()
    end
    local left, right = getForgottenBossArms()
    if left then
        TweenService:Create(left, TweenInfo.new(0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
            CFrame = left.CFrame * CFrame.new(-2, -2.5, 0) * CFrame.Angles(0, 0, math.rad(-65)),
            Transparency = 1,
        }):Play()
    end
    if right then
        TweenService:Create(right, TweenInfo.new(0.9, Enum.EasingStyle.Bounce, Enum.EasingDirection.Out), {
            CFrame = right.CFrame * CFrame.new(2, -2.5, 0) * CFrame.Angles(0, 0, math.rad(65)),
            Transparency = 1,
        }):Play()
    end
    for _, name in ipairs({"GuardianBody", "GuardianHead"}) do
        local piece = guardian:FindFirstChild(name)
        if piece and piece:IsA("BasePart") then
            TweenService:Create(piece, TweenInfo.new(1.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
                Transparency = 1,
                Size = piece.Size * 0.65,
            }):Play()
        end
    end
    task.delay(2.2, function()
        if generation == forgottenBossVisualGeneration and core.Parent then
            core.Size = Vector3.new(6, 6, 4)
            core.Color = gold
        end
    end)
end

player:GetAttributeChangedSignal("ForgottenHeartBossPhase"):Connect(function()
    if player:GetAttribute("ForgottenHeartBossPhase") == 2 then
        playForgottenBossPhaseTwo()
    else
        updateForgottenBossPhaseVisual()
    end
end)
player:GetAttributeChangedSignal("ForgottenHeartBossWindup"):Connect(function()
    if player:GetAttribute("ForgottenHeartBossWindup") == true then
        playForgottenBossTelegraph()
    else
        forgottenBossAttackGeneration += 1
        resetForgottenBossArms()
        updateForgottenBossPhaseVisual()
    end
end)
player:GetAttributeChangedSignal("ForgottenHeartBossRewardReveal"):Connect(function()
    if player:GetAttribute("ForgottenHeartBossRewardReveal") == true then
        playForgottenBossVictory()
        showForgottenHeartRewardReveal()
    end
end)
updateForgottenBossPhaseVisual()


-- Star Eater client presentation: local-only effects keyed by server-authoritative boss state.
-- The server owns health, attack timing, damage and rewards; this block only animates visuals.
local function getLocalVoidBossParts()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local void = world and world:FindFirstChild("VoidFrontier")
    local arena = void and void:FindFirstChild("VoidBossArena")
    local boss = arena and arena:FindFirstChild("StarEater")
    local core = boss and boss:FindFirstChild("StarEaterCore")
    local body = boss and boss:FindFirstChild("StarEaterBody")
    local light = core and core:FindFirstChildOfClass("PointLight")
    return boss, core, body, light, arena
end

local voidBossVisualGeneration = 0
local voidBossAttackGeneration = 0
local voidBossIdleTween
local voidBossIdleSizeTween
local voidBossCameraShakeUntil = 0
local voidBossCameraShakeStrength = 0
local voidBossCameraShakeBound = false
local voidBossCoreBaseSize
local voidBossEffects = {}

local VOID_BOSS_PHASE_COLORS = {
    [1] = Color3.fromRGB(177, 132, 255),
    [2] = Color3.fromRGB(117, 174, 255),
    [3] = Color3.fromRGB(255, 104, 173),
}

local function getVoidBossPhaseColor(phase)
    return VOID_BOSS_PHASE_COLORS[math.clamp(tonumber(phase) or 1, 1, 3)] or VOID_BOSS_PHASE_COLORS[1]
end

local function createVoidBossScreenFlash(color, transparency, duration)
    local flash = Instance.new("Frame")
    flash.Name = "VoidBossLocalFlash"
    flash.Size = UDim2.fromScale(1, 1)
    flash.BackgroundColor3 = color
    flash.BackgroundTransparency = transparency
    flash.BorderSizePixel = 0
    flash.ZIndex = 90
    flash.Parent = gui
    local tween = TweenService:Create(flash, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        BackgroundTransparency = 1,
    })
    tween:Play()
    task.delay(duration + 0.1, function()
        if flash.Parent then flash:Destroy() end
    end)
end

local function createVoidBossPulseRing(position, radius, color, duration)
    local ring = Instance.new("Part")
    ring.Name = "VoidBossLocalPulse"
    ring.Shape = Enum.PartType.Cylinder
    ring.Size = Vector3.new(0.22, 2, 2)
    ring.CFrame = CFrame.new(position.X, 21.8, position.Z) * CFrame.Angles(0, 0, math.rad(90))
    ring.Anchored = true
    ring.CanCollide = false
    ring.CanTouch = false
    ring.CanQuery = false
    ring.CastShadow = false
    ring.Material = Enum.Material.Neon
    ring.Color = color
    ring.Transparency = 0.28
    ring.Parent = Workspace
    TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(0.22, radius * 2, radius * 2),
        Transparency = 1,
    }):Play()
    task.delay(duration + 0.1, function()
        if ring.Parent then ring:Destroy() end
    end)
end

local function requestVoidBossCameraShake(duration, strength)
    voidBossCameraShakeUntil = math.max(voidBossCameraShakeUntil, os.clock() + duration)
    voidBossCameraShakeStrength = math.max(voidBossCameraShakeStrength, strength)
    if voidBossCameraShakeBound then return end
    voidBossCameraShakeBound = true
    RunService:BindToRenderStep("NestRaidersVoidBossCameraShake", Enum.RenderPriority.Camera.Value + 1, function()
        local remaining = voidBossCameraShakeUntil - os.clock()
        if remaining <= 0 then
            RunService:UnbindFromRenderStep("NestRaidersVoidBossCameraShake")
            voidBossCameraShakeBound = false
            voidBossCameraShakeStrength = 0
            return
        end
        local camera = Workspace.CurrentCamera
        if camera then
            local fade = math.clamp(remaining / math.max(duration, 0.05), 0, 1)
            local amount = voidBossCameraShakeStrength * fade
            local now = os.clock()
            camera.CFrame = camera.CFrame * CFrame.new(
                math.sin(now * 47) * amount,
                math.cos(now * 39) * amount * 0.65,
                0
            )
        end
    end)
end

local function ensureVoidBossEffects()
    local boss, core, body, light = getLocalVoidBossParts()
    if not boss or not core then return nil end
    if not voidBossCoreBaseSize then voidBossCoreBaseSize = core.Size end

    if not voidBossEffects.Highlight or not voidBossEffects.Highlight.Parent then
        local highlight = Instance.new("Highlight")
        highlight.Name = "VoidBossLocalHighlight"
        highlight.Adornee = boss
        highlight.DepthMode = Enum.HighlightDepthMode.Occluded
        highlight.FillTransparency = 0.9
        highlight.OutlineTransparency = 0.38
        highlight.Parent = boss
        voidBossEffects.Highlight = highlight
    end

    if not voidBossEffects.Attachment or not voidBossEffects.Attachment.Parent then
        local attachment = Instance.new("Attachment")
        attachment.Name = "VoidBossClientFXAttachment"
        attachment.Parent = core
        voidBossEffects.Attachment = attachment
    end

    if not voidBossEffects.Particles or not voidBossEffects.Particles.Parent then
        local emitter = Instance.new("ParticleEmitter")
        emitter.Name = "VoidBossClientStarParticles"
        emitter.Texture = "rbxasset://textures/particles/sparkles_main.dds"
        emitter.Enabled = false
        emitter.Rate = 0
        emitter.Lifetime = NumberRange.new(0.45, 0.95)
        emitter.Speed = NumberRange.new(1.2, 3.8)
        emitter.SpreadAngle = Vector2.new(180, 180)
        emitter.LightEmission = 0.9
        emitter.Rotation = NumberRange.new(0, 360)
        emitter.RotSpeed = NumberRange.new(-80, 80)
        emitter.Size = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.42),
            NumberSequenceKeypoint.new(0.55, 0.2),
            NumberSequenceKeypoint.new(1, 0),
        })
        emitter.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.12),
            NumberSequenceKeypoint.new(1, 1),
        })
        emitter.Parent = voidBossEffects.Attachment
        voidBossEffects.Particles = emitter
    end

    return boss, core, body, light, voidBossEffects.Highlight, voidBossEffects.Particles
end

local function stopVoidBossIdleVisual()
    if voidBossIdleTween then
        voidBossIdleTween:Cancel()
        voidBossIdleTween = nil
    end
    if voidBossIdleSizeTween then
        voidBossIdleSizeTween:Cancel()
        voidBossIdleSizeTween = nil
    end
end

local function updateVoidBossVisual()
    local boss, core, body, light, highlight, particles = ensureVoidBossEffects()
    if not boss then return end
    local inVoid = player:GetAttribute("CurrentBiome") == "VoidFrontier"
    local completed = player:GetAttribute("VoidBossCompleted") == true
    local phase = math.clamp(tonumber(player:GetAttribute("VoidBossPhase")) or 1, 1, 3)
    local color = getVoidBossPhaseColor(phase)

    highlight.Enabled = inVoid and not completed
    highlight.FillColor = color
    highlight.OutlineColor = color
    particles.Enabled = inVoid and not completed
    particles.Rate = inVoid and not completed and (phase * 4) or 0
    particles.Color = ColorSequence.new(color)

    if light then
        light.Color = color
        if inVoid and not completed then
            stopVoidBossIdleVisual()
            local baseBrightness = phase == 1 and 2.2 or (phase == 2 and 2.8 or 3.4)
            voidBossIdleTween = TweenService:Create(light,
                TweenInfo.new(1.05 - phase * 0.12, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true),
                { Brightness = baseBrightness + 0.85 })
            voidBossIdleTween:Play()
        else
            stopVoidBossIdleVisual()
            light.Brightness = completed and 0.35 or 0.8
        end
    end
end

local function playVoidBossPhaseTransition()
    if player:GetAttribute("CurrentBiome") ~= "VoidFrontier" then return end
    local _, core, _, _, _, particles, arena = ensureVoidBossEffects()
    if not core then return end
    local phase = math.clamp(tonumber(player:GetAttribute("VoidBossPhase")) or 1, 1, 3)
    local color = getVoidBossPhaseColor(phase)
    particles:Emit(24 + phase * 12)
    createVoidBossPulseRing(core.Position, phase == 3 and 44 or 34, color, 0.9)
    createVoidBossScreenFlash(color, 0.82, 0.55)
    requestVoidBossCameraShake(0.42, 0.18 + phase * 0.035)
end

local function playVoidBossHitReaction()
    if player:GetAttribute("CurrentBiome") ~= "VoidFrontier" then return end
    local _, core, _, light, _, particles = ensureVoidBossEffects()
    if not core then return end
    voidBossVisualGeneration += 1
    local generation = voidBossVisualGeneration
    local baseSize = voidBossCoreBaseSize or core.Size
    particles:Emit(12)
    if light then
        local phase = tonumber(player:GetAttribute("VoidBossPhase")) or 1
        light.Color = getVoidBossPhaseColor(phase)
        TweenService:Create(light, TweenInfo.new(0.09, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Brightness = 5.2,
        }):Play()
        task.delay(0.13, function()
            if generation ~= voidBossVisualGeneration or not light.Parent then return end
            TweenService:Create(light, TweenInfo.new(0.24, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                Brightness = 2.4 + phase * 0.45,
            }):Play()
        end)
    end
    TweenService:Create(core, TweenInfo.new(0.09, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
        Size = baseSize * 1.16,
    }):Play()
    task.delay(0.1, function()
        if generation ~= voidBossVisualGeneration or not core.Parent then return end
        TweenService:Create(core, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Size = baseSize,
        }):Play()
    end)
end

local function playVoidBossTelegraph()
    if player:GetAttribute("CurrentBiome") ~= "VoidFrontier" then return end
    local _, core, _, light, _, particles = ensureVoidBossEffects()
    if not core then return end
    voidBossAttackGeneration += 1
    local generation = voidBossAttackGeneration
    local attackType = player:GetAttribute("VoidBossAttackType")
    local phase = math.clamp(tonumber(player:GetAttribute("VoidBossPhase")) or 1, 1, 3)
    local color = getVoidBossPhaseColor(phase)
    local radius = attackType == "Collapse" and 44
        or (attackType == "VoidPulse" and 27 or (attackType == "Starfall" and 18 or 13))
    particles:Emit(attackType == "Collapse" and 42 or 20)
    if light then
        TweenService:Create(light, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Color = attackType == "Collapse" and Color3.fromRGB(255, 92, 154) or color,
            Brightness = attackType == "Collapse" and 5.8 or 4.8,
        }):Play()
    end
    if attackType == "VoidPulse" or attackType == "Collapse" then
        createVoidBossPulseRing(core.Position, radius, color, attackType == "Collapse" and 1.9 or 1.35)
    end
    if attackType == "Collapse" then
        createVoidBossScreenFlash(Color3.fromRGB(255, 92, 154), 0.88, 1.15)
        requestVoidBossCameraShake(1.0, 0.32)
    elseif attackType == "RiftSlam" then
        requestVoidBossCameraShake(0.35, 0.13)
    end
    task.delay(0.35, function()
        if generation ~= voidBossAttackGeneration or not light or not light.Parent then return end
        if player:GetAttribute("VoidBossWindup") ~= true then
            local currentPhase = tonumber(player:GetAttribute("VoidBossPhase")) or 1
            TweenService:Create(light, TweenInfo.new(0.25), {
                Color = getVoidBossPhaseColor(currentPhase),
                Brightness = 2.2 + currentPhase * 0.45,
            }):Play()
        end
    end)
end

local function playVoidBossPlayerDamageFeedback()
    if player:GetAttribute("CurrentBiome") ~= "VoidFrontier" then return end
    createVoidBossScreenFlash(Color3.fromRGB(255, 68, 105), 0.78, 0.42)
    requestVoidBossCameraShake(0.22, 0.2)
end

local function playVoidBossVictory()
    if player:GetAttribute("CurrentBiome") ~= "VoidFrontier" then return end
    local _, core, _, light, highlight, particles = ensureVoidBossEffects()
    if not core then return end
    voidBossAttackGeneration += 1
    stopVoidBossIdleVisual()
    particles.Enabled = false
    particles:Emit(72)
    createVoidBossPulseRing(core.Position, 48, Color3.fromRGB(255, 224, 160), 1.25)
    createVoidBossScreenFlash(Color3.fromRGB(255, 224, 160), 0.76, 1.0)
    requestVoidBossCameraShake(0.65, 0.24)
    if light then
        TweenService:Create(light, TweenInfo.new(0.75, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
            Color = Color3.fromRGB(255, 224, 160),
            Brightness = 0.4,
        }):Play()
    end
    if highlight then
        highlight.FillColor = Color3.fromRGB(255, 224, 160)
        highlight.OutlineColor = Color3.fromRGB(255, 224, 160)
        highlight.FillTransparency = 0.72
        highlight.OutlineTransparency = 0.12
    end
end

local initialVoidPhase = tonumber(player:GetAttribute("VoidBossPhase")) or 1
player:GetAttributeChangedSignal("CurrentBiome"):Connect(updateVoidBossVisual)
player:GetAttributeChangedSignal("VoidBossPhase"):Connect(function()
    local phase = tonumber(player:GetAttribute("VoidBossPhase")) or 1
    if phase ~= initialVoidPhase then
        initialVoidPhase = phase
        playVoidBossPhaseTransition()
    end
    updateVoidBossVisual()
end)
player:GetAttributeChangedSignal("VoidBossCompleted"):Connect(updateVoidBossVisual)
player:GetAttributeChangedSignal("VoidBossHitPulse"):Connect(playVoidBossHitReaction)
player:GetAttributeChangedSignal("VoidBossWindup"):Connect(function()
    if player:GetAttribute("VoidBossWindup") == true then
        playVoidBossTelegraph()
    else
        voidBossAttackGeneration += 1
        updateVoidBossVisual()
    end
end)
player:GetAttributeChangedSignal("VoidBossDamagePulse"):Connect(playVoidBossPlayerDamageFeedback)
player:GetAttributeChangedSignal("VoidBossRewardReveal"):Connect(function()
    if player:GetAttribute("VoidBossRewardReveal") == true then
        playVoidBossVictory()
    end
end)
updateVoidBossVisual()

local function filterForgottenBossWarning(instance)
    if instance:IsA("BasePart") and (instance.Name == "ForgottenHeartAttackWarning"
        or instance.Name == "VoidBossAttackWarning") then
        local function updateVisibility()
            if instance.Parent then
                instance.LocalTransparencyModifier = instance:GetAttribute("TargetUserId") == player.UserId and 0 or 1
            end
        end
        instance:GetAttributeChangedSignal("TargetUserId"):Connect(updateVisibility)
        task.defer(updateVisibility)
    end
end
for _, descendant in ipairs(Workspace:GetDescendants()) do
    filterForgottenBossWarning(descendant)
end
Workspace.DescendantAdded:Connect(filterForgottenBossWarning)


-- Volcanic heat HUD: values are replicated from the server, never client-authoritative.
local heatPanel = Instance.new("Frame")
heatPanel.Name = "VolcanicHeatPanel"
heatPanel.AnchorPoint = Vector2.new(1, 0)
heatPanel.Position = UDim2.new(1, -24, 0, 110)
heatPanel.Size = UDim2.fromOffset(260, 78)
heatPanel.BackgroundColor3 = Color3.fromRGB(48, 35, 34)
heatPanel.BackgroundTransparency = 0.08
heatPanel.Visible = false
heatPanel.Parent = gui
addCorner(heatPanel, 14)
addStroke(heatPanel, Color3.fromRGB(255, 153, 88), 1.5)

local heatTitle = Instance.new("TextLabel")
heatTitle.BackgroundTransparency = 1
heatTitle.Position = UDim2.fromOffset(14, 7)
heatTitle.Size = UDim2.new(1, -28, 0, 22)
heatTitle.Font = Enum.Font.GothamBold
heatTitle.Text = "ТЕМПЕРАТУРА"
heatTitle.TextColor3 = Color3.fromRGB(255, 220, 190)
heatTitle.TextSize = 14
heatTitle.TextXAlignment = Enum.TextXAlignment.Left
heatTitle.Parent = heatPanel

local heatBarBack = Instance.new("Frame")
heatBarBack.Position = UDim2.fromOffset(14, 34)
heatBarBack.Size = UDim2.new(1, -28, 0, 13)
heatBarBack.BackgroundColor3 = Color3.fromRGB(91, 68, 62)
heatBarBack.Parent = heatPanel
addCorner(heatBarBack, 8)

local heatBar = Instance.new("Frame")
heatBar.Size = UDim2.fromScale(0, 1)
heatBar.BackgroundColor3 = Color3.fromRGB(255, 160, 70)
heatBar.Parent = heatBarBack
addCorner(heatBar, 8)

local heatStatus = Instance.new("TextLabel")
heatStatus.BackgroundTransparency = 1
heatStatus.Position = UDim2.fromOffset(14, 51)
heatStatus.Size = UDim2.new(1, -28, 0, 19)
heatStatus.Font = Enum.Font.GothamMedium
heatStatus.TextColor3 = Color3.fromRGB(255, 238, 220)
heatStatus.TextSize = 11
heatStatus.TextXAlignment = Enum.TextXAlignment.Left
heatStatus.Parent = heatPanel

local function updateHeatPanel()
    local inEmberlands = player:GetAttribute("CurrentBiome") == "Emberlands"
    heatPanel.Visible = inEmberlands
    if not inEmberlands then return end
    local heat = math.clamp(tonumber(player:GetAttribute("Heat")) or 0, 0, 100)
    local protection = math.clamp(tonumber(player:GetAttribute("HeatProtection")) or 0, 0, 100)
    heatBar.Size = UDim2.fromScale(heat / 100, 1)
    heatBar.BackgroundColor3 = heat >= 90 and Color3.fromRGB(255, 70, 48)
        or (heat >= 65 and Color3.fromRGB(255, 139, 48) or Color3.fromRGB(255, 190, 86))
    if player:GetAttribute("HeatInSanctuary") then
        heatStatus.Text = "ОХЛАЖДЕНИЕ · ЗАЩИТА " .. protection .. "%"
    elseif heat >= 90 then
        heatStatus.Text = "КРИТИЧЕСКИЙ ПЕРЕГРЕВ · ИЩИ УБЕЖИЩЕ!"
    elseif heat >= 65 then
        heatStatus.Text = "ОПАСНО · ОТСТУПИ ОТ ЛАВЫ"
    elseif heat > 0 then
        heatStatus.Text = "ЖАР НАКАПЛИВАЕТСЯ · ЗАЩИТА " .. protection .. "%"
    else
        heatStatus.Text = "ТЕМПЕРАТУРА В НОРМЕ"
    end
end
for _, attribute in ipairs({"CurrentBiome", "Heat", "HeatInSanctuary", "HeatProtection"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateHeatPanel)
end
updateHeatPanel()


-- Ashfall event HUD: event phase and saved crystal count are server-authoritative.
local ashfallPanel = Instance.new("Frame")
ashfallPanel.Name = "AshfallEventPanel"
ashfallPanel.AnchorPoint = Vector2.new(1, 0)
ashfallPanel.Position = UDim2.new(1, -24, 0, 198)
ashfallPanel.Size = UDim2.fromOffset(260, 78)
ashfallPanel.BackgroundColor3 = Color3.fromRGB(48, 35, 34)
ashfallPanel.BackgroundTransparency = 0.08
ashfallPanel.Visible = false
ashfallPanel.Parent = gui
addCorner(ashfallPanel, 14)
addStroke(ashfallPanel, Color3.fromRGB(255, 190, 92), 1.5)

local ashfallTitle = Instance.new("TextLabel")
ashfallTitle.BackgroundTransparency = 1
ashfallTitle.Position = UDim2.fromOffset(14, 7)
ashfallTitle.Size = UDim2.new(1, -28, 0, 22)
ashfallTitle.Font = Enum.Font.GothamBold
ashfallTitle.Text = "ВУЛКАНИЧЕСКОЕ СОБЫТИЕ"
ashfallTitle.TextColor3 = Color3.fromRGB(255, 220, 190)
ashfallTitle.TextSize = 13
ashfallTitle.TextXAlignment = Enum.TextXAlignment.Left
ashfallTitle.Parent = ashfallPanel

local ashfallStatus = Instance.new("TextLabel")
ashfallStatus.BackgroundTransparency = 1
ashfallStatus.Position = UDim2.fromOffset(14, 31)
ashfallStatus.Size = UDim2.new(1, -28, 0, 19)
ashfallStatus.Font = Enum.Font.GothamMedium
ashfallStatus.TextColor3 = Color3.fromRGB(255, 238, 220)
ashfallStatus.TextSize = 11
ashfallStatus.TextXAlignment = Enum.TextXAlignment.Left
ashfallStatus.Parent = ashfallPanel

local ashfallCrystals = Instance.new("TextLabel")
ashfallCrystals.BackgroundTransparency = 1
ashfallCrystals.Position = UDim2.fromOffset(14, 51)
ashfallCrystals.Size = UDim2.new(1, -28, 0, 18)
ashfallCrystals.Font = Enum.Font.GothamBold
ashfallCrystals.TextColor3 = Color3.fromRGB(255, 204, 119)
ashfallCrystals.TextSize = 11
ashfallCrystals.TextXAlignment = Enum.TextXAlignment.Left
ashfallCrystals.Parent = ashfallPanel

local function updateAshfallPanel()
    local inEmberlands = player:GetAttribute("CurrentBiome") == "Emberlands"
    ashfallPanel.Visible = inEmberlands
    if not inEmberlands then return end
    local phase = tostring(player:GetAttribute("AshfallPhase") or "IDLE")
    local seconds = math.max(0, tonumber(player:GetAttribute("AshfallSeconds")) or 0)
    if phase == "WARNING" then
        ashfallStatus.Text = "ИЗВЕРЖЕНИЕ ЧЕРЕЗ " .. seconds .. " СЕК. · ИЩИ УКРЫТИЕ!"
    elseif phase == "ERUPTION" then
        ashfallStatus.Text = "ИЗВЕРЖЕНИЕ! УКЛОНЯЙСЯ ОТ ЛАВОВЫХ ВОЛН!"
    elseif phase == "AFTERMATH" then
        ashfallStatus.Text = "ПОСЛЕДСТВИЯ · КРИСТАЛЛЫ ЕЩЁ " .. seconds .. " СЕК."
    else
        ashfallStatus.Text = "Следующее извержение примерно через " .. seconds .. " сек."
    end
    ashfallCrystals.Text = "Пепельные кристаллы: " .. math.max(0, tonumber(player:GetAttribute("AshCrystals")) or 0)
end
for _, attribute in ipairs({"CurrentBiome", "AshfallPhase", "AshfallSeconds", "AshCrystals"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateAshfallPanel)
end
updateAshfallPanel()

-- Meteorfall HUD: server-authoritative warning, impacts and personal collection progress.
local meteorfallPanel = Instance.new("Frame")
meteorfallPanel.Name = "MeteorfallEventPanel"
meteorfallPanel.AnchorPoint = Vector2.new(1, 0)
meteorfallPanel.Position = UDim2.new(1, -24, 0, 198)
meteorfallPanel.Size = UDim2.fromOffset(260, 82)
meteorfallPanel.BackgroundColor3 = Color3.fromRGB(55, 43, 62)
meteorfallPanel.BackgroundTransparency = 0.08
meteorfallPanel.Visible = false
meteorfallPanel.Parent = gui
addCorner(meteorfallPanel, 14)
addStroke(meteorfallPanel, Color3.fromRGB(255, 184, 126), 1.5)

local meteorfallTitle = Instance.new("TextLabel")
meteorfallTitle.BackgroundTransparency = 1
meteorfallTitle.Position = UDim2.fromOffset(14, 7)
meteorfallTitle.Size = UDim2.new(1, -28, 0, 22)
meteorfallTitle.Font = Enum.Font.GothamBold
meteorfallTitle.Text = "МЕТЕОРИТНЫЙ ДОЖДЬ"
meteorfallTitle.TextColor3 = Color3.fromRGB(255, 218, 173)
meteorfallTitle.TextSize = 13
meteorfallTitle.TextXAlignment = Enum.TextXAlignment.Left
meteorfallTitle.Parent = meteorfallPanel

local meteorfallStatus = Instance.new("TextLabel")
meteorfallStatus.BackgroundTransparency = 1
meteorfallStatus.Position = UDim2.fromOffset(14, 31)
meteorfallStatus.Size = UDim2.new(1, -28, 0, 20)
meteorfallStatus.Font = Enum.Font.GothamMedium
meteorfallStatus.TextColor3 = Color3.fromRGB(245, 232, 220)
meteorfallStatus.TextSize = 11
meteorfallStatus.TextXAlignment = Enum.TextXAlignment.Left
meteorfallStatus.Parent = meteorfallPanel

local meteorfallProgress = Instance.new("TextLabel")
meteorfallProgress.BackgroundTransparency = 1
meteorfallProgress.Position = UDim2.fromOffset(14, 54)
meteorfallProgress.Size = UDim2.new(1, -28, 0, 17)
meteorfallProgress.Font = Enum.Font.GothamBold
meteorfallProgress.TextColor3 = Color3.fromRGB(255, 197, 136)
meteorfallProgress.TextSize = 11
meteorfallProgress.TextXAlignment = Enum.TextXAlignment.Left
meteorfallProgress.Parent = meteorfallPanel

local function updateMeteorfallPanel()
    local visible = player:GetAttribute("CurrentBiome") == "AncientHeights"
    meteorfallPanel.Visible = visible
    if not visible then return end
    local phase = tostring(player:GetAttribute("MeteorfallPhase") or "IDLE")
    local seconds = math.max(0, tonumber(player:GetAttribute("MeteorfallSeconds")) or 0)
    if phase == "WARNING" then
        meteorfallStatus.Text = "Падение начнётся через " .. seconds .. " сек. · Найди укрытие!"
    elseif phase == "IMPACT" then
        meteorfallStatus.Text = "Метеориты падают! Следи за вспышками!"
    elseif phase == "SCAVENGE" then
        meteorfallStatus.Text = "Собирай осколки · ещё " .. seconds .. " сек."
    else
        meteorfallStatus.Text = "Следующий дождь примерно через " .. seconds .. " сек."
    end
    local collected = math.clamp(tonumber(player:GetAttribute("MeteorfallCollected")) or 0, 0, 5)
    meteorfallProgress.Text = "Осколки: " .. collected .. " / 5 · Всего: "
        .. math.max(0, tonumber(player:GetAttribute("MeteorShards")) or 0)
end
for _, attribute in ipairs({
    "CurrentBiome", "MeteorfallPhase", "MeteorfallSeconds", "MeteorfallCollected", "MeteorShards",
}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateMeteorfallPanel)
end
updateMeteorfallPanel()

-- Crystal Realm mining HUD: the saved shard balance is replicated by the server.
local crystalPanel = Instance.new("Frame")
crystalPanel.Name = "CrystalMiningPanel"
crystalPanel.AnchorPoint = Vector2.new(1, 0)
crystalPanel.Position = UDim2.new(1, -24, 0, 110)
crystalPanel.Size = UDim2.fromOffset(260, 78)
crystalPanel.BackgroundColor3 = Color3.fromRGB(48, 40, 68)
crystalPanel.BackgroundTransparency = 0.08
crystalPanel.Visible = false
crystalPanel.Parent = gui
addCorner(crystalPanel, 14)
addStroke(crystalPanel, Color3.fromRGB(190, 157, 255), 1.5)

local crystalTitle = Instance.new("TextLabel")
crystalTitle.BackgroundTransparency = 1
crystalTitle.Position = UDim2.fromOffset(14, 8)
crystalTitle.Size = UDim2.new(1, -28, 0, 22)
crystalTitle.Font = Enum.Font.GothamBold
crystalTitle.Text = "ХРУСТАЛЬНОЕ КОРОЛЕВСТВО"
crystalTitle.TextColor3 = Color3.fromRGB(225, 205, 255)
crystalTitle.TextSize = 13
crystalTitle.TextXAlignment = Enum.TextXAlignment.Left
crystalTitle.Parent = crystalPanel

local crystalBalance = Instance.new("TextLabel")
crystalBalance.BackgroundTransparency = 1
crystalBalance.Position = UDim2.fromOffset(14, 33)
crystalBalance.Size = UDim2.new(1, -28, 0, 18)
crystalBalance.Font = Enum.Font.GothamBold
crystalBalance.TextColor3 = Color3.fromRGB(206, 229, 255)
crystalBalance.TextSize = 12
crystalBalance.TextXAlignment = Enum.TextXAlignment.Left
crystalBalance.Parent = crystalPanel

local crystalHint = Instance.new("TextLabel")
crystalHint.BackgroundTransparency = 1
crystalHint.Position = UDim2.fromOffset(14, 53)
crystalHint.Size = UDim2.new(1, -28, 0, 16)
crystalHint.Font = Enum.Font.GothamMedium
crystalHint.Text = "Ищи сияющие жилы и добывай осколки"
crystalHint.TextColor3 = Color3.fromRGB(190, 180, 215)
crystalHint.TextSize = 10
crystalHint.TextXAlignment = Enum.TextXAlignment.Left
crystalHint.Parent = crystalPanel

local function updateCrystalPanel()
    local visible = player:GetAttribute("CurrentBiome") == "CrystalRealm"
    crystalPanel.Visible = visible
    if visible then
        crystalBalance.Text = "Кристальные осколки: " .. math.max(0, tonumber(player:GetAttribute("CrystalShards")) or 0)
    end
end
for _, attribute in ipairs({"CurrentBiome", "CrystalShards"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateCrystalPanel)
end
updateCrystalPanel()

-- Ancient Heights resource HUD: Elderwood balance is saved server-side.
local ancientPanel = Instance.new("Frame")
ancientPanel.Name = "AncientHarvestPanel"
ancientPanel.AnchorPoint = Vector2.new(1, 0)
ancientPanel.Position = UDim2.new(1, -24, 0, 110)
ancientPanel.Size = UDim2.fromOffset(260, 78)
ancientPanel.BackgroundColor3 = Color3.fromRGB(42, 61, 43)
ancientPanel.BackgroundTransparency = 0.08
ancientPanel.Visible = false
ancientPanel.Parent = gui
addCorner(ancientPanel, 14)
addStroke(ancientPanel, Color3.fromRGB(174, 214, 130), 1.5)

local ancientTitle = Instance.new("TextLabel")
ancientTitle.BackgroundTransparency = 1
ancientTitle.Position = UDim2.fromOffset(14, 8)
ancientTitle.Size = UDim2.new(1, -28, 0, 22)
ancientTitle.Font = Enum.Font.GothamBold
ancientTitle.Text = "ДРЕВНИЕ ВЫСОТЫ"
ancientTitle.TextColor3 = Color3.fromRGB(220, 239, 179)
ancientTitle.TextSize = 13
ancientTitle.TextXAlignment = Enum.TextXAlignment.Left
ancientTitle.Parent = ancientPanel

local elderwoodBalance = Instance.new("TextLabel")
elderwoodBalance.BackgroundTransparency = 1
elderwoodBalance.Position = UDim2.fromOffset(14, 33)
elderwoodBalance.Size = UDim2.new(1, -28, 0, 18)
elderwoodBalance.Font = Enum.Font.GothamBold
elderwoodBalance.TextColor3 = Color3.fromRGB(236, 241, 210)
elderwoodBalance.TextSize = 12
elderwoodBalance.TextXAlignment = Enum.TextXAlignment.Left
elderwoodBalance.Parent = ancientPanel

local ancientHint = Instance.new("TextLabel")
ancientHint.BackgroundTransparency = 1
ancientHint.Position = UDim2.fromOffset(14, 53)
ancientHint.Size = UDim2.new(1, -28, 0, 16)
ancientHint.Font = Enum.Font.GothamMedium
ancientHint.Text = "Ищи светящиеся древние корни"
ancientHint.TextColor3 = Color3.fromRGB(190, 211, 166)
ancientHint.TextSize = 10
ancientHint.TextXAlignment = Enum.TextXAlignment.Left
ancientHint.Parent = ancientPanel

local function updateAncientPanel()
    local visible = player:GetAttribute("CurrentBiome") == "AncientHeights"
    ancientPanel.Visible = visible
    if visible then
        elderwoodBalance.Text = "Древесная эссенция: " .. math.max(0, tonumber(player:GetAttribute("Elderwood")) or 0)
    end
end
for _, attribute in ipairs({"CurrentBiome", "Elderwood"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateAncientPanel)
end
updateAncientPanel()

local guideHighlight = Instance.new("Highlight")
guideHighlight.Name = "FirstPlayTarget"
guideHighlight.FillColor = Color3.fromRGB(255, 216, 129)
guideHighlight.OutlineColor = Color3.fromRGB(255, 255, 255)
guideHighlight.FillTransparency = 0.65
guideHighlight.OutlineTransparency = 0
guideHighlight.Enabled = false
guideHighlight.Parent = Workspace.CurrentCamera or Workspace

local function firstPlayTarget()
    local world = Workspace:FindFirstChild("NestRaidersWorld")
    local island = world and world:FindFirstChild("StarterIsland")
    if not island then return nil end
    local eggs = tonumber(player:GetAttribute("EggCount")) or 0
    if eggs > 0 then
        local plots = island:FindFirstChild("PlayerPlots")
        for _, plot in ipairs(plots and plots:GetChildren() or {}) do
            if plot:GetAttribute("OwnerUserId") == player.UserId then
                return plot:FindFirstChild("HatchStation")
            end
        end
        return nil
    end
    local eggsFolder = island:FindFirstChild("EggSpawnPoints")
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    local nearest, bestDistance
    for _, egg in ipairs(eggsFolder and eggsFolder:GetChildren() or {}) do
        if egg:GetAttribute("WorldEgg") and not egg:GetAttribute("Collected") then
            local distance = root and (root.Position - egg.Position).Magnitude or 0
            if not bestDistance or distance < bestDistance then
                nearest, bestDistance = egg, distance
            end
        end
    end
    return nearest
end

local function updateFirstPlayGuide()
    if remotes:GetAttribute("WorldHealth") == "DEGRADED" then
        local reason = tostring(remotes:GetAttribute("WorldHealthError") or "неизвестная ошибка")
        guideText.Text = "⚠ ОШИБКА МИРА\n" .. string.sub(reason, 1, 120)
        guideHighlight.Enabled = false
        return
    end
    if not player:GetAttribute("ProfileLoaded") then
        guideText.Text = "ПЕРВОЕ ПРИКЛЮЧЕНИЕ\nПодключаем сохранение..."
        guideHighlight.Enabled = false
        return
    end
    if (tonumber(player:GetAttribute("CompanionCount")) or 0) > 0 then
        guideText.Text = "✓ ПЕРВЫЙ ПИТОМЕЦ!\nОткрой ☰ МЕНЮ → МОИ ПИТОМЦЫ."
        guideHighlight.Enabled = false
        guide.Visible = true
        return
    end
    local hasEgg = (tonumber(player:GetAttribute("EggCount")) or 0) > 0
    guideText.Text = hasEgg
        and "ШАГ 2 / 2 · ВЫЛУПЛЕНИЕ\nИди к светящемуся гнезду на своём участке. Нажми E / коснись кнопки."
        or "ШАГ 1 / 2 · ПЕРВОЕ ЯЙЦО\nНайди подсвеченное яйцо на острове. Подойди и нажми E / коснись кнопки."
    local target = firstPlayTarget()
    guideHighlight.Adornee = target
    guideHighlight.Enabled = target ~= nil
end
for _, attribute in ipairs({"ProfileLoaded", "EggCount", "CompanionCount", "PlotId"}) do
    player:GetAttributeChangedSignal(attribute):Connect(updateFirstPlayGuide)
end
task.spawn(function()
    while guide.Parent do
        updateFirstPlayGuide()
        task.wait(2)
    end
    guideHighlight:Destroy()
end)

-- Mark the HUD usable only after every panel, action and event binding has finished.
-- A partially constructed ScreenGui is not proof that the client initialized.
gui:SetAttribute("ClientReady", true)
print("[NEST RAIDERS] Client HUD initialized.")
