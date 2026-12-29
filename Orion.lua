--[[
	Orion UI, etwas aufgeräumt.
	Original: https://github.com/jensonhirst/Orion

	Dieses Script enthält keine Kopie von Orion. Es lädt das Original in einer festen Version
	und ändert beim Start nur diese Stellen:
	  1. Slider: dünne Leiste mit Knopf, Wert steht rechts neben dem Namen, blau wie die Toggles
	  2. Rahmen etwas dezenter, Dropdown mit denselben Ecken wie alle anderen Zeilen
	  3. Keine Werbe-Benachrichtigung beim Start, keine Nutzungsstatistik an Sirius
	  4. Feste Icon-Liste, weil die Quelle des Originals offline ist
	Alle Befehle (MakeWindow, MakeTab, AddToggle, ...) sind genau wie im Original.
]]

local COMMIT = "87eed81b77452705fc523c657dd44cd025ef7f90"
local source = game:HttpGet("https://raw.githubusercontent.com/jensonhirst/Orion/" .. COMMIT .. "/source")
source = string.gsub(source, "\r\n", "\n")

local function find(text, from)
	local first, last = string.find(source, text, from or 1, true)
	if not first then
		error("Orion: Stelle nicht gefunden: " .. text, 0)
	end
	return first, last
end

-- Ersetzt genau eine Stelle
local function replace(old, new)
	local first, last = find(old)
	source = string.sub(source, 1, first - 1) .. new .. string.sub(source, last + 1)
end

-- Ersetzt alles ab "from" bis vor "to"
local function replaceBlock(from, to, new)
	local first = find(from)
	local stop = find(to, first)
	source = string.sub(source, 1, first - 1) .. new .. string.sub(source, stop)
end

---------------------------------------------------------------------
-- Icons: Die Liste, die Orion laden will, gibt es nicht mehr. Hier stehen die wichtigsten fest.
-- Alle anderen gehen als "rbxassetid://...".
---------------------------------------------------------------------
replaceBlock("task.spawn(function()\n\tlocal Success, Response", "local function GetIcon(IconName)", [[
Icons = {
	["home"] = "rbxassetid://10723407389",
	["target"] = "rbxassetid://10734977012",
	["crosshair"] = "rbxassetid://10709818534",
	["shield"] = "rbxassetid://10734951847",
	["car"] = "rbxassetid://10709789810",
	["user"] = "rbxassetid://10747373176",
	["settings"] = "rbxassetid://10734950309",
	["eye"] = "rbxassetid://10723346959",
	["swords"] = "rbxassetid://10734975692",
	["bell"] = "rbxassetid://10709775704",
	["check"] = "rbxassetid://10709790644"
}
WaitingIcons = nil

]])

---------------------------------------------------------------------
-- Slider
---------------------------------------------------------------------
replaceBlock("local SliderDrag = SetChildren(", "AddDragInput(SliderBar, function(Input)", [[
local SliderDrag = SetChildren(SetProps(MakeElement("RoundFrame", SliderConfig.Color, 1, 0), {
					Size = UDim2.new(0, 0, 1, 0)
				}), {
					SetProps(MakeElement("RoundFrame", Color3.fromRGB(240, 240, 240), 1, 0), {
						AnchorPoint = Vector2.new(0.5, 0.5),
						Position = UDim2.new(1, 0, 0.5, 0),
						Size = UDim2.new(0, 12, 0, 12),
						Name = "Knob"
					})
				})

				-- Höher als die sichtbare Leiste, damit man sie leicht trifft
				local SliderBar = SetChildren(SetProps(MakeElement("TFrame"), {
					Size = UDim2.new(1, -24, 0, 24),
					Position = UDim2.new(0, 12, 0, 27)
				}), {
					AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 1, 0), {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 0, 0.5, 0),
						Size = UDim2.new(1, 0, 0, 4)
					}), {
						SliderDrag
					}), "Divider")
				})

				local SliderFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 0, 5), {
					Size = UDim2.new(1, 0, 0, 54),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", SliderConfig.Name, 15), {
						Size = UDim2.new(1, -110, 0, 14),
						Position = UDim2.new(0, 12, 0, 11),
						Font = Enum.Font.GothamBold,
						Name = "Content"
					}), "Text"),
					AddThemeObject(SetProps(MakeElement("Label", "", 14), {
						AnchorPoint = Vector2.new(1, 0),
						Size = UDim2.new(0, 90, 0, 14),
						Position = UDim2.new(1, -12, 0, 11),
						Font = Enum.Font.GothamSemibold,
						TextXAlignment = Enum.TextXAlignment.Right,
						Name = "Value"
					}), "TextDark"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					SliderBar
				}), "Second")

				]])
replaceBlock("SliderBar.Value.Text =", "if SliderConfig.Max > SliderConfig.Min then", [[
SliderFrame.Value.Text = SliderConfig.ValueName == "" and tostring(self.Value) or tostring(self.Value) .. " " .. SliderConfig.ValueName
					]])
replace("SliderConfig.Color or Color3.fromRGB(9, 149, 98)", "SliderConfig.Color or Color3.fromRGB(9, 99, 195)")

---------------------------------------------------------------------
-- Rahmen und Ecken
---------------------------------------------------------------------
replace("Stroke = Color3.fromRGB(60, 60, 60)", "Stroke = Color3.fromRGB(46, 46, 46)")
do
	-- Das Dropdown hat im Original als einzige Zeile einen zweiten, größeren Eckenradius
	local dropdown = find("local DropdownFrame = AddThemeObject(")
	local first, last = find("MakeElement(\"Corner\")", dropdown)
	source = string.sub(source, 1, first - 1) .. "nil" .. string.sub(source, last + 1)
end

---------------------------------------------------------------------
-- Werbung und Statistik
---------------------------------------------------------------------
do
	local name = find("Name = \"UI Library Upgrade\"")
	local first, position = nil, 1
	while true do
		local hit = string.find(source, "OrionLib:MakeNotification({", position, true)
		if not hit or hit > name then
			break
		end
		first, position = hit, hit + 1
	end
	local _, last = find("})", name)
	source = string.sub(source, 1, first - 1) .. string.sub(source, last + 1)
end
replace("local Allowed = true", "local Allowed = false")

return assert(loadstring(source, "Orion"))()
