--[[
    Ahmed Essam | Quest & Anti-AFK Helper (Full Version)
    أداة مساعدة لمسار Workshops Past I / Wish Ticket • واجهة "اشتغل" + Anti-AFK + تنقل اختياري
]]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("AhmedEssam_SingleQuestUI") then
    PlayerGui.AhmedEssam_SingleQuestUI:Destroy()
end

-- =========================================================
-- إعدادات المهمة الحالية (Workshops Past I / Wish Ticket)
-- =========================================================
local QuestConfig = {
    QuestName = "Workshops Past I (Wish Ticket)",
    ParentQuestline = "Santa's Wishkeeper Questline",
    TargetLocation = nil, -- ضع CFrame.new(x, y, z) إذا أردت التوجه لنقطة محددة
    AutoFish = false, -- المهمة استكشاف وزيارة ورش ولا تحتاج صيداً
    ShakeCooldown = 0.22, -- سرعة أهدى وأكثر أماناً لمحاكاة الضغط البشري
    AntiAFK = true,
    IgnoreWishTicketInCount = true,
    AutoFavoriteWishTicket = true,
}

local Runtime = {
    Running = false,
    TicketsFound = 0,
    LastRenderedTickets = -1,
    LastRenderedRunning = nil,
    StatusOverride = nil,
}

-- =========================================================
-- دوال الحركة والحقيبة
-- =========================================================
local function getCharacterAndHRP()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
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

local function markWishTicketIfPresent(item)
    if not item or not item:IsA("Tool") then return end
    if string.find(string.lower(item.Name), "wish ticket", 1, true) then
        Runtime.TicketsFound += 1
        if QuestConfig.AutoFavoriteWishTicket then
            pcall(function()
                if item:GetAttribute("Favorited") ~= nil then
                    item:SetAttribute("Favorited", true)
                end
            end)
        end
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
StatusLbl.Text = "الحالة: جاهز (Workshops Past I)"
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

    if Runtime.TicketsFound == Runtime.LastRenderedTickets and Runtime.Running == Runtime.LastRenderedRunning then
        return
    end

    Runtime.LastRenderedTickets = Runtime.TicketsFound
    Runtime.LastRenderedRunning = Runtime.Running

    if Runtime.Running then
        if Runtime.TicketsFound > 0 then
            StatusLbl.Text = string.format("الحالة: نشط • Wish Ticket (%d)", Runtime.TicketsFound)
            StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
        else
            StatusLbl.Text = "الحالة: نشط • زر الورش بالـ Snowglobe"
            StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
        end
    else
        StatusLbl.Text = "الحالة: متوقف • جاهز للتشغيل"
        StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
    end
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
    for _, existing in ipairs(bag:GetChildren()) do
        markWishTicketIfPresent(existing)
    end
    bag.ChildAdded:Connect(function(item)
        if item:IsA("Tool") then
            markWishTicketIfPresent(item)
            refreshStatusLabel()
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

    if Runtime.Running then
        RunBtn.Text = "إيقاف"
        RunBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
        refreshStatusLabel()
        moveToTargetIfSet()
    else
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
        task.wait(0.22)
        if Runtime.Running then
            moveToTargetIfSet()
        end
        refreshStatusLabel()
    end
end)
