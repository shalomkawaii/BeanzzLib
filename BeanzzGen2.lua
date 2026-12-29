-- nutts-Menü mit Orion UI. Der Dateiname bleibt, damit der Link gleich bleibt.
-- Die Callbacks geben nur Werte aus, hier kommt deine eigene Logik rein.
local OrionLib = loadstring(game:HttpGet("https://raw.githubusercontent.com/shalomkawaii/BeanzzLib/main/Orion.lua"))()

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local function log(name)
	return function(...)
		print("[" .. name .. "]", ...)
	end
end

-- Lädt das Logo einmal und legt es im Workspace des Executors ab.
-- Kann der Executor das nicht, startet das Menü ohne Logo.
local function getLogo()
	local ok, asset = pcall(function()
		local path = "nutts/logo_v2.png"
		if not isfile(path) then
			if not isfolder("nutts") then
				makefolder("nutts")
			end
			writefile(path, game:HttpGet("https://api.nutts.wtf/logo.png"))
		end
		return getcustomasset(path)
	end)
	return ok and asset or nil
end
local logo = getLogo()

local Window = OrionLib:MakeWindow({
	Name = "nutts",
	ShowIcon = logo ~= nil,
	Icon = logo,
	HidePremium = true,
	SaveConfig = true,
	ConfigFolder = "nutts_config",
	IntroEnabled = false,
})

---------------------------------------------------------------------
local Home = Window:MakeTab({ Name = "Home", Icon = "home" })
Home:AddParagraph("Welcome back, " .. LocalPlayer.DisplayName, "Join discord.gg/beanzhub for updates and support.")

local Info = Home:AddSection({ Name = "Server" })
local Place = Info:AddLabel("Game: " .. game.PlaceId)
local Team = Info:AddLabel("Team: None")
local Count = Info:AddLabel("Players: 0")

local function updateTeam()
	Team:Set("Team: " .. (LocalPlayer.Team and LocalPlayer.Team.Name or "None"))
end
local function updateCount()
	Count:Set("Players: " .. #Players:GetPlayers() .. " / " .. Players.MaxPlayers)
end
updateTeam()
updateCount()
LocalPlayer:GetPropertyChangedSignal("Team"):Connect(updateTeam)
Players.PlayerAdded:Connect(updateCount)
Players.PlayerRemoving:Connect(function()
	task.defer(updateCount)
end)
task.spawn(function()
	local ok, info = pcall(function()
		return game:GetService("MarketplaceService"):GetProductInfo(game.PlaceId)
	end)
	if ok and info and info.Name then
		Place:Set("Game: " .. info.Name)
	end
end)

---------------------------------------------------------------------
local Aimbot = Window:MakeTab({ Name = "Aimbot", Icon = "target" })
Aimbot:AddToggle({ Name = "Enabled", Default = false, Flag = "aim_enabled", Save = true, Callback = log("Aimbot") })
Aimbot:AddBind({ Name = "Keybind", Default = Enum.KeyCode.E, Hold = true, Flag = "aim_key", Save = true, Callback = log("Aimbot Key") })
Aimbot:AddDropdown({ Name = "Target Part", Default = "Head", Options = { "Head", "Torso", "Random" }, Flag = "aim_part", Save = true, Callback = log("Target Part") })
Aimbot:AddSlider({ Name = "FOV", Min = 10, Max = 500, Default = 120, Increment = 5, ValueName = "px", Flag = "aim_fov", Save = true, Callback = log("FOV") })
Aimbot:AddSlider({ Name = "Smoothness", Min = 0, Max = 1, Default = 0.35, Increment = 0.05, Flag = "aim_smooth", Save = true, Callback = log("Smoothness") })

local SilentAim = Window:MakeTab({ Name = "SilentAim", Icon = "crosshair" })
SilentAim:AddToggle({ Name = "Enabled", Default = false, Flag = "silent_enabled", Save = true, Callback = log("SilentAim") })
SilentAim:AddSlider({ Name = "Hit Chance", Min = 0, Max = 100, Default = 80, Increment = 1, ValueName = "%", Flag = "silent_chance", Save = true, Callback = log("Hit Chance") })

local GunMod = Window:MakeTab({ Name = "Gun Mod", Icon = "shield" })
GunMod:AddToggle({ Name = "No Recoil", Default = false, Flag = "gun_recoil", Save = true, Callback = log("No Recoil") })
GunMod:AddToggle({ Name = "No Spread", Default = false, Flag = "gun_spread", Save = true, Callback = log("No Spread") })

local CarMod = Window:MakeTab({ Name = "Car Mod", Icon = "car" })
CarMod:AddSlider({ Name = "Speed", Min = 1, Max = 5, Default = 1, Increment = 0.1, ValueName = "x", Flag = "car_speed", Save = true, Callback = log("Speed") })
CarMod:AddButton({ Name = "Flip Car", Callback = log("Flip Car") })

local Esp = Window:MakeTab({ Name = "Esp", Icon = "user" })
Esp:AddToggle({ Name = "Enabled", Default = false, Flag = "esp_enabled", Save = true, Callback = log("Esp") })
Esp:AddToggle({ Name = "Team Check", Default = true, Flag = "esp_team", Save = true, Callback = log("Team Check") })
Esp:AddColorpicker({ Name = "Color", Default = Color3.fromRGB(139, 92, 246), Flag = "esp_color", Save = true, Callback = log("Esp Color") })
Esp:AddTextbox({ Name = "Ignore Player", Default = "", TextDisappear = false, Callback = log("Ignore Player") })

OrionLib:Init()
