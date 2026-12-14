--[[
    Ahmed Essam | Northstar Shark Tracker & Anti-AFK (Cleaned)
    مراقبة Northstar Shark بخط رفيع وخفيف + تحكم حقيقي بزر اشتغل + Anti-AFK
]]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("AhmedEssam_SingleQuestUI") then
    PlayerGui.AhmedEssam_SingleQuestUI:Destroy()
end

local TargetConfig = {
    TargetName = "Northstar Shark",
    AntiAFK = true,
    AutoFavorite = false, -- معطّل مؤقتاً لأن التفضيل الفعلي يُدار من السيرفر
    TrackSessionTotal = false, -- false = العدد الحالي الموجود، true = إجمالي ما تم رصده خلال الجلسة
}

local State = {
    Running = false,
    CurrentCount = 0,
    SessionCount = 0,
    LastRenderedText = "",
    LastRenderedColor = nil,
}

local seenTools = setmetatable({}, { __mode = "k" })

local function inspectItem(item)
    if not item or not item:IsA("Tool") then
        return false
    end

    local lowerName = string.lower(item.Name)
    local lowerTarget = string.lower(TargetConfig.TargetName)
    local matches = string.find(lowerName, lowerTarget, 1, true) ~= nil

    if matches then
        if not seenTools[item] then
            seenTools[item] = true
            State.SessionCount += 1
        end
        return true
    end

    return false
end

local function scanContainers()
    local activeCount = 0
    local sources = {
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }

    for _, container in ipairs(sources) do
        if container then
            for _, obj in ipairs(container:GetChildren()) do
                if inspectItem(obj) then
                    activeCount += 1
                end
            end
        end
    end

    State.CurrentCount = activeCount
end

-- =========================================================
-- واجهة صغيرة بخط رفيع لـ Northstar Shark + Anti-AFK
-- =========================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AhmedEssam_SingleQuestUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 236, 0, 108)
Card.Position = UDim2.new(0.5, -118, 0.20, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 12)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(56, 189, 248)
Stroke.Thickness = 1
Stroke.Transparency = 0.3
Stroke.Parent = Card

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -38, 0, 20)
Header.Position = UDim2.new(0, 10, 0, 6)
Header.BackgroundTransparency = 1
Header.Text = TargetConfig.TargetName
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.Gotham
Header.TextSize = 11
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 22, 0, 20)
MinBtn.Position = UDim2.new(1, -28, 0, 6)
MinBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
MinBtn.Font = Enum.Font.Gotham
MinBtn.TextSize = 12
MinBtn.Parent = Card
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 6)

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -20, 0, 20)
StatusLbl.Position = UDim2.new(0, 10, 0, 28)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = TargetConfig.TargetName .. " (0)"
StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 11
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.Parent = Card

local RunBtn = Instance.new("TextButton")
RunBtn.Size = UDim2.new(1, -20, 0, 42)
RunBtn.Position = UDim2.new(0, 10, 0, 54)
RunBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
RunBtn.Text = "اشتغل"
RunBtn.TextColor3 = Color3.new(1, 1, 1)
RunBtn.Font = Enum.Font.GothamBold
RunBtn.TextSize = 14
RunBtn.Parent = Card
Instance.new("UICorner", RunBtn).CornerRadius = UDim.new(0, 9)

local function refreshStatus()
    local countToShow = TargetConfig.TrackSessionTotal and State.SessionCount or State.CurrentCount
    local nextText = string.format("%s (%d)", TargetConfig.TargetName, countToShow)

    local nextColor
    if countToShow > 0 then
        nextColor = Color3.fromRGB(52, 211, 153)
    elseif State.Running then
        nextColor = Color3.fromRGB(56, 189, 248)
    else
        nextColor = Color3.fromRGB(148, 163, 184)
    end

    if nextText == State.LastRenderedText and nextColor == State.LastRenderedColor then
        return
    end

    State.LastRenderedText = nextText
    State.LastRenderedColor = nextColor
    StatusLbl.Text = nextText
    StatusLbl.TextColor3 = nextColor
end

LocalPlayer.Idled:Connect(function()
    if TargetConfig.AntiAFK and State.Running then
        VirtualUser:CaptureController()
        VirtualUser:ClickButton2(Vector2.new())
    end
end)

local function watchContainer(container)
    if not container then return end
    container.ChildAdded:Connect(function()
        if State.Running then
            scanContainers()
            refreshStatus()
        end
    end)
    container.ChildRemoved:Connect(function()
        if State.Running then
            scanContainers()
            refreshStatus()
        end
    end)
end

task.spawn(function()
    local bag = LocalPlayer:WaitForChild("Backpack", 5)
    watchContainer(bag)
    if LocalPlayer.Character then
        watchContainer(LocalPlayer.Character)
    end
    scanContainers()
    refreshStatus()
end)

LocalPlayer.ChildAdded:Connect(function(child)
    if child.Name == "Backpack" then
        watchContainer(child)
        if State.Running then
            scanContainers()
            refreshStatus()
        end
    end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    watchContainer(char)
    if State.Running then
        scanContainers()
        refreshStatus()
    end
end)

RunBtn.MouseButton1Click:Connect(function()
    State.Running = not State.Running
    RunBtn.Text = State.Running and "إيقاف" or "اشتغل"
    RunBtn.BackgroundColor3 = State.Running and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(16, 185, 129)

    if State.Running then
        scanContainers()
    end
    refreshStatus()
end)

local isMin = false
MinBtn.MouseButton1Click:Connect(function()
    isMin = not isMin
    StatusLbl.Visible = not isMin
    RunBtn.Visible = not isMin
    Card.Size = isMin and UDim2.new(0, 236, 0, 32) or UDim2.new(0, 236, 0, 108)
    MinBtn.Text = isMin and "+" or "-"
end)

task.spawn(function()
    while true do
        task.wait(1.5)
        if State.Running then
            scanContainers()
            refreshStatus()
        end
    end
end)
