local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
end

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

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
		if plr ~= LocalPlayer and playerEspEnabled and char and hrp then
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

local function applyMovement()
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		if movementEnabled then
			hum.UseJumpPower = true
			hum.WalkSpeed = walkSpeedValue
			hum.JumpPower = jumpPowerValue
		end
	end
end

RunService.Heartbeat:Connect(applyMovement)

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

local CombatTab = Window:Tab({
	Title = "Combat",
	Icon = "swords",
})

CombatTab:Paragraph({
	Title = "Bow features coming soon",
	Desc = "Silent aim, aimbot and kill aura will be added once the bow remote and target data are mapped.",
	Image = "solar:info-circle-bold",
	Color = "Yellow",
})
