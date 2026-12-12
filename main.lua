-- MenuGui with aim assist, for your own game (LocalScript)
-- Put this in StarterPlayer > StarterPlayerScripts

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local DARK = Color3.fromRGB(24, 24, 30)
local PANEL = Color3.fromRGB(36, 36, 46)
local ACCENT = Color3.fromRGB(110, 90, 255)
local GREEN = Color3.fromRGB(60, 190, 110)
local WHITE = Color3.fromRGB(240, 240, 245)

local function make(class, props, parent)
	local obj = Instance.new(class)
	for key, value in pairs(props) do
		obj[key] = value
	end
	obj.Parent = parent
	return obj
end

local function round(obj, radius)
	make("UICorner", { CornerRadius = UDim.new(0, radius or 8) }, obj)
end

local function button(text, props, parent)
	local b = make("TextButton", {
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 14,
		TextColor3 = WHITE,
		BackgroundColor3 = PANEL,
		BorderSizePixel = 0,
	}, parent)
	for key, value in pairs(props) do
		b[key] = value
	end
	round(b)
	return b
end

local screen = make("ScreenGui", { Name = "MenuGui", ResetOnSpawn = false }, playerGui)

local main = make("Frame", {
	Size = UDim2.fromOffset(420, 320),
	Position = UDim2.new(0.5, -210, 0.5, -160),
	BackgroundColor3 = DARK,
	BorderSizePixel = 0,
}, screen)
round(main, 12)

-- Title bar
local titleBar = make("Frame", {
	Size = UDim2.new(1, 0, 0, 40),
	BackgroundTransparency = 1,
	Active = true,
}, main)

make("TextLabel", {
	Size = UDim2.new(1, -90, 1, 0),
	Position = UDim2.fromOffset(14, 0),
	BackgroundTransparency = 1,
	Text = "BRY",
	Font = Enum.Font.GothamBold,
	TextSize = 18,
	TextColor3 = WHITE,
	TextXAlignment = Enum.TextXAlignment.Left,
}, titleBar)

local minimize = button("-", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -68, 0, 6),
}, titleBar)

local close = button("X", {
	Size = UDim2.fromOffset(28, 28),
	Position = UDim2.new(1, -34, 0, 6),
	BackgroundColor3 = Color3.fromRGB(200, 60, 70),
}, titleBar)

local body = make("Frame", {
	Size = UDim2.new(1, 0, 1, -40),
	Position = UDim2.fromOffset(0, 40),
	BackgroundTransparency = 1,
}, main)

local sidebar = make("Frame", {
	Size = UDim2.new(0, 100, 1, -16),
	Position = UDim2.fromOffset(8, 8),
	BackgroundTransparency = 1,
}, body)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, sidebar)

local pages, tabs = {}, {}

local function showPage(name)
	for pageName, page in pairs(pages) do
		page.Visible = pageName == name
		tabs[pageName].BackgroundColor3 = pageName == name and ACCENT or PANEL
	end
end

local function addPage(name, order)
	local tab = button(name, { Size = UDim2.new(1, 0, 0, 34), LayoutOrder = order }, sidebar)
	local page = make("ScrollingFrame", {
		Size = UDim2.new(1, -124, 1, -16),
		Position = UDim2.fromOffset(116, 8),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Visible = false,
	}, body)
	make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	pages[name], tabs[name] = page, tab
	tab.Activated:Connect(function()
		showPage(name)
	end)
	return page
end

local home = addPage("Home", 1)

-- Settings
local aimEnabled = false
local targetParts = { "Head", "Torso", "HumanoidRootPart" }
local targetIndex = 1

local notify = function() end -- filled in below

local function addSwitch(page, text, order, callback)
	local on = false
	local t = button(text .. ": OFF", { Size = UDim2.new(1, -8, 0, 36), LayoutOrder = order }, page)
	t.Activated:Connect(function()
		on = not on
		t.Text = text .. (on and ": ON" or ": OFF")
		t.BackgroundColor3 = on and GREEN or PANEL
		callback(on)
		notify(text .. (on and " turned on" or " turned off"))
	end)
end

addSwitch(home, "Aim Assist", 1, function(on)
	aimEnabled = on
end)

local partButton = button("Target Part: " .. targetParts[targetIndex],
	{ Size = UDim2.new(1, -8, 0, 36), LayoutOrder = 2 }, home)
partButton.Activated:Connect(function()
	targetIndex = targetIndex % #targetParts + 1
	partButton.Text = "Target Part: " .. targetParts[targetIndex]
end)

-- Team filter: pick any number of teams. None picked = everyone not on your team.
local Teams = game:GetService("Teams")
local selected = {} -- [team name] = true
local RED = Color3.fromRGB(235, 50, 60)

local header = button("  Team Filter",
	{ Size = UDim2.new(1, -8, 0, 36), LayoutOrder = 3, TextXAlignment = Enum.TextXAlignment.Left }, home)

local countLabel = make("TextLabel", {
	Size = UDim2.new(1, -12, 1, 0),
	BackgroundTransparency = 1,
	Text = "0 Selected",
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = Color3.fromRGB(160, 160, 170),
	TextXAlignment = Enum.TextXAlignment.Right,
}, header)

local list = make("Frame", {
	Size = UDim2.new(1, -8, 0, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	LayoutOrder = 4,
	Visible = false,
}, home)
round(list)
make("UIListLayout", { SortOrder = Enum.SortOrder.Name }, list)

header.Activated:Connect(function()
	list.Visible = not list.Visible
end)

local function updateCount()
	local count = 0
	for _ in pairs(selected) do
		count += 1
	end
	countLabel.Text = count .. " Selected"
end

local function refreshTeams()
	for _, child in ipairs(list:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end

	for _, team in ipairs(Teams:GetTeams()) do
		local name = team.Name
		local option = button("  " .. name, {
			Name = name,
			Size = UDim2.new(1, 0, 0, 30),
			BackgroundTransparency = 1,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = selected[name] and RED or WHITE,
		}, list)
		option.Activated:Connect(function()
			selected[name] = not selected[name] or nil
			option.TextColor3 = selected[name] and RED or WHITE
			updateCount()
		end)
	end
end

local teamAdded = Teams.ChildAdded:Connect(refreshTeams)
local teamRemoved = Teams.ChildRemoved:Connect(refreshTeams)
refreshTeams()

local function isAllowedSide(other)
	if next(selected) == nil then
		return player.Team == nil or other.Team ~= player.Team
	end
	return other.Team ~= nil and selected[other.Team.Name] == true
end

local function getPart(character)
	local name = targetParts[targetIndex]
	if name == "Torso" then
		return character:FindFirstChild("UpperTorso") or character:FindFirstChild("Torso")
	end
	return character:FindFirstChild(name)
end

local function isVisible(camera, part, character)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { player.Character }
	local origin = camera.CFrame.Position
	local result = workspace:Raycast(origin, part.Position - origin, params)
	return result == nil or result.Instance:IsDescendantOf(character)
end

local function isValid(camera, part)
	local character = part.Parent
	if not character then return false end
	local other = Players:GetPlayerFromCharacter(character)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not other or other == player or not humanoid or humanoid.Health <= 0 then
		return false
	end
	if not isAllowedSide(other) then
		return false
	end
	return isVisible(camera, part, character)
end

-- Visible enemy closest to the mouse cursor
local function findTarget(camera, aimPoint)
	local best, bestDistance = nil, math.huge

	for _, other in ipairs(Players:GetPlayers()) do
		local part = other.Character and getPart(other.Character)
		if part and isValid(camera, part) then
			local point, onScreen = camera:WorldToViewportPoint(part.Position)
			local distance = (Vector2.new(point.X, point.Y) - aimPoint).Magnitude
			if onScreen and distance < bestDistance then
				best, bestDistance = part, distance
			end
		end
	end

	return best
end

local lockedPart

-- PC: hold right mouse button. Touch devices: active while turned on.
RunService:BindToRenderStep("AimAssist", Enum.RenderPriority.Camera.Value + 1, function()
	local holding = not UserInputService.MouseEnabled
		or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
	if not aimEnabled or not holding then
		lockedPart = nil
		return
	end

	local camera = workspace.CurrentCamera
	local aimPoint = UserInputService.MouseEnabled
		and UserInputService:GetMouseLocation()
		or camera.ViewportSize / 2

	-- stay on the same target until it dies, hides or the part changes
	if not lockedPart or not isValid(camera, lockedPart)
		or lockedPart ~= getPart(lockedPart.Parent) then
		lockedPart = findTarget(camera, aimPoint)
	end
	if not lockedPart then return end

	-- turn the camera instantly so the target sits under the cursor
	local ray = camera:ViewportPointToRay(aimPoint.X, aimPoint.Y)
	local offset = CFrame.lookAt(Vector3.zero, camera.CFrame:VectorToObjectSpace(ray.Direction))
	camera.CFrame = CFrame.lookAt(camera.CFrame.Position, lockedPart.Position) * offset:Inverse()
end)

-- Chat Logs window
local TextChatService = game:GetService("TextChatService")

local chatWindow = make("Frame", {
	Size = UDim2.fromOffset(380, 300),
	Position = UDim2.fromOffset(20, 80),
	BackgroundColor3 = DARK,
	BackgroundTransparency = 0.1,
	BorderSizePixel = 0,
	ClipsDescendants = true,
	Visible = false,
}, screen)
round(chatWindow, 6)

local chatBar = make("Frame", { Size = UDim2.new(1, 0, 0, 32), BackgroundTransparency = 1, Active = true }, chatWindow)
make("TextLabel", {
	Size = UDim2.new(1, -80, 1, 0),
	Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1,
	Text = "Chat Logs",
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextColor3 = WHITE,
	TextXAlignment = Enum.TextXAlignment.Left,
}, chatBar)
local chatMinimize = button("-", {
	Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -60, 0, 3), BackgroundTransparency = 1,
}, chatBar)
local chatClose = button("X", {
	Size = UDim2.fromOffset(26, 26), Position = UDim2.new(1, -30, 0, 3), BackgroundTransparency = 1,
	TextColor3 = Color3.fromRGB(235, 50, 60),
}, chatBar)

local chatList = make("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -72),
	Position = UDim2.fromOffset(8, 68),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, chatWindow)
make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, chatList)

local filterBox = make("TextBox", {
	Size = UDim2.new(1, -16, 0, 26),
	Position = UDim2.fromOffset(8, 34),
	BackgroundColor3 = PANEL,
	BorderSizePixel = 0,
	Text = "",
	PlaceholderText = "Filter by name or word (click a name to pick)",
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	TextSize = 13,
	TextColor3 = WHITE,
}, chatWindow)
round(filterBox, 6)

local function matchesFilter(row)
	local query = filterBox.Text:lower()
	return query == "" or (row:GetAttribute("Search") or ""):find(query, 1, true) ~= nil
end

filterBox:GetPropertyChangedSignal("Text"):Connect(function()
	for _, row in ipairs(chatList:GetChildren()) do
		if row:IsA("Frame") then
			row.Visible = matchesFilter(row)
		end
	end
end)

local messageCount = 0

local function addMessage(message)
	local source = message.TextSource
	local sender = source and Players:GetPlayerByUserId(source.UserId)
	if not sender then return end
	messageCount += 1

	local row = make("Frame", {
		Size = UDim2.new(1, -6, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = messageCount,
	}, chatList)

	make("ImageLabel", {
		Size = UDim2.fromOffset(40, 40),
		Position = UDim2.fromOffset(4, 8),
		BackgroundTransparency = 1,
		Image = "rbxthumb://type=AvatarHeadShot&id=" .. sender.UserId .. "&w=48&h=48",
	}, row)

	local textHolder = make("Frame", {
		Size = UDim2.new(1, -56, 0, 0),
		Position = UDim2.fromOffset(52, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, row)
	make("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) }, textHolder)
	make("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12) }, textHolder)

	local function line(text, color, order)
		return make("TextLabel", {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			Text = text,
			TextWrapped = true,
			Font = Enum.Font.Code,
			TextSize = 14,
			TextColor3 = color,
			TextXAlignment = Enum.TextXAlignment.Left,
			LayoutOrder = order,
		}, textHolder)
	end
	local nameLine = line(sender.DisplayName .. " (@" .. sender.Name .. ")", Color3.fromRGB(110, 150, 110), 1)
	local username = sender.Name
	nameLine.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1
			or input.UserInputType == Enum.UserInputType.Touch then
			filterBox.Text = username
		end
	end)
	-- message.Text may contain escape codes such as &lt;
	local text = message.Text:gsub("&lt;", "<"):gsub("&gt;", ">"):gsub("&quot;", '"'):gsub("&apos;", "'"):gsub("&amp;", "&")
	line(text, WHITE, 2)
	row:SetAttribute("Search", (sender.DisplayName .. " @" .. sender.Name .. " " .. text):lower())
	row.Visible = matchesFilter(row)

	make("Frame", {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = PANEL,
		BorderSizePixel = 0,
	}, row)

	-- keep the newest 100 messages
	local old = messageCount - 100
	for _, child in ipairs(chatList:GetChildren()) do
		if child:IsA("Frame") and child.LayoutOrder <= old then
			child:Destroy()
		end
	end
	task.defer(function()
		chatList.CanvasPosition = Vector2.new(0, chatList.AbsoluteCanvasSize.Y)
	end)
end

local chatReceived = TextChatService.MessageReceived:Connect(addMessage)

local chatButton = button("Chat Logs: OFF", { Size = UDim2.new(1, -8, 0, 36), LayoutOrder = 5 }, home)
local function setChatOpen(open)
	chatWindow.Visible = open
	chatButton.Text = "Chat Logs: " .. (open and "ON" or "OFF")
	chatButton.BackgroundColor3 = open and GREEN or PANEL
	notify("Chat Logs " .. (open and "opened" or "closed"))
end
chatButton.Activated:Connect(function()
	setChatOpen(not chatWindow.Visible)
end)
chatClose.Activated:Connect(function()
	setChatOpen(false)
end)
chatMinimize.Activated:Connect(function()
	local small = chatWindow.Size.Y.Offset > 32
	chatList.Visible = not small
	filterBox.Visible = not small
	chatWindow.Size = UDim2.fromOffset(380, small and 32 or 300)
end)

local chatDrag, chatStart, chatOrigin
chatBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		chatDrag, chatStart, chatOrigin = input, input.Position, chatWindow.Position
	end
end)
local chatMoved = UserInputService.InputChanged:Connect(function(input)
	if chatDrag and (input == chatDrag or input.UserInputType == Enum.UserInputType.MouseMovement) then
		local delta = input.Position - chatStart
		chatWindow.Position = chatOrigin + UDim2.fromOffset(delta.X, delta.Y)
	end
end)
local chatReleased = UserInputService.InputEnded:Connect(function(input)
	if input == chatDrag or input.UserInputType == Enum.UserInputType.MouseButton1 then
		chatDrag = nil
	end
end)

local tabB = addPage("B", 2)

-- Infinite Zoom
local normalZoom = player.CameraMaxZoomDistance
addSwitch(tabB, "Infinite Zoom", 1, function(on)
	if on then
		normalZoom = player.CameraMaxZoomDistance
	end
	player.CameraMaxZoomDistance = on and 100000 or normalZoom
end)

-- No OC Spray Overlay: your spray script reads this attribute
player:SetAttribute("NoSprayOverlay", false)
addSwitch(tabB, "No OC Spray Overlay", 2, function(on)
	player:SetAttribute("NoSprayOverlay", on)
end)

-- Settings tab: theme, hide key, notifications (saved by SettingsServer)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local settingsTab = addPage("Settings", 3)

local THEMES = {
	Purple = Color3.fromRGB(110, 90, 255),
	Pink = Color3.fromRGB(215, 100, 160),
	Red = Color3.fromRGB(220, 60, 75),
	Blue = Color3.fromRGB(50, 130, 240),
}
local THEME_ORDER = { "Purple", "Pink", "Red", "Blue" }
local prefs = { theme = "Purple", key = "RightControl", notifications = true }
local remote -- set if the server script exists

local function save()
	if remote then
		remote:FireServer(prefs)
	end
end

-- Notifications
local toasts = make("Frame", {
	AnchorPoint = Vector2.new(1, 1),
	Position = UDim2.new(1, -16, 1, -16),
	Size = UDim2.fromOffset(240, 300),
	BackgroundTransparency = 1,
}, screen)
make("UIListLayout", {
	Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	SortOrder = Enum.SortOrder.LayoutOrder,
}, toasts)

local toastCount = 0
notify = function(text)
	if not prefs.notifications then return end
	toastCount += 1
	local toast = make("TextLabel", {
		Size = UDim2.new(1, 0, 0, 34),
		BackgroundColor3 = DARK,
		BorderSizePixel = 0,
		Text = text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextColor3 = WHITE,
		TextWrapped = true,
		LayoutOrder = toastCount,
	}, toasts)
	round(toast)
	task.delay(2.5, function()
		toast:Destroy()
	end)
end

local function setting(order)
	return button("", { Size = UDim2.new(1, -8, 0, 36), LayoutOrder = order }, settingsTab)
end
local themeButton, keyButton, notifyButton = setting(1), setting(2), setting(3)

local function applyTheme(name)
	local color = THEMES[name]
	for _, object in ipairs(screen:GetDescendants()) do
		if object:IsA("GuiObject")
			and (object.BackgroundColor3 == ACCENT or object.BackgroundColor3 == GREEN) then
			object.BackgroundColor3 = color
		end
	end
	ACCENT, GREEN = color, color
	prefs.theme = name
end

local function refreshSettings()
	themeButton.Text = "Theme: " .. prefs.theme
	keyButton.Text = "Hide/Show Key: " .. prefs.key
	notifyButton.Text = "Notifications: " .. (prefs.notifications and "ON" or "OFF")
	notifyButton.BackgroundColor3 = prefs.notifications and GREEN or PANEL
end

themeButton.Activated:Connect(function()
	local index = table.find(THEME_ORDER, prefs.theme)
	applyTheme(THEME_ORDER[index % #THEME_ORDER + 1])
	refreshSettings()
	save()
	notify("Theme: " .. prefs.theme)
end)

notifyButton.Activated:Connect(function()
	prefs.notifications = not prefs.notifications
	refreshSettings()
	save()
	notify("Notifications turned on")
end)

local choosingKey = false
keyButton.Activated:Connect(function()
	choosingKey = true
	keyButton.Text = "Press a key..."
end)

local keyPressed = UserInputService.InputBegan:Connect(function(input, processed)
	if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if choosingKey then
		choosingKey = false
		prefs.key = input.KeyCode.Name
		refreshSettings()
		save()
		notify("Hide/Show key: " .. prefs.key)
	elseif not processed and input.KeyCode.Name == prefs.key then
		screen.Enabled = not screen.Enabled
	end
end)

applyTheme(prefs.theme)
refreshSettings()

-- load saved settings without freezing the menu
task.spawn(function()
	local folder = ReplicatedStorage:WaitForChild("BrySettings", 10)
	if not folder then
		warn("SettingsServer not found, settings will not be saved")
		return
	end
	local saved = folder:WaitForChild("Load"):InvokeServer()
	if saved then
		prefs.key = saved.key
		prefs.notifications = saved.notifications
		applyTheme(saved.theme)
		refreshSettings()
	end
	remote = folder:WaitForChild("Save")
end)

showPage("Home")

-- Minimize and close
local minimized = false
minimize.Activated:Connect(function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = UDim2.fromOffset(420, minimized and 40 or 320)
end)

close.Activated:Connect(function()
	screen:Destroy()
end)

-- Drag with mouse or touch
local dragInput, dragStart, startPos

titleBar.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch then
		dragInput, dragStart, startPos = input, input.Position, main.Position
	end
end)

local changed = UserInputService.InputChanged:Connect(function(input)
	if not dragInput then return end
	local isMouse = dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseMovement
	if isMouse or input == dragInput then
		local delta = input.Position - dragStart
		main.Position = UDim2.new(
			startPos.X.Scale, startPos.X.Offset + delta.X,
			startPos.Y.Scale, startPos.Y.Offset + delta.Y
		)
	end
end)

local ended = UserInputService.InputEnded:Connect(function(input)
	if input == dragInput or (dragInput
		and dragInput.UserInputType == Enum.UserInputType.MouseButton1
		and input.UserInputType == Enum.UserInputType.MouseButton1) then
		dragInput = nil
	end
end)

screen.Destroying:Connect(function()
	keyPressed:Disconnect()
	notify = function() end
	player:SetAttribute("NoSprayOverlay", false)
	if player.CameraMaxZoomDistance == 100000 then
		player.CameraMaxZoomDistance = normalZoom
	end
	chatReceived:Disconnect()
	chatMoved:Disconnect()
	chatReleased:Disconnect()
	teamAdded:Disconnect()
	teamRemoved:Disconnect()
	RunService:UnbindFromRenderStep("AimAssist")
	changed:Disconnect()
	ended:Disconnect()
end)
