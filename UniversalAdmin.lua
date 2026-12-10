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
	esp = false, espPlayers = false, espGens = false, espPallets = false, espVaults = false, espGates = false,
	espHooks = false, espHatch = false,
	espStyle = "Box + Label", espPalette = "Neon",
	xray = false, infjump = false, clicktp = false, fog = false,
	sprint = false, guihide = false, fpsboost = false, sit = false,
	speed = 16, jump = 50, fov = 70, gravity = 196.2, maxhp = 100, clock = 14, flyspeed = 60,
	bodyscale = 1, antivoid = false, ragdoll = false,
	vdAutoParry = false, vdMoonwalk = false, vdSurvFarm = false, vdKillFarm = false, vdAutoHeal = false,
	vdAutoGen = false, vdSkillCheck = false, vdAutoUnhook = false, vdAutoPallet = false, vdClearScreen = false, vdHitbox = false,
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

local CATEGORIES = { "Character", "Movement", "World", "Players", "Server", "Violence District", "Extras" }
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

local ESP_PALETTES = {
	Neon = {
		killer = Color3.fromRGB(255, 70, 70),
		survivor = Color3.fromRGB(100, 220, 255),
		gen = Color3.fromRGB(255, 220, 70),
		pallet = Color3.fromRGB(255, 150, 50),
		vault = Color3.fromRGB(190, 110, 255),
		gate = Color3.fromRGB(90, 255, 140),
		hook = Color3.fromRGB(255, 100, 120),
		hatch = Color3.fromRGB(200, 255, 255),
	},
	Pastel = {
		killer = Color3.fromRGB(255, 145, 165),
		survivor = Color3.fromRGB(150, 225, 255),
		gen = Color3.fromRGB(255, 240, 150),
		pallet = Color3.fromRGB(255, 195, 140),
		vault = Color3.fromRGB(210, 175, 255),
		gate = Color3.fromRGB(155, 245, 185),
		hook = Color3.fromRGB(255, 170, 185),
		hatch = Color3.fromRGB(210, 245, 255),
	},
	["High Contrast"] = {
		killer = Color3.fromRGB(255, 0, 0),
		survivor = Color3.fromRGB(0, 255, 255),
		gen = Color3.fromRGB(255, 255, 0),
		pallet = Color3.fromRGB(255, 128, 0),
		vault = Color3.fromRGB(255, 0, 255),
		gate = Color3.fromRGB(0, 255, 0),
		hook = Color3.fromRGB(255, 60, 120),
		hatch = Color3.fromRGB(255, 255, 255),
	},
	Monochrome = {
		killer = Color3.fromRGB(255, 255, 255),
		survivor = Color3.fromRGB(205, 205, 215),
		gen = Color3.fromRGB(175, 175, 185),
		pallet = Color3.fromRGB(150, 150, 160),
		vault = Color3.fromRGB(125, 125, 135),
		gate = Color3.fromRGB(235, 235, 240),
		hook = Color3.fromRGB(190, 190, 200),
		hatch = Color3.fromRGB(245, 245, 255),
	},
	Cyberpunk = {
		killer = Color3.fromRGB(255, 45, 145),
		survivor = Color3.fromRGB(0, 240, 255),
		gen = Color3.fromRGB(250, 230, 40),
		pallet = Color3.fromRGB(255, 110, 40),
		vault = Color3.fromRGB(160, 60, 255),
		gate = Color3.fromRGB(50, 255, 170),
		hook = Color3.fromRGB(255, 80, 170),
		hatch = Color3.fromRGB(140, 255, 250),
	},
}
local ESP_STYLES = { "Box + Label", "Tracer + Label", "Highlight", "Minimal" }
local ESP_PALETTE_NAMES = { "Neon", "Pastel", "High Contrast", "Monochrome", "Cyberpunk" }

local vdCache = { t = 0, gens = {}, pallets = {}, vaults = {}, gates = {}, hooks = {}, hatches = {} }
local function objPart(inst)
	if inst:IsA("BasePart") then return inst end
	if inst:IsA("Model") then return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart") end
	return nil
end

local function genProgress(gen)
	local prog = gen:GetAttribute("Progress")
	if type(prog) == "number" then return prog end
	local nv = gen:FindFirstChild("Progress", true)
	if nv and (nv:IsA("NumberValue") or nv:IsA("IntValue")) then return nv.Value end
	return nil
end

local function vdScanObjects(force)
	local now = os.clock()
	if not force and now - vdCache.t < 1.5 then return vdCache end
	vdCache.t = now
	vdCache.gens, vdCache.pallets, vdCache.vaults, vdCache.gates, vdCache.hooks, vdCache.hatches = {}, {}, {}, {}, {}, {}
	local seen = {}
	for _, d in ipairs(Workspace:GetDescendants()) do
		if not charPart(d) and (d:IsA("Model") or d:IsA("BasePart")) then
			local n = d.Name:lower()
			local targetList
			if n:find("generator", 1, true) or n == "gen" or n:match("^gen[%d_]") then
				targetList = vdCache.gens
			elseif n:find("pallet", 1, true) then
				targetList = vdCache.pallets
			elseif n:find("vault", 1, true) or n:find("window", 1, true) then
				targetList = vdCache.vaults
			elseif n:find("gate", 1, true) or n:find("exit", 1, true) then
				targetList = vdCache.gates
			elseif n:find("hook", 1, true) or n:find("cage", 1, true) then
				targetList = vdCache.hooks
			elseif n:find("hatch", 1, true) or n:find("trapdoor", 1, true) then
				targetList = vdCache.hatches
			end
			if targetList then
				local key = d:IsA("BasePart") and d.Parent and d.Parent:IsA("Model") and d.Parent or d
				if not seen[key] and objPart(key) then
					seen[key] = true
					table.insert(targetList, key)
				end
			end
		end
	end
	return vdCache
end

local function isKillerPlayer(pl)
	if not pl then return false end
	if pl.Team and pl.Team.Name:lower():find("killer", 1, true) then return true end
	local role = pl:GetAttribute("Role") or pl:GetAttribute("Team")
	if type(role) == "string" and role:lower():find("killer", 1, true) then return true end
	if pl:GetAttribute("IsKiller") == true then return true end
	for _, container in ipairs({ pl.Character, pl:FindFirstChild("Backpack") }) do
		if container then
			for _, item in ipairs(container:GetChildren()) do
				if item:IsA("Tool") then
					local tn = item.Name:lower()
					if tn:find("knife", 1, true) or tn:find("blade", 1, true) or tn:find("axe", 1, true)
						or tn:find("machete", 1, true) or tn:find("killer", 1, true) or tn:find("weapon", 1, true) then
						return true
					end
				end
			end
		end
	end
	return false
end

local espObjs = {}
local espInsts = {}
local function dropEsp()
	for _, t in pairs(espObjs) do
		pcall(function() if t.box then t.box:Remove() end end)
		pcall(function() if t.line then t.line:Remove() end end)
		pcall(function() if t.label then t.label:Remove() end end)
	end
	espObjs = {}
	for _, b in pairs(espInsts) do
		pcall(function() if b.hl then b.hl:Destroy() end end)
		pcall(function() if b.bb then b.bb:Destroy() end end)
	end
	espInsts = {}
end

local function anyEspEnabled()
	return S.esp or S.espPlayers or S.espGens or S.espPallets or S.espVaults or S.espGates or S.espHooks or S.espHatch
end

local function setDrawVisible(t, v)
	if t.box then t.box.Visible = v end
	if t.line then t.line.Visible = v end
	if t.label then t.label.Visible = v end
end

local function stepEsp()
	local pal = ESP_PALETTES[S.espPalette] or ESP_PALETTES.Neon
	local style = S.espStyle or "Box + Label"
	local cam = Workspace.CurrentCamera
	if not cam then return end

	local targets = {}
	if S.esp or S.espPlayers then
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then
				local hrp = pl.Character and pl.Character:FindFirstChild("HumanoidRootPart")
				if hrp then
					local killer = isKillerPlayer(pl)
					table.insert(targets, {
						key = pl,
						adornee = pl.Character,
						part = hrp,
						text = pl.Name .. (killer and " [KILLER]" or ""),
						color = killer and pal.killer or pal.survivor,
						scale = 1.6,
					})
				end
			end
		end
	end

	if S.espGens or S.espPallets or S.espVaults or S.espGates or S.espHooks or S.espHatch then
		local cache = vdScanObjects(false)
		local function pushList(enabled, list, tag, col)
			if not enabled then return end
			for _, obj in ipairs(list) do
				if obj.Parent then
					local p = objPart(obj)
					if p then
						local prog = genProgress(obj)
						local suffix = ""
						if type(prog) == "number" then
							suffix = prog >= 100 and " [DONE]" or (" " .. math.floor(prog) .. "%")
						end
						table.insert(targets, {
							key = obj,
							adornee = obj,
							part = p,
							text = tag .. suffix,
							color = col,
							scale = 1.0,
						})
					end
				end
			end
		end
		pushList(S.espGens, cache.gens, "Gen", pal.gen)
		pushList(S.espPallets, cache.pallets, "Pallet", pal.pallet)
		pushList(S.espVaults, cache.vaults, "Vault", pal.vault)
		pushList(S.espGates, cache.gates, "Gate", pal.gate)
		pushList(S.espHooks, cache.hooks, "Hook", pal.hook)
		pushList(S.espHatch, cache.hatches, "Hatch", pal.hatch)
	end

	local activeKeys = {}
	if style == "Highlight" then
		for _, tg in ipairs(targets) do
			activeKeys[tg.key] = true
			local b = espInsts[tg.key]
			if not b then
				local hl = Instance.new("Highlight")
				hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
				hl.FillTransparency = 0.65
				hl.OutlineTransparency = 0
				hl.Parent = tg.adornee

				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.new(0, 120, 0, 24)
				bb.AlwaysOnTop = true
				bb.StudsOffset = Vector3.new(0, 2.5, 0)
				bb.Parent = tg.part
				local tl = Instance.new("TextLabel")
				tl.Size = UDim2.new(1, 0, 1, 0)
				tl.BackgroundTransparency = 1
				tl.Font = Enum.Font.GothamBold
				tl.TextSize = 12
				tl.TextStrokeTransparency = 0.2
				tl.Parent = bb
				b = { hl = hl, bb = bb, tl = tl }
				espInsts[tg.key] = b
			end
			b.hl.FillColor = tg.color
			b.hl.OutlineColor = tg.color
			local dist = (cam.CFrame.Position - tg.part.Position).Magnitude
			b.tl.TextColor3 = tg.color
			b.tl.Text = tg.text .. " [" .. math.floor(dist) .. "m]"
		end
		for k, b in pairs(espInsts) do
			if not activeKeys[k] then
				pcall(function() b.hl:Destroy() end)
				pcall(function() b.bb:Destroy() end)
				espInsts[k] = nil
			end
		end
		return
	end

	if not Drawing then return end
	local vp = cam.ViewportSize or Vector2.new(1280, 720)
	local origin = Vector2.new(vp.X / 2, vp.Y)
	for _, tg in ipairs(targets) do
		activeKeys[tg.key] = true
		local t = espObjs[tg.key]
		if not t then
			t = {
				box = Drawing.new("Square"),
				line = Drawing.new("Line"),
				label = Drawing.new("Text"),
			}
			t.box.Thickness = 1.5
			t.line.Thickness = 1.5
			t.label.Size = 14
			t.label.Center = true
			t.label.Outline = true
			espObjs[tg.key] = t
		end
		local pos, onScreen = cam:WorldToViewportPoint(tg.part.Position)
		if onScreen and pos.Z > 0 then
			local dist = (cam.CFrame.Position - tg.part.Position).Magnitude
			local h = math.clamp(1e4 / pos.Z * tg.scale, 12, 260)
			local w = h * 0.55
			t.box.Color = tg.color
			t.line.Color = tg.color
			t.label.Color = tg.color
			t.box.Visible = (style == "Box + Label")
			if t.box.Visible then
				t.box.Size = Vector2.new(w, h)
				t.box.Position = Vector2.new(pos.X - w / 2, pos.Y - h / 2)
			end
			t.line.Visible = (style == "Tracer + Label")
			if t.line.Visible then
				t.line.From = origin
				t.line.To = Vector2.new(pos.X, pos.Y)
			end
			t.label.Text = tg.text .. " [" .. math.floor(dist) .. "m]"
			t.label.Position = Vector2.new(pos.X, pos.Y - h / 2 - 16)
			t.label.Visible = true
		else
			setDrawVisible(t, false)
		end
	end
	for k, t in pairs(espObjs) do
		if not activeKeys[k] then
			pcall(function() t.box:Remove() end)
			pcall(function() t.line:Remove() end)
			pcall(function() t.label:Remove() end)
			espObjs[k] = nil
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

-- VIOLENCE DISTRICT HELPERS
-- ponytail: generic Workspace/Remote heuristics; upgrade to exact PlaceId remote names if game updates
local function firePrompt(obj)
	if not obj then return false end
	local pp = obj:IsA("ProximityPrompt") and obj or obj:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not pp or not pp.Enabled then return false end
	if fireproximityprompt then
		pcall(function() fireproximityprompt(pp) end)
	else
		pcall(function()
			pp:InputHoldBegin()
			task.delay(math.min(pp.HoldDuration or 0.1, 0.25), function()
				pcall(function() pp:InputHoldEnd() end)
			end)
		end)
	end
	return true
end

local function fireRemoteByName(pattern)
	for _, r in ipairs(ReplicatedStorage:GetDescendants()) do
		if r:IsA("RemoteEvent") and r.Name:lower():find(pattern, 1, true) then
			pcall(function() r:FireServer() end)
			return true
		end
	end
	return false
end

local function setRagdoll(on)
	S.ragdoll = on
	local _, h = char()
	if not h then return end
	h.PlatformStand = on
	pcall(function()
		h:ChangeState(on and Enum.HumanoidStateType.Physics or Enum.HumanoidStateType.GettingUp)
	end)
end

local function giveToolPicker()
	local found, seen = {}, {}
	for _, container in ipairs({ ReplicatedStorage, game:GetService("StarterPack"), Workspace }) do
		for _, d in ipairs(container:GetDescendants()) do
			if d:IsA("Tool") and not seen[d.Name] then
				seen[d.Name] = true
				table.insert(found, { label = d.Name .. " (" .. container.Name .. ")", value = d })
			end
		end
	end
	if #found == 0 then return toast("no tools found in game", true) end
	table.sort(found, function(a, b) return a.label < b.label end)
	openChoice("Give Tool", found, function(tool)
		local bp = LP:FindFirstChild("Backpack")
		if bp and tool then
			pcall(function() tool:Clone().Parent = bp end)
			toast("gave " .. tool.Name)
		end
	end)
end

local function vdGun()
	local c, h = char()
	local bp = LP:FindFirstChild("Backpack")
	local function isGun(t)
		local n = t.Name:lower()
		return n:find("gun", 1, true) or n:find("pistol", 1, true) or n:find("rifle", 1, true) or n:find("revolver", 1, true)
	end
	local tool
	if c then
		for _, t in ipairs(c:GetChildren()) do
			if t:IsA("Tool") and isGun(t) then tool = t break end
		end
	end
	if not tool and bp then
		for _, t in ipairs(bp:GetChildren()) do
			if t:IsA("Tool") and isGun(t) then tool = t break end
		end
	end
	if not tool and bp then
		for _, container in ipairs({ ReplicatedStorage, game:GetService("StarterPack"), Workspace }) do
			for _, d in ipairs(container:GetDescendants()) do
				if d:IsA("Tool") and isGun(d) then
					tool = d:Clone()
					tool.Parent = bp
					break
				end
			end
			if tool then break end
		end
	end
	if not tool then return toast("no gun tool found", true) end
	if h then pcall(function() h:EquipTool(tool) end) end
	pcall(function() tool:Activate() end)
	toast("equipped " .. tool.Name)
end

local function instantEscape()
	local _, _, hrp = char()
	if not hrp then return toast("no character", true) end
	local cache = vdScanObjects(true)
	local best, bestDist = nil, math.huge
	for _, g in ipairs(cache.gates) do
		local p = objPart(g)
		if p then
			local d = (p.Position - hrp.Position).Magnitude
			if d < bestDist then best, bestDist = g, d end
		end
	end
	if not best then return toast("no exit gate found", true) end
	local gp = objPart(best)
	hrp.CFrame = gp.CFrame + Vector3.new(0, 3, 0)
	firePrompt(best)
	if firetouchinterest then
		pcall(function()
			firetouchinterest(hrp, gp, 0)
			firetouchinterest(hrp, gp, 1)
		end)
	end
	toast("teleported to exit gate")
end

local vdStepT = { parry = 0, heal = 0, surv = 0, kill = 0, gen = 0, skill = 0, unhook = 0, pallet = 0, hitbox = 0 }
local vdClearSaved = {}
local function setClearScreen(on)
	S.vdClearScreen = on
	for _, eff in ipairs(Lighting:GetChildren()) do
		if eff:IsA("BlurEffect") or eff:IsA("ColorCorrectionEffect") or eff:IsA("BloomEffect") or eff:IsA("SunRaysEffect") then
			if on then
				if vdClearSaved[eff] == nil then vdClearSaved[eff] = eff.Enabled end
				eff.Enabled = false
			elseif vdClearSaved[eff] ~= nil then
				eff.Enabled = vdClearSaved[eff]
			end
		end
	end
	local pg = LP:FindFirstChild("PlayerGui")
	if pg then
		for _, g in ipairs(pg:GetDescendants()) do
			if g:IsA("GuiObject") and not g:IsDescendantOf(gui) then
				local n = g.Name:lower()
				if n:find("blind", 1, true) or n:find("flash", 1, true) or n:find("blood", 1, true) or n:find("vignette", 1, true) or n:find("hurt", 1, true) then
					g.Visible = not on
				end
			end
		end
	end
	if not on then vdClearSaved = {} end
end

local function applyHitbox(on)
	S.vdHitbox = on
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= LP and not isKillerPlayer(pl) then
			local _, _, ohrp = charOfPlayer(pl)
			if ohrp then
				pcall(function()
					if on then
						ohrp.Size = Vector3.new(10, 10, 10)
						ohrp.Transparency = 0.7
						ohrp.CanCollide = false
					else
						ohrp.Size = Vector3.new(2, 2, 1)
						ohrp.Transparency = 1
					end
				end)
			end
		end
	end
end

local function stepViolenceDistrict()
	local c, h, hrp = char()
	if not c or not h or not hrp then return end
	local now = os.clock()

	if S.vdMoonwalk then
		if h.MoveDirection.Magnitude > 0.05 then
			h.AutoRotate = false
			local back = Vector3.new(-h.MoveDirection.X, 0, -h.MoveDirection.Z)
			if back.Magnitude > 0.01 then
				hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + back)
			end
		else
			h.AutoRotate = true
		end
	end

	if S.vdAutoParry and now - vdStepT.parry > 0.14 then
		vdStepT.parry = now
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then
				local _, oh, ohrp = charOfPlayer(pl)
				if ohrp and oh and oh.Health > 0 and (ohrp.Position - hrp.Position).Magnitude <= 14 then
					if isKillerPlayer(pl) or (pl.Character and pl.Character:FindFirstChildOfClass("Tool")) then
						if not fireRemoteByName("parry") and not fireRemoteByName("block") then
							local tool = c:FindFirstChildOfClass("Tool")
							if tool then pcall(function() tool:Activate() end) end
							if keypress then pcall(function() keypress(0x46); task.delay(0.05, function() keyrelease(0x46) end) end) end
						end
						break
					end
				end
			end
		end
	end

	if S.vdAutoHeal and now - vdStepT.heal > 0.35 then
		vdStepT.heal = now
		if h.Health < h.MaxHealth then
			local healed = false
			for _, container in ipairs({ c, LP:FindFirstChild("Backpack") }) do
				if container then
					for _, t in ipairs(container:GetChildren()) do
						if t:IsA("Tool") and (t.Name:lower():find("med", 1, true) or t.Name:lower():find("heal", 1, true)) then
							pcall(function() h:EquipTool(t); t:Activate() end)
							healed = true
							break
						end
					end
				end
				if healed then break end
			end
			if not healed then
				for _, d in ipairs(Workspace:GetDescendants()) do
					if d:IsA("ProximityPrompt") and d.Enabled then
						local act = (d.ActionText .. " " .. d.ObjectText):lower()
						if act:find("heal", 1, true) or act:find("med", 1, true) then
							firePrompt(d)
							healed = true
							break
						end
					end
				end
			end
			if not healed then fireRemoteByName("heal") end
		end
	end

	if S.vdSurvFarm and now - vdStepT.surv > 0.4 then
		vdStepT.surv = now
		local cache = vdScanObjects(false)
		local dangerPos = nil
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP and isKillerPlayer(pl) then
				local _, _, ohrp = charOfPlayer(pl)
				if ohrp and (ohrp.Position - hrp.Position).Magnitude < 26 then
					dangerPos = ohrp.Position
					break
				end
			end
		end
		local bestGen, bestScore = nil, dangerPos and -1 or math.huge
		for _, gen in ipairs(cache.gens) do
			local gp = objPart(gen)
			local pp = gen:FindFirstChildWhichIsA("ProximityPrompt", true)
			local prog = gen:GetAttribute("Progress")
			local done = (type(prog) == "number" and prog >= 100) or (pp and not pp.Enabled)
			if gp and not done then
				local score = dangerPos and (gp.Position - dangerPos).Magnitude or (gp.Position - hrp.Position).Magnitude
				if (dangerPos and score > bestScore) or (not dangerPos and score < bestScore) then
					bestGen, bestScore = gen, score
				end
			end
		end
		if bestGen then
			local gp = objPart(bestGen)
			if (gp.Position - hrp.Position).Magnitude > 6 then
				hrp.CFrame = gp.CFrame * CFrame.new(0, 2, 4)
			end
			firePrompt(bestGen)
		elseif #cache.gates > 0 then
			instantEscape()
		end
	end

	if S.vdAutoGen and not S.vdSurvFarm and now - vdStepT.gen > 0.35 then
		vdStepT.gen = now
		local cache = vdScanObjects(false)
		local bestGen, bestDist = nil, 18
		for _, gen in ipairs(cache.gens) do
			local gp = objPart(gen)
			local pp = gen:FindFirstChildWhichIsA("ProximityPrompt", true)
			local prog = gen:GetAttribute("Progress")
			local done = (type(prog) == "number" and prog >= 100) or (pp and not pp.Enabled)
			if gp and not done then
				local d = (gp.Position - hrp.Position).Magnitude
				if d <= bestDist then bestGen, bestDist = gen, d end
			end
		end
		if bestGen then
			firePrompt(bestGen)
		end
	end

	if S.vdSkillCheck and now - vdStepT.skill > 0.06 then
		vdStepT.skill = now
		local pg = LP:FindFirstChild("PlayerGui")
		if pg then
			for _, g in ipairs(pg:GetDescendants()) do
				if g:IsA("GuiObject") and g.Visible and g.Name:lower():find("skill", 1, true) then
					local needle, zone
					for _, ch in ipairs(g:GetDescendants()) do
						if ch:IsA("GuiObject") and ch.Visible then
							local cn = ch.Name:lower()
							if cn:find("needle", 1, true) or cn:find("cursor", 1, true) or cn:find("pointer", 1, true) then
								needle = ch
							elseif cn:find("zone", 1, true) or cn:find("target", 1, true) or cn:find("success", 1, true) or cn:find("good", 1, true) then
								zone = ch
							end
						end
					end
					if needle and zone then
						local nx = needle.AbsolutePosition.X + needle.AbsoluteSize.X * 0.5
						local zx1 = zone.AbsolutePosition.X
						local zx2 = zx1 + zone.AbsoluteSize.X
						local rotHit = math.abs((needle.Rotation % 360) - (zone.Rotation % 360)) <= 18
						if (nx >= zx1 and nx <= zx2) or rotHit then
							if keypress then pcall(function() keypress(0x20); task.delay(0.04, function() keyrelease(0x20) end) end) end
							pcall(function() game:GetService("VirtualUser"):ClickButton1(Vector2.new()) end)
							fireRemoteByName("skillcheck")
							vdStepT.skill = now + 0.35
							break
						end
					end
				end
			end
		end
	end

	if S.vdAutoUnhook and now - vdStepT.unhook > 0.35 then
		vdStepT.unhook = now
		local cache = vdScanObjects(false)
		local rescued = false
		for _, hk in ipairs(cache.hooks) do
			local hp = objPart(hk)
			if hp and (hp.Position - hrp.Position).Magnitude <= 16 then
				firePrompt(hk)
				rescued = true
				break
			end
		end
		if not rescued then
			for _, d in ipairs(Workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") and d.Enabled then
					local act = (d.ActionText .. " " .. d.ObjectText):lower()
					if act:find("unhook", 1, true) or act:find("rescue", 1, true) or act:find("save", 1, true) then
						local p = d.Parent and (d.Parent:IsA("BasePart") and d.Parent or d.Parent:FindFirstChildWhichIsA("BasePart"))
						if p and (p.Position - hrp.Position).Magnitude <= 16 then
							firePrompt(d)
							rescued = true
							break
						end
					end
				end
			end
		end
		if rescued then fireRemoteByName("unhook") end
	end

	if S.vdAutoPallet and now - vdStepT.pallet > 0.45 then
		vdStepT.pallet = now
		local killerPos = nil
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP and isKillerPlayer(pl) then
				local _, oh, ohrp = charOfPlayer(pl)
				if ohrp and oh and oh.Health > 0 and (ohrp.Position - hrp.Position).Magnitude <= 14 then
					killerPos = ohrp.Position
					break
				end
			end
		end
		if killerPos then
			local cache = vdScanObjects(false)
			for _, pal in ipairs(cache.pallets) do
				local pp = objPart(pal)
				if pp and (pp.Position - hrp.Position).Magnitude <= 12 and (pp.Position - killerPos).Magnitude <= 11 then
					firePrompt(pal)
					fireRemoteByName("pallet")
					break
				end
			end
		end
	end

	if S.vdClearScreen and now - vdStepT.hitbox > 0.6 then
		setClearScreen(true)
	end

	if S.vdHitbox and now - vdStepT.hitbox > 0.6 then
		vdStepT.hitbox = now
		applyHitbox(true)
	elseif S.vdClearScreen and now - vdStepT.hitbox > 0.6 then
		vdStepT.hitbox = now
	end

	if S.vdKillFarm and now - vdStepT.kill > 0.25 then
		vdStepT.kill = now
		local bestPl, bestDist = nil, math.huge
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP and not isKillerPlayer(pl) then
				local _, oh, ohrp = charOfPlayer(pl)
				if oh and oh.Health > 0 and ohrp then
					local d = (ohrp.Position - hrp.Position).Magnitude
					if d < bestDist then bestPl, bestDist = ohrp, d end
				end
			end
		end
		if bestPl then
			hrp.CFrame = bestPl.CFrame * CFrame.new(0, 0, 2.5)
			local tool = c:FindFirstChildOfClass("Tool")
			if not tool then
				local bp = LP:FindFirstChild("Backpack")
				tool = bp and bp:FindFirstChildOfClass("Tool")
				if tool then pcall(function() h:EquipTool(tool) end) end
			end
			if tool then pcall(function() tool:Activate() end) end
			pcall(function() game:GetService("VirtualUser"):ClickButton1(Vector2.new()) end)
		end
	end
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

local function openChoice(titleText, items, onPick)
	closePicker()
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
	box.Size = UDim2.new(0, 360, 0, 320)
	box.Position = UDim2.new(0.5, -180, 0.5, -160)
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
	head.Text = titleText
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

	local list = Instance.new("ScrollingFrame")
	list.Size = UDim2.new(1, -24, 1, -48)
	list.Position = UDim2.new(0, 12, 0, 38)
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

	for _, it in ipairs(items) do
		local label = type(it) == "table" and it.label or tostring(it)
		local val = type(it) == "table" and it.value or it
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, -6, 0, 28)
		b.BackgroundColor3 = Color3.fromRGB(28, 28, 36)
		b.Text = label
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.TextColor3 = Color3.fromRGB(220, 220, 235)
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.ZIndex = 32
		b.Parent = list
		corner(b, 5)
		local bp = Instance.new("UIPadding", b)
		bp.PaddingLeft = UDim.new(0, 8)
		b.MouseButton1Click:Connect(function()
			closePicker()
			onPick(val, it)
		end)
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
	if v and not Drawing and S.espStyle ~= "Highlight" then
		S.espStyle = "Highlight"
		toast("no Drawing API, using Highlight")
	end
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

-- KEYBINDS & CONFIG PROFILES
local toggleControls, sliderControls, buttonControls = {}, {}, {}
local keybinds = { ["Toggle Panel"] = CONFIG.TOGGLE_KEY }
local pendingBind = nil

local function setToggleState(name, val)
	local ctrl = toggleControls[name]
	if not ctrl then return end
	ctrl.feature.value = val
	ctrl.paint()
	pcall(ctrl.feature.onChange, val)
end

local function setSliderState(name, val)
	local ctrl = sliderControls[name]
	if not ctrl then return end
	ctrl.setValue(val)
end

local BINDABLE = {
	"Toggle Panel",
	"Auto Skill Check",
	"Auto Repair Generator",
	"Auto Parry",
	"Auto Heal",
	"Auto Moonwalk",
	"Instant Escape",
	"Survivor Auto Farm",
	"Killer Auto Farm",
	"VD ESP (All)",
	"ESP: Players",
	"ESP: Generators",
	"ESP: Pallets",
	"ESP: Vaults",
	"ESP: Gates",
	"Fly",
	"Noclip",
	"God Mode",
	"Player ESP",
}

local function openKeybindManager()
	local items = {}
	for _, name in ipairs(BINDABLE) do
		local kc = keybinds[name]
		local keyText = kc and kc.Name or "None"
		table.insert(items, { label = name .. "   [" .. keyText .. "]", value = name })
	end
	openChoice("Keybind Manager (click to bind)", items, function(name)
		pendingBind = name
		toast("Press key for " .. name .. " (Esc = clear)")
	end)
end

local PROFILE_DIR = "UniversalAdmin"
local PROFILE_FILE = PROFILE_DIR .. "/profiles.json"
local HttpService = game:GetService("HttpService")
_G.__UA_profiles = _G.__UA_profiles or {}

local function readProfiles()
	if isfile and readfile then
		local ok, raw = pcall(function()
			if isfile(PROFILE_FILE) then return readfile(PROFILE_FILE) end
			return nil
		end)
		if ok and type(raw) == "string" and #raw > 0 then
			local okDec, tbl = pcall(function() return HttpService:JSONDecode(raw) end)
			if okDec and type(tbl) == "table" then
				_G.__UA_profiles = tbl
				return tbl
			end
		end
	end
	return _G.__UA_profiles
end

local function writeProfiles(tbl)
	_G.__UA_profiles = tbl
	if writefile then
		pcall(function()
			if isfolder and makefolder and not isfolder(PROFILE_DIR) then makefolder(PROFILE_DIR) end
			writefile(PROFILE_FILE, HttpService:JSONEncode(tbl))
		end)
	end
end

local function exportState()
	local kb = {}
	for k, kc in pairs(keybinds) do
		if kc then kb[k] = kc.Name end
	end
	local toggles, slides = {}, {}
	for name, ctrl in pairs(toggleControls) do toggles[name] = ctrl.feature.value end
	for name, ctrl in pairs(sliderControls) do slides[name] = ctrl.feature.value end
	return {
		espStyle = S.espStyle,
		espPalette = S.espPalette,
		toggles = toggles,
		slides = slides,
		keybinds = kb,
	}
end

local function refreshVdStyleLabels()
	if buttonControls["ESP Style"] then
		buttonControls["ESP Style"].Text = "ESP Style: " .. S.espStyle
	end
	if buttonControls["ESP Color Palette"] then
		buttonControls["ESP Color Palette"].Text = "ESP Palette: " .. S.espPalette
	end
end

local function applyProfileData(data)
	if type(data) ~= "table" then return end
	if data.espStyle then S.espStyle = data.espStyle end
	if data.espPalette then S.espPalette = data.espPalette end
	dropEsp()
	refreshVdStyleLabels()
	for name, val in pairs(data.toggles or {}) do setToggleState(name, val == true) end
	for name, val in pairs(data.slides or {}) do setSliderState(name, val) end
	if type(data.keybinds) == "table" then
		keybinds = {}
		for k, kn in pairs(data.keybinds) do
			local okKc, kc = pcall(function() return Enum.KeyCode[kn] end)
			if okKc and kc then keybinds[k] = kc end
		end
		if not keybinds["Toggle Panel"] then keybinds["Toggle Panel"] = CONFIG.TOGGLE_KEY end
	end
end

local function tpNearestGen()
	local _, _, hrp = char()
	if not hrp then return toast("no character", true) end
	local cache = vdScanObjects(true)
	local bestGen, bestDist = nil, math.huge
	for _, gen in ipairs(cache.gens) do
		local gp = objPart(gen)
		local pp = gen:FindFirstChildWhichIsA("ProximityPrompt", true)
		local prog = gen:GetAttribute("Progress")
		local done = (type(prog) == "number" and prog >= 100) or (pp and not pp.Enabled)
		if gp and not done then
			local d = (gp.Position - hrp.Position).Magnitude
			if d < bestDist then bestGen, bestDist = gen, d end
		end
	end
	if not bestGen then return toast("no unfinished generator", true) end
	hrp.CFrame = objPart(bestGen).CFrame * CFrame.new(0, 2, 4)
	toast("teleported to generator")
end

local function tpNearestHatch()
	local _, _, hrp = char()
	if not hrp then return toast("no character", true) end
	local cache = vdScanObjects(true)
	local best, bestDist = nil, math.huge
	for _, h in ipairs(cache.hatches) do
		local hp = objPart(h)
		if hp then
			local d = (hp.Position - hrp.Position).Magnitude
			if d < bestDist then best, bestDist = h, d end
		end
	end
	if not best then return toast("no hatch found", true) end
	hrp.CFrame = objPart(best).CFrame * CFrame.new(0, 3, 0)
	toast("teleported to hatch")
end

local function nextInList(list, cur)
	for i, v in ipairs(list) do
		if v == cur then return list[(i % #list) + 1] end
	end
	return list[1]
end

local VD_ESP_TOGGLES = { "ESP: Players", "ESP: Generators", "ESP: Pallets", "ESP: Vaults", "ESP: Gates", "ESP: Hooks", "ESP: Hatch" }

-- VIOLENCE DISTRICT CATEGORY
add("Violence District", "SURVIVOR & COMBAT", "header", Color3.fromRGB(95, 200, 255))
add("Violence District", "Auto Skill Check", "toggle", false, function(v) S.vdSkillCheck = v end)
add("Violence District", "Auto Repair Generator", "toggle", false, function(v) S.vdAutoGen = v end)
add("Violence District", "Auto Parry", "toggle", false, function(v) S.vdAutoParry = v end)
add("Violence District", "Auto Heal", "toggle", false, function(v) S.vdAutoHeal = v end)
add("Violence District", "Auto Unhook", "toggle", false, function(v) S.vdAutoUnhook = v end)
add("Violence District", "Auto Pallet Drop", "toggle", false, function(v) S.vdAutoPallet = v end)
add("Violence District", "Auto Moonwalk", "toggle", false, function(v)
	S.vdMoonwalk = v
	if not v then
		local _, h = char()
		if h then h.AutoRotate = true end
	end
end)
add("Violence District", "Clear Screen / Anti-Blind", "toggle", false, setClearScreen)

add("Violence District", "TELEPORT & FARM", "header", Color3.fromRGB(255, 180, 75))
add("Violence District", "Instant Escape", "button", nil, instantEscape)
add("Violence District", "TP Nearest Generator", "button", nil, tpNearestGen)
add("Violence District", "TP Nearest Hatch", "button", nil, tpNearestHatch)
add("Violence District", "Survivor Auto Farm", "toggle", false, function(v) S.vdSurvFarm = v end)
add("Violence District", "Killer Auto Farm", "toggle", false, function(v) S.vdKillFarm = v end)
add("Violence District", "Hitbox Expander", "toggle", false, applyHitbox)

add("Violence District", "ESP & VISUAL", "header", Color3.fromRGB(140, 240, 160))
add("Violence District", "VD ESP (All)", "toggle", false, function(v)
	for _, name in ipairs(VD_ESP_TOGGLES) do setToggleState(name, v) end
end)
add("Violence District", "ESP: Players", "toggle", false, function(v) S.espPlayers = v; dropEsp() end)
add("Violence District", "ESP: Generators", "toggle", false, function(v) S.espGens = v; dropEsp() end)
add("Violence District", "ESP: Pallets", "toggle", false, function(v) S.espPallets = v; dropEsp() end)
add("Violence District", "ESP: Vaults", "toggle", false, function(v) S.espVaults = v; dropEsp() end)
add("Violence District", "ESP: Gates", "toggle", false, function(v) S.espGates = v; dropEsp() end)
add("Violence District", "ESP: Hooks", "toggle", false, function(v) S.espHooks = v; dropEsp() end)
add("Violence District", "ESP: Hatch", "toggle", false, function(v) S.espHatch = v; dropEsp() end)
add("Violence District", "ESP Style", "button", nil, function()
	if not Drawing then
		S.espStyle = "Highlight"
		refreshVdStyleLabels()
		return toast("no Drawing API, Highlight only", true)
	end
	S.espStyle = nextInList(ESP_STYLES, S.espStyle)
	dropEsp()
	refreshVdStyleLabels()
	toast("ESP Style: " .. S.espStyle)
end)
add("Violence District", "ESP Color Palette", "button", nil, function()
	S.espPalette = nextInList(ESP_PALETTE_NAMES, S.espPalette)
	dropEsp()
	refreshVdStyleLabels()
	toast("ESP Palette: " .. S.espPalette)
end)

add("Violence District", "CONFIG & PROFILES", "header", Color3.fromRGB(185, 145, 255))
add("Violence District", "Quick Save", "button", nil, function()
	local all = readProfiles()
	all["default"] = exportState()
	writeProfiles(all)
	toast("saved: default")
end)
add("Violence District", "Quick Load", "button", nil, function()
	local all = readProfiles()
	if not all["default"] then return toast("no quick save yet", true) end
	applyProfileData(all["default"])
	toast("loaded: default")
end)
add("Violence District", "Keybind Manager", "button", nil, openKeybindManager)
add("Violence District", "Manage Profiles", "button", nil, function()
	openChoice("Config Profiles", {
		{ label = "Save New Profile...", value = "save" },
		{ label = "Load Profile...", value = "load" },
		{ label = "Delete Profile...", value = "delete" },
	}, function(act)
		if act == "save" then
			dialog("Save Config Profile", { { name = "Profile Name", type = "text", default = "default" } }, function(vals)
				local pname = tostring(vals[1] or ""):gsub("^%s+", ""):gsub("%s+$", "")
				if pname == "" then return toast("invalid profile name", true) end
				local all = readProfiles()
				all[pname] = exportState()
				writeProfiles(all)
				toast("saved profile: " .. pname)
			end)
		elseif act == "load" or act == "delete" then
			local all = readProfiles()
			local items = {}
			for pname in pairs(all) do table.insert(items, { label = pname, value = pname }) end
			table.sort(items, function(a, b) return a.value < b.value end)
			if #items == 0 then return toast("no saved profiles", true) end
			openChoice(act == "load" and "Load Config Profile" or "Delete Config Profile", items, function(pname)
				if act == "load" then
					applyProfileData(all[pname])
					toast("loaded profile: " .. pname)
				else
					all[pname] = nil
					writeProfiles(all)
					toast("deleted profile: " .. pname)
				end
			end)
		end
	end)
end)

add("Violence District", "ADMIN / EXTRA", "header", Color3.fromRGB(255, 100, 120))
add("Violence District", "Gun", "button", nil, vdGun)
add("Violence District", "Ragdoll", "toggle", false, setRagdoll)
add("Violence District", "Give Tool", "button", nil, giveToolPicker)
add("Violence District", "Kill All", "button", nil, killAllPlayers)

-- ROW BUILDERS
local rowByFeature = {}

local function attach(page, row)
	row.Parent = page
end

local DANGER_ROWS = { ["Kill All"] = true, ["Killer Auto Farm"] = true }
local MODE_ROWS = { ["ESP Style"] = true, ["ESP Color Palette"] = true }

local function buildHeader(page, f)
	local col = typeof(f.value) == "Color3" and f.value or Color3.fromRGB(110, 165, 255)
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 22)
	row.BackgroundTransparency = 1
	attach(page, row)

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(0, 3, 0, 12)
	bar.Position = UDim2.new(0, 2, 0.5, -6)
	bar.BackgroundColor3 = col
	bar.BorderSizePixel = 0
	bar.Parent = row
	corner(bar, 2)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -12, 1, 0)
	lbl.Position = UDim2.new(0, 10, 0, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = f.name
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 11
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextColor3 = col
	lbl.Parent = row
	return row
end

local function buildButton(page, name, cb)
	local danger = DANGER_ROWS[name]
	local row = Instance.new("TextButton")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = danger and Color3.fromRGB(34, 22, 26) or Color3.fromRGB(23, 23, 29)
	row.Text = name
	row.Font = Enum.Font.GothamMedium
	row.TextSize = 13
	row.TextColor3 = danger and Color3.fromRGB(255, 130, 140) or Color3.fromRGB(220, 220, 235)
	row.TextXAlignment = Enum.TextXAlignment.Left
	row.AutoButtonColor = true
	attach(page, row)
	corner(row, 6)
	local p = Instance.new("UIPadding", row)
	p.PaddingLeft = UDim.new(0, 10)

	local badge = Instance.new("TextLabel")
	badge.Size = UDim2.new(0, 42, 0, 16)
	badge.Position = UDim2.new(1, -50, 0.5, -8)
	badge.BackgroundColor3 = danger and Color3.fromRGB(70, 30, 38) or Color3.fromRGB(34, 34, 44)
	badge.Text = danger and "KILL" or (MODE_ROWS[name] and "MODE" or (name:sub(1, 3) == "TP " and "TP" or "ACT"))
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 9
	badge.TextColor3 = danger and Color3.fromRGB(255, 160, 170) or Color3.fromRGB(150, 155, 180)
	badge.Parent = row
	corner(badge, 4)

	row.MouseButton1Click:Connect(function()
		local ok, err = pcall(cb)
		if not ok then toast(tostring(err), true) end
	end)
	return row
end

local function buildToggle(page, f)
	local danger = DANGER_ROWS[f.name]
	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, -8, 0, 32)
	row.BackgroundColor3 = danger and Color3.fromRGB(34, 22, 26) or Color3.fromRGB(23, 23, 29)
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
	lbl.TextColor3 = danger and Color3.fromRGB(255, 130, 140) or Color3.fromRGB(220, 220, 235)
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
	toggleControls[f.name] = { feature = f, paint = paint }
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

	local function setValue(v)
		v = math.clamp(math.floor(tonumber(v) or lo), lo, hi)
		if f.name == "Gravity" then v = math.floor(v / 5) * 5 end
		local rel = math.clamp((v - lo) / (hi - lo), 0, 1)
		f.value = v
		fill.Size = UDim2.new(rel, 0, 1, 0)
		lbl.Text = f.name .. ": " .. v
		pcall(f.onChange, v)
	end

	local function setFrom(x)
		local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		setValue(lo + (hi - lo) * rel)
	end

	sliderControls[f.name] = { feature = f, setValue = setValue }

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

local vdStatusLbl
if pages["Violence District"] then
	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, -8, 0, 28)
	bar.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	bar.Parent = pages["Violence District"]
	corner(bar, 6)
	stroke(bar, Color3.fromRGB(55, 90, 145))

	vdStatusLbl = Instance.new("TextLabel")
	vdStatusLbl.Size = UDim2.new(1, -16, 1, 0)
	vdStatusLbl.Position = UDim2.new(0, 8, 0, 0)
	vdStatusLbl.BackgroundTransparency = 1
	vdStatusLbl.Text = "Killer: -   |   Gen: 0/0"
	vdStatusLbl.Font = Enum.Font.GothamMedium
	vdStatusLbl.TextSize = 11
	vdStatusLbl.TextXAlignment = Enum.TextXAlignment.Left
	vdStatusLbl.TextColor3 = Color3.fromRGB(165, 200, 255)
	vdStatusLbl.Parent = bar
end

local featureByName = {}
for _, f in ipairs(features) do
	local page = pages[f.cat]
	local row
	if f.kind == "header" then
		row = buildHeader(page, f)
	elseif f.kind == "toggle" then
		row = buildToggle(page, f)
	elseif f.kind == "slide" then
		row = buildSlider(page, f)
	else
		row = buildButton(page, f.name, f.onChange)
		buttonControls[f.name] = row
	end
	rowByFeature[f] = row
	if f.kind ~= "header" then featureByName[f.name] = f end
end
refreshVdStyleLabels()

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower()
	for f, row in pairs(rowByFeature) do
		if f.kind == "header" then
			row.Visible = (q == "")
		elseif q == "" or f.name:lower():find(q, 1, true) then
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
local vdStatusT = 0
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
	if anyEspEnabled() then stepEsp() end
	if S.vdAutoParry or S.vdMoonwalk or S.vdSurvFarm or S.vdKillFarm or S.vdAutoHeal or S.vdAutoGen or S.vdSkillCheck or S.vdAutoUnhook or S.vdAutoPallet or S.vdClearScreen or S.vdHitbox then
		stepViolenceDistrict()
	end
	if vdStatusLbl and pages["Violence District"] and pages["Violence District"].Visible then
		local now = os.clock()
		if now - vdStatusT > 0.5 then
			vdStatusT = now
			local _, _, myHrp = char()
			local killerStr = "-"
			for _, pl in ipairs(Players:GetPlayers()) do
				if pl ~= LP and isKillerPlayer(pl) then
					local _, _, ohrp = charOfPlayer(pl)
					local dist = (ohrp and myHrp) and (" (" .. math.floor((ohrp.Position - myHrp.Position).Magnitude) .. "m)") or ""
					killerStr = pl.Name .. dist
					break
				end
			end
			local cache = vdScanObjects(false)
			local rem = 0
			for _, g in ipairs(cache.gens) do
				local prog = genProgress(g)
				local pp = g:FindFirstChildWhichIsA("ProximityPrompt", true)
				if not ((type(prog) == "number" and prog >= 100) or (pp and not pp.Enabled)) then rem += 1 end
			end
			vdStatusLbl.Text = "Killer: " .. killerStr .. "   |   Gen: " .. rem .. "/" .. #cache.gens
		end
	end
end))

track(UserInputService.JumpRequest:Connect(function()
	if S.infjump then
		local _, h = char()
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end))

track(UserInputService.InputBegan:Connect(function(i, gp)
	if pendingBind and i.UserInputType == Enum.UserInputType.Keyboard and i.KeyCode ~= Enum.KeyCode.Unknown then
		local target = pendingBind
		pendingBind = nil
		if i.KeyCode == Enum.KeyCode.Escape then
			keybinds[target] = nil
			toast("cleared bind: " .. target)
		else
			keybinds[target] = i.KeyCode
			toast(target .. " bound to " .. i.KeyCode.Name)
		end
		return
	end
	if gp or i.KeyCode == Enum.KeyCode.Unknown then return end
	for name, kc in pairs(keybinds) do
		if kc == i.KeyCode then
			if name == "Toggle Panel" then
				gui.Enabled = not gui.Enabled
			elseif toggleControls[name] then
				setToggleState(name, not toggleControls[name].feature.value)
			elseif featureByName[name] and featureByName[name].kind == "button" then
				pcall(featureByName[name].onChange)
			end
		end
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
