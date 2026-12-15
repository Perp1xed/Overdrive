local library = loadstring(game:HttpGet("https://raw.githubusercontent.com/whosnetworph/evenesce/main/UI/library.lua"))()

library:SetPreset("Crimson")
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

local infoTab = window:Tab({
	Name = "Info Screen",
	Icon = "info"
})

local infoSection = infoTab:Section({
	Name = "Info Screen",
	Side = "Left"
})

infoSection:Paragraph({
	Title = "Umbrella",
	Content = "Dear ImGui style interface with responsive layout, cards, keybinds, notifications and UI blur."
})

infoSection:Toggle({
	Name = "Notifications",
	Default = true,
	Callback = function(value)
		if value then
			library:Notification({
				Title = "Notifications",
				Content = "Notifications are enabled",
				Duration = 3,
				Icon = "bell"
			})
		end
	end
})

local heroesTab = window:Tab({
	Name = "Heroes Overlay",
	Icon = "layers"
})

local items = heroesTab:Section({
	Name = "Items Overlay",
	Side = "Left"
})

items:Toggle({
	Name = "Enable",
	Default = true,
	Flag = "items_enable",
	Callback = function(value)
		print("Items:", value)
	end
})

items:Dropdown({
	Name = "Show On",
	Options = { "Enemies", "Allies", "Local" },
	Default = "Enemies",
	Multi = true,
	Callback = function(value)
		print("Items show on:", table.concat(value, ", "))
	end
})

items:Dropdown({
	Name = "Align",
	Options = { "Top", "Bottom", "Left", "Right" },
	Default = "Right",
	Callback = function(value)
		print("Items align:", value)
	end
})

local skills = heroesTab:Section({
	Name = "Skills Overlay",
	Side = "Right"
})

skills:Toggle({
	Name = "Enable",
	Default = true,
	Flag = "skills_enable",
	Callback = function(value)
		print("Skills:", value)
	end
})

skills:Toggle({
	Name = "Minified",
	Default = false,
	Callback = function(value)
		print("Skills minified:", value)
	end
})

skills:Dropdown({
	Name = "Show On",
	Options = { "Enemies", "Allies", "Local" },
	Default = "Enemies",
	Multi = true,
	Callback = function(value)
		print("Skills show on:", table.concat(value, ", "))
	end
})

skills:Dropdown({
	Name = "Align",
	Options = { "Top", "Bottom", "Left", "Right" },
	Default = "Top",
	Callback = function(value)
		print("Skills align:", value)
	end
})

local modifiers = heroesTab:Section({
	Name = "Modifiers Overlay",
	Side = "Left"
})

modifiers:Toggle({
	Name = "Enable",
	Default = true,
	Flag = "modifiers_enable",
	Callback = function(value)
		print("Modifiers:", value)
	end
})

modifiers:Dropdown({
	Name = "Show On",
	Options = { "Enemies", "Allies", "Local" },
	Default = { "Enemies", "Local" },
	Multi = true,
	Callback = function(value)
		print("Modifiers show on:", table.concat(value, ", "))
	end
})

modifiers:Dropdown({
	Name = "Align",
	Options = { "Top", "Bottom", "Left", "Right" },
	Default = "Top",
	Callback = function(value)
		print("Modifiers align:", value)
	end
})

local bars = heroesTab:Section({
	Name = "Bars Overlay",
	Side = "Right"
})

bars:Toggle({
	Name = "Enable",
	Default = true,
	Flag = "bars_enable",
	Callback = function(value)
		print("Bars:", value)
	end
})

bars:Dropdown({
	Name = "Custom Bars",
	Options = { "Health", "Mana" },
	Default = "Health",
	Callback = function(value)
		print("Custom bars:", value)
	end
})

bars:Toggle({
	Name = "Experience",
	Default = false,
	Callback = function(value)
		print("Experience:", value)
	end
})

local extra = heroesTab:Section({
	Name = "Extra Settings",
	Side = "Left"
})

extra:Slider({
	Name = "OnHover Radius",
	Min = 80,
	Max = 1000,
	Default = 110,
	Float = 1,
	Suffix = "px",
	Callback = function(value)
		print("Hover radius:", value)
	end
})

local settingsTab = window:Tab({
	Name = "Settings",
	Icon = "settings"
})

local mainSettings = settingsTab:Section({
	Name = "Main",
	Side = "Left"
})

mainSettings:Keybind({
	Name = "Menu Bind",
	Default = Enum.KeyCode.Insert,
	Mode = "Toggle",
	Callback = function()
		window:SetOpen(not window.IsOpen)
	end
})

mainSettings:Keybind({
	Name = "Reload Bind",
	Default = Enum.KeyCode.F7,
	Mode = "Toggle",
	Callback = function()
		library:Notification({
			Title = "Reload",
			Content = "Scripts reloaded",
			Duration = 3,
			Icon = "refresh"
		})
	end
})

mainSettings:Toggle({
	Name = "Log Window",
	Default = false,
	Callback = function(value)
		print("Log window:", value)
	end
})

mainSettings:Toggle({
	Name = "Binds Island",
	Default = true,
	Callback = function(value)
		print("Binds island:", value)
	end
})

mainSettings:Dropdown({
	Name = "Enable Scripts",
	Options = { "Serverside", "Clientside", "Developer" },
	Default = { "Serverside", "Developer" },
	Multi = true,
	Callback = function(value)
		print("Scripts:", table.concat(value, ", "))
	end
})

mainSettings:Dropdown({
	Name = "Language",
	Options = { "en", "ru" },
	Default = "en",
	Callback = function(value)
		print("Language:", value)
	end
})

mainSettings:Slider({
	Name = "Animation Duration",
	Min = 10,
	Max = 250,
	Default = 120,
	Float = 10,
	Suffix = "%",
	Callback = function(value)
		print("Animation duration:", value)
	end
})

mainSettings:Toggle({
	Name = "Developer Mode",
	Default = true,
	Callback = function(value)
		print("Developer mode:", value)
	end
})

local visualSettings = settingsTab:Section({
	Name = "Visual",
	Side = "Right"
})

visualSettings:Slider({
	Name = "Menu Blur Factor",
	Min = 0,
	Max = 100,
	Default = 30,
	Float = 1,
	Suffix = "%",
	Callback = function(value)
		library:SetBlur(value > 0, math.max(1, math.floor(value * 0.56)))
	end
})

visualSettings:Toggle({
	Name = "Disable Shadows",
	Default = true,
	Callback = function(value)
		library:SetDim(not value)
	end
})

visualSettings:Dropdown({
	Name = "Menu Scale",
	Options = { "100", "125", "150", "175", "200" },
	Default = "100",
	Callback = function(value)
		library:SetUIScale(tonumber(value) / 100)
	end
})

visualSettings:Toggle({
	Name = "Enable Visuals",
	Default = true,
	Callback = function(value)
		window:SetOpen(value)
	end
})

visualSettings:Toggle({
	Name = "Responsive layout",
	Default = true,
	Callback = function(value)
		library:SetResponsive(value)
	end
})

visualSettings:Toggle({
	Name = "Dim background",
	Default = false,
	Callback = function(value)
		library:SetDim(value)
	end
})

visualSettings:Colorpicker({
	Name = "Theme color",
	Default = Color3.fromRGB(239, 59, 59),
	Callback = function(color)
		library:SetAccent(color)
	end
})

visualSettings:Dropdown({
	Name = "Theme",
	Options = { "Umbrella", "Light", "Crimson", "Ocean", "Graphite", "Azure" },
	Default = "Crimson",
	Callback = function(value)
		library:SetPreset(value)
	end
})

visualSettings:Button({
	Name = "Notifications",
	Callback = function()
		library:Notification({
			Title = "Notifications",
			Content = "Notification API works",
			Duration = 3,
			Icon = "bell"
		})
	end
})

visualSettings:Button({
	Name = "Print device profile",
	Callback = function()
		print("Phone:", library.IsPhone)
		print("Tablet:", library.IsTablet)
		print("Compact:", library.Compact)
		print("Window:", library.WindowWidth, library.WindowHeight)
		print("Sidebar:", library.SidebarWidth)
	end
})

visualSettings:Button({
	Name = "Toggle window",
	Callback = function()
		window:SetOpen(not window.IsOpen)
	end
})

visualSettings:Button({
	Name = "Unload UI",
	Callback = function()
		library.Unload()
	end
})

return library
