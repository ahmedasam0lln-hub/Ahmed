--[[
    Ahmed Essam | Above the Clouds Hang Glider Rings Script (Fisch)
    - يبحث عن Hang Glider ويمسكه ويفعّله تلقائياً عند التشغيل/المرور
    - انتقال للقمة (628, 327, -2051) أو السحابة (1450, 2600, -1725)
    - تتبع ومرور متتابع على الحلقات الظاهرة بالشراع + Anti-AFK
]]

local Players = game:GetService("Players")
local VirtualUser = game:GetService("VirtualUser")
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local GUI_NAME = "AhmedEssam_GliderRingsUI"
if getgenv and getgenv().GliderRingsCleanup then
	pcall(getgenv().GliderRingsCleanup)
end
if PlayerGui:FindFirstChild(GUI_NAME) then
	PlayerGui[GUI_NAME]:Destroy()
end

local Coords = {
	BaseCliff = Vector3.new(690, 135, -1693),
	StartPeak = Vector3.new(628, 327, -2051),
	AboveClouds = Vector3.new(1450, 2600, -1725),
}

local Config = {
	AntiAFK = true,
	AutoEquipGlider = true,
	RingStepDelay = 0.28,
	MaxRingDistance = 900,
}

local State = {
	AutoRings = false,
	Visited = setmetatable({}, { __mode = "k" }),
}

local function getHRP()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function getHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildWhichIsA("Humanoid")
end

local function findGliderTool()
	local char = LocalPlayer.Character
	if char then
		for _, item in ipairs(char:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), "glider", 1, true) then
				return item
			end
		end
	end

	local bag = LocalPlayer:FindFirstChild("Backpack")
	if bag then
		for _, item in ipairs(bag:GetChildren()) do
			if item:IsA("Tool") and string.find(string.lower(item.Name), "glider", 1, true) then
				return item
			end
		end
	end

	return nil
end

local function ensureGliderEquippedAndActive()
	if not Config.AutoEquipGlider then return nil end
	local tool = findGliderTool()
	local hum = getHumanoid()
	local char = LocalPlayer.Character
	if not tool or not hum or not char then return nil end

	if tool.Parent ~= char then
		pcall(function()
			hum:EquipTool(tool)
		end)
		task.wait(0.12)
	end

	if tool.Parent == char then
		pcall(function()
			tool:Activate()
		end)
	end

	return tool
end

local function getPart(obj)
	if not obj or not obj.Parent then return nil end
	if obj:IsA("BasePart") then return obj end
	if obj:IsA("Model") then
		return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart", true)
	end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function tpTo(pos, yOffset)
	local hrp = getHRP()
	if not hrp then return false end
	ensureGliderEquippedAndActive()
	hrp.AssemblyLinearVelocity = Vector3.zero
	hrp.AssemblyAngularVelocity = Vector3.zero
	hrp.CFrame = CFrame.new(pos + Vector3.new(0, yOffset or 3, 0))
	return true
end

local function isRingCandidate(obj)
	if not obj or not obj.Parent then return false end
	local n = string.lower(obj.Name)
	local matchesName = string.find(n, "ring", 1, true)
		or string.find(n, "hoop", 1, true)
		or string.find(n, "cloud", 1, true)
		or string.find(n, "glider", 1, true)
		or string.find(n, "checkpoint", 1, true)

	if not matchesName then return false end
	return getPart(obj) ~= nil
end

local function findNextRing()
	local hrp = getHRP()
	if not hrp then return nil, nil end

	local bestObj, bestPart, bestScore = nil, nil, math.huge
	local startPos = Coords.StartPeak
	local endPos = Coords.AboveClouds

	for _, d in ipairs(workspace:GetDescendants()) do
		if not State.Visited[d] and isRingCandidate(d) then
			local part = getPart(d)
			if part then
				local distToPlayer = (part.Position - hrp.Position).Magnitude
				local progress = (part.Position - startPos).Magnitude
				local distToGoal = (part.Position - endPos).Magnitude
				if distToPlayer <= Config.MaxRingDistance then
					local score = distToPlayer + (distToGoal * 0.25) - (progress * 0.05)
					if score < bestScore then
						bestScore = score
						bestObj = d
						bestPart = part
					end
				end
			end
		end
	end

	return bestObj, bestPart
end

-- ============ الواجهة ============
local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 280, 0, 248)
Card.Position = UDim2.new(0.5, -140, 0.20, 0)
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
Header.Text = "Above the Clouds | Hang Glider"
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.GothamBold
Header.TextSize = 12
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local StatusLbl = Instance.new("TextLabel")
StatusLbl.Size = UDim2.new(1, -20, 0, 24)
StatusLbl.Position = UDim2.new(0, 10, 0, 28)
StatusLbl.BackgroundTransparency = 1
StatusLbl.Text = "جاهز: اختر البداية أو الشراع"
StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
StatusLbl.Font = Enum.Font.Gotham
StatusLbl.TextSize = 11
StatusLbl.TextXAlignment = Enum.TextXAlignment.Left
StatusLbl.Parent = Card

local function makeBtn(text, yPos, color)
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, -20, 0, 32)
	btn.Position = UDim2.new(0, 10, 0, yPos)
	btn.BackgroundColor3 = color
	btn.Text = text
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 12
	btn.Parent = Card
	Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 8)
	return btn
end

local GliderBtn = makeBtn("فتح وتفعيل Hang Glider", 58, Color3.fromRGB(245, 158, 11))
local StartBtn = makeBtn("1. انتقال للقمة (628, 327, -2051)", 96, Color3.fromRGB(14, 165, 233))
local RingsBtn = makeBtn("2. عبور الحلقات بالشراع", 134, Color3.fromRGB(16, 185, 129))
local CloudsBtn = makeBtn("3. انتقال مباشر للسحابة (2600)", 172, Color3.fromRGB(139, 92, 246))
local ResetBtn = makeBtn("إعادة تصفير سجل الحلقات", 210, Color3.fromRGB(51, 65, 85))

GliderBtn.MouseButton1Click:Connect(function()
	local g = ensureGliderEquippedAndActive()
	if g then
		StatusLbl.Text = "تم تفعيل: " .. g.Name
		StatusLbl.TextColor3 = Color3.fromRGB(251, 191, 36)
	else
		StatusLbl.Text = "لم يُعثر على Hang Glider في الحقيبة"
		StatusLbl.TextColor3 = Color3.fromRGB(248, 113, 113)
	end
end)

StartBtn.MouseButton1Click:Connect(function()
	if tpTo(Coords.StartPeak, 4) then
		StatusLbl.Text = "تم الانتقال إلى قمة البداية"
		StatusLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
	end
end)

CloudsBtn.MouseButton1Click:Connect(function()
	if tpTo(Coords.AboveClouds, 5) then
		StatusLbl.Text = "تم الوصول إلى Above the Clouds"
		StatusLbl.TextColor3 = Color3.fromRGB(192, 132, 252)
	end
end)

ResetBtn.MouseButton1Click:Connect(function()
	State.Visited = setmetatable({}, { __mode = "k" })
	StatusLbl.Text = "تم تصفير الحلقات المزارة"
	StatusLbl.TextColor3 = Color3.fromRGB(251, 191, 36)
end)

RingsBtn.MouseButton1Click:Connect(function()
	State.AutoRings = not State.AutoRings
	if State.AutoRings then
		ensureGliderEquippedAndActive()
		RingsBtn.Text = "إيقاف عبور الحلقات"
		RingsBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
		StatusLbl.Text = "جاري العبور بالشراع..."
		StatusLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
	else
		RingsBtn.Text = "2. عبور الحلقات بالشراع"
		RingsBtn.BackgroundColor3 = Color3.fromRGB(16, 185, 129)
		StatusLbl.Text = "متوقف"
		StatusLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
	end
end)

local loopThread = task.spawn(function()
	while true do
		if State.AutoRings then
			ensureGliderEquippedAndActive()
			local ringObj, ringPart = findNextRing()
			local hrp = getHRP()
			if ringObj and ringPart and hrp then
				State.Visited[ringObj] = true
				hrp.CFrame = ringPart.CFrame * CFrame.new(0, 1.5, 0)
				if typeof(firetouchinterest) == "function" then
					pcall(function()
						firetouchinterest(hrp, ringPart, 0)
						task.wait(0.05)
						firetouchinterest(hrp, ringPart, 1)
					end)
				end
				StatusLbl.Text = "عبر بالشراع: " .. tostring(ringObj.Name)
			else
				StatusLbl.Text = "بانتظار ظهور الحلقة التالية..."
			end
		end
		task.wait(Config.RingStepDelay)
	end
end)

LocalPlayer.Idled:Connect(function()
	if Config.AntiAFK then
		VirtualUser:CaptureController()
		VirtualUser:ClickButton2(Vector2.new())
	end
end)

if getgenv then
	getgenv().GliderRingsCleanup = function()
		State.AutoRings = false
		task.cancel(loopThread)
		if ScreenGui then ScreenGui:Destroy() end
	end
end
