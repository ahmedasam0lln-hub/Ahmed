-- AutoChop by VANTA
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local LP = Players.LocalPlayer
local TreeChop = RS:WaitForChild("EggGame"):WaitForChild("Remotes"):WaitForChild("TreeChop")

local running = false
local interval = 0.75

local function getChar() return LP.Character end

local function equipAxe()
    local char = getChar()
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if tool then return end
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
                if part then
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
                end
            end
        end
    end
end)

local pg = LP:WaitForChild("PlayerGui")
local sg = Instance.new("ScreenGui")
sg.Name = "VantaChop"
sg.ResetOnSpawn = false
sg.IgnoreGuiInset = true
sg.Parent = pg

local btn = Instance.new("TextButton")
btn.Size = UDim2.fromOffset(60, 60)
btn.Position = UDim2.new(0, 8, 0.5, 0)
btn.Text = "CHOP"
btn.TextScaled = true
btn.BackgroundColor3 = Color3.fromRGB(30, 30, 40)
btn.TextColor3 = Color3.fromRGB(240, 200, 90)
btn.Parent = sg

btn.MouseButton1Click:Connect(function()
    running = not running
    btn.Text = running and "STOP" or "CHOP"
end)
