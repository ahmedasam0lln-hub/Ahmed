--[[
    Ahmed Essam | Single-Quest Runner (Full Version)
    مهمة واحدة بواجهة "اشتغل" مباشرة • مسار Workshops Past I / Wish Ticket
]]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local VirtualInputManager = game:GetService("VirtualInputManager")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("AhmedEssam_SingleQuestUI") then
    PlayerGui.AhmedEssam_SingleQuestUI:Destroy()
end

-- =========================================================
-- إعدادات المهمة الحالية
-- =========================================================
local QuestConfig = {
    QuestName = "Workshops Past I (Wish Ticket)",
    ParentQuestline = "Santa's Wishkeeper Questline",
    TargetLocation = nil, -- ضع CFrame.new(x, y, z) إذا أردت التوجه لنقطة محددة
    AutoFish = true,
    CastHoldSeconds = 0.62,
    ShakeCooldown = 0.22, -- سرعة أهدى وأكثر أماناً لمحاكاة الضغط البشري
    AntiAFK = true,
    IgnoreWishTicketInCount = true,
}

local Runtime = {
    Running = false,
    IsCasting = false,
    CastGen = 0,
    LastCast = 0,
    LastShakeClick = 0,
    CaughtCount = 0,
    LastRenderedCount = -1,
    LastRenderedRunning = nil,
    ReelMouseHeld = false,
    StatusOverride = nil,
}

local PriorityRods = {
    "Nates Blade",
    "Snowman Rod",
    "Northstar Line",
    "Krampus-Kutter",
    "Milk Rod",
    "Santa's Wishkeeper",
}

local FallbackKeywords = {
    "Nates Blade",
    "Blade",
    "Rod",
    "Line",
    "Kutter",
    "Wishkeeper",
}

-- =========================================================
-- دوال الأدوات والحركة
-- =========================================================
local function getCharacterAndHRP()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function matchesKeyword(name, kw)
    local lower = string.lower(name)
    local target = string.lower(kw)
    return lower == target
        or string.find(lower, "^" .. target .. "$") ~= nil
        or string.find(lower, target .. " ", 1, true) ~= nil
        or string.find(lower, " " .. target, 1, true) ~= nil
end

local function findTool(namePart)
    local char = LocalPlayer.Character
    if char then
        for _, v in ipairs(char:GetChildren()) do
            if v:IsA("Tool") and matchesKeyword(v.Name, namePart) then
                return v, true
            end
        end
    end

    local bag = LocalPlayer:FindFirstChild("Backpack")
    if bag then
        for _, v in ipairs(bag:GetChildren()) do
            if v:IsA("Tool") and matchesKeyword(v.Name, namePart) then
                return v, false
            end
        end
    end

    return nil, false
end

local function pickFallback()
    for _, kw in ipairs(FallbackKeywords) do
        local t, eq = findTool(kw)
        if t then
            return t, eq
        end
    end
    return nil, false
end

local function equipRod()
    local char, _, hum = getCharacterAndHRP()
    if not (char and hum) then return false end

    for _, rName in ipairs(PriorityRods) do
        local rod, equipped = findTool(rName)
        if rod then
            if not equipped then
                local ok = pcall(function() hum:EquipTool(rod) end)
                if not ok then return false end
            end
            return rod.Parent == char
        end
    end

    local fallback, equipped = pickFallback()
    if fallback then
        if not equipped then
            local ok = pcall(function() hum:EquipTool(fallback) end)
            if not ok then return false end
        end
        return fallback.Parent == char
    end

    return false
end

local function moveToTargetIfSet()
    if not QuestConfig.TargetLocation then return end
    local _, hrp, hum = getCharacterAndHRP()
    if not (hrp and hum) then return end

    local targetPos = QuestConfig.TargetLocation.Position + Vector3.new(0, 2, 0)
    local dist = (hrp.Position - targetPos).Magnitude
    if dist > 10 then
        pcall(function() hum:MoveTo(targetPos) end)
    end
end

local function setCenterMouseHold(holdDown)
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(800, 600)
    local x, y = math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(x, y, 0, holdDown, game, 1)
    end)
end

local function releaseReelHoldIfNeeded()
    if Runtime.ReelMouseHeld then
        setCenterMouseHold(false)
        Runtime.ReelMouseHeld = false
    end
end

-- =========================================================
-- واجهة احترافية بسيطة (زرار واحد: اشتغل)
-- =========================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AhmedEssam_SingleQuestUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 276, 0, 128)
Card.Position = UDim2.new(0.5, -138, 0.22, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 14)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(56, 189, 248)
Stroke.Thickness = 1.2
Stroke.Transparency = 0.25
Stroke.Parent = Card

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -44, 0, 26)
Header.Position = UDim2.new(0, 12, 0, 6)
Header.BackgroundTransparency = 1
Header.Text = "Ahmed Essam"
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.GothamBold
Header.TextSize = 14
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 24)
MinBtn.Position = UDim2.new(1, -34, 0, 7)
MinBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 15
MinBtn.Parent = Card
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 7)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -24, 0, 22)
StatusLbl.Position = UDim2.new(0, 12, 0, 32)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "الحالة: جاهز للتشغيل"
StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
StatusLbl.Font = Enum.Font.GothamMedium
StatusLbl.TextSize = 12
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.Parent = Card

local RunBtn = Instance.new("TextButton")
RunBtn.Size = UDim2.new(1, -24, 0, 48)
RunBtn.Position = UDim2.new(0, 12, 0, 64)
RunBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
RunBtn.Text = "اشتغل"
RunBtn.TextColor3 = Color3.new(1, 1, 1)
RunBtn.Font = Enum.Font.GothamBlack
RunBtn.TextSize = 17
RunBtn.Parent = Card
Instance.new("UICorner", RunBtn).CornerRadius = UDim.new(0, 11)

local function refreshStatusLabel()
    if Runtime.StatusOverride then
        StatusLbl.Text = Runtime.StatusOverride.text
        StatusLbl.TextColor3 = Runtime.StatusOverride.color
        return
    end

    if Runtime.CaughtCount == Runtime.LastRenderedCount and Runtime.Running == Runtime.LastRenderedRunning then
        return
    end

    Runtime.LastRenderedCount = Runtime.CaughtCount
    Runtime.LastRenderedRunning = Runtime.Running

    if Runtime.Running then
        StatusLbl.Text = string.format("الحالة: قيد التشغيل (%d سمكة)", Runtime.CaughtCount)
        StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
    else
        StatusLbl.Text = string.format("الحالة: متوقف (%d سمكة)", Runtime.CaughtCount)
        StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
    end
end

local function setWarningStatus(msg)
    Runtime.StatusOverride = {
        text = msg,
        color = Color3.fromRGB(251, 191, 36),
    }
    refreshStatusLabel()
end

local function clearWarningStatus()
    if Runtime.StatusOverride then
        Runtime.StatusOverride = nil
        Runtime.LastRenderedCount = -1
        refreshStatusLabel()
    end
end

-- =========================================================
-- منطق الرمي والهز والسحب
-- =========================================================
local function castRod()
    if Runtime.IsCasting then return end
    if PlayerGui:FindFirstChild("shakeui")
        or PlayerGui:FindFirstChild("reel")
        or PlayerGui:FindFirstChild("FishingGui") then
        return
    end
    if tick() - Runtime.LastCast < 1.8 then return end
    if not LocalPlayer.Character then return end

    if not equipRod() then
        setWarningStatus("⚠️ لا توجد عصا صيد في الباكباك")
        return
    end

    clearWarningStatus()
    Runtime.IsCasting = true
    Runtime.LastCast = tick()
    local myGen = Runtime.CastGen

    task.spawn(function()
        setCenterMouseHold(true)
        task.wait(QuestConfig.CastHoldSeconds)
        setCenterMouseHold(false)

        if myGen ~= Runtime.CastGen then
            return
        end

        task.wait(0.35)
        if myGen == Runtime.CastGen then
            Runtime.IsCasting = false
        end
    end)
end

local function handleShake(shakeUI)
    if PlayerGui:FindFirstChild("reel") or PlayerGui:FindFirstChild("FishingGui") then return end
    if tick() - Runtime.LastShakeClick < QuestConfig.ShakeCooldown then return end

    local safezone = shakeUI:FindFirstChild("safezone")
    local button = safezone and safezone:FindFirstChild("button")
    if not button or not button:IsA("ImageButton") then return end

    Runtime.LastShakeClick = tick()
    local bpos = button.AbsolutePosition + (button.AbsoluteSize * 0.5)

    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(bpos.X, bpos.Y, 0, true, game, 1)
    end)
    task.wait(0.06)
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(bpos.X, bpos.Y, 0, false, game, 1)
    end)
end

local function handleReel(reelUI)
    local bar = reelUI:FindFirstChild("bar")
    local playerBar = bar and bar:FindFirstChild("playerbar")
    local fishBar = bar and bar:FindFirstChild("fish")
    if not (playerBar and fishBar) then return end

    if not Runtime.ReelMouseHeld then
        setCenterMouseHold(true)
        Runtime.ReelMouseHeld = true
    end

    local target = fishBar.Position.X.Scale
    local cur = playerBar.Position.X.Scale
    local newX = cur + (target - cur) * 0.35
    playerBar.Position = UDim2.new(newX, 0, playerBar.Position.Y.Scale, 0)
end

-- =========================================================
-- Anti-AFK ومراقبة الحقيبة
-- =========================================================
LocalPlayer.Idled:Connect(function()
    if QuestConfig.AntiAFK then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

local function watchBackpack(bag)
    if not bag then return end
    bag.ChildAdded:Connect(function(item)
        if Runtime.Running and item:IsA("Tool") then
            if QuestConfig.IgnoreWishTicketInCount and string.find(string.lower(item.Name), "wish ticket", 1, true) then
                return
            end
            Runtime.CaughtCount += 1
            clearWarningStatus()
        end
    end)
end

task.spawn(function()
    local bag = LocalPlayer:WaitForChild("Backpack", 5)
    watchBackpack(bag)
end)

LocalPlayer.ChildAdded:Connect(function(c)
    if c.Name == "Backpack" then
        watchBackpack(c)
    end
end)

-- =========================================================
-- أحداث الواجهة والحلقة الرئيسية
-- =========================================================
RunBtn.MouseButton1Click:Connect(function()
    Runtime.Running = not Runtime.Running
    Runtime.CastGen += 1
    clearWarningStatus()

    if Runtime.Running then
        Runtime.LastCast = 0
        RunBtn.Text = "إيقاف"
        RunBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
        refreshStatusLabel()
        moveToTargetIfSet()
    else
        releaseReelHoldIfNeeded()
        setCenterMouseHold(false)
        Runtime.IsCasting = false
        RunBtn.Text = "اشتغل"
        RunBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
        refreshStatusLabel()
    end
end)

local isMin = false
MinBtn.MouseButton1Click:Connect(function()
    isMin = not isMin
    StatusLbl.Visible = not isMin
    RunBtn.Visible = not isMin
    Card.Size = isMin and UDim2.new(0, 276, 0, 38) or UDim2.new(0, 276, 0, 128)
    MinBtn.Text = isMin and "+" or "-"
end)

task.spawn(function()
    while true do
        task.wait(0.05)

        if not Runtime.Running then
            releaseReelHoldIfNeeded()
            refreshStatusLabel()
            continue
        end

        moveToTargetIfSet()

        if not QuestConfig.AutoFish then
            releaseReelHoldIfNeeded()
            refreshStatusLabel()
            continue
        end

        local shakeUI = PlayerGui:FindFirstChild("shakeui")
        local reelUI = PlayerGui:FindFirstChild("reel") or PlayerGui:FindFirstChild("FishingGui")

        if reelUI then
            handleReel(reelUI)
        else
            releaseReelHoldIfNeeded()
            if shakeUI then
                handleShake(shakeUI)
            else
                castRod()
            end
        end

        refreshStatusLabel()
    end
end)
