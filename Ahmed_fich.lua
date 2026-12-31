-- VantaLogger: يسجل كل ما يرسله اللاعب للسيرفر (بيع، شراء، قطع، بيض، تريد...)
-- زر النسخ + زر الإخفاء (أيقونة صغيرة) بدون إعادة تشغيل

local Players = game:GetService("Players")
local UIS = game:GetService("UserInputService")
local RS = game:GetService("ReplicatedStorage")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

-- ===== الحالة =====
local Logs = {}
local MAX_LOGS = 300
local Gui, MainFrame, LogScroller, LogLayout, CopyButton, HideButton, ToggleButton
local Hidden = false

-- ===== تحويل القيم إلى نص مقروء =====
local function serialize(v, depth, seen)
    depth = depth or 0
    if depth > 4 then return "..." end
    local t = type(v)
    if t == "nil" then return "nil" end
    if t == "boolean" or t == "number" then return tostring(v) end
    if t == "string" then return string.format("%q", v) end
    if typeof(v) == "Instance" then return v:GetFullName() end
    if typeof(v) == "EnumItem" then return tostring(v.EnumType) .. "." .. v.Name end
    if t == "table" then
        seen = seen or {}
        if seen[v] then return "{...}" end
        seen[v] = true
        local parts = {}
        for k, val in pairs(v) do
            local ks = (type(k) == "string") and k or ("[" .. tostring(k) .. "]")
            parts[#parts + 1] = ks .. "=" .. serialize(val, depth + 1, seen)
            if #parts > 20 then break end
        end
        seen[v] = nil
        return "{" .. table.concat(parts, ", ") .. "}"
    end
    local ok, s = pcall(tostring, v)
    return ok and s or "?"
end

-- ===== إضافة سجل =====
local function addLog(name, args, kind)
    local argStrings = {}
    for i = 1, #args do
        argStrings[i] = serialize(args[i])
    end
    local line = ("[%s] %s(%s)"):format(kind or "FIRE", name, table.concat(argStrings, ", "))
    table.insert(Logs, line)
    if #Logs > MAX_LOGS then
        table.remove(Logs, 1)
    end
    -- تحديث الواجهة
    if LogScroller then
        local label = Instance.new("TextLabel")
        label.Size = UDim2.new(1, -8, 0, 0)
        label.AutomaticSize = Enum.AutomaticSize.Y
        label.BackgroundTransparency = 1
        label.Text = line
        label.TextColor3 = Color3.fromRGB(220, 220, 230)
        label.TextSize = 11
        label.Font = Enum.Font.Code
        label.TextWrapped = true
        label.TextXAlignment = Enum.TextXAlignment.Left
        label.Parent = LogScroller
        -- إزالة القديم إذا زاد
        local children = LogScroller:GetChildren()
        local labels = {}
        for _, c in ipairs(children) do
            if c:IsA("TextLabel") then table.insert(labels, c) end
        end
        while #labels > MAX_LOGS do
            local old = table.remove(labels, 1)
            if old then old:Destroy() end
        end
        LogScroller.CanvasSize = UDim2.new(0, 0, 0, LogLayout.AbsoluteContentSize.Y)
    end
end

-- ===== Hook كل الـ remotes =====
local function hookAll()
    local oldNamecall
    oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
        local method = getnamecallmethod()
        if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
            local args = { ... }
            local name = self:GetFullName()
            local kind = (method == "InvokeServer") and "INVOKE" or "FIRE"
            pcall(addLog, name, args, kind)
        end
        return oldNamecall(self, ...)
    end)
    return oldNamecall
end

-- ===== بناء الواجهة =====
local function buildUI()
    -- حاوية رئيسية
    Gui = Instance.new("ScreenGui")
    Gui.Name = "VantaLogger"
    Gui.ResetOnSpawn = false
    Gui.IgnoreGuiInset = true
    Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    Gui.Parent = PlayerGui

    -- نافذة السجل
    MainFrame = Instance.new("Frame")
    MainFrame.Name = "Main"
    MainFrame.Size = UDim2.new(0, 320, 0, 220)
    MainFrame.Position = UDim2.new(0, 8, 0, 70)
    MainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    MainFrame.BorderSizePixel = 0
    MainFrame.Active = true
    MainFrame.Draggable = true
    MainFrame.Parent = Gui
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 10)
    corner.Parent = MainFrame
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(60, 60, 80)
    stroke.Parent = MainFrame

    -- شريط العنوان
    local title = Instance.new("TextLabel")
    title.Size = UDim2.new(1, -80, 0, 26)
    title.Position = UDim2.new(0, 8, 0, 4)
    title.BackgroundTransparency = 1
    title.Text = "VANTA Logger"
    title.TextColor3 = Color3.fromRGB(240, 210, 120)
    title.TextSize = 14
    title.Font = Enum.Font.GothamBold
    title.TextXAlignment = Enum.TextXAlignment.Left
    title.Parent = MainFrame

    -- زر النسخ
    CopyButton = Instance.new("TextButton")
    CopyButton.Size = UDim2.new(0, 50, 0, 22)
    CopyButton.Position = UDim2.new(1, -58, 0, 4)
    CopyButton.Text = "COPY"
    CopyButton.TextColor3 = Color3.fromRGB(20, 20, 26)
    CopyButton.BackgroundColor3 = Color3.fromRGB(220, 190, 110)
    CopyButton.TextSize = 11
    CopyButton.Font = Enum.Font.GothamBold
    CopyButton.Parent = MainFrame
    local c2 = Instance.new("UICorner")
    c2.CornerRadius = UDim.new(0, 6)
    c2.Parent = CopyButton

    -- زر الإخفاء
    HideButton = Instance.new("TextButton")
    HideButton.Size = UDim2.new(0, 24, 0, 22)
    HideButton.Position = UDim2.new(1, -28, 0, 4)
    HideButton.Text = "—"
    HideButton.TextColor3 = Color3.fromRGB(200, 200, 210)
    HideButton.BackgroundColor3 = Color3.fromRGB(40, 40, 55)
    HideButton.TextSize = 14
    HideButton.Parent = MainFrame
    local c3 = Instance.new("UICorner")
    c3.CornerRadius = UDim.new(0, 6)
    c3.Parent = HideButton

    -- منطقة السجل
    LogScroller = Instance.new("ScrollingFrame")
    LogScroller.Size = UDim2.new(1, -16, 1, -64)
    LogScroller.Position = UDim2.new(0, 8, 0, 32)
    LogScroller.BackgroundColor3 = Color3.fromRGB(14, 14, 18)
    LogScroller.BorderSizePixel = 0
    LogScroller.CanvasSize = UDim2.new(0, 0, 0, 0)
    LogScroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
    LogScroller.ScrollBarThickness = 4
    LogScroller.Parent = MainFrame
    local c4 = Instance.new("UICorner")
    c4.CornerRadius = UDim.new(0, 6)
    c4.Parent = LogScroller

    LogLayout = Instance.new("UIListLayout")
    LogLayout.Padding = UDim.new(0, 2)
    LogLayout.SortOrder = Enum.SortOrder.LayoutOrder
    LogLayout.Parent = LogScroller

    -- زر الأيقونة (لإظهار النافذة بعد الإخفاء)
    ToggleButton = Instance.new("TextButton")
    ToggleButton.Size = UDim2.new(0, 44, 0, 44)
    ToggleButton.Position = UDim2.new(0, 8, 0, 8)
    ToggleButton.Text = "V"
    ToggleButton.TextColor3 = Color3.fromRGB(240, 210, 120)
    ToggleButton.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
    ToggleButton.TextSize = 18
    ToggleButton.Font = Enum.Font.GothamBold
    ToggleButton.Visible = false
    ToggleButton.Parent = Gui
    local c5 = Instance.new("UICorner")
    c5.CornerRadius = UDim.new(0, 22)
    c5.Parent = ToggleButton

    -- أحداث النسخ
    CopyButton.MouseButton1Click:Connect(function()
        local text = table.concat(Logs, "\n")
        if setclipboard then
            setclipboard(text)
        elseif toclipboard then
            toclipboard(text)
        end
        CopyButton.Text = "✓"
        task.wait(1)
        CopyButton.Text = "COPY"
    end)

    -- حدث الإخفاء
    HideButton.MouseButton1Click:Connect(function()
        Hidden = true
        MainFrame.Visible = false
        ToggleButton.Visible = true
    end)

    -- حدث إظهار النافذة
    ToggleButton.MouseButton1Click:Connect(function()
        Hidden = false
        MainFrame.Visible = true
        ToggleButton.Visible = false
    end)
end

-- ===== التشغيل =====
buildUI()
hookAll()

-- إشعار
addLog("VantaLogger", { "ready" }, "SYS")
