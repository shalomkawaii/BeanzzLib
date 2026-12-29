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
if not LOGO and type(getcustomasset) == "function" then
	LOGO = "lucide:bean" -- ohne eigenes Logo: Bohnen-Icon, das Gen2 selbst nachlädt
end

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
	TabBackground = ColorSequence.new(ACCENT), -- Gen2 mischt das zu 40 % mit dem Hintergrund
	TabStroke = ColorSequence.new(ACCENT),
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

local MUTED = Color3.fromRGB(150, 153, 160)

local function create(class, props)
	local object = Instance.new(class)
	for key, value in pairs(props) do
		if key ~= "Parent" then
			object[key] = value
		end
	end
	object.Parent = props.Parent
	return object
end

local function label(parent, text, size, color, props)
	local object = create("TextLabel", {
		BackgroundTransparency = 1,
		Text = text,
		TextSize = size,
		TextColor3 = color,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in pairs(props) do
		object[key] = value
	end
	object.Parent = parent
	return object
end

-- Profil: großer Avatar, Name und Begrüßung
local nameLabel
local profileTexts = {}
Home:CreateCustom({
	name = "Profile",
	value = "",
	height = 122,
	render = function(frame)
		local avatar = create("ImageLabel", {
			BackgroundColor3 = CARD,
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(64, 64),
			Image = "rbxthumb://type=AvatarHeadShot&id=" .. LocalPlayer.UserId .. "&w=150&h=150",
			Parent = frame,
		})
		create("UICorner", { CornerRadius = UDim.new(1, 0), Parent = avatar })
		nameLabel = label(frame, LocalPlayer.DisplayName, 26, Theme.TitlingColor, {
			Position = UDim2.fromOffset(84, 10),
			Size = UDim2.new(1, -88, 0, 28),
		})
		profileTexts[1] = label(frame, "@" .. LocalPlayer.Name, 16, MUTED, {
			Position = UDim2.fromOffset(84, 40),
			Size = UDim2.new(1, -88, 0, 20),
		})
		profileTexts[2] = label(frame, "Thanks for using " .. NAME .. "! Join " .. DISCORD .. " for updates, news and support.", 15, MUTED, {
			Position = UDim2.fromOffset(4, 80),
			Size = UDim2.new(1, -8, 0, 36),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end,
	update = function(_, _, theme)
		nameLabel.FontFace = theme.TitleFont
		for _, object in ipairs(profileTexts) do
			object.FontFace = theme.Font
		end
	end,
})

-- Spiel, Team und Spieler zusammen in einer Karte
local ROW = 44
local infoNames, infoValues = {}, {}
Home:CreateCustom({
	name = "Info",
	value = "",
	height = ROW * 3,
	render = function(frame)
		local card = create("Frame", {
			BackgroundColor3 = CARD,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Parent = frame,
		})
		create("UICorner", { CornerRadius = Theme.ElementCornerRadius, Parent = card })
		for index, name in ipairs({ "Place ID", "Your Team", "Players" }) do
			infoNames[index] = label(card, name, 16, MUTED, {
				Position = UDim2.fromOffset(16, (index - 1) * ROW),
				Size = UDim2.fromOffset(90, ROW),
			})
			infoValues[index] = label(card, "", 16, Theme.ContentColor, {
				Position = UDim2.fromOffset(112, (index - 1) * ROW),
				Size = UDim2.new(1, -128, 0, ROW),
				TextXAlignment = Enum.TextXAlignment.Right,
			})
		end
	end,
	update = function(_, _, theme)
		for index = 1, 3 do
			infoNames[index].FontFace = theme.Font
			infoValues[index].FontFace = theme.Font
		end
	end,
})

local function setInfo(index, text)
	if not Window.unloaded then
		infoValues[index].Text = text
	end
end

local function updateTeam()
	setInfo(2, LocalPlayer.Team and LocalPlayer.Team.Name or "None")
end

local function updatePlayers()
	setInfo(3, #Players:GetPlayers() .. " / " .. Players.MaxPlayers)
end

setInfo(1, tostring(game.PlaceId))
updateTeam()
updatePlayers()

task.spawn(function()
	local ok, info = pcall(function()
		return MarketplaceService:GetProductInfo(game.PlaceId)
	end)
	if ok and info and info.Name then
		setInfo(1, game.PlaceId .. " - " .. info.Name)
	end
end)
LocalPlayer:GetPropertyChangedSignal("Team"):Connect(updateTeam)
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
