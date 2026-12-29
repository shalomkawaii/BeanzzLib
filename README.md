# BeanzzLib

A clean Roblox UI library with an Orion-style API, plus an interactive HTML preview.

![BeanzzLib preview](screenshot.png)

> The library only draws the interface. The tabs in `Example.lua` are placeholders whose callbacks just print their values.

## Features

- Toggles, sliders, dropdowns, keybinds, textboxes, color pickers, buttons, labels and paragraphs
- One or two columns per tab (`Side = "Right"`)
- `DependsOn` greys out and locks options while a toggle is off
- Collapsible sidebar with tooltips
- Home tab with the player's real name, avatar, team, place and player count
- Notifications
- Saved settings, if the environment provides `writefile`, `readfile` and `isfile`
- Mouse and touch input, scales down on small screens

## Files

| File | Purpose |
|---|---|
| `BeanzzLib.lua` | The library |
| `Example.lua` | Example window using most elements |
| `preview.html` | Preview for the browser, no Roblox needed |

## Getting started

**Preview:** download `preview.html` and open it in a browser. The player shown there is sample data.

**Roblox Studio:** put the content of `BeanzzLib.lua` into a ModuleScript named `BeanzzLib`, place it next to a LocalScript and paste `Example.lua` into that LocalScript.

**From this repository**, where `loadstring` and `HttpGet` are available:

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/shalomkawaii/BeanzzLib/main/BeanzzLib.lua"))()
```

Full example for Studio:

```lua
local Library = require(script.Parent:WaitForChild("BeanzzLib"))

local Window = Library:MakeWindow({
	Name = "My UI",
	Subtitle = "discord.gg/example",
	ToggleKey = Enum.KeyCode.RightShift,
})

Window:MakeSection({ Name = "Main" })
local Tab = Window:MakeTab({ Name = "General", Icon = "settings", Description = "Basic options" })

local Left = Tab:AddSection({ Name = "Options" })
local Right = Tab:AddSection({ Name = "Values", Side = "Right" })

local Enabled = Left:AddToggle({
	Name = "Enabled",
	Default = false,
	Callback = function(value)
		print("Enabled:", value)
	end,
})

Right:AddSlider({
	Name = "Amount",
	DependsOn = Enabled,
	Min = 0,
	Max = 100,
	Default = 50,
	ValueName = "%",
	Callback = function(value)
		print("Amount:", value)
	end,
})

Library:Init()
```

Call `Library:Init()` once at the end. It loads saved settings and enables saving.

## API

### Window: `Library:MakeWindow(config)`

| Option | Default | Description |
|---|---|---|
| `Name` | `"Beanzz"` | Title |
| `Subtitle` | `""` | Text below the title. Clicking it copies the text if `setclipboard` exists |
| `Icon` | first letter | Logo, as an icon name, `rbxassetid://...` or a number |
| `ToggleKey` | `RightShift` | Shows and hides the window |
| `HomeTab` | `true` | Set to `false` to remove the Home tab |
| `IntroText` | none | Optional extra text on the Home tab |
| `SaveConfig` | `false` | Save elements that have `Flag` and `Save = true` |
| `ConfigFolder` | `Name` | Folder for saved settings |
| `CloseCallback` | none | Runs when the window is closed |

Window methods: `MakeTab`, `MakeSection`, `SelectTab(tab)`, `Toggle()`, `SetVisible(bool)`, `SetMaximized(bool)`, `SetSidebar(bool)`.

### Elements

All of these work on a tab or on a section returned by `Tab:AddSection({ Name, Side })`.

| Method | Options |
|---|---|
| `AddToggle` | `Name`, `Default`, `Color`, `Callback(bool)` |
| `AddSlider` | `Name`, `Min`, `Max`, `Default`, `Increment`, `ValueName`, `Color`, `Callback(number)` |
| `AddDropdown` | `Name`, `Options`, `Default`, `Callback(value)` |
| `AddBind` | `Name`, `Default`, `Hold`, `Callback()`; with `Hold = true` it receives `true` and `false` |
| `AddTextbox` | `Name`, `Default`, `Placeholder`, `TextDisappear`, `Callback(text)` |
| `AddColorpicker` | `Name`, `Default`, `Callback(Color3)` |
| `AddButton` | `Name`, `Icon`, `Callback()` |
| `AddInfo` | `Name`, `Value` |
| `AddLabel` | `(text)` |
| `AddParagraph` | `(title, content)` |

- Every element returns an object with `:Set(value)`. Dropdowns also have `:Refresh(options, clear)`.
- Toggles, sliders, dropdowns, binds, textboxes and color pickers accept `Flag` and `Save`. Read a value with `Library.Flags["flag"].Value`.
- Those elements and buttons accept `DependsOn`, which takes a toggle or the flag of a toggle.

### Notifications

```lua
Library:MakeNotification({ Name = "Title", Content = "Text", Icon = "bell", Time = 5 })
```

### Icons

`home`, `target`, `crosshair`, `shield`, `car`, `user`, `settings`, `eye`, `swords`, `bell`, `x`, `menu`, `maximize`, `minimize`, `external-link`, `chevron-down`, `chevron-right`, `check`. Any `rbxassetid://...` works too.

### Colors

Edit the `Theme` table at the top of `BeanzzLib.lua`. `Accent` is the blue used for active toggles, sliders and the selected tab.

### Remove the UI

```lua
Library:Destroy()
```

## Status

Early version. It runs inside Roblox, but not every element has been checked there yet.
