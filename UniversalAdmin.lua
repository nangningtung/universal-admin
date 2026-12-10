--!nocheck
-- UniversalAdmin
-- Client panel. Full local admin on any map, plus server commands when
-- UniversalAdminServer is installed in the place.
-- Load: loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()

local ok, runErr = xpcall(function()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer

if _G.__UA_core then
	pcall(function() _G.__UA_core.unload() end)
	_G.__UA_core = nil
end

-- CONFIG
local VERSION = "v4.0"

local CONFIG = {
	AUTO_OWNER = true,              -- executor user id becomes owner
	OWNER_IDS = {},                 -- extra user ids
	OWNER_NAMES = {},               -- extra usernames
	TOGGLE_KEY = Enum.KeyCode.RightShift,
	SERVER_TIMEOUT = 6,             -- seconds to wait for server reply
}

local S = {
	god = false, fly = false, noclip = false, invis = false, fullbright = false,
	esp = false, xray = false, infjump = false, clicktp = false, fog = false,
	sprint = false, guihide = false, fpsboost = false, sit = false,
	speed = 16, jump = 50, fov = 70, gravity = 196.2, maxhp = 100, clock = 14, flyspeed = 60,
	bodyscale = 1, antivoid = false, ragdoll = false,
}
local conns = {}
local flyBG
local remote = nil

local function isOwner()
	if table.find(CONFIG.OWNER_IDS, LP.UserId) then return true end
	if table.find(CONFIG.OWNER_NAMES, LP.Name) then return true end
	return CONFIG.AUTO_OWNER
end
if not isOwner() then
	return warn("[UniversalAdmin] not authorized")
end

local function track(conn)
	table.insert(conns, conn)
	return conn
end

local function char()
	local c = LP.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

local function charPart(d)
	local m = d:FindFirstAncestorOfClass("Model")
	return m and Players:GetPlayerFromCharacter(m) ~= nil
end

-- UI PRIMITIVES
local function corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = inst
end

local function stroke(inst, col)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(52, 52, 62)
	s.Thickness = 1
	s.Parent = inst
	return s
end

local gui = Instance.new("ScreenGui")
gui.Name = "UniversalAdmin"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local mgui = Instance.new("ScreenGui")
mgui.Name = "UniversalAdminMobile"
mgui.ResetOnSpawn = false
pcall(function() mgui.Parent = game:GetService("CoreGui") end)
if not mgui.Parent then mgui.Parent = LP:WaitForChild("PlayerGui") end

local toastLbl = Instance.new("TextLabel")
toastLbl.Size = UDim2.new(0, 380, 0, 34)
toastLbl.Position = UDim2.new(0.5, -190, 0, 12)
toastLbl.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
toastLbl.BackgroundTransparency = 0.1
toastLbl.TextColor3 = Color3.fromRGB(120, 230, 160)
toastLbl.Font = Enum.Font.GothamMedium
toastLbl.TextSize = 14
toastLbl.Visible = false
toastLbl.Parent = gui
corner(toastLbl, 6)

local function toast(msg, bad)
	toastLbl.Text = tostring(msg)
	toastLbl.TextColor3 = bad and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(120, 230, 160)
	toastLbl.Visible = true
	task.delay(2.4, function()
		if toastLbl.Text == tostring(msg) then toastLbl.Visible = false end
	end)
end

-- SHELL
local root = Instance.new("Frame")
root.Size = UDim2.new(0, 560, 0, 470)
root.Position = UDim2.new(0, 40, 0, 60)
root.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
root.BorderSizePixel = 0
root.Active = true
pcall(function() root.Draggable = true end)
root.ClipsDescendants = true
root.Parent = gui
corner(root, 10)
stroke(root)

local title = Instance.new("Frame")
title.Size = UDim2.new(1, 0, 0, 46)
title.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
title.BorderSizePixel = 0
title.Parent = root

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -140, 1, 0)
titleLbl.Position = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.TextColor3 = Color3.fromRGB(235, 235, 245)
titleLbl.Text = "UniversalAdmin " .. VERSION
titleLbl.Parent = title

local subLbl = Instance.new("TextLabel")
subLbl.Size = UDim2.new(1, -140, 0, 14)
subLbl.Position = UDim2.new(0, 14, 0, 26)
subLbl.BackgroundTransparency = 1
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 11
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.TextColor3 = Color3.fromRGB(120, 120, 140)
subLbl.Text = LP.Name .. " | " .. LP.UserId
subLbl.Parent = title

local modeLbl = Instance.new("TextLabel")
modeLbl.Size = UDim2.new(0, 90, 0, 20)
modeLbl.Position = UDim2.new(1, -128, 0, 13)
modeLbl.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
modeLbl.Font = Enum.Font.GothamBold
modeLbl.TextSize = 10
modeLbl.Text = "LOCAL"
modeLbl.TextColor3 = Color3.fromRGB(150, 150, 165)
modeLbl.Parent = title
corner(modeLbl, 4)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 8)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
closeBtn.Text = "x"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(230, 230, 240)
closeBtn.Parent = title
corner(closeBtn, 6)
closeBtn.MouseButton1Click:Connect(function() gui.Enabled = not gui.Enabled end)

local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -152, 0, 30)
searchBox.Position = UDim2.new(0, 138, 0, 56)
searchBox.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
searchBox.Text = ""
searchBox.TextColor3 = Color3.fromRGB(230, 230, 240)
searchBox.PlaceholderText = "Search in this category..."
searchBox.PlaceholderColor3 = Color3.fromRGB(100, 100, 118)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 12
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = root
corner(searchBox, 6)
local sPad = Instance.new("UIPadding", searchBox)
sPad.PaddingLeft = UDim.new(0, 10)

-- CATEGORY RAIL
local rail = Instance.new("Frame")
rail.Size = UDim2.new(0, 124, 1, -98)
rail.Position = UDim2.new(0, 12, 0, 96)
rail.BackgroundColor3 = Color3.fromRGB(19, 19, 24)
rail.BorderSizePixel = 0
rail.Parent = root
corner(rail, 8)

local railList = Instance.new("UIListLayout")
railList.Padding = UDim.new(0, 4)
railList.Parent = rail
local railPad = Instance.new("UIPadding", rail)
railPad.PaddingTop = UDim.new(0, 6)
railPad.PaddingLeft = UDim.new(0, 6)
railPad.PaddingRight = UDim.new(0, 6)

-- CONTENT AREA
local content = Instance.new("Frame")
content.Size = UDim2.new(1, -152, 1, -98)
content.Position = UDim2.new(0, 140, 0, 96)
content.BackgroundTransparency = 1
content.Parent = root

local CATEGORIES = { "Character", "Movement", "World", "Players", "Server", "Extras" }
local tabs, pages = {}, {}

local function show(cat)
	for c, frame in pairs(pages) do frame.Visible = c == cat end
	for c, btn in pairs(tabs) do
		btn.BackgroundColor3 = c == cat and Color3.fromRGB(34, 48, 40) or Color3.fromRGB(24, 24, 30)
		btn.TextColor3 = c == cat and Color3.fromRGB(140, 240, 175) or Color3.fromRGB(190, 190, 205)
	end
	searchBox.Text = ""
end

for _, cat in ipairs(CATEGORIES) do
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 30)
	b.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
	b.Text = cat
	b.Font = Enum.Font.GothamMedium
	b.TextSize = 12
	b.TextColor3 = Color3.fromRGB(190, 190, 205)
	b.TextXAlignment = Enum.TextXAlignment.Left
	b.Parent = rail
	corner(b, 5)
	local p = Instance.new("UIPadding", b)
	p.PaddingLeft = UDim.new(0, 8)
	local page = Instance.new("ScrollingFrame")
	page.Size = UDim2.new(1, 0, 1, 0)
	page.BackgroundTransparency = 1
	page.BorderSizePixel = 0
	page.ScrollBarThickness = 4
	page.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 72)
	page.CanvasSize = UDim2.new(0, 0, 0, 0)
	page.Visible = false
	page.Parent = content
	pcall(function() page.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 6)
	lay.Parent = page
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		page.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 8)
	end)
	b.MouseButton1Click:Connect(function() show(cat) end)
	tabs[cat] = b
	pages[cat] = page
end

-- FEATURES
local features = {}
local function add(cat, name, kind, default, cb)
	table.insert(features, { cat = cat, name = name, kind = kind, value = default, onChange = cb })
end

local function applySpeed()
	local _, h = char()
	if h then h.WalkSpeed = S.speed end
end

local function applyJump()
	local _, h = char()
	if h then h.UseJumpPower = true; h.JumpPower = S.jump end
end

local function applyFov()
	if Workspace.CurrentCamera then Workspace.CurrentCamera.FieldOfView = S.fov end
end

local function setInvis(on)
	local c = LP.Character
	if not c then return end
	for _, p in ipairs(c:GetDescendants()) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = on and 1 or 0
			if p.Name ~= "HumanoidRootPart" then p.Transparency = on and 1 or 0 end
		elseif p:IsA("Decal") then
			p.Transparency = on and 1 or 0
		end
	end
end

local function setFullbright(on)
	if on then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.FogEnd = 1e6
		Lighting.Ambient = Color3.fromRGB(150, 150, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(150, 150, 150)
	else
		Lighting.GlobalShadows = true
		Lighting.FogEnd = 100000
		Lighting.Ambient = Color3.fromRGB(70, 70, 70)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	end
end

local function setXray(on)
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and not charPart(d) then
			d.LocalTransparencyModifier = on and 0.65 or 0
		end
	end
end

local espObjs = {}
local function dropEsp()
	for _, t in pairs(espObjs) do
		pcall(function() t.box:Remove() end)
		pcall(function() t.label:Remove() end)
	end
	espObjs = {}
end

local function stepEsp()
	if not Drawing then return end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LP then
			local t = espObjs[pl]
			if not t then
				t = { box = Drawing.new("Square"), label = Drawing.new("Text") }
				t.box.Thickness = 1
				t.box.Color = Color3.fromRGB(120, 230, 160)
				t.label.Size = 14
				t.label.Center = true
				t.label.Outline = true
				t.label.Color = Color3.fromRGB(120, 230, 160)
				espObjs[pl] = t
			end
			local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
			local pos, onScreen
			if hrp then pos, onScreen = Workspace.CurrentCamera:WorldToViewportPoint(hrp.Position) end
			if hrp and onScreen then
				local dist = (Workspace.CurrentCamera.CFrame.Position - hrp.Position).Magnitude
				local h = 1e4 / pos.Z * 1.6
				local w = h * 0.55
				t.box.Size = Vector2.new(w, h)
				t.box.Position = Vector2.new(pos.X - w / 2, pos.Y - h / 2)
				t.box.Visible = true
				t.label.Text = pl.Name .. " [" .. math.floor(dist) .. "m]"
				t.label.Position = Vector2.new(pos.X, pos.Y - h / 2 - 16)
				t.label.Visible = true
			else
				t.box.Visible = false
				t.label.Visible = false
			end
		end
	end
end

local function heal()
	local _, h = char()
	if h then h.Health = h.MaxHealth end
end

local function respawnSelf()
	local c = LP.Character
	if c then c:BreakJoints() end
end

local function serverHop()
	local ok, res = pcall(function()
		return game:HttpGet("https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=Asc&limit=100")
	end)
	if not ok then return toast("server hop failed", true) end
	local data = game:GetService("HttpService"):JSONDecode(res)
	for _, s in ipairs(data.data or {}) do
		if s.id ~= game.JobId and s.playing < s.maxPlayers then
			pcall(function() game:GetService("TeleportService"):TeleportToPlaceInstance(game.PlaceId, s.id, LP) end)
			return toast("hopping")
		end
	end
	toast("no free server", true)
end

local function rejoin()
	pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
end

local function copyPosition()
	local _, _, hrp = char()
	if not hrp then return end
	if setclipboard then
		setclipboard(tostring(hrp.Position))
		toast("position copied")
	end
end

-- MOVEMENT / TARGET HELPERS
local function charOfPlayer(pl)
	local c = pl and pl.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

local function stopMotion(hrp)
	pcall(function() hrp.AssemblyLinearVelocity = Vector3.zero end)
	pcall(function() hrp.Velocity = Vector3.zero end)
end

local function moveHrp(cf)
	local _, _, hrp = char()
	if not hrp then
		toast("no character", true)
		return false
	end
	hrp.CFrame = cf
	stopMotion(hrp)
	return true
end

local function mouseHit()
	local cam = Workspace.CurrentCamera
	if not cam then return nil end
	local m = UserInputService:GetMouseLocation()
	local ray = cam:ScreenPointToRay(m.X, m.Y)
	local params = RaycastParams.new()
	local okExc = pcall(function() params.FilterType = Enum.RaycastFilterType.Exclude end)
	if not okExc then pcall(function() params.FilterType = Enum.RaycastFilterType.Blacklist end) end
	params.FilterDescendantsInstances = { LP.Character }
	local res = Workspace:Raycast(ray.Origin, ray.Direction * 2000, params)
	return res and res.Position or nil
end

local function tpToMouse()
	local p = mouseHit()
	if not p then return toast("nothing under the cursor", true) end
	if moveHrp(CFrame.new(p + Vector3.new(0, 3, 0))) then toast("teleported") end
end

local clickConn
local function setClickTp(on)
	S.clicktp = on
	if on then
		if clickConn then return end
		clickConn = track(UserInputService.InputBegan:Connect(function(i, processed)
			if processed or not S.clicktp then return end
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				local p = mouseHit()
				if p then moveHrp(CFrame.new(p + Vector3.new(0, 3, 0))) end
			end
		end))
	elseif clickConn then
		pcall(function() clickConn:Disconnect() end)
		clickConn = nil
	end
end

local antiAfkConn
local function setAntiAfk(on)
	if on then
		if antiAfkConn then return end
		antiAfkConn = LP.Idled:Connect(function()
			local vu = game:GetService("VirtualUser")
			pcall(function() vu:CaptureController() end)
			pcall(function() vu:ClickButton2(Vector2.new()) end)
		end)
	elseif antiAfkConn then
		pcall(function() antiAfkConn:Disconnect() end)
		antiAfkConn = nil
	end
end

local sprintConn
local function setSprint(on)
	S.sprint = on
	if not on then
		if sprintConn then
			pcall(function() sprintConn:Disconnect() end)
			sprintConn = nil
		end
		applySpeed()
		return
	end
	if sprintConn then return end
	sprintConn = track(RunService.RenderStepped:Connect(function()
		local _, h = char()
		if not h then return end
		local base = math.max(1, S.speed)
		h.WalkSpeed = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) and base * 2 or base
	end))
end

local function setGuiHide(on)
	S.guihide = on
	local pg = LP:FindFirstChildOfClass("PlayerGui")
	if not pg then return end
	for _, g in ipairs(pg:GetChildren()) do
		if g:IsA("ScreenGui") and g ~= gui and g ~= mgui then
			pcall(function() g.Enabled = not on end)
		end
	end
	if on then toast("other GUIs hidden") end
end

local showOutput

local function playerList()
	local lines = {}
	local _, _, myHrp = char()
	local list = Players:GetPlayers()
	table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
	for _, pl in ipairs(list) do
		local _, h, hrp = charOfPlayer(pl)
		local dist = (hrp and myHrp) and math.floor((hrp.Position - myHrp.Position).Magnitude) or 0
		table.insert(lines, string.format("%s\n    health %d   distance %dm%s",
			pl.Name, h and math.floor(h.Health) or 0, dist, pl == LP and "   (you)" or ""))
	end
	if #lines == 0 then lines[1] = "no players" end
	showOutput("Players (" .. #list .. ")", table.concat(lines, "\n"))
end

local function copyText(value, label)
	if not setclipboard then return toast("executor has no clipboard", true) end
	setclipboard(tostring(value))
	toast(label .. " copied")
end

local function setFpsBoost(on)
	S.fpsboost = on
	pcall(function() setfpscap(on and 240 or 60) end)
	pcall(function()
		settings().Rendering.QualityLevel = on and Enum.QualityLevel.Level01 or Enum.QualityLevel.Automatic
	end)
	if on then toast("fps cap raised") end
end

local function applyMaxHealth()
	if S.god then return end
	local _, h = char()
	if not h then return end
	local v = math.max(1, math.floor(S.maxhp))
	h.MaxHealth = v
	if h.Health > v then h.Health = v end
end

local function killAllPlayers()
	local _, _, myHrp = char()
	local list = Players:GetPlayers()
	for _, pl in ipairs(list) do
		if pl ~= LP then
			local _, _, hrp = charOfPlayer(pl)
			if hrp and myHrp then
				hrp.CFrame = myHrp.CFrame * CFrame.new(0, 0, 0)
				local h = pl.Character and pl.Character:FindFirstChildOfClass("Humanoid")
				if h then
					h.Health = 0
				end
			end
		end
	end
	toast("Killed all players")
end

local function setBodyScale(scale)
	local _, h = char()
	if not h then return end
	h.AutoScale = false
	h.HipHeight = 0
	h.WalkSpeed = S.speed * scale
	h.JumpPower = S.jump * scale
end

local function spectatePlayer(pl)
	local cam = Workspace.CurrentCamera
	local _, h = charOfPlayer(pl)
	if not cam or not h then return toast("target has no character", true) end
	cam.CameraSubject = h
	toast("spectating " .. pl.Name)
end

local function resetCamera()
	local cam = Workspace.CurrentCamera
	local _, h = char()
	if cam and h then
		cam.CameraSubject = h
		toast("camera reset")
	end
end

-- TARGET PICKER (players + map parts)
local activePicker = nil
local function closePicker()
	if activePicker then
		pcall(function() activePicker:Destroy() end)
		activePicker = nil
	end
end

local function openPicker(mode, onPick)
	closePicker()
	local playersOnly = mode ~= "all"
	local overlay = Instance.new("Frame")
	overlay.Name = "UAPicker"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 30
	overlay.Parent = root
	activePicker = overlay

	local backdrop = Instance.new("TextButton")
	backdrop.Name = "Backdrop"
	backdrop.Size = UDim2.new(1, 0, 1, 0)
	backdrop.BackgroundTransparency = 1
	backdrop.Text = ""
	backdrop.ZIndex = 30
	backdrop.Parent = overlay
	backdrop.MouseButton1Click:Connect(function() closePicker() end)

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 380, 0, 340)
	box.Position = UDim2.new(0.5, -190, 0.5, -170)
	box.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	box.ZIndex = 31
	box.Parent = overlay
	corner(box, 8)
	stroke(box)

	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, -60, 0, 24)
	head.Position = UDim2.new(0, 12, 0, 8)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.GothamBold
	head.TextSize = 13
	head.TextColor3 = Color3.fromRGB(235, 235, 245)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.ZIndex = 32
	head.Text = onPick and "Choose a player"
		or (mode == "spectate" and "Spectate player" or (playersOnly and "Teleport to player" or "Teleport to target"))
	head.Parent = box

	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 24, 0, 24)
	close.Position = UDim2.new(1, -32, 0, 8)
	close.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	close.Text = "x"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 12
	close.TextColor3 = Color3.fromRGB(230, 230, 240)
	close.ZIndex = 32
	close.Parent = box
	corner(close, 5)
	close.MouseButton1Click:Connect(function() closePicker() end)

	local search = Instance.new("TextBox")
	search.Size = UDim2.new(1, -24, 0, 26)
	search.Position = UDim2.new(0, 12, 0, 40)
	search.BackgroundColor3 = Color3.fromRGB(28, 28, 35)
	search.Text = ""
	search.PlaceholderText = "type to filter"
	search.PlaceholderColor3 = Color3.fromRGB(100, 100, 118)
	search.TextColor3 = Color3.fromRGB(230, 230, 240)
	search.Font = Enum.Font.Gotham
	search.TextSize = 12
	search.TextXAlignment = Enum.TextXAlignment.Left
	search.ClearTextOnFocus = false
	search.ZIndex = 32
	search.Parent = box
	corner(search, 5)
	local sp = Instance.new("UIPadding", search)
	sp.PaddingLeft = UDim.new(0, 8)

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -24, 1, -118)
	list.Position = UDim2.new(0, 12, 0, 76)
	list.BackgroundTransparency = 1
	list.BorderSizePixel = 0
	list.ScrollBarThickness = 4
	list.CanvasSize = UDim2.new(0, 0, 0, 0)
	list.ZIndex = 31
	list.Parent = box
	pcall(function() list.AutomaticCanvasSize = Enum.AutomaticSize.Y end)
	local lay = Instance.new("UIListLayout")
	lay.Padding = UDim.new(0, 4)
	lay.Parent = list
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		list.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 6)
	end)

	local entries = {}
	local _, _, myHrp = char()

	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LP then
			local _, _, hrp = charOfPlayer(pl)
			local d = ""
			if hrp and myHrp then d = "   (" .. math.floor((hrp.Position - myHrp.Position).Magnitude) .. "m)" end
			table.insert(entries, {
				text = "[player]  " .. pl.Name .. d,
				act = function()
					if onPick then return onPick(pl.Name) end
					if mode == "spectate" then
						spectatePlayer(pl)
					else
						local _, _, target = charOfPlayer(pl)
						if not target then return toast("target has no character", true) end
						if moveHrp(target.CFrame * CFrame.new(0, 0, 4)) then toast("teleported to " .. pl.Name) end
					end
				end,
			})
		end
	end

	if not playersOnly then
		local seen, n = {}, 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if n >= 250 then break end
			if d:IsA("BasePart") and not charPart(d) and d.Name ~= "HumanoidRootPart" and not seen[d.Name] then
				seen[d.Name] = true
				n += 1
				local part = d
				local dist = myHrp and math.floor((part.Position - myHrp.Position).Magnitude) or 0
				table.insert(entries, {
					text = "[part]  " .. part.Name .. "   (" .. dist .. "m)",
					act = function()
						if moveHrp(part.CFrame + Vector3.new(0, 4, 0)) then toast("teleported to " .. part.Name) end
					end,
				})
			end
		end
	end

	local function clearList()
		for _, c in ipairs(list:GetChildren()) do
			if c ~= lay then c:Destroy() end
		end
	end

	local function render(q)
		clearList()
		q = string.lower(tostring(q or ""))
		local shown = 0
		for _, e in ipairs(entries) do
			if q == "" or string.find(string.lower(e.text), q, 1, true) then
				shown += 1
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 26)
				b.BackgroundColor3 = Color3.fromRGB(26, 26, 33)
				b.Text = e.text
				b.Font = Enum.Font.Gotham
				b.TextSize = 12
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.TextColor3 = Color3.fromRGB(215, 215, 230)
				b.ZIndex = 32
				b.Parent = list
				corner(b, 4)
				local bp = Instance.new("UIPadding", b)
				bp.PaddingLeft = UDim.new(0, 8)
				b.MouseButton1Click:Connect(function()
					closePicker()
					local ok, err = pcall(e.act)
					if not ok then toast(tostring(err), true) end
				end)
				if shown >= 300 then break end
			end
		end
		if shown == 0 then
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, -8, 0, 26)
			l.BackgroundTransparency = 1
			l.Text = "nothing matches"
			l.Font = Enum.Font.Gotham
			l.TextSize = 12
			l.TextColor3 = Color3.fromRGB(120, 120, 138)
			l.TextXAlignment = Enum.TextXAlignment.Left
			l.ZIndex = 32
			l.Parent = list
			local lp = Instance.new("UIPadding", l)
			lp.PaddingLeft = UDim.new(0, 8)
		end
	end

	render("")
	search:GetPropertyChangedSignal("Text"):Connect(function() render(search.Text) end)
end

showOutput = function(titleText, body)
	closePicker()
	local overlay = Instance.new("Frame")
	overlay.Name = "UAOutput"
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 30
	overlay.Parent = root
	activePicker = overlay

	local backdrop = Instance.new("TextButton")
	backdrop.Size = UDim2.new(1, 0, 1, 0)
	backdrop.BackgroundTransparency = 1
	backdrop.Text = ""
	backdrop.ZIndex = 30
	backdrop.Parent = overlay
	backdrop.MouseButton1Click:Connect(function() closePicker() end)

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 380, 0, 260)
	box.Position = UDim2.new(0.5, -190, 0.5, -130)
	box.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	box.ZIndex = 31
	box.Parent = overlay
	corner(box, 8)
	stroke(box)

	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, -60, 0, 24)
	head.Position = UDim2.new(0, 12, 0, 8)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.GothamBold
	head.TextSize = 13
	head.TextColor3 = Color3.fromRGB(235, 235, 245)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.Text = tostring(titleText)
	head.ZIndex = 32
	head.Parent = box

	local close = Instance.new("TextButton")
	close.Size = UDim2.new(0, 24, 0, 24)
	close.Position = UDim2.new(1, -32, 0, 8)
	close.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
	close.Text = "x"
	close.Font = Enum.Font.GothamBold
	close.TextSize = 12
	close.TextColor3 = Color3.fromRGB(230, 230, 240)
	close.ZIndex = 32
	close.Parent = box
	corner(close, 5)
	close.MouseButton1Click:Connect(function() closePicker() end)

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -24, 1, -50)
	scroll.Position = UDim2.new(0, 12, 0, 38)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 4
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.ZIndex = 31
	scroll.Parent = box
	pcall(function() scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y end)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -8, 0, 0)
	lbl.AutomaticSize = Enum.AutomaticSize.Y
	lbl.BackgroundTransparency = 1
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextWrapped = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.TextColor3 = Color3.fromRGB(215, 215, 230)
	lbl.Text = tostring(body)
	lbl.ZIndex = 32
	lbl.Parent = scroll
end

-- FEATURE REGISTRATION
add("Character", "God Mode", "toggle", false, function(v)
	S.god = v
	local _, h = char()
	if h then
		if v then
			S._maxHealth = h.MaxHealth
			h.MaxHealth = math.huge
			h.Health = math.huge
		else
			h.MaxHealth = S._maxHealth or 100
			h.Health = h.MaxHealth
		end
	end
end)
add("Character", "Heal", "button", nil, heal)
add("Character", "Respawn", "button", nil, respawnSelf)
add("Character", "Invisible", "toggle", false, function(v) S.invis = v; setInvis(v) end)
add("Character", "Anti-AFK", "toggle", false, function(v) setAntiAfk(v) end)
add("Character", "Anti-Void", "toggle", false, function(v) S.antivoid = v end)
add("Character", "Sit", "toggle", false, function(v)
	S.sit = v
	local _, h = char()
	if h then h.Sit = v end
end)
add("Character", "Max Health", "slide", 100, function(v) S.maxhp = v; applyMaxHealth() end)
add("Character", "Body Scale", "slide", 1, function(v) setBodyScale(v) end)

add("Movement", "Walk Speed", "slide", 16, function(v) S.speed = v; applySpeed() end)
add("Movement", "Jump Power", "slide", 50, function(v) S.jump = v; applyJump() end)
add("Movement", "Infinite Jump", "toggle", false, function(v) S.infjump = v end)
add("Movement", "Fly", "toggle", false, function(v)
	local _, _, hrp = char()
	if v and not hrp then
		toast("no character", true)
		S.fly = false
		return
	end
	S.fly = v
	if hrp then hrp.Anchored = v end
	if v then
		flyBG = Instance.new("BodyGyro")
		flyBG.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
		flyBG.P = 3000
		flyBG.D = 300
		flyBG.CFrame = hrp.CFrame
		flyBG.Parent = hrp
	elseif flyBG then
		flyBG:Destroy()
		flyBG = nil
	end
end)
add("Movement", "Noclip", "toggle", false, function(v)
	S.noclip = v
	if v then
		track(RunService.Stepped:Connect(function()
			local c = LP.Character
			if not S.noclip or not c then return end
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = false end
			end
		end))
	else
		local c = LP.Character
		if c then
			for _, p in ipairs(c:GetDescendants()) do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then p.CanCollide = true end
			end
		end
	end
end)
add("Movement", "Teleport To...", "button", nil, function() openPicker("players") end)
add("Movement", "Teleport To Mouse", "button", nil, tpToMouse)
add("Movement", "Click Teleport", "toggle", false, function(v) setClickTp(v) end)
add("Movement", "Sprint (hold Shift)", "toggle", false, function(v) setSprint(v) end)
add("Movement", "Fly Speed", "slide", 60, function(v) S.flyspeed = v end)

add("World", "Fullbright", "toggle", false, function(v) S.fullbright = v; setFullbright(v) end)
add("World", "X-Ray", "toggle", false, function(v) S.xray = v; setXray(v) end)
add("World", "Gravity", "slide", 196.2, function(v)
	S.gravity = v
	pcall(function() Workspace.Gravity = v end)
end)
add("World", "Camera FOV", "slide", 70, function(v) S.fov = v; applyFov() end)
add("World", "Time of Day", "slide", 14, function(v)
	S.clock = v
	pcall(function() Lighting.ClockTime = v end)
end)
add("World", "Remove Fog", "toggle", false, function(v)
	S.fog = v
	pcall(function() Lighting.FogEnd = v and 1e6 or 100000 end)
end)
add("World", "Brightness", "slide", 2, function(v)
	pcall(function() Lighting.Brightness = v end)
end)
add("World", "Disable Shadows", "toggle", false, function(v)
	pcall(function() Lighting.GlobalShadows = not v end)
end)

add("Players", "Player ESP", "toggle", false, function(v)
	S.esp = v
	dropEsp()
	if v and not Drawing then toast("executor has no Drawing API", true) end
end)
add("Players", "Player List", "button", nil, playerList)
add("Players", "Teleport To Player", "button", nil, function() openPicker("players") end)
add("Players", "Teleport To Part", "button", nil, function() openPicker("all") end)
add("Players", "Spectate Player", "button", nil, function() openPicker("spectate") end)
add("Players", "Reset Camera", "button", nil, resetCamera)

add("Extras", "Copy Position", "button", nil, copyPosition)
add("Extras", "Copy Job ID", "button", nil, function() copyText(game.JobId, "job id") end)
add("Extras", "Copy Place ID", "button", nil, function() copyText(game.PlaceId, "place id") end)
add("Extras", "Server Hop", "button", nil, serverHop)
add("Extras", "Rejoin", "button", nil, rejoin)
add("Extras", "Hide Panel", "button", nil, function() gui.Enabled = false end)
add("Extras", "Hide Other GUIs", "toggle", false, function(v) setGuiHide(v) end)
add("Extras", "FPS Boost", "toggle", false, function(v) setFpsBoost(v) end)
add("Extras", "Reload Admin", "button", nil, function()
	_G.__UA_core.unload()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()
end)
add("Extras", "Unload Admin", "button", nil, function() _G.__UA_core.unload() end)

-- VIOLENCE DISTRICT CATEGORY
add("Violence District", "Gun", "button", nil, function() toast("Gun feature - coming soon", true) end)
add("Violence District", "Ragdoll", "toggle", false, function(v) S.ragdoll = v end)
add("Violence District", "Give Tool", "button", nil, function() toast("Tool give - coming soon", true) end)
add("Violence District", "Kill All", "button", nil, function() killAllPlayers() end)

-- ROW BUILDERS
local rowByFeature = {}

local function attach(page, row)
	row.Parent = page
end

local function buildButton(page, name, cb)
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	row.Text = name
	row.Font = Enum.Font.GothamMedium
	row.TextSize = 13
	row.TextColor3 = Color3.fromRGB(220, 220, 235)
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.AutoButtonColor = true
	attach(page, row)
	corner(row, 6)
	local p = Instance.new("UIPadding", row)
	p.PaddingLeft = UDim.new(0, 10)
	row.MouseButton1Click:Connect(function()
		local ok, err = pcall(cb)
		if not ok then toast(tostring(err), true) end
	end)
	return row
end

local function buildToggle(page, f)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	attach(page, row)
	corner(row, 6)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = ""
	btn.Parent = row

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -60, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = f.name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(220, 220, 235)
	lbl.Parent = row

	local pill = Instance.new("Frame")
	pill.Size = UDim2.new(0, 34, 0, 18)
	pill.Position = UDim2.new(1, -44, 0.5, -9)
	pill.BackgroundColor3 = Color3.fromRGB(50, 50, 60)
	pill.Parent = row
	corner(pill, 9)
	local dot = Instance.new("Frame")
	dot.Size = UDim2.new(0, 12, 0, 12)
	dot.Position = UDim2.new(0, 3, 0.5, -6)
	dot.BackgroundColor3 = Color3.fromRGB(180, 180, 195)
	dot.Parent = pill
	corner(dot, 6)

	local function paint()
		TweenService:Create(pill, TweenInfo.new(0.15), {
			BackgroundColor3 = f.value and Color3.fromRGB(60, 160, 100) or Color3.fromRGB(50, 50, 60),
		}):Play()
		TweenService:Create(dot, TweenInfo.new(0.15), {
			Position = f.value and UDim2.new(1, -15, 0.5, -6) or UDim2.new(0, 3, 0.5, -6),
		}):Play()
	end

	btn.MouseButton1Click:Connect(function()
		f.value = not f.value
		paint()
		local ok, err = pcall(f.onChange, f.value)
		if not ok then toast(tostring(err), true) end
	end)
	return row
end

local SLIDE_RANGE = {
	["Walk Speed"] = { 1, 300 },
	["Jump Power"] = { 1, 500 },
	["Camera FOV"] = { 30, 120 },
	["Gravity"] = { 0, 300 },
	["Max Health"] = { 1, 1000 },
	["Time of Day"] = { 0, 24 },
	["Fly Speed"] = { 10, 400 },
	["Brightness"] = { 0, 5 },
}

local function buildSlider(page, f)
	local lo, hi = unpack(SLIDE_RANGE[f.name] or { 0, 100 })
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 44)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	attach(page, row)
	corner(row, 6)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 0, 18)
	lbl.Position = UDim2.new(0, 10, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = f.name .. ": " .. tostring(f.value)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(220, 220, 235)
	lbl.Parent = row

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -20, 0, 6)
	bar.Position = UDim2.new(0, 10, 0, 28)
	bar.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	bar.Parent = row
	corner(bar, 3)

	local fill = Instance.new("Frame")
	fill.BackgroundColor3 = Color3.fromRGB(100, 200, 140)
	fill.Parent = bar
	corner(fill, 3)

	local dragging = false
	fill.Size = UDim2.new(math.clamp((f.value - lo) / (hi - lo), 0, 1), 0, 1, 0)

	local function setFrom(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		local v = math.floor(lo + (hi - lo) * rel)
		if f.name == "Gravity" then v = math.floor(v / 5) * 5 end
		f.value = v
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = f.name .. ": " .. v
		pcall(f.onChange, v)
	end

	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			setFrom(i.Position.X)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			setFrom(i.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	return row
end

for _, f in ipairs(features) do
	local page = pages[f.cat]
	local row
	if f.kind == "toggle" then row = buildToggle(page, f)
	elseif f.kind == "slide" then row = buildSlider(page, f)
	else row = buildButton(page, f.name, f.onChange) end
	rowByFeature[f] = row
end

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower()
	for f, row in pairs(rowByFeature) do
		if q == "" or f.name:lower():find(q, 1, true) then
			row.Visible = true
		else
			row.Visible = false
		end
	end
end)

-- SERVER BRIDGE
local function parseFlag(flags, prefix)
	for _, f in ipairs(flags or {}) do
		if f:sub(1, #prefix) == prefix then return f:sub(#prefix + 1) end
	end
	return nil
end

local function dialog(titleText, fields, onConfirm)
	local overlay = Instance.new("Frame")
	overlay.Size = UDim2.new(1, 0, 1, 0)
	overlay.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
	overlay.BackgroundTransparency = 0.45
	overlay.ZIndex = 20
	overlay.Parent = root

	local box = Instance.new("Frame")
	box.Size = UDim2.new(0, 300, 0, 60 + #fields * 46)
	box.Position = UDim2.new(0.5, -150, 0.5, -(30 + #fields * 23))
	box.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
	box.ZIndex = 21
	box.Parent = overlay
	corner(box, 8)
	stroke(box)

	local head = Instance.new("TextLabel")
	head.Size = UDim2.new(1, -20, 0, 30)
	head.Position = UDim2.new(0, 10, 0, 8)
	head.BackgroundTransparency = 1
	head.Text = titleText
	head.Font = Enum.Font.GothamBold
	head.TextSize = 13
	head.TextColor3 = Color3.fromRGB(235, 235, 245)
	head.TextXAlignment = Enum.TextXAlignment.Left
	head.ZIndex = 21
	head.Parent = box

	local vals = {}
	for i, field in ipairs(fields) do
		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -20, 0, 14)
		lbl.Position = UDim2.new(0, 10, 0, 6 + i * 44 - 34)
		lbl.BackgroundTransparency = 1
		lbl.Text = field.name
		lbl.Font = Enum.Font.Gotham
		lbl.TextSize = 11
		lbl.TextColor3 = Color3.fromRGB(140, 140, 160)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.ZIndex = 21
		lbl.Parent = box

		if field.type == "toggle" then
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, -20, 0, 24)
			b.Position = UDim2.new(0, 10, 0, 22 + i * 44 - 34)
			b.BackgroundColor3 = Color3.fromRGB(35, 55, 42)
			b.Text = "on"
			b.Font = Enum.Font.GothamMedium
			b.TextSize = 12
			b.TextColor3 = Color3.fromRGB(150, 230, 180)
			b.ZIndex = 21
			b.Parent = box
			corner(b, 5)
			vals[i] = true
			b.MouseButton1Click:Connect(function()
				vals[i] = not vals[i]
				b.Text = vals[i] and "on" or "off"
				b.BackgroundColor3 = vals[i] and Color3.fromRGB(35, 55, 42) or Color3.fromRGB(45, 45, 55)
				b.TextColor3 = vals[i] and Color3.fromRGB(150, 230, 180) or Color3.fromRGB(170, 170, 185)
			end)
		else
			local t = Instance.new("TextBox")
			t.Size = UDim2.new(1, field.type == "player" and -74 or -20, 0, 24)
			t.Position = UDim2.new(0, 10, 0, 22 + i * 44 - 34)
			t.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
			t.Text = field.default or ""
			t.PlaceholderText = field.type == "player" and "name or all" or ""
			t.PlaceholderColor3 = Color3.fromRGB(105, 105, 122)
			t.Font = Enum.Font.Gotham
			t.TextSize = 12
			t.TextColor3 = Color3.fromRGB(225, 225, 235)
			t.TextXAlignment = Enum.TextXAlignment.Left
			t.ClearTextOnFocus = false
			t.ZIndex = 21
			t.Parent = box
			corner(t, 5)
			local tp = Instance.new("UIPadding", t)
			tp.PaddingLeft = UDim.new(0, 8)
			if field.type == "player" then
				local pick = Instance.new("TextButton")
				pick.Size = UDim2.new(0, 46, 0, 24)
				pick.Position = UDim2.new(1, -56, 0, 22 + i * 44 - 34)
				pick.BackgroundColor3 = Color3.fromRGB(38, 38, 48)
				pick.Text = "list"
				pick.Font = Enum.Font.GothamMedium
				pick.TextSize = 11
				pick.TextColor3 = Color3.fromRGB(190, 190, 210)
				pick.ZIndex = 21
				pick.Parent = box
				corner(pick, 5)
				pick.MouseButton1Click:Connect(function()
					openPicker("name", function(name) t.Text = name end)
				end)
			end
			vals[i] = t
		end
	end

	local function close()
		overlay:Destroy()
	end

	local cancel = Instance.new("TextButton")
	cancel.Size = UDim2.new(0, 130, 0, 26)
	cancel.Position = UDim2.new(0, 10, 1, -34)
	cancel.BackgroundColor3 = Color3.fromRGB(36, 36, 44)
	cancel.Text = "Cancel"
	cancel.Font = Enum.Font.GothamMedium
	cancel.TextSize = 12
	cancel.TextColor3 = Color3.fromRGB(200, 200, 215)
	cancel.ZIndex = 21
	cancel.Parent = box
	corner(cancel, 5)
	cancel.MouseButton1Click:Connect(close)

	local ok = Instance.new("TextButton")
	ok.Size = UDim2.new(0, 130, 0, 26)
	ok.Position = UDim2.new(1, -140, 1, -34)
	ok.BackgroundColor3 = Color3.fromRGB(48, 120, 78)
	ok.Text = "Run"
	ok.Font = Enum.Font.GothamBold
	ok.TextSize = 12
	ok.TextColor3 = Color3.fromRGB(220, 255, 235)
	ok.ZIndex = 21
	ok.Parent = box
	corner(ok, 5)
	ok.MouseButton1Click:Connect(function()
		local out = {}
		for i, v in pairs(vals) do
			if typeof(v) == "Instance" then
				out[i] = v.Text
			else
				out[i] = v
			end
		end
		close()
		onConfirm(out)
	end)
end

local function runServer(command, args)
	if not remote then return toast("no server script", true) end
	task.spawn(function()
		local ok, res = pcall(function()
			return remote:InvokeServer(command, args)
		end)
		if not ok then return toast("server call failed", true) end
		if type(res) ~= "table" then return toast("bad reply", true) end
		local msg = tostring(res.msg or "done")
		if string.find(msg, "\n") or #msg > 70 then
			showOutput(command, msg)
		else
			toast(msg, not res.ok)
		end
	end)
end

local function addServerRow(page, def)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	row.Parent = page
	corner(row, 6)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -60, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = def.name
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 13
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(220, 220, 235)
	lbl.Parent = row

	local args = def.args or {}
	if #args == 0 then
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 1, 0)
		btn.BackgroundTransparency = 1
		btn.Text = ""
		btn.Parent = row
		btn.MouseButton1Click:Connect(function() runServer(def.name, {}) end)
		return row
	end

	local run = Instance.new("TextButton")
	run.Size = UDim2.new(0, 40, 0, 22)
	run.Position = UDim2.new(1, -48, 0.5, -11)
	run.BackgroundColor3 = Color3.fromRGB(40, 60, 48)
	run.Text = "run"
	run.Font = Enum.Font.GothamBold
	run.TextSize = 11
	run.TextColor3 = Color3.fromRGB(160, 235, 190)
	run.Parent = row
	corner(run, 4)

	run.MouseButton1Click:Connect(function()
		local fields = {}
		for _, a in ipairs(args) do
			table.insert(fields, {
				name = a[1] .. (parseFlag(a, "optional") and " (optional)" or ""),
				type = a[2],
				default = parseFlag(a, "default"),
			})
		end
		dialog(def.name, fields, function(vals)
			local out = {}
			for i, v in ipairs(vals) do
				local spec = args[i]
				if spec[2] == "number" then
					out[i] = tonumber(v) or tonumber(parseFlag(spec, "default")) or 0
				elseif spec[2] == "player" then
					out[i] = tostring(v)
				elseif spec[2] == "toggle" then
					out[i] = v == true
				else
					out[i] = tostring(v)
				end
			end
			runServer(def.name, out)
		end)
	end)
	return row
end

local function buildServerCategory()
	local page = pages.Server

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.new(1, -8, 0, 26)
	badge.BackgroundColor3 = Color3.fromRGB(30, 46, 36)
	badge.Font = Enum.Font.GothamMedium
	badge.TextSize = 11
	badge.TextColor3 = Color3.fromRGB(150, 235, 185)
	badge.Text = "server script online"
	badge.Parent = page
	corner(badge, 5)

	local info = ReplicatedStorage:FindFirstChild("UniversalAdmin")
 local infoRemote = info and info:FindFirstChild("UA_Info")
	if not infoRemote then
		badge.TextColor3 = Color3.fromRGB(230, 180, 140)
		badge.BackgroundColor3 = Color3.fromRGB(46, 38, 30)
		badge.Text = "no server script: local only"
		local hint = Instance.new("TextLabel")
		hint.Size = UDim2.new(1, -8, 0, 120)
		hint.BackgroundColor3 = Color3.fromRGB(20, 20, 26)
		hint.Font = Enum.Font.Gotham
		hint.TextSize = 11
		hint.TextWrapped = true
		hint.TextXAlignment = Enum.TextXAlignment.Left
		hint.TextYAlignment = Enum.TextYAlignment.Top
		hint.TextColor3 = Color3.fromRGB(160, 160, 180)
		hint.Text = "  Install Server/UniversalAdminServer.lua into ServerScriptService to unlock kick, ban, bring, goto, freeze and the rest.\n\n  Local features in the other categories work without it."
		hint.Parent = page
		corner(hint, 5)
		local hp = Instance.new("UIPadding", hint)
		hp.PaddingTop = UDim.new(0, 8)
		hp.PaddingRight = UDim.new(0, 8)
		return
	end

	local ok, res = pcall(function() return infoRemote:InvokeServer() end)
	if not ok or type(res) ~= "table" or not res.ok then
		badge.TextColor3 = Color3.fromRGB(240, 150, 150)
		badge.BackgroundColor3 = Color3.fromRGB(48, 32, 32)
		badge.Text = (type(res) == "table" and res.msg) or "server unreachable"
		return
	end

	modeLbl.Text = "SERVER"
	modeLbl.TextColor3 = Color3.fromRGB(140, 240, 175)

	local netFolder = ReplicatedStorage:FindFirstChild("UniversalAdmin")
	remote = netFolder and netFolder:FindFirstChild("UA_Exec")

	for _, def in ipairs(res.commands or {}) do
		if def.category == "Players" and pages.Players then
			addServerRow(pages.Players, def)
		elseif def.category == "Server" then
			addServerRow(page, def)
		end
	end
end

-- RUNTIME
track(RunService.RenderStepped:Connect(function(dt)
	if S.fly then
		local _, _, hrp = char()
		if hrp then
			local cam = Workspace.CurrentCamera
			local dir = Vector3.zero
			if UserInputService:IsKeyDown(Enum.KeyCode.W) then dir += cam.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) then dir -= cam.CFrame.LookVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) then dir -= cam.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) then dir += cam.CFrame.RightVector end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then dir += Vector3.new(0, 1, 0) end
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then dir -= Vector3.new(0, 1, 0) end
			if dir.Magnitude > 0 then hrp.CFrame += dir.Unit * S.flyspeed * dt * 3 end
		end
	end
	if S.esp then stepEsp() end
end))

track(UserInputService.JumpRequest:Connect(function()
	if S.infjump then
		local _, h = char()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

track(UserInputService.InputBegan:Connect(function(i, gp)
	if gp then return end
	if i.KeyCode == CONFIG.TOGGLE_KEY then
		gui.Enabled = not gui.Enabled
	end
end))

track(LP.CharacterAdded:Connect(function()
	task.wait(1)
	applySpeed()
	applyJump()
	applyFov()
	applyMaxHealth()
	local _, h = char()
	if h and S.god then h.MaxHealth = math.huge; h.Health = math.huge end
	if S.invis then setInvis(true) end
	if S.fly then
		local _, _, hrp = char()
		if hrp then
			hrp.Anchored = true
			if S.antivoid then
				local hrpPos = hrp.Position
				if hrpPos.Y < -100 then
					hrp.CFrame = CFrame.new(hrpPos.X, 100, hrpPos.Z)
				end
			end
		end
	end
end))

local mobile = Instance.new("TextButton")
mobile.Size = UDim2.new(0, 44, 0, 44)
mobile.Position = UDim2.new(0, 12, 0.5, -22)
mobile.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
mobile.Text = "A"
mobile.Font = Enum.Font.GothamBold
mobile.TextSize = 16
mobile.TextColor3 = Color3.fromRGB(120, 230, 160)
mobile.Parent = mgui
corner(mobile, 22)
stroke(mobile)
mobile.MouseButton1Click:Connect(function() gui.Enabled = not gui.Enabled end)

applySpeed()
applyJump()
applyFov()
applyMaxHealth()
pcall(function() Lighting.ClockTime = S.clock end)

show("Character")
pcall(buildServerCategory)

local function unload()
	closePicker()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	dropEsp()
	if flyBG then pcall(function() flyBG:Destroy() end) end
	pcall(function() gui:Destroy() end)
	pcall(function() mgui:Destroy() end)
	_G.__UA_core = nil
end

_G.__UA_core = { unload = unload }

toast("UniversalAdmin ready | toggle " .. CONFIG.TOGGLE_KEY.Name)

end, function(e)
	return tostring(e) .. "\n" .. debug.traceback()
end)

if not ok then
	warn("[UniversalAdmin] " .. tostring(runErr))
	local eg = Instance.new("ScreenGui")
	eg.Name = "UniversalAdminError"
	eg.ResetOnSpawn = false
	pcall(function() eg.Parent = game:GetService("CoreGui") end)
	if not eg.Parent then
		pcall(function() eg.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui") end)
	end
	local f = Instance.new("Frame")
	f.Size = UDim2.new(0, 560, 0, 220)
	f.Position = UDim2.new(0, 60, 0, 60)
	f.BackgroundColor3 = Color3.fromRGB(26, 12, 12)
	f.Parent = eg
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 1, -20)
	lbl.Position = UDim2.new(0, 10, 0, 10)
	lbl.BackgroundTransparency = 1
	lbl.TextWrapped = true
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextYAlignment = Enum.TextYAlignment.Top
	lbl.Font = Enum.Font.Code
	lbl.TextSize = 12
	lbl.TextColor3 = Color3.fromRGB(255, 140, 140)
	lbl.Text = "UniversalAdmin error:\n\n" .. tostring(runErr)
	lbl.Parent = f
end
