local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local StarterPlayer = game:GetService("StarterPlayer")
local StarterGui = game:GetService("StarterGui")
local StarterPack = game:GetService("StarterPack")
local StarterPlayerScripts = StarterPlayer:WaitForChild("StarterPlayerScripts")
local StarterCharacterScripts = StarterPlayer:WaitForChild("StarterCharacterScripts")
local LocalPlayer = Players.LocalPlayer

local OUT_INDEX = "oxycontin_scripts.txt"
local OUT_DIR = "oxy_scripts"

local KEYWORDS = {
	"ShootBow",
	"AttackEntity",
	"WeaponAction",
	"UseItem",
	"SpearAction",
	"ShieldAction",
	"ElytraAction",
	"FireworkUse",
	"ThrowableThrow",
	"VoidPearlThrow",
	"VoidEyeUse",
	"BlockInteract",
	"OpenContainer",
	"ContainerAction",
	"BlockUpdate",
	"PlaceBlock",
	"BreakBlock",
	"StartMining",
	"InventoryAction",
	"InventorySync",
	"PlayerStateSync",
	"WalkSpeed",
	"JumpPower",
	"Humanoid",
	"Raycast",
	"Bow",
}

local HIGH_VALUE = {
	ShootBow = true,
	AttackEntity = true,
}

local function getFn(name)
	local ok, fn = pcall(function()
		return getfenv()[name]
	end)
	if ok and type(fn) == "function" then
		return fn
	end
	return nil
end

local decompileFn = getFn("decompile")
local getloadedmodulesFn = getFn("getloadedmodules")
local getnilinstancesFn = getFn("getnilinstances")
local getscriptsFn = getFn("getscripts")
local makefolderFn = getFn("makefolder")

local scriptsFound = {}
local seenScripts = {}

local function addScript(sc, sourceLabel)
	if not seenScripts[sc] then
		seenScripts[sc] = true
		table.insert(scriptsFound, { script = sc, label = sourceLabel })
	end
end

local function scanRoot(root, label)
	if not root then
		return
	end
	local ok, desc = pcall(function()
		return root:GetDescendants()
	end)
	if not ok then
		return
	end
	for _, d in ipairs(desc) do
		if d:IsA("LuaSourceContainer") then
			addScript(d, label)
		end
	end
end

scanRoot(LocalPlayer:FindFirstChild("PlayerScripts"), "PlayerScripts")
scanRoot(LocalPlayer:FindFirstChild("PlayerGui"), "PlayerGui")
scanRoot(StarterPlayerScripts, "StarterPlayerScripts")
scanRoot(StarterCharacterScripts, "StarterCharacterScripts")
scanRoot(ReplicatedStorage, "ReplicatedStorage")
scanRoot(ReplicatedFirst, "ReplicatedFirst")
scanRoot(StarterGui, "StarterGui")
scanRoot(StarterPack, "StarterPack")
scanRoot(Workspace, "Workspace")

local extraCount = 0
if getloadedmodulesFn then
	local ok, mods = pcall(getloadedmodulesFn)
	if ok and type(mods) == "table" then
		for _, m in pairs(mods) do
			if typeof(m) == "Instance" and m:IsA("LuaSourceContainer") then
				addScript(m, "getloadedmodules")
				extraCount += 1
			end
		end
	end
end
if getscriptsFn then
	local ok, list = pcall(getscriptsFn)
	if ok and type(list) == "table" then
		for _, s in pairs(list) do
			if typeof(s) == "Instance" and s:IsA("LuaSourceContainer") then
				addScript(s, "getscripts")
				extraCount += 1
			end
		end
	end
end
if getnilinstancesFn then
	local ok, list = pcall(getnilinstancesFn)
	if ok and type(list) == "table" then
		for _, inst in pairs(list) do
			if typeof(inst) == "Instance" and inst:IsA("LuaSourceContainer") then
				addScript(inst, "getnilinstances")
				extraCount += 1
			end
		end
	end
end

local results = {}
local seenSources = {}

for i, entry in ipairs(scriptsFound) do
	local sc = entry.script
	local path = sc:GetFullName()
	local source = nil
	local err = nil

	if decompileFn then
		local ok, res = pcall(decompileFn, sc)
		if ok and type(res) == "string" and #res > 0 then
			source = res
		else
			local ok2, res2 = pcall(decompileFn, sc, true)
			if ok2 and type(res2) == "string" and #res2 > 0 then
				source = res2
			else
				err = tostring(res)
			end
		end
	else
		err = "decompile unavailable"
	end

	local hits = {}
	local high = 0
	if source then
		for _, kw in ipairs(KEYWORDS) do
			local _, count = string.gsub(source, kw, "")
			if count > 0 then
				hits[kw] = count
				if HIGH_VALUE[kw] then
					high += 1
				end
			end
		end
	end

	local dedupeKey = source and (tostring(#source) .. ":" .. string.sub(source, 1, 500)) or nil
	local duplicate = false
	if dedupeKey and seenSources[dedupeKey] then
		duplicate = true
	elseif dedupeKey then
		seenSources[dedupeKey] = true
	end

	table.insert(results, {
		index = i,
		path = path,
		class = sc.ClassName,
		label = entry.label,
		size = source and #source or 0,
		source = source,
		err = err,
		hits = hits,
		high = high,
		duplicate = duplicate,
	})

	if i % 20 == 0 then
		task.wait()
	end
end

table.sort(results, function(a, b)
	if a.high ~= b.high then
		return a.high > b.high
	end
	local aCount = 0
	for _ in pairs(a.hits) do
		aCount += 1
	end
	local bCount = 0
	for _ in pairs(b.hits) do
		bCount += 1
	end
	if aCount ~= bCount then
		return aCount > bCount
	end
	return a.path < b.path
end)

if makefolderFn then
	pcall(makefolderFn, OUT_DIR)
end

local out = {}
local function w(fmt, ...)
	if select("#", ...) > 0 then
		out[#out + 1] = string.format(fmt, ...)
	else
		out[#out + 1] = fmt
	end
end

local function sanitize(name)
	local s = string.gsub(name, "[^%w_%-]", "_")
	if #s > 80 then
		s = string.sub(s, 1, 80)
	end
	return s
end

w("OxyContin Script Recon")
w("Generated: %s", os.date("%Y-%m-%d %H:%M:%S"))
w("PlaceId: %s | JobId: %s", tostring(game.PlaceId), tostring(game.JobId))
w("Scripts found: %d (extra from loaded/nil/scripts: %d)", #results, extraCount)
w("decompile available: %s | getloadedmodules: %s | getnilinstances: %s | getscripts: %s", tostring(decompileFn ~= nil), tostring(getloadedmodulesFn ~= nil), tostring(getnilinstancesFn ~= nil), tostring(getscriptsFn ~= nil))
w("")

w("== SCRIPT INDEX ==")
for _, r in ipairs(results) do
	local keys = {}
	for _, kw in ipairs(KEYWORDS) do
		if r.hits[kw] then
			table.insert(keys, kw .. ":" .. r.hits[kw])
		end
	end
	local status
	if r.source then
		status = string.format("%d chars", r.size)
	else
		status = "FAILED: " .. tostring(r.err)
	end
	w("[%d] %s (%s, %s) %s [%s]%s", r.index, r.path, r.class, r.label, status, table.concat(keys, " "), r.duplicate and " (dup)" or "")
end
w("")

w("== MATCHED SOURCES ==")
local dumped = 0
for _, r in ipairs(results) do
	local matched = r.source ~= nil and next(r.hits) ~= nil and not r.duplicate
	if matched then
		w("")
		w("===== [%d] %s (%s, %s) %d chars =====", r.index, r.path, r.class, r.label, r.size)
		w("%s", r.source)
		w("===== END [%d] =====", r.index)
		dumped += 1

		if writefile then
			local fname = string.format("%s/%03d_%s.lua", OUT_DIR, r.index, sanitize(r.path))
			pcall(writefile, fname, r.source)
		end
	end
end

local text = table.concat(out, "\n")
if writefile then
	pcall(writefile, OUT_INDEX, text)
end
if setclipboard then
	pcall(setclipboard, text)
end
if print then
	print(string.format("[scripts-recon] %d scripts found, %d matched sources dumped, %d chars -> %s", #results, dumped, #text, OUT_INDEX))
	if getworkspace then
		pcall(function()
			print("[scripts-recon] workspace: " .. tostring(getworkspace()))
		end)
	end
end
pcall(function()
	StarterGui:SetCore("SendNotification", {
		Title = "OxyContin Script Recon",
		Text = string.format("%d scripts, %d dumped -> %s", #results, dumped, OUT_INDEX),
		Duration = 6,
	})
end)
