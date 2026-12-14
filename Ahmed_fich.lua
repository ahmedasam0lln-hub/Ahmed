--[[
    Ahmed Essam | Northstar Shark Tracker (Full Updated)
    - يطابق الاسم في Name و Attributes و StringValue بمرونة
    - فحص خفيف بدون لاج + تتبع دقيق للعناصر المرصودة + Anti-AFK
]]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local GUI_NAME = "AhmedEssam_SingleQuestUI"
if PlayerGui:FindFirstChild(GUI_NAME) then
	PlayerGui[GUI_NAME]:Destroy()
end

local TargetConfig = {
	TargetName = "Northstar Shark",
	AntiAFK = true,
	IncludeWorkspace = true,
	WorkspaceMaxRadius = 140, -- نطاق قريب حول الشخصية لتجنب ثقل العالم الكامل
}

local State = {
	Running = true,
	DetectedCount = 0,
	LastRenderedText = "",
}

local activeTargets = setmetatable({}, { __mode = "k" })
local hookedContainers = setmetatable({}, { __mode = "k" })

local function normalize(s)
	return string.lower(tostring(s or "")):gsub("[%s_%-]", "")
end

local function hasTargetText(text)
	local normText = normalize(text)
	local normTarget = normalize(TargetConfig.TargetName)
	if normText == "" or normTarget == "" then
		return false
	end
	return string.find(normText, normTarget, 1, true) ~= nil
end

local function getAnchorPosition()
	local char = LocalPlayer.Character
	if not char then return nil end
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
	return hrp and hrp.Position or nil
end

local function isWithinWorkspaceRadius(obj)
	if not obj or not obj:IsDescendantOf(workspace) then
		return true
	end
	local anchor = getAnchorPosition()
	if not anchor then
		return false
	end

	local part = nil
	if obj:IsA("BasePart") then
		part = obj
	elseif obj:IsA("Model") then
		part = obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	elseif obj.Parent and obj.Parent:IsA("BasePart") then
		part = obj.Parent
	elseif obj.Parent and obj.Parent:IsA("Model") then
		part = obj.Parent.PrimaryPart or obj.Parent:FindFirstChildWhichIsA("BasePart", true)
	end

	if not part then
		return false
	end
	return (part.Position - anchor).Magnitude <= TargetConfig.WorkspaceMaxRadius
end

local function matchesTarget(obj)
	if not obj or not obj.Parent then
		return false
	end
	if obj:IsDescendantOf(PlayerGui) and obj.Name == GUI_NAME then
		return false
	end
	if not isWithinWorkspaceRadius(obj) then
		return false
	end

	local okName, nameVal = pcall(function() return tostring(obj.Name) end)
	if okName and hasTargetText(nameVal) then
		return true
	end

	if obj:IsA("ValueBase") and obj:IsA("StringValue") then
		local okStr, val = pcall(function() return tostring(obj.Value) end)
		if okStr and hasTargetText(val) then
			return true
		end
	end

	local okAttrs, attrs = pcall(function() return obj:GetAttributes() end)
	if okAttrs and type(attrs) == "table" then
		for attrKey, attrVal in pairs(attrs) do
			if hasTargetText(attrKey) or hasTargetText(attrVal) then
				return true
			end
		end
	end

	return false
end

local function getLocationLabel(obj)
	if not obj or not obj.Parent then return "غير معروف" end
	if obj:IsDescendantOf(workspace) then return "العالم" end
	local bag = LocalPlayer:FindFirstChild("Backpack")
	if bag and obj:IsDescendantOf(bag) then return "المخزون" end
	if LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character) then return "متسليحة" end
	return "اللاعب"
end

-- ============ الواجهة ============
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 250, 0, 108)
Card.Position = UDim2.new(0.5, -125, 0.20, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", Card).Color = Color3.fromRGB(56, 189, 248)

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -20, 0, 20)
Header.Position = UDim2.new(0, 10, 0, 6)
Header.BackgroundTransparency = 1
Header.Text = TargetConfig.TargetName
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.Gotham
Header.TextSize = 11
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -20, 0, 38)
StatusLbl.Position = UDim2.new(0, 10, 0, 26)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = TargetConfig.TargetName .. " (0)"
StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 11
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.TextWrapped = true
StatusLbl.Parent = Card

local RunBtn = Instance.new("TextButton")
RunBtn.Size = UDim2.new(1, -20, 0, 30)
RunBtn.Position = UDim2.new(0, 10, 0, 70)
RunBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
RunBtn.Text = "إيقاف"
RunBtn.TextColor3 = Color3.new(1, 1, 1)
RunBtn.Font = Enum.Font.GothamBold
RunBtn.TextSize = 13
RunBtn.Parent = Card
Instance.new("UICorner", RunBtn).CornerRadius = UDim.new(0, 8)

local function recountActive()
	local total = 0
	for obj in pairs(activeTargets) do
		if typeof(obj) == "Instance" and obj.Parent ~= nil and isWithinWorkspaceRadius(obj) then
			total += 1
		else
			activeTargets[obj] = nil
		end
	end
	State.DetectedCount = total
	return total
end

local function updateStatusLabel(extraNote)
	local total = recountActive()
	local base = string.format("%s (%d)", TargetConfig.TargetName, total)
	local nextText = extraNote and (base .. "\n" .. extraNote) or base
	if nextText == State.LastRenderedText then return end
	State.LastRenderedText = nextText
	StatusLbl.Text = nextText
	StatusLbl.TextColor3 = total > 0 and Color3.fromRGB(52, 211, 153) or Color3.fromRGB(56, 189, 248)
end

local function handleAddedObject(obj)
	if not State.Running then return end
	if matchesTarget(obj) and not activeTargets[obj] then
		activeTargets[obj] = true
		local loc = getLocationLabel(obj)
		print(string.format("[AhmedEssam] ✅ %s | %s | %s", tostring(obj.Name), obj.ClassName, loc))
		updateStatusLabel("تم الرصد: " .. loc)
	end
end

local function handleRemovedObject(obj)
	if activeTargets[obj] then
		activeTargets[obj] = nil
		updateStatusLabel(State.Running and "مراقبة نشطة" or "متوقف")
	end
end

local function scanAndHookContainer(container)
	if not container or hookedContainers[container] then return end
	hookedContainers[container] = true

	pcall(function()
		for _, d in ipairs(container:GetDescendants()) do
			if matchesTarget(d) and not activeTargets[d] then
				activeTargets[d] = true
				print(string.format("[AhmedEssam] ✅ %s | %s | %s", tostring(d.Name), d.ClassName, getLocationLabel(d)))
			end
		end
	end)

	container.DescendantAdded:Connect(handleAddedObject)
	container.DescendantRemoving:Connect(handleRemovedObject)
end

task.spawn(function()
	if TargetConfig.IncludeWorkspace then
		scanAndHookContainer(workspace)
	end

	local bag = LocalPlayer:FindFirstChild("Backpack") or LocalPlayer:WaitForChild("Backpack", 10)
	if bag then
		scanAndHookContainer(bag)
	end

	if LocalPlayer.Character then
		scanAndHookContainer(LocalPlayer.Character)
	end

	updateStatusLabel(recountActive() > 0 and "مرصود حالياً" or "مراقبة نشطة")
end)

LocalPlayer.ChildAdded:Connect(function(child)
	if child.Name == "Backpack" then
		scanAndHookContainer(child)
		updateStatusLabel()
	end
end)

LocalPlayer.CharacterAdded:Connect(function(char)
	task.wait(0.5)
	scanAndHookContainer(char)
	updateStatusLabel()
end)

LocalPlayer.Idled:Connect(function()
	if TargetConfig.AntiAFK and State.Running then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end
end)

RunBtn.MouseButton1Click:Connect(function()
	State.Running = not State.Running
	RunBtn.Text = State.Running and "إيقاف" or "اشتغل"
	RunBtn.BackgroundColor3 = State.Running and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(16, 185, 129)
	updateStatusLabel(State.Running and "مراقبة نشطة" or "متوقف")
end)
