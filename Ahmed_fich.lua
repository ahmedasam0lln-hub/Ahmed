--[[
    Ahmed Essam | Simple Quest Direction UI
    توجيه مباشر على الشاشة: تروح فين، تعمل إيه، وخط اتجاه واضح + Anti-AFK
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

if PlayerGui:FindFirstChild("AhmedEssam_SingleQuestUI") then
    PlayerGui.AhmedEssam_SingleQuestUI:Destroy()
end

-- =========================================================
-- خطوات المهمة (مباشرة وواضحة)
-- =========================================================
local Steps = {
    {
        goTo = "روح: مكتب سانتا جوه مصنع الكريسماس (North Pole)",
        doWhat = "اعمل: خلّص مهمة Serpent واختار I caught the Hollyfrost Serpent وخد Santa's Wishkeeper و Snowglobe",
        pos = Vector3.new(17321, 152, -14843),
    },
    {
        goTo = "روح: Northstar Castle (تحت الجسر بعد الشجرة)",
        doWhat = "اعمل: افتح Snowglobe -> Northstar Castle -> عدّي الشجرة الكبيرة -> يمين تحت الجسر وادخل الورشة (هتاخد Rudolph)",
        pos = nil, -- مفيش إحداثي منشور في Fischmas 3 حالياً
    },
    {
        goTo = "روح: Winter Village (آخر الطريق الرئيسي جنب الشجرة)",
        doWhat = "اعمل: افتح Snowglobe -> Winter Village -> امشي لآخر الطريق جنب الشجرة وادخل الورشة (هتاخد Wish Ticket)",
        pos = nil, -- مفيش إحداثي منشور في Fischmas 3 حالياً
    },
    {
        goTo = "روح: شنطتك الآن (مش محتاج ترجع لسانتا)",
        doWhat = "اعمل: اعمل Favorite لتذكرة Wish Ticket فوراً عشان متضيعش منك",
        pos = nil,
    },
}

local State = {
    Running = false,
    StepIndex = 1,
    HasTicket = false,
}

-- =========================================================
-- فحص الشنطة (Wish Ticket) و Anti-AFK
-- =========================================================
local function checkTicket()
    local found = false
    for _, container in ipairs({ LocalPlayer:FindFirstChild("Backpack"), LocalPlayer.Character }) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") and string.find(string.lower(item.Name), "wish ticket", 1, true) then
                    found = true
                    pcall(function()
                        if item:GetAttribute("Favorited") ~= nil then
                            item:SetAttribute("Favorited", true)
                        end
                    end)
                end
            end
        end
    end
    State.HasTicket = found
    if found and State.StepIndex < 4 then
        State.StepIndex = 4
    end
end

LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

-- =========================================================
-- الواجهة والخط على الشاشة
-- =========================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AhmedEssam_SingleQuestUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

local ArrowLine = Instance.new("Frame")
ArrowLine.AnchorPoint = Vector2.new(0, 0.5)
ArrowLine.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
ArrowLine.BorderSizePixel = 0
ArrowLine.Visible = false
ArrowLine.ZIndex = 2
ArrowLine.Parent = ScreenGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 330, 0, 175)
Card.Position = UDim2.new(0.5, -165, 0.14, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.ZIndex = 5
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 14)

local TitleLbl = Instance.new("TextLabel")
TitleLbl.Size = UDim2.new(1, -24, 0, 22)
TitleLbl.Position = UDim2.new(0, 12, 0, 8)
TitleLbl.BackgroundTransparency = 1
TitleLbl.TextColor3 = Color3.fromRGB(248, 250, 252)
TitleLbl.Font = Enum.Font.GothamBold
TitleLbl.TextSize = 13
TitleLbl.TextXAlignment = Enum.TextXAlignment.Right
TitleLbl.ZIndex = 6
TitleLbl.Parent = Card

local GoToLbl = Instance.new("TextLabel")
GoToLbl.Size = UDim2.new(1, -24, 0, 34)
GoToLbl.Position = UDim2.new(0, 12, 0, 32)
GoToLbl.BackgroundTransparency = 1
GoToLbl.TextWrapped = true
GoToLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
GoToLbl.Font = Enum.Font.GothamBold
GoToLbl.TextSize = 12
GoToLbl.TextXAlignment = Enum.TextXAlignment.Right
GoToLbl.ZIndex = 6
GoToLbl.Parent = Card

local DoWhatLbl = Instance.new("TextLabel")
DoWhatLbl.Size = UDim2.new(1, -24, 0, 46)
DoWhatLbl.Position = UDim2.new(0, 12, 0, 68)
DoWhatLbl.BackgroundTransparency = 1
DoWhatLbl.TextWrapped = true
DoWhatLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
DoWhatLbl.Font = Enum.Font.GothamMedium
DoWhatLbl.TextSize = 11
DoWhatLbl.TextXAlignment = Enum.TextXAlignment.Right
DoWhatLbl.ZIndex = 6
DoWhatLbl.Parent = Card

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0.48, -14, 0, 40)
ToggleBtn.Position = UDim2.new(0, 12, 0, 122)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
ToggleBtn.Text = "اشتغل"
ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleBtn.Font = Enum.Font.GothamBlack
ToggleBtn.TextSize = 14
ToggleBtn.ZIndex = 6
ToggleBtn.Parent = Card
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 10)

local NextBtn = Instance.new("TextButton")
NextBtn.Size = UDim2.new(0.48, -14, 0, 40)
NextBtn.Position = UDim2.new(0.52, 2, 0, 122)
NextBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
NextBtn.Text = "الخطوة اللي بعدها"
NextBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
NextBtn.Font = Enum.Font.GothamBold
NextBtn.TextSize = 12
NextBtn.ZIndex = 6
NextBtn.Parent = Card
Instance.new("UICorner", NextBtn).CornerRadius = UDim.new(0, 10)

local function refreshUI()
    local s = Steps[State.StepIndex] or Steps[1]
    local ticketTxt = State.HasTicket and " | Wish Ticket معاك ✅" or ""
    TitleLbl.Text = string.format("خطوة %d من %d%s", State.StepIndex, #Steps, ticketTxt)
    GoToLbl.Text = s.goTo
    if s.pos then
        DoWhatLbl.Text = s.doWhat .. " (الخط مرسوم على الشاشة)"
    else
        DoWhatLbl.Text = s.doWhat .. " (مفيش إحداثيات للورشة دي حالياً)"
    end
end

local function updateLine()
    local s = Steps[State.StepIndex]
    if not (State.Running and s and s.pos) then
        ArrowLine.Visible = false
        return
    end

    local cam = workspace.CurrentCamera
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    if not (cam and hrp) then
        ArrowLine.Visible = false
        return
    end

    local vp = cam.ViewportSize
    local origin = Vector2.new(vp.X * 0.5, vp.Y * 0.72)
    local screenPt, inFront = cam:WorldToViewportPoint(s.pos)
    local targetPt = Vector2.new(screenPt.X, screenPt.Y)

    if not inFront then
        local dirFromCenter = (targetPt - Vector2.new(vp.X * 0.5, vp.Y * 0.5))
        if dirFromCenter.Magnitude < 1 then
            dirFromCenter = Vector2.new(0, 1)
        end
        targetPt = origin - dirFromCenter.Unit * 140
    end

    local diff = targetPt - origin
    if diff.Magnitude < 10 then
        ArrowLine.Visible = false
        return
    end

    ArrowLine.Size = UDim2.new(0, diff.Magnitude, 0, 3)
    ArrowLine.Position = UDim2.new(0, origin.X, 0, origin.Y)
    ArrowLine.Rotation = math.deg(math.atan2(diff.Y, diff.X))
    ArrowLine.Visible = true
end

ToggleBtn.MouseButton1Click:Connect(function()
    State.Running = not State.Running
    ToggleBtn.Text = State.Running and "إيقاف" or "اشتغل"
    ToggleBtn.BackgroundColor3 = State.Running and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(16, 185, 129)
    if not State.Running then
        ArrowLine.Visible = false
    end
end)

NextBtn.MouseButton1Click:Connect(function()
    State.StepIndex = (State.StepIndex % #Steps) + 1
    refreshUI()
end)

RunService.RenderStepped:Connect(function()
    updateLine()
end)

task.spawn(function()
    while true do
        task.wait(0.3)
        checkTicket()
        refreshUI()
    end
end)

checkTicket()
refreshUI()
