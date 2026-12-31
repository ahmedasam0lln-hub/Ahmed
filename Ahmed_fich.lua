-- VantaLog v5 — namecall + index hooks, CLR, robust copy
local Players = game:GetService("Players")
local LP = Players.LocalPlayer
local PG = LP:WaitForChild("PlayerGui")

local Logs = {}
local MAX = 500
local Scroller, Layout, CopyBtn, ClrBtn, HideBtn, ToggleBtn, Frame, CountLbl

local function ser(v, d, seen)
    d = d or 0
    if d > 4 then return "..." end
    local t = type(v)
    if t == "nil" then return "nil" end
    if t == "boolean" or t == "number" then return tostring(v) end
    if t == "string" then return string.format("%q", v) end
    if typeof(v) == "Instance" then
        local ok, n = pcall(function() return v:GetFullName() end)
        return ok and n or "Instance"
    end
    if typeof(v) == "EnumItem" then return tostring(v.EnumType).."."..v.Name end
    if t == "table" then
        seen = seen or {}
        if seen[v] then return "{...}" end
        seen[v] = true
        local out = {}
        for k, val in pairs(v) do
            local ks = (type(k) == "string") and k or ("["..tostring(k).."]")
            out[#out+1] = ks.."="..ser(val, d+1, seen)
            if #out > 18 then break end
        end
        seen[v] = nil
        return "{"..table.concat(out, ", ").."}"
    end
    local ok, s = pcall(tostring, v)
    return ok and s or "?"
end

local function addLine(line)
    table.insert(Logs, line)
    if #Logs > MAX then table.remove(Logs, 1) end
    if Scroller then
        local l = Instance.new("TextLabel")
        l.Size = UDim2.new(1, -8, 0, 0)
        l.AutomaticSize = Enum.AutomaticSize.Y
        l.BackgroundTransparency = 1
        l.Text = line
        l.TextColor3 = Color3.fromRGB(215,215,225)
        l.TextSize = 11
        l.Font = Enum.Font.Code
        l.TextWrapped = true
        l.TextXAlignment = Enum.TextXAlignment.Left
        l.Parent = Scroller
        local n = 0
        for _, c in ipairs(Scroller:GetChildren()) do
            if c:IsA("TextLabel") then n = n + 1 end
        end
        while n > MAX do
            for _, c in ipairs(Scroller:GetChildren()) do
                if c:IsA("TextLabel") then c:Destroy() break end
            end
            n = n - 1
        end
        Scroller.CanvasSize = UDim2.new(0, 0, 0, Layout.AbsoluteContentSize.Y)
        if CountLbl then CountLbl.Text = tostring(#Logs).." events" end
    end
end

local function processCall(method, inst, args)
    local ok, name = pcall(function() return inst:GetFullName() end)
    if not ok then name = "?" end
    if string.find(name, "UserGenerated.Analytics", 1, true)
        or string.find(name, "OPstatsRemote", 1, true) then
        return
    end
    local parts = {}
    for i = 1, args.n do parts[i] = ser(args[i]) end
    addLine("["..method.."] "..name.."("..table.concat(parts, ", ")..")")
end

local function processReturn(inst, res)
    local ok, name = pcall(function() return inst:GetFullName() end)
    if not ok then return end
    if string.find(name, "UserGenerated.Analytics", 1, true) then return end
    local parts = {}
    for i = 1, res.n do parts[i] = ser(res[i]) end
    addLine("[RET] "..name.." -> "..table.concat(parts, ", "))
end

local function wrapMethod(inst, method, fn)
    return function(...)
        local a = table.pack(...)
        local realInst = a[1] or inst
        local rest = table.pack(table.unpack(a, 2, a.n))
        if typeof(realInst) == "Instance" then
            task.defer(processCall, method, realInst, rest)
        end
        if method == "InvokeServer" then
            local res = table.pack(fn(...))
            if typeof(realInst) == "Instance" then
                task.defer(processReturn, realInst, res)
            end
            return table.unpack(res, 1, res.n)
        end
        return fn(...)
    end
end

local oldNamecall
oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
    local m = getnamecallmethod()
    if m == "FireServer" or m == "InvokeServer" then
        local args = table.pack(...)
        task.defer(processCall, m, self, args)
    end
    if m == "InvokeServer" then
        local res = table.pack(oldNamecall(self, ...))
        task.defer(processReturn, self, res)
        return table.unpack(res, 1, res.n)
    end
    return oldNamecall(self, ...)
end)

local oldIndex
oldIndex = hookmetamethod(game, "__index", function(self, key)
    local val = oldIndex(self, key)
    if type(key) == "string" and (key == "FireServer" or key == "InvokeServer") and typeof(self) == "Instance" then
        local ok, isRemote = pcall(function()
            return self:IsA("RemoteEvent") or self:IsA("RemoteFunction") or self:IsA("UnreliableRemoteEvent")
        end)
        if ok and isRemote and type(val) == "function" then
            return wrapMethod(self, key, val)
        end
    end
    return val
end)

local SG = Instance.new("ScreenGui")
SG.Name = "VantaLog"
SG.ResetOnSpawn = false
SG.IgnoreGuiInset = true
SG.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
SG.Parent = PG

Frame = Instance.new("Frame")
Frame.Size = UDim2.new(0, 360, 0, 240)
Frame.Position = UDim2.new(0, 8, 0, 60)
Frame.BackgroundColor3 = Color3.fromRGB(20,20,26)
Frame.BorderSizePixel = 0
Frame.Active = true
Frame.Draggable = true
Frame.Parent = SG
local c1 = Instance.new("UICorner"); c1.CornerRadius = UDim.new(0,10); c1.Parent = Frame
local st = Instance.new("UIStroke"); st.Color = Color3.fromRGB(60,60,80); st.Parent = Frame

local title = Instance.new("TextLabel")
title.Size = UDim2.new(0, 120, 0, 26)
title.Position = UDim2.new(0, 10, 0, 4)
title.BackgroundTransparency = 1
title.Text = "VANTA LOG"
title.TextColor3 = Color3.fromRGB(240,210,120)
title.TextSize = 14
title.Font = Enum.Font.GothamBold
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = Frame

CountLbl = Instance.new("TextLabel")
CountLbl.Size = UDim2.new(0, 120, 0, 14)
CountLbl.Position = UDim2.new(0, 10, 0, 26)
CountLbl.BackgroundTransparency = 1
CountLbl.Text = "0 events"
CountLbl.TextColor3 = Color3.fromRGB(140,140,158)
CountLbl.TextSize = 10
CountLbl.TextXAlignment = Enum.TextXAlignment.Left
CountLbl.Parent = Frame

CopyBtn = Instance.new("TextButton")
CopyBtn.Size = UDim2.new(0, 58, 0, 26)
CopyBtn.Position = UDim2.new(1, -120, 0, 4)
CopyBtn.Text = "COPY"
CopyBtn.TextColor3 = Color3.fromRGB(20,20,26)
CopyBtn.BackgroundColor3 = Color3.fromRGB(220,190,110)
CopyBtn.TextSize = 12
CopyBtn.Font = Enum.Font.GothamBold
CopyBtn.Parent = Frame
local c2 = Instance.new("UICorner"); c2.CornerRadius = UDim.new(0,7); c2.Parent = CopyBtn

ClrBtn = Instance.new("TextButton")
ClrBtn.Size = UDim2.new(0, 40, 0, 26)
ClrBtn.Position = UDim2.new(1, -60, 0, 4)
ClrBtn.Text = "CLR"
ClrBtn.TextColor3 = Color3.fromRGB(210,210,220)
ClrBtn.BackgroundColor3 = Color3.fromRGB(40,40,55)
ClrBtn.TextSize = 12
ClrBtn.Font = Enum.Font.GothamBold
ClrBtn.Parent = Frame
local c2b = Instance.new("UICorner"); c2b.CornerRadius = UDim.new(0,7); c2b.Parent = ClrBtn

HideBtn = Instance.new("TextButton")
HideBtn.Size = UDim2.new(0, 26, 0, 26)
HideBtn.Position = UDim2.new(1, -30, 0, 4)
HideBtn.Text = "—"
HideBtn.TextColor3 = Color3.fromRGB(210,210,220)
HideBtn.BackgroundColor3 = Color3.fromRGB(40,40,55)
HideBtn.TextSize = 16
HideBtn.Parent = Frame
local c3 = Instance.new("UICorner"); c3.CornerRadius = UDim.new(0,7); c3.Parent = HideBtn

Scroller = Instance.new("ScrollingFrame")
Scroller.Size = UDim2.new(1, -16, 1, -48)
Scroller.Position = UDim2.new(0, 8, 0, 42)
Scroller.BackgroundColor3 = Color3.fromRGB(14,14,18)
Scroller.BorderSizePixel = 0
Scroller.CanvasSize = UDim2.new(0,0,0,0)
Scroller.AutomaticCanvasSize = Enum.AutomaticSize.Y
Scroller.ScrollBarThickness = 4
Scroller.Parent = Frame
local c4 = Instance.new("UICorner"); c4.CornerRadius = UDim.new(0,6); c4.Parent = Scroller

Layout = Instance.new("UIListLayout")
Layout.Padding = UDim.new(0,2)
Layout.SortOrder = Enum.SortOrder.LayoutOrder
Layout.Parent = Scroller

ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(0, 46, 0, 46)
ToggleBtn.Position = UDim2.new(0, 8, 0, 8)
ToggleBtn.Text = "V"
ToggleBtn.TextColor3 = Color3.fromRGB(240,210,120)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(20,20,26)
ToggleBtn.TextSize = 18
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.Visible = false
ToggleBtn.Parent = SG
local c5 = Instance.new("UICorner"); c5.CornerRadius = UDim.new(0,23); c5.Parent = ToggleBtn

CopyBtn.MouseButton1Click:Connect(function()
    local text = table.concat(Logs, "\n")
    local copied = false
    if setclipboard then
        local ok = pcall(setclipboard, text)
        copied = ok
    elseif toclipboard then
        local ok = pcall(toclipboard, text)
        copied = ok
    end
    if not copied and writefile then
        local ok = pcall(writefile, "vanta_log.txt", text)
        if ok then
            CopyBtn.Text = "FILE"
            task.wait(1.2)
            CopyBtn.Text = "COPY"
            return
        end
    end
    CopyBtn.Text = copied and ("✓ "..#Logs) or "NO CLIP"
    task.wait(1.2)
    CopyBtn.Text = "COPY"
end)

ClrBtn.MouseButton1Click:Connect(function()
    Logs = {}
    if Scroller then
        for _, c in ipairs(Scroller:GetChildren()) do
            if c:IsA("TextLabel") then c:Destroy() end
        end
        Scroller.CanvasSize = UDim2.new(0,0,0,0)
    end
    if CountLbl then CountLbl.Text = "0 events" end
    addLine("[SYS] cleared")
end)

HideBtn.MouseButton1Click:Connect(function()
    Frame.Visible = false
    ToggleBtn.Visible = true
end)

ToggleBtn.MouseButton1Click:Connect(function()
    Frame.Visible = true
    ToggleBtn.Visible = false
end)

addLine("[SYS] VantaLog v5 ready")
