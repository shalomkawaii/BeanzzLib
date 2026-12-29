--[[
	Beanzz UI auf Basis von Rayfield Gen2
	Gen2: Copyright (c) 2026 Corridon Capital, MPL-2.0
	https://github.com/SiriusSoftwareLtd/rayfield-gen2

	Gen2 wird unverändert vom offiziellen Lader geladen. Hier stehen nur unser Theme und unsere Tabs.
	Die Callbacks geben nur Werte aus, dort kommt deine eigene Logik rein.
]]

local Rayfield = loadstring(game:HttpGet("https://sirius.menu/gen2"))()

local Players = game:GetService("Players")
local MarketplaceService = game:GetService("MarketplaceService")
local LocalPlayer = Players.LocalPlayer

local NAME = "Beanzz"
local DISCORD = "discord.gg/beanzhub"
local LOGO = nil -- Asset-ID deines Logos als Zahl, z.B. 123456789

---------------------------------------------------------------------
-- Theme: dunkles Blaugrau mit blauem Akzent
---------------------------------------------------------------------
local ACCENT = Color3.fromRGB(76, 141, 255)
local WINDOW = Color3.fromRGB(22, 24, 29)
local CARD = Color3.fromRGB(34, 36, 41)
local SELECTED = Color3.fromRGB(40, 43, 52)
local TRACK = Color3.fromRGB(58, 62, 70)

local Theme = {
	-- Fenster
	WindowColor = ColorSequence.new(WINDOW),
	ShadowColor = Color3.fromRGB(8, 9, 12),
	CornerRoundness = UDim.new(0, 14),
	LiveAnimation = false,

	-- Text
	TitlingColor = Color3.fromRGB(245, 245, 245),
	ContentColor = Color3.fromRGB(235, 236, 238),
	ActionColor = Color3.fromRGB(190, 193, 200),

	-- Tabs
	TabColor = Color3.fromRGB(245, 245, 245),
	TabBackground = ColorSequence.new(SELECTED),
	TabStroke = ColorSequence.new(SELECTED), -- gleiche Farbe = kein sichtbarer Rahmen
	PillCornerRadius = UDim.new(0, 9),

	-- Karten ohne sichtbaren Rahmen
	ElementGradient = ColorSequence.new(CARD),
	ElementStroke = CARD,
	ElementStrokeGradient = ColorSequence.new(CARD),
	ElementStrokeHover = Color3.fromRGB(52, 56, 66),
	ElementCornerRadius = UDim.new(0, 10),
	StatBackground = CARD,

	-- Akzent
	AccentColor = ACCENT,
	AccentStroke = Color3.fromRGB(120, 170, 255),
	AccentGlow = 1, -- kein Leuchten
	DropdownHighlight = ACCENT,

	-- Slider
	SliderBackground = TRACK,
	SliderBackgroundHover = Color3.fromRGB(70, 75, 84),
	SliderProgress = ColorSequence.new(ACCENT),
	SliderHandle = Color3.fromRGB(255, 255, 255),

	-- Dialoge
	NeutralButton = SELECTED,
	NeutralButtonHover = Color3.fromRGB(52, 56, 66),
}

local function log(name)
	return function(...)
		print("[" .. name .. "]", ...)
	end
end

---------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------
local Window = Rayfield:CreateWindow({
	name = NAME,
	subtitle = DISCORD,
	icon = LOGO,
	theme = Theme,
	sidebarLayout = true,
	profile = "@" .. LocalPlayer.Name, -- Anzeigename und Avatar setzt Gen2 selbst
	showName = NAME,
	showIcon = LOGO,
	disableScriptSearch = true, -- kein Such-Button für fremde Scripts
	configuration = {
		autoSave = true,
		autoLoad = true,
		fileName = NAME,
	},
})

---------------------------------------------------------------------
-- Home
---------------------------------------------------------------------
local Home = Window:CreateTab({ name = "Home", icon = 10723407389 })

Home:CreateText({
	name = "Welcome back, " .. LocalPlayer.DisplayName,
	text = "Thanks for using " .. NAME .. "! Join " .. DISCORD .. " for updates, news and support.",
})

local PlaceInfo = Home:CreateText({ name = "Place ID", text = tostring(game.PlaceId) })
task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and info and info.Name and not Window.unloaded then
		PlaceInfo:Set(game.PlaceId .. " - " .. info.Name)
	end
end)

local function teamName()
	return LocalPlayer.Team and LocalPlayer.Team.Name or "None"
end
local TeamInfo = Home:CreateText({ name = "Your Team", text = teamName() })
LocalPlayer:GetPropertyChangedSignal("Team"):Connect(function()
	if not Window.unloaded then
		TeamInfo:Set(teamName())
	end
end)

local function playerCount()
	return #Players:GetPlayers() .. " / " .. Players.MaxPlayers
end
local PlayerInfo = Home:CreateText({ name = "Players", text = playerCount() })
local function updatePlayers()
	if not Window.unloaded then
		PlayerInfo:Set(playerCount())
	end
end
Players.PlayerAdded:Connect(updatePlayers)
Players.PlayerRemoving:Connect(function()
	task.defer(updatePlayers)
end)

---------------------------------------------------------------------
-- Combat
-- enabledWhen: ausgegraut und gesperrt, solange der Toggle aus ist
---------------------------------------------------------------------
Window:CreateSection({ name = "Combat" })

local Aimbot = Window:CreateTab({ name = "Aimbot", icon = 10734977012 })
Aimbot:CreateSection({ name = "General" })
local AimEnabled = Aimbot:CreateToggle({ name = "Enabled", value = false, flag = "aim_enabled", callback = log("Aimbot") })
Aimbot:CreateKeybind({ name = "Keybind", value = Enum.KeyCode.E, hold = true, flag = "aim_key", enabledWhen = AimEnabled, callback = log("Aimbot Key") })
Aimbot:CreateDropdown({ name = "Target Part", options = { "Head", "Torso", "Random" }, value = "Head", flag = "aim_part", enabledWhen = AimEnabled, callback = log("Target Part") })
Aimbot:CreateSection({ name = "Aim" })
Aimbot:CreateSlider({ name = "FOV", range = { 10, 500 }, value = 120, increment = 5, suffix = " px", flag = "aim_fov", enabledWhen = AimEnabled, callback = log("FOV") })
Aimbot:CreateSlider({ name = "Smoothness", range = { 0, 1 }, value = 0.35, increment = 0.05, flag = "aim_smooth", enabledWhen = AimEnabled, callback = log("Smoothness") })

local SilentAim = Window:CreateTab({ name = "SilentAim", icon = 10709818534 })
local SilentEnabled = SilentAim:CreateToggle({ name = "Enabled", value = false, flag = "silent_enabled", callback = log("SilentAim") })
SilentAim:CreateSlider({ name = "Hit Chance", range = { 0, 100 }, value = 80, increment = 1, suffix = " %", flag = "silent_chance", enabledWhen = SilentEnabled, callback = log("Hit Chance") })

local GunMod = Window:CreateTab({ name = "Gun Mod", icon = 10734951847 })
GunMod:CreateToggle({ name = "No Recoil", value = false, flag = "gun_recoil", callback = log("No Recoil") })
GunMod:CreateToggle({ name = "No Spread", value = false, flag = "gun_spread", callback = log("No Spread") })

---------------------------------------------------------------------
-- Utility
---------------------------------------------------------------------
Window:CreateSection({ name = "Utility" })

local CarMod = Window:CreateTab({ name = "Car Mod", icon = 10709789810 })
CarMod:CreateSlider({ name = "Speed", range = { 1, 5 }, value = 1, increment = 0.1, suffix = " x", flag = "car_speed", callback = log("Speed") })
CarMod:CreateButton({ name = "Flip Car", callback = log("Flip Car") })

local Esp = Window:CreateTab({ name = "Esp", icon = 10747373176 })
Esp:CreateSection({ name = "General" })
local EspEnabled = Esp:CreateToggle({ name = "Enabled", value = false, flag = "esp_enabled", callback = log("Esp") })
Esp:CreateColorPicker({ name = "Color", color = Color3.fromRGB(139, 92, 246), flag = "esp_color", enabledWhen = EspEnabled, callback = log("Esp Color") })
Esp:CreateSection({ name = "Filter" })
Esp:CreateToggle({ name = "Team Check", value = true, flag = "esp_team", enabledWhen = EspEnabled, callback = log("Team Check") })
Esp:CreateInput({ name = "Ignore Player", placeholder = "Username", flag = "esp_ignore", enabledWhen = EspEnabled, callback = log("Ignore Player") })

---------------------------------------------------------------------
-- Einstellungen (Taste, Configs usw.) hat Gen2 schon eingebaut: Zahnrad oben rechts
---------------------------------------------------------------------
