local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local player = Players.LocalPlayer

-- تنظيف أي نسخة سابقة قبل إعادة التشغيل
if getgenv and getgenv().TargetFishCleanup then
	pcall(getgenv().TargetFishCleanup)
end

for _, d in ipairs(workspace:GetDescendants()) do
	if d:IsA("Highlight") and d.Name == "TargetFishHighlight" then
		d:Destroy()
	end
end

local TARGET_NAMES = {
	["oarfishnaments"] = true,
	["oarfishnament"] = true,
}

local gui = Instance.new("ScreenGui")
gui.Name = "TargetFishGui"
gui.ResetOnSpawn = false
gui.Parent = player:WaitForChild("PlayerGui")

local statusLabel = Instance.new("TextLabel")
statusLabel.Size = UDim2.new(0, 360, 0, 52)
statusLabel.Position = UDim2.new(0.5, -180, 0.08, 0)
statusLabel.BackgroundColor3 = Color3.fromRGB(15, 20, 30)
statusLabel.BackgroundTransparency = 0.15
statusLabel.TextColor3 = Color3.fromRGB(255, 230, 80)
statusLabel.TextScaled = true
statusLabel.Font = Enum.Font.GothamBold
statusLabel.Text = "يبحث عن Oarfishnament..."
statusLabel.Parent = gui

local line = Drawing.new("Line")
line.Visible = false
line.Color = Color3.fromRGB(0, 255, 170)
line.Thickness = 2.5
line.Transparency = 1

local tagText = Drawing.new("Text")
tagText.Visible = false
tagText.Color = Color3.fromRGB(255, 255, 0)
tagText.Size = 18
tagText.Center = true
tagText.Outline = true
tagText.OutlineColor = Color3.fromRGB(0, 0, 0)

local currentTarget = nil
local currentHighlight = nil

local function getDisplayName(obj)
	if not obj then return "Oarfishnament" end
	if obj.Name and TARGET_NAMES[string.lower(obj.Name)] then
		return obj.Name
	end
	local attr = obj:GetAttribute("FishName") or obj:GetAttribute("Name")
	if type(attr) == "string" and attr ~= "" then
		return attr
	end
	return obj.Name
end

local function isTargetFish(obj)
	if not obj then return false end
	if obj.Name and TARGET_NAMES[string.lower(obj.Name)] then
		return true
	end
	local attrName = obj:GetAttribute("FishName") or obj:GetAttribute("Name")
	if type(attrName) == "string" and TARGET_NAMES[string.lower(attrName)] then
		return true
	end
	return false
end

local function getTargetPart(obj)
	if not obj or not obj.Parent then return nil end
	if obj:IsA("BasePart") then return obj end
	return obj:FindFirstChildWhichIsA("BasePart", true)
end

local function clearTargetVisuals()
	if currentHighlight then
		currentHighlight:Destroy()
		currentHighlight = nil
	end
	line.Visible = false
	tagText.Visible = false
end

local function attachTarget(obj)
	clearTargetVisuals()
	currentTarget = obj
	if not obj or not obj.Parent then return end

	local hl = Instance.new("Highlight")
	hl.Name = "TargetFishHighlight"
	hl.FillColor = Color3.fromRGB(0, 255, 170)
	hl.OutlineColor = Color3.fromRGB(255, 255, 255)
	hl.FillTransparency = 0.35
	hl.OutlineTransparency = 0
	hl.Parent = obj
	currentHighlight = hl

	statusLabel.Text = "تم العثور على: " .. getDisplayName(obj)
end

local function tryRegister(obj)
	if currentTarget and currentTarget.Parent then return end
	if isTargetFish(obj) and getTargetPart(obj) then
		attachTarget(obj)
	end
end

-- فحص أولي للموجود مسبقاً
task.spawn(function()
	for _, d in ipairs(workspace:GetDescendants()) do
		if isTargetFish(d) and getTargetPart(d) then
			tryRegister(d)
			break
		end
	end
end)

-- مراقبة إضافة كائنات جديدة لحظياً
local addedConn = workspace.DescendantAdded:Connect(function(d)
	task.defer(function()
		tryRegister(d)
	end)
end)

-- مراقبة إزالة السمكة المستهدفة
local removingConn = workspace.DescendantRemoving:Connect(function(d)
	if d == currentTarget then
		currentTarget = nil
		clearTargetVisuals()
		statusLabel.Text = "السمكة اختفت..."
	end
end)

-- تحديث الخط والاسم في كل فريم مع التحقق من أن الهدف أمام الكاميرا
local renderConn = RunService.RenderStepped:Connect(function()
	if not currentTarget or not currentTarget.Parent then
		line.Visible = false
		tagText.Visible = false
		return
	end

	local part = getTargetPart(currentTarget)
	if not part then
		line.Visible = false
		tagText.Visible = false
		return
	end

	local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
	if onScreen and screenPos.Z > 0 then
		line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
		line.To = Vector2.new(screenPos.X, screenPos.Y)
		line.Visible = true

		tagText.Text = getDisplayName(currentTarget)
		tagText.Position = Vector2.new(screenPos.X, screenPos.Y - 22)
		tagText.Visible = true
	else
		line.Visible = false
		tagText.Visible = false
	end
end)

if getgenv then
	getgenv().TargetFishCleanup = function()
		if addedConn then addedConn:Disconnect() end
		if removingConn then removingConn:Disconnect() end
		if renderConn then renderConn:Disconnect() end
		clearTargetVisuals()
		if gui then gui:Destroy() end
	end
end
