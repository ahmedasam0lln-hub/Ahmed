--[[
    Ahmed Essam | Northstar Relic Multi-Tracker (For Ahmed_fich.lua)
]]

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Camera = workspace.CurrentCamera
local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local GUI_NAME = "AhmedEssam_RelicMultiUI"
local HL_PREFIX = "AhmedEssam_RelicHL_"

if getgenv and getgenv().NorthstarRelicCleanup then
	pcall(getgenv().NorthstarRelicCleanup)
end

if PlayerGui:FindFirstChild(GUI_NAME) then
	PlayerGui[GUI_NAME]:Destroy()
end

local Config = {
	TargetLabel = "Northstar Relic",
	PlayerCheckInterval = 1.0,
	WorldFallbackInterval = 30.0,
	MaxHighlights = 10,
}

local State = {
	Alive = true,
	Running = true,
	WorldEntries = {},
	PlayerEntries = {},
	PrimaryWorldEntry = nil,
	Highlights = {},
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
	if obj:IsDescendantOf(PlayerGui) then return false end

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

local function getCanonicalRoot(obj)
	if not obj or not obj.Parent then return nil end
	local bag = LocalPlayer:FindFirstChild("Backpack")
	local cur, named, nearest = obj, nil, nil
	while cur and cur ~= workspace and cur ~= LocalPlayer.Character and cur ~= bag do
		if cur:IsA("Tool") then return cur end
		if (cur:IsA("Model") or cur:IsA("BasePart")) and hasRelicText(cur.Name) then
			named = cur
		end
		if not nearest and cur:IsA("Model") then nearest = cur end
		cur = cur.Parent
	end
	local parentPart = obj.Parent and obj.Parent:IsA("BasePart") and obj.Parent
	return named or nearest or parentPart or obj
end

local function getPartFromRoot(rootObj)
	if not rootObj or not rootObj.Parent then return nil end
	if rootObj:IsA("BasePart") then return rootObj end
	if rootObj:IsA("Model") then
		return rootObj.PrimaryPart or rootObj:FindFirstChildWhichIsA("BasePart", true)
	end
	if rootObj.Parent and rootObj.Parent:IsA("BasePart") then
		return rootObj.Parent
	end
	if rootObj.Parent and rootObj.Parent:IsA("Model") then
		return rootObj.Parent.PrimaryPart or rootObj.Parent:FindFirstChildWhichIsA("BasePart", true)
	end
	return rootObj:FindFirstChildWhichIsA("BasePart", true)
end

local function getHRP()
	local char = LocalPlayer.Character
	return char and char:FindFirstChild("HumanoidRootPart")
end

local function getDistance(part)
	local hrp = getHRP()
	if hrp and part and part.Parent then
		return math.floor((part.Position - hrp.Position).Magnitude)
	end
	return nil
end

local function getPlayerLocationText(obj)
	local bag = LocalPlayer:FindFirstChild("Backpack")
	if bag and obj:IsDescendantOf(bag) then
		return "المخزون (Backpack)"
	end
	if LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character) then
		return "متسليحة في يدك / الشخصية"
	end
	return "مع اللاعب"
end

local function getWorldLocationText(rootObj, dist)
	local container = (rootObj.Parent and rootObj.Parent ~= workspace) and (" داخل " .. rootObj.Parent.Name) or ""
	local distStr = dist and string.format(" (%d studs)", dist) or ""
	return "العالم" .. container .. distStr
end

local ScreenGui = Instance.new("ScreenGui")
ScreenGui.Name = GUI_NAME
ScreenGui.ResetOnSpawn = false
ScreenGui.Parent = PlayerGui

local Card = Instance.new("Frame")
Card.Size = UDim2.new(0, 305, 0, 146)
Card.Position = UDim2.new(0.5, -152, 0.14, 0)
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
Header.Text = Config.TargetLabel .. " | راصد متعدد"
Header.TextColor3 = Color3.fromRGB(248, 250, 252)
Header.Font = Enum.Font.GothamBold
Header.TextSize = 12
Header.TextXAlignment = Enum.TextXAlignment.Left
Header.Parent = Card

local CountLbl = Instance.new("TextLabel")
CountLbl.Size = UDim2.new(1, -20, 0, 20)
CountLbl.Position = UDim2.new(0, 10, 0, 28)
CountLbl.BackgroundTransparency = 1
CountLbl.Text = "في العالم: 0 | معك: 0"
CountLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
CountLbl.Font = Enum.Font.Gotham
CountLbl.TextSize = 11
CountLbl.TextXAlignment = Enum.TextXAlignment.Left
CountLbl.Parent = Card

local LocLbl = Instance.new("TextLabel")
LocLbl.Size = UDim2.new(1, -20, 0, 48)
LocLbl.Position = UDim2.new(0, 10, 0, 48)
LocLbl.BackgroundTransparency = 1
LocLbl.Text = "المكان: جاري الفحص..."
LocLbl.TextColor3 = Color3.fromRGB(226, 232, 240)
LocLbl.Font = Enum.Font.Gotham
LocLbl.TextSize = 11
LocLbl.TextXAlignment = Enum.TextXAlignment.Left
LocLbl.TextYAlignment = Enum.TextYAlignment.Top
LocLbl.TextWrapped = true
LocLbl.Parent = Card

local ToggleBtn = Instance.new("TextButton")
ToggleBtn.Size = UDim2.new(1, -20, 0, 30)
ToggleBtn.Position = UDim2.new(0, 10, 0, 104)
ToggleBtn.BackgroundColor3 = Color3.fromRGB(239, 68, 68)
ToggleBtn.Text = "إيقاف الرصد"
ToggleBtn.TextColor3 = Color3.new(1, 1, 1)
ToggleBtn.Font = Enum.Font.GothamBold
ToggleBtn.TextSize = 12
ToggleBtn.Parent = Card
Instance.new("UICorner", ToggleBtn).CornerRadius = UDim.new(0, 8)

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

local function clearAllHighlights()
	for key, hl in pairs(State.Highlights) do
		if hl then
			pcall(function() hl:Destroy() end)
		end
		State.Highlights[key] = nil
	end
end

local function clearVisuals()
	clearAllHighlights()
	State.PrimaryWorldEntry = nil
	line.Visible = false
	tagText.Visible = false
end

local function syncWorldHighlights(entries)
	local activeKeys = {}
	local limit = math.min(#entries, Config.MaxHighlights)

	for idx = 1, limit do
		local entry = entries[idx]
		local key = entry.rootObj
		local adorneeTarget = (key:IsA("Model") or key:IsA("BasePart")) and key or entry.part

		if adorneeTarget and adorneeTarget.Parent then
			activeKeys[key] = true

			local hl = State.Highlights[key]
			if not hl or not hl.Parent then
				hl = Instance.new("Highlight")
				hl.Name = HL_PREFIX .. tostring(idx)
				hl.FillTransparency = 0.35
				hl.OutlineTransparency = 0
				hl.Parent = ScreenGui
				State.Highlights[key] = hl
			end

			hl.Adornee = adorneeTarget
			if idx == 1 then
				hl.FillColor = Color3.fromRGB(56, 189, 248)
				hl.OutlineColor = Color3.fromRGB(255, 255, 255)
			else
				hl.FillColor = Color3.fromRGB(250, 204, 21)
				hl.OutlineColor = Color3.fromRGB(254, 240, 138)
			end
		end
	end

	for key, hl in pairs(State.Highlights) do
		if not activeKeys[key] then
			pcall(function() hl:Destroy() end)
			State.Highlights[key] = nil
		end
	end
end

local worldByRoot = {}
local playerByRoot = {}

local function isInPlayerScope(obj)
	if not obj then return false end
	local bag = LocalPlayer:FindFirstChild("Backpack")
	if bag and obj:IsDescendantOf(bag) then return true end
	if LocalPlayer.Character and obj:IsDescendantOf(LocalPlayer.Character) then return true end
	return false
end

local function indexSingleObject(obj)
	if not State.Alive or not obj then return false end

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer and p.Character and obj:IsDescendantOf(p.Character) then
			return false
		end
	end

	if not matchesRelic(obj) then return false end

	if isInPlayerScope(obj) then
		local root = getCanonicalRoot(obj)
		if root and not playerByRoot[root] then
			playerByRoot[root] = {
				rootObj = root,
				loc = getPlayerLocationText(root),
			}
			return true
		end
		return false
	end

	if obj:IsDescendantOf(workspace) then
		local root = getCanonicalRoot(obj)
		if root and not (LocalPlayer.Character and root:IsDescendantOf(LocalPlayer.Character)) then
			if not worldByRoot[root] then
				local part = getPartFromRoot(root)
				local dist = getDistance(part)
				worldByRoot[root] = {
					rootObj = root,
					part = part,
					dist = dist,
					loc = getWorldLocationText(root, dist),
				}
				return true
			end
		end
	end

	return false
end

local function rebuildWorldIndex()
	worldByRoot = {}
	pcall(function()
		for _, desc in ipairs(workspace:GetDescendants()) do
			indexSingleObject(desc)
		end
	end)
end

local function refreshPlayerIndex()
	playerByRoot = {}
	local bag = LocalPlayer:FindFirstChild("Backpack")
	local char = LocalPlayer.Character

	if bag then
		pcall(function()
			for _, desc in ipairs(bag:GetDescendants()) do
				indexSingleObject(desc)
			end
		end)
	end
	if char then
		pcall(function()
			for _, desc in ipairs(char:GetDescendants()) do
				indexSingleObject(desc)
			end
		end)
	end
end

local function rebuildSortedListsAndUI()
	if not State.Alive then return end

	if not State.Running then
		clearVisuals()
		CountLbl.Text = "في العالم: متوقف | معك: متوقف"
		LocLbl.Text = "المكان: الرصد متوقف"
		LocLbl.TextColor3 = Color3.fromRGB(148, 163, 184)
		return
	end

	local worldList = {}
	for root, entry in pairs(worldByRoot) do
		if root and root.Parent and root:IsDescendantOf(workspace) then
			local part = getPartFromRoot(root)
			local dist = getDistance(part)
			entry.part = part
			entry.dist = dist
			entry.loc = getWorldLocationText(root, dist)
			table.insert(worldList, entry)
		else
			worldByRoot[root] = nil
		end
	end

	table.sort(worldList, function(a, b)
		local da = a.dist or math.huge
		local db = b.dist or math.huge
		if da == db then
			return tostring(a.rootObj.Name) < tostring(b.rootObj.Name)
		end
		return da < db
	end)

	local playerList = {}
	for root, entry in pairs(playerByRoot) do
		if root and root.Parent and isInPlayerScope(root) then
			entry.loc = getPlayerLocationText(root)
			table.insert(playerList, entry)
		else
			playerByRoot[root] = nil
		end
	end

	State.WorldEntries = worldList
	State.PlayerEntries = playerList
	State.PrimaryWorldEntry = worldList[1]

	CountLbl.Text = string.format("في العالم: %d | معك: %d", #worldList, #playerList)

	if #worldList > 0 then
		syncWorldHighlights(worldList)
		local first = worldList[1]
		if #worldList >= 2 and worldList[2].part then
			local d2 = getDistance(worldList[2].part)
			local d2Str = d2 and (tostring(d2) .. "s") or "?"
			LocLbl.Text = string.format("الأقرب: %s\nالثانية: %s (%s)", first.loc, worldList[2].rootObj.Name, d2Str)
		else
			LocLbl.Text = "المكان: " .. first.loc
		end
		LocLbl.TextColor3 = Color3.fromRGB(52, 211, 153)
	elseif #playerList > 0 then
		clearAllHighlights()
		State.PrimaryWorldEntry = nil
		LocLbl.Text = "المكان: " .. playerList[1].loc .. " (لا توجد أخرى في العالم)"
		LocLbl.TextColor3 = Color3.fromRGB(56, 189, 248)
	else
		clearAllHighlights()
		State.PrimaryWorldEntry = nil
		LocLbl.Text = "المكان: غير موجودة حالياً (أو خارج نطاق التحميل)"
		LocLbl.TextColor3 = Color3.fromRGB(251, 191, 36)
	end
end

local addedConn = workspace.DescendantAdded:Connect(function(desc)
	if not State.Alive or not State.Running then return end
	if isInPlayerScope(desc) then return end
	task.defer(function()
		if not State.Alive or not State.Running or not desc.Parent then return end
		if indexSingleObject(desc) then
			rebuildSortedListsAndUI()
		end
	end)
end)

local removingConn = workspace.DescendantRemoving:Connect(function(desc)
	if not State.Alive or not State.Running then return end
	local root = getCanonicalRoot(desc)
	if root and worldByRoot[root] and (desc == root or not root.Parent) then
		worldByRoot[root] = nil
		rebuildSortedListsAndUI()
	end
end)

local renderConn = RunService.RenderStepped:Connect(function()
	if not State.Alive or not State.Running then
		line.Visible = false
		tagText.Visible = false
		return
	end

	local primary = State.PrimaryWorldEntry
	local part = primary and primary.part
	local obj = primary and primary.rootObj

	if not obj or not obj.Parent or not part or not part.Parent then
		line.Visible = false
		tagText.Visible = false
		return
	end

	local screenPos, onScreen = Camera:WorldToViewportPoint(part.Position)
	if onScreen and screenPos.Z > 0 then
		line.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
		line.To = Vector2.new(screenPos.X, screenPos.Y)
		line.Visible = true

		local d = getDistance(part)
		local suffix = d and string.format(" (%d studs)", d) or ""
		local extra = (#State.WorldEntries > 1) and string.format(" [+%d]", #State.WorldEntries - 1) or ""
		tagText.Text = Config.TargetLabel .. suffix .. extra
		tagText.Position = Vector2.new(screenPos.X, screenPos.Y - 20)
		tagText.Visible = true
	else
		line.Visible = false
		tagText.Visible = false
	end
end)

local playerLoop = task.spawn(function()
	local elapsedSinceFallback = 0
	while State.Alive do
		if State.Running then
			elapsedSinceFallback += Config.PlayerCheckInterval
			if elapsedSinceFallback >= Config.WorldFallbackInterval then
				elapsedSinceFallback = 0
				pcall(rebuildWorldIndex)
			end
			pcall(refreshPlayerIndex)
			pcall(rebuildSortedListsAndUI)
		end
		task.wait(Config.PlayerCheckInterval)
	end
end)

ToggleBtn.MouseButton1Click:Connect(function()
	State.Running = not State.Running
	ToggleBtn.Text = State.Running and "إيقاف الرصد" or "تشغيل الرصد"
	ToggleBtn.BackgroundColor3 = State.Running and Color3.fromRGB(239, 68, 68) or Color3.fromRGB(16, 185, 129)
	if State.Running then
		rebuildWorldIndex()
		refreshPlayerIndex()
	end
	rebuildSortedListsAndUI()
end)

rebuildWorldIndex()
refreshPlayerIndex()
rebuildSortedListsAndUI()

if getgenv then
	getgenv().NorthstarRelicCleanup = function()
		State.Alive = false
		State.Running = false
		if addedConn then addedConn:Disconnect() end
		if removingConn then removingConn:Disconnect() end
		if renderConn then renderConn:Disconnect() end
		pcall(function() task.cancel(playerLoop) end)
		clearVisuals()
		if line then pcall(function() line:Remove() end) end
		if tagText then pcall(function() tagText:Remove() end) end
		if ScreenGui then pcall(function() ScreenGui:Destroy() end) end
	end
end
