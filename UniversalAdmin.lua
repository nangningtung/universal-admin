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
local VERSION = "v3.1"

local CONFIG = {
	AUTO_OWNER = true,              -- executor user id becomes owner
	OWNER_IDS = {},                 -- extra user ids
	OWNER_NAMES = {},               -- extra usernames
	TOGGLE_KEY = Enum.KeyCode.RightShift,
	SERVER_TIMEOUT = 6,             -- seconds to wait for server reply
}

local S = {
	god = false, fly = false, noclip = false, invis = false, fullbright = false,
	esp = false, xray = false, infjump = false,
	speed = 16, jump = 50, fov = 70, gravity = 196.2,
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

add("Movement", "Walk Speed", "slide", 16, function(v) S.speed = v; applySpeed() end)
add("Movement", "Jump Power", "slide", 50, function(v) S.jump = v; applyJump() end)
add("Movement", "Infinite Jump", "toggle", false, function(v) S.infjump = v end)
add("Movement", "Fly", "toggle", false, function(v)
	local _, _, hrp = char()
	if not hrp then
		toast("no character", true)
		S.fly = false
		return
	end
	S.fly = v
	hrp.Anchored = v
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

add("World", "Fullbright", "toggle", false, function(v) S.fullbright = v; setFullbright(v) end)
add("World", "X-Ray", "toggle", false, function(v) S.xray = v; setXray(v) end)
add("World", "Gravity", "slide", 196.2, function(v)
	S.gravity = v
	pcall(function() Workspace.Gravity = v end)
end)
add("World", "Camera FOV", "slide", 70, function(v) S.fov = v; applyFov() end)

add("Players", "Player ESP", "toggle", false, function(v)
	S.esp = v
	dropEsp()
	if v and not Drawing then toast("executor has no Drawing API", true) end
end)
add("Players", "Teleport To", "select", nil, function(target)
	local _, _, hrp = char()
	if not hrp then return end
	if typeof(target) == "Instance" and target:IsA("BasePart") then
		hrp.CFrame = target.CFrame + Vector3.new(0, 3, 0)
	elseif typeof(target) == "Player" and target.Character then
		local other = target.Character:FindFirstChild("HumanoidRootPart")
		if other then hrp.CFrame = other.CFrame end
	end
	toast("teleported")
end)

add("Extras", "Copy Position", "button", nil, copyPosition)
add("Extras", "Server Hop", "button", nil, serverHop)
add("Extras", "Rejoin", "button", nil, rejoin)
add("Extras", "Reload Admin", "button", nil, function()
	_G.__UA_core.unload()
	loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()
end)
add("Extras", "Unload Admin", "button", nil, function() _G.__UA_core.unload() end)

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

-- TELEPORT PICKER
local pickers = {}
local function buildSelect(page, f)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	attach(page, row)
	corner(row, 6)

	local btn = Instance.new("TextButton")
	btn.Size = UDim2.new(1, 0, 1, 0)
	btn.BackgroundTransparency = 1
	btn.Text = f.name .. "  >"
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 13
	btn.TextXAlignment = Enum.TextXAlignment.Left
	btn.TextColor3 = Color3.fromRGB(220, 220, 235)
	btn.Parent = row
	local p = Instance.new("UIPadding", btn)
	p.PaddingLeft = UDim.new(0, 10)

	local panel = Instance.new("Frame")
	panel.Size = UDim2.new(1, -8, 0, 190)
	panel.BackgroundColor3 = Color3.fromRGB(13, 13, 17)
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.ZIndex = 8
	panel.Parent = page
	corner(panel, 6)
	stroke(panel)
	pickers[panel] = true

	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, 0, 1, 0)
	scroll.BackgroundTransparency = 1
	scroll.ScrollBarThickness = 4
	scroll.Parent = panel
	local lay = Instance.new("UIListLayout", scroll)
	lay.Padding = UDim.new(0, 3)
	local pad = Instance.new("UIPadding", scroll)
	pad.PaddingLeft = UDim.new(0, 5)
	pad.PaddingTop = UDim.new(0, 5)
	lay:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		scroll.CanvasSize = UDim2.new(0, 0, 0, lay.AbsoluteContentSize.Y + 8)
	end)

	local function entry(text, value)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -8, 0, 24)
		b.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
		b.Text = text
		b.Font = Enum.Font.Gotham
		b.TextSize = 12
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextColor3 = Color3.fromRGB(210, 210, 225)
		b.ZIndex = 9
		b.Parent = scroll
		corner(b, 4)
		local bp = Instance.new("UIPadding", b)
		bp.PaddingLeft = UDim.new(0, 8)
		b.MouseButton1Click:Connect(function()
			local ok, err = pcall(f.onChange, value)
			if not ok then toast(tostring(err), true) end
			panel.Visible = false
		end)
	end

	local function fill()
		for _, c in ipairs(scroll:GetChildren()) do
			if c ~= lay and c ~= pad then c:Destroy() end
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LP then entry(plr.Name .. " (player)", plr) end
		end
		local n = 0
		for _, d in ipairs(Workspace:GetDescendants()) do
			if n >= 150 then break end
			if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not charPart(d) then
				entry(d.Name, d)
				n += 1
			end
		end
		if n == 0 then
			local l = Instance.new("TextLabel")
			l.Size = UDim2.new(1, -8, 0, 24)
			l.BackgroundTransparency = 1
			l.Text = "no parts found"
			l.TextColor3 = Color3.fromRGB(110, 110, 128)
			l.Font = Enum.Font.Gotham
			l.TextSize = 12
			l.ZIndex = 9
			l.Parent = scroll
		end
	end

	btn.MouseButton1Click:Connect(function()
		for pg in pairs(pickers) do pg.Visible = false end
		fill()
		panel.Visible = true
	end)
	return row
end

for _, f in ipairs(features) do
	local page = pages[f.cat]
	local row
	if f.kind == "toggle" then row = buildToggle(page, f)
	elseif f.kind == "slide" then row = buildSlider(page, f)
	elseif f.kind == "select" then row = buildSelect(page, f)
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
	for pg in pairs(pickers) do pg.Visible = false end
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
			t.Size = UDim2.new(1, -20, 0, 24)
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
		toast(res.msg or "done", not res.ok)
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
			if dir.Magnitude > 0 then hrp.CFrame += dir.Unit * S.speed * dt * 3 end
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
	local _, h = char()
	if h and S.god then h.MaxHealth = math.huge; h.Health = math.huge end
	if S.invis then setInvis(true) end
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

show("Character")
pcall(buildServerCategory)

local function unload()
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
