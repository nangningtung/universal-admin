--!nocheck
-- UniversalAdminServer
-- Server-side companion for UniversalAdmin. Drop into ServerScriptService as a Script.
-- Do not run this on the client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

if not RunService:IsServer() then
	return warn("[UniversalAdminServer] run this on the server")
end

-- CONFIG
local CONFIG = {
	OWNER_IDS = {},   -- extra user ids allowed to admin
	OWNER_NAMES = {}, -- extra usernames allowed to admin
	ALLOW_GAME_OWNER = true, -- game creator (CreatorId) is always allowed
	ALLOW_EVERYONE = false,  -- true = anyone who loads the panel can admin
	RATE_LIMIT = 25,         -- calls per second per player
	BAN_STORE = "UniversalAdmin_Bans_v1",
}

-- BANS
local bans = {}
local banStore = nil
if CONFIG.BAN_STORE then
	pcall(function()
		banStore = game:GetService("DataStoreService"):GetDataStore(CONFIG.BAN_STORE)
		bans = banStore:GetAsync("bans") or {}
	end)
end

local function saveBans()
	if banStore then
		pcall(function() banStore:SetAsync("bans", bans) end)
	end
end

local function isOwner(pl)
	if CONFIG.ALLOW_EVERYONE then return true end
	if table.find(CONFIG.OWNER_IDS, pl.UserId) then return true end
	if table.find(CONFIG.OWNER_NAMES, pl.Name) then return true end
	if CONFIG.ALLOW_GAME_OWNER and game.CreatorType == Enum.CreatorType.User and game.CreatorId == pl.UserId then
		return true
	end
	return false
end

-- NET
local folder = ReplicatedStorage:FindFirstChild("UniversalAdmin")
if not folder then
	folder = Instance.new("Folder")
	folder.Name = "UniversalAdmin"
	folder.Parent = ReplicatedStorage
end

local function remote(name, class)
	local r = folder:FindFirstChild(name)
	if r and r.ClassName ~= class then r:Destroy(); r = nil end
	if not r then
		r = Instance.new(class)
		r.Name = name
		r.Parent = folder
	end
	return r
end

local exec = remote("UA_Exec", "RemoteFunction")
local info = remote("UA_Info", "RemoteFunction")

-- HELPERS
local function findPlayer(query)
	if typeof(query) == "number" then
		return Players:GetPlayerByUserId(query)
	end
	query = tostring(query or "")
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Name:lower() == query:lower() or pl.DisplayName:lower() == query:lower() then
			return pl
		end
	end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl.Name:lower():sub(1, #query) == query:lower() then
			return pl
		end
	end
	return nil
end

local function targets(query)
	if query == "all" or query == "*" then
		return Players:GetPlayers()
	end
	local pl = findPlayer(query)
	return pl and { pl } or {}
end

local function charOf(pl)
	local c = pl.Character
	return c, c and c:FindFirstChildOfClass("Humanoid"), c and c:FindFirstChild("HumanoidRootPart")
end

local function names(list)
	local out = {}
	for _, pl in ipairs(list) do table.insert(out, pl.Name) end
	return table.concat(out, ", ")
end

local function kick(pl, reason)
	pl:Kick("[UniversalAdmin] " .. (reason or "removed by admin"))
end

local function ban(query, reason)
	local pl = findPlayer(query)
	local id = pl and pl.UserId or (typeof(query) == "number" and query)
	if not id then return false, "player not found" end
	bans[tostring(id)] = reason or "banned by admin"
	saveBans()
	if pl then kick(pl, "banned: " .. bans[tostring(id)]) end
	return true, "banned " .. tostring(id)
end

local function unban(query)
	local id = tostring(findPlayer(query) and findPlayer(query).UserId or query)
	if not bans[id] then return false, "not banned: " .. id end
	bans[id] = nil
	saveBans()
	return true, "unbanned " .. id
end

-- COMMANDS
local CMDS = {}

local function cmd(def)
	CMDS[def.name] = def
end

cmd({ name = "Kick", category = "Server", args = { { "player", "player" }, { "reason", "text", "optional" } }, run = function(ctx, a)
	local pl = findPlayer(a[1])
	if not pl then return false, "player not found" end
	kick(pl, a[2])
	return true, "kicked " .. pl.Name
end })

cmd({ name = "Ban", category = "Server", args = { { "player", "player" }, { "reason", "text", "optional" } }, run = function(_, a)
	return ban(a[1], a[2])
end })

cmd({ name = "Unban", category = "Server", args = { { "userid", "text" } }, run = function(_, a)
	return unban(a[1])
end })

cmd({ name = "Bring", category = "Players", args = { { "player", "player" } }, run = function(ctx, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local _, _, mine = charOf(ctx)
	if not mine then return false, "no character" end
	for _, pl in ipairs(list) do
		local _, _, hrp = charOf(pl)
		if hrp then hrp.CFrame = mine.CFrame * CFrame.new(0, 0, 3) end
	end
	return true, "brought " .. names(list)
end })

cmd({ name = "Goto", category = "Players", args = { { "player", "player" } }, run = function(ctx, a)
	local pl = findPlayer(a[1])
	if not pl then return false, "player not found" end
	local _, _, mine = charOf(ctx)
	local _, _, hrp = charOf(pl)
	if not mine or not hrp then return false, "no character" end
	mine.CFrame = hrp.CFrame * CFrame.new(0, 0, 3)
	return true, "went to " .. pl.Name
end })

cmd({ name = "Kill", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then h.Health = 0 end
	end
	return true, "killed " .. names(list)
end })

cmd({ name = "Heal", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then h.Health = h.MaxHealth end
	end
	return true, "healed " .. names(list)
end })

cmd({ name = "Respawn", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	for _, pl in ipairs(list) do
		if pl.Character then pl.Character:BreakJoints() end
	end
	return true, "respawned " .. names(list)
end })

cmd({ name = "Freeze", category = "Players", args = { { "player", "player" }, { "on", "toggle", "default:true" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local on = a[2] ~= false
	for _, pl in ipairs(list) do
		local c = pl.Character
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hrp then
			hrp.Anchored = on
			if not on and hrp:FindFirstChild("UA_Freeze") then hrp.UA_Freeze:Destroy() end
		end
	end
	return true, (on and "froze " or "unfroze ") .. names(list)
end })

cmd({ name = "God", category = "Players", args = { { "player", "player" }, { "on", "toggle", "default:true" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local on = a[2] ~= false
	for _, pl in ipairs(list) do
		local c = pl.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		if h then
			if on then
				h.MaxHealth = 1e9
				h.Health = 1e9
			else
				h.MaxHealth = 100
				h.Health = 100
			end
		end
	end
	return true, (on and "god " or "ungod ") .. names(list)
end })

cmd({ name = "Speed", category = "Players", args = { { "player", "player" }, { "value", "number", "min:1", "max:500", "default:16" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local v = tonumber(a[2]) or 16
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then h.WalkSpeed = v end
	end
	return true, "speed " .. v .. " on " .. names(list)
end })

cmd({ name = "JumpPower", category = "Players", args = { { "player", "player" }, { "value", "number", "min:1", "max:500", "default:50" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local v = tonumber(a[2]) or 50
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then h.UseJumpPower = true; h.JumpPower = v end
	end
	return true, "jump " .. v .. " on " .. names(list)
end })

cmd({ name = "Give Tool", category = "Players", args = { { "player", "player" }, { "tool", "text" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local toolName = tostring(a[2] or "")
	local pack = game:GetService("StarterPack"):FindFirstChild(toolName)
	local src = pack or game:GetService("ServerStorage"):FindFirstChild(toolName, true)
	if not src then return false, "tool not found: " .. toolName end
	for _, pl in ipairs(list) do
		local bp = pl:FindFirstChildOfClass("Backpack")
		if bp then src:Clone().Parent = bp end
	end
	return true, "gave " .. toolName .. " to " .. names(list)
end })

cmd({ name = "Teleport All", category = "Server", run = function(ctx)
	local _, _, mine = charOf(ctx)
	if not mine then return false, "no character" end
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= ctx then
			local _, _, hrp = charOf(pl)
			if hrp then hrp.CFrame = mine.CFrame * CFrame.new(0, 0, 4) end
		end
	end
	return true, "everyone teleported"
end })

cmd({ name = "Announce", category = "Server", args = { { "text", "text" } }, run = function(_, a)
	local text = tostring(a[1] or "hello")
	for _, pl in ipairs(Players:GetPlayers()) do
		pcall(function() pl:SetAttribute("UA_Announce", text) end)
	end
	-- fallback hint bubble for games without a listener
	for _, pl in ipairs(Players:GetPlayers()) do
		pcall(function()
			local gui = pl:FindFirstChild("PlayerGui")
			if gui then
				local lbl = Instance.new("TextLabel")
				lbl.Size = UDim2.new(1, 0, 0, 44)
				lbl.Position = UDim2.new(0, 0, 0, 10)
				lbl.BackgroundColor3 = Color3.fromRGB(15, 15, 18)
				lbl.BackgroundTransparency = 0.1
				lbl.Text = text
				lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
				lbl.Font = Enum.Font.GothamBold
				lbl.TextSize = 20
				lbl.Parent = gui
				task.delay(5, function() lbl:Destroy() end)
			end
		end)
	end
	return true, "announced"
end })

cmd({ name = "Shutdown", category = "Server", run = function()
	for _, pl in ipairs(Players:GetPlayers()) do
		pcall(function() kick(pl, "server shutdown") end)
	end
	return true, "shut down"
end })

cmd({ name = "Ban List", category = "Server", run = function()
	local out = {}
	for id, reason in pairs(bans) do table.insert(out, id .. ": " .. reason) end
	return true, table.concat(out, "\n")
end })

cmd({ name = "Unfreeze", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	for _, pl in ipairs(list) do
		local _, _, hrp = charOf(pl)
		if hrp then hrp.Anchored = false end
	end
	return true, "unfroze " .. names(list)
end })

cmd({ name = "Damage", category = "Players", args = { { "player", "player" }, { "amount", "number", "min:1", "max:100000", "default:25" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local amount = tonumber(a[2]) or 25
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then h.Health = math.max(0, h.Health - amount) end
	end
	return true, "damaged " .. names(list) .. " by " .. amount
end })

cmd({ name = "Set Health", category = "Players", args = { { "player", "player" }, { "value", "number", "min:1", "max:1000000", "default:100" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local v = math.max(1, tonumber(a[2]) or 100)
	for _, pl in ipairs(list) do
		local _, h = charOf(pl)
		if h then
			h.MaxHealth = math.max(h.MaxHealth, v)
			h.Health = v
		end
	end
	return true, "health " .. v .. " on " .. names(list)
end })

cmd({ name = "Slap", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local pl = findPlayer(a[1])
	if not pl then return false, "player not found" end
	local _, _, hrp = charOf(pl)
	if not hrp then return false, "no character" end
	pcall(function()
		hrp.AssemblyLinearVelocity = Vector3.new(math.random(-100, 100), 140, math.random(-100, 100))
	end)
	return true, "slapped " .. pl.Name
end })

cmd({ name = "Explode", category = "Players", args = { { "player", "player" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	for _, pl in ipairs(list) do
		local _, _, hrp = charOf(pl)
		if hrp then
			local e = Instance.new("Explosion")
			e.Position = hrp.Position
			e.BlastRadius = 10
			e.BlastPressure = 400000
			e.DestroyJointRadiusPercent = 0
			e.Parent = workspace
		end
	end
	return true, "exploded " .. names(list)
end })

cmd({ name = "Team", category = "Players", args = { { "player", "player" }, { "team", "text" } }, run = function(_, a)
	local list = targets(a[1])
	if #list == 0 then return false, "no target" end
	local wanted = string.lower(tostring(a[2] or ""))
	local teams = game:GetService("Teams")
	for _, t in ipairs(teams:GetChildren()) do
		if string.lower(t.Name) == wanted then
			for _, pl in ipairs(list) do pl.Team = t end
			return true, "moved " .. names(list) .. " to " .. t.Name
		end
	end
	local have = {}
	for _, t in ipairs(teams:GetChildren()) do table.insert(have, t.Name) end
	return false, "team not found. available: " .. (#have > 0 and table.concat(have, ", ") or "none")
end })

cmd({ name = "Bring All", category = "Server", run = function(ctx)
	local _, _, mine = charOf(ctx)
	if not mine then return false, "no character" end
	local n = 0
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= ctx then
			local _, _, hrp = charOf(pl)
			if hrp then
				hrp.CFrame = mine.CFrame * CFrame.new(math.random(-4, 4), 0, math.random(-4, 4))
				n += 1
			end
		end
	end
	return true, "brought " .. n .. " player(s)"
end })

cmd({ name = "Purge", category = "Server", run = function(ctx)
	local n = 0
	for _, pl in ipairs(Players:GetPlayers()) do
		if pl ~= ctx then
			pcall(function() kick(pl, "purged by admin") end)
			n += 1
		end
	end
	return true, "purged " .. n .. " player(s)"
end })

cmd({ name = "Server Info", category = "Server", run = function()
	local n = 0
	for _ in pairs(CMDS) do n += 1 end
	local banCount = 0
	for _ in pairs(bans) do banCount += 1 end
	local lines = {
		"place id: " .. tostring(game.PlaceId),
		"job id: " .. tostring(game.JobId),
		"players: " .. tostring(#Players:GetPlayers()) .. " / " .. tostring(Players.MaxPlayers),
		"server commands: " .. tostring(n),
		"banned ids: " .. tostring(banCount),
		"uptime: " .. tostring(math.floor(os.clock())) .. "s",
		"version: v4.0",
	}
	return true, table.concat(lines, "\n")
end })

-- RATE LIMIT
local bucket = {}
local function allow(pl)
	local b = bucket[pl]
	if not b then
		b = { count = 0, tick = os.clock() }
		bucket[pl] = b
	end
	if os.clock() - b.tick > 1 then
		b.count = 0
		b.tick = os.clock()
	end
	b.count += 1
	return b.count <= CONFIG.RATE_LIMIT
end

-- REMOTE HANDLERS
info.OnServerInvoke = function(pl)
	if not isOwner(pl) then return { ok = false, msg = "not admin" } end
	local list = {}
	for name, def in pairs(CMDS) do
		table.insert(list, { name = name, category = def.category, args = def.args or {} })
	end
	table.sort(list, function(a, b) return a.name < b.name end)
	return { ok = true, commands = list, owner = true }
end

exec.OnServerInvoke = function(pl, command, args)
	if not isOwner(pl) then return { ok = false, msg = "not admin" } end
	if not allow(pl) then return { ok = false, msg = "rate limited" } end
	local def = CMDS[command]
	if not def then return { ok = false, msg = "unknown command: " .. tostring(command) } end
	local ctx = pl
	local ok, success, msg = pcall(def.run, ctx, args or {})
	if not ok then return { ok = false, msg = tostring(success) } end
	return { ok = success ~= false, msg = tostring(msg or "done") }
end

-- BAN ENFORCEMENT
Players.PlayerAdded:Connect(function(pl)
	local reason = bans[tostring(pl.UserId)]
	if reason then kick(pl, "banned: " .. reason) end
end)

for _, pl in ipairs(Players:GetPlayers()) do
	local reason = bans[tostring(pl.UserId)]
	if reason then kick(pl, "banned: " .. reason) end
end

print("[UniversalAdminServer] ready, " .. tostring(#CMDS) .. " server commands")
