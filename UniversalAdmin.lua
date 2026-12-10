--!nocheck
-- UniversalAdmin
-- Client-side full admin for every map. Owner-only, auto-detected executor.
-- Load: loadstring(game:HttpGet("https://raw.githubusercontent.com/nangningtung/universal-admin/main/UniversalAdmin.lua"))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")

local LP = Players.LocalPlayer

if _G.__UA_core then
	pcall(function() _G.__UA_core.unload() end)
	_G.__UA_core = nil
end

-- CONFIG
local CONFIG = {
	AUTO_OWNER = true,              -- executor id becomes owner
	OWNER_IDS = {},                 -- add extra user ids here
	OWNER_NAMES = {},               -- add extra usernames here
	TOGGLE_KEY = Enum.KeyCode.RightShift,
}

local S = {
	god = false, fly = false, noclip = false, invis = false, fullbright = false,
	esp = false, xray = false, spin = false, infjump = false,
	speed = 16, jump = 50, fov = 70, gravity = 196.2,
}
local conns = {}
local drawings = {}
local flyBG

-- ACCESS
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

-- TOAST
local gui = Instance.new("ScreenGui")
gui.Name = "UniversalAdmin"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.IgnoreGuiInset = true
pcall(function() gui.Parent = game:GetService("CoreGui") end)
if not gui.Parent then gui.Parent = LP:WaitForChild("PlayerGui") end

local toastLbl = Instance.new("TextLabel")
toastLbl.Size = UDim2.new(0, 380, 0, 34)
toastLbl.Position = UDim2.new(0.5, -190, 0, 12)
toastLbl.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
toastLbl.BackgroundTransparency = 0.15
toastLbl.TextColor3 = Color3.fromRGB(120, 230, 160)
toastLbl.Font = Enum.Font.GothamMedium
toastLbl.TextSize = 14
toastLbl.Visible = false
toastLbl.Text = ""
Instance.new("UICorner", toastLbl).CornerRadius = UDim.new(0, 6)
toastLbl.Parent = gui

local function toast(msg, bad)
	toastLbl.Text = tostring(msg)
	toastLbl.TextColor3 = bad and Color3.fromRGB(255, 120, 120) or Color3.fromRGB(120, 230, 160)
	toastLbl.Visible = true
	task.delay(2.2, function()
		if toastLbl.Text == tostring(msg) then toastLbl.Visible = false end
	end)
end

-- UI HELPERS
local function corner(inst, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = inst
	return c
end

local function stroke(inst, col)
	local s = Instance.new("UIStroke")
	s.Color = col or Color3.fromRGB(52, 52, 62)
	s.Thickness = 1
	s.Parent = inst
	return s
end

-- ROOT
local root = Instance.new("Frame")
root.Size = UDim2.new(0, 420, 0, 520)
root.Position = UDim2.new(0, 40, 0, 60)
root.BackgroundColor3 = Color3.fromRGB(16, 16, 20)
root.BorderSizePixel = 0
root.Active = true
root.Draggable = true
root.ClipsDescendants = true
root.Parent = gui
corner(root, 10)
stroke(root)

local title = Instance.new("Frame")
title.Size = UDim2.new(1, 0, 0, 42)
title.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
title.BorderSizePixel = 0
title.Parent = root

local titleLbl = Instance.new("TextLabel")
titleLbl.Size = UDim2.new(1, -100, 1, 0)
titleLbl.Position = UDim2.new(0, 14, 0, 0)
titleLbl.BackgroundTransparency = 1
titleLbl.Font = Enum.Font.GothamBold
titleLbl.TextSize = 15
titleLbl.TextXAlignment = Enum.TextXAlignment.Left
titleLbl.TextColor3 = Color3.fromRGB(235, 235, 245)
titleLbl.Text = "UniversalAdmin"
titleLbl.Parent = title

local subLbl = Instance.new("TextLabel")
subLbl.Size = UDim2.new(1, -100, 0, 14)
subLbl.Position = UDim2.new(0, 14, 0, 24)
subLbl.BackgroundTransparency = 1
subLbl.Font = Enum.Font.Gotham
subLbl.TextSize = 11
subLbl.TextXAlignment = Enum.TextXAlignment.Left
subLbl.TextColor3 = Color3.fromRGB(120, 120, 140)
subLbl.Text = "owner: " .. LP.Name .. " | " .. LP.UserId
subLbl.Parent = title

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 30, 0, 30)
closeBtn.Position = UDim2.new(1, -38, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(40, 40, 48)
closeBtn.Text = "x"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.fromRGB(230, 230, 240)
closeBtn.Parent = title
corner(closeBtn, 6)
closeBtn.MouseButton1Click:Connect(function() gui.Enabled = not gui.Enabled end)

-- SEARCH
local searchBox = Instance.new("TextBox")
searchBox.Size = UDim2.new(1, -28, 0, 32)
searchBox.Position = UDim2.new(0, 14, 0, 52)
searchBox.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
searchBox.TextColor3 = Color3.fromRGB(230, 230, 240)
searchBox.PlaceholderText = "Search commands..."
searchBox.PlaceholderColor3 = Color3.fromRGB(100, 100, 118)
searchBox.Font = Enum.Font.Gotham
searchBox.TextSize = 13
searchBox.TextXAlignment = Enum.TextXAlignment.Left
searchBox.ClearTextOnFocus = false
searchBox.Parent = root
corner(searchBox, 6)
searchBox:GetPropertyChangedSignal("Text"):Connect(function() end)

local list = Instance.new("ScrollingFrame")
list.Size = UDim2.new(1, -28, 1, -108)
list.Position = UDim2.new(0, 14, 0, 92)
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.ScrollBarThickness = 5
list.ScrollBarImageColor3 = Color3.fromRGB(60, 60, 72)
list.CanvasSize = UDim2.new(0, 0, 0, 0)
list.Parent = root

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 6)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

-- FEATURE ENGINE
local features = {}
local function addFeature(name, kind, default, onChange, order)
	table.insert(features, { name = name, kind = kind, value = default, onChange = onChange, order = order or #features })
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

local function applyGravity()
	pcall(function() Workspace.Gravity = S.gravity end)
end

local function heal()
	local _, h = char()
	if h then h.Health = h.MaxHealth end
end

local function resetChar()
	local c = LP.Character
	if c then c:BreakJoints() end
end

local function rejoin()
	pcall(function() game:GetService("TeleportService"):Teleport(game.PlaceId, LP) end)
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

local function copyPosition()
	local _, _, hrp = char()
	if not hrp then return end
	if setclipboard then
		setclipboard(tostring(hrp.Position))
		toast("position copied")
	end
end

local function setInvis(on)
	local c = LP.Character
	if not c then return end
	for _, p in ipairs(c:GetDescendants()) do
		if p:IsA("BasePart") then
			p.LocalTransparencyModifier = on and 1 or 0
			if p.Name ~= "HumanoidRootPart" then
				p.Transparency = on and 1 or 0
			end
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
		Lighting.Brightness = 2
		Lighting.GlobalShadows = true
		Lighting.FogEnd = 100000
		Lighting.Ambient = Color3.fromRGB(70, 70, 70)
		Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
	end
end

local function charPart(d)
	local m = d:FindFirstAncestorOfClass("Model")
	return m and Players:GetPlayerFromCharacter(m) ~= nil
end

local function setXray(on)
	for _, d in ipairs(Workspace:GetDescendants()) do
		if d:IsA("BasePart") and not charPart(d) then
			d.LocalTransparencyModifier = on and 0.65 or 0
		end
	end
end

local espObjs = {}
local function removeEsp()
	for _, t in pairs(espObjs) do
		pcall(function() t.box:Remove() end)
		pcall(function() t.label:Remove() end)
	end
	espObjs = {}
end

local function setEsp(on)
	removeEsp()
	if on and not Drawing then
		toast("executor has no Drawing API", true)
		return
	end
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
				t.box.Filled = false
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

-- FEATURE DEFAULTS (armed through applyAll)
addFeature("God Mode", "toggle", false, function(v)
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
	toast("god " .. (v and "on" or "off"))
end)
addFeature("Heal", "button", nil, heal)
addFeature("Respawn", "button", nil, resetChar)
addFeature("Walk Speed", "slide", 16, function(v) S.speed = v; applySpeed() end)
addFeature("Jump Power", "slide", 50, function(v) S.jump = v; applyJump() end)
addFeature("Infinite Jump", "toggle", false, function(v) S.infjump = v end)
addFeature("Fly", "toggle", false, function(v)
	local _, _, hrp = char()
	if not hrp then
		S.fly = false
		if rows then end
		toast("no character", true)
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
	else
		if flyBG then flyBG:Destroy(); flyBG = nil end
	end
	toast("fly " .. (v and "on" or "off"))
end)
addFeature("Noclip", "toggle", false, function(v)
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
	toast("noclip " .. (v and "on" or "off"))
end)
addFeature("Invisible", "toggle", false, function(v) S.invis = v; setInvis(v); toast("invis " .. (v and "on" or "off")) end)
addFeature("Fullbright", "toggle", false, function(v) S.fullbright = v; setFullbright(v) end)
addFeature("X-Ray", "toggle", false, function(v) S.xray = v; setXray(v) end)
addFeature("Player ESP", "toggle", false, function(v) S.esp = v; setEsp(v) end)
addFeature("Camera FOV", "slide", 70, function(v) S.fov = v; applyFov() end)
addFeature("Gravity", "slide", 196.2, function(v) S.gravity = v; applyGravity() end)
addFeature("Teleport To", "select", nil, function(target)
	if typeof(target) == "Instance" and target:IsA("BasePart") then
		local _, _, hrp = char()
		if hrp then hrp.CFrame = target.CFrame + Vector3.new(0, 3, 0) end
	elseif typeof(target) == "Player" and target.Character then
		local hrp = target.Character:FindFirstChild("HumanoidRootPart")
		local _, _, mine = char()
		if hrp and mine then mine.CFrame = hrp.CFrame end
	elseif typeof(target) == "Vector3" then
		local _, _, hrp = char()
		if hrp then hrp.CFrame = CFrame.new(target + Vector3.new(0, 3, 0)) end
	end
	toast("teleported")
end)
addFeature("Refresh Teleport List", "button", nil, function()
	toast("list refreshed")
end)
addFeature("Copy Position", "button", nil, copyPosition)
addFeature("Server Hop", "button", nil, serverHop)
addFeature("Rejoin", "button", nil, rejoin)
addFeature("Unload Admin", "button", nil, function() _G.__UA_core.unload() end)

-- LEFT PANEL WIDGET BUILD
local rows = {}
local selectPanels = {}

local function makeRow(f)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, f.kind == "slide" and 46 or 34)
	row.BackgroundColor3 = Color3.fromRGB(23, 23, 29)
	row.BorderSizePixel = 0
	row.Parent = list
	corner(row, 6)
	row.LayoutOrder = f.order
	rows[f] = row

	if f.kind == "button" then
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 1, 0)
		btn.BackgroundTransparency = 1
		btn.Text = f.name
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 13
		btn.TextColor3 = Color3.fromRGB(220, 220, 235)
		btn.Parent = row
		btn.MouseButton1Click:Connect(function()
			local ok, err = pcall(f.onChange)
			if not ok then toast(tostring(err), true) end
		end)
		return row
	end

	if f.kind == "select" then
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 34)
		btn.BackgroundTransparency = 1
		btn.Text = f.name .. "  (open)"
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 13
		btn.TextXAlignment = Enum.TextXAlignment.Left
		btn.TextColor3 = Color3.fromRGB(220, 220, 235)
		btn.Parent = row
		corner(btn, 6)
		local pad = Instance.new("UIPadding", btn)
		pad.PaddingLeft = UDim.new(0, 10)

		local panel = Instance.new("ScrollingFrame")
		panel.Size = UDim2.new(1, -28, 0, 150)
		panel.Position = UDim2.new(0, 14, 0, 92)
		panel.BackgroundColor3 = Color3.fromRGB(13, 13, 17)
		panel.BorderSizePixel = 0
		panel.Visible = false
		panel.ZIndex = 5
		panel.ScrollBarThickness = 4
		panel.Parent = root
		corner(panel, 6)
		stroke(panel)
		selectPanels[panel] = true

		local pl = Instance.new("UIListLayout", panel)
		pl.Padding = UDim.new(0, 4)

		local function fill()
			for _, c in ipairs(panel:GetChildren()) do
				if c ~= pl then c:Destroy() end
			end
			local function entry(text, value)
				local b = Instance.new("TextButton")
				b.Size = UDim2.new(1, -8, 0, 26)
				b.BackgroundColor3 = Color3.fromRGB(25, 25, 32)
				b.Text = text
				b.Font = Enum.Font.Gotham
				b.TextSize = 12
				b.TextColor3 = Color3.fromRGB(210, 210, 225)
				b.TextXAlignment = Enum.TextXAlignment.Left
				b.ZIndex = 6
				b.Parent = panel
				corner(b, 4)
				local p = Instance.new("UIPadding", b)
				p.PaddingLeft = UDim.new(0, 8)
				b.MouseButton1Click:Connect(function()
					f.onChange(value)
					panel.Visible = false
				end)
			end
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= LP then entry(plr.Name .. " (player)", plr) end
			end
			local n = 0
			for _, d in ipairs(Workspace:GetDescendants()) do
				if n >= 200 then break end
				if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and not charPart(d) then
					entry(d.Name, d)
					n = n + 1
				end
			end
		end

		btn.MouseButton1Click:Connect(function()
			for p in pairs(selectPanels) do p.Visible = false end
			fill()
			panel.Visible = true
		end)
		return row
	end

	-- toggle
	if f.kind == "toggle" then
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
		f.paint = paint
		return row
	end

	-- slider
	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -20, 0, 20)
	lbl.Position = UDim2.new(0, 10, 0, 4)
	lbl.BackgroundTransparency = 1
	lbl.Text = f.name .. ": " .. tostring(f.value)
	lbl.Font = Enum.Font.GothamMedium
	lbl.TextSize = 12
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = Color3.fromRGB(220, 220, 235)
	lbl.Parent = row

	local trackBar = Instance.new("Frame")
	trackBar.Size = UDim2.new(1, -20, 0, 6)
	trackBar.Position = UDim2.new(0, 10, 0, 30)
	trackBar.BackgroundColor3 = Color3.fromRGB(45, 45, 55)
	trackBar.Parent = row
	corner(trackBar, 3)

	local fill = Instance.new("Frame")
	fill.Size = UDim2.new(0.5, 0, 1, 0)
	fill.BackgroundColor3 = Color3.fromRGB(100, 200, 140)
	fill.Parent = trackBar
	corner(fill, 3)

	local dragging = false
	local min = f.name == "Walk Speed" and 1 or (f.name == "Jump Power" and 1 or (f.name == "Camera FOV" and 30 or 0))
	local max = f.name == "Walk Speed" and 300 or (f.name == "Jump Power" and 400 or (f.name == "Camera FOV" and 120 or 400))
	fill.Size = UDim2.new(math.clamp((f.value - min) / (max - min), 0, 1), 0, 1, 0)

	local function upd(x)
		local rel = math.clamp((x - trackBar.AbsolutePosition.X) / trackBar.AbsoluteSize.X, 0, 1)
		local v = math.floor(min + (max - min) * rel)
		if f.name == "Gravity" then v = math.floor(v / 5) * 5 end
		f.value = v
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = f.name .. ": " .. v
		pcall(f.onChange, v)
	end

	trackBar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			upd(i.Position.X)
		end
	end)
	track(UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			upd(i.Position.X)
		end
	end))
	track(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end))
	return row
end

for _, f in ipairs(features) do makeRow(f) end
layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	list.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
end)

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower()
	for f, row in pairs(rows) do
		row.Visible = q == "" or f.name:lower():find(q, 1, true) ~= nil
	end
	for p in pairs(selectPanels) do p.Visible = false end
end)

-- RUNTIME LOOPS
track(RunService.RenderStepped:Connect(function(dt)
	-- fly movement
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
			if dir.Magnitude > 0 then
				hrp.CFrame += dir.Unit * S.speed * dt * 3
			end
		end
	end

	-- esp
	if S.esp then stepEsp() end
	-- spin
	if S.spin then
		local _, _, hrp = char()
		if hrp then hrp.CFrame *= CFrame.Angles(0, math.rad(8), 0) end
	end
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
		if not gui.Enabled then searchBox.Text = "" end
		gui.Enabled = not gui.Enabled
	end
end))

-- REAPPLY ON RESPAWN
track(LP.CharacterAdded:Connect(function(c)
	task.wait(1)
	applySpeed(); applyJump(); applyFov()
	local _, h = char()
	if h and S.god then h.MaxHealth = math.huge; h.Health = math.huge end
	if S.invis then setInvis(true) end
end))

-- MOBILE TOGGLE
local mgui = Instance.new("ScreenGui")
mgui.Name = "UniversalAdminMobile"
mgui.ResetOnSpawn = false
pcall(function() mgui.Parent = game:GetService("CoreGui") end)
if not mgui.Parent then mgui.Parent = LP:WaitForChild("PlayerGui") end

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

applySpeed(); applyJump(); applyFov()

local function unload()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	removeEsp()
	for _, d in ipairs(drawings) do pcall(function() d:Remove() end) end
	if flyBG then pcall(function() flyBG:Destroy() end) end
	pcall(function() gui:Destroy() end)
	pcall(function() mgui:Destroy() end)
	_G.__UA_core = nil
end

_G.__UA_core = { unload = unload }

toast("UniversalAdmin loaded - toggle: " .. CONFIG.TOGGLE_KEY.Name)
