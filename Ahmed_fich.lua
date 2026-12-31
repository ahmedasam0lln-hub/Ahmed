-- VANTA Logger + AutoChop v2
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")
local TreeChop = RS:WaitForChild("EggGame"):WaitForChild("Remotes"):WaitForChild("TreeChop")

local Logs = {}
local MAX_LOGS = 400
local running = false
local interval = 0.75
local LogScroller, LogLayout, CopyBtn, ChopBtn, HideBtn, ToggleBtn, MainFrame, Status

local function ser(v, depth, seen)
    depth = depth or 0
    if depth > 4 then return "..." end
    local t = type(v)
    if t == "nil" then return "nil" end
    if t == "boolean" or t == "number" then return tostring(v) end
    if t == "string" then return string.format("%q", v) end
    if typeof(v) == "Instance" then return v:GetFullName() end
    if typeof(v) == "EnumItem" then return tostring(v.EnumType).."."..v.Name end
    if t == "table" then
        seen = seen or {}
        if seen[v] then return "{...}" end
        seen[v] = true
        local out = {}
        for k, val in pairs(v) do
            local ks = (type(k) == "string") and k or ("["..tostring(k).."]")
            out[#out+1] = ks.."="..ser(val, depth+1, seen)
            if #out > 20 then break end
        end
        seen[v] = nil
        return "{"..table.concat(out, ", ").."}"
    end
    local ok, s = pcall(tostring, v)
    return ok and s or "?"
end

local function addLog(name, args, kind)
    local parts = {}
    for i = 1, #args do parts[i] = ser(args[i]) end
    local line = ("[%s] %s(%s)"):format(kind or "FIRE", name, table.concat(parts, ", "))
    table.insert(Logs, line)
    if #Logs > MAX_LOGS then table.remove(Logs, 1) end
    if LogScroller then
        local lbl = Instance.new("TextLabel")
        lbl.Size = UDim2.new(1, -8, 0, 0)
        lbl.AutomaticSize = Enum.AutomaticSize.Y
        lbl.BackgroundTransparency = 1
        lbl.Text = line
        lbl.TextColor3 = Color3.fromRGB(220,220,230)
        lbl.TextSize = 11
        lbl.Font = Enum.Font.Code
        lbl.TextWrapped = true
        lbl.TextXAlignment = Enum.TextXAlignment.Left
        lbl.Parent = LogScroller
        local labels = {}
        for _, c in ipairs(LogScroller:GetChildren()) do
            if c:IsA("TextLabel") then labels[#labels+1] = c end
        end
        while #labels > MAX_LOGS do
            local old = table.remove(labels, 1)
            if old then old:Destroy() end
        end
        LogScroller.CanvasSize = UDim2.new(0, 0, 0, LogLayout.AbsoluteContentSize.Y)
        LogScroller.CanvasPosition = Vector2.new(0, math.huge)
    end
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local method = getnamecallmethod()
    if (method == "FireServer" or method == "InvokeServer") and typeof(self) == "Instance" then
        local args = {...}
        local kind = (method == "InvokeServer") and "INVOKE" or "FIRE"
        pcall(addLog, self:GetFullName(), args, kind)
    end
    return oldNamecall(self, ...)
end)

local function getChar() return LP.Character end

local function equipAxe()
    local char = getChar()
    if not char then return end
    if char:FindFirstChildOfClass("Tool") then return end
    local bp = LP:FindFirstChild("Backpack")
    if not bp then return end
    for _, t in ipairs(bp:GetChildren()) do
        if t:IsA("Tool") and string.find(string.lower(t.Name), "axe", 1, true) then
            local hum = char:FindFirstChildOfClass("Humanoid")
            if hum then hum:EquipTool(t) end
            return
        end
    end
end

local function findTree()
    local char = getChar()
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return nil end
    local lobby = workspace:FindFirstChild("Lobby")
    local zones = lobby and lobby:FindFirstChild("TreeZones")
    if not zones then return nil end
    local best, bestDist = nil, math.huge
    for _, zone in ipairs(zones:GetChildren()) do
        local trees = zone:FindFirstChild("Trees")
        if trees then
            for _, tree in ipairs(trees:GetChildren()) do
                local part = tree:IsA("BasePart") and tree or tree:FindFirstChildWhichIsA("BasePart", true)
                if part and part.Parent then
                    local d = (part.Position - root.Position).Magnitude
                    if d < bestDist then
                        bestDist = d
                        best = { tree = tree, part = part }
                    end
                end
            end
        end
    end
    return best
end

task.spawn(function()
    while true do
        task.wait(interval)
        if running then
            local char = getChar()
            if char then
                equipAxe()
                local found = findTree()
                if found then
                    local root = char:FindFirstChild("HumanoidRootPart")
                    if root and (found.part.Position - root.Position).Magnitude > 7 then
                        root.CFrame = CFrame.new(found.part.Position + Vector3.new(4, 2, 0), found.part.Position)
                    end
                    TreeChop:FireServer(found.tree)
                    if Status then Status.Text = "Chopping: "..found.tree.Name end
                else
                    if Status then Status.Text = "No tree found" end
                end
            end
        end
    end
end)

local SG = Instance.new("ScreenGui")
SG.Name = "VantaLogger"
SG.ResetOnSpawn = false
SG.IgnoreGuiInset = true
SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
SG.Parent = PG

MainFrame = Instance.new("Frame")
MainFrame.Size = UDim2.new(0, 340, 0, 240)
MainFrame.Position = UDim2.new(0, 8, 0, 70)
MainFrame.BackgroundColor3 = Color3.fromRGB(20,20,26)
MainFrame.BorderSizePixel = 0
MainFrame.Active = true
MainFrame.Draggable = true
MainFrame.Parent = SG
local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(0,10); c1.Parent = MainFrame
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(60,60,80); st.Parent = MainFrame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -170, 0, 26)
title.Position = UDim2.new(0, 8, 0, 4)
title.BackgroundTransparency = 1
title.Text = "VANTA Logger"
title.TextColor3 = Color3.fromRGB(240,210,120)
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = MainFrame

CopyBtn = Instance.new("TextButton")
CopyBtn.Size = UDim2.new(0, 50, 0, 22)
CopyBtn.Position = UDim2.new(1, -136, 0, 4)
CopyBtn.Text = "COPY"
CopyBtn.TextColor3 = Color3.fromRGB(20,20,26)
CopyBtn.BackgroundColor3 = Color3.fromRGB(220,190,110)
CopyBtn.TextSize = 11
CopyBtn.Font = Enum.Font.GothamBold
CopyBtn.Parent = MainFrame
local c2 = Instance.new("UICorner"); c2.CornerRadius = UDim.new(0,6); c2.Parent = CopyBtn

ChopBtn = Instance.new("TextButton")
ChopBtn.Size = UDim2.new(0, 70, 0, 22)
ChopBtn.Position = UDim2.new(1, -80, 0, 4)
ChopBtn.Text = "CHOP"
ChopBtn.TextColor3 = Color3.fromRGB(20,20,26)
ChopBtn.BackgroundColor3 = Color3.fromRGB(90,200,130)
ChopBtn.TextSize = 11
ChopBtn.Font = Enum.Font.GothamBold
ChopBtn.Parent = MainFrame
local c3 = Instance.new("UICorner"); c3.CornerRadius = UDim.new(0,6); c3.Parent = ChopBtn

HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 24, 0, 22)
HideBtn.Position = UDim2.new(1, -26, 0, 4)
HideBtn.Text = "—"
HideBtn.TextColor3 = Color3.fromRGB(200,200,210)
HideBtn.BackgroundColor3 = Color3.fromRGB(40,40,55)
HideBtn.TextSize = 14
HideBtn.Parent = MainFrame
local c4 = Instance.new("UICorner"); c4.CornerRadius = UDim.new(0,6); c4.Parent = HideBtn

Status = Instance.new("TextLabel")
Status.Size = UDim2.new(1, -16, 0, 18)
Status.Position = UDim2.new(0, 8, 0, 28)
Status.BackgroundTransparency = 1
Status.Text = "Idle"
Status.TextColor3 = Color3.fromRGB(140,140,158)
Status.TextSize = 10
Status.TextXAlignment = Enum.TextXAlignment.Left
Status.Parent = MainFrame

LogScroller = Instance.new("ScrollingFrame")
LogScroller.Size = UDim2.new(1, -16, 1, -80)
LogScroller.Position = UDim2.new(0, 8, 0, 48)
LogScroller.BackgroundColor3 = Color3.fromRGB(14,14,18)
LogScroller.BorderSizePixel = 0
LogScroller.CanvasSize = UDim2.new(0,0,0,0)
LogScroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
LogScroller.ScrollBarThickness = 4
LogScroller.Parent = MainFrame
local c5 = Instance.new("UICorner"); c5.CornerRadius = UDim.new(0,6); c5.Parent = LogScroller

LogLayout = Instance.new("UIListLayout")
LogLayout.Padding = UDim.new(0,2)
LogLayout.SortOrder = Enum.SortOrder.LayoutOrder
LogLayout.Parent = LogScroller

ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 44, 0, 44)
ToggleBtn.Position = UDim2.new(0, 8, 0, 8)
ToggleBtn.Text = "V"
ToggleBtn.TextColor3 = Color3.fromRGB(240,210,120)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(20,20,26)
ToggleBtn.TextSize = 18
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.Visible = false
ToggleBtn.Parent = SG
local c6 = Instance.new("UICorner"); c6.CornerRadius = UDim.new(0,22); c6.Parent = ToggleBtn

CopyBtn.MouseButton1Click:Connect(function()
    local text = table.concat(Logs, "\n")
    if setclipboard then setclipboard(text) elseif toclipboard then toclipboard(text) end
    CopyBtn.Text = "✓"
    task.wait(1)
    CopyBtn.Text = "COPY"
end)

ChopBtn.MouseButton1Click:Connect(function()
    running = not running
    ChopBtn.Text = running and "STOP" or "CHOP"
    ChopBtn.BackgroundColor3 = running and Color3.fromRGB(220,90,90) or Color3.fromRGB(90,200,130)
    if not running and Status then Status.Text = "Idle" end
end)

HideBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = false
    ToggleBtn.Visible = true
end)

ToggleBtn.MouseButton1Click:Connect(function()
    MainFrame.Visible = true
    ToggleBtn.Visible = false
end)

addLog("VantaLogger", {"ready"}, "SYS")
