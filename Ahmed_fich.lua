--[[
    UI Scanner for Chop a Tree and Grow an Egg
    - واجهة نظيفة قابلة للسحب
    - يطبع كل TextLabel مع المسار والنص
    - فلترة بالكلمات المفتاحية
    - زر نسخ النتائج
--]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local CoreGui = game:GetService("CoreGui")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

-- ===== الواجهة الرئيسية =====
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ChopTreeScanner"
screenGui.ResetOnSpawn = false
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
screenGui.Parent = playerGui

local main = Instance.new("Frame")
main.Size = UDim2.fromOffset(560, 460)
main.Position = UDim2.fromScale(0.5, 0.5)
main.AnchorPoint = Vector2.new(0.5, 0.5)
main.BackgroundColor3 = Color3.fromRGB(22, 24, 30)
main.BorderSizePixel = 0
main.Parent = screenGui

local mainCorner = Instance.new("UICorner")
mainCorner.CornerRadius = UDim.new(0, 10)
mainCorner.Parent = main

-- ===== الشريط العلوي (قابل للسحب) =====
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 42)
topBar.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
topBar.BorderSizePixel = 0
topBar.Parent = main

local topCorner = Instance.new("UICorner")
topCorner.CornerRadius = UDim.new(0, 10)
topCorner.Parent = topBar

-- إخفاء الحواف السفلية للشريط
local topFix = Instance.new("Frame")
topFix.Size = UDim2.new(1, 0, 0, 10)
topFix.Position = UDim2.new(0, 0, 1, -10)
topFix.BackgroundColor3 = Color3.fromRGB(35, 38, 48)
topFix.BorderSizePixel = 0
topFix.Parent = topBar

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -90, 1, 0)
title.Position = UDim2.new(0, 12, 0, 0)
title.BackgroundTransparency = 1
title.Text = "🔍 ماسح عناصر الواجهة"
title.TextColor3 = Color3.fromRGB(255, 255, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.Parent = topBar

-- زر الإغلاق
local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(34, 34)
closeBtn.Position = UDim2.new(1, -42, 0, 4)
closeBtn.BackgroundColor3 = Color3.fromRGB(200, 55, 55)
closeBtn.Text = "✕"
closeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 16
closeBtn.BorderSizePixel = 0
closeBtn.AutoButtonColor = false
closeBtn.Parent = topBar

local closeCorner = Instance.new("UICorner")
closeCorner.CornerRadius = UDim.new(0, 6)
closeCorner.Parent = closeBtn

closeBtn.MouseButton1Click:Connect(function()
    screenGui:Destroy()
end)

-- ===== منطق السحب =====
local dragging = false
local dragStart, startPos

topBar.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then
        dragging = true
        dragStart = input.Position
        startPos = main.Position

        input.Changed:Connect(function()
            if input.UserInputState == Enum.UserInputState.End then
                dragging = false
            end
        end)
    end
end)

UserInputService.InputChanged:Connect(function(input)
    if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch) then
        local delta = input.Position - dragStart
        main.Position = UDim2.new(
            startPos.X.Scale, startPos.X.Offset + delta.X,
            startPos.Y.Scale, startPos.Y.Offset + delta.Y
        )
    end
end)

-- ===== شريط الفلترة =====
local filterBox = Instance.new("TextBox")
filterBox.Size = UDim2.new(1, -24, 0, 34)
filterBox.Position = UDim2.new(0, 12, 0, 52)
filterBox.PlaceholderText = "فلترة بالكلمات المفتاحية (cash, strength, choco...)"
filterBox.Text = ""
filterBox.ClearTextOnFocus = false
filterBox.BackgroundColor3 = Color3.fromRGB(40, 43, 55)
filterBox.TextColor3 = Color3.fromRGB(255, 255, 255)
filterBox.PlaceholderColor3 = Color3.fromRGB(140, 145, 160)
filterBox.Font = Enum.Font.Gotham
filterBox.TextSize = 13
filterBox.TextXAlignment = Enum.TextXAlignment.Left
filterBox.Parent = main

local filterCorner = Instance.new("UICorner")
filterCorner.CornerRadius = UDim.new(0, 6)
filterCorner.Parent = filterBox

local filterPad = Instance.new("UIPadding")
filterPad.PaddingLeft = UDim.new(0, 8)
filterPad.PaddingRight = UDim.new(0, 8)
filterPad.Parent = filterBox

-- ===== أزرار =====
local scanBtn = Instance.new("TextButton")
scanBtn.Size = UDim2.new(0.5, -18, 0, 36)
scanBtn.Position = UDim2.new(0, 12, 0, 94)
scanBtn.BackgroundColor3 = Color3.fromRGB(0, 145, 105)
scanBtn.Text = "🔄 فحص جديد"
scanBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
scanBtn.Font = Enum.Font.GothamBold
scanBtn.TextSize = 13
scanBtn.BorderSizePixel = 0
scanBtn.AutoButtonColor = false
scanBtn.Parent = main

local scanCorner = Instance.new("UICorner")
scanCorner.CornerRadius = UDim.new(0, 6)
scanCorner.Parent = scanBtn

local copyBtn = Instance.new("TextButton")
copyBtn.Size = UDim2.new(0.5, -18, 0, 36)
copyBtn.Position = UDim2.new(0.5, 6, 0, 94)
copyBtn.BackgroundColor3 = Color3.fromRGB(70, 90, 180)
copyBtn.Text = "📋 نسخ النتائج"
copyBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
copyBtn.Font = Enum.Font.GothamBold
copyBtn.TextSize = 13
copyBtn.BorderSizePixel = 0
copyBtn.AutoButtonColor = false
copyBtn.Parent = main

local copyCorner = Instance.new("UICorner")
copyCorner.CornerRadius = UDim.new(0, 6)
copyCorner.Parent = copyBtn

-- ===== منطقة النتائج (Scroll) =====
local resultsFrame = Instance.new("ScrollingFrame")
resultsFrame.Size = UDim2.new(1, -24, 1, -190)
resultsFrame.Position = UDim2.new(0, 12, 0, 140)
resultsFrame.BackgroundColor3 = Color3.fromRGB(30, 33, 42)
resultsFrame.BorderSizePixel = 0
resultsFrame.ScrollBarThickness = 6
resultsFrame.ScrollBarImageColor3 = Color3.fromRGB(100, 105, 120)
resultsFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
resultsFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
resultsFrame.Parent = main

local resultsCorner = Instance.new("UICorner")
resultsCorner.CornerRadius = UDim.new(0, 6)
resultsCorner.Parent = resultsFrame

local listLayout = Instance.new("UIListLayout")
listLayout.Padding = UDim.new(0, 4)
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Parent = resultsFrame

local listPad = Instance.new("UIPadding")
listPad.PaddingTop = UDim.new(0, 8)
listPad.PaddingBottom = UDim.new(0, 8)
listPad.PaddingLeft = UDim.new(0, 8)
listPad.PaddingRight = UDim.new(0, 8)
listPad.Parent = resultsFrame

-- ===== منطق الفحص =====
local allResults = {}

local function buildPath(obj, root)
    local parts = {}
    local cur = obj
    while cur and cur ~= root do
        table.insert(parts, 1, cur.Name)
        cur = cur.Parent
    end
    return root.Name .. "." .. table.concat(parts, ".")
end

local function scan()
    allResults = {}

    local roots = {
        { name = "PlayerGui", root = playerGui },
        { name = "CoreGui",   root = CoreGui },
    }

    for _, entry in ipairs(roots) do
        local ok, desc = pcall(function() return entry.root:GetDescendants() end)
        if ok then
            for _, obj in ipairs(desc) do
                if obj:IsA("TextLabel") and obj.Text ~= "" then
                    -- تجاهل عناصرنا
                    local isOurs = false
                    local p = obj
                    while p do
                        if p == main or p == screenGui then isOurs = true; break end
                        p = p.Parent
                    end
                    if not isOurs then
                        table.insert(allResults, {
                            path = buildPath(obj, entry.root),
                            name = obj.Name,
                            text = obj.Text,
                            root = entry.name,
                            obj = obj,
                        })
                    end
                end
            end
        end
    end
end

local function clearResults()
    for _, child in ipairs(resultsFrame:GetChildren()) do
        if child:IsA("Frame") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end
end

local function renderResults(filter)
    clearResults()
    filter = string.lower(filter or "")

    local shown = 0
    for _, item in ipairs(allResults) do
        local combined = string.lower(item.path .. " " .. item.text .. " " .. item.name)
        if filter == "" or combined:find(filter, 1, true) then
            shown += 1

            local row = Instance.new("Frame")
            row.Size = UDim2.new(1, 0, 0, 58)
            row.BackgroundColor3 = Color3.fromRGB(40, 44, 55)
            row.BorderSizePixel = 0
            row.LayoutOrder = shown
            row.Parent = resultsFrame

            local rowCorner = Instance.new("UICorner")
            rowCorner.CornerRadius = UDim.new(0, 5)
            rowCorner.Parent = row

            -- اسم العنصر + الجذر
            local nameLabel = Instance.new("TextLabel")
            nameLabel.Size = UDim2.new(1, -12, 0, 18)
            nameLabel.Position = UDim2.new(0, 8, 0, 4)
            nameLabel.BackgroundTransparency = 1
            nameLabel.Text = "[" .. item.root .. "]  " .. item.name
            nameLabel.TextColor3 = Color3.fromRGB(120, 220, 180)
            nameLabel.TextXAlignment = Enum.TextXAlignment.Left
            nameLabel.Font = Enum.Font.GothamBold
            nameLabel.TextSize = 12
            nameLabel.Parent = row

            -- النص المعروض
            local textLabel = Instance.new("TextLabel")
            textLabel.Size = UDim2.new(1, -12, 0, 16)
            textLabel.Position = UDim2.new(0, 8, 0, 22)
            textLabel.BackgroundTransparency = 1
            textLabel.Text = "Text: " .. item.text
            textLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
            textLabel.TextXAlignment = Enum.TextXAlignment.Left
            textLabel.Font = Enum.Font.Gotham
            textLabel.TextSize = 12
            textLabel.Parent = row

            -- المسار
            local pathLabel = Instance.new("TextLabel")
            pathLabel.Size = UDim2.new(1, -12, 0, 16)
            pathLabel.Position = UDim2.new(0, 8, 0, 38)
            pathLabel.BackgroundTransparency = 1
            pathLabel.Text = "Path: " .. item.path
            pathLabel.TextColor3 = Color3.fromRGB(160, 165, 180)
            pathLabel.TextXAlignment = Enum.TextXAlignment.Left
            pathLabel.Font = Enum.Font.Code
            pathLabel.TextSize = 10
            pathLabel.TextTruncate = Enum.TextTruncate.AtEnd
            pathLabel.Parent = row
        end
    end

    if shown == 0 then
        local emptyLabel = Instance.new("TextLabel")
        emptyLabel.Size = UDim2.new(1, 0, 0, 60)
        emptyLabel.BackgroundTransparency = 1
        emptyLabel.Text = "لا توجد نتائج مطابقة"
        emptyLabel.TextColor3 = Color3.fromRGB(140, 145, 160)
        emptyLabel.Font = Enum.Font.Gotham
        emptyLabel.TextSize = 14
        emptyLabel.Parent = resultsFrame
    end
end

-- ===== الأحداث =====
scanBtn.MouseButton1Click:Connect(function()
    scan()
    renderResults(filterBox.Text)
end)

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
    renderResults(filterBox.Text)
end)

copyBtn.MouseButton1Click:Connect(function()
    local lines = {}
    for _, item in ipairs(allResults) do
        table.insert(lines, "[" .. item.root .. "] " .. item.path)
        table.insert(lines, "    Name: " .. item.name)
        table.insert(lines, "    Text: " .. item.text)
        table.insert(lines, "")
    end
    local out = table.concat(lines, "\n")

    if setclipboard then
        pcall(function() setclipboard(out) end)
        copyBtn.Text = "✅ تم النسخ (" .. #allResults .. ")"
        task.wait(2)
        copyBtn.Text = "📋 نسخ النتائج"
    else
        print("=== نتائج الفحص ===")
        print(out)
        copyBtn.Text = "⚠️ انسخ من Console"
        task.wait(2)
        copyBtn.Text = "📋 نسخ النتائج"
    end
end)

-- فحص تلقائي عند التشغيل
task.wait(1)
scan()
renderResults("")
