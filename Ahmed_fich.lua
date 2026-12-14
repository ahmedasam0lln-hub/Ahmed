--[[
    Ahmed Essam | Visual Quest Guide & Anti-AFK (Full Version)
    مرشد بصري تفصيلي على الشاشة لمسار Workshops Past I / Wish Ticket • خط اتجاه + تحقق تلقائي + Anti-AFK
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
-- إعدادات الخطوات والإحداثيات (يمكنك إضافة إحداثيات إضافية هنا)
-- =========================================================
local GuideSteps = {
    {
        id = 1,
        title = "1. استلام المهمة من سانتا (North Pole)",
        detail = "بعد إنهاء Chasing the Hollyfrost Serpent واختيار \"I caught the Hollyfrost Serpent\" واستلام Santa's Wishkeeper، اقرأ جملة سانتا عن الورش القديمة وتأكد من وجود أداة Magical Snowglobe.",
        checkText = "التحقق: تفعيل Workshops Past I و Workshops Past II + وجود Magical Snowglobe",
        targetCFrame = CFrame.new(17321, 152, -14843), -- مكتب سانتا في North Pole
    },
    {
        id = 2,
        title = "2. ورشة Northstar Castle (تحت الجسر)",
        detail = "استخدم Magical Snowglobe واختر Northstar Castle، ادخل من البوابة الرئيسية وتجاوز الشجرة الكبيرة في وسط الساحة، ثم اتجه لليمين أسفل ممر الجسر (Castle bridge-like underpass) وادخل باب الورشة. ستحصل على Rudolph the Reindeer تحت الشجرة بالداخل.",
        checkText = "التحقق: دخول الورشة القديمة تحت الجسر واستلام Rudolph (إنهاء Workshops Past II)",
        targetCFrame = nil, -- ضع CFrame.new(x, y, z) هنا إذا التقطت الإحداثي بالـ GPS
    },
    {
        id = 3,
        title = "3. ورشة Winter Village واستلام Wish Ticket",
        detail = "افتح Magical Snowglobe واختر Winter Village، ثم امشي مع الطريق الرئيسي للقرية حتى نهايته بجوار الشجرة وادخل باب الورشة القديمة. بمجرد دخولك تُضاف Wish Ticket إلى حقيبتك تلقائياً.",
        checkText = "التحقق: ظهور Wish Ticket في الحقيبة وعمل Favorite لها فوراً",
        targetCFrame = nil, -- ضع CFrame.new(x, y, z) هنا إذا التقطت الإحداثي بالـ GPS
    },
    {
        id = 4,
        title = "4. تأمين Wish Ticket في الحقيبة",
        detail = "افتح حقيبتك الآن وتأكد من وجود Wish Ticket ثم فعّل لها Favorite حتى لا تضيع أو تُحذف بالخطأ قبل وقت فتح أمنيات سانتا (Santa's Wish).",
        checkText = "التحقق: Wish Ticket محفوظة ومفضلة في الحقيبة (لا حاجة للعودة إلى سانتا)",
        targetCFrame = nil,
    },
}

local QuestConfig = {
    QuestName = "Workshops Past I (Wish Ticket)",
    ParentQuestline = "Santa's Wishkeeper Questline",
    AutoFish = false, -- المهمة استكشاف وزيارة ورش ولا تحتاج صيداً
    ShakeCooldown = 0.22, -- سرعة أهدى وأكثر أماناً لمحاكاة الضغط البشري
    AntiAFK = true,
    IgnoreWishTicketInCount = true,
    AutoFavoriteWishTicket = true,
    ShowGuideLine = true,
}

local Runtime = {
    Running = false,
    CurrentStep = 1,
    TicketsFound = 0,
    HasSnowglobe = false,
}

-- =========================================================
-- دوال الفحص والحقيبة
-- =========================================================
local function getCharacterAndHRP()
    local char = LocalPlayer.Character
    if not char then return nil, nil, nil end
    return char, char:FindFirstChild("HumanoidRootPart"), char:FindFirstChildOfClass("Humanoid")
end

local function scanInventory()
    local foundTicket = false
    local foundGlobe = false

    local containers = {
        LocalPlayer:FindFirstChild("Backpack"),
        LocalPlayer.Character,
    }

    for _, container in ipairs(containers) do
        if container then
            for _, item in ipairs(container:GetChildren()) do
                if item:IsA("Tool") then
                    local lower = string.lower(item.Name)
                    if string.find(lower, "wish ticket", 1, true) then
                        foundTicket = true
                        if QuestConfig.AutoFavoriteWishTicket then
                            pcall(function()
                                if item:GetAttribute("Favorited") ~= nil then
                                    item:SetAttribute("Favorited", true)
                                end
                            end)
                        end
                    elseif string.find(lower, "snowglobe", 1, true) or string.find(lower, "snow globe", 1, true) then
                        foundGlobe = true
                    end
                end
            end
        end
    end

    Runtime.HasSnowglobe = foundGlobe
    if foundTicket then
        Runtime.TicketsFound = math.max(Runtime.TicketsFound, 1)
        if Runtime.CurrentStep < 3 then
            Runtime.CurrentStep = 3
        end
    end
end

-- =========================================================
-- واجهة المرشد البصري وخط الاتجاه على الشاشة
-- =========================================================
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = "AhmedEssam_SingleQuestUI"
ScreenGui.ResetOnSpawn = false
ScreenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ScreenGui.Parent = PlayerGui

-- خط توجيه بصري على الشاشة نحو الهدف الحالي (إن وُجدت إحداثيات)
local GuideLine = Instance.new("Frame")
GuideLine.Name = "QuestDirectionLine"
GuideLine.AnchorPoint = Vector2.new(0, 0.5)
GuideLine.BackgroundColor3 = Color3.fromRGB(56, 189, 248)
GuideLine.BorderSizePixel = 0
GuideLine.Visible = false
GuideLine.ZIndex = 2
GuideLine.Parent = ScreenGui

local GuideDot = Instance.new("Frame")
GuideDot.Name = "QuestTargetDot"
GuideDot.AnchorPoint = Vector2.new(0.5, 0.5)
GuideDot.Size = UDim2.new(0, 12, 0, 12)
GuideDot.BackgroundColor3 = Color3.fromRGB(52, 211, 153)
GuideDot.BorderSizePixel = 0
GuideDot.Visible = false
GuideDot.ZIndex = 3
GuideDot.Parent = ScreenGui
Instance.new("UICorner", GuideDot).CornerRadius = UDim.new(1, 0)

-- بطاقة الإرشاد الرئيسية
local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 326, 0, 232)
Card.Position = UDim2.new(0.5, -163, 0.14, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.ZIndex = 5
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 14)

local Stroke = Instance.new("UIStroke")
Stroke.Color = Color3.fromRGB(56, 189, 248)
Stroke.Thickness = 1.2
Stroke.Transparency = 0.25
Stroke.Parent = Card

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -44, 0, 24)
Header.Position = UDim2.new(0, 12, 0, 6)
Header.BackgroundTransparency = 1
Header.Text = "Ahmed Essam • مرشد Workshops Past I"
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.GothamBold
Header.TextSize = 13
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.ZIndex = 6
Header.Parent = Card

local MinBtn = Instance.new("TextButton")
MinBtn.Size = UDim2.new(0, 26, 0, 24)
MinBtn.Position = UDim2.new(1, -34, 0, 6)
MinBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
MinBtn.Text = "-"
MinBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
MinBtn.Font = Enum.Font.GothamBold
MinBtn.TextSize = 15
MinBtn.ZIndex = 6
MinBtn.Parent = Card
Instance.new("UICorner", MinBtn).CornerRadius = UDim.new(0, 7)

local StepTitleLbl = Instance.new("TextLabel")
StepTitleLbl.Size = UDim2.new(1, -24, 0, 22)
StepTitleLbl.Position = UDim2.new(0, 12, 0, 32)
StepTitleLbl.BackgroundTransparency = 1
StepTitleLbl.Text = ""
StepTitleLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
StepTitleLbl.Font = Enum.Font.GothamBold
StepTitleLbl.TextSize = 12
StepTitleLbl.TextXAlignment = Enum.TextXAlignment.Right
StepTitleLbl.ZIndex = 6
StepTitleLbl.Parent = Card

local StepDetailLbl = Instance.new("TextLabel")
StepDetailLbl.Size = UDim2.new(1, -24, 0, 78)
StepDetailLbl.Position = UDim2.new(0, 12, 0, 54)
StepDetailLbl.BackgroundTransparency = 1
StepDetailLbl.Text = ""
StepDetailLbl.TextWrapped = true
StepDetailLbl.TextYAlignment = Enum.TextYAlignment.Top
StepDetailLbl.TextXAlignment = Enum.TextXAlignment.Right
StepDetailLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
StepDetailLbl.Font = Enum.Font.GothamMedium
StepDetailLbl.TextSize = 11
StepDetailLbl.ZIndex = 6
StepDetailLbl.Parent = Card

local CheckStatusLbl = Instance.new("TextLabel")
CheckStatusLbl.Size = UDim2.new(1, -24, 0, 30)
CheckStatusLbl.Position = UDim2.new(0, 12, 0, 134)
CheckStatusLbl.BackgroundTransparency = 1
CheckStatusLbl.Text = ""
CheckStatusLbl.TextWrapped = true
CheckStatusLbl.TextXAlignment = Enum.TextXAlignment.Right
CheckStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
CheckStatusLbl.Font = Enum.Font.GothamMedium
CheckStatusLbl.TextSize = 11
CheckStatusLbl.ZIndex = 6
CheckStatusLbl.Parent = Card

local RunBtn = Instance.new("TextButton")
RunBtn.Size = UDim2.new(0.56, -14, 0, 42)
RunBtn.Position = UDim2.new(0, 12, 0, 174)
RunBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
RunBtn.Text = "اشتغل"
RunBtn.TextColor3 = Color3.new(1, 1, 1)
RunBtn.Font = Enum.Font.GothamBlack
RunBtn.TextSize = 15
RunBtn.ZIndex = 6
RunBtn.Parent = Card
Instance.new("UICorner", RunBtn).CornerRadius = UDim.new(0, 10)

local NextStepBtn = Instance.new("TextButton")
NextStepBtn.Size = UDim2.new(0.42, -10, 0, 42)
NextStepBtn.Position = UDim2.new(0.58, 0, 0, 174)
NextStepBtn.BackgroundColor3 = Color3.fromRGB(30, 41, 59)
NextStepBtn.Text = "الخطوة التالية"
NextStepBtn.TextColor3 = Color3.fromRGB(226, 232, 240)
NextStepBtn.Font = Enum.Font.GothamBold
NextStepBtn.TextSize = 13
NextStepBtn.ZIndex = 6
NextStepBtn.Parent = Card
Instance.new("UICorner", NextStepBtn).CornerRadius = UDim.new(0, 10)

local function refreshGuideUI()
    local step = GuideSteps[Runtime.CurrentStep] or GuideSteps[1]
    StepTitleLbl.Text = step.title
    StepDetailLbl.Text = step.detail

    local ticketNote = Runtime.TicketsFound > 0 and " | Wish Ticket موجودة ومفضلة ✅" or " | بانتظار Wish Ticket"
    local globeNote = Runtime.HasSnowglobe and " | Snowglobe متوفرة" or ""
    CheckStatusLbl.Text = step.checkText .. ticketNote .. globeNote

    if Runtime.TicketsFound > 0 then
        CheckStatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
    elseif Runtime.Running then
        CheckStatusLbl.TextColor3 = Color3.fromRGB(125, 211, 252)
    else
        CheckStatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
    end
end

local function updateScreenGuideLine()
    local step = GuideSteps[Runtime.CurrentStep]
    if not (Runtime.Running and QuestConfig.ShowGuideLine and step and step.targetCFrame) then
        GuideLine.Visible = false
        GuideDot.Visible = false
        return
    end

    local cam = workspace.CurrentCamera
    local _, hrp = getCharacterAndHRP()
    if not (cam and hrp) then
        GuideLine.Visible = false
        GuideDot.Visible = false
        return
    end

    local screenPos, onScreen = cam:WorldToViewportPoint(step.targetCFrame.Position)
    if not onScreen or screenPos.Z <= 0 then
        GuideLine.Visible = false
        GuideDot.Visible = false
        return
    end

    local vp = cam.ViewportSize
    local startPos = Vector2.new(vp.X * 0.5, vp.Y * 0.72)
    local endPos = Vector2.new(screenPos.X, screenPos.Y)
    local delta = endPos - startPos
    local distPx = delta.Magnitude

    if distPx < 8 then
        GuideLine.Visible = false
        GuideDot.Visible = false
        return
    end

    GuideLine.Size = UDim2.new(0, distPx, 0, 3)
    GuideLine.Position = UDim2.new(0, startPos.X, 0, startPos.Y)
    GuideLine.Rotation = math.deg(math.atan2(delta.Y, delta.X))
    GuideLine.Visible = true

    GuideDot.Position = UDim2.new(0, endPos.X, 0, endPos.Y)
    GuideDot.Visible = true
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

local function attachBagWatcher(bag)
    if not bag then return end
    bag.ChildAdded:Connect(function()
        scanInventory()
        refreshGuideUI()
    end)
end

task.spawn(function()
    local bag = LocalPlayer:WaitForChild("Backpack", 5)
    attachBagWatcher(bag)
    scanInventory()
    refreshGuideUI()
end)

LocalPlayer.ChildAdded:Connect(function(c)
    if c.Name == "Backpack" then
        attachBagWatcher(c)
        scanInventory()
        refreshGuideUI()
    end
end)

-- =========================================================
-- أحداث الأزرار والحلقة الرئيسية
-- =========================================================
RunBtn.MouseButton1Click:Connect(function()
    Runtime.Running = not Runtime.Running
    scanInventory()

    if Runtime.Running then
        RunBtn.Text = "إيقاف المرشد"
        RunBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
    else
        RunBtn.Text = "اشتغل"
        RunBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
        GuideLine.Visible = false
        GuideDot.Visible = false
    end

    refreshGuideUI()
end)

NextStepBtn.MouseButton1Click:Connect(function()
    if Runtime.CurrentStep < #GuideSteps then
        Runtime.CurrentStep += 1
    else
        Runtime.CurrentStep = 1
    end
    refreshGuideUI()
end)

local isMin = false
MinBtn.MouseButton1Click:Connect(function()
    isMin = not isMin
    StepTitleLbl.Visible = not isMin
    StepDetailLbl.Visible = not isMin
    CheckStatusLbl.Visible = not isMin
    RunBtn.Visible = not isMin
    NextStepBtn.Visible = not isMin
    Card.Size = isMin and UDim2.new(0, 326, 0, 38) or UDim2.new(0, 326, 0, 232)
    MinBtn.Text = isMin and "+" or "-"
end)

RunService.RenderStepped:Connect(function()
    updateScreenGuideLine()
end)

task.spawn(function()
    while true do
        task.wait(0.22)
        scanInventory()
        refreshGuideUI()
    end
end)
