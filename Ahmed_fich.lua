--[[
    Ahmed Essam | Northstar Relic Locator
    - يبحث عن Northstar Relic بمرونة (Name / StringValue / Attributes)
    - يحدد مكانها بدقة (المخزون / متسليحة / العالم + المسافة)
    - يضيف Highlight + خط توجيه + اسم عائم إذا كانت ظاهرة في العالم
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local GUI_NAME = "AhmedEssam_RelicLocatorUI"
local HL_NAME = "AhmedEssam_RelicHighlight"

if getgenv and getgenv().NorthstarRelicCleanup then
	pcall(getgenv().NorthstarRelicCleanup)
end

if PlayerGui:FindFirstChild(GUI_NAME) then
	PlayerGui[GUI_NAME]:Destroy()
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Highlight") and d.Name == HL_NAME then
		d:Destroy()
	end
end

local Config = {
	TargetLabel = "Northstar Relic",
	ScanInterval = 1.2,
	IncludeReplicatedStorage = false, -- فعّلها لو حابب تشيك على ReplicatedStorage (ممكن تكون أبطأ شوية)
}

local State = {
	Running = true,
	FoundCount = 0,
	LocationText = "لم يُعثر عليها بعد",
	TrackedWorldObj = nil,
	TrackedPart = nil,
	CurrentHighlight = nil,
}

local function normalize(s)
	return string.lower(tostring(s or "")):gsub("[%s_%-%(%)%[%]]", "")
end

local function hasRelicText(text)
	local n = normalize(text)
	if n == "" then return false end
	return string.find(n, "northstarrelic", 1, true) ~= nil
		or (string.find(n, "northstar", 1, true) ~= nil and string.find(n, "relic", 1, true) ~= nil)
end

local function matchesRelic(obj)
	if not obj or not obj.Parent then return false end
	if obj:IsDescendantOf(PlayerGui) and obj.Name == GUI_NAME then return false end

	local okName, nameVal = pcall(function() return tostring(obj.Name) end)
	if okName and hasRelicText(nameVal) then
		return true
	end

	if obj:IsA("StringValue") then
		local okStr, strVal = pcall(function() return tostring(obj.Value) end)
		if okStr and hasRelicText(strVal) then
			return true
		end
	end

	local okAttrs, attrs = pcall(function() return obj:GetAttributes() end)
	if okAttrs and type(attrs) == "table" then
		for k, v in pairs(attrs) do
			if hasRelicText(k) or hasRelicText(v) then
				return true
			end
		end
	end

	return false
end

local function getPartFromObj(obj)
	if not obj or not obj.Parent then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	if obj.Parent and obj.Parent:IsA("BasePart") then return obj.Parent end
	if obj.Parent and obj.Parent:IsA("Model") then
		return obj.Parent.PrimaryPart or obj.Parent:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function getDistanceText(part)
	local char = LocalPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if hrp and part then
		local dist = math.floor((part.Position - hrp.Position).Magnitude)
		return string.format(" (%d studs)", dist)
	end
	return ""
end

local function getDetailedLocation(obj, part)
	if not obj then return "غير معروف" end
	local bag = LocalPlayer:FindFirstChild("Backpack")
	if bag and obj:IsDescendantOf(bag) then
		return "المخزون (Backpack)"
	end
	if LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character) then
		return "متسليحة في يدك / الشخصية"
	end
	if obj:IsDescendantOf(PlayerGui) then
		return "واجهة اللاعب (PlayerGui)"
	end
	if obj:IsDescendantOf(workspace) then
		local parentName = (obj.Parent and obj.Parent ~= workspace) and (" داخل " .. obj.Parent.Name) or ""
		return "العالم (Workspace)" .. parentName .. getDistanceText(part)
	end
	if obj:IsDescendantOf(ReplicatedStorage) then
		return "ReplicatedStorage (غير مفعّلة في العالم)"
	end
	return obj:GetFullName()
end

-- ============ عناصر التوجيه المرئية ============
local line = Drawing.new("Line")
line.Visible = false
line.Color = Color3.fromRGB(56, 189, 248)
line.Thickness = 2
line.Transparency = 1

local tagText = Drawing.new("Text")
tagText.Visible = false
tagText.Color = Color3.fromRGB(250, 204, 21)
tagText.Size = 15
tagText.Center = true
tagText.Outline = true
tagText.OutlineColor = Color3.fromRGB(0, 0, 0)

local function clearVisuals()
	if State.CurrentHighlight then
		State.CurrentHighlight:Destroy()
		State.CurrentHighlight = nil
	end
	State.TrackedWorldObj = nil
	State.TrackedPart = nil
	line.Visible = false
	tagText.Visible = false
end

local function attachWorldVisuals(obj, part)
	if State.TrackedWorldObj == obj and State.CurrentHighlight and State.CurrentHighlight.Parent then
		State.TrackedPart = part
		return
	end
	clearVisuals()
	if not obj or not part then return end

	local hl = Instance.new("Highlight")
	hl.Name = HL_NAME
	hl.FillColor = Color3.fromRGB(56, 189, 248)
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.FillTransparency = 0.35
	hl.OutlineTransparency = 0
	hl.Parent = obj

	State.CurrentHighlight = hl
	State.TrackedWorldObj = obj
	State.TrackedPart = part
end

-- ============ الواجهة ============
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 290, 0, 136)
Card.Position = UDim2.new(0.5, -145, 0.14, 0)
Card.BackgroundColor3 = Color3.fromRGB(15, 19, 28)
Card.BorderSizePixel = 0
Card.Active = true
Card.Draggable = true
Card.Parent = ScreenGui
Instance.new("UICorner", Card).CornerRadius = UDim.new(0, 12)
Instance.new("UIStroke", Card).Color = Color3.fromRGB(56, 189, 248)

local Header = Instance.new("TextLabel")
Header.Size = UDim2.new(1, -20, 0, 22)
Header.Position = UDim2.new(0, 10, 0, 6)
Header.BackgroundTransparency = 1
Header.Text = Config.TargetLabel .. " | كاشف المكان"
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.GothamBold
Header.TextSize = 12
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local CountLbl = Instance.new("TextLabel")
CountLbl.Size = UDim2.new(1, -20, 0, 20)
CountLbl.Position = UDim2.new(0, 10, 0, 28)
CountLbl.BackgroundTransparency = 1
CountLbl.Text = "العدد المرصود: 0"
CountLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
CountLbl.Font = Enum.Font.Gotham
CountLbl.TextSize = 11
CountLbl.TextXAlignment = Enum.TextXAlignment.Left
CountLbl.Parent = Card

local LocLbl = Instance.new("TextLabel")
LocLbl.Size = UDim2.new(1, -20, 0, 42)
LocLbl.Position = UDim2.new(0, 10, 0, 48)
LocLbl.BackgroundTransparency = 1
LocLbl.Text = "المكان: جاري البحث..."
LocLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
LocLbl.Font = Enum.Font.Gotham
LocLbl.TextSize = 11
LocLbl.TextXAlignment = Enum.TextXAlignment.Left
LocLbl.TextYAlignment = Enum.TextYAlignment.Top
LocLbl.TextWrapped = true
LocLbl.Parent = Card

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -20, 0, 30)
ToggleBtn.Position = UDim2.new(0, 10, 0, 96)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
ToggleBtn.Text = "إيقاف البحث"
ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 12
ToggleBtn.Parent = Card
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)

-- ============ منطق البحث ============
local function scanForRelic()
	local roots = {
		LocalPlayer:FindFirstChild("Backpack"),
		LocalPlayer.Character,
		PlayerGui,
		workspace,
	}
	if Config.IncludeReplicatedStorage then
		table.insert(roots, ReplicatedStorage)
	end

	local matches = {}
	local seen = setmetatable({}, { __mode = "k" })

	for _, root in ipairs(roots) do
		if root then
			pcall(function()
				for _, desc in ipairs(root:GetDescendants()) do
					if not seen[desc] and matchesRelic(desc) then
						seen[desc] = true
						local part = getPartFromObj(desc)
						table.insert(matches, {
							obj = desc,
							part = part,
							loc = getDetailedLocation(desc, part),
						})
					end
				end
			end)
		end
	end

	State.FoundCount = #matches
	CountLbl.Text = "العدد المرصود: " .. tostring(State.FoundCount)

	if #matches > 0 then
		local first = matches[1]
		State.LocationText = first.loc
		LocLbl.Text = "المكان: " .. first.loc
		LocLbl.TextColor3 = Color3.fromRGB(52, 211, 153)

		if first.obj:IsDescendantOf(workspace) and first.part then
			attachWorldVisuals(first.obj, first.part)
		else
			clearVisuals()
		end

		print(string.format("[Northstar Relic] لُقيت (%d) -> %s | المسار: %s", #matches, first.loc, first.obj:GetFullName()))
	else
		State.LocationText = "غير موجودة حالياً في الكلاينت"
		LocLbl.Text = "المكان: غير موجودة حالياً في الكلاينت"
		LocLbl.TextColor3 = Color3.fromRGB(251, 191, 36)
		clearVisuals()
	end
end

-- ============ تشغيل وتحديث ============
local renderConn = RunService.RenderStepped:Connect(function()
	local part = State.TrackedPart
	local obj = State.TrackedWorldObj
	if not State.Running or not obj or not obj.Parent or not part or not part.Parent then
		line.Visible = false
		tagText.Visible = false
		return
	end

	local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
	if onScreen and screenPos.Z > 0 then
		line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
		line.To = Vector2.new(screenPos.X, screenPos.Y)
		line.Visible = true

		tagText.Text = Config.TargetLabel .. getDistanceText(part)
		tagText.Position = Vector2.new(screenPos.X, screenPos.Y - 20)
		tagText.Visible = true
	else
		line.Visible = false
		tagText.Visible = false
	end
end)

task.spawn(function()
	while true do
		if State.Running then
			pcall(scanForRelic)
		end
		task.wait(Config.ScanInterval)
	end
end)

ToggleBtn.MouseButton1Click:Connect(function()
	State.Running = not State.Running
	ToggleBtn.Text = State.Running and "إيقاف البحث" or "تشغيل البحث"
	ToggleBtn.BackgroundColor3 = State.Running and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(16, 185, 129)
	if not State.Running then
		clearVisuals()
		LocLbl.Text = "المكان: البحث متوقف"
		LocLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	else
		pcall(scanForRelic)
	end
end)

if getgenv then
	getgenv().NorthstarRelicCleanup = function()
		State.Running = false
		if renderConn then renderConn:Disconnect() end
		clearVisuals()
		if line then pcall(function() line:Remove() end) end
		if tagText then pcall(function() tagText:Remove() end) end
		if ScreenGui then ScreenGui:Destroy() end
	end
end
