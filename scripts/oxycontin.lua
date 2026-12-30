local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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
	WindUI:Notify({
		Title = title,
		Content = content,
		Icon = "bell",
		Duration = 4,
	})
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
local oreHighlights = {}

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

local function removeOreHighlight(part)
	local h = oreHighlights[part]
	if h then
		oreHighlights[part] = nil
		pcall(function()
			h:Destroy()
		end)
	end
end

local function addOreHighlight(part)
	local kind = oreKindOf(part.Name)
	if not kind or not oreKindEnabled[kind] or not part:IsA("BasePart") then
		return
	end
	if oreHighlights[part] then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "OxyOreESP"
	h.Adornee = part
	h.FillTransparency = 1
	h.OutlineColor = OreColors[kind]
	h.OutlineSize = 2
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = part
	oreHighlights[part] = h
end

local function refreshOreESP()
	if oreEnabled then
		local world = Workspace:FindFirstChild("OpenCraftWorld")
		if world then
			for _, d in ipairs(world:GetDescendants()) do
				if d:IsA("BasePart") then
					addOreHighlight(d)
				end
			end
		end
	end
	local stale = {}
	for part in pairs(oreHighlights) do
		local kind = oreKindOf(part.Name)
		if not oreEnabled or not part.Parent or not kind or not oreKindEnabled[kind] then
			table.insert(stale, part)
		end
	end
	for _, part in ipairs(stale) do
		removeOreHighlight(part)
	end
end

task.spawn(function()
	while true do
		task.wait(0.4)
		pcall(refreshOreESP)
	end
end)

local ChestColor = Color3.fromHex("#FFC400")
local storageEnabled = false
local storageHighlights = {}
local StorageFolders = { "OpenCraftBlockEntities", "OpenCraftWorld" }

local function isChestBase(inst)
	return inst:IsA("BasePart") and string.lower(inst.Name) == "chest_base"
end

local function removeStorageHighlight(part)
	local h = storageHighlights[part]
	if h then
		storageHighlights[part] = nil
		pcall(function()
			h:Destroy()
		end)
	end
end

local function addStorageHighlight(part)
	if not isChestBase(part) or storageHighlights[part] then
		return
	end
	local h = Instance.new("Highlight")
	h.Name = "OxyStorageESP"
	h.Adornee = part
	h.FillTransparency = 1
	h.OutlineColor = ChestColor
	h.OutlineSize = 2
	h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	h.Parent = part
	storageHighlights[part] = h
end

local function refreshStorageESP()
	if storageEnabled then
		for _, folderName in ipairs(StorageFolders) do
			local folder = Workspace:FindFirstChild(folderName)
			if folder then
				for _, d in ipairs(folder:GetDescendants()) do
					if isChestBase(d) then
						addStorageHighlight(d)
					end
				end
			end
		end
	end
	local stale = {}
	for part in pairs(storageHighlights) do
		if not storageEnabled or not part.Parent or not isChestBase(part) then
			table.insert(stale, part)
		end
	end
	for _, part in ipairs(stale) do
		removeStorageHighlight(part)
	end
end

task.spawn(function()
	while true do
		task.wait(0.4)
		pcall(refreshStorageESP)
	end
end)

local playerEspEnabled = false
local playerEspObjs = {}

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
		end)
	end
end

local function createPlayerEsp(plr, char, hrp)
	local hl = Instance.new("Highlight")
	hl.Name = "OxyPlayerESP"
	hl.Adornee = char
	hl.FillColor = Color3.fromHex("#FF3B3B")
	hl.FillTransparency = 0.65
	hl.OutlineColor = Color3.fromHex("#FF3B3B")
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = char

	local bb = Instance.new("BillboardGui")
	bb.Name = "OxyPlayerESPTag"
	bb.Adornee = hrp
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(210, 46)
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
	return { highlight = hl, billboard = bb, label = label }
end

local function refreshPlayerESP()
	local localRoot = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")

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
		else
			removePlayerEsp(plr)
		end
	end

	for plr in pairs(playerEspObjs) do
		if not playerEspEnabled or not plr.Parent then
			removePlayerEsp(plr)
		end
	end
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

local function getLocalHumanoid()
	local char = LocalPlayer.Character
	return char and char:FindFirstChildOfClass("Humanoid")
end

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

local VisualsTab = Window:Tab({
	Title = "Visuals",
	Icon = "eye",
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
		refreshOreESP()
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
		refreshStorageESP()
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
		refreshPlayerESP()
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
			local char = LocalPlayer.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = DefaultWalkSpeed
				hum.JumpPower = DefaultJumpPower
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
	Desc = "Also target mobs when no setting excludes them",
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
	Desc = "Auto AttackEntity on the nearest target (hold a melee weapon)",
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
