local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/whosnetworph/evenesce/main/UI/library.lua"))()

library:SetPreset("Ocean")
library:Notification({
	Title = "Umbrella",
	Content = "Full example loaded",
	Duration = 4,
	Icon = "check"
})

local window = library:Window({
	Name = "Umbrella | full example",
	Icon = "box"
})

local mainTab = window:Tab({
	Name = "Main",
	Icon = "house"
})

local controls = mainTab:Section({
	Name = "Controls",
	Side = "Left"
})

controls:Paragraph({
	Title = "Responsive example",
	Content = "The layout follows the viewport and switches to one column on compact screens."
})

local enabled = controls:Toggle({
	Name = "Enabled",
	Default = false,
	Flag = "example_enabled",
	Callback = function(value)
		print("Enabled:", value)
	end
})

enabled:Keybind({
	Name = "Enabled hotkey",
	Default = Enum.KeyCode.Insert,
	Mode = "Toggle",
	Flag = "example_enabled_keybind"
})

controls:Slider({
	Name = "Speed",
	Min = 0,
	Max = 100,
	Default = 50,
	Float = 1,
	Suffix = "%",
	Flag = "example_speed",
	Callback = function(value)
		print("Speed:", value)
	end
})

controls:RangeSlider({
	Name = "Range",
	Min = 0,
	Max = 100,
	DefaultMin = 20,
	DefaultMax = 80,
	MinGap = 5,
	Float = 1,
	Suffix = "",
	Callback = function(minimum, maximum)
		print("Range:", minimum, maximum)
	end
})

controls:Dropdown({
	Name = "Mode",
	Options = { "Safe", "Balanced", "Aggressive" },
	Default = "Balanced",
	Multi = false,
	Flag = "example_mode",
	Callback = function(value)
		print("Mode:", value)
	end
})

controls:Dropdown({
	Name = "Features (multi)",
	Options = { "Aim", "Visuals", "Fly", "Speed" },
	Default = { "Visuals", "Speed" },
	Multi = true,
	Callback = function(values)
		print("Features:", table.concat(values, ", "))
	end
})

local inputs = mainTab:Section({
	Name = "Inputs",
	Side = "Right"
})

inputs:Textbox({
	Name = "Player name",
	Placeholder = "Enter player name...",
	Default = "Builderman",
	Flag = "example_player",
	Callback = function(value)
		print("Player:", value)
	end
})

inputs:Textbox({
	Name = "Two inputs",
	Inputs = {
		{ Placeholder = "First", Default = "A" },
		{ Placeholder = "Second", Default = "B" }
	},
	Callback = function(first, second)
		print("Inputs:", first, second)
	end
})

inputs:Colorpicker({
	Name = "Accent color",
	Default = Color3.fromRGB(80, 160, 255),
	Alpha = 0,
	Callback = function(color, alpha)
		print("Color:", color, alpha)
		library:SetAccent(color)
	end
})

inputs:Button({
	Name = "Print flags",
	Callback = function()
		for flag, value in pairs(library.Flags) do
			print(flag, value)
		end
	end
})

local visualsTab = window:Tab({
	Name = "Visuals",
	Icon = "eye"
})

local visuals = visualsTab:Section({
	Name = "Visual options",
	Side = "Left"
})

visuals:Toggle({
	Name = "Visuals enabled",
	Default = true,
	Flag = "example_visuals",
	Callback = function(value)
		print("Visuals:", value)
	end
})

visuals:Slider({
	Name = "Visual distance",
	Min = 0,
	Max = 5000,
	Default = 1500,
	Float = 50,
	Suffix = " studs",
	Callback = function(value)
		print("Visual distance:", value)
	end
})

visuals:Colorpicker({
	Name = "Visual color",
	Default = Color3.fromRGB(255, 80, 80),
	Callback = function(color, alpha)
		print("Visual color:", color, alpha)
	end
})

visuals:Paragraph({
	Title = "Notes",
	Content = "Resize the window or rotate the device to rebuild the columns and resize the interface."
})

local settingsTab = window:Tab({
	Name = "Settings",
	Icon = "settings"
})

local settings = settingsTab:Section({
	Name = "Interface",
	Side = "Left"
})

settings:Dropdown({
	Name = "Theme",
	Options = { "Umbrella", "Light", "Crimson", "Ocean", "Graphite", "Azure" },
	Default = "Ocean",
	Callback = function(name)
		library:SetPreset(name)
	end
})

settings:Slider({
	Name = "UI scale",
	Min = 50,
	Max = 150,
	Default = 100,
	Float = 1,
	Suffix = "%",
	Callback = function(value)
		library:SetUIScale(value / 100)
	end
})

settings:Toggle({
	Name = "Responsive layout",
	Default = true,
	Callback = function(value)
		library:SetResponsive(value)
	end
})

settings:Toggle({
	Name = "Background blur",
	Default = false,
	Callback = function(value)
		library:SetBlur(value, 18)
	end
})

settings:Toggle({
	Name = "Dim background",
	Default = false,
	Callback = function(value)
		library:SetDim(value)
	end
})

settings:Keybind({
	Name = "Menu bind",
	Default = Enum.KeyCode.Insert,
	Mode = "Toggle",
	Callback = function()
		window:SetOpen(not window.IsOpen)
	end
})

settings:Button({
	Name = "Print device profile",
	Callback = function()
		print("Phone:", library.IsPhone)
		print("Tablet:", library.IsTablet)
		print("Compact:", library.Compact)
		print("Window:", library.WindowWidth, library.WindowHeight)
		print("Sidebar:", library.SidebarWidth)
	end
})

settings:Button({
	Name = "Show notification",
	Callback = function()
		library:Notification({
			Title = "Button pressed",
			Content = "Notification API works",
			Duration = 3,
			Icon = "bell"
		})
	end
})

settings:Button({
	Name = "Toggle window",
	Callback = function()
		window:SetOpen(not window.IsOpen)
	end
})

settings:Button({
	Name = "Unload UI",
	Callback = function()
		library.Unload()
	end
})

return library
