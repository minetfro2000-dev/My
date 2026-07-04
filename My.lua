local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local rootPart = character:WaitForChild("HumanoidRootPart")

-- ========== НАСТРОЙКИ ==========
local Settings = {
    AutoTWOH = { Enabled = false },
    AutoMiH = { Enabled = false },
    AutoDioBone = { Enabled = false },
    AutoFarm = { Enabled = false },
    AutoCollect = { Enabled = false },
    AutoItem = { Enabled = false },
    ESP = { Enabled = true },
    AntiAFK = { Enabled = true },
    NoFall = { Enabled = true },
    SpeedHack = { Enabled = false, Speed = 50 },
    TeleportToDio = { Enabled = false }
}

-- ========== ПОИСК REMOTE ==========
local function findAttackRemote()
    local remoteNames = {"AttackRemote", "Attack", "M1Remote", "Combat", "ClickRemote"}
    for _, name in ipairs(remoteNames) do
        local remote = ReplicatedStorage:FindFirstChild(name)
        if remote then return remote end
        remote = workspace:FindFirstChild(name)
        if remote then return remote end
    end
    for _, v in ipairs(ReplicatedStorage:GetChildren()) do
        if v:IsA("RemoteEvent") then return v end
    end
    return nil
end
local attackRemote = findAttackRemote()

-- ========== ПОИСК БОССОВ ==========
local function findDIO()
    for _, v in ipairs(workspace:GetChildren()) do
        if v:IsA("Model") and v:FindFirstChild("Humanoid") then
            local name = v.Name:lower()
            if name:find("dio") or name:find("heaven") or name:find("deo") then
                if v.Humanoid.Health > 0 then return v end
            end
        end
    end
    return nil
end

local function findBosses()
    local bosses = {}
    for _, v in ipairs(workspace:GetChildren()) do
        if v:IsA("Model") and v:FindFirstChild("Humanoid") then
            if v.Humanoid.Health > 0 then
                table.insert(bosses, v)
            end
        end
    end
    return bosses
end

-- ========== ПОИСК ПРЕДМЕТОВ (УМНЫЙ) ==========
local function findItems()
    local items = {}
    local playerBackpack = player:FindFirstChild("Backpack")
    local itemCount = 0
    
    -- Считаем предметы в инвентаре
    if playerBackpack then
        for _, v in ipairs(playerBackpack:GetChildren()) do
            if v:IsA("Tool") then
                itemCount = itemCount + 1
            end
        end
    end
    
    -- Если лимит достигнут (20 предметов), не собираем
    if itemCount >= 20 then
        return {}
    end
    
    for _, v in ipairs(workspace:GetChildren()) do
        if v:IsA("Tool") or (v:IsA("Part") and v.Name:find("Item")) then
            table.insert(items, v)
        end
    end
    return items
end

-- ========== АТАКА ==========
local function attackTarget(target)
    if not target or not attackRemote then return end
    local hrp = target:FindFirstChild("HumanoidRootPart")
    if not hrp then return end

    local tween = TweenService:Create(rootPart, TweenInfo.new(0.5), { CFrame = CFrame.new(hrp.Position + Vector3.new(0, 0, 5)) })
    tween:Play()
    task.wait(0.6)

    local success = false
    pcall(function() attackRemote:FireServer() success = true end)
    if not success then pcall(function() attackRemote:FireServer("Attack") success = true end) end
    if not success then pcall(function() attackRemote:FireServer("M1") success = true end) end
    if not success then
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(0.05)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end
    task.wait(0.3)
end

-- ========== АВТО-СБОР ПРЕДМЕТОВ (ЛЕТАЕТ ПО КАРТЕ) ==========
local function collectItemsAuto()
    local items = findItems()
    if #items == 0 then return end
    
    for _, item in ipairs(items) do
        if not item:IsDescendantOf(workspace) then continue end
        
        local distance = (item.Position - rootPart.Position).Magnitude
        if distance < 100 then
            -- Подлетаем к предмету
            local tween = TweenService:Create(rootPart, TweenInfo.new(0.5), { 
                CFrame = CFrame.new(item.Position + Vector3.new(0, 0, 3))
            })
            tween:Play()
            task.wait(0.5)
            
            -- Собираем
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
            task.wait(0.05)
            VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
            task.wait(0.2)
        end
    end
end

-- ========== ОБХОД КАРТЫ ДЛЯ СБОРА ==========
local waypoints = {}
local waypointIndex = 1

local function generateWaypoints()
    waypoints = {}
    for x = -100, 100, 30 do
        for z = -100, 100, 30 do
            table.insert(waypoints, Vector3.new(x, 0, z))
        end
    end
    -- Перемешиваем для случайности
    for i = #waypoints, 2, -1 do
        local j = math.random(i)
        waypoints[i], waypoints[j] = waypoints[j], waypoints[i]
    end
end
generateWaypoints()

local function autoCollectLoop()
    if not Settings.AutoItem.Enabled then return end
    
    -- Проверяем лимит предметов
    local backpack = player:FindFirstChild("Backpack")
    if backpack and #backpack:GetChildren() >= 20 then
        return
    end
    
    -- Сначала собираем предметы рядом
    local items = findItems()
    if #items > 0 then
        collectItemsAuto()
        return
    end
    
    -- Если предметов нет, летим к следующей точке
    if #waypoints > 0 then
        local target = waypoints[waypointIndex]
        if target then
            local tween = TweenService:Create(rootPart, TweenInfo.new(2), { 
                CFrame = CFrame.new(target)
            })
            tween:Play()
            task.wait(2)
            
            waypointIndex = waypointIndex + 1
            if waypointIndex > #waypoints then
                waypointIndex = 1
                generateWaypoints()
            end
        end
    end
end

-- ========== ANTI-AFK ==========
local function antiAFK()
    local vim = VirtualInputManager
    while Settings.AntiAFK.Enabled do
        vim:SendKeyEvent(true, Enum.KeyCode.W, false, game)
        task.wait(0.1)
        vim:SendKeyEvent(false, Enum.KeyCode.W, false, game)
        vim:SendKeyEvent(true, Enum.KeyCode.S, false, game)
        task.wait(0.1)
        vim:SendKeyEvent(false, Enum.KeyCode.S, false, game)
        task.wait(30)
    end
end

-- ========== NO FALL ==========
task.spawn(function()
    while task.wait(0.1) do
        if Settings.NoFall.Enabled then
            local hrp = character:FindFirstChild("HumanoidRootPart")
            if hrp and hrp.Position.Y < -10 then
                hrp.CFrame = CFrame.new(0, 50, 0)
            end
        end
    end
end)

-- ========== SPEED HACK ==========
task.spawn(function()
    while task.wait(0.1) do
        if Settings.SpeedHack.Enabled then
            local hum = character:FindFirstChild("Humanoid")
            if hum then
                hum.WalkSpeed = Settings.SpeedHack.Speed
            end
        end
    end
end)

-- ========== СОЗДАНИЕ КРАСИВОГО GUI ==========
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "YBAHub"
ScreenGui.Parent = player.PlayerGui
ScreenGui.ResetOnSpawn = false

-- Главное окно (ШИРОКОЕ)
local MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 700, 0, 380)
MainFrame.Position = UDim2.new(0.5, -350, 0.5, -190)
MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
MainFrame.BackgroundTransparency = 0.1
MainFrame.BorderSizePixel = 0
MainFrame.ClipsDescendants = true
MainFrame.Parent = ScreenGui

-- Закругление
local Corner = Instance.new("UICorner")
Corner.CornerRadius = UDim.new(0, 12)
Corner.Parent = MainFrame

-- Заголовок (для перетаскивания)
local TitleBar = Instance.new("Frame")
TitleBar.Size = UDim2.new(1, 0, 0, 40)
TitleBar.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
TitleBar.BorderSizePixel = 0
TitleBar.Parent = MainFrame

local TitleCorner = Instance.new("UICorner")
TitleCorner.CornerRadius = UDim.new(0, 12)
TitleCorner.Parent = TitleBar

-- Перетаскивание меню
local dragging = false
local dragInput, dragStart, startPos

TitleBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        dragging = true
        dragStart = input.Position
        startPos = MainFrame.Position
        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

TitleBar.InputChanged:Connect(function(input)
    if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
        local delta = input.Position - dragStart
        MainFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
    end
end)

-- Заголовок
local Title = Instance.new("TextLabel")
Title.Size = UDim2.new(1, -60, 1, 0)
Title.Position = UDim2.new(0, 10, 0, 0)
Title.BackgroundTransparency = 1
Title.Text = "⚡ YBA HUB v5.0"
Title.TextColor3 = Color3.fromRGB(255, 255, 255)
Title.Font = Enum.Font.GothamBold
Title.TextSize = 18
Title.TextXAlignment = Enum.TextXAlignment.Left
Title.Parent = TitleBar

-- Кнопка закрытия
local CloseButton = Instance.new("TextButton")
CloseButton.Size = UDim2.new(0, 30, 0, 30)
CloseButton.Position = UDim2.new(1, -40, 0, 5)
CloseButton.BackgroundColor3 = Color3.fromRGB(255, 50, 50)
CloseButton.BorderSizePixel = 0
CloseButton.Text = "✕"
CloseButton.TextColor3 = Color3.fromRGB(255, 255, 255)
CloseButton.Font = Enum.Font.GothamBold
CloseButton.TextSize = 16
CloseButton.Parent = TitleBar

local CloseCorner = Instance.new("UICorner")
CloseCorner.CornerRadius = UDim.new(0, 6)
CloseCorner.Parent = CloseButton

local function toggleMenu()
    MainFrame.Visible = not MainFrame.Visible
end

CloseButton.MouseButton1Click:Connect(toggleMenu)

-- Кнопка открытия
local OpenButton = Instance.new("TextButton")
OpenButton.Size = UDim2.new(0, 50, 0, 50)
OpenButton.Position = UDim2.new(0, 10, 0, 10)
OpenButton.BackgroundColor3 = Color3.fromRGB(40, 40, 60)
OpenButton.BorderSizePixel = 0
OpenButton.Text = "⚡"
OpenButton.TextColor3 = Color3.fromRGB(255, 255, 255)
OpenButton.Font = Enum.Font.GothamBold
OpenButton.TextSize = 24
OpenButton.Visible = false
OpenButton.Parent = ScreenGui

local OpenCorner = Instance.new("UICorner")
OpenCorner.CornerRadius = UDim.new(0, 12)
OpenCorner.Parent = OpenButton

OpenButton.MouseButton1Click:Connect(function()
    OpenButton.Visible = false
    MainFrame.Visible = true
end)

-- Следим за видимостью
MainFrame:GetPropertyChangedSignal("Visible"):Connect(function()
    if not MainFrame.Visible then
        OpenButton.Visible = true
    end
end)

-- ========== СОЗДАНИЕ КНОПОК (2 КОЛОНКИ) ==========
local function createToggleButton(parent, text, row, col, setting)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.42, 0, 0, 35)
    button.Position = UDim2.new(0.05 + col * 0.48, 0, 0.12 + row * 0.09, 0)
    button.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
    button.BorderSizePixel = 0
    button.Text = "⏹ " .. text
    button.TextColor3 = Color3.fromRGB(200, 200, 200)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 13
    button.Parent = parent
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = button
    
    button.MouseButton1Click:Connect(function()
        setting.Enabled = not setting.Enabled
        if setting.Enabled then
            button.BackgroundColor3 = Color3.fromRGB(0, 200, 80)
            button.Text = "▶ " .. text
            button.TextColor3 = Color3.fromRGB(255, 255, 255)
        else
            button.BackgroundColor3 = Color3.fromRGB(60, 60, 80)
            button.Text = "⏹ " .. text
            button.TextColor3 = Color3.fromRGB(200, 200, 200)
        end
    end)
    return button
end

local function createButton(parent, text, row, col, color, callback)
    local button = Instance.new("TextButton")
    button.Size = UDim2.new(0.42, 0, 0, 35)
    button.Position = UDim2.new(0.05 + col * 0.48, 0, 0.12 + row * 0.09, 0)
    button.BackgroundColor3 = color
    button.BorderSizePixel = 0
    button.Text = text
    button.TextColor3 = Color3.fromRGB(255, 255, 255)
    button.Font = Enum.Font.GothamSemibold
    button.TextSize = 13
    button.Parent = parent
    
    local btnCorner = Instance.new("UICorner")
    btnCorner.CornerRadius = UDim.new(0, 6)
    btnCorner.Parent = button
    
    button.MouseButton1Click:Connect(callback)
    return button
end

-- КОЛОНКА 1 (row 0-4)
createToggleButton(MainFrame, "AUTO TWOH", 0, 0, Settings.AutoTWOH)
createToggleButton(MainFrame, "AUTO MIH", 1, 0, Settings.AutoMiH)
createToggleButton(MainFrame, "AUTO DIO BONE", 2, 0, Settings.AutoDioBone)
createToggleButton(MainFrame, "AUTO FARM", 3, 0, Settings.AutoFarm)
createToggleButton(MainFrame, "AUTO COLLECT", 4, 0, Settings.AutoCollect)
createToggleButton(MainFrame, "AUTO ITEM", 5, 0, Settings.AutoItem)

-- КОЛОНКА 2 (row 0-4)
createToggleButton(MainFrame, "ESP", 0, 1, Settings.ESP)
createToggleButton(MainFrame, "ANTI-AFK", 1, 1, Settings.AntiAFK)
createToggleButton(MainFrame, "NO FALL", 2, 1, Settings.NoFall)
createToggleButton(MainFrame, "SPEED HACK", 3, 1, Settings.SpeedHack)
createButton(MainFrame, "📍 TELEPORT DIO", 4, 1, Color3.fromRGB(0, 100, 200), function()
    local dio = findDIO()
    if dio and dio:FindFirstChild("HumanoidRootPart") then
        rootPart.CFrame = CFrame.new(dio.HumanoidRootPart.Position + Vector3.new(0, 0, 10))
    end
end)

-- Статус (внизу)
local StatusLabel = Instance.new("TextLabel")
StatusLabel.Size = UDim2.new(1, 0, 0, 30)
StatusLabel.Position = UDim2.new(0, 0, 0.92, 0)
StatusLabel.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
StatusLabel.BackgroundTransparency = 0.6
StatusLabel.Text = "Status: Ready"
StatusLabel.TextColor3 = Color3.fromRGB(150, 200, 255)
StatusLabel.Font = Enum.Font.Gotham
StatusLabel.TextSize = 12
StatusLabel.Parent = MainFrame

-- ========== ОСНОВНЫЕ ЦИКЛЫ ==========

-- ESP
task.spawn(function()
    while task.wait(0.1) do
        if Settings.ESP.Enabled then
            for _, v in ipairs(workspace:GetChildren()) do
                if v:IsA("Model") and v:FindFirstChild("Humanoid") and v.Humanoid.Health > 0 then
                    local highlight = v:FindFirstChild("ESP_Highlight")
                    if not highlight then
                        highlight = Instance.new("Highlight")
                        highlight.Name = "ESP_Highlight"
                        highlight.Parent = v
                        highlight.FillColor = Color3.fromRGB(255, 0, 0)
                        highlight.FillTransparency = 0.4
                        highlight.OutlineColor = Color3.fromRGB(255, 200, 0)
                        highlight.OutlineTransparency = 0.3
                    end
                end
            end
        else
            for _, v in ipairs(workspace:GetChildren()) do
                local highlight = v:FindFirstChild("ESP_Highlight")
                if highlight then highlight:Destroy() end
            end
        end
    end
end)

-- AUTO TWOH
task.spawn(function()
    while task.wait(1) do
        if Settings.AutoTWOH.Enabled then
            StatusLabel.Text = "🔍 Searching DIO..."
            local dio = findDIO()
            if dio then
                StatusLabel.Text = "⚔️ Attacking DIO..."
                attackTarget(dio)
                if Settings.AutoCollect.Enabled then collectItemsAuto() end
            else
                StatusLabel.Text = "❌ DIO not found"
                rootPart.CFrame = CFrame.new(math.random(-30, 30), 0, math.random(-30, 30))
            end
        end
    end
end)

-- AUTO MIH
task.spawn(function()
    while task.wait(1) do
        if Settings.AutoMiH.Enabled then
            StatusLabel.Text = "🔍 Farming MiH..."
            local dio = findDIO()
            if dio then
                StatusLabel.Text = "⚔️ Attacking DIO for MiH..."
                attackTarget(dio)
                collectItemsAuto()
            end
        end
    end
end)

-- AUTO DIO BONE
task.spawn(function()
    while task.wait(1) do
        if Settings.AutoDioBone.Enabled then
            StatusLabel.Text = "🦴 Farming DIO's Bone..."
            local dio = findDIO()
            if dio then
                attackTarget(dio)
                collectItemsAuto()
            end
        end
    end
end)

-- AUTO FARM
task.spawn(function()
    while task.wait(1) do
        if Settings.AutoFarm.Enabled then
            StatusLabel.Text = "🌾 Auto Farming..."
            local bosses = findBosses()
            for _, boss in ipairs(bosses) do
                attackTarget(boss)
                task.wait(0.5)
            end
            collectItemsAuto()
        end
    end
end)

-- AUTO ITEM (ЛЕТАЕТ ПО КАРТЕ)
task.spawn(function()
    while task.wait(1) do
        if Settings.AutoItem.Enabled then
            StatusLabel.Text = "📦 Collecting items..."
            autoCollectLoop()
        end
    end
end)

-- AUTO COLLECT (обычный сбор рядом)
task.spawn(function()
    while task.wait(2) do
        if Settings.AutoCollect.Enabled and not Settings.AutoItem.Enabled then
            collectItemsAuto()
        end
    end
end)

-- ANTI-AFK
task.spawn(antiAFK)

print("✅ YBA HUB v5.0 LOADED!")
print("📌 Press ✕ to hide/show menu")
print("📌 Drag the title bar to move menu")
