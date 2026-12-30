local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local LocalPlayer = Players.LocalPlayer

local function getLocalDimension()
	return LocalPlayer:GetAttribute("Dimension") or "overworld"
end

local function sameDimension(inst)
	local d = inst:GetAttribute("Dimension")
	if typeof(d) ~= "string" then
		d = "overworld"
	end
	return d == getLocalDimension()
end

local function getLocalHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

local WindUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua"))()

local Window = WindUI:CreateWindow({
	Title = "OxyContin Hub",
	Folder = "OxyContinHub",
	Icon = "pill",
	Theme = "Dark",
	Size = UDim2.fromOffset(580, 460),
	Transparent = true,
	HasOutline = false,
	SideBarWidth = 200,
	HideSearchBar = false,
	Topbar = {
		Height = 44,
		ButtonsType = "Mac",
	},
	OpenButton = {
		Title = "Open OxyContin Hub",
		Enabled = true,
		Draggable = true,
		OnlyMobile = false,
		Scale = 0.5,
	},
})

Window:Tag({
	Title = "OxyContin Hub",
	Icon = "pill",
	Color = Color3.fromHex("#1c1c1c"),
	Border = true,
})

local function notify(title, content)
	pcall(function()
		WindUI:Notify({
			Title = title,
			Content = content,
			Icon = "bell",
			Duration = 4,
		})
	end)
end

local function makeBoxAdornment(part, color, transparency)
	local box = Instance.new("BoxHandleAdornment")
	box.Name = "OxyBox"
	box.Adornee = part
	box.AlwaysOnTop = true
	box.ZIndex = 2
	box.Transparency = transparency or 0.6
	box.Color3 = color
	box.Size = part.Size + Vector3.new(0.15, 0.15, 0.15)
	box.Parent = part
	return box
end

local fullbrightEnabled = false
local fullbrightSaved = nil

local function saveLightingState()
	if fullbrightSaved then
		return
	end
	local effects = {}
	for _, c in ipairs(Lighting:GetChildren()) do
		if c:IsA("PostEffect") then
			table.insert(effects, { inst = c, values = { Enabled = c.Enabled } })
		elseif c:IsA("Atmosphere") then
			table.insert(effects, { inst = c, values = { Density = c.Density, Haze = c.Haze } })
		end
	end
	fullbrightSaved = {
		Brightness = Lighting.Brightness,
		ClockTime = Lighting.ClockTime,
		GlobalShadows = Lighting.GlobalShadows,
		Ambient = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		FogEnd = Lighting.FogEnd,
		effects = effects,
	}
end

local function restoreLightingState()
	if not fullbrightSaved then
		return
	end
	local s = fullbrightSaved
	fullbrightSaved = nil
	pcall(function()
		Lighting.Brightness = s.Brightness
		Lighting.ClockTime = s.ClockTime
		Lighting.GlobalShadows = s.GlobalShadows
		Lighting.Ambient = s.Ambient
		Lighting.OutdoorAmbient = s.OutdoorAmbient
		Lighting.FogEnd = s.FogEnd
	end)
	for _, e in ipairs(s.effects) do
		if e.inst and e.inst.Parent then
			for k, v in pairs(e.values) do
				pcall(function()
					e.inst[k] = v
				end)
			end
		end
	end
	local shadowFolder = Workspace:FindFirstChild("OpenCraftShadows")
	if shadowFolder then
		pcall(function()
			shadowFolder:SetAttribute("On", true)
		end)
	end
end

local function applyFullbright()
	if not fullbrightEnabled then
		return
	end
	pcall(function()
		Lighting.Brightness = 2
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		Lighting.FogEnd = 100000
		Lighting.EnvironmentDiffuseScale = 1
		Lighting.EnvironmentSpecularScale = 1
	end)
	local shadowFolder = Workspace:FindFirstChild("OpenCraftShadows")
	if shadowFolder and shadowFolder:GetAttribute("On") ~= false then
		pcall(function()
			shadowFolder:SetAttribute("On", false)
		end)
	end
end

local fullbrightBound = false
local function fullbrightStep()
	if not fullbrightEnabled then
		return
	end
	applyFullbright()
end

local OreColors = {
	coal = Color3.fromHex("#000000"),
	copper = Color3.fromHex("#FF8C1A"),
	iron = Color3.fromHex("#FFFFFF"),
	gold = Color3.fromHex("#FFD700"),
	redstone = Color3.fromHex("#FF0000"),
	emerald = Color3.fromHex("#00C853"),
	lapis = Color3.fromHex("#1A3FA8"),
	diamond = Color3.fromHex("#00E5FF"),
}

local OreOrder = { "coal", "copper", "iron", "gold", "redstone", "emerald", "lapis", "diamond" }

local oreEnabled = false
local oreKindEnabled = {}
for _, kind in ipairs(OreOrder) do
	oreKindEnabled[kind] = true
end
local oreObjs = {}

local function oreKindOf(name)
	local lower = string.lower(name)
	if not string.match(lower, "_ore$") then
		return nil
	end
	local kind = string.gsub(lower, "^deepslate_", "")
	kind = string.gsub(kind, "_ore$", "")
	if OreColors[kind] then
		return kind
	end
	return nil
end

local function removeOreESP(part)
	local o = oreObjs[part]
	if o then
		oreObjs[part] = nil
		pcall(function()
			if o.highlight then
				o.highlight:Destroy()
			end
			if o.box then
				o.box:Destroy()
			end
		end)
	end
end

local function addOreESP(part)
	local kind = oreKindOf(part.Name)
	if not kind or not oreKindEnabled[kind] or not part:IsA("BasePart") then
		return
	end
	if oreObjs[part] then
		return
	end
	local color = OreColors[kind]
	local h = Instance.new("Highlight")
	h.Name = "OxyOreESP"
	h.Adornee = part
	h.FillColor = color
	h.FillTransparency = 0.75
	h.OutlineColor = color
	h.OutlineSize = 3
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = part
	local box = makeBoxAdornment(part, color, 0.5)
	oreObjs[part] = { highlight = h, box = box }
end

local lastOreCount = 0

local function refreshOreESP()
	local count = 0
	if oreEnabled then
		local roots = { Workspace }
		for _, root in ipairs(roots) do
			local ok, desc = pcall(function()
				return root:GetDescendants()
			end)
			if ok then
				for _, d in ipairs(desc) do
					if d:IsA("BasePart") then
						local kind = oreKindOf(d.Name)
						if kind and oreKindEnabled[kind] then
							addOreESP(d)
						end
					end
				end
			end
		end
		for part in pairs(oreObjs) do
			count += 1
		end
	end
	lastOreCount = count
	local stale = {}
	for part in pairs(oreObjs) do
		local kind = oreKindOf(part.Name)
		if not oreEnabled or not part.Parent or not kind or not oreKindEnabled[kind] then
			table.insert(stale, part)
		end
	end
	for _, part in ipairs(stale) do
		removeOreESP(part)
	end
	return count
end

task.spawn(function()
	while true do
		task.wait(0.8)
		pcall(refreshOreESP)
	end
end)

local ChestColor = Color3.fromHex("#FFC400")
local storageEnabled = false
local storageObjs = {}

local function isChestBase(inst)
	return inst:IsA("BasePart") and string.lower(inst.Name) == "chest_base"
end

local function removeStorageESP(part)
	local o = storageObjs[part]
	if o then
		storageObjs[part] = nil
		pcall(function()
			if o.highlight then
				o.highlight:Destroy()
			end
			if o.box then
				o.box:Destroy()
			end
		end)
	end
end

local function addStorageESP(part)
	if not isChestBase(part) or storageObjs[part] then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "OxyStorageESP"
	h.Adornee = part
	h.FillColor = ChestColor
	h.FillTransparency = 0.75
	h.OutlineColor = ChestColor
	h.OutlineSize = 3
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = part
	local box = makeBoxAdornment(part, ChestColor, 0.5)
	storageObjs[part] = { highlight = h, box = box }
end

local lastChestCount = 0

local function refreshStorageESP()
	local count = 0
	if storageEnabled then
		local ok, desc = pcall(function()
			return Workspace:GetDescendants()
		end)
		if ok then
			for _, d in ipairs(desc) do
				if isChestBase(d) then
					addStorageESP(d)
				end
			end
		end
		for _ in pairs(storageObjs) do
			count += 1
		end
	end
	lastChestCount = count
	local stale = {}
	for part in pairs(storageObjs) do
		if not storageEnabled or not part.Parent or not isChestBase(part) then
			table.insert(stale, part)
		end
	end
	for _, part in ipairs(stale) do
		removeStorageESP(part)
	end
	return count
end

task.spawn(function()
	while true do
		task.wait(0.8)
		pcall(refreshStorageESP)
	end
end)

local playerEspEnabled = false
local playerEspObjs = {}
local lastPlayerCount = 0

local function removePlayerEsp(plr)
	local e = playerEspObjs[plr]
	if e then
		playerEspObjs[plr] = nil
		pcall(function()
			if e.highlight then
				e.highlight:Destroy()
			end
			if e.billboard then
				e.billboard:Destroy()
			end
			if e.box then
				e.box:Destroy()
			end
		end)
	end
end

local function createPlayerEsp(plr, char, hrp)
	local color = Color3.fromHex("#FF3B3B")
	local hl = Instance.new("Highlight")
	hl.Name = "OxyPlayerESP"
	hl.Adornee = char
	hl.FillColor = color
	hl.FillTransparency = 0.65
	hl.OutlineColor = color
	hl.OutlineSize = 2
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = char

	local bb = Instance.new("BillboardGui")
	bb.Name = "OxyPlayerESPTag"
	bb.Adornee = hrp
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(220, 46)
	bb.StudsOffset = Vector3.new(0, 2.8, 0)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromHex("#FFFFFF")
	label.TextStrokeTransparency = 0
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.Text = plr.Name
	label.Parent = bb

	bb.Parent = hrp
	local box = makeBoxAdornment(hrp, color, 0.5)
	pcall(function()
		box.Size = hrp.Size + Vector3.new(0.3, 0.3, 0.3)
	end)
	return { highlight = hl, billboard = bb, label = label, box = box }
end

local function refreshPlayerESP()
	local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	local count = 0

	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if plr ~= LocalPlayer and playerEspEnabled and char and hrp and sameDimension(plr) then
			local e = playerEspObjs[plr]
			if not e or e.highlight.Adornee ~= char then
				removePlayerEsp(plr)
				e = createPlayerEsp(plr, char, hrp)
				playerEspObjs[plr] = e
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			local dist = localRoot and (hrp.Position - localRoot.Position).Magnitude or 0
			e.label.Text = string.format("%s | %d HP | %dm", plr.Name, hum and math.floor(hum.Health) or 0, math.floor(dist))
			count += 1
		else
			removePlayerEsp(plr)
		end
	end

	for plr in pairs(playerEspObjs) do
		if not playerEspEnabled or not plr.Parent then
			removePlayerEsp(plr)
		end
	end
	lastPlayerCount = count
	return count
end

task.spawn(function()
	while true do
		task.wait(0.25)
		pcall(refreshPlayerESP)
	end
end)

local movementEnabled = false
local walkSpeedValue = 17
local jumpPowerValue = 59
local DefaultWalkSpeed = 17.2
local DefaultJumpPower = 58.9
local applyingMove = false

local function setHumanoidProp(hum, prop, value)
	applyingMove = true
	pcall(function()
		hum[prop] = value
	end)
	applyingMove = false
end

local function applyMovement()
	local hum = getLocalHumanoid()
	if hum and movementEnabled then
		hum.UseJumpPower = true
		if hum.WalkSpeed ~= walkSpeedValue then
			setHumanoidProp(hum, "WalkSpeed", walkSpeedValue)
		end
		if hum.JumpPower ~= jumpPowerValue then
			setHumanoidProp(hum, "JumpPower", jumpPowerValue)
		end
	end
end

RunService.Heartbeat:Connect(applyMovement)

if getrawmetatable and setreadonly and newcclosure then
	local mt = getrawmetatable(game)
	if mt and mt.__newindex and pcall(setreadonly, mt, false) then
		local oldNewindex = mt.__newindex
		mt.__newindex = newcclosure(function(self, key, value)
			if movementEnabled and not applyingMove and (key == "WalkSpeed" or key == "JumpPower") then
				local ok, isOurs = pcall(function()
					return typeof(self) == "Instance" and self:IsA("Humanoid") and self == getLocalHumanoid()
				end)
				if ok and isOurs then
					applyingMove = true
					oldNewindex(self, key, key == "WalkSpeed" and walkSpeedValue or jumpPowerValue)
					applyingMove = false
					return
				end
			end
			return oldNewindex(self, key, value)
		end)
		pcall(setreadonly, mt, true)
	end
end

local Remotes = ReplicatedStorage:WaitForChild("OpenCraftRemotes")
local ShootBowRemote = Remotes:WaitForChild("ShootBow")
local AttackEntityRemote = Remotes:WaitForChild("AttackEntity")

local silentAimEnabled = false
local silentAimFov = 90
local silentAimRange = 120
local silentAimMobs = false

local aimbotEnabled = false
local aimbotFov = 60
local aimbotRange = 120
local aimbotMobs = false

local killAuraEnabled = false
local killAuraRange = 12
local killAuraPlayers = true
local killAuraMobs = true

local function validatePlayer(plr)
	if plr == LocalPlayer then
		return nil
	end
	local char = plr.Character
	if not char then
		return nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hum or hum.Health <= 0 or not hrp then
		return nil
	end
	if not sameDimension(plr) then
		return nil
	end
	if Workspace:GetAttribute("OC_PvP") == false then
		return nil
	end
	local head = char:FindFirstChild("Head")
	local point = head and head:IsA("BasePart") and head.Position or hrp.Position
	return { kind = "player", plr = plr, char = char, hum = hum, root = hrp, point = point, id = plr.UserId }
end

local function collectMobs()
	local list = {}
	local folder = Workspace:FindFirstChild("OpenCraftMobsClient")
	if not folder then
		return list
	end
	local seen = {}
	for _, d in ipairs(folder:GetDescendants()) do
		local mobId = d:GetAttribute("MobId")
		if typeof(mobId) == "string" and mobId ~= "" and not seen[mobId] then
			local model = d:IsA("Model") and d or d:FindFirstAncestorOfClass("Model")
			if model then
				seen[mobId] = true
				local okDim, mobDim = pcall(function()
					return model:GetAttribute("Dimension") or d:GetAttribute("Dimension")
				end)
				if not okDim or typeof(mobDim) ~= "string" or mobDim == getLocalDimension() then
					local point
					if d:IsA("BasePart") then
						point = d.Position
					else
						local okBox, cf = pcall(function()
							return model:GetBoundingBox()
						end)
						if okBox and cf then
							point = cf.Position
						end
					end
					if point then
						table.insert(list, { kind = "mob", id = mobId, model = model, point = point })
					end
				end
			end
		end
	end
	return list
end

local function collectTargets(includePlayers, includeMobs)
	local list = {}
	if includePlayers then
		for _, plr in ipairs(Players:GetPlayers()) do
			local t = validatePlayer(plr)
			if t then
				table.insert(list, t)
			end
		end
	end
	if includeMobs then
		for _, t in ipairs(collectMobs()) do
			table.insert(list, t)
		end
	end
	return list
end

local function findFovTarget(fovDeg, maxRange, includeMobs)
	local cam = Workspace.CurrentCamera
	local hum = getLocalHumanoid()
	if not cam or not hum or hum.Health <= 0 then
		return nil
	end
	local origin = cam.CFrame.Position
	local look = cam.CFrame.LookVector
	local best, bestAngle = nil, math.rad(fovDeg * 0.5)
	for _, t in ipairs(collectTargets(true, includeMobs)) do
		local delta = t.point - origin
		local dist = delta.Magnitude
		if dist > 0.5 and dist <= maxRange then
			local angle = math.acos(math.clamp(look:Dot(delta.Unit), -1, 1))
			if angle <= bestAngle then
				bestAngle = angle
				best = t
			end
		end
	end
	return best
end

if getrawmetatable and setreadonly and getnamecallmethod and newcclosure then
	local gameMt = getrawmetatable(game)
	if gameMt and gameMt.__namecall and pcall(setreadonly, gameMt, false) then
		local oldNamecall = gameMt.__namecall
		gameMt.__namecall = newcclosure(function(self, ...)
			local method = getnamecallmethod()
			if method == "FireServer" and silentAimEnabled and typeof(self) == "Instance" and self.Name == "ShootBow" then
				local args = table.pack(...)
				local data = args[1]
				if type(data) == "table" then
					local origin = data.origin
					if typeof(origin) ~= "Vector3" then
						local cam = Workspace.CurrentCamera
						origin = cam and cam.CFrame.Position or Vector3.new(0, 0, 0)
					end
					local target = findFovTarget(silentAimFov, silentAimRange, silentAimMobs)
					if target then
						local dir = target.point - origin
						if dir.Magnitude > 0.01 then
							data.direction = dir.Unit
						end
					end
				end
				return oldNamecall(self, table.unpack(args, 1, args.n))
			end
			return oldNamecall(self, ...)
		end)
		pcall(setreadonly, gameMt, true)
	end
end

local function aimbotStep()
	if not aimbotEnabled then
		return
	end
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	local target = findFovTarget(aimbotFov, aimbotRange, aimbotMobs)
	if target then
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, target.point)
	end
end

local lastKillAuraAttack = 0

task.spawn(function()
	while true do
		task.wait(0.1)
		if killAuraEnabled then
			local now = os.clock()
			if now - lastKillAuraAttack >= 0.5 then
				local hum = getLocalHumanoid()
				local char = LocalPlayer.Character
				local root = char and char:FindFirstChild("HumanoidRootPart")
				if hum and hum.Health > 0 and root then
					local best, bestDist = nil, killAuraRange
					for _, t in ipairs(collectTargets(killAuraPlayers, killAuraMobs)) do
						local d = (t.point - root.Position).Magnitude
						if d <= bestDist then
							bestDist = d
							best = t
						end
					end
					if best then
						lastKillAuraAttack = now
						pcall(function()
							AttackEntityRemote:FireServer({
								targetType = best.kind,
								targetId = best.id,
								isSprinting = false,
								charge = 1,
								ground = true,
								fall = false,
								aim = best.point,
								held = false,
							})
						end)
					end
				end
			end
		end
	end
end)

local function countTable(t)
	local n = 0
	for _ in pairs(t) do
		n += 1
	end
	return n
end

local function runDiagnostics()
	local out = {}
	local ok, desc = pcall(function()
		return Workspace:GetDescendants()
	end)
	local total = ok and #desc or -1
	table.insert(out, "Workspace descendants: " .. tostring(total))
	local oreParts, oreAny, chests = 0, 0, 0
	local byKind = {}
	local samples = {}
	if ok then
		for _, d in ipairs(desc) do
			local lower = string.lower(d.Name)
			if string.match(lower, "_ore$") then
				oreAny += 1
				local k = oreKindOf(d.Name)
				if k then
					byKind[k] = (byKind[k] or 0) + 1
				end
				if d:IsA("BasePart") then
					oreParts += 1
				end
				if #samples < 4 then
					table.insert(samples, d.ClassName .. " | " .. d:GetFullName())
				end
			end
			if d:IsA("BasePart") and lower == "chest_base" then
				chests += 1
			end
		end
	end
	table.insert(out, string.format("ore-named: %d total, %d BaseParts, chest_base: %d", oreAny, oreParts, chests))
	local kinds = {}
	for _, k in ipairs(OreOrder) do
		if byKind[k] then
			table.insert(kinds, k .. "=" .. byKind[k])
		end
	end
	table.insert(out, "kinds: " .. (#kinds > 0 and table.concat(kinds, " ") or "none"))
	for _, s in ipairs(samples) do
		table.insert(out, "  " .. s)
	end
	table.insert(out, string.format("players: %d (localDim=%s)", #Players:GetPlayers(), getLocalDimension()))
	for _, plr in ipairs(Players:GetPlayers()) do
		table.insert(out, string.format("  %s dim=%s char=%s", plr.Name, tostring(plr:GetAttribute("Dimension")), plr.Character and "yes" or "no"))
	end
	table.insert(out, string.format("objs: ore=%d chest=%d player=%d", countTable(oreObjs), countTable(storageObjs), countTable(playerEspObjs)))
	local text = table.concat(out, "\n")
	if print then
		print("[OxyDiagnostics]\n" .. text)
	end
	notify("ESP Diagnostics", text)
	return text
end

local VisualsTab = Window:Tab({
	Title = "Visuals",
	Icon = "eye",
})

VisualsTab:Button({
	Title = "ESP Diagnostics",
	Desc = "Show what the ESP scan sees",
	Callback = function()
		runDiagnostics()
	end,
})

VisualsTab:Section({
	Title = "Lighting",
})

VisualsTab:Toggle({
	Title = "Fullbright",
	Desc = "Removes night darkness, shadows and fog",
	Value = false,
	Callback = function(state)
		fullbrightEnabled = state
		if state then
			saveLightingState()
			if not fullbrightBound then
				fullbrightBound = true
				RunService:BindToRenderStep("OxyFullbright", Enum.RenderPriority.Last.Value, fullbrightStep)
			end
			applyFullbright()
		else
			if fullbrightBound then
				fullbrightBound = false
				pcall(function()
					RunService:UnbindFromRenderStep("OxyFullbright")
				end)
			end
			restoreLightingState()
		end
	end,
})

VisualsTab:Section({
	Title = "Ores",
})

VisualsTab:Toggle({
	Title = "Ore ESP",
	Desc = "Outline ores in the world",
	Value = false,
	Callback = function(state)
		oreEnabled = state
		local ok, res = pcall(refreshOreESP)
		if not ok then
			notify("Ore ESP error", tostring(res))
		elseif state then
			notify("Ore ESP", string.format("%d ore parts highlighted", res))
		end
	end,
})

for _, kind in ipairs(OreOrder) do
	local color = OreColors[kind]
	VisualsTab:Toggle({
		Title = string.upper(string.sub(kind, 1, 1)) .. string.sub(kind, 2) .. " Ore",
		Desc = string.format("Color: #%02X%02X%02X (normal + deepslate)", color.R * 255, color.G * 255, color.B * 255),
		Value = true,
		Callback = function(state)
			oreKindEnabled[kind] = state
			refreshOreESP()
		end,
	})
end

VisualsTab:Section({
	Title = "Storage",
})

VisualsTab:Toggle({
	Title = "Chest ESP",
	Desc = "Outline chest bases (normal + double chests)",
	Value = false,
	Callback = function(state)
		storageEnabled = state
		local ok, res = pcall(refreshStorageESP)
		if not ok then
			notify("Chest ESP error", tostring(res))
		elseif state then
			notify("Chest ESP", string.format("%d chest bases highlighted", res))
		end
	end,
})

VisualsTab:Section({
	Title = "Players",
})

VisualsTab:Toggle({
	Title = "Player ESP",
	Desc = "Highlight players with name, health and distance",
	Value = false,
	Callback = function(state)
		playerEspEnabled = state
		local ok, res = pcall(refreshPlayerESP)
		if not ok then
			notify("Player ESP error", tostring(res))
		elseif state then
			notify("Player ESP", string.format("%d players highlighted", res))
		end
	end,
})

local MovementTab = Window:Tab({
	Title = "Movement",
	Icon = "move",
})

MovementTab:Section({
	Title = "Humanoid Movement",
})

MovementTab:Toggle({
	Title = "Enable Movement Override",
	Desc = "Applies custom WalkSpeed and JumpPower",
	Value = false,
	Callback = function(state)
		movementEnabled = state
		if not state then
			local hum = getLocalHumanoid()
			if hum then
				setHumanoidProp(hum, "WalkSpeed", DefaultWalkSpeed)
				setHumanoidProp(hum, "JumpPower", DefaultJumpPower)
			end
		end
	end,
})

MovementTab:Slider({
	Title = "Walk Speed",
	Desc = "Default: 17",
	Step = 1,
	Value = {
		Min = 17,
		Max = 200,
		Default = 17,
	},
	Callback = function(value)
		walkSpeedValue = value
	end,
})

MovementTab:Slider({
	Title = "Jump Power",
	Desc = "Default: 59",
	Step = 1,
	Value = {
		Min = 59,
		Max = 300,
		Default = 59,
	},
	Callback = function(value)
		jumpPowerValue = value
	end,
})

local CombatTab = Window:Tab({
	Title = "Combat",
	Icon = "swords",
})

CombatTab:Section({
	Title = "Bow Silent Aim",
})

CombatTab:Toggle({
	Title = "Silent Aim",
	Desc = "Redirects ShootBow direction to the nearest player in FOV",
	Value = false,
	Callback = function(state)
		silentAimEnabled = state
	end,
})

CombatTab:Toggle({
	Title = "Silent Aim Target Mobs",
	Value = false,
	Callback = function(state)
		silentAimMobs = state
	end,
})

CombatTab:Slider({
	Title = "Silent Aim FOV",
	Desc = "Degrees",
	Step = 1,
	Value = {
		Min = 10,
		Max = 360,
		Default = 90,
	},
	Callback = function(value)
		silentAimFov = value
	end,
})

CombatTab:Slider({
	Title = "Silent Aim Range",
	Desc = "Studs",
	Step = 5,
	Value = {
		Min = 10,
		Max = 400,
		Default = 120,
	},
	Callback = function(value)
		silentAimRange = value
	end,
})

CombatTab:Section({
	Title = "Aimbot",
})

CombatTab:Toggle({
	Title = "Aimbot",
	Desc = "Locks camera onto the nearest target in FOV",
	Value = false,
	Callback = function(state)
		aimbotEnabled = state
		if state then
			RunService:BindToRenderStep("OxyAimbot", Enum.RenderPriority.Camera.Value + 1, aimbotStep)
		else
			pcall(function()
				RunService:UnbindFromRenderStep("OxyAimbot")
			end)
		end
	end,
})

CombatTab:Toggle({
	Title = "Aimbot Target Mobs",
	Value = false,
	Callback = function(state)
		aimbotMobs = state
	end,
})

CombatTab:Slider({
	Title = "Aimbot FOV",
	Desc = "Degrees",
	Step = 1,
	Value = {
		Min = 5,
		Max = 180,
		Default = 60,
	},
	Callback = function(value)
		aimbotFov = value
	end,
})

CombatTab:Slider({
	Title = "Aimbot Range",
	Desc = "Studs",
	Step = 5,
	Value = {
		Min = 10,
		Max = 400,
		Default = 120,
	},
	Callback = function(value)
		aimbotRange = value
	end,
})

CombatTab:Section({
	Title = "Kill Aura",
})

CombatTab:Toggle({
	Title = "Kill Aura",
	Desc = "Auto AttackEntity on the nearest target with whatever is held",
	Value = false,
	Callback = function(state)
		killAuraEnabled = state
	end,
})

CombatTab:Toggle({
	Title = "Kill Aura Players",
	Value = true,
	Callback = function(state)
		killAuraPlayers = state
	end,
})

CombatTab:Toggle({
	Title = "Kill Aura Mobs",
	Value = true,
	Callback = function(state)
		killAuraMobs = state
	end,
})

CombatTab:Slider({
	Title = "Kill Aura Range",
	Desc = "Studs (~3-4 per block)",
	Step = 1,
	Value = {
		Min = 4,
		Max = 40,
		Default = 12,
	},
	Callback = function(value)
		killAuraRange = value
	end,
})
