--[[
    Visual Spoofer for Chop a Tree and Grow an Egg
    - Client-side only. لن يظهر لأي لاعب آخر.
    - يبحث عن العناصر بالكلمات المفتاحية (لا يحتاج مسارات ثابتة).
    - يعيد فرض القيم كل إطار لضمان عدم استبدالها من اللعبة.
--]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ===== إعدادات القيم الافتراضية (عدّلها كما تريد) =====
local DEFAULTS = {
    cash   = "999,999,999",
    p      = "50,000",
    choco  = "9,999",
    mapP   = "50,000",
}

-- ===== إنشاء واجهة المستخدم =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "VisualSpoof_ChopTree"
screenGui.ResetOnSpawn = false
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.fromOffset(320, 280)
mainFrame.Position = UDim2.fromScale(0.05, 0.35)
mainFrame.BackgroundColor3 = Color3.fromRGB(28, 30, 38)
mainFrame.BackgroundTransparency = 0.1
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, 0, 0, 30)
title.BackgroundTransparency = 1
title.Text = "Visual Spoofer (Client Only)"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextScaled = true
title.Font = Enum.Font.GothamBold
title.Parent = mainFrame

local function makeInput(placeholder, yPos)
    local box = Instance.new("TextBox")
    box.Size = UDim2.fromOffset(290, 32)
    box.Position = UDim2.fromOffset(15, yPos)
    box.PlaceholderText = placeholder
    box.Text = ""
    box.ClearTextOnFocus = false
    box.BackgroundColor3 = Color3.fromRGB(45, 48, 60)
    box.TextColor3 = Color3.fromRGB(255, 255, 255)
    box.Font = Enum.Font.Gotham
    box.Parent = mainFrame
    return box
end

local cashBox  = makeInput("الفلوس الظاهرية (مثال: 999999)", 40)
local pBox     = makeInput("P الظاهرية (القوة)", 80)
local chocoBox = makeInput("الشوكولاتة الظاهرية", 120)
local mapPBox  = makeInput("قوة الماب الظاهرية", 160)

local toggleBtn = Instance.new("TextButton")
toggleBtn.Size = UDim2.fromOffset(290, 40)
toggleBtn.Position = UDim2.fromOffset(15, 210)
toggleBtn.Text = "🔴 التعديل البصري: OFF"
toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 110)
toggleBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toggleBtn.Font = Enum.Font.GothamBold
toggleBtn.Parent = mainFrame

-- ===== منطق التعديل =====
local enabled = false
local currentValues = { cash = DEFAULTS.cash, p = DEFAULTS.p, choco = DEFAULTS.choco, mapP = DEFAULTS.mapP }

-- قوائم الكلمات المفتاحية (عدّلها إذا لزم الأمر)
local KEYWORDS = {
    cash  = { "cash", "money", "coin", "$" },
    p     = { "strength", "power", "p_" },
    choco = { "chocolate", "choco" },
    mapP  = { "mapstrength", "map_strength", "map power", "zonestrength" },
}

-- دالة البحث عن TextLabel بالكلمات المفتاحية (تتجاهل عناصر واجهتنا)
local function findLabel(keywordList)
    local roots = { playerGui, CoreGui }
    for _, root in ipairs(roots) do
        local ok, descendants = pcall(function() return root:GetDescendants() end)
        if not ok then continue end
        for _, obj in ipairs(descendants) do
            if obj:IsA("TextLabel") then
                -- تجاهل أي عنصر داخل واجهتنا
                local isOurs = false
                local parent = obj
                while parent do
                    if parent == mainFrame then isOurs = true; break end
                    parent = parent.Parent
                end
                if isOurs then continue end

                local txt = string.lower(obj.Text)
                local name = string.lower(obj.Name)
                for _, kw in ipairs(keywordList) do
                    if txt:find(kw, 1, true) or name:find(kw, 1, true) then
                        return obj
                    end
                end
            end
        end
    end
    return nil
end

-- حلقة مستمرة تعيد فرض القيم (لأن اللعبة تحدثها كل إطار)
task.spawn(function()
    RunService.RenderStepped:Connect(function()
        if not enabled then return end

        local cashLbl  = findLabel(KEYWORDS.cash)
        local pLbl     = findLabel(KEYWORDS.p)
        local chocoLbl = findLabel(KEYWORDS.choco)
        local mapLbl   = findLabel(KEYWORDS.mapP)

        if cashLbl  then cashLbl.Text  = currentValues.cash  end
        if pLbl     then pLbl.Text     = currentValues.p     end
        if chocoLbl then chocoLbl.Text = currentValues.choco end
        if mapLbl   then mapLbl.Text   = currentValues.mapP  end
    end)
end)

-- تفعيل/إيقاف التعديل
toggleBtn.MouseButton1Click:Connect(function()
    enabled = not enabled

    if enabled then
        currentValues.cash  = cashBox.Text  ~= "" and cashBox.Text  or DEFAULTS.cash
        currentValues.p     = pBox.Text     ~= "" and pBox.Text     or DEFAULTS.p
        currentValues.choco = chocoBox.Text ~= "" and chocoBox.Text or DEFAULTS.choco
        currentValues.mapP  = mapPBox.Text  ~= "" and mapPBox.Text  or currentValues.p

        toggleBtn.Text = "🟢 التعديل البصري: ON"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(180, 60, 60)
    else
        toggleBtn.Text = "🔴 التعديل البصري: OFF"
        toggleBtn.BackgroundColor3 = Color3.fromRGB(0, 150, 110)
    end
end)
