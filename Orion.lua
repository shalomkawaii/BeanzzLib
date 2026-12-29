--[[
	Orion UI, etwas aufgeräumt.
	Original: https://github.com/jensonhirst/Orion

	Dieses Script enthält keine Kopie von Orion. Es lädt das Original in einer festen Version
	und ändert beim Start nur diese Stellen:
	  1. Slider: eine Zeile wie Toggle und Keybind, der Wert rechts lässt sich auch eintippen
	  2. Look nach der alten nutts.wtf-UI: fast schwarz, eine Fläche ohne graue Leiste, Schrift Inter,
	     kleine Überschriften in Großbuchstaben, oranger Verlauf bei Titel, Tab, Toggles und Slidern
	  3. Keine Werbe-Benachrichtigung beim Start, keine Nutzungsstatistik an Sirius
	  4. Feste Icon-Liste, weil die Quelle des Originals offline ist
	  5. Neu: Suche oben rechts, weiche Animationen beim Öffnen, Schließen und Tabwechsel
	Alle Befehle (MakeWindow, MakeTab, AddToggle, ...) sind genau wie im Original. Dazu kommen:
	  Tab:AddStatCards({Columns = 2, Cards = {{Name = "Ping", Value = "0"}}})  ->  Cards:Set("Ping", "20 ms")
	  Window:Toggle()               öffnet oder schließt das Fenster
	  Window:SetMenuBind(Bind)      der Keybind ersetzt RightShift
	  OrionLib:SetAccent(A, B)      Verlauf von Farbe A nach Farbe B
	  OrionLib:ResetFlags()         alle Optionen mit Flag zurück auf Standard
	  AddBind({KeyboardOnly = true}) erlaubt keine Maustasten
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

-- Ersetzt alle Vorkommen
local function replaceAll(old, new)
	local first, last = find(old)
	while first do
		source = string.sub(source, 1, first - 1) .. new .. string.sub(source, last + 1)
		first, last = string.find(source, old, first + #new, true)
	end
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
-- Farben
---------------------------------------------------------------------
replaceBlock("Main = Color3.fromRGB(25, 25, 25)", "\n\t\t}", [[
Main = Color3.fromRGB(9, 9, 10),
			Second = Color3.fromRGB(16, 16, 19),
			Stroke = Color3.fromRGB(25, 25, 29),
			Divider = Color3.fromRGB(24, 24, 28),
			Text = Color3.fromRGB(228, 228, 232),
			TextDark = Color3.fromRGB(115, 115, 125),
			Accent = Color3.fromRGB(234, 147, 56),
			GradientA = Color3.fromRGB(212, 104, 20), -- Verlauf: dunkles Ende
			GradientB = Color3.fromRGB(255, 190, 92), -- Verlauf: helles Ende
			Track = Color3.fromRGB(36, 36, 42)]])
replace("ToggleConfig.Color or Color3.fromRGB(9, 99, 195)", "ToggleConfig.Color or OrionLib.Themes.Default.Accent")
replace("SliderConfig.Color or Color3.fromRGB(9, 149, 98)", "SliderConfig.Color or OrionLib.Themes.Default.Accent")
replace("ToggleConfig.Color or OrionLib.Themes.Default.Divider", "ToggleConfig.Color or OrionLib.Themes.Default.Track")
replace("MakeElement(\"RoundFrame\", Color3.fromRGB(25, 25, 25), 0, 10)", "MakeElement(\"RoundFrame\", Color3.fromRGB(14, 14, 16), 0, 8)")
replace("Color3.fromRGB(93, 93, 93), 1.2", "Color3.fromRGB(28, 28, 32), 1")

---------------------------------------------------------------------
-- Verlauf. Ein UIGradient färbt den Hintergrund ein, deshalb wird das Objekt darunter weiß.
---------------------------------------------------------------------
replace("local function CreateElement(", [[
-- Alles, was die Akzentfarbe zeigt, meldet sich hier an und wird bei SetAccent neu gefärbt
local AccentListeners = {}
local function OnAccent(Listener)
	table.insert(AccentListeners, Listener)
	Listener(OrionLib.Themes.Default)
end

function OrionLib:SetAccent(A, B)
	local Theme = OrionLib.Themes.Default
	Theme.GradientA, Theme.GradientB = A, B
	Theme.Accent = Color3.new((A.R + B.R) / 2, (A.G + B.G) / 2, (A.B + B.B) / 2)
	for _, Listener in ipairs(AccentListeners) do
		Listener(Theme)
	end
end

local function AccentGradient(Object, Rotation)
	local Gradient = Create("UIGradient", {
		Rotation = Rotation or 0,
		Parent = Object
	})
	OnAccent(function(Theme)
		Gradient.Color = ColorSequence.new(Theme.GradientA, Theme.GradientB)
	end)
	return Gradient
end

-- Farbfläche für Toggle und Slider. Eine selbst gewählte Farbe bleibt einfarbig.
local function AccentFill(Color, Scale, Offset, Rotation)
	local Fill = Create("Frame", {
		BackgroundColor3 = Color,
		BorderSizePixel = 0,
		Size = UDim2.new(1, 0, 1, 0),
		Name = "Fill"
	}, {
		Create("UICorner", {CornerRadius = UDim.new(Scale, Offset)})
	})
	if Color == OrionLib.Themes.Default.Accent then
		Fill.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		AccentGradient(Fill, Rotation)
	end
	return Fill
end

local function CreateElement(]])

---------------------------------------------------------------------
-- Fenster: eine Fläche, nur ein dünner Strich zwischen Tabs und Inhalt
---------------------------------------------------------------------
replaceBlock("local WindowStuff = AddThemeObject(", "TabHolder,\n\t\tSetChildren(", [[
local WindowStuff = AddThemeObject(SetChildren(SetProps(MakeElement("TFrame"), {
		Size = UDim2.new(0, 150, 1, -50),
		Position = UDim2.new(0, 0, 0, 50)
	}), {
		AddThemeObject(SetProps(MakeElement("Frame"), {
			Size = UDim2.new(0, 1, 1, -24),
			Position = UDim2.new(1, -1, 0, 12)
		}), "Divider"),
		]])
replace("AddThemeObject(SetProps(MakeElement(\"Frame\"), {\n\t\t\t\tSize = UDim2.new(1, 0, 0, 1)\n\t\t\t}), \"Stroke\"), \n\t\t\t", "")
replace("Size = UDim2.new(1, 0, 1, 0),\n\t\t\t\t}), \"Second\")", "Size = UDim2.new(1, 0, 1, 0),\n\t\t\t\t}), \"Main\")")
-- Unter dem Titel eine feine Linie im Verlauf, die an beiden Seiten ausläuft
replaceBlock("local WindowTopBarLine = AddThemeObject(", "local MainWindow = AddThemeObject(", [[
local WindowTopBarLine = SetProps(MakeElement("Frame"), {
		Size = UDim2.new(1, 0, 0, 1),
		Position = UDim2.new(0, 0, 1, -1)
	})
	AccentGradient(WindowTopBarLine).Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.3, 0.35),
		NumberSequenceKeypoint.new(1, 1)
	})

	]])
-- Hintergrund: oben ein Hauch Akzentfarbe, ab der Mitte fast schwarz
replace("if WindowConfig.ShowIcon then\n", [[
MainWindow.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	WindowName.TextColor3 = Color3.fromRGB(255, 255, 255)
	local WindowTint = Create("UIGradient", {Rotation = 90, Parent = MainWindow})
	local TitleTint = Create("UIGradient", {Parent = WindowName})
	OnAccent(function(Theme)
		local Main, A = Theme.Main, Theme.GradientA
		WindowTint.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(Main.R + (A.R - Main.R) * 0.12, Main.G + (A.G - Main.G) * 0.12, Main.B + (A.B - Main.B) * 0.12)),
			ColorSequenceKeypoint.new(0.5, Main),
			ColorSequenceKeypoint.new(1, Main)
		})
		TitleTint.Color = ColorSequence.new(Color3.fromRGB(245, 245, 250), Theme.GradientB)
	end)

	if WindowConfig.ShowIcon then
]])
-- Minimieren und Schließen ohne Kasten
replaceBlock("AddThemeObject(SetChildren(SetProps(MakeElement(\"RoundFrame\", Color3.fromRGB(255, 255, 255), 0, 7), {", "CloseBtn,\n", [[
AddThemeObject(SetChildren(SetProps(MakeElement("TFrame"), {
				Size = UDim2.new(0, 70, 0, 30),
				Position = UDim2.new(1, -76, 0, 10)
			}), {
				]])
-- Logo über den Tab-Icons, Titel über den Tab-Namen
replace("WindowName.Position = UDim2.new(0, 50, 0, -24)", "WindowName.Position = UDim2.new(0, 46, 0, -24)")
replace("Size = UDim2.new(0, 20, 0, 20),\n\t\t\tPosition = UDim2.new(0, 25, 0, 15)", "Size = UDim2.new(0, 26, 0, 26),\n\t\t\tScaleType = Enum.ScaleType.Fit,\n\t\t\tPosition = UDim2.new(0, 16, 0, 12)")
-- Der Titel ist nur so breit wie sein Text, damit der Verlauf genau darüber liegt
replace("Size = UDim2.new(1, -30, 2, 0)", "Size = UDim2.new(0, 0, 2, 0),\n\t\tAutomaticSize = Enum.AutomaticSize.X")
replace("Position = UDim2.new(0, 25, 0, -24)", "Position = UDim2.new(0, 20, 0, -24)")
replace("TextSize = 20", "TextSize = 18")

-- Icons, Avatar und Titel beginnen links auf derselben Höhe
replaceAll("UDim2.new(0, 10, 0.5, 0)", "UDim2.new(0, 20, 0.5, 0)")
replace("UDim2.new(1, -60, 0, 13)", "UDim2.new(1, -70, 0, 13)")
replace("UDim2.new(0, 50, 0, 19) or UDim2.new(0, 50, 0, 12)", "UDim2.new(0, 62, 0, 19) or UDim2.new(0, 62, 0, 12)")
replace("Size = UDim2.new(1, -35, 1, 0),\n\t\t\t\tPosition = UDim2.new(0, 35, 0, 0)", "Size = UDim2.new(1, -50, 1, 0),\n\t\t\t\tPosition = UDim2.new(0, 46, 0, 0)")

-- Acht Tabs passen ohne Scrollen
replace("Size = UDim2.new(1, 0, 0, 30),\n\t\t\tParent = TabHolder", "Size = UDim2.new(1, 0, 0, 28),\n\t\t\tParent = TabHolder")

-- Schmalere Scrollbalken, etwas mehr Luft um den Inhalt
replace("MakeElement(\"ScrollFrame\", Color3.fromRGB(255, 255, 255), 4)", "MakeElement(\"ScrollFrame\", Color3.fromRGB(255, 255, 255), 0)")
replace("MakeElement(\"ScrollFrame\", Color3.fromRGB(255, 255, 255), 5)", "MakeElement(\"ScrollFrame\", Color3.fromRGB(255, 255, 255), 2)")
replace("MakeElement(\"Padding\", 15, 10, 10, 15)", "MakeElement(\"Padding\", 16, 14, 14, 14)")

---------------------------------------------------------------------
-- Aktiver Tab: helle Schrift und Icon im Verlauf
---------------------------------------------------------------------
replace("if FirstTab then\n", "AccentGradient(TabFrame.Ico, 45).Enabled = FirstTab\n\t\tif FirstTab then\n")
replace("{ImageTransparency = 0.4}", "{ImageTransparency = 0.5}")
replace("\t\t\tTabFrame.Title.Font = Enum.Font.GothamBlack\n", "")
replace("Tab.Title.Font = Enum.Font.GothamSemibold", "Tab.Ico.UIGradient.Enabled = false")
replaceBlock("TabFrame.Title.Font = Enum.Font.GothamBlack", "local function GetElements(", [=[
TabFrame.Ico.UIGradient.Enabled = true
			Container.Position = UDim2.new(0, 150, 0, 62)
			Container.Visible = true
			TweenService:Create(Container, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {Position = UDim2.new(0, 150, 0, 50)}):Play()
		end

		AddConnection(TabFrame.MouseButton1Click, function()
			if not Container.Visible then
				Select()
			end
		end)
		table.insert(Tabs, {Button = TabFrame, Container = Container, Select = Select})

		]=])
replace("AddConnection(TabFrame.MouseButton1Click, function()\n\t\t\tsiaCurrentTab", "local function Select()\n\t\t\tsiaCurrentTab")
replace("Font = Enum.Font.GothamSemibold,\n\t\t\t\tTextTransparency = 0.4", "FontFace = FONT_SEMIBOLD,\n\t\t\t\tTextTransparency = 0.4")
replace("MakeElement(\"Label\", SectionConfig.Name, 14)", "MakeElement(\"Label\", string.upper(SectionConfig.Name), 11)")

---------------------------------------------------------------------
-- Toggle: Die Farbfläche liegt unter dem Haken und wird ein- und ausgeblendet
---------------------------------------------------------------------
replace("SetProps(MakeElement(\"Image\", \"rbxassetid://3944680095\"), {", "AccentFill(ToggleConfig.Color, 0, 4, 45),\n\t\t\t\t\tSetProps(MakeElement(\"Image\", \"rbxassetid://3944680095\"), {")
replace("SiaCallback(Sia, ToggleConfig.Callback, Toggle.Value)", "TweenService:Create(ToggleBox.Fill, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {BackgroundTransparency = Toggle.Value and 0 or 1}):Play()\n\t\t\t\t\tSiaCallback(Sia, ToggleConfig.Callback, Toggle.Value)")

replace("Toggle:Set(Toggle.Value)\n", [=[
Toggle:Set(Toggle.Value)
				if ToggleBox.Fill:FindFirstChild("UIGradient") then
					OnAccent(function(Theme)
						ToggleConfig.Color = Theme.Accent
						if Toggle.Value then
							TweenService:Create(ToggleBox, TweenInfo.new(0.3), {BackgroundColor3 = Theme.Accent}):Play()
							TweenService:Create(ToggleBox.Stroke, TweenInfo.new(0.3), {Color = Theme.Accent}):Play()
						end
					end)
				end
]=])

---------------------------------------------------------------------
-- Slider
---------------------------------------------------------------------
replaceBlock("local SliderDrag = SetChildren(", "AddDragInput(SliderBar, function(Input)", [[
local SliderDrag = AccentFill(SliderConfig.Color, 1, 0)
				SliderDrag.Size = UDim2.new(0, 0, 1, 0)

				-- So hoch wie die ganze Zeile, damit man die dünne Leiste leicht trifft
				local SliderBar = SetChildren(SetProps(MakeElement("TFrame"), {
					AnchorPoint = Vector2.new(1, 0),
					Size = UDim2.new(0, 150, 1, 0),
					Position = UDim2.new(1, -88, 0, 0)
				}), {
					AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 1, 0), {
						AnchorPoint = Vector2.new(0, 0.5),
						Position = UDim2.new(0, 0, 0.5, 0),
						Size = UDim2.new(1, 0, 0, 6)
					}), {
						SliderDrag
					}), "Track")
				})

				local SliderInput = AddThemeObject(Create("TextBox", {
					Size = UDim2.new(1, 0, 1, 0),
					BackgroundTransparency = 1,
					Font = Enum.Font.GothamSemibold,
					TextSize = 13,
					Text = "",
					TextTruncate = Enum.TextTruncate.AtEnd,
					ClearTextOnFocus = true
				}), "Text")

				local SliderFrame = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 0, 5), {
					Size = UDim2.new(1, 0, 0, 38),
					Parent = ItemParent
				}), {
					AddThemeObject(SetProps(MakeElement("Label", SliderConfig.Name, 15), {
						Size = UDim2.new(1, -262, 1, 0),
						Position = UDim2.new(0, 12, 0, 0),
						Font = Enum.Font.GothamBold,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Name = "Content"
					}), "Text"),
					AddThemeObject(MakeElement("Stroke"), "Stroke"),
					SliderBar,
					AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 0, 4), {
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.new(1, -12, 0.5, 0),
						Size = UDim2.new(0, 64, 0, 24)
					}), {
						AddThemeObject(MakeElement("Stroke"), "Stroke"),
						SliderInput
					}), "Main")
				}), "Second")

				local function ShowValue()
					SliderInput.Text = tostring(Slider.Value) .. (SliderConfig.ValueName == "" and "" or " " .. SliderConfig.ValueName)
				end

				AddConnection(SliderInput.FocusLost, function()
					local Typed = string.gsub(SliderInput.Text, ",", ".")
					local Number = tonumber(string.match(Typed, "%-?%d*%.?%d+"))
					if Number then
						SaveCfg(game.GameId)
						Slider:Set(Number)
					else
						ShowValue()
					end
				end)

				]])
replaceBlock("SliderBar.Value.Text =", "if SliderConfig.Max > SliderConfig.Min then", "ShowValue()\n\t\t\t\t\t")

---------------------------------------------------------------------
-- Dropdown: hat im Original als einzige Zeile einen zweiten, größeren Eckenradius
---------------------------------------------------------------------
do
	local dropdown = find("local DropdownFrame = AddThemeObject(")
	local first, last = find("MakeElement(\"Corner\")", dropdown)
	source = string.sub(source, 1, first - 1) .. "nil" .. string.sub(source, last + 1)
end

---------------------------------------------------------------------
-- Öffnen, Schließen und Menütaste
---------------------------------------------------------------------
replace("MainWindow.Visible = false\n\t\tUIHidden = true", "SetShown(false)")
replace("MainWindow.Visible = true", "SetShown(true)")
replace("MainWindow.Visible = true", "SetShown(true)")
replace("Enum.KeyCode.RightShift and UIHidden", "Enum.KeyCode.RightShift and UIHidden and not MenuBind")
replace("\"Tap RightShift to reopen the interface\"", "\"Press \" .. (MenuBind and MenuBind.Value or \"RightShift\") .. \" to reopen the interface\"")
replace("CheckKey(WhitelistedMouse, Input.UserInputType) and not Key", "CheckKey(WhitelistedMouse, Input.UserInputType) and not Key and not BindConfig.KeyboardOnly")
replace("AddConnection(MinimizeBtn.MouseButton1Click, function()\n", "AddConnection(MinimizeBtn.MouseButton1Click, function()\n\t\tSetSearch(false)\n")
replace("WindowName.TextBounds.X + 140", "WindowName.TextBounds.X + 180")
replace("local function ShowReopenButton()", [=[
local MenuBind
	local Shown, ShowId, RestPosition = true, 0, nil
	local WindowScale = Create("UIScale", {Parent = MainWindow})

	-- Zoomt das Fenster leicht um seine Mitte. UIScale skaliert zur linken oberen Ecke, die Position gleicht das aus.
	local function SetShown(Show)
		if Shown == Show then return end
		Shown, UIHidden = Show, not Show
		ShowId = ShowId + 1
		local Id = ShowId
		local Rest = RestPosition or MainWindow.Position
		RestPosition = Rest
		local Small = UDim2.new(Rest.X.Scale, Rest.X.Offset + MainWindow.Size.X.Offset * 0.03, Rest.Y.Scale, Rest.Y.Offset + MainWindow.Size.Y.Offset * 0.03)
		if Show and ReopenButton then
			ReopenButton.Visible = false
		end
		if Show and not MainWindow.Visible then
			WindowScale.Scale = 0.94
			MainWindow.Position = Small
			MainWindow.Visible = true
		end
		local Info = TweenInfo.new(Show and 0.3 or 0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(WindowScale, Info, {Scale = Show and 1 or 0.94}):Play()
		TweenService:Create(MainWindow, Info, {Position = Show and Rest or Small}):Play()
		task.delay(Show and 0.3 or 0.12, function()
			if Id ~= ShowId then return end
			RestPosition = nil
			if not Show then
				MainWindow.Visible = false
				MainWindow.Position = Rest
			end
		end)
	end

	-- Suche: Die Lupe klappt ein Feld auf, das alle Tabs nach Namen filtert
	local Tabs = {}
	local SearchOpen = false
	local SearchInput = AddThemeObject(Create("TextBox", {
		Size = UDim2.new(1, -40, 1, 0),
		Position = UDim2.new(0, 32, 0, 0),
		BackgroundTransparency = 1,
		FontFace = FONT_MEDIUM,
		TextSize = 13,
		Text = "",
		PlaceholderText = "Search",
		PlaceholderColor3 = OrionLib.Themes.Default.TextDark,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClearTextOnFocus = false,
		Visible = false
	}), "Text")
	local SearchButton = SetChildren(SetProps(MakeElement("Button"), {
		Size = UDim2.new(0, 30, 0, 30)
	}), {
		SetChildren(SetProps(MakeElement("TFrame"), {
			Size = UDim2.new(0, 10, 0, 10),
			Position = UDim2.new(0, 9, 0, 9)
		}), {
			MakeElement("Corner", 1, 0),
			AddThemeObject(MakeElement("Stroke", nil, 1.5), "Text")
		}),
		AddThemeObject(SetProps(MakeElement("Frame"), {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.new(0, 2, 0, 6),
			Position = UDim2.new(0, 20, 0, 20),
			Rotation = -45
		}), "Text")
	})
	local SearchBox = AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 0, 6), {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -78, 0, 10),
		Size = UDim2.new(0, 30, 0, 30),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Name = "Search",
		Parent = MainWindow.TopBar
	}), {
		AddThemeObject(SetProps(MakeElement("Stroke"), {Transparency = 1}), "Stroke"),
		SearchButton,
		SearchInput
	}), "Second")
	local NoResults = AddThemeObject(SetProps(MakeElement("Label", "No results", 14), {
		Size = UDim2.new(1, -150, 1, -50),
		Position = UDim2.new(0, 150, 0, 50),
		TextXAlignment = Enum.TextXAlignment.Center,
		Visible = false,
		Parent = MainWindow
	}), "TextDark")

	local function Matches(Row, Query)
		if Row.Name == "StatCards" then
			for _, Card in ipairs(Row:GetChildren()) do
				if Card:IsA("Frame") and Matches(Card, Query) then
					return true
				end
			end
			return false
		end
		local Head = Row:FindFirstChild("F") or Row
		for _, Name in ipairs({"Title", "Content"}) do
			local Label = Head:FindFirstChild(Name)
			if Label and string.find(string.lower(Label.Text), Query, 1, true) then
				return true
			end
		end
		return false
	end

	-- Blendet unpassende Zeilen aus und meldet, ob etwas übrig ist
	local function FilterRows(Parent, Query)
		local Any = false
		for _, Row in ipairs(Parent:GetChildren()) do
			if Row:IsA("Frame") then
				local Holder = Row:FindFirstChild("Holder")
				local Found
				if Holder then
					Found = FilterRows(Holder, Query)
				else
					Found = Matches(Row, Query)
				end
				Row.Visible = Query == "" or Found
				Any = Any or Found
			end
		end
		return Any
	end

	local function ApplySearch()
		local Query = string.lower(string.match(SearchInput.Text, "^%s*(.-)%s*$"))
		local First, CurrentFound = nil, false
		for _, Tab in ipairs(Tabs) do
			local Found = FilterRows(Tab.Container, Query)
			Tab.Button.Visible = Query == "" or Found
			if Found then
				First = First or Tab
				CurrentFound = CurrentFound or Tab.Container.Visible
			end
		end
		NoResults.Visible = Query ~= "" and First == nil
		if Query ~= "" and First and not CurrentFound then
			First.Select()
		end
	end
	AddConnection(SearchInput:GetPropertyChangedSignal("Text"), ApplySearch)

	local function SetSearch(Open)
		if SearchOpen == Open then return end
		SearchOpen = Open
		SearchInput.Visible = Open
		if not Open then
			SearchInput.Text = ""
		end
		local Info = TweenInfo.new(0.25, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
		TweenService:Create(SearchBox, Info, {Size = UDim2.new(0, Open and 170 or 30, 0, 30), BackgroundTransparency = Open and 0 or 1}):Play()
		TweenService:Create(SearchBox.UIStroke, Info, {Transparency = Open and 0 or 1}):Play()
		if Open then
			SearchInput:CaptureFocus()
		end
	end
	AddConnection(SearchButton.MouseButton1Click, function()
		if not Minimized then
			SetSearch(not SearchOpen)
		end
	end)

	local function ShowReopenButton()]=])
replace("local TabFunction = {}\n", [=[
-- Erst zeigen, wenn das Script seine Tabs angelegt hat
	if not WindowConfig.IntroEnabled then
		MainWindow.Visible = false
		Shown = false
		task.defer(SetShown, true)
	end

	local TabFunction = {}
	function TabFunction:Toggle()
		SetShown(not Shown)
		if not Shown and UserInputService.TouchEnabled then
			ShowReopenButton()
		end
	end
	function TabFunction:SetMenuBind(Bind)
		MenuBind = Bind
	end
]=])

---------------------------------------------------------------------
-- Alles auf Standard zurücksetzen
---------------------------------------------------------------------
replace("function OrionLib:Init()", [=[
local Defaults = {}
function OrionLib:ResetFlags()
	for Flag, Value in pairs(Defaults) do
		if OrionLib.Flags[Flag] then
			OrionLib.Flags[Flag]:Set(Value)
		end
	end
	SaveCfg(game.GameId)
end

function OrionLib:Init()
	for Flag, Object in pairs(OrionLib.Flags) do
		Defaults[Flag] = Object.Value
	end
]=])

---------------------------------------------------------------------
-- Statistik-Karten
---------------------------------------------------------------------
replace("function ElementFunction:AddParagraph(Text, Content)", [=[
function ElementFunction:AddStatCards(CardsConfig)
				local Columns = CardsConfig.Columns or 2
				local Height, Gap = 56, 6
				local Rows = math.ceil(#CardsConfig.Cards / Columns)
				local Holder = SetChildren(SetProps(MakeElement("TFrame"), {
					Size = UDim2.new(1, 0, 0, Rows * Height + (Rows - 1) * Gap),
					Name = "StatCards",
					Parent = ItemParent
				}), {
					Create("UIGridLayout", {
						CellSize = UDim2.new(1 / Columns, -Gap * (Columns - 1) / Columns, 0, Height),
						CellPadding = UDim2.new(0, Gap, 0, Gap),
						SortOrder = Enum.SortOrder.LayoutOrder
					})
				})

				local Values = {}
				for Index, Card in ipairs(CardsConfig.Cards) do
					local Value = AddThemeObject(SetProps(MakeElement("Label", tostring(Card.Value or "-"), 18), {
						Size = UDim2.new(1, -24, 0, 20),
						Position = UDim2.new(0, 12, 0, 27),
						FontFace = FONT_SEMIBOLD,
						TextTruncate = Enum.TextTruncate.AtEnd,
						Name = "Value"
					}), "Text")
					AddThemeObject(SetChildren(SetProps(MakeElement("RoundFrame", nil, 0, 5), {
						LayoutOrder = Index,
						Parent = Holder
					}), {
						AddThemeObject(MakeElement("Stroke"), "Stroke"),
						AddThemeObject(SetProps(MakeElement("Label", Card.Name, 12), {
							Size = UDim2.new(1, -24, 0, 14),
							Position = UDim2.new(0, 12, 0, 10),
							Name = "Title"
						}), "TextDark"),
						Value
					}), "Second")
					Values[Card.Name] = Value
				end

				local CardsFunction = {}
				function CardsFunction:Set(Name, Value)
					if Values[Name] then
						Values[Name].Text = tostring(Value)
					end
				end
				return CardsFunction
			end
			function ElementFunction:AddParagraph(Text, Content)]=])

---------------------------------------------------------------------
-- Schrift: Inter statt Gotham
---------------------------------------------------------------------
replaceAll("Font = Enum.Font.GothamBlack", "FontFace = FONT_BOLD")
replaceAll("Font = Enum.Font.GothamBold", "FontFace = FONT_SEMIBOLD")
replaceAll("Font = Enum.Font.GothamSemibold", "FontFace = FONT_MEDIUM")
replaceAll("Font = Enum.Font.Gotham", "FontFace = FONT_MEDIUM")
source = [[
local FONT_MEDIUM = Font.new("rbxassetid://12187365364", Enum.FontWeight.Medium)
local FONT_SEMIBOLD = Font.new("rbxassetid://12187365364", Enum.FontWeight.SemiBold)
local FONT_BOLD = Font.new("rbxassetid://12187365364", Enum.FontWeight.Bold)
]] .. source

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
