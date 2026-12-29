-- Beanzz-Menü mit unserer eigenen Library (BeanzzLib.lua), ohne Rayfield.
-- Der Dateiname bleibt, damit der Link gleich bleibt.
-- Die Callbacks geben nur Werte aus, hier kommt deine eigene Logik rein.
-- Studio: BeanzzLib als ModuleScript neben dieses LocalScript legen.
local Library
if game:GetService("RunService"):IsStudio() then
	Library = require(script.Parent:WaitForChild("BeanzzLib"))
else
	Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/shalomkawaii/BeanzzLib/main/BeanzzLib.lua"))()
end

local function log(name)
	return function(...)
		print("[" .. name .. "]", ...)
	end
end

local Window = Library:MakeWindow({
	Name = "Beanzz",
	Subtitle = "discord.gg/beanzhub",
	Icon = nil, -- z.B. "rbxassetid://123456" für dein Logo
	ToggleKey = Enum.KeyCode.RightShift,
	SaveConfig = true,
	ConfigFolder = "Beanzz",
})

---------------------------------------------------------------------
Window:MakeSection({ Name = "Combat" })

local Aimbot = Window:MakeTab({ Name = "Aimbot", Icon = "target", Description = "Helps you stay on target" })
-- DependsOn graut die Zeile aus, solange der Toggle aus ist
local AimGeneral = Aimbot:AddSection({ Name = "General" })
local AimSliders = Aimbot:AddSection({ Name = "Aim", Side = "Right" }) -- rechte Spalte
local AimEnabled = AimGeneral:AddToggle({ Name = "Enabled", Default = false, Flag = "aim_enabled", Save = true, Callback = log("Aimbot") })
AimGeneral:AddBind({ Name = "Keybind", DependsOn = AimEnabled, Default = Enum.KeyCode.E, Hold = true, Flag = "aim_key", Save = true, Callback = log("Aimbot Key") })
AimSliders:AddSlider({ Name = "FOV", DependsOn = AimEnabled, Min = 10, Max = 500, Default = 120, Increment = 5, ValueName = "px", Flag = "aim_fov", Save = true, Callback = log("FOV") })
AimSliders:AddSlider({ Name = "Smoothness", DependsOn = AimEnabled, Min = 0, Max = 1, Default = 0.35, Increment = 0.05, Flag = "aim_smooth", Save = true, Callback = log("Smoothness") })
AimGeneral:AddDropdown({ Name = "Target Part", DependsOn = AimEnabled, Default = "Head", Options = { "Head", "Torso", "Random" }, Flag = "aim_part", Save = true, Callback = log("Target Part") })

local SilentAim = Window:MakeTab({ Name = "SilentAim", Icon = "crosshair", Description = "Hit chance without moving the camera" })
local SilentEnabled = SilentAim:AddToggle({ Name = "Enabled", Default = false, Flag = "silent_enabled", Save = true, Callback = log("SilentAim") })
SilentAim:AddSlider({ Name = "Hit Chance", DependsOn = SilentEnabled, Min = 0, Max = 100, Default = 80, ValueName = "%", Flag = "silent_chance", Save = true, Callback = log("Hit Chance") })

local GunMod = Window:MakeTab({ Name = "Gun Mod", Icon = "shield", Description = "Weapon handling" })
GunMod:AddToggle({ Name = "No Recoil", Default = false, Flag = "gun_recoil", Save = true, Callback = log("No Recoil") })
GunMod:AddToggle({ Name = "No Spread", Default = false, Flag = "gun_spread", Save = true, Callback = log("No Spread") })

---------------------------------------------------------------------
Window:MakeSection({ Name = "Utility" })

local CarMod = Window:MakeTab({ Name = "Car Mod", Icon = "car", Description = "Vehicle speed and tools" })
CarMod:AddSlider({ Name = "Speed", Min = 1, Max = 5, Default = 1, Increment = 0.1, ValueName = "x", Flag = "car_speed", Save = true, Callback = log("Speed") })
CarMod:AddButton({ Name = "Flip Car", Callback = log("Flip Car") })

local Esp = Window:MakeTab({ Name = "Esp", Icon = "user", Description = "Highlight other players" })
local EspGeneral = Esp:AddSection({ Name = "General" })
local EspEnabled = EspGeneral:AddToggle({ Name = "Enabled", Default = false, Flag = "esp_enabled", Save = true, Callback = log("Esp") })
EspGeneral:AddColorpicker({ Name = "Color", DependsOn = EspEnabled, Default = Color3.fromRGB(139, 92, 246), Flag = "esp_color", Save = true, Callback = log("Esp Color") })
local Filter = Esp:AddSection({ Name = "Filter", Side = "Right" })
Filter:AddToggle({ Name = "Team Check", DependsOn = EspEnabled, Default = true, Flag = "esp_team", Save = true, Callback = log("Team Check") })
Filter:AddTextbox({ Name = "Ignore Player", DependsOn = EspEnabled, Placeholder = "Username", Callback = log("Ignore Player") })

---------------------------------------------------------------------
Window:MakeSection({ Name = "Other" })

local Settings = Window:MakeTab({ Name = "Settings", Icon = "settings", Description = "Interface and controls" })
local About = Settings:AddSection({ Name = "About" })
local Actions = Settings:AddSection({ Name = "Actions", Side = "Right" })
About:AddParagraph("Shortcut", "Press RightShift to open and close the UI.")
Actions:AddButton({
	Name = "Test Notification",
	Callback = function()
		Library:MakeNotification({ Name = "Beanzz", Content = "This is a notification.", Time = 5 })
	end,
})
Actions:AddButton({
	Name = "Unload UI",
	Icon = "x",
	Callback = function()
		Library:Destroy()
	end,
})

Library:Init()
