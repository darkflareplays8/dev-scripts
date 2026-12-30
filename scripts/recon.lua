local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterGui = game:GetService("StarterGui")
local StarterPack = game:GetService("StarterPack")
local StarterPlayer = game:GetService("StarterPlayer")
local CollectionService = game:GetService("CollectionService")
local LocalPlayer = Players.LocalPlayer

local OUT_FILE = "oxycontin_recon.txt"
local MAX_LOG = 1000
local SKIP_REMOTES = {
	ClientTelemetry = true,
	ClientSettingsSync = true,
}
local SKIP_INVENTORY_ACTIONS = {
	resync = true,
	select_hotbar = true,
	hover = true,
}

local REMOTE_CLASSES = {
	RemoteEvent = true,
	UnreliableRemoteEvent = true,
	RemoteFunction = true,
	BindableEvent = true,
	BindableFunction = true,
}

local function serialize(v, depth, seen)
	depth = depth or 0
	seen = seen or {}
	local t = typeof(v)
	if t == "string" then
		return string.format("%q", v)
	end
	if t == "number" or t == "boolean" or t == "nil" then
		return tostring(v)
	end
	if t == "Instance" then
		local ok, full = pcall(function()
			return v:GetFullName()
		end)
		return ok and full or tostring(v.Name)
	end
	if t == "table" then
		if depth >= 3 then
			return "{...}"
		end
		if seen[v] then
			return "{cycle}"
		end
		seen[v] = true
		local parts = {}
		local n = 0
		for k, val in pairs(v) do
			n += 1
			if n > 25 then
				table.insert(parts, "...")
				break
			end
			table.insert(parts, "[" .. serialize(k, depth + 1, seen) .. "]=" .. serialize(val, depth + 1, seen))
		end
		seen[v] = nil
		return "{" .. table.concat(parts, ", ") .. "}"
	end
	local ok, s = pcall(tostring, v)
	return ok and s or ("<" .. tostring(t) .. ">")
end

local function formatArgs(args)
	local parts = {}
	for i = 1, args.n do
		parts[#parts + 1] = serialize(args[i])
	end
	return table.concat(parts, ", ")
end

local function attrsOf(inst)
	local ok, attrs = pcall(function()
		return inst:GetAttributes()
	end)
	if not ok or type(attrs) ~= "table" then
		return nil
	end
	local parts = {}
	for k, v in pairs(attrs) do
		parts[#parts + 1] = tostring(k) .. "=" .. serialize(v)
	end
	if #parts == 0 then
		return nil
	end
	return table.concat(parts, ", ")
end

local function describeInstance(d, includePos)
	local parts = { d.ClassName, d:GetFullName() }
	local attrs = attrsOf(d)
	if attrs then
		parts[#parts + 1] = "attrs{" .. attrs .. "}"
	end
	if includePos and d:IsA("BasePart") then
		local p, s = d.Position, d.Size
		parts[#parts + 1] = string.format("pos=(%.1f,%.1f,%.1f) size=(%.1f,%.1f,%.1f)", p.X, p.Y, p.Z, s.X, s.Y, s.Z)
	end
	if d:IsA("Model") then
		local ok, pivot = pcall(function()
			return d:GetPivot().Position
		end)
		if ok then
			parts[#parts + 1] = string.format("pivot=(%.1f,%.1f,%.1f)", pivot.X, pivot.Y, pivot.Z)
		end
	end
	return table.concat(parts, " | ")
end

local function histogram(root, limit)
	local counts = {}
	local total = 0
	for _, d in ipairs(root:GetDescendants()) do
		local key = d.ClassName .. " | " .. d.Name
		counts[key] = (counts[key] or 0) + 1
		total += 1
	end
	local arr = {}
	for k, v in pairs(counts) do
		table.insert(arr, { k = k, v = v })
	end
	table.sort(arr, function(a, b)
		return a.v > b.v
	end)
	local parts = {}
	for i = 1, math.min(#arr, limit or 60) do
		parts[#parts + 1] = string.format("%s x%d", arr[i].k, arr[i].v)
	end
	return total, table.concat(parts, "; ")
end

local ROOTS = {
	{ name = "Workspace", root = Workspace },
	{ name = "ReplicatedStorage", root = ReplicatedStorage },
	{ name = "ReplicatedFirst", root = ReplicatedFirst },
	{ name = "Players", root = Players },
	{ name = "StarterGui", root = StarterGui },
	{ name = "StarterPack", root = StarterPack },
	{ name = "StarterPlayer", root = StarterPlayer },
}

local remotes = {}
local seenRemotes = {}
for _, entry in ipairs(ROOTS) do
	local ok, desc = pcall(function()
		return entry.root:GetDescendants()
	end)
	if ok then
		for _, d in ipairs(desc) do
			if REMOTE_CLASSES[d.ClassName] and not seenRemotes[d] then
				seenRemotes[d] = true
				table.insert(remotes, {
					class = d.ClassName,
					path = d:GetFullName(),
					label = entry.name,
				})
			end
		end
	end
end
table.sort(remotes, function(a, b)
	return a.path < b.path
end)

local tagMap = {}
local tagOrder = {}
for _, entry in ipairs(ROOTS) do
	local ok, desc = pcall(function()
		return entry.root:GetDescendants()
	end)
	if ok then
		for _, d in ipairs(desc) do
			local ok2, tags = pcall(function()
				return CollectionService:GetTags(d)
			end)
			if ok2 and tags then
				for _, tag in ipairs(tags) do
					if not tagMap[tag] then
						tagMap[tag] = {}
						table.insert(tagOrder, tag)
					end
					table.insert(tagMap[tag], d:GetFullName())
				end
			end
		end
	end
end

local callLog = {}
local structureText = ""

local function scanStructure()
	local out = {}
	local function w(fmt, ...)
		if select("#", ...) > 0 then
			out[#out + 1] = string.format(fmt, ...)
		else
			out[#out + 1] = fmt
		end
	end

	w("== STRUCTURE SNAPSHOT (%s) ==", os.date("%H:%M:%S"))
	w("")

	w("-- PLAYER ATTRIBUTES --")
	w("player: %s", attrsOf(LocalPlayer) or "none")
	local char = LocalPlayer.Character
	if char then
		w("character: %s", attrsOf(char) or "none")
		for _, c in ipairs(char:GetChildren()) do
			w("  char child: %s [%s]%s", c.Name, c.ClassName, attrsOf(c) and (" attrs{" .. attrsOf(c) .. "}") or "")
		end
	end
	w("")

	w("-- PLAYERGUI --")
	local pg = LocalPlayer:FindFirstChild("PlayerGui")
	if pg then
		for _, c in ipairs(pg:GetChildren()) do
			w("  %s [%s]", c.Name, c.ClassName)
		end
	end
	w("")

	local world = Workspace:FindFirstChild("OpenCraftWorld")
	w("-- OpenCraftWorld --")
	if world then
		local total, hist = histogram(world, 80)
		w("descendants: %d", total)
		w("top: %s", hist)
		local n = 0
		for _, d in ipairs(world:GetDescendants()) do
			n += 1
			if n > 200 then
				break
			end
			w("  " .. describeInstance(d, true))
		end
	else
		w("missing")
	end
	w("")

	local folders = {
		"OpenCraftDrops",
		"OpenCraftBlockEntities",
		"OpenCraftProjectiles",
		"OpenCraftMobsClient",
		"OpenCraftThrowables",
		"OpenCraftMinecartsClient",
		"OpenCraftPets",
		"OpenCraftPrimedTNT",
		"OpenCraftDoorCracks",
		"OpenCraftRemoteCracks",
	}
	for _, name in ipairs(folders) do
		local folder = Workspace:FindFirstChild(name)
		w("-- %s --", name)
		if folder then
			local total, hist = histogram(folder, 30)
			w("descendants: %d", total)
			if total > 0 then
				w("top: %s", hist)
			end
			local n = 0
			for _, d in ipairs(folder:GetDescendants()) do
				n += 1
				if n > 150 then
					break
				end
				w("  " .. describeInstance(d, true))
			end
		else
			w("missing")
		end
		w("")
	end

	w("-- ReplicatedStorage TREE --")
	for _, c in ipairs(ReplicatedStorage:GetChildren()) do
		if c.Name ~= "OpenCraftRemotes" and c.Name ~= "SingleAdReward_Remotes" then
			w("  %s [%s]%s", c.Name, c.ClassName, attrsOf(c) and (" attrs{" .. attrsOf(c) .. "}") or "")
			for _, c2 in ipairs(c:GetChildren()) do
				w("    %s [%s]%s", c2.Name, c2.ClassName, attrsOf(c2) and (" attrs{" .. attrsOf(c2) .. "}") or "")
			end
		end
	end
	w("")

	return table.concat(out, "\n")
end

local function buildText()
	local out = {}
	local function w(fmt, ...)
		if select("#", ...) > 0 then
			out[#out + 1] = string.format(fmt, ...)
		else
			out[#out + 1] = fmt
		end
	end

	w("OxyContin Recon Dump v2")
	w("Generated: %s", os.date("%Y-%m-%d %H:%M:%S"))
	w("PlaceId: %s | JobId: %s", tostring(game.PlaceId), tostring(game.JobId))
	w("")

	w("== LOCAL PLAYER ==")
	w("Name: %s | DisplayName: %s | UserId: %s", LocalPlayer.Name, LocalPlayer.DisplayName, tostring(LocalPlayer.UserId))
	local char = LocalPlayer.Character
	w("Character: %s", char and char:GetFullName() or "nil")
	if char then
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			w("Humanoid: Health=%.1f/%.1f WalkSpeed=%.1f JumpPower=%.1f", hum.Health, hum.MaxHealth, hum.WalkSpeed, hum.JumpPower)
		end
	end
	w("")

	w("== PLAYERS (%d) ==", #Players:GetPlayers())
	for _, plr in ipairs(Players:GetPlayers()) do
		local team = plr.Team and plr.Team.Name or "nil"
		local ch = plr.Character
		local hum = ch and ch:FindFirstChildOfClass("Humanoid")
		w("%s (@%s) | Team: %s | Char: %s | Health: %s | Pos: %s", plr.Name, plr.DisplayName, team, ch and "yes" or "no", hum and string.format("%.0f", hum.Health) or "n/a", ch and tostring(ch:GetPivot().Position) or "n/a")
	end
	w("")

	w("== REMOTES (%d) ==", #remotes)
	for _, r in ipairs(remotes) do
		w("[%s] %s  (%s)", r.class, r.path, r.label)
	end
	w("")

	w("== COLLECTION TAGS (%d) ==", #tagOrder)
	for _, tag in ipairs(tagOrder) do
		local items = tagMap[tag]
		w("# %s (%d)", tag, #items)
		for i = 1, math.min(#items, 50) do
			w("  - %s", items[i])
		end
	end
	w("")

	w(structureText)
	w("")

	w("== REMOTE CALL LOG (%d / %d) ==", #callLog, MAX_LOG)
	for _, l in ipairs(callLog) do
		w("%s", l)
	end

	return table.concat(out, "\n")
end

local flushScheduled = false
local function flush(immediate)
	if not writefile then
		return
	end
	if immediate then
		pcall(writefile, OUT_FILE, buildText())
		return
	end
	if flushScheduled then
		return
	end
	flushScheduled = true
	task.delay(1, function()
		flushScheduled = false
		pcall(writefile, OUT_FILE, buildText())
	end)
end

local function shouldLog(self, args)
	local name = self.Name
	if SKIP_REMOTES[name] then
		return false
	end
	if name == "InventoryAction" then
		local a = args[1]
		if type(a) == "table" and SKIP_INVENTORY_ACTIONS[a.action] then
			return false
		end
	end
	return true
end

if getrawmetatable and setreadonly and getnamecallmethod and newcclosure then
	local mt = getrawmetatable(game)
	if mt and mt.__namecall then
		local oldNamecall = mt.__namecall
		local okSet = pcall(setreadonly, mt, false)
		if okSet then
			mt.__namecall = newcclosure(function(self, ...)
				local method = getnamecallmethod()
				local args = table.pack(...)
				if (method == "FireServer" or method == "InvokeServer" or method == "Fire") and typeof(self) == "Instance" then
					if #callLog < MAX_LOG and shouldLog(self, args) then
						local ok, text = pcall(formatArgs, args)
						if ok then
							table.insert(callLog, string.format("[%s] %s %s -> %s(%s)", os.date("%H:%M:%S"), method, self.ClassName, self:GetFullName(), text))
							flush(false)
						end
					end
				end
				return oldNamecall(self, ...)
			end)
			pcall(setreadonly, mt, true)
		end
	end
end

structureText = scanStructure()
local text = buildText()
if writefile then
	pcall(writefile, OUT_FILE, text)
end
if setclipboard then
	pcall(setclipboard, text)
end
if print then
	print("[recon] " .. OUT_FILE .. " written (" .. #text .. " bytes)")
	if getworkspace then
		pcall(function()
			print("[recon] workspace: " .. tostring(getworkspace()))
		end)
	end
end
pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "OxyContin Recon",
		Text = "Saved to " .. OUT_FILE,
		Duration = 6,
	})
end)

task.spawn(function()
	while true do
		task.wait(10)
		pcall(function()
			structureText = scanStructure()
		end)
		flush(true)
	end
end)
