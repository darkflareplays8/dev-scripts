-- OxyContin Hub
-- Runs only in the target game (loader checks PlaceId before loading this file).

local PLACE_ID = 114933900009778
if game.PlaceId ~= PLACE_ID then
	return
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

-- Home tab (empty for now)
local HomeTab = Window:Tab({
	Title = "Home",
	Icon = "house",
})

HomeTab:Section({
	Title = "Home",
})

HomeTab:Paragraph({
	Title = "OxyContin Hub",
	Desc = "Loaded successfully. Features coming soon.",
	Image = "solar:check-circle-bold",
	Color = "Green",
})
