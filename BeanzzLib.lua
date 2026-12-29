--[[
	BeanzzLib - Roblox UI-Library mit Orion-artiger API

	local Window = Library:MakeWindow({ Name = "Beanzz", Subtitle = "discord.gg/beanzhub" })
	Window:MakeSection({ Name = "Combat" })
	local Tab = Window:MakeTab({ Name = "Aimbot", Icon = "target" })
	Tab:AddToggle({ Name = "Enabled", Default = false, Flag = "x", Save = true, Callback = function(v) end })
	Library:Init()
]]

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local MarketplaceService = game:GetService("MarketplaceService")

local LocalPlayer = Players.LocalPlayer

local Library = {
	Flags = {},
	Connections = {},
	Windows = {},
	SaveCfg = false,
	Loaded = false, -- erst nach Init() wird gespeichert, sonst überschreiben Defaults die Config
	Folder = nil,

	Theme = {
		Window = Color3.fromRGB(22, 24, 29),
		Card = Color3.fromRGB(37, 40, 48),
		Control = Color3.fromRGB(15, 17, 21),
		Track = Color3.fromRGB(58, 62, 64), -- Toggle aus / leerer Slider
		Text = Color3.fromRGB(245, 245, 245),
		SubText = Color3.fromRGB(150, 153, 156),
		Muted = Color3.fromRGB(112, 114, 116),
		Accent = Color3.fromRGB(76, 141, 255), -- nur für aktive Toggles, Slider und den gewählten Tab
		Knob = Color3.fromRGB(255, 255, 255),
		Line = Color3.fromRGB(255, 255, 255),
	},

	-- Lucide-Icons. Statt eines Namens geht überall auch "rbxassetid://..." oder eine Zahl.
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
		["x"] = "rbxassetid://10747384394",
		["menu"] = "rbxassetid://10734887784",
		["maximize"] = "rbxassetid://10734886735",
		["minimize"] = "rbxassetid://10734895698",
		["external-link"] = "rbxassetid://10723346684",
		["chevron-down"] = "rbxassetid://10709790948",
		["chevron-right"] = "rbxassetid://10709791437",
		["check"] = "rbxassetid://10709790644",
	},
}

local Theme = Library.Theme

local WINDOW_SIZE = Vector2.new(740, 440)
local RAIL_WIDTH = 64 -- nur Icons
local RAIL_OPEN_WIDTH = 200 -- mit Namen
local HEADER_HEIGHT = 70
local GUTTER = 20 -- Rand links/rechts: Titel, Überschriften und Karten beginnen hier
local ROW_HEIGHT = 44
local INTER = "rbxassetid://12187365364"

---------------------------------------------------------------------
-- Helfer
---------------------------------------------------------------------

local function font(weight)
	return Font.new(INTER, Enum.FontWeight[weight or "Medium"])
end

-- Roblox misst TextSize als Zeilenhöhe, Browser und Figma als Schriftgröße.
-- Bei Inter liegt dazwischen der Faktor 1,21. Alle Größen hier sind Browser-Pixel.
local function textSize(pixels)
	return math.floor(pixels * 1.21 + 0.5)
end

local function create(class, props, children)
	local inst = Instance.new(class)
	if inst:IsA("GuiObject") then
		inst.BorderSizePixel = 0
	end
	local parent
	for key, value in pairs(props or {}) do
		if key == "Parent" then
			parent = value
		else
			inst[key] = value
		end
	end
	for _, child in ipairs(children or {}) do
		child.Parent = inst
	end
	inst.Parent = parent
	return inst
end

local function corner(radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius) })
end

local function stroke(transparency)
	return create("UIStroke", {
		Color = Theme.Line,
		Transparency = transparency or 0.92,
		Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function list(padding, extra)
	local props = {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, padding or 0),
	}
	for key, value in pairs(extra or {}) do
		props[key] = value
	end
	return create("UIListLayout", props)
end

local function tween(inst, props, duration)
	local info = TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
	local t = TweenService:Create(inst, info, props)
	t:Play()
	return t
end

local function resolveIcon(icon)
	if type(icon) == "number" then
		return "rbxassetid://" .. icon
	end
	if type(icon) ~= "string" or icon == "" then
		return nil
	end
	return Library.Icons[icon] or icon
end

local function iconImage(icon, size, color, props)
	local merged = {
		BackgroundTransparency = 1,
		Image = resolveIcon(icon) or "",
		ImageColor3 = color or Theme.SubText,
		Size = UDim2.fromOffset(size, size),
	}
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return create("ImageLabel", merged)
end

local function label(text, size, weight, color, props)
	local merged = {
		BackgroundTransparency = 1,
		FontFace = font(weight),
		Text = text or "",
		TextSize = textSize(size),
		TextColor3 = color or Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}
	for key, value in pairs(props or {}) do
		merged[key] = value
	end
	return create("TextLabel", merged)
end

local function connect(signal, fn)
	local connection = signal:Connect(fn)
	table.insert(Library.Connections, connection)
	return connection
end

local function fire(callback, ...)
	if callback then
		task.spawn(callback, ...)
	end
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

-- Ruft onMove(position) beim Drücken und bei jeder Bewegung auf, bis losgelassen wird.
local function bindDrag(gui, onStart, onMove, onEnd, isBlocked)
	local active = nil
	local scroller = nil

	gui.InputBegan:Connect(function(input)
		if active or not isPress(input) or (isBlocked and isBlocked()) then
			return
		end
		active = input
		scroller = gui:FindFirstAncestorWhichIsA("ScrollingFrame")
		if scroller then
			scroller.ScrollingEnabled = false
		end
		if onStart then
			onStart(input.Position)
		end
		onMove(input.Position)
	end)

	connect(UserInputService.InputChanged, function(input)
		if not active then
			return
		end
		local mouse = active.UserInputType == Enum.UserInputType.MouseButton1
			and input.UserInputType == Enum.UserInputType.MouseMovement
		if mouse or input == active then
			onMove(input.Position)
		end
	end)

	connect(UserInputService.InputEnded, function(input)
		if active and (input == active or (isPress(input) and input.UserInputType == active.UserInputType
			and active.UserInputType == Enum.UserInputType.MouseButton1)) then
			active = nil
			if scroller then
				scroller.ScrollingEnabled = true
				scroller = nil
			end
			if onEnd then
				onEnd()
			end
		end
	end)
end

-- Zeilenköpfe, die gerade ausgegraut sind (siehe DependsOn)
local disabled = {}

local function hover(button, target, on, off)
	button.MouseEnter:Connect(function()
		if not disabled[button] then
			tween(target, on, 0.15)
		end
	end)
	button.MouseLeave:Connect(function()
		tween(target, off, 0.15)
	end)
end

local function getGuiParent()
	if type(gethui) == "function" then
		return gethui()
	end
	local ok = pcall(function()
		local probe = Instance.new("Folder")
		probe.Parent = game:GetService("CoreGui")
		probe:Destroy()
	end)
	if ok then
		return game:GetService("CoreGui")
	end
	return LocalPlayer:WaitForChild("PlayerGui")
end

---------------------------------------------------------------------
-- Config speichern / laden (nur wenn writefile & Co. existieren)
---------------------------------------------------------------------

local function configPath()
	return Library.Folder .. "/" .. tostring(game.GameId) .. ".json"
end

local function canSave()
	return Library.SaveCfg and Library.Folder
		and type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"
end

local function saveConfig()
	local data = {}
	for name, flag in pairs(Library.Flags) do
		if flag.Save then
			if flag.Type == "Colorpicker" then
				local c = flag.Value
				data[name] = {
					R = math.floor(c.R * 255 + 0.5),
					G = math.floor(c.G * 255 + 0.5),
					B = math.floor(c.B * 255 + 0.5),
				}
			else
				data[name] = flag.Value
			end
		end
	end
	writefile(configPath(), HttpService:JSONEncode(data))
end

local savePending = false
local function queueSave()
	if savePending or not Library.Loaded or not canSave() then
		return
	end
	savePending = true
	task.delay(0.5, function()
		if savePending then
			savePending = false
			pcall(saveConfig)
		end
	end)
end

local function loadConfig()
	if not canSave() or not isfile(configPath()) then
		return false
	end
	local ok, data = pcall(function()
		return HttpService:JSONDecode(readfile(configPath()))
	end)
	if not ok or type(data) ~= "table" then
		return false
	end
	for name, value in pairs(data) do
		local flag = Library.Flags[name]
		if flag and flag.Save then
			if flag.Type == "Colorpicker" then
				value = Color3.fromRGB(value.R, value.G, value.B)
			end
			flag:Set(value)
		end
	end
	return true
end

local function register(element, config)
	element.Save = config.Save or false
	if config.Flag then
		Library.Flags[config.Flag] = element
	end
	return element
end

-- DependsOn = <Toggle oder Flag-Name>: Zeile ist blass und gesperrt, solange der Toggle aus ist.
-- element:Set() aus dem Script funktioniert weiterhin.
local function depend(config, head, onDisable)
	local source = config.DependsOn
	if source == nil then
		return
	end
	if type(source) == "string" then
		source = Library.Flags[source]
	end
	assert(source and source.Dependents, "DependsOn needs a toggle or the flag of a toggle")

	local faded = {}
	local function remember(inst, property)
		table.insert(faded, { Inst = inst, Property = property, Base = inst[property] })
	end
	for _, inst in ipairs(head:GetDescendants()) do
		if inst:IsA("UIStroke") then
			remember(inst, "Transparency")
		elseif inst:IsA("GuiObject") then
			remember(inst, "BackgroundTransparency")
			if inst:IsA("ImageLabel") then
				remember(inst, "ImageTransparency")
			elseif inst:IsA("TextLabel") or inst:IsA("TextBox") then
				remember(inst, "TextTransparency")
			end
		end
	end

	local function update(enabled)
		disabled[head] = (not enabled) or nil
		for _, entry in ipairs(faded) do
			local value = enabled and entry.Base or entry.Base + (1 - entry.Base) * 0.6
			tween(entry.Inst, { [entry.Property] = value })
		end
		if not enabled then
			if head:IsA("GuiButton") then
				tween(head, { BackgroundTransparency = 1 })
			end
			if onDisable then
				onDisable()
			end
		end
	end
	table.insert(source.Dependents, update)
	update(source.Value)
end

---------------------------------------------------------------------
-- Tastenbelegung (ein Handler für alle Binds)
---------------------------------------------------------------------

local binds = {}
local listening = nil

local function inputName(input)
	if input.UserInputType == Enum.UserInputType.Keyboard then
		return input.KeyCode.Name
	elseif input.UserInputType == Enum.UserInputType.MouseButton2
		or input.UserInputType == Enum.UserInputType.MouseButton3 then
		return input.UserInputType.Name
	end
	return nil
end

local function startInput()
	if Library.InputStarted then
		return
	end
	Library.InputStarted = true

	connect(UserInputService.InputBegan, function(input, processed)
		local name = inputName(input)
		if not name then
			return
		end
		if listening then
			local target = listening
			listening = nil
			if name == "Escape" then
				target:Set(target.Value)
			elseif name == "Backspace" then
				target:Set("None")
			else
				target:Set(name)
			end
			return
		end
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		for _, window in ipairs(Library.Windows) do
			if name == window.ToggleKey then
				window:Toggle()
			end
		end
		for _, bind in ipairs(binds) do
			if bind.Value == name and not disabled[bind.Head] then
				if bind.Hold then
					bind.Holding = true
					fire(bind.Callback, true)
				else
					fire(bind.Callback)
				end
			end
		end
	end)

	connect(UserInputService.InputEnded, function(input)
		local name = inputName(input)
		for _, bind in ipairs(binds) do
			if name and bind.Holding and bind.Value == name then
				bind.Holding = false
				fire(bind.Callback, false)
			end
		end
	end)
end

---------------------------------------------------------------------
-- Elemente
---------------------------------------------------------------------

-- Abgerundete Box, in der zusammengehörige Zeilen liegen.
local function makeCard(parent)
	return create("Frame", {
		Name = "Card",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.95,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = parent,
	}, {
		corner(10),
		list(0),
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 4),
			PaddingRight = UDim.new(0, 4),
			PaddingTop = UDim.new(0, 4),
			PaddingBottom = UDim.new(0, 4),
		}),
	})
end

-- Zeile mit Text links und optional aufklappbarem Bereich.
local function makeRow(container, name, clickable)
	local row = create("Frame", {
		Name = name or "Row",
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = container,
	}, { list(0) })

	local head = create(clickable and "TextButton" or "Frame", {
		Name = "Head",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		LayoutOrder = 1,
		Parent = row,
	}, { corner(6) })
	if clickable then
		head.Text = ""
		head.AutoButtonColor = false
		hover(head, head, { BackgroundTransparency = 0.97 }, { BackgroundTransparency = 1 })
	end

	local title = label(name, 15, "Medium", Theme.SubText, {
		Name = "Title",
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.new(0.5, -10, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = head,
	})

	return row, head, title
end

-- Eingeklappter Bereich unter einer Zeile.
local function makeDrawer(row)
	return create("Frame", {
		Name = "Drawer",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, 0),
		LayoutOrder = 2,
		Parent = row,
	})
end

local addElements

-- getRight ist nur auf Tab-Ebene gesetzt und liefert die rechte Spalte
addElements = function(api, parent, getRight)
	-- Zeilen landen in der aktuellen Karte, nach AddSection beginnt eine neue
	local card = nil
	local function target()
		if not card then
			card = makeCard(parent)
		end
		return card
	end

	function api:AddLabel(text)
		local item = label(text, 15, "Medium", Theme.SubText, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			Parent = target(),
		})
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 10),
			PaddingRight = UDim.new(0, 10),
			PaddingTop = UDim.new(0, 10),
			PaddingBottom = UDim.new(0, 10),
			Parent = item,
		})
		local element = {}
		function element:Set(value)
			item.Text = tostring(value)
		end
		return element
	end

	function api:AddParagraph(title, content)
		local holder = create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = target(),
		}, {
			list(4),
			create("UIPadding", {
				PaddingLeft = UDim.new(0, 10),
				PaddingRight = UDim.new(0, 10),
				PaddingTop = UDim.new(0, 12),
				PaddingBottom = UDim.new(0, 12),
			}),
		})
		label(title, 16, "SemiBold", Theme.Text, {
			Size = UDim2.new(1, 0, 0, 20),
			LayoutOrder = 1,
			Parent = holder,
		})
		local body = label(content, 15, "Medium", Theme.SubText, {
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			TextWrapped = true,
			LayoutOrder = 2,
			Parent = holder,
		})
		local element = {}
		function element:Set(value)
			body.Text = tostring(value)
		end
		return element
	end

	-- Name links, Wert rechts (wie "Place ID" auf der Home-Seite)
	function api:AddInfo(config)
		config = config or {}
		local _, head, title = makeRow(target(), config.Name or "Info", false)
		title.Size = UDim2.new(0.35, -10, 1, 0)
		local value = label(tostring(config.Value or ""), 15, "Medium", Theme.Text, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			Size = UDim2.new(0.65, -10, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = head,
		})
		local element = {}
		function element:Set(newValue)
			value.Text = tostring(newValue)
		end
		return element
	end

	function api:AddButton(config)
		config = config or {}
		local _, head, title = makeRow(target(), config.Name or "Button", true)
		title.TextColor3 = Theme.Text
		iconImage(config.Icon or "chevron-right", 16, Theme.SubText, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Parent = head,
		})
		head.Activated:Connect(function()
			if disabled[head] then
				return
			end
			head.BackgroundTransparency = 0.9
			tween(head, { BackgroundTransparency = 0.97 }, 0.3)
			fire(config.Callback)
		end)
		depend(config, head)
		local element = {}
		function element:Set(text)
			title.Text = tostring(text)
		end
		return element
	end

	function api:AddToggle(config)
		config = config or {}
		local _, head, title = makeRow(target(), config.Name or "Toggle", true)

		local track = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(36, 20),
			BackgroundColor3 = Theme.Track,
			Parent = head,
		}, { corner(10) })
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 3, 0.5, 0),
			Size = UDim2.fromOffset(14, 14),
			BackgroundColor3 = Theme.SubText,
			Parent = track,
		}, { corner(7) })

		local element = { Type = "Toggle", Value = false, Dependents = {} }
		function element:Set(value)
			value = value and true or false
			self.Value = value
			tween(track, { BackgroundColor3 = value and (config.Color or Theme.Accent) or Theme.Track })
			tween(knob, {
				Position = value and UDim2.new(1, -17, 0.5, 0) or UDim2.new(0, 3, 0.5, 0),
				BackgroundColor3 = value and Theme.Knob or Theme.SubText,
			})
			tween(title, { TextColor3 = value and Theme.Text or Theme.SubText })
			for _, update in ipairs(self.Dependents) do
				update(value)
			end
			fire(config.Callback, value)
			queueSave()
		end
		head.Activated:Connect(function()
			if disabled[head] then
				return
			end
			element:Set(not element.Value)
		end)
		element:Set(config.Default)
		depend(config, head)
		return register(element, config)
	end

	function api:AddSlider(config)
		config = config or {}
		local min = config.Min or 0
		local max = config.Max or 100
		local increment = config.Increment or 1
		local suffix = config.ValueName and (" " .. config.ValueName) or ""
		local _, head, title = makeRow(target(), config.Name or "Slider", false)
		head.Size = UDim2.new(1, 0, 0, ROW_HEIGHT * 1.5) -- zwei Slider = drei Zeilen
		title.Position = UDim2.fromOffset(10, 12)
		title.Size = UDim2.new(1, -100, 0, 20)

		local valueLabel = label("", 15, "Medium", Theme.Text, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 12),
			Size = UDim2.new(0, 80, 0, 20),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = head,
		})
		-- Unsichtbare, höhere Fläche, damit der Balken leicht zu treffen ist
		local hit = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(10, 34),
			Size = UDim2.new(1, -20, 0, 24),
			Parent = head,
		})
		local bar = create("Frame", {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.new(1, 0, 0, 4),
			BackgroundColor3 = Theme.Track,
			Parent = hit,
		}, { corner(2) })
		local fill = create("Frame", {
			Size = UDim2.fromScale(0, 1),
			BackgroundColor3 = config.Color or Theme.Accent,
			Parent = bar,
		}, { corner(2) })
		local knob = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = bar,
		}, { corner(6) })

		local element = { Type = "Slider", Value = nil }
		function element:Set(value)
			value = tonumber(value) or min
			value = min + math.floor((value - min) / increment + 0.5) * increment
			value = math.clamp(value, min, max)
			value = tonumber(string.format("%.4f", value))
			if value == self.Value then
				return
			end
			self.Value = value
			local alpha = max > min and (value - min) / (max - min) or 0
			tween(fill, { Size = UDim2.fromScale(alpha, 1) }, 0.12)
			tween(knob, { Position = UDim2.fromScale(alpha, 0.5) }, 0.12)
			valueLabel.Text = string.format("%g", value) .. suffix
			fire(config.Callback, value)
			queueSave()
		end
		bindDrag(hit, nil, function(position)
			local alpha = math.clamp((position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
			element:Set(min + (max - min) * alpha)
		end, nil, function()
			return disabled[head]
		end)
		element:Set(config.Default or min)
		depend(config, head)
		return register(element, config)
	end

	function api:AddDropdown(config)
		config = config or {}
		local options = {}
		local buttons = {}
		local open = false
		local row, head = makeRow(target(), config.Name or "Dropdown", true)
		local drawer = makeDrawer(row)

		local selected = label("...", 15, "Medium", Theme.Text, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -34, 0, 0),
			Size = UDim2.new(0.5, -40, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = head,
		})
		local arrow = iconImage("chevron-down", 16, Theme.SubText, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Parent = head,
		})
		local box = create("ScrollingFrame", {
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -20, 1, -10),
			BackgroundColor3 = Theme.Control,
			BackgroundTransparency = 0.35,
			ScrollBarThickness = 2,
			ScrollBarImageColor3 = Theme.Muted,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			Parent = drawer,
		}, { corner(8), list(0) })

		local element = { Type = "Dropdown", Value = nil }

		local function resize()
			local height = open and (math.clamp(#options, 1, 5) * 34 + 10) or 0
			tween(drawer, { Size = UDim2.new(1, 0, 0, height) }, 0.25)
			tween(arrow, { Rotation = open and 180 or 0 }, 0.25)
		end

		local function paint()
			for option, button in pairs(buttons) do
				local isSelected = option == element.Value
				button.TextColor3 = isSelected and Theme.Text or Theme.SubText
				button.Check.Visible = isSelected
			end
		end

		function element:Set(value)
			if value ~= nil and not table.find(options, value) then
				return
			end
			self.Value = value
			selected.Text = value ~= nil and tostring(value) or "..."
			paint()
			if value ~= nil then
				fire(config.Callback, value)
				queueSave()
			end
		end

		-- Wie bei Orion: Refresh(neueOptionen, alteLöschen)
		function element:Refresh(newOptions, clear)
			if clear then
				for _, button in pairs(buttons) do
					button:Destroy()
				end
				buttons = {}
				options = {}
			end
			for _, option in ipairs(newOptions or {}) do
				if not buttons[option] then
					table.insert(options, option)
					local button = create("TextButton", {
						Text = tostring(option),
						AutoButtonColor = false,
						FontFace = font("Medium"),
						TextSize = textSize(14),
						TextColor3 = Theme.SubText,
						TextXAlignment = Enum.TextXAlignment.Left,
						BackgroundColor3 = Theme.Line,
						BackgroundTransparency = 1,
						Size = UDim2.new(1, 0, 0, 34),
						LayoutOrder = #options,
						Parent = box,
					}, { create("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
					iconImage("check", 14, Theme.Text, {
						Name = "Check",
						Visible = false,
						AnchorPoint = Vector2.new(1, 0.5),
						Position = UDim2.fromScale(1, 0.5),
						Parent = button,
					})
					hover(button, button, { BackgroundTransparency = 0.95 }, { BackgroundTransparency = 1 })
					button.Activated:Connect(function()
						open = false
						element:Set(option)
						resize()
					end)
					buttons[option] = button
				end
			end
			if self.Value ~= nil and not table.find(options, self.Value) then
				self:Set(nil)
			end
			paint()
			resize()
		end

		head.Activated:Connect(function()
			if disabled[head] then
				return
			end
			open = not open
			resize()
		end)
		element:Refresh(config.Options or {}, false)
		element:Set(config.Default)
		depend(config, head, function()
			open = false
			resize()
		end)
		return register(element, config)
	end

	function api:AddBind(config)
		config = config or {}
		local _, head = makeRow(target(), config.Name or "Bind", true)
		local key = label("", 13, "Medium", Theme.Text, {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(0, 26),
			AutomaticSize = Enum.AutomaticSize.X,
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.Control,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = head,
		})
		create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = key })
		corner(6).Parent = key

		local element = {
			Type = "Bind",
			Value = "None",
			Hold = config.Hold or false,
			Holding = false,
			Callback = config.Callback,
			Head = head,
		}
		function element:Set(value)
			if value == nil then
				value = "None"
			end
			if type(value) ~= "string" then
				value = value.Name -- Enum.KeyCode / Enum.UserInputType
			end
			if self.Holding then
				self.Holding = false
				fire(self.Callback, false)
			end
			self.Value = value
			key.Text = value
			queueSave()
		end
		head.Activated:Connect(function()
			if disabled[head] then
				return
			end
			if listening then
				listening:Set(listening.Value)
			end
			listening = element
			key.Text = "..."
		end)
		table.insert(binds, element)
		element:Set(config.Default)
		depend(config, head, function()
			if listening == element then
				listening = nil
				key.Text = element.Value
			end
			if element.Holding then
				element.Holding = false
				fire(element.Callback, false)
			end
		end)
		return register(element, config)
	end

	function api:AddTextbox(config)
		config = config or {}
		local _, head = makeRow(target(), config.Name or "Textbox", false)
		local box = create("TextBox", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.new(0.45, 0, 0, 30),
			BackgroundColor3 = Theme.Control,
			FontFace = font("Medium"),
			TextSize = textSize(14),
			TextColor3 = Theme.Text,
			PlaceholderText = config.Placeholder or "...",
			PlaceholderColor3 = Theme.Muted,
			Text = config.Default or "",
			TextXAlignment = Enum.TextXAlignment.Left,
			ClipsDescendants = true,
			ClearTextOnFocus = false,
			Parent = head,
		}, {
			corner(6),
			create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
		})
		local outline = stroke(1) -- Rahmen nur bei Fokus
		outline.Parent = box

		local element = { Type = "Textbox", Value = config.Default or "" }
		function element:Set(value)
			value = tostring(value or "")
			self.Value = value
			box.Text = value
			fire(config.Callback, value)
			queueSave()
		end
		box.Focused:Connect(function()
			if disabled[head] then
				box:ReleaseFocus()
				return
			end
			tween(outline, { Transparency = 0.6 })
		end)
		box.FocusLost:Connect(function()
			if disabled[head] then
				return
			end
			tween(outline, { Transparency = 1 })
			element:Set(box.Text)
			if config.TextDisappear then
				box.Text = ""
			end
		end)
		depend(config, head)
		return register(element, config)
	end

	function api:AddColorpicker(config)
		config = config or {}
		local open = false
		local h, s, v = 0, 0, 1
		local row, head = makeRow(target(), config.Name or "Colorpicker", true)
		local drawer = makeDrawer(row)

		local swatch = create("Frame", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = UDim2.new(1, -10, 0.5, 0),
			Size = UDim2.fromOffset(36, 20),
			Parent = head,
		}, { corner(6) })
		local hex = label("", 14, "Medium", Theme.Text, {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -56, 0, 0),
			Size = UDim2.new(0, 90, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = head,
		})

		-- Sättigung (x) / Helligkeit (y)
		local field = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			Position = UDim2.fromOffset(10, 0),
			Size = UDim2.new(1, -52, 0, 120),
			Parent = drawer,
		}, {
			corner(8),
			create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, {
				corner(8),
				create("UIGradient", { Transparency = NumberSequence.new(0, 1) }),
			}),
			create("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), ZIndex = 2 }, {
				corner(8),
				create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }),
			}),
		})
		local cursor = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			ZIndex = 3,
			Parent = field,
		}, { corner(6), create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2 }) })

		local rainbow = {}
		for i = 0, 6 do
			table.insert(rainbow, ColorSequenceKeypoint.new(i / 6, Color3.fromHSV((i % 6) / 6, 1, 1)))
		end
		local hue = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -10, 0, 0),
			Size = UDim2.fromOffset(22, 120),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = drawer,
		}, { corner(8), create("UIGradient", { Rotation = 90, Color = ColorSequence.new(rainbow) }) })
		local hueCursor = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.new(1, 4, 0, 4),
			BackgroundColor3 = Color3.new(1, 1, 1),
			Parent = hue,
		}, { corner(2) })

		local element = { Type = "Colorpicker", Value = nil }
		local function apply()
			local color = Color3.fromHSV(h, s, v)
			element.Value = color
			swatch.BackgroundColor3 = color
			hex.Text = "#" .. string.upper(color:ToHex())
			field.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
			cursor.Position = UDim2.fromScale(s, 1 - v)
			hueCursor.Position = UDim2.fromScale(0.5, h)
			fire(config.Callback, color)
			queueSave()
		end
		function element:Set(color)
			h, s, v = color:ToHSV()
			apply()
		end
		bindDrag(field, nil, function(position)
			s = math.clamp((position.X - field.AbsolutePosition.X) / field.AbsoluteSize.X, 0, 1)
			v = 1 - math.clamp((position.Y - field.AbsolutePosition.Y) / field.AbsoluteSize.Y, 0, 1)
			apply()
		end)
		bindDrag(hue, nil, function(position)
			h = math.clamp((position.Y - hue.AbsolutePosition.Y) / hue.AbsoluteSize.Y, 0, 1)
			apply()
		end)
		head.Activated:Connect(function()
			if disabled[head] then
				return
			end
			open = not open
			tween(drawer, { Size = UDim2.new(1, 0, 0, open and 132 or 0) }, 0.25)
		end)
		element:Set(config.Default or Color3.new(1, 1, 1))
		depend(config, head, function()
			open = false
			tween(drawer, { Size = UDim2.new(1, 0, 0, 0) }, 0.25)
		end)
		return register(element, config)
	end

	function api:AddSection(config)
		config = config or {}
		card = nil
		local column = parent
		if config.Side == "Right" and getRight then
			column = getRight()
		end
		local holder = create("Frame", {
			Name = "Section",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = column,
		}, { list(8) })
		label(config.Name or "Section", 13, "Medium", Theme.Muted, {
			Size = UDim2.new(1, 0, 0, 18),
			LayoutOrder = 0,
			Parent = holder,
		})
		local content = create("Frame", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Parent = holder,
		}, { list(0) })
		local section = {}
		addElements(section, content)
		return section
	end
end

---------------------------------------------------------------------
-- Benachrichtigungen
---------------------------------------------------------------------

local function getScreenGui()
	if Library.Gui then
		return Library.Gui
	end
	local parent = getGuiParent()
	local old = parent:FindFirstChild("BeanzzLib")
	if old then
		old:Destroy()
	end
	Library.Gui = create("ScreenGui", {
		Name = "BeanzzLib",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 100,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = parent,
	})
	Library.NotifyHolder = create("Frame", {
		Name = "Notifications",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -20, 1, -20),
		Size = UDim2.new(0, 290, 1, -40),
		ZIndex = 10,
		Parent = Library.Gui,
	}, { list(8, { VerticalAlignment = Enum.VerticalAlignment.Bottom }) })
	return Library.Gui
end

function Library:MakeNotification(config)
	config = config or {}
	getScreenGui()
	local wrapper = create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = Library.NotifyHolder,
	})
	local card = create("Frame", {
		BackgroundColor3 = Theme.Window,
		Position = UDim2.fromOffset(330, 0),
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		Parent = wrapper,
	}, {
		corner(10),
		stroke(0.88),
		create("UIPadding", {
			PaddingLeft = UDim.new(0, 14),
			PaddingRight = UDim.new(0, 14),
			PaddingTop = UDim.new(0, 12),
			PaddingBottom = UDim.new(0, 12),
		}),
	})
	iconImage(config.Image or config.Icon or "bell", 18, Theme.Text, { Parent = card })
	label(config.Name or "Info", 15, "SemiBold", Theme.Text, {
		Position = UDim2.fromOffset(28, 0),
		Size = UDim2.new(1, -28, 0, 18),
		Parent = card,
	})
	label(config.Content or "", 14, "Medium", Theme.SubText, {
		Position = UDim2.fromOffset(28, 22),
		Size = UDim2.new(1, -28, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		Parent = card,
	})
	tween(card, { Position = UDim2.fromOffset(0, 0) }, 0.4)
	task.delay(config.Time or 5, function()
		tween(card, { Position = UDim2.fromOffset(330, 0) }, 0.4)
		task.wait(0.4)
		wrapper:Destroy()
	end)
end

---------------------------------------------------------------------
-- Fenster
---------------------------------------------------------------------

function Library:MakeWindow(config)
	config = config or {}
	local name = config.Name or "Beanzz"
	local subtitle = config.Subtitle or ""
	local gui = getScreenGui()
	startInput()

	if config.SaveConfig then
		Library.SaveCfg = true
		Library.Folder = config.ConfigFolder or name
		if type(makefolder) == "function" and type(isfolder) == "function" and not isfolder(Library.Folder) then
			makefolder(Library.Folder)
		end
	end

	local toggleKey = config.ToggleKey or "RightShift"
	if type(toggleKey) ~= "string" then
		toggleKey = toggleKey.Name
	end

	local Window = {
		Tabs = {},
		Current = nil,
		Visible = true,
		Maximized = false,
		SidebarOpen = true,
		ToggleKey = toggleKey,
	}

	-- Grundgerüst ---------------------------------------------------
	local scale = create("UIScale", { Scale = 1 })
	local root = create("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(WINDOW_SIZE.X, WINDOW_SIZE.Y),
		BackgroundTransparency = 1,
		Active = true,
		Parent = gui,
	}, { scale })

	create("ImageLabel", {
		Name = "Shadow",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 4),
		Size = UDim2.new(1, 47, 1, 47), -- größer zeigt den dunklen Kern des Bildes als Kasten
		Image = "rbxassetid://6014261993",
		ImageColor3 = Color3.new(0, 0, 0),
		ImageTransparency = 0.6,
		ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(49, 49, 450, 450),
		ZIndex = 0,
		Parent = root,
	})
	-- Eigene Fläche statt root selbst: Kinder liegen in Roblox immer über ihrem
	-- Elternteil, der Schatten würde den Fensterhintergrund sonst abdunkeln.
	create("Frame", {
		Name = "Surface",
		BackgroundColor3 = Theme.Window,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 1,
		Parent = root,
	}, { corner(14), stroke(0.91) })

	local dragZone = create("Frame", {
		Name = "DragZone",
		ZIndex = 2,
		BackgroundTransparency = 1,
		Active = true,
		Size = UDim2.new(1, 0, 0, 44),
		Parent = root,
	})
	local pill = create("Frame", {
		Name = "Pill",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		Size = UDim2.fromOffset(32, 4),
		BackgroundColor3 = Color3.fromRGB(80, 84, 94),
		Parent = dragZone,
	}, { corner(2) })

	-- Namen der Tabs, solange nur Icons sichtbar sind
	local tip = create("TextLabel", {
		Name = "Tooltip",
		AnchorPoint = Vector2.new(0, 0.5),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 28),
		BackgroundColor3 = Color3.fromRGB(48, 52, 62),
		FontFace = font("Medium"),
		TextSize = textSize(13),
		TextColor3 = Theme.Text,
		Text = "",
		Visible = false,
		ZIndex = 20,
		Parent = root,
	}, {
		corner(6),
		create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
	})
	local tipOwner = nil
	local function hideTip()
		tipOwner = nil
		tip.Visible = false
	end
	local function attachTip(button, text)
		button.MouseEnter:Connect(function()
			if Window.SidebarOpen or text == "" then
				return
			end
			local middle = button.AbsolutePosition.Y + button.AbsoluteSize.Y / 2 - root.AbsolutePosition.Y
			tipOwner = button
			tip.Text = text
			tip.Position = UDim2.fromOffset(RAIL_WIDTH - 2, middle / scale.Scale)
			tip.Visible = true
		end)
		button.MouseLeave:Connect(function()
			if tipOwner == button then
				hideTip()
			end
		end)
	end

	-- Icon-Leiste --------------------------------------------------
	-- ClipsDescendants schneidet die Namen ab, bis die Leiste aufgeklappt ist
	local sidebar = create("Frame", {
		Name = "Sidebar",
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		Size = UDim2.new(0, RAIL_OPEN_WIDTH, 1, 0),
		ZIndex = 2,
		Parent = root,
	})

	-- Alle Texte der Leiste, werden im eingeklappten Zustand ausgeblendet
	local railTexts = {}
	local function railText(item)
		table.insert(railTexts, item)
		item.Visible = Window.SidebarOpen
		return item
	end

	local brand = create("TextButton", {
		Name = "Brand",
		Text = "",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 10),
		Size = UDim2.new(1, -24, 0, 40),
		Parent = sidebar,
	})
	if resolveIcon(config.Icon) then
		iconImage(config.Icon, 32, Color3.new(1, 1, 1), {
			Position = UDim2.fromOffset(4, 4),
			Parent = brand,
		})
	else
		-- Kein Logo angegeben: Anfangsbuchstabe
		corner(9).Parent = label(string.upper(string.sub(name, 1, 1)), 17, "SemiBold", Theme.Text, {
			Position = UDim2.fromOffset(4, 4),
			Size = UDim2.fromOffset(32, 32),
			BackgroundTransparency = 0,
			BackgroundColor3 = Theme.Card,
			TextXAlignment = Enum.TextXAlignment.Center,
			Parent = brand,
		})
	end
	railText(label(name, 14, "SemiBold", Theme.Text, {
		Position = UDim2.fromOffset(46, 3),
		Size = UDim2.fromOffset(130, 17),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = brand,
	}))
	railText(label(subtitle, 11, "Medium", Theme.SubText, {
		Position = UDim2.fromOffset(46, 20),
		Size = UDim2.fromOffset(138, 15),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = brand,
	}))
	attachTip(brand, subtitle)
	brand.Activated:Connect(function()
		if type(setclipboard) == "function" and subtitle ~= "" then
			setclipboard(subtitle)
			Library:MakeNotification({ Name = name, Content = "Link copied: " .. subtitle, Icon = "check", Time = 3 })
		end
	end)

	local tabScroll = create("ScrollingFrame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, 58),
		Size = UDim2.new(1, 0, 1, -114),
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 0,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Parent = sidebar,
	})
	-- Gleitet beim Wechseln zum gewählten Tab
	local indicator = create("Frame", {
		Name = "Indicator",
		BackgroundColor3 = Theme.Accent,
		Size = UDim2.fromOffset(3, 16),
		Visible = false,
		ZIndex = 2,
		Parent = tabScroll,
	}, { corner(2) })
	create("Frame", {
		Name = "TabFade",
		BackgroundColor3 = Theme.Window,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -56),
		Size = UDim2.new(1, 0, 0, 10),
		ZIndex = 2,
		Parent = sidebar,
	}, { create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }) })

	local account = create("Frame", {
		Name = "Account",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, -12),
		Size = UDim2.new(1, 0, 0, 36),
		Parent = sidebar,
	})
	local smallAvatar = create("ImageLabel", {
		BackgroundColor3 = Theme.Card,
		Position = UDim2.fromOffset(16, 2),
		Size = UDim2.fromOffset(32, 32),
		Parent = account,
	}, { corner(16) })
	railText(label(LocalPlayer.DisplayName, 14, "SemiBold", Theme.Text, {
		Position = UDim2.fromOffset(58, 1),
		Size = UDim2.fromOffset(130, 17),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = account,
	}))
	railText(label("@" .. LocalPlayer.Name, 11, "Medium", Theme.SubText, {
		Position = UDim2.fromOffset(58, 18),
		Size = UDim2.fromOffset(130, 15),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = account,
	}))

	-- Inhalt: gleiche Fläche wie das Fenster --------------------------
	local panel = create("Frame", {
		Name = "Panel",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(RAIL_OPEN_WIDTH, 0),
		Size = UDim2.new(1, -RAIL_OPEN_WIDTH, 1, 0),
		ClipsDescendants = true,
		ZIndex = 2,
		Parent = root,
	})
	-- Feine Trennung zwischen Leiste und Inhalt
	create("Frame", {
		Name = "Divider",
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 0.94,
		Size = UDim2.new(0, 1, 1, 0),
		Parent = panel,
	})
	local headerTitle = label("", 19, "SemiBold", Theme.Text, {
		Position = UDim2.fromOffset(GUTTER, 12),
		Size = UDim2.new(1, -150, 0, 24),
		Parent = panel,
	})
	local headerSub = label("", 14, "Medium", Theme.SubText, {
		Position = UDim2.fromOffset(GUTTER, 35),
		Size = UDim2.new(1, -150, 0, 18),
		TextTruncate = Enum.TextTruncate.AtEnd,
		Parent = panel,
	})
	-- Erscheint erst, wenn Inhalt unter die Kopfzeile scrollt
	local headerLine = create("Frame", {
		BackgroundColor3 = Theme.Line,
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(GUTTER, HEADER_HEIGHT - 1),
		Size = UDim2.new(1, -GUTTER * 2, 0, 1),
		Parent = panel,
	})
	create("Frame", {
		Name = "PageFade",
		BackgroundColor3 = Theme.Window,
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 1, 1, 0),
		Size = UDim2.new(1, -9, 0, 26),
		ZIndex = 5,
		Parent = panel,
	}, { create("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }) })

	-- Fensterknöpfe oben rechts ---------------------------------------
	local function chromeButton(icon, index)
		local button = create("TextButton", {
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Card,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -14 - (index - 1) * 31, 0, 14),
			Size = UDim2.fromOffset(27, 27),
			ZIndex = 6,
			Parent = root,
		}, { corner(7) })
		local image = iconImage(icon, 14, Theme.SubText, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Parent = button,
		})
		hover(button, button, { BackgroundTransparency = 0 }, { BackgroundTransparency = 1 })
		hover(button, image, { ImageColor3 = Theme.Text }, { ImageColor3 = Theme.SubText })
		return button, image
	end
	local closeButton = chromeButton("x", 1)
	local maxButton, maxIcon = chromeButton("maximize", 2)
	local menuButton = chromeButton("menu", 3)

	-- Auf Touch-Geräten gibt es keine Taste zum Wiederöffnen
	local reopen = create("TextButton", {
		Name = "Reopen",
		Text = name,
		AutoButtonColor = false,
		FontFace = font("SemiBold"),
		TextSize = textSize(14),
		TextColor3 = Theme.Text,
		BackgroundColor3 = Theme.Window,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 10),
		Size = UDim2.fromOffset(110, 34),
		Visible = false,
		Parent = gui,
	}, { corner(17), stroke(0.86) })

	-- Größe / Verhalten ---------------------------------------------
	local function viewport()
		local camera = workspace.CurrentCamera
		return camera and camera.ViewportSize or Vector2.new(1280, 720)
	end
	local function fitScale()
		local view = viewport()
		return math.clamp(math.min((view.X - 24) / WINDOW_SIZE.X, (view.Y - 24) / WINDOW_SIZE.Y), 0.35, 1)
	end
	local function applySize(instant)
		local factor = fitScale()
		scale.Scale = factor
		local size = UDim2.fromOffset(WINDOW_SIZE.X, WINDOW_SIZE.Y)
		if Window.Maximized then
			local view = viewport()
			size = UDim2.fromOffset(
				math.max(WINDOW_SIZE.X, (view.X - 80) / factor),
				math.max(WINDOW_SIZE.Y, (view.Y - 80) / factor))
		end
		if instant then
			root.Size = size
		else
			tween(root, { Size = size }, 0.35)
		end
	end
	applySize(true)

	local camera = workspace.CurrentCamera
	if camera then
		connect(camera:GetPropertyChangedSignal("ViewportSize"), function()
			applySize(true)
		end)
	end

	local dragFrom, startPosition
	bindDrag(dragZone, function(position)
		dragFrom = position
		startPosition = root.Position
		tween(pill, { BackgroundColor3 = Color3.fromRGB(150, 156, 170), Size = UDim2.fromOffset(40, 4) })
	end, function(position)
		local delta = position - dragFrom
		root.Position = UDim2.new(
			startPosition.X.Scale, startPosition.X.Offset + delta.X,
			startPosition.Y.Scale, startPosition.Y.Offset + delta.Y)
	end, function()
		tween(pill, { BackgroundColor3 = Color3.fromRGB(80, 84, 94), Size = UDim2.fromOffset(32, 4) })
	end)

	function Window:SetVisible(visible)
		self.Visible = visible
		root.Visible = visible
		reopen.Visible = not visible and UserInputService.TouchEnabled
		if visible then
			local factor = fitScale()
			scale.Scale = factor * 0.95
			tween(scale, { Scale = factor }, 0.25)
		end
	end

	function Window:Toggle()
		self:SetVisible(not self.Visible)
	end

	function Window:SetMaximized(value)
		self.Maximized = value
		maxIcon.Image = Library.Icons[value and "minimize" or "maximize"]
		tween(root, { Position = UDim2.fromScale(0.5, 0.5) }, 0.35)
		applySize(false)
	end

	-- Einträge der Leiste in Reihenfolge. Die Positionen werden selbst berechnet,
	-- damit der Strich sein Ziel schon kennt, bevor Roblox das Layout anwendet.
	local railItems = {}

	local function layoutRail(duration)
		local y = 0
		for _, item in ipairs(railItems) do
			if item.Kind == "Tab" then
				item.Y = y
				item.Object.Position = UDim2.fromOffset(12, y)
				y = y + 34
			else
				local height = Window.SidebarOpen and 26 or 13
				item.Object.Position = UDim2.fromOffset(12, y)
				item.Object.Size = UDim2.new(1, -24, 0, height)
				item.Heading.Visible = Window.SidebarOpen
				item.Line.Visible = not Window.SidebarOpen
				y = y + height
			end
			if Window.Current and item.Object == Window.Current.Button then
				local goal = UDim2.fromOffset(12, item.Y + 8)
				if indicator.Visible and duration then
					tween(indicator, { Position = goal }, duration)
				else
					indicator.Position = goal
				end
				indicator.Visible = true
			end
		end
		tabScroll.CanvasSize = UDim2.fromOffset(0, y)
	end

	-- true = Leiste mit Namen, false = nur Icons
	function Window:SetSidebar(value)
		self.SidebarOpen = value
		for _, item in ipairs(railTexts) do
			item.Visible = value
		end
		hideTip()
		local width = value and RAIL_OPEN_WIDTH or RAIL_WIDTH
		tween(sidebar, { Size = UDim2.new(0, width, 1, 0) }, 0.3)
		tween(panel, {
			Position = UDim2.fromOffset(width, 0),
			Size = UDim2.new(1, -width, 1, 0),
		}, 0.3)
		layoutRail(0.3)
	end

	closeButton.Activated:Connect(function()
		Window:SetVisible(false)
		if not UserInputService.TouchEnabled then
			Library:MakeNotification({
				Name = name .. " hidden",
				Content = "Press " .. Window.ToggleKey .. " to open the UI again.",
				Time = 5,
			})
		end
		fire(config.CloseCallback)
	end)
	maxButton.Activated:Connect(function()
		Window:SetMaximized(not Window.Maximized)
	end)
	menuButton.Activated:Connect(function()
		Window:SetSidebar(not Window.SidebarOpen)
	end)
	reopen.Activated:Connect(function()
		Window:SetVisible(true)
	end)

	-- Tabs ----------------------------------------------------------
	local function updateHeaderLine()
		local scrolled = Window.Current and Window.Current.Page.CanvasPosition.Y > 1
		tween(headerLine, { BackgroundTransparency = scrolled and 0.93 or 1 }, 0.15)
	end

	function Window:SelectTab(tab)
		if self.Current == tab then
			return
		end
		hideTip()
		for _, other in ipairs(self.Tabs) do
			local active = other == tab
			other.Page.Visible = active
			tween(other.Button, { BackgroundTransparency = active and 0 or 1 })
			tween(other.Label, { TextColor3 = active and Theme.Text or Theme.SubText })
			tween(other.IconImage, { ImageColor3 = active and Theme.Accent or Theme.SubText })
		end
		self.Current = tab
		headerTitle.Text = tab.Name
		headerSub.Text = tab.Description
		-- Ohne Beschreibung sitzt der Titel mittig
		headerTitle.Position = UDim2.fromOffset(GUTTER, tab.Description == "" and 18 or 12)
		tab.Page.Position = UDim2.fromOffset(0, HEADER_HEIGHT + 8)
		tween(tab.Page, { Position = UDim2.fromOffset(0, HEADER_HEIGHT) }, 0.3)
		updateHeaderLine()
		layoutRail(0.35)
	end

	-- Gruppe in der Leiste: feine Linie, aufgeklappt mit Namen
	function Window:MakeSection(sectionConfig)
		local holder = create("Frame", {
			Name = "Section",
			BackgroundTransparency = 1,
			Parent = tabScroll,
		})
		local heading = label((sectionConfig or {}).Name or "Section", 13, "Medium", Theme.Muted, {
			Position = UDim2.fromOffset(11, 0),
			Size = UDim2.new(1, -11, 1, 0),
			Parent = holder,
		})
		local line = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 4),
			Size = UDim2.fromOffset(18, 1),
			BackgroundColor3 = Theme.Line,
			BackgroundTransparency = 0.88,
			Parent = holder,
		})
		table.insert(railItems, { Kind = "Section", Object = holder, Heading = heading, Line = line })
		layoutRail()
	end

	function Window:MakeTab(tabConfig)
		tabConfig = tabConfig or {}
		local tabName = tabConfig.Name or "Tab"

		local button = create("TextButton", {
			Name = tabName,
			Text = "",
			AutoButtonColor = false,
			BackgroundColor3 = Theme.Card,
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -24, 0, 32),
			Parent = tabScroll,
		}, { corner(9) })
		local image = iconImage(tabConfig.Icon, 18, Theme.SubText, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 11, 0.5, 0),
			Parent = button,
		})
		local text = railText(label(tabName, 15, "Medium", Theme.SubText, {
			Position = UDim2.fromOffset(46, 0),
			Size = UDim2.new(0, 122, 1, 0),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = button,
		}))
		attachTip(button, tabName)

		local page = create("ScrollingFrame", {
			Name = tabName,
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(0, HEADER_HEIGHT),
			Size = UDim2.new(1, 0, 1, -HEADER_HEIGHT),
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Muted,
			ScrollingDirection = Enum.ScrollingDirection.Y,
			Visible = false,
			Parent = panel,
		})
		-- Kein UIPadding im ScrollingFrame: Roblox zieht es dort nicht von der
		-- Breite der Kinder ab, der Inhalt würde rechts herausragen.
		local function column(columnName)
			return create("Frame", {
				Name = columnName,
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(GUTTER, 4),
				Size = UDim2.new(1, -GUTTER * 2, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				Parent = page,
			}, {
				list(16),
				create("UIPadding", { PaddingBottom = UDim.new(0, 28) }), -- Platz für den Verlauf
			})
		end
		-- Die linke Spalte ist voll breit, bis die rechte zum ersten Mal gebraucht wird
		local left = column("Left")
		local right = nil
		local function getRight()
			if not right then
				right = column("Right")
				right.Position = UDim2.new(0.5, 8, 0, 4)
				right.Size = UDim2.new(0.5, -8 - GUTTER, 0, 0)
				left.Size = UDim2.new(0.5, -8 - GUTTER, 0, 0)
			end
			return right
		end

		local Tab = {
			Name = tabName,
			Description = tabConfig.Description or "",
			Button = button,
			IconImage = image,
			Label = text,
			Page = page,
			Left = left,
		}
		addElements(Tab, left, getRight)
		page:GetPropertyChangedSignal("CanvasPosition"):Connect(updateHeaderLine)
		table.insert(self.Tabs, Tab)
		table.insert(railItems, { Kind = "Tab", Object = button })

		button.MouseEnter:Connect(function()
			if Window.Current ~= Tab then
				tween(text, { TextColor3 = Theme.Text }, 0.15)
				tween(image, { ImageColor3 = Theme.Text }, 0.15)
			end
		end)
		button.MouseLeave:Connect(function()
			if Window.Current ~= Tab then
				tween(text, { TextColor3 = Theme.SubText }, 0.15)
				tween(image, { ImageColor3 = Theme.SubText }, 0.15)
			end
		end)
		button.Activated:Connect(function()
			Window:SelectTab(Tab)
		end)

		if self.Current then
			layoutRail()
		else
			self:SelectTab(Tab)
		end
		return Tab
	end

	-- Home-Seite ----------------------------------------------------
	if config.HomeTab ~= false then
		local Home = Window:MakeTab({
			Name = "Home",
			Icon = "home",
			Description = "Welcome back, @" .. LocalPlayer.Name,
		})
		Window.Home = Home

		local profile = create("Frame", {
			Name = "Profile",
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, 0, 72),
			Parent = Home.Left,
		})
		local bigAvatar = create("ImageLabel", {
			BackgroundColor3 = Color3.fromRGB(38, 42, 44),
			Position = UDim2.fromOffset(0, 4),
			Size = UDim2.fromOffset(64, 64),
			Parent = profile,
		}, { corner(32) })
		label(LocalPlayer.DisplayName, 22, "SemiBold", Theme.Text, {
			Position = UDim2.fromOffset(80, 11),
			Size = UDim2.new(1, -80, 0, 28),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = profile,
		})
		label("@" .. LocalPlayer.Name, 15, "Medium", Theme.SubText, {
			Position = UDim2.fromOffset(80, 40),
			Size = UDim2.new(1, -80, 0, 18),
			TextTruncate = Enum.TextTruncate.AtEnd,
			Parent = profile,
		})

		label(config.IntroText
			or ("Thanks for using " .. name .. "! Join " .. subtitle .. " for updates, news and support."),
			15, "Medium", Theme.SubText, {
				Size = UDim2.new(1, 0, 0, 0),
				AutomaticSize = Enum.AutomaticSize.Y,
				TextWrapped = true,
				Parent = Home.Left,
			})

		local place = Home:AddInfo({ Name = "Place ID", Value = game.PlaceId })
		local function teamName()
			return LocalPlayer.Team and LocalPlayer.Team.Name or "None"
		end
		local team = Home:AddInfo({ Name = "Your Team", Value = teamName() })
		connect(LocalPlayer:GetPropertyChangedSignal("Team"), function()
			team:Set(teamName())
		end)
		local function playerCount()
			return #Players:GetPlayers() .. " / " .. Players.MaxPlayers
		end
		local count = Home:AddInfo({ Name = "Players", Value = playerCount() })
		connect(Players.PlayerAdded, function()
			count:Set(playerCount())
		end)
		connect(Players.PlayerRemoving, function()
			task.defer(function()
				count:Set(playerCount())
			end)
		end)

		task.spawn(function()
			local ok, info = pcall(function()
				return MarketplaceService:GetProductInfo(game.PlaceId)
			end)
			if ok and info and info.Name then
				place:Set(game.PlaceId .. " - " .. info.Name)
			end
		end)
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(LocalPlayer.UserId,
					Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size420x420)
			end)
			if ok then
				bigAvatar.Image = image
				smallAvatar.Image = image
			end
		end)
	else
		task.spawn(function()
			local ok, image = pcall(function()
				return Players:GetUserThumbnailAsync(LocalPlayer.UserId,
					Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100)
			end)
			if ok then
				smallAvatar.Image = image
			end
		end)
	end

	table.insert(Library.Windows, Window)
	return Window
end

-- Am Ende des Scripts aufrufen: lädt die gespeicherte Config.
function Library:Init()
	local restored = loadConfig()
	self.Loaded = true
	if restored then
		self:MakeNotification({ Name = "Config loaded", Content = "Your settings have been restored.", Icon = "check" })
	end
end

function Library:Destroy()
	if savePending then
		savePending = false
		pcall(saveConfig)
	end
	self.Loaded = false
	for _, connection in ipairs(self.Connections) do
		connection:Disconnect()
	end
	self.Connections = {}
	self.Windows = {}
	self.Flags = {}
	self.InputStarted = false
	binds = {}
	disabled = {}
	listening = nil
	if self.Gui then
		self.Gui:Destroy()
		self.Gui = nil
	end
end

return Library
