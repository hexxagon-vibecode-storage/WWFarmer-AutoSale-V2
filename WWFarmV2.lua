
--========================================================
-- HEXUS V6.0
-- CHRISTMAS FARM + MOBILE GAME OPTIMIZER
-- ONE LOCAL SCRIPT
--========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--========================================================
-- CONFIG
--========================================================

local CONFIG = {
    TP_HEIGHT = 3,

    SCAN_INTERVAL = 1,
    PROMPT_RETRIES = 2,
    PROMPT_RETRY_DELAY = 0.2,

    PLANT_DELAY = 0.15,
    CANDY_DELAY = 0.25,
    CANDY_PROMPT_DELAY = 0.2,
    CANDY_AFTER_DELAY = 0.25,
    CANDY_SPAWN_DELAY = 5,

    SUBMIT_ATTEMPTS = 10,
    SUBMIT_DELAY = 0.3,

    AUTO_GIFT_INTERVAL = 180,

    -- OPTIMIZER
    LIVE_OPTIMIZATION = true,
    DISABLE_BFX = true,
    DISABLE_SHADOWS = true,
    DISABLE_TERRAIN_DECORATION = true,
    OPTIMIZE_MESHES = true,
    EXTREME = true,

    OPTIMIZER_BATCH_SIZE = 200
}

--========================================================
-- FARM STATE
--========================================================

local AUTO_FARM_ENABLED = false
local AUTO_SELL_ENABLED = false
local AUTO_GIFT_ENABLED = false
local CANDY_ENABLED = true

local FARM_MODE = "BOTH"

local FORCE_STOP = false
local isSubmitting = false
local isWorking = false

local currentTask = "IDLE"
local totalInteractions = 0
local candySeenAt = nil

--========================================================
-- OPTIMIZER STATE
--========================================================

local optimizerEnabled = false
local saved = {}
local optimizerConnections = {}
local optimizerScanning = false

local stats = {
    effects = 0,
    shadows = 0,
    meshes = 0,
    terrain = 0
}

--========================================================
-- FARM PATHS
--========================================================

local Farm = Workspace:FindFirstChild("Farm")
local Farm2 = Farm and Farm:FindFirstChild("Farm")
local Important = Farm2 and Farm2:FindFirstChild("Important")
local PlantsPhysical = Important and Important:FindFirstChild("Plants_Physical")

local EventRotationUtils

local moduleSuccess, moduleResult = pcall(function()
    return require(
        ReplicatedStorage.Modules.EventRotation.EventRotationUtils
    )
end)

if moduleSuccess then
    EventRotationUtils = moduleResult
else
    warn("[HEXUS] EventRotationUtils error:", moduleResult)
end

local function getEventRemote(eventName, remoteName)
    if not EventRotationUtils then return nil end

    local success, result = pcall(function()
        return EventRotationUtils:GetRemote(eventName, remoteName)
    end)

    if success then
        return result
    end

    warn("[HEXUS] Remote error:", remoteName, result)
    return nil
end

local SubmitAllRemote = getEventRemote(
    "Christmas2026Event",
    "ChristmasTree_SubmitAll"
)

local GiftSubmitAllRemote = getEventRemote(
    "Christmas2026Event",
    "ChristmasGiftV2_SubmitAll"
)

local GameEvents = ReplicatedStorage:FindFirstChild("GameEvents")
local Events = GameEvents and GameEvents:FindFirstChild("Events")

local Christmas2026Event =
    Events and Events:FindFirstChild("Christmas2026Event")

local ChristmasSellInventoryRE =
    Christmas2026Event and Christmas2026Event:FindFirstChild(
        "ChristmasSellInventoryRE"
    )

local LumberjackLarry =
    Workspace:FindFirstChild("Interaction")
    and Workspace.Interaction:FindFirstChild("Christmas2026TreePlatform")
    and Workspace.Interaction.Christmas2026TreePlatform:FindFirstChild(
        "LumberjackLarry"
    )

local Notification = GameEvents and GameEvents:FindFirstChild("Notification")

--========================================================
-- GUI REFERENCES
--========================================================

local guiStatus
local guiTask
local guiCounter

local farmPage
local optimizerPage

local autoFarmBtn
local autoSellBtn
local autoGiftBtn
local candyBtn
local forceBtn

local modeButtons = {}

local optimizerStatus
local optimizerStats
local optimizeButton
local restoreButton
local liveButton

--========================================================
-- GUI HELPERS
--========================================================

local function addCorner(object, radius)
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, radius)
    corner.Parent = object
end

local function createLabel(parent, text, position, size, color, fontSize)
    local label = Instance.new("TextLabel")

    label.Size = size
    label.Position = position
    label.BackgroundTransparency = 1

    label.Text = text
    label.TextColor3 = color or Color3.fromRGB(220, 220, 230)

    label.Font = Enum.Font.GothamMedium
    label.TextSize = fontSize or 11
    label.TextXAlignment = Enum.TextXAlignment.Left

    label.Parent = parent

    return label
end

local function createButton(parent, text, position, size, color)
    local button = Instance.new("TextButton")

    button.Size = size
    button.Position = position

    button.BackgroundColor3 = color
    button.BorderSizePixel = 0

    button.Text = text
    button.TextColor3 = Color3.new(1, 1, 1)

    button.Font = Enum.Font.GothamBold
    button.TextSize = 11

    button.AutoButtonColor = true
    button.Parent = parent

    addCorner(button, 7)

    return button
end

--========================================================
-- MAIN GUI
--========================================================

local oldGui = PlayerGui:FindFirstChild("HEXUS_V6")

if oldGui then
    oldGui:Destroy()
end

local Gui = Instance.new("ScreenGui")

Gui.Name = "HEXUS_V6"
Gui.ResetOnSpawn = false
Gui.DisplayOrder = 999
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Main = Instance.new("Frame")

Main.Size = UDim2.fromOffset(350, 455)
Main.Position = UDim2.new(0.5, -175, 0.5, -227)

Main.BackgroundColor3 = Color3.fromRGB(19, 17, 29)
Main.BorderSizePixel = 0
Main.Parent = Gui

addCorner(Main, 12)

local Outline = Instance.new("UIStroke")
Outline.Color = Color3.fromRGB(126, 78, 190)
Outline.Thickness = 1.5
Outline.Parent = Main

--========================================================
-- HEADER
--========================================================

local Header = Instance.new("Frame")

Header.Size = UDim2.new(1, 0, 0, 43)
Header.BackgroundColor3 = Color3.fromRGB(34, 26, 49)
Header.BorderSizePixel = 0
Header.Parent = Main

addCorner(Header, 12)

local Title = createLabel(
    Header,
    "HEXUS  /  V6.0",
    UDim2.fromOffset(14, 0),
    UDim2.new(1, -60, 1, 0),
    Color3.fromRGB(220, 195, 255),
    14
)

Title.Font = Enum.Font.GothamBold

local CloseButton = createButton(
    Header,
    "X",
    UDim2.new(1, -38, 0, 8),
    UDim2.fromOffset(28, 27),
    Color3.fromRGB(115, 48, 65)
)

--========================================================
-- TABS
--========================================================

local TabFarm = createButton(
    Main,
    "CHRISTMAS FARM",
    UDim2.fromOffset(12, 51),
    UDim2.new(0.5, -18, 0, 32),
    Color3.fromRGB(105, 65, 145)
)

local TabOptimizer = createButton(
    Main,
    "MOBILE OPTIMIZER",
    UDim2.new(0.5, 6, 0, 51),
    UDim2.new(0.5, -18, 0, 32),
    Color3.fromRGB(48, 43, 62)
)

farmPage = Instance.new("Frame")
farmPage.Size = UDim2.new(1, -24, 1, -100)
farmPage.Position = UDim2.fromOffset(12, 91)
farmPage.BackgroundTransparency = 1
farmPage.Parent = Main

optimizerPage = Instance.new("Frame")
optimizerPage.Size = farmPage.Size
optimizerPage.Position = farmPage.Position
optimizerPage.BackgroundTransparency = 1
optimizerPage.Visible = false
optimizerPage.Parent = Main

local function switchTab(tab)
    local farmSelected = tab == "FARM"

    farmPage.Visible = farmSelected
    optimizerPage.Visible = not farmSelected

    TabFarm.BackgroundColor3 = farmSelected
        and Color3.fromRGB(105, 65, 145)
        or Color3.fromRGB(48, 43, 62)

    TabOptimizer.BackgroundColor3 = not farmSelected
        and Color3.fromRGB(105, 65, 145)
        or Color3.fromRGB(48, 43, 62)
end

TabFarm.Activated:Connect(function()
    switchTab("FARM")
end)

TabOptimizer.Activated:Connect(function()
    switchTab("OPTIMIZER")
end)

--========================================================
-- FARM GUI
--========================================================

local farmPanel = Instance.new("Frame")

farmPanel.Size = UDim2.new(1, 0, 0, 70)
farmPanel.Position = UDim2.fromOffset(0, 0)

farmPanel.BackgroundColor3 = Color3.fromRGB(29, 26, 41)
farmPanel.BorderSizePixel = 0
farmPanel.Parent = farmPage

addCorner(farmPanel, 8)

guiStatus = createLabel(
    farmPanel,
    "STATUS: IDLE",
    UDim2.fromOffset(12, 7),
    UDim2.new(1, -24, 0, 17),
    Color3.fromRGB(190, 190, 205),
    11
)

guiTask = createLabel(
    farmPanel,
    "TASK: IDLE",
    UDim2.fromOffset(12, 27),
    UDim2.new(1, -24, 0, 17),
    Color3.fromRGB(210, 180, 255),
    11
)

guiCounter = createLabel(
    farmPanel,
    "INTERACTIONS: 0",
    UDim2.fromOffset(12, 47),
    UDim2.new(1, -24, 0, 17),
    Color3.fromRGB(140, 140, 160),
    10
)

autoFarmBtn = createButton(
    farmPage,
    "AUTO FARM: OFF",
    UDim2.fromOffset(0, 78),
    UDim2.new(1, 0, 0, 34),
    Color3.fromRGB(145, 55, 70)
)

createLabel(
    farmPage,
    "FARM MODE",
    UDim2.fromOffset(2, 119),
    UDim2.new(1, -4, 0, 20),
    Color3.fromRGB(190, 170, 220),
    11
)

local modeNames = {
    "WONDER WATER",
    "CANDY CANE",
    "BOTH"
}

local modeColors = {
    Color3.fromRGB(55, 100, 145),
    Color3.fromRGB(145, 105, 45),
    Color3.fromRGB(105, 65, 145)
}

for index, modeName in ipairs(modeNames) do
    local x = (index - 1) * 114

    local button = createButton(
        farmPage,
        modeName,
        UDim2.fromOffset(x, 142),
        UDim2.fromOffset(108, 34),
        Color3.fromRGB(48, 43, 62)
    )

    modeButtons[modeName] = button

    button.Activated:Connect(function()
        FARM_MODE = modeName

        for name, modeButton in pairs(modeButtons) do
            modeButton.BackgroundColor3 =
                name == FARM_MODE
                and modeColors[table.find(modeNames, name)]
                or Color3.fromRGB(48, 43, 62)
        end

        if guiTask then
            guiTask.Text = "TASK: MODE - " .. FARM_MODE
        end
    end)
end

candyBtn = createButton(
    farmPage,
    "CANDY CANE: ON",
    UDim2.fromOffset(0, 184),
    UDim2.new(1, 0, 0, 32),
    Color3.fromRGB(45, 115, 75)
)

autoSellBtn = createButton(
    farmPage,
    "AUTO SELL: OFF",
    UDim2.fromOffset(0, 222),
    UDim2.new(1, 0, 0, 32),
    Color3.fromRGB(145, 55, 70)
)

autoGiftBtn = createButton(
    farmPage,
    "AUTO GIFT: OFF",
    UDim2.fromOffset(0, 260),
    UDim2.new(1, 0, 0, 32),
    Color3.fromRGB(145, 55, 70)
)

forceBtn = createButton(
    farmPage,
    "FORCE STOP",
    UDim2.fromOffset(0, 298),
    UDim2.new(1, 0, 0, 35),
    Color3.fromRGB(75, 58, 110)
)

--========================================================
-- FARM GUI UPDATE
--========================================================

local function setStatus(status, taskName)
    currentTask = taskName or currentTask

    if guiStatus then
        guiStatus.Text = "STATUS: " .. status
    end

    if guiTask then
        guiTask.Text = "TASK: " .. currentTask
    end
end

local function updateCounter()
    if guiCounter then
        guiCounter.Text = "INTERACTIONS: " .. totalInteractions
    end
end

local function updateFarmButtons()
    autoFarmBtn.Text = AUTO_FARM_ENABLED
        and "AUTO FARM: ON"
        or "AUTO FARM: OFF"

    autoFarmBtn.BackgroundColor3 = AUTO_FARM_ENABLED
        and Color3.fromRGB(45, 135, 85)
        or Color3.fromRGB(145, 55, 70)

    autoSellBtn.Text = AUTO_SELL_ENABLED
        and "AUTO SELL: ON"
        or "AUTO SELL: OFF"

    autoSellBtn.BackgroundColor3 = AUTO_SELL_ENABLED
        and Color3.fromRGB(45, 135, 85)
        or Color3.fromRGB(145, 55, 70)

    autoGiftBtn.Text = AUTO_GIFT_ENABLED
        and "AUTO GIFT: ON"
        or "AUTO GIFT: OFF"

    autoGiftBtn.BackgroundColor3 = AUTO_GIFT_ENABLED
        and Color3.fromRGB(45, 135, 85)
        or Color3.fromRGB(145, 55, 70)

    candyBtn.Text = CANDY_ENABLED
        and "CANDY CANE: ON"
        or "CANDY CANE: OFF"

    candyBtn.BackgroundColor3 = CANDY_ENABLED
        and Color3.fromRGB(45, 115, 75)
        or Color3.fromRGB(100, 65, 65)
end

--========================================================
-- CHARACTER / TELEPORT
--========================================================

local function getCharacter()
    local char = Player.Character

    if not char then return nil end

    local root = char:FindFirstChild("HumanoidRootPart")

    if not root then return nil end

    return char, root
end

local function teleportTo(pos)
    if FORCE_STOP then return false end

    local char, root = getCharacter()

    if not char then return false end

    root.AssemblyLinearVelocity = Vector3.zero
    root.AssemblyAngularVelocity = Vector3.zero

    char:PivotTo(
        CFrame.new(pos + Vector3.new(0, CONFIG.TP_HEIGHT, 0))
    )

    for _ = 1, 3 do
        RunService.Heartbeat:Wait()

        if FORCE_STOP then
            return false
        end

        if root.Parent then
            root.AssemblyLinearVelocity = Vector3.zero
        else
            return false
        end
    end

    return true
end

--========================================================
-- PROMPT
--========================================================

local function getPromptPosition(prompt)
    if not prompt or not prompt.Parent then
        return nil
    end

    local parent = prompt.Parent

    if parent:IsA("BasePart") then
        return parent.Position

    elseif parent:IsA("Attachment") then
        return parent.WorldPosition

    elseif parent:IsA("Model") then
        return parent:GetPivot().Position
    end

    return nil
end

local function firePrompt(prompt)
    if FORCE_STOP then return false end

    if not prompt or not prompt.Parent or not prompt.Enabled then
        return false
    end

    for attempt = 1, CONFIG.PROMPT_RETRIES do
        if FORCE_STOP then return false end

        if not prompt.Parent or not prompt.Enabled then
            return false
        end

        local success = pcall(function()
            prompt:InputHoldBegin()

            local duration = math.max(prompt.HoldDuration, 0.05)
            local elapsed = 0

            while elapsed < duration do
                if FORCE_STOP then
                    prompt:InputHoldEnd()
                    return
                end

                local step = math.min(0.05, duration - elapsed)

                task.wait(step)
                elapsed += step
            end

            prompt:InputHoldEnd()
        end)

        if success then
            totalInteractions += 1
            updateCounter()
            return true
        end

        task.wait(CONFIG.PROMPT_RETRY_DELAY)
    end

    return false
end

--========================================================
-- CANDY CANE
--========================================================

local function getCandyCane()
    local folder = Workspace:FindFirstChild("CandyCaneChaseVisuals")

    if not folder then return nil end

    local children = folder:GetChildren()

    if #children < 12 then return nil end

    local candy = children[12]

    if not candy then return nil end

    local hasPrimary = false

    if candy:IsA("Model") then
        hasPrimary = candy.PrimaryPart ~= nil

    elseif candy:IsA("BasePart") then
        hasPrimary = true

    elseif candy:IsA("Folder") then
        hasPrimary = candy:FindFirstChild("Primary") ~= nil
    end

    if not hasPrimary then
        return nil
    end

    return candy
end

local function getObjectPosition(object)
    if not object then return nil end

    if object:IsA("BasePart") then
        return object.Position

    elseif object:IsA("Model") then
        return object:GetPivot().Position

    elseif object:IsA("Attachment") then
        return object.WorldPosition
    end

    return nil
end

local function collectCandyCane()
    if FORCE_STOP or not CANDY_ENABLED then
        candySeenAt = nil
        return false
    end

    local candy = getCandyCane()

    if not candy then
        candySeenAt = nil
        return false
    end

    if not candySeenAt then
        candySeenAt = os.clock()

        print("[HEXUS] Candy Cane detected.")

        return false
    end

    if os.clock() - candySeenAt < CONFIG.CANDY_SPAWN_DELAY then
        return false
    end

    local pos = getObjectPosition(candy)

    if not pos then return false end

    setStatus("COLLECTING", "CANDY CANE")

    if not teleportTo(pos) then
        return false
    end

    task.wait(CONFIG.CANDY_DELAY)

    if FORCE_STOP then return false end

    local prompt = candy:FindFirstChildWhichIsA(
        "ProximityPrompt",
        true
    )

    if not prompt then
        candySeenAt = nil
        return false
    end

    task.wait(CONFIG.CANDY_PROMPT_DELAY)

    if FORCE_STOP then return false end

    local success = firePrompt(prompt)

    task.wait(CONFIG.CANDY_AFTER_DELAY)

    candySeenAt = nil

    return success
end

--========================================================
-- WONDER WATER
--========================================================

local function getPlantPrompts()
    local prompts = {}

    if not PlantsPhysical or not PlantsPhysical.Parent then
        return prompts
    end

    for _, object in ipairs(PlantsPhysical:GetDescendants()) do
        if object:IsA("ProximityPrompt") and object.Enabled then
            table.insert(prompts, object)
        end
    end

    return prompts
end

local function farmWonderWater()
    if FORCE_STOP then return end

    local prompts = getPlantPrompts()

    setStatus("FARMING", "WONDER WATER")

    for _, prompt in ipairs(prompts) do
        if FORCE_STOP then return end

        if prompt.Parent and prompt.Enabled then
            local pos = getPromptPosition(prompt)

            if pos and teleportTo(pos) then
                task.wait(0.1)

                if FORCE_STOP then return end

                firePrompt(prompt)

                task.wait(CONFIG.PLANT_DELAY)
            end
        end
    end
end

--========================================================
-- SUBMIT / SELL / GIFT
--========================================================

local function submitAll()
    if isSubmitting or FORCE_STOP then
        return false
    end

    if not SubmitAllRemote then
        warn("[HEXUS] Submit remote not found.")
        return false
    end

    isSubmitting = true

    setStatus("SUBMITTING", "SUBMIT")

    local ok, err = pcall(function()
        if LumberjackLarry then
            local pos

            if LumberjackLarry:IsA("Model") then
                pos = LumberjackLarry:GetPivot().Position

            elseif LumberjackLarry:IsA("BasePart") then
                pos = LumberjackLarry.Position
            end

            if pos then
                teleportTo(pos)
                task.wait(0.3)
            end
        end

        if FORCE_STOP then return end

        if SubmitAllRemote:IsA("RemoteEvent") then
            for i = 1, CONFIG.SUBMIT_ATTEMPTS do
                if FORCE_STOP then break end

                SubmitAllRemote:FireServer()

                task.wait(CONFIG.SUBMIT_DELAY)
            end

        elseif SubmitAllRemote:IsA("RemoteFunction") then
            SubmitAllRemote:InvokeServer()
        end
    end)

    isSubmitting = false

    if not ok then
        warn("[HEXUS] Submit error:", err)
        setStatus("ERROR", "SUBMIT")
        return false
    end

    setStatus("SUBMIT DONE", "IDLE")

    return true
end

local function sellAllChristmasPlants()
    if FORCE_STOP then return false end

    if not ChristmasSellInventoryRE then
        warn("[HEXUS] Sell remote not found.")
        return false
    end

    setStatus("SELLING", "SELL ALL")

    local ok, err = pcall(function()
        if ChristmasSellInventoryRE:IsA("RemoteEvent") then
            ChristmasSellInventoryRE:FireServer()

        elseif ChristmasSellInventoryRE:IsA("RemoteFunction") then
            ChristmasSellInventoryRE:InvokeServer()
        end
    end)

    if not ok then
        warn("[HEXUS] Sell error:", err)
        return false
    end

    totalInteractions += 1
    updateCounter()

    return true
end

local function submitGiftAll()
    if FORCE_STOP or not GiftSubmitAllRemote then
        return false
    end

    setStatus("SUBMITTING", "GIFT")

    local ok, err = pcall(function()
        if GiftSubmitAllRemote:IsA("RemoteEvent") then
            GiftSubmitAllRemote:FireServer()

        elseif GiftSubmitAllRemote:IsA("RemoteFunction") then
            GiftSubmitAllRemote:InvokeServer()
        end
    end)

    if not ok then
        warn("[HEXUS] Gift error:", err)
        return false
    end

    totalInteractions += 1
    updateCounter()

    return true
end

--========================================================
-- NOTIFICATIONS
--========================================================

if Notification then
    Notification.OnClientEvent:Connect(function(message)
        local msg = string.lower(tostring(message))

        if string.find(msg, "max backpack")
        or string.find(msg, "backpack space")
        or string.find(msg, "go sell") then

            if not isSubmitting and not FORCE_STOP then
                task.spawn(submitAll)
            end
        end
    end)
end

--========================================================
-- FARM BUTTON EVENTS
--========================================================

autoFarmBtn.Activated:Connect(function()
    AUTO_FARM_ENABLED = not AUTO_FARM_ENABLED

    if AUTO_FARM_ENABLED then
        FORCE_STOP = false
    end

    updateFarmButtons()
end)

candyBtn.Activated:Connect(function()
    CANDY_ENABLED = not CANDY_ENABLED

    if not CANDY_ENABLED then
        candySeenAt = nil
    end

    updateFarmButtons()
end)

autoSellBtn.Activated:Connect(function()
    AUTO_SELL_ENABLED = not AUTO_SELL_ENABLED

    if AUTO_SELL_ENABLED then
        FORCE_STOP = false
    end

    updateFarmButtons()
end)

autoGiftBtn.Activated:Connect(function()
    AUTO_GIFT_ENABLED = not AUTO_GIFT_ENABLED

    if AUTO_GIFT_ENABLED then
        FORCE_STOP = false
    end

    updateFarmButtons()
end)

forceBtn.Activated:Connect(function()
    FORCE_STOP = true

    AUTO_FARM_ENABLED = false
    AUTO_SELL_ENABLED = false
    AUTO_GIFT_ENABLED = false

    candySeenAt = nil

    updateFarmButtons()

    setStatus("FORCE STOPPED", "IDLE")

    print("[HEXUS] Force Stop activated.")
end)

--========================================================
-- MAIN FARM LOOP
--========================================================

task.spawn(function()
    while Gui.Parent do
        task.wait(CONFIG.SCAN_INTERVAL)

        if FORCE_STOP or isSubmitting or isWorking then
            continue
        end

        if AUTO_SELL_ENABLED then
            isWorking = true

            local ok, err = pcall(sellAllChristmasPlants)

            if not ok then
                warn("[HEXUS] Auto Sell error:", err)
            end

            isWorking = false

        elseif AUTO_FARM_ENABLED then
            isWorking = true

            local ok, err = pcall(function()
                if FARM_MODE == "WONDER WATER" then
                    farmWonderWater()

                elseif FARM_MODE == "CANDY CANE" then
                    if CANDY_ENABLED then
                        collectCandyCane()
                    end

                elseif FARM_MODE == "BOTH" then
                    local collected = false

                    if CANDY_ENABLED then
                        collected = collectCandyCane()
                    end

                    if not collected and not FORCE_STOP then
                        farmWonderWater()
                    end
                end
            end)

            if not ok then
                warn("[HEXUS] Farm error:", err)
                setStatus("ERROR", "FARM")
            end

            isWorking = false
        end
    end
end)

--========================================================
-- AUTO GIFT LOOP
--========================================================

task.spawn(function()
    while Gui.Parent do
        task.wait(CONFIG.AUTO_GIFT_INTERVAL)

        if AUTO_GIFT_ENABLED and not FORCE_STOP then
            submitGiftAll()
        end
    end
end)

--========================================================
-- OPTIMIZER GUI
--========================================================

optimizerStatus = createLabel(
    optimizerPage,
    "STATUS: STANDBY",
    UDim2.fromOffset(2, 5),
    UDim2.new(1, -4, 0, 22),
    Color3.fromRGB(150, 165, 185),
    11
)

local profileLabel = createLabel(
    optimizerPage,
    "PROFILE: EXTREME",
    UDim2.fromOffset(2, 30),
    UDim2.new(1, -4, 0, 20),
    Color3.fromRGB(190, 135, 255),
    11
)

optimizeButton = createButton(
    optimizerPage,
    "OPTIMIZE GAME",
    UDim2.fromOffset(0, 60),
    UDim2.new(1, 0, 0, 36),
    Color3.fromRGB(47, 105, 76)
)

restoreButton = createButton(
    optimizerPage,
    "RESTORE SETTINGS",
    UDim2.fromOffset(0, 104),
    UDim2.new(1, 0, 0, 36),
    Color3.fromRGB(65, 75, 100)
)

liveButton = createButton(
    optimizerPage,
    "LIVE OPTIMIZATION: ON",
    UDim2.fromOffset(0, 148),
    UDim2.new(1, 0, 0, 36),
    Color3.fromRGB(48, 65, 100)
)

createLabel(
    optimizerPage,
    "OPTIMIZATION REPORT",
    UDim2.fromOffset(2, 199),
    UDim2.new(1, -4, 0, 20),
    Color3.fromRGB(170, 185, 210),
    11
)

optimizerStats = createLabel(
    optimizerPage,
    "Effects: 0  |  Shadows: 0\nMeshes: 0  |  Terrain: 0\nSaved objects: 0",
    UDim2.fromOffset(2, 224),
    UDim2.new(1, -4, 0, 65),
    Color3.fromRGB(130, 195, 160),
    11
)

--========================================================
-- OPTIMIZER PROTECTION
--========================================================

local function isProtected(object)
    local current = object

    while current and current ~= Workspace and current ~= Lighting do
        if current == Player.Character then
            return true
        end

        if current == PlayerGui then
            return true
        end

        local backpack = Player:FindFirstChildOfClass("Backpack")

        if backpack and current == backpack then
            return true
        end

        if current == Workspace.CurrentCamera then
            return true
        end

        if current:IsA("Tool") then
            return true
        end

        current = current.Parent
    end

    return false
end

--========================================================
-- SAVE + SET PROPERTY
--========================================================

local function setOptimized(object, property, value)
    if not object or isProtected(object) then
        return false
    end

    local success, oldValue = pcall(function()
        return object[property]
    end)

    if not success then
        return false
    end

    saved[object] = saved[object] or {}

    if saved[object][property] == nil then
        saved[object][property] = oldValue
    end

    if oldValue == value then
        return false
    end

    local changed = pcall(function()
        object[property] = value
    end)

    return changed
end

--========================================================
-- OPTIMIZER STATS
--========================================================

local function getSavedCount()
    local count = 0

    for _ in pairs(saved) do
        count += 1
    end

    return count
end

local function updateOptimizerStats()
    if not optimizerStats then return end

    optimizerStats.Text = string.format(
        "Effects: %d  |  Shadows: %d\nMeshes: %d  |  Terrain: %d\nSaved objects: %d",
        stats.effects,
        stats.shadows,
        stats.meshes,
        stats.terrain,
        getSavedCount()
    )
end

--========================================================
-- EFFECT OPTIMIZATION
--========================================================

local function optimizeObject(object)
    if not optimizerEnabled or isProtected(object) then
        return
    end

    if not CONFIG.DISABLE_BFX then
        return
    end

    if object:IsA("ParticleEmitter")
    or object:IsA("Beam")
    or object:IsA("Trail")
    or object:IsA("Fire")
    or object:IsA("Smoke")
    or object:IsA("Sparkles")
    or object:IsA("PointLight")
    or object:IsA("SpotLight")
    or object:IsA("SurfaceLight")
    or object:IsA("Highlight")
    or object:IsA("PostEffect")
    or object:IsA("Clouds") then

        if setOptimized(object, "Enabled", false) then
            stats.effects += 1
        end
    end
end

--========================================================
-- MAP OPTIMIZATION
--========================================================

local function optimizeMapObject(object)
    if not optimizerEnabled or isProtected(object) then
        return
    end

    if object:IsA("BasePart") and CONFIG.DISABLE_SHADOWS then
        if setOptimized(object, "CastShadow", false) then
            stats.shadows += 1
        end
    end

    if object:IsA("MeshPart") and CONFIG.OPTIMIZE_MESHES then
        if setOptimized(
            object,
            "RenderFidelity",
            Enum.RenderFidelity.Performance
        ) then
            stats.meshes += 1
        end
    end
end

--========================================================
-- TERRAIN OPTIMIZATION
--========================================================

local function optimizeTerrain()
    local terrain = Workspace:FindFirstChildOfClass("Terrain")

    if not terrain then return end

    if CONFIG.DISABLE_TERRAIN_DECORATION then
        if setOptimized(terrain, "Decoration", false) then
            stats.terrain += 1
        end
    end

    if CONFIG.EXTREME then
        setOptimized(terrain, "WaterWaveSize", 0)
        setOptimized(terrain, "WaterWaveSpeed", 0)
    end
end

--========================================================
-- LIGHTING OPTIMIZATION
--========================================================

local function optimizeLighting()
    if CONFIG.DISABLE_SHADOWS then
        setOptimized(Lighting, "GlobalShadows", false)
    end

    for _, object in ipairs(Lighting:GetDescendants()) do
        optimizeObject(object)
    end
end

--========================================================
-- LIVE OPTIMIZATION
--========================================================

local function disconnectLive()
    for _, connection in ipairs(optimizerConnections) do
        connection:Disconnect()
    end

    table.clear(optimizerConnections)
end

local function connectLive()
    disconnectLive()

    if not CONFIG.LIVE_OPTIMIZATION then
        return
    end

    table.insert(
        optimizerConnections,
        Workspace.DescendantAdded:Connect(function(object)
            if optimizerEnabled then
                task.defer(function()
                    if object.Parent then
                        optimizeObject(object)
                        optimizeMapObject(object)
                        updateOptimizerStats()
                    end
                end)
            end
        end)
    )

    table.insert(
        optimizerConnections,
        Lighting.DescendantAdded:Connect(function(object)
            if optimizerEnabled then
                task.defer(function()
                    if object.Parent then
                        optimizeObject(object)
                        updateOptimizerStats()
                    end
                end)
            end
        end)
    )
end

--========================================================
-- OPTIMIZER SCAN
--========================================================

local function scanGame()
    if not optimizerEnabled or optimizerScanning then
        return
    end

    optimizerScanning = true

    optimizerStatus.Text = "STATUS: OPTIMIZING..."
    optimizerStatus.TextColor3 = Color3.fromRGB(235, 195, 100)

    local ok, err = pcall(function()
        optimizeLighting()

        local descendants = Workspace:GetDescendants()

        for index, object in ipairs(descendants) do
            if not optimizerEnabled then
                break
            end

            optimizeObject(object)
            optimizeMapObject(object)

            if index % CONFIG.OPTIMIZER_BATCH_SIZE == 0 then
                task.wait()
            end
        end

        optimizeTerrain()
    end)

    optimizerScanning = false

    if not ok then
        warn("[HEXUS] Optimizer scan error:", err)

        optimizerStatus.Text = "STATUS: ERROR"
        optimizerStatus.TextColor3 = Color3.fromRGB(230, 100, 100)

        return
    end

    updateOptimizerStats()

    if optimizerEnabled then
        optimizerStatus.Text = "STATUS: EXTREME ACTIVE"
        optimizerStatus.TextColor3 = Color3.fromRGB(110, 220, 150)
    end
end

--========================================================
-- RESTORE SETTINGS
--========================================================

local function restoreSettings()
    optimizerEnabled = false

    disconnectLive()

    optimizerStatus.Text = "STATUS: RESTORING..."
    optimizerStatus.TextColor3 = Color3.fromRGB(235, 195, 100)

    local restored = 0

    for object, properties in pairs(saved) do
        if object and object.Parent then
            for property, oldValue in pairs(properties) do
                local success = pcall(function()
                    object[property] = oldValue
                end)

                if success then
                    restored += 1
                end
            end
        end
    end

    table.clear(saved)

    stats.effects = 0
    stats.shadows = 0
    stats.meshes = 0
    stats.terrain = 0

    updateOptimizerStats()

    optimizerStatus.Text = "STATUS: RESTORED (" .. restored .. ")"
    optimizerStatus.TextColor3 = Color3.fromRGB(130, 190, 230)
end

--========================================================
-- OPTIMIZER BUTTON EVENTS
--========================================================

local function optimizeGame()
    if optimizerEnabled then
        return
    end

    optimizerEnabled = true

    connectLive()

    task.spawn(scanGame)
end

optimizeButton.Activated:Connect(optimizeGame)

restoreButton.Activated:Connect(restoreSettings)

liveButton.Activated:Connect(function()
    CONFIG.LIVE_OPTIMIZATION = not CONFIG.LIVE_OPTIMIZATION

    liveButton.Text = CONFIG.LIVE_OPTIMIZATION
        and "LIVE OPTIMIZATION: ON"
        or "LIVE OPTIMIZATION: OFF"

    if optimizerEnabled then
        if CONFIG.LIVE_OPTIMIZATION then
            connectLive()
        else
            disconnectLive()
        end
    end
end)

--========================================================
-- DRAG SUPPORT
--========================================================

local dragging = false
local dragStart
local startPosition
local dragInput

Header.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        dragging = true
        dragStart = input.Position
        startPosition = Main.Position
        dragInput = input
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if not dragging then return end

    if input.UserInputType == Enum.UserInputType.MouseMovement
    or input.UserInputType == Enum.UserInputType.Touch then

        local delta = input.Position - dragStart

        Main.Position = UDim2.new(
            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,
            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y
        )
    end
end)

UserInputService.InputEnded:Connect(function(input)
    if input == dragInput
    or input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        dragging = false
        dragInput = nil
    end
end)

--========================================================
-- CLOSE
--========================================================

CloseButton.Activated:Connect(function()
    FORCE_STOP = true

    AUTO_FARM_ENABLED = false
    AUTO_SELL_ENABLED = false
    AUTO_GIFT_ENABLED = false

    restoreSettings()

    disconnectLive()

    Gui:Destroy()
end)

--========================================================
-- INITIALIZE
--========================================================

updateFarmButtons()
updateCounter()
updateOptimizerStats()

for name, button in pairs(modeButtons) do
    button.BackgroundColor3 = name == FARM_MODE
        and modeColors[table.find(modeNames, name)]
        or Color3.fromRGB(48, 43, 62)
end

setStatus("READY", "IDLE")

print("================================")
print("[HEXUS] V6.0 LOADED")
print("[HEXUS] CHRISTMAS FARM")
print("[HEXUS] MOBILE OPTIMIZER")
print("[HEXUS] TWO TABS / ONE SCRIPT")
print("================================")
