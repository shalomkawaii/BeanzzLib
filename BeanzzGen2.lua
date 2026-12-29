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

local Server = Home:AddSection({ Name = "Server" })
local Cards = Server:AddStatCards({
	Columns = 2,
	Cards = { { Name = "Players" }, { Name = "Team" }, { Name = "Ping" }, { Name = "Playtime" } },
})
local Place = Server:AddLabel("Game: " .. game.PlaceId)

local function getPing()
	return game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()
end
local function getPlaytime()
	local minutes = math.floor(time() / 60)
	if minutes < 60 then
		return minutes .. " min"
	end
	return math.floor(minutes / 60) .. " h " .. minutes % 60 .. " min"
end
task.spawn(function()
	while OrionLib:IsRunning() do
		local ok, ping = pcall(getPing)
		Cards:Set("Players", #Players:GetPlayers() .. " / " .. Players.MaxPlayers)
		Cards:Set("Team", LocalPlayer.Team and LocalPlayer.Team.Name or "None")
		Cards:Set("Ping", ok and math.floor(ping + 0.5) .. " ms" or "-")
		Cards:Set("Playtime", getPlaytime())
		task.wait(1)
	end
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

local Esp = Window:MakeTab({ Name = "Esp", Icon = "eye" })
Esp:AddToggle({ Name = "Enabled", Default = false, Flag = "esp_enabled", Save = true, Callback = log("Esp") })
Esp:AddToggle({ Name = "Team Check", Default = true, Flag = "esp_team", Save = true, Callback = log("Team Check") })
Esp:AddColorpicker({ Name = "Color", Default = Color3.fromRGB(139, 92, 246), Flag = "esp_color", Save = true, Callback = log("Esp Color") })
Esp:AddTextbox({ Name = "Ignore Player", Default = "", TextDisappear = false, Callback = log("Ignore Player") })

---------------------------------------------------------------------
-- Skin Changer: kopiert Kleidung, Accessoires, Hautfarbe und Gesicht eines Spielers.
-- Alles passiert nur auf deinem Bildschirm, andere sehen weiter deinen echten Skin.
---------------------------------------------------------------------
local Skin = { Keep = true }
do
	local look -- der kopierte Skin
	local state -- was am eigenen Charakter gerade geändert ist
	local connections = {}

	local function isLook(object)
		return object:IsA("Accoutrement") or object:IsA("Clothing") or object:IsA("ShirtGraphic")
			or object:IsA("BodyColors") or object:IsA("CharacterMesh")
	end
	local function isFace(object)
		return object:IsA("Decal") or object:IsA("DataModelMesh") or object:IsA("SurfaceAppearance")
	end
	local function clone(object)
		object.Archivable = true
		return object:Clone()
	end

	-- Merkt sich, an welchem Körperteil ein Accessoire hängt, und macht die Kopie rein optisch
	local function readAccessory(accessory)
		local item = { Object = clone(accessory) }
		local handle = accessory:FindFirstChild("Handle")
		local weld = handle and handle:FindFirstChildWhichIsA("JointInstance")
		if weld and weld.Part1 then
			item.Part, item.C0, item.C1 = weld.Part1.Name, weld.C0, weld.C1
		end
		for _, object in ipairs(item.Object:GetDescendants()) do
			if object:IsA("JointInstance") or object:IsA("Constraint") or object:IsA("WeldConstraint") or object:IsA("LuaSourceContainer") then
				object:Destroy()
			elseif object:IsA("BasePart") then
				object.Anchored = false
				object.CanCollide = false
				object.CanTouch = false
				object.CanQuery = false
				object.Massless = true
			end
		end
		return item
	end

	local function readLook(character)
		local result = { Items = {}, Colors = {} }
		for _, object in ipairs(character:GetChildren()) do
			if object:IsA("Accoutrement") then
				table.insert(result.Items, readAccessory(object))
			elseif isLook(object) then
				table.insert(result.Items, { Object = clone(object) })
			elseif object:IsA("BasePart") then
				result.Colors[object.Name] = object.Color
			end
		end
		local head = character:FindFirstChild("Head")
		result.Head = head and clone(head)
		return result
	end

	local function attach(accessory, item, character)
		local handle = accessory:FindFirstChild("Handle")
		if not handle then
			return
		end
		local part, c0, c1 = item.Part and character:FindFirstChild(item.Part), item.C0, item.C1
		if not part then
			-- Anderer Körpertyp (R6 oder R15): über gleichnamige Attachments suchen
			for _, own in ipairs(handle:GetChildren()) do
				if own:IsA("Attachment") then
					for _, other in ipairs(character:GetDescendants()) do
						if other:IsA("Attachment") and other.Name == own.Name and other.Parent.Parent == character then
							part, c0, c1 = other.Parent, own.CFrame, other.CFrame
						end
					end
				end
			end
		end
		if part then
			local weld = Instance.new("Weld")
			weld.Name = "AccessoryWeld"
			weld.Part0, weld.Part1 = handle, part
			weld.C0, weld.C1 = c0, c1
			weld.Parent = handle
		end
	end

	local function hide(object)
		table.insert(state.Hidden, { Object = object, Parent = object.Parent })
		object.Parent = nil
	end
	local function add(object, parent)
		state.Added[object] = true
		object.Parent = parent
	end

	local function changeHead(head, source)
		if not head or not source or head.ClassName ~= source.ClassName then
			return
		end
		if head:IsA("MeshPart") then
			state.Head, state.OldHead = head, clone(head)
			pcall(function()
				head:ApplyMesh(source)
				head.Size = source.Size
				head.TextureID = source.TextureID
			end)
		end
		for _, object in ipairs({ unpack(head:GetChildren()) }) do
			if isFace(object) then
				hide(object)
			end
		end
		for _, object in ipairs(source:GetChildren()) do
			if isFace(object) then
				add(clone(object), head)
			end
		end
	end

	local function restore()
		local old = state
		state = nil
		if not old then
			return
		end
		old.Watch:Disconnect()
		for object in pairs(old.Added) do
			object:Destroy()
		end
		if not old.Character.Parent then
			return
		end
		for part, color in pairs(old.Colors) do
			part.Color = color
		end
		if old.Head then
			pcall(function()
				old.Head:ApplyMesh(old.OldHead)
				old.Head.Size = old.OldHead.Size
				old.Head.TextureID = old.OldHead.TextureID
			end)
		end
		for _, entry in ipairs(old.Hidden) do
			pcall(function()
				entry.Object.Parent = entry.Parent
			end)
		end
	end

	local function apply(character)
		restore()
		state = { Character = character, Hidden = {}, Added = {}, Colors = {} }
		-- Das Spiel kann später neue Kleidung anlegen, zum Beispiel eine Uniform. Auch die bleibt verdeckt.
		state.Watch = character.ChildAdded:Connect(function(object)
			if state and state.Character == character and isLook(object) and not state.Added[object] then
				task.defer(function()
					if state and state.Character == character and object.Parent == character then
						hide(object)
					end
				end)
			end
		end)
		for _, object in ipairs({ unpack(character:GetChildren()) }) do
			if isLook(object) then
				hide(object)
			end
		end
		for _, item in ipairs(look.Items) do
			local object = item.Object:Clone()
			if object:IsA("Accoutrement") then
				attach(object, item, character)
			end
			add(object, character)
		end
		for name, color in pairs(look.Colors) do
			local part = character:FindFirstChild(name)
			if part and part:IsA("BasePart") then
				state.Colors[part] = part.Color
				part.Color = color
			end
		end
		changeHead(character:FindFirstChild("Head"), look.Head)
	end

	function Skin.Copy(player)
		local source, own = player.Character, LocalPlayer.Character
		if not own or not own:FindFirstChild("Head") then
			return false, "Your character is not loaded yet."
		end
		if not source or not source:FindFirstChild("Head") then
			return false, player.DisplayName .. " is too far away or not spawned."
		end
		look = readLook(source)
		apply(own)
		return true, "You now look like " .. player.DisplayName .. "."
	end

	function Skin.Restore()
		look = nil
		restore()
	end

	table.insert(connections, LocalPlayer.CharacterAdded:Connect(function(character)
		restore()
		if not Skin.Keep then
			look = nil
		end
		local wanted = look
		if not wanted or not character:WaitForChild("Head", 10) then
			return
		end
		task.wait(1) -- das Spiel zieht dem Charakter erst noch seinen echten Skin an
		if look == wanted and LocalPlayer.Character == character then
			apply(character)
		end
	end))

	function Skin.Stop()
		Skin.Restore()
		for _, connection in ipairs(connections) do
			connection:Disconnect()
		end
	end

	-- Wird das Script noch einmal gestartet, räumt das alte vorher auf
	local env = getgenv and getgenv() or _G
	if env.nuttsSkinStop then
		pcall(env.nuttsSkinStop)
	end
	env.nuttsSkinStop = Skin.Stop
end

local SkinTab = Window:MakeTab({ Name = "Skin Changer", Icon = "user" })
local Target = SkinTab:AddSection({ Name = "Player" })
local selected
local playerByLabel = {}

local function notify(text)
	OrionLib:MakeNotification({ Name = "Skin Changer", Content = text, Time = 4 })
end
local function labelOf(player)
	if player.DisplayName == player.Name then
		return player.Name
	end
	return player.DisplayName .. " (@" .. player.Name .. ")"
end

local PlayerList = Target:AddDropdown({
	Name = "Select Player",
	Options = {},
	Callback = function(label)
		selected = playerByLabel[label]
	end,
})

local function refreshPlayers(leaving)
	local labels = {}
	playerByLabel = {}
	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer and player ~= leaving then
			local label = labelOf(player)
			playerByLabel[label] = player
			table.insert(labels, label)
		end
	end
	table.sort(labels, function(a, b)
		return string.lower(a) < string.lower(b)
	end)
	PlayerList:Refresh(labels, true)
	if selected and playerByLabel[labelOf(selected)] == selected then
		PlayerList:Set(labelOf(selected))
	else
		selected = nil
		PlayerList:Set("...")
	end
end
refreshPlayers()
Players.PlayerAdded:Connect(function()
	refreshPlayers()
end)
Players.PlayerRemoving:Connect(refreshPlayers)

Target:AddTextbox({
	Name = "Find Player",
	Default = "",
	TextDisappear = true,
	Callback = function(text)
		text = string.lower(text)
		if text == "" then
			return
		end
		for label in pairs(playerByLabel) do
			if string.find(string.lower(label), text, 1, true) then
				PlayerList:Set(label)
				return
			end
		end
		notify("No player found for \"" .. text .. "\".")
	end,
})

local SkinActions = SkinTab:AddSection({ Name = "Skin" })
SkinActions:AddButton({
	Name = "Copy Skin",
	Callback = function()
		if not selected then
			notify("Select a player first.")
			return
		end
		local _, message = Skin.Copy(selected)
		notify(message)
	end,
})
SkinActions:AddButton({
	Name = "Restore My Skin",
	Callback = function()
		Skin.Restore()
		notify("Your own skin is back.")
	end,
})
SkinActions:AddToggle({
	Name = "Keep After Respawn",
	Default = true,
	Flag = "skin_keep",
	Save = true,
	Callback = function(value)
		Skin.Keep = value
	end,
})

---------------------------------------------------------------------
local Settings = Window:MakeTab({ Name = "Settings", Icon = "settings" })
local Interface = Settings:AddSection({ Name = "Interface" })
Window:SetMenuBind(Interface:AddBind({
	Name = "Menu Key",
	Default = Enum.KeyCode.RightShift,
	KeyboardOnly = true,
	Flag = "menu_key",
	Save = true,
	Callback = function()
		Window:Toggle()
	end,
}))

local accents = {
	Blue = { Color3.fromRGB(28, 88, 220), Color3.fromRGB(92, 178, 255) },
	Purple = { Color3.fromRGB(104, 56, 214), Color3.fromRGB(188, 132, 255) },
	Peanut = { Color3.fromRGB(212, 104, 20), Color3.fromRGB(255, 190, 92) },
}
Interface:AddDropdown({
	Name = "Accent Color",
	Default = "Peanut",
	Options = { "Peanut", "Blue", "Purple" },
	Flag = "menu_accent",
	Save = true,
	Callback = function(name)
		OrionLib:SetAccent(accents[name][1], accents[name][2])
	end,
})

-- Erst der zweite Klick innerhalb von drei Sekunden setzt zurück
local Config = Settings:AddSection({ Name = "Config" })
local armed = false
local Reset
Reset = Config:AddButton({
	Name = "Reset Settings",
	Callback = function()
		if armed then
			armed = false
			Reset:Set("Reset Settings")
			OrionLib:ResetFlags()
			OrionLib:MakeNotification({ Name = "nutts", Content = "All settings are back to default.", Time = 4 })
			return
		end
		armed = true
		Reset:Set("Click again to reset")
		task.delay(3, function()
			if armed then
				armed = false
				Reset:Set("Reset Settings")
			end
		end)
	end,
})

OrionLib:Init()
