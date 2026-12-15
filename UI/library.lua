if getgenv and getgenv().Umbrella and getgenv().Umbrella.Unload then
	getgenv().Umbrella:Unload()
end

local umbrella = {}
umbrella.__index = umbrella
umbrella.Version = "1.0.0"
umbrella.AssetRoot = "UI/Assets"
umbrella.AssetUrlRoot = "https://raw.githubusercontent.com/whosnetworph/evenesce/main/UI/Assets"
umbrella.Flags = {}
umbrella.SetFlags = {}
umbrella.Connections = {}
umbrella.Threads = {}
umbrella.Windows = {}
umbrella.ThemeMap = {}
umbrella.OpenFrames = {}
umbrella.UserScale = 1
umbrella.Compact = false
umbrella.IsPhone = false
umbrella.IsTablet = false
umbrella.IsDesktop = true
umbrella.Responsive = {
	Enabled = true,
	Padding = 24,
	MinScale = 0.65,
	MaxScale = 1.2
}
umbrella.BlurEnabled = false
umbrella.BlurSize = 24

local function service(name)
	local ok, result = pcall(function()
		return cloneref(game:GetService(name))
	end)

	if ok and result then
		return result
	end

	return game:GetService(name)
end

local players = service("Players")
local userInput = service("UserInputService")
local runService = service("RunService")
local tweenService = service("TweenService")
local guiService = service("GuiService")
local lighting = service("Lighting")
local textService = service("TextService")
local localPlayer = players.LocalPlayer
local touchDevice = userInput.TouchEnabled and not userInput.MouseEnabled
local environment = getgenv and getgenv() or _G
local holderParent = gethui and gethui() or game:GetService("CoreGui")
local blurEffect
local uiBlur
local blurHost
local blurOwned = false
local blurPrevious

umbrella.Theme = {
	Background = Color3.fromRGB(16, 17, 21),
	Sidebar = Color3.fromRGB(19, 19, 20),
	Rail = Color3.fromRGB(16, 16, 17),
	Content = Color3.fromRGB(9, 9, 9),
	Section = Color3.fromRGB(15, 15, 15),
	Element = Color3.fromRGB(22, 25, 28),
	ElementAlt = Color3.fromRGB(23, 24, 27),
	Selected = Color3.fromRGB(22, 28, 30),
	Line = Color3.fromRGB(27, 27, 30),
	Text = Color3.fromRGB(175, 175, 175),
	TextBright = Color3.fromRGB(245, 245, 245),
	DimText = Color3.fromRGB(111, 111, 111),
	Accent = Color3.fromRGB(239, 59, 59),
	Popup = Color3.fromRGB(22, 22, 22),
	PopupBorder = Color3.fromRGB(38, 38, 38),
	Shadow = Color3.fromRGB(0, 0, 0)
}
umbrella.Presets = {
	Umbrella = {
		Background = Color3.fromRGB(16, 17, 21),
		Accent = Color3.fromRGB(207, 54, 54)
	},
	Light = {
		Background = Color3.fromRGB(230, 230, 230),
		Sidebar = Color3.fromRGB(238, 238, 240),
		Rail = Color3.fromRGB(232, 232, 235),
		Content = Color3.fromRGB(226, 226, 230),
		Section = Color3.fromRGB(247, 247, 248),
		Element = Color3.fromRGB(234, 235, 238),
		ElementAlt = Color3.fromRGB(222, 223, 227),
		Selected = Color3.fromRGB(222, 226, 230),
		Line = Color3.fromRGB(230, 230, 233),
		Text = Color3.fromRGB(78, 78, 82),
		TextBright = Color3.fromRGB(18, 18, 20),
		DimText = Color3.fromRGB(140, 140, 145),
		Accent = Color3.fromRGB(207, 54, 54),
		Popup = Color3.fromRGB(250, 250, 251),
		PopupBorder = Color3.fromRGB(214, 214, 218)
	},
	Crimson = {
		Background = Color3.fromRGB(18, 10, 10),
		Accent = Color3.fromRGB(239, 59, 59)
	},
	Ocean = {
		Background = Color3.fromRGB(14, 15, 22),
		Accent = Color3.fromRGB(224, 94, 142)
	},
	Graphite = {
		Background = Color3.fromRGB(6, 6, 6),
		Accent = Color3.fromRGB(118, 118, 118)
	},
	Azure = {
		Background = Color3.fromRGB(14, 16, 20),
		Accent = Color3.fromRGB(125, 158, 203)
	}
}

local pngIcons = {}
for _, name in ipairs({
	"abilities", "alerts", "build", "clock", "combat", "cycle", "farm", "forge", "fruits", "gear",
	"hunt", "lobby", "macro", "mining", "misc", "money", "parry", "player", "progress", "queue",
	"raids", "reroll", "rewards", "risky", "roster", "run", "sell", "settings", "shop", "skins",
	"stats", "story", "summon", "system", "teleport", "traits", "travel", "visuals", "world"
}) do
	pngIcons[name] = true
end

local iconAliases = {
	eye = "visuals",
	bell = "alerts",
	user = "player",
	users = "roster",
	home = "lobby",
	house = "lobby",
	settings = "settings",
	gear = "gear"
}
local fontIcons = {
	gear = 0xf013,
	search = 0xf002,
	book = 0xf02d,
	cloud = 0xf0c2,
	bell = 0xf0f3,
	sliders = 0xf1de,
	align = 0xf036,
	droplet = 0xf043,
	expand = 0xf065,
	language = 0xf1ab,
	clock = 0xf017,
	bars = 0xf0c9,
	plus = 0x002b,
	xmark = 0xf00d,
	list = 0xf0ca,
	folder = 0xf07b,
	eye = 0xf06e,
	["eye-off"] = 0xf070,
	check = 0xf00c,
	["chevron-down"] = 0xf078,
	["chevron-right"] = 0xf054,
	["chevron-left"] = 0xf053,
	["chevron-up"] = 0xf077,
	layers = 0xf5fd,
	user = 0xf007,
	users = 0xf0c0,
	menu = 0xf0c9,
	download = 0xf019,
	upload = 0xf093,
	info = 0xf05a,
	lock = 0xf023,
	unlock = 0xf09c,
	["mouse-pointer"] = 0xf245,
	code = 0xf121,
	play = 0xf04b,
	pause = 0xf04c,
	refresh = 0xf021,
	trash = 0xf1f8,
	copy = 0xf0c5,
	minus = 0xf068,
	["arrow-up"] = 0xf062,
	["arrow-down"] = 0xf063,
	["arrow-left"] = 0xf060,
	["arrow-right"] = 0xf061,
	star = 0xf005,
	home = 0xf015,
	box = 0xf466,
	monitor = 0xf108,
	smartphone = 0xf10b,
	tablet = 0xf10a,
	sun = 0xf185,
	moon = 0xf186,
	palette = 0xf53f,
	zap = 0xf0e7,
	circle = 0xf111,
	dot = 0xf192
}

local function connect(signal, callback)
	local connection = signal:Connect(callback)
	table.insert(umbrella.Connections, connection)
	return connection
end

local function safeCall(callback, ...)
	if type(callback) == "function" then
		local ok, err = pcall(callback, ...)
		if not ok then
			warn(err)
		end
	end
end

local function create(className, properties)
	local object = Instance.new(className)
	for key, value in pairs(properties or {}) do
		if key ~= "Parent" then
			object[key] = value
		end
	end
	object.Parent = properties and properties.Parent or nil
	return object
end

local function corner(object, radius)
	return create("UICorner", {
		Parent = object,
		CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0)
	})
end

local function stroke(object, color, thickness)
	return create("UIStroke", {
		Parent = object,
		Color = color or umbrella.Theme.Line,
		Thickness = thickness or 1
	})
end

local function paint(object, properties)
	for key, value in pairs(properties) do
		if type(value) == "string" then
			object[key] = umbrella.Theme[value]
		elseif type(value) == "function" then
			object[key] = value()
		end
	end
end

local function themed(object, properties)
	paint(object, properties)
	umbrella.ThemeMap[object] = properties
	return object
end

local function asset(path)
	local localPath = umbrella.AssetRoot .. "/" .. path
	if getcustomasset then
		local ok, result = pcall(getcustomasset, localPath)
		if ok and result then
			return result
		end
	end
	if umbrella.AssetUrlRoot ~= "" then
		return umbrella.AssetUrlRoot .. "/" .. path
	end
	return "rbxassetid://0"
end

local function loadFont(file, fallback)
	local ok, result = pcall(function()
		return Font.new(asset("fonts/" .. file))
	end)
	return ok and result or fallback
end

umbrella.Font = loadFont("Lato.ttf", Font.fromEnum(Enum.Font.Gotham))
umbrella.TitleFont = loadFont("LatoBold.ttf", umbrella.Font)
umbrella.IconFont = loadFont("FontAwesome6.ttf", umbrella.Font)

local function resolveIcon(name)
	if type(name) == "number" then
		return "image", "rbxassetid://" .. name
	end
	if type(name) ~= "string" then
		return "font", utf8.char(fontIcons.circle)
	end
	if name:match("^rbxassetid://") then
		return "image", name
	end
	if name:match("^%d+$") then
		return "image", "rbxassetid://" .. name
	end
	local alias = iconAliases[name] or name
	if pngIcons[alias] then
		return "image", asset("icons/" .. alias .. ".png")
	end
	if fontIcons[name] then
		return "font", utf8.char(fontIcons[name])
	end
	if fontIcons[alias] then
		return "font", utf8.char(fontIcons[alias])
	end
	return "font", utf8.char(fontIcons.circle)
end

local function newFrame(properties)
	local object = create("Frame", {
		Parent = properties.Parent,
		Name = properties.Name or "Frame",
		BackgroundColor3 = properties.RawColor or umbrella.Theme[properties.Color or "Section"] or Color3.new(1, 1, 1),
		BackgroundTransparency = properties.Transparency or 0,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		AnchorPoint = properties.Anchor or Vector2.new(),
		Visible = properties.Visible ~= false,
		ClipsDescendants = properties.Clips or false,
		ZIndex = properties.Z or 1,
		BorderSizePixel = 0
	})
	if properties.Round then
		corner(object, properties.Round)
	end
	if properties.Stroke then
		stroke(object, properties.StrokeColor, properties.StrokeThickness)
	end
	if properties.Color then
		themed(object, { BackgroundColor3 = properties.Color })
	end
	return object
end

local function newLabel(properties)
	local object = create("TextLabel", {
		Parent = properties.Parent,
		Name = properties.Name or "Label",
		BackgroundTransparency = 1,
		Text = properties.Text or "",
		TextColor3 = properties.RawColor or umbrella.Theme[properties.Color or "Text"] or Color3.new(1, 1, 1),
		TextSize = properties.TextSize or 14,
		FontFace = properties.Font or umbrella.Font,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		TextXAlignment = properties.Align or Enum.TextXAlignment.Left,
		TextYAlignment = properties.YAlign or Enum.TextYAlignment.Center,
		TextWrapped = properties.Wrapped or false,
		TextTruncate = properties.Truncate and Enum.TextTruncate.AtEnd or Enum.TextTruncate.None,
		ZIndex = properties.Z or 1
	})
	if properties.Color then
		themed(object, { TextColor3 = properties.Color })
	end
	return object
end

local function newImage(properties)
	local kind, value = resolveIcon(properties.Icon)
	if kind == "font" then
		return newLabel({
			Parent = properties.Parent,
			Text = value,
			Font = umbrella.IconFont,
			TextSize = properties.TextSize or 16,
			Pos = properties.Pos,
			Size = properties.Size,
			Color = properties.Color or "DimText",
			RawColor = properties.RawColor,
			Align = Enum.TextXAlignment.Center,
			Z = properties.Z or 1
		})
	end
	local object = create("ImageLabel", {
		Parent = properties.Parent,
		Name = properties.Name or "Icon",
		BackgroundTransparency = 1,
		Image = value,
		ImageColor3 = properties.RawColor or umbrella.Theme[properties.Color or "DimText"] or Color3.new(1, 1, 1),
		ImageTransparency = properties.Transparency or 0,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		AnchorPoint = properties.Anchor or Vector2.new(),
		ZIndex = properties.Z or 1
	})
	if properties.Color then
		themed(object, { ImageColor3 = properties.Color })
	end
	return object
end

local function newButton(properties)
	local object = create("TextButton", {
		Parent = properties.Parent,
		Name = properties.Name or "Button",
		AutoButtonColor = false,
		BackgroundColor3 = properties.RawColor or umbrella.Theme[properties.Color or "Element"] or Color3.new(1, 1, 1),
		BackgroundTransparency = properties.Transparency or 0,
		BorderSizePixel = 0,
		Text = properties.Text or "",
		TextColor3 = properties.TextRawColor or umbrella.Theme[properties.TextColor or "Text"] or Color3.new(1, 1, 1),
		TextSize = properties.TextSize or 14,
		FontFace = properties.Font or umbrella.Font,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		ZIndex = properties.Z or 1
	})
	if properties.Round then
		corner(object, properties.Round)
	end
	if properties.Color then
		themed(object, { BackgroundColor3 = properties.Color })
	end
	if properties.TextColor then
		themed(object, { TextColor3 = properties.TextColor })
	end
	return object
end

local function newTextBox(properties)
	local object = create("TextBox", {
		Parent = properties.Parent,
		Name = properties.Name or "Input",
		BackgroundColor3 = properties.RawColor or umbrella.Theme[properties.Color or "Element"] or Color3.new(1, 1, 1),
		BackgroundTransparency = properties.Transparency or 0,
		BorderSizePixel = 0,
		Text = properties.Default or properties.Text or "",
		PlaceholderText = properties.Placeholder or "",
		TextColor3 = umbrella.Theme[properties.TextColor or "Text"],
		PlaceholderColor3 = umbrella.Theme[properties.PlaceholderColor or "DimText"],
		TextSize = properties.TextSize or 14,
		FontFace = properties.Font or umbrella.Font,
		ClearTextOnFocus = false,
		TextEditable = true,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		ZIndex = properties.Z or 1
	})
	if properties.Round then
		corner(object, properties.Round)
	end
	if properties.Color then
		themed(object, { BackgroundColor3 = properties.Color })
	end
	return object
end

local function newScroll(properties)
	local object = create("ScrollingFrame", {
		Parent = properties.Parent,
		Name = properties.Name or "Scroll",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = properties.Pos or UDim2.new(),
		Size = properties.Size or UDim2.new(),
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.None,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = umbrella.Theme.Line,
		ZIndex = properties.Z or 1
	})
	themed(object, { ScrollBarImageColor3 = "Line" })
	return object
end

local function newIconButton(parent, icon, position, size, z)
	local button = newButton({
		Parent = parent,
		Text = "",
		Pos = position,
		Size = size,
		Color = "Selected",
		Round = 8,
		Z = z
	})
	newImage({
		Parent = button,
		Icon = icon,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(16, 16),
		Color = "DimText",
		Z = z + 1
	})
	return button
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end

local function keyName(key)
	if key == nil then
		return "None"
	end
	local text = tostring(key)
	return text:match("([^%.]+)$") or text
end

umbrella.GetDeviceProfile = function()
	local camera = workspace.CurrentCamera
	local viewport = camera and camera.ViewportSize or Vector2.new(800, 500)
	local inset = guiService:GetGuiInset()
	local padding = umbrella.Responsive.Padding
	local availableX = math.max(280, viewport.X - padding)
	local availableY = math.max(260, viewport.Y - math.max(0, inset.Y) - padding)
	local isPhone = touchDevice and (viewport.X < 600 or viewport.Y < 500)
	local isTablet = touchDevice and not isPhone
	local width, height, sidebar, rail, scale

	if isPhone then
		width = math.min(availableX, 560)
		height = math.min(availableY, 620)
		sidebar = width < 430 and 132 or 155
		rail = 44
		scale = 1
	elseif isTablet then
		width = math.min(availableX, 760)
		height = math.min(availableY, 560)
		sidebar = 175
		rail = 50
		scale = 0.95
	else
		width = math.min(800, availableX)
		height = math.min(500, availableY)
		sidebar = math.clamp(math.floor(width * 0.24), 150, 190)
		rail = 56
		scale = 1
	end

	sidebar = math.min(sidebar, math.floor(width * 0.4))

	return {
		Width = width,
		Height = height,
		SidebarWidth = sidebar,
		RailWidth = rail,
		ContentWidth = width - sidebar - rail,
		ContentHeight = height - 90,
		Scale = scale,
		IsPhone = isPhone,
		IsTablet = isTablet,
		IsDesktop = not touchDevice,
		Compact = width < 560,
		Viewport = viewport
	}
end

umbrella.GetScreenScale = function()
	return umbrella.UIScale and umbrella.UIScale.Scale or 1
end

umbrella.ApplyResponsive = function()
	if not umbrella.Responsive.Enabled then
		umbrella.UIScale.Scale = umbrella.UserScale
		return
	end
	local profile = umbrella.GetDeviceProfile()
	umbrella.WindowWidth = profile.Width
	umbrella.WindowHeight = profile.Height
	umbrella.SidebarWidth = profile.SidebarWidth
	umbrella.RailWidth = profile.RailWidth
	umbrella.Compact = profile.Compact
	umbrella.IsPhone = profile.IsPhone
	umbrella.IsTablet = profile.IsTablet
	umbrella.IsDesktop = profile.IsDesktop
	umbrella.UIScale.Scale = math.clamp(umbrella.UserScale * profile.Scale, umbrella.Responsive.MinScale, umbrella.Responsive.MaxScale)
	for _, window in umbrella.Windows do
		if window.ApplyResponsive then
			window:ApplyResponsive(profile)
		end
	end
end

umbrella.SetResponsive = function(self, enabled)
	umbrella.Responsive.Enabled = enabled
	umbrella.ApplyResponsive()
end

umbrella.SetPreset = function(self, name)
	local preset = umbrella.Presets[name]
	if not preset then
		return
	end
	for key, value in pairs(preset) do
		umbrella.Theme[key] = value
	end
	for object, properties in pairs(umbrella.ThemeMap) do
		paint(object, properties)
	end
end

umbrella.SetAccent = function(self, color)
	umbrella.Theme.Accent = color
	for object, properties in pairs(umbrella.ThemeMap) do
		paint(object, properties)
	end
end

umbrella.SetThemeColor = function(self, key, color)
	umbrella.Theme[key] = color
	for object, properties in pairs(umbrella.ThemeMap) do
		paint(object, properties)
	end
end

umbrella.SetUIScale = function(self, scale)
	umbrella.UserScale = scale
	umbrella.ApplyResponsive()
end

umbrella.SetDim = function(self, enabled)
	if not umbrella.DimFrame then
		umbrella.DimFrame = newFrame({
			Parent = umbrella.Holder,
			Size = UDim2.new(1, 0, 1, 0),
			RawColor = Color3.new(0, 0, 0),
			Transparency = 0.35,
			Z = 0
		})
	end
	umbrella.DimFrame.Visible = enabled
end

umbrella.SetBlur = function(self, enabled, size)
	umbrella.BlurSize = size or umbrella.BlurSize
	local strength = umbrella.BlurSize >= 24 and "Heavy" or umbrella.BlurSize >= 12 and "Medium" or "Light"
	local transparency = math.clamp(umbrella.BlurSize / 56, 0, 1)
	local target = umbrella.Windows[1] and umbrella.Windows[1].Items and umbrella.Windows[1].Items.MainFrame
	if not target and not blurHost then
		blurHost = newFrame({
			Parent = umbrella.Holder,
			Size = UDim2.new(1, 0, 1, 0),
			RawColor = Color3.new(0, 0, 0),
			Transparency = 1,
			Z = 0
		})
	end
	target = target or blurHost
	local ok, effect = pcall(Instance.new, "UIBlur")
	if ok and effect and Enum.UIBlurStrength then
		if uiBlur then
			uiBlur:Destroy()
		end
		uiBlur = effect
		uiBlur.Name = "UmbrellaBlur"
		uiBlur.Color = Color3.new(0, 0, 0)
		uiBlur.Strength = Enum.UIBlurStrength[strength]
		uiBlur.Transparency = transparency
		uiBlur.Enabled = enabled
		uiBlur.Parent = target
		blurOwned = true
	else
		if uiBlur then
			uiBlur.Enabled = false
		end
		if not blurEffect then
			blurEffect = lighting:FindFirstChild("UmbrellaBlur")
			if blurEffect then
				blurPrevious = {
					Enabled = blurEffect.Enabled,
					Size = blurEffect.Size
				}
			else
				blurEffect = Instance.new("BlurEffect")
				blurEffect.Name = "UmbrellaBlur"
				blurEffect.Parent = lighting
				blurOwned = true
			end
		end
		blurEffect.Size = umbrella.BlurSize
		blurEffect.Enabled = enabled
	end
	umbrella.BlurEnabled = enabled
end

umbrella.CloseAllPopups = function()
	for _, frame in umbrella.OpenFrames do
		frame.Visible = false
	end
	umbrella.OpenFrames = {}
end

umbrella.Notification = function(self, options)
	options = options or {}
	local title = options.Title or options.Name or "Message"
	local content = options.Content or options.Description or ""
	local duration = options.Duration or 5
	local frame = newFrame({
		Parent = umbrella.Holder,
		Anchor = Vector2.new(1, 0),
		Pos = UDim2.new(1, -350, 0, 15),
		Size = UDim2.fromOffset(330, content ~= "" and 82 or 52),
		Color = "Background",
		Round = 10,
		Z = 100
	})
	stroke(frame, umbrella.Theme.PopupBorder, 1)
	newImage({
		Parent = frame,
		Icon = options.Icon or "bell",
		Pos = UDim2.fromOffset(14, 12),
		Size = UDim2.fromOffset(18, 18),
		Color = "Accent",
		Z = 101
	})
	newLabel({
		Parent = frame,
		Text = title,
		TextSize = 16,
		Pos = UDim2.fromOffset(42, 8),
		Size = UDim2.new(1, -55, 0, 22),
		Color = "TextBright",
		Z = 101
	})
	if content ~= "" then
		newLabel({
			Parent = frame,
			Text = content,
			TextSize = 13,
			Wrapped = true,
			Pos = UDim2.fromOffset(14, 36),
			Size = UDim2.new(1, -28, 0, 36),
			Color = "DimText",
			YAlign = Enum.TextYAlignment.Top,
			Z = 101
		})
	end
	task.delay(duration, function()
		frame:Destroy()
	end)
	return frame
end

umbrella.Window = function(self, options)
	options = options or {}
	local profile = umbrella.GetDeviceProfile()
	local window = {
		Name = options.Name or "Umbrella",
		Icon = options.Icon or "box",
		Tabs = {},
		SelectedTab = nil,
		CurrentSub = nil,
		TabCount = 0,
		IsOpen = true,
		HeaderX = 225,
		Items = {}
	}
	local items = window.Items
	items.MainFrame = newFrame({
		Parent = umbrella.Holder,
		Anchor = Vector2.new(0.5, 0.5),
		Pos = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(profile.Width, profile.Height),
		Color = "Background",
		Round = 15,
		Clips = true,
		Z = 1
	})
	stroke(items.MainFrame, umbrella.Theme.PopupBorder, 1)
	items.Rail = newFrame({
		Parent = items.MainFrame,
		Size = UDim2.new(0, profile.RailWidth, 1, 0),
		Color = "Rail",
		Round = 15,
		Z = 2
	})
	items.Sidebar = newFrame({
		Parent = items.MainFrame,
		Pos = UDim2.fromOffset(profile.RailWidth, 0),
		Size = UDim2.new(0, profile.SidebarWidth, 1, 0),
		Color = "Sidebar",
		Round = 15,
		Z = 2
	})
	items.ContentArea = newFrame({
		Parent = items.MainFrame,
		Pos = UDim2.fromOffset(profile.RailWidth + profile.SidebarWidth, 90),
		Size = UDim2.fromOffset(profile.ContentWidth, profile.ContentHeight),
		Transparency = 1,
		Clips = true,
		Z = 2
	})
	items.Title = newLabel({
		Parent = items.Sidebar,
		Text = window.Name,
		TextSize = 20,
		Font = umbrella.TitleFont,
		Pos = UDim2.fromOffset(15, 14),
		Size = UDim2.new(1, -30, 0, 28),
		Color = "TextBright",
		Z = 3
	})
	items.Search = newTextBox({
		Parent = items.Sidebar,
		Placeholder = "Search",
		Pos = UDim2.fromOffset(12, 52),
		Size = UDim2.new(1, -24, 0, 30),
		Color = "Element",
		Round = 6,
		Z = 3
	})
	items.SettingsButton = newIconButton(items.MainFrame, "gear", UDim2.fromOffset(profile.Width - 50, 15), UDim2.fromOffset(35, 35), 4)
	items.CloseButton = newIconButton(items.MainFrame, "xmark", UDim2.fromOffset(profile.Width - 50, 55), UDim2.fromOffset(35, 35), 4)
	items.TabInfo = newLabel({
		Parent = items.MainFrame,
		Text = "",
		TextSize = 15,
		Pos = UDim2.fromOffset(225, 60),
		Size = UDim2.fromOffset(240, 18),
		Color = "DimText",
		Z = 3
	})
	items.SubInfo = newLabel({
		Parent = items.MainFrame,
		Text = "",
		TextSize = 15,
		Pos = UDim2.fromOffset(300, 60),
		Size = UDim2.fromOffset(240, 18),
		Color = "DimText",
		Z = 3
	})
	items.MobileButton = newIconButton(umbrella.Holder, "menu", UDim2.new(0, 15, 0, 15), UDim2.fromOffset(44, 44), 95)
	items.MobileButton.Visible = touchDevice
	items.MobileButton.MouseButton1Click:Connect(function()
		window.SidebarVisible = not window.SidebarVisible
		window:ApplyResponsive()
	end)
	items.SettingsButton.MouseButton1Down:Connect(function()
		if window.SettingsTab then
			window.SettingsTab:Select()
		end
	end)
	items.CloseButton.MouseButton1Down:Connect(function()
		window:SetOpen(false)
	end)
	table.insert(umbrella.Windows, window)

	window.Center = function()
		items.MainFrame.Position = UDim2.new(0.5, 0, 0.5, 0)
	end
	window.SetOpen = function(self, open)
		window.IsOpen = open
		items.MainFrame.Visible = open
		umbrella.CloseAllPopups()
	end
	window.UpdateHeader = function()
		items.TabInfo.Text = window.SelectedTab and window.SelectedTab.Name or ""
		items.SubInfo.Text = window.CurrentSub and window.CurrentSub.Name or ""
	end
	window.ApplyResponsive = function(self, newProfile)
		profile = newProfile or umbrella.GetDeviceProfile()
		if window.SidebarVisible == nil then
			window.SidebarVisible = not profile.Compact
		end
		local sidebarWidth = window.SidebarVisible and profile.SidebarWidth or 0
		profile.ContentWidth = profile.Width - profile.RailWidth - sidebarWidth
		profile.ContentHeight = profile.Height - 90
		window.HeaderX = profile.RailWidth + sidebarWidth + 15
		items.MainFrame.Size = UDim2.fromOffset(profile.Width, profile.Height)
		items.Rail.Size = UDim2.new(0, profile.RailWidth, 1, 0)
		items.Sidebar.Position = UDim2.fromOffset(profile.RailWidth, 0)
		items.Sidebar.Size = UDim2.new(0, profile.SidebarWidth, 1, 0)
		items.Sidebar.Visible = window.SidebarVisible
		items.ContentArea.Position = UDim2.fromOffset(profile.RailWidth + sidebarWidth, 90)
		items.ContentArea.Size = UDim2.fromOffset(profile.ContentWidth, profile.ContentHeight)
		items.SettingsButton.Position = UDim2.fromOffset(profile.Width - 50, 15)
		items.CloseButton.Position = UDim2.fromOffset(profile.Width - 50, 55)
		items.TabInfo.Position = UDim2.fromOffset(window.HeaderX, 60)
		items.TabInfo.Size = UDim2.fromOffset(math.max(60, math.min(240, profile.Width - window.HeaderX - 20)), 18)
		items.SubInfo.Position = UDim2.fromOffset(window.HeaderX + 75, 60)
		items.SubInfo.Size = UDim2.fromOffset(math.max(60, math.min(240, profile.Width - window.HeaderX - 20)), 18)
		for _, tab in window.Tabs do
			for _, sub in tab.SubSections do
				if sub.ApplyResponsive then
					sub:ApplyResponsive()
				end
			end
		end
		window:Center()
	end

	window.Tab = function(self, tabOptions)
		tabOptions = tabOptions or {}
		local tab = {
			Name = tabOptions.Name or "Tab",
			Icon = tabOptions.Icon or "box",
			Window = window,
			SubSections = {},
			Current = nil,
			Selected = false
		}
		local index = window.TabCount
		window.TabCount += 1
		tab.RailButton = newIconButton(items.Rail, tab.Icon, UDim2.fromOffset(0, 12 + index * 42), UDim2.new(1, 0, 0, 34), 4)
		tab.SidebarButton = newButton({
			Parent = items.Sidebar,
			Text = tab.Name,
			Pos = UDim2.fromOffset(8, 100 + index * 36),
			Size = UDim2.new(1, -16, 0, 31),
			Color = "Selected",
			Round = 6,
			Z = 3
		})
		tab.SidebarButton.TextXAlignment = Enum.TextXAlignment.Left
		tab.SidebarButton.TextColor3 = umbrella.Theme.DimText
		tab.Select = function()
			if window.SelectedTab == tab then
				return
			end
			if window.SelectedTab then
				window.SelectedTab.SidebarButton.TextColor3 = umbrella.Theme.DimText
				window.SelectedTab.RailButton.BackgroundColor3 = umbrella.Theme.Selected
			end
			window.SelectedTab = tab
			tab.SidebarButton.TextColor3 = umbrella.Theme.TextBright
			tab.RailButton.BackgroundColor3 = umbrella.Theme.Accent
			tab:ShowSub(tab.Current or tab.SubSections[1], true)
		end
		tab.RailButton.MouseButton1Down:Connect(tab.Select)
		tab.SidebarButton.MouseButton1Down:Connect(tab.Select)
		tab.ShowSub = function(self, sub, force)
			if not sub then
				return
			end
			if window.CurrentSub and window.CurrentSub ~= sub then
				window.CurrentSub:Hide()
			end
			tab.Current = sub
			window.CurrentSub = sub
			sub:Show()
			window:UpdateHeader()
		end
		tab.SubSection = function(self, subOptions)
			subOptions = type(subOptions) == "string" and { Name = subOptions } or subOptions or {}
			local sub = {
				Name = subOptions.Name or "Main",
				Tab = tab,
				Window = window,
				Active = false,
				OneColumn = subOptions.OneColumn ~= nil and subOptions.OneColumn or umbrella.Compact,
				UserOneColumn = subOptions.OneColumn,
				Sections = {},
				Columns = {}
			}
			sub.Content = newFrame({
				Parent = items.ContentArea,
				Size = UDim2.new(1, 0, 1, 0),
				Transparency = 1,
				Visible = false,
				Z = 2
			})
			local function makeColumn()
				return newScroll({
					Parent = sub.Content,
					Size = UDim2.new(),
					Z = 2
				})
			end
			sub.Columns[1] = {
				Scroll = makeColumn(),
				Sections = {}
			}
			sub.ApplyResponsive = function()
				sub.OneColumn = sub.UserOneColumn ~= nil and sub.UserOneColumn or umbrella.Compact
				local contentWidth = profile.ContentWidth
				local contentHeight = profile.ContentHeight
				local half = math.floor(contentWidth / 2)
				if not sub.OneColumn and not sub.Columns[2] then
					sub.Columns[2] = {
						Scroll = makeColumn(),
						Sections = {}
					}
				end
				local allSections = {}
				for _, column in sub.Columns do
					for _, section in column.Sections do
						table.insert(allSections, section)
					end
				end
				sub.Columns[1].Sections = {}
				if sub.Columns[2] then
					sub.Columns[2].Sections = {}
				end
				for _, section in allSections do
					local target = not sub.OneColumn and section.Side == "Right" and sub.Columns[2] or sub.Columns[1]
					table.insert(target.Sections, section)
					section.Label.Parent = target.Scroll
					section.Frame.Parent = target.Scroll
					section.Label.Size = UDim2.fromOffset((sub.OneColumn and contentWidth - 30 or half - 22) - 4, 19)
					section.Frame.Size = UDim2.fromOffset(sub.OneColumn and contentWidth - 30 or half - 22, section.NextY or 0)
				end
				if sub.OneColumn then
					sub.Columns[2] = nil
				end
				for index, column in sub.Columns do
					column.Scroll.Position = UDim2.fromOffset(index == 1 and 0 or half, 0)
					column.Scroll.Size = UDim2.fromOffset(sub.OneColumn and contentWidth or half, contentHeight)
					local y = 6
					for _, section in column.Sections do
						section.Label.Position = UDim2.fromOffset(13, y)
						section.Frame.Position = UDim2.fromOffset(11, y + 25)
						y += 25 + (section.NextY or 0) + 16
					end
					column.Scroll.CanvasSize = UDim2.fromOffset(0, y + 10)
				end
			end
			sub.Show = function()
				sub.Active = true
				sub.Content.Visible = true
				sub:ApplyResponsive()
			end
			sub.Hide = function()
				sub.Active = false
				sub.Content.Visible = false
			end
			sub.Section = function(self, sectionOptions)
				sectionOptions = sectionOptions or {}
				local section = setmetatable({
					SubSection = sub,
					NameText = sectionOptions.Name or "Section",
					Side = sectionOptions.Side or "Left",
					Rows = {},
					NextY = 0
				}, umbrella)
				section.Label = newLabel({
					Parent = sub.Columns[1].Scroll,
					Text = section.NameText,
					TextSize = 15,
					Size = UDim2.fromOffset(200, 19),
					Color = "DimText",
					Z = 3
				})
				section.Frame = newFrame({
					Parent = sub.Columns[1].Scroll,
					Pos = UDim2.fromOffset(11, 25),
					Size = UDim2.fromOffset(200, 0),
					Color = "Section",
					Round = 10,
					Z = 3
				})
				section.AddRow = function(self, height)
					local row = newFrame({
						Parent = section.Frame,
						Pos = UDim2.fromOffset(0, section.NextY),
						Size = UDim2.new(1, 0, 0, height),
						Transparency = 1,
						Z = 4
					})
					section.NextY += height
					section.Frame.Size = UDim2.fromOffset(section.Frame.Size.X.Offset, section.NextY)
					table.insert(section.Rows, row)
					sub:ApplyResponsive()
					return row
				end
				table.insert(sub.Sections, section)
				sub:ApplyResponsive()
				return section
			end
			table.insert(tab.SubSections, sub)
			if window.SelectedTab == tab and (subOptions.Default or not window.CurrentSub) then
				tab:ShowSub(sub, true)
			end
			return sub
		end
		tab.Section = function(self, sectionOptions)
			local sub = tab.DefaultSub or tab.SubSections[1]
			if not sub then
				sub = tab:SubSection("Main")
			end
			tab.DefaultSub = sub
			return sub:Section(sectionOptions)
		end
		if tab.Name:lower() == "settings" then
			window.SettingsTab = tab
		end
		table.insert(window.Tabs, tab)
		if not window.SelectedTab then
			tab:Select()
		end
		return tab
	end
	window:ApplyResponsive(profile)
	window:UpdateHeader()
	return window
end

local function addToggle(section, options)
	options = options or {}
	local row = section:AddRow(38)
	local label = newLabel({
		Parent = row,
		Text = options.Name or "Toggle",
		Pos = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -75, 1, 0),
		Color = "DimText",
		Truncate = true,
		Z = 5
	})
	local button = newButton({
		Parent = row,
		Text = "",
		Pos = UDim2.new(1, -52, 0.5, -10),
		Size = UDim2.fromOffset(38, 20),
		Color = "ElementAlt",
		Round = 50,
		Z = 6
	})
	local knob = newFrame({
		Parent = button,
		Pos = UDim2.fromOffset(2, 2),
		Size = UDim2.fromOffset(16, 16),
		Color = "Accent",
		Round = 50,
		Z = 7
	})
	local toggle = {
		Value = options.Default or false
	}
	toggle.Set = function(self, value, instant)
		toggle.Value = value and true or false
		if options.Flag then
			umbrella.Flags[options.Flag] = toggle.Value
		end
		button.BackgroundColor3 = toggle.Value and umbrella.Theme.Accent or umbrella.Theme.ElementAlt
		knob.Position = toggle.Value and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2)
		label.TextColor3 = toggle.Value and umbrella.Theme.Text or umbrella.Theme.DimText
		safeCall(options.Callback, toggle.Value)
	end
	button.MouseButton1Down:Connect(function()
		toggle:Set(not toggle.Value)
	end)
	toggle.Keybind = function(self, keyOptions)
		return addKeybind(section, toggle, keyOptions)
	end
	toggle:Set(toggle.Value, true)
	return toggle
end

local function addSlider(section, options)
	options = options or {}
	local minimum = options.Min or 0
	local maximum = options.Max or 100
	local step = options.Float or 1
	local suffix = options.Suffix or ""
	local row = section:AddRow(54)
	newLabel({
		Parent = row,
		Text = options.Name or "Slider",
		Pos = UDim2.fromOffset(15, 4),
		Size = UDim2.new(1, -130, 0, 17),
		Color = "DimText",
		Z = 5
	})
	local valueLabel = newLabel({
		Parent = row,
		Text = "",
		Pos = UDim2.new(1, -115, 0, 4),
		Size = UDim2.fromOffset(100, 17),
		Align = Enum.TextXAlignment.Right,
		Color = "DimText",
		Z = 5
	})
	local track = newButton({
		Parent = row,
		Text = "",
		Pos = UDim2.fromOffset(15, 30),
		Size = UDim2.new(1, -30, 0, 8),
		Color = "ElementAlt",
		Round = 50,
		Z = 5
	})
	local fill = newFrame({
		Parent = track,
		Size = UDim2.new(0, 0, 1, 0),
		Color = "Accent",
		Round = 50,
		Z = 6
	})
	local slider = {
		Value = options.Default or minimum
	}
	local function snap(value)
		return math.clamp(math.floor(value / step + 0.5) * step, minimum, maximum)
	end
	slider.Set = function(self, value, instant)
		local rounded = snap(value)
		slider.Value = rounded
		if options.Flag then
			umbrella.Flags[options.Flag] = rounded
		end
		local fraction = (rounded - minimum) / math.max(maximum - minimum, 0.0001)
		fill.Size = UDim2.new(fraction, 0, 1, 0)
		valueLabel.Text = tostring(rounded) .. suffix
		safeCall(options.Callback, rounded)
	end
	local dragging = false
	local function update(input)
		local fraction = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		slider:Set(minimum + (maximum - minimum) * fraction)
	end
	track.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			update(input)
		end
	end)
	connect(userInput.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input)
		end
	end)
	connect(userInput.InputEnded, function(input)
		if isPress(input) then
			dragging = false
		end
	end)
	slider:Set(slider.Value, true)
	return slider
end

local function addRangeSlider(section, options)
	options = options or {}
	local minimum = options.Min or 0
	local maximum = options.Max or 100
	local step = options.Float or 1
	local suffix = options.Suffix or ""
	local minGap = options.MinGap or 0
	local row = section:AddRow(54)
	newLabel({
		Parent = row,
		Text = options.Name or "Range",
		Pos = UDim2.fromOffset(15, 4),
		Size = UDim2.new(1, -160, 0, 17),
		Color = "DimText",
		Z = 5
	})
	local valueLabel = newLabel({
		Parent = row,
		Text = "",
		Pos = UDim2.new(1, -145, 0, 4),
		Size = UDim2.fromOffset(130, 17),
		Align = Enum.TextXAlignment.Right,
		Color = "DimText",
		Z = 5
	})
	local track = newButton({
		Parent = row,
		Text = "",
		Pos = UDim2.fromOffset(15, 30),
		Size = UDim2.new(1, -30, 0, 8),
		Color = "ElementAlt",
		Round = 50,
		Z = 5
	})
	local fill = newFrame({
		Parent = track,
		Size = UDim2.new(0, 0, 1, 0),
		Color = "Accent",
		Round = 50,
		Z = 6
	})
	local range = {
		Min = options.DefaultMin or minimum,
		Max = options.DefaultMax or maximum
	}
	local active = "Max"
	local function snap(value)
		return math.clamp(math.floor(value / step + 0.5) * step, minimum, maximum)
	end
	local function resolve(low, high, changed)
		local min = snap(low)
		local max = snap(high)
		if max - min < minGap then
			if changed == "Min" then
				min = math.max(minimum, max - minGap)
			else
				max = math.min(maximum, min + minGap)
			end
		end
		if max < min then
			min, max = max, min
		end
		return min, max
	end
	range.Set = function(self, low, high, instant, changed)
		local min, max = resolve(low, high, changed)
		range.Min, range.Max = min, max
		if options.Flag then
			umbrella.Flags[options.Flag] = { Min = min, Max = max }
		end
		local left = (min - minimum) / math.max(maximum - minimum, 0.0001)
		local right = (max - minimum) / math.max(maximum - minimum, 0.0001)
		fill.Position = UDim2.new(left, 0, 0, 0)
		fill.Size = UDim2.new(math.max(right - left, 0.01), 0, 1, 0)
		valueLabel.Text = tostring(min) .. suffix .. " - " .. tostring(max) .. suffix
		safeCall(options.Callback, min, max)
	end
	local dragging = false
	local function update(input)
		local fraction = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local value = minimum + (maximum - minimum) * fraction
		if active == "Min" then
			range:Set(value, range.Max, false, active)
		else
			range:Set(range.Min, value, false, active)
		end
	end
	track.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging = true
			local fraction = math.clamp((input.Position.X - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			active = fraction < (range.Min + range.Max - 2 * minimum) / (2 * math.max(maximum - minimum, 0.0001)) and "Min" or "Max"
			update(input)
		end
	end)
	connect(userInput.InputChanged, function(input)
		if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			update(input)
		end
	end)
	connect(userInput.InputEnded, function(input)
		if isPress(input) then
			dragging = false
		end
	end)
	range:Set(range.Min, range.Max, true)
	return range
end

local function addDropdown(section, options)
	options = options or {}
	local multi = options.Multi or options.MultiSelect or false
	local row = section:AddRow(44)
	newLabel({
		Parent = row,
		Text = options.Name or "Dropdown",
		Pos = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -30, 0, 17),
		Color = "DimText",
		Z = 5
	})
	local box = newButton({
		Parent = row,
		Text = "None",
		Pos = UDim2.fromOffset(15, 22),
		Size = UDim2.new(1, -30, 0, 30),
		Color = "Element",
		Round = 6,
		Z = 5
	})
	local popup = newFrame({
		Parent = umbrella.Holder,
		Size = UDim2.fromOffset(180, 0),
		Color = "Popup",
		Round = 6,
		Clips = true,
		Visible = false,
		Z = 100
	})
	stroke(popup, umbrella.Theme.PopupBorder, 1)
	local dropdown = {
		Value = multi and {} or nil,
		Multi = multi,
		Popup = popup
	}
	local function updateText()
		if multi then
			local values = {}
			for _, option in ipairs(dropdown.Options or {}) do
				if option.Selected then
					table.insert(values, tostring(option.Value))
				end
			end
			dropdown.Value = values
			box.Text = #values > 0 and table.concat(values, ", ") or "None"
		else
			box.Text = dropdown.Value ~= nil and tostring(dropdown.Value) or "None"
		end
		if options.Flag then
			umbrella.Flags[options.Flag] = dropdown.Value
		end
	end
	local function close()
		popup.Visible = false
	end
	local function open()
		popup.Position = UDim2.fromOffset(box.AbsolutePosition.X, box.AbsolutePosition.Y + box.AbsoluteSize.Y + 4)
		popup.Size = UDim2.fromOffset(box.AbsoluteSize.X, math.min(180, #(dropdown.Options or {}) * 30))
		popup.Visible = true
	end
	dropdown.Set = function(self, value, silent)
		if multi then
			local wanted = {}
			if type(value) == "table" then
				for _, item in ipairs(value) do
					wanted[tostring(item)] = true
				end
			end
			for _, option in ipairs(dropdown.Options or {}) do
				option.Selected = wanted[tostring(option.Value)] == true
				option.Button.BackgroundColor3 = option.Selected and umbrella.Theme.Accent or umbrella.Theme.Element
			end
		else
			dropdown.Value = nil
			for _, option in ipairs(dropdown.Options or {}) do
				option.Selected = tostring(option.Value) == tostring(value)
				option.Button.BackgroundColor3 = option.Selected and umbrella.Theme.Accent or umbrella.Theme.Element
				if option.Selected then
					dropdown.Value = option.Value
				end
			end
		end
		updateText()
		if not silent then
			safeCall(options.Callback, dropdown.Value)
		end
	end
	dropdown.Refresh = function(self, values)
		for _, child in ipairs(popup:GetChildren()) do
			if child:IsA("TextButton") then
				child:Destroy()
			end
		end
		dropdown.Options = {}
		for index, value in ipairs(values or {}) do
			local option = {
				Value = value,
				Selected = false
			}
			option.Button = newButton({
				Parent = popup,
				Text = tostring(value),
				Pos = UDim2.fromOffset(0, (index - 1) * 30),
				Size = UDim2.new(1, 0, 0, 30),
				Color = "Element",
				Z = 101
			})
			option.Button.MouseButton1Down:Connect(function()
				if multi then
					option.Selected = not option.Selected
					dropdown:Set(dropdown.Value)
				else
					dropdown:Set(option.Value)
					close()
				end
			end)
			table.insert(dropdown.Options, option)
		end
		updateText()
	end
	box.MouseButton1Down:Connect(function()
		if popup.Visible then
			close()
		else
			umbrella.CloseAllPopups()
			table.insert(umbrella.OpenFrames, popup)
			open()
		end
	end)
	dropdown:Refresh(options.Options or {})
	if options.Default ~= nil then
		dropdown:Set(options.Default, true)
	else
		updateText()
	end
	return dropdown
end

local function addTextbox(section, options)
	options = options or {}
	local inputs = options.Inputs or {{
		Placeholder = options.Placeholder,
		Default = options.Default,
		Flag = options.Flag
	}}
	local row = section:AddRow(options.Name and 58 or 40)
	if options.Name then
		newLabel({
			Parent = row,
			Text = options.Name,
			Pos = UDim2.fromOffset(15, 4),
			Size = UDim2.new(1, -30, 0, 17),
			Color = "DimText",
			Z = 5
		})
	end
	local textbox = { Values = {} }
	local boxes = {}
	local function fire()
		safeCall(options.Callback, table.unpack(textbox.Values, 1, #inputs))
	end
	for index, inputOptions in ipairs(inputs) do
		local box = newTextBox({
			Parent = row,
			Placeholder = inputOptions.Placeholder,
			Default = inputOptions.Default,
			Pos = UDim2.fromOffset(15 + (index - 1) * 8, options.Name and 27 or 5),
			Size = UDim2.new(1 / #inputs, -30, 0, 30),
			Color = "Element",
			Round = 6,
			Z = 5
		})
		boxes[index] = box
		textbox.Values[index] = inputOptions.Default or ""
		box.FocusLost:Connect(function()
			textbox.Values[index] = box.Text
			if inputOptions.Flag then
				umbrella.Flags[inputOptions.Flag] = box.Text
			end
			fire()
		end)
	end
	textbox.Set = function(self, value)
		for index, box in ipairs(boxes) do
			local item = type(value) == "table" and value[index] or value
			box.Text = tostring(item or "")
			textbox.Values[index] = box.Text
		end
		fire()
	end
	return textbox
end

local function addButton(section, options)
	options = options or {}
	local row = section:AddRow(40)
	local button = newButton({
		Parent = row,
		Text = options.Name or "Button",
		Pos = UDim2.fromOffset(15, 5),
		Size = UDim2.new(1, -30, 0, 30),
		Color = "Element",
		Round = 6,
		Z = 5
	})
	local object = {}
	object.Press = function()
		safeCall(options.Callback)
	end
	object.SetText = function(self, text)
		button.Text = text
	end
	button.MouseButton1Down:Connect(object.Press)
	return object
end

local function colorHex(color)
	return string.format("%02x%02x%02x", math.floor(color.R * 255 + 0.5), math.floor(color.G * 255 + 0.5), math.floor(color.B * 255 + 0.5))
end

local function parseColor(text)
	local value = tostring(text or ""):gsub("#", "")
	if #value ~= 6 then
		return nil
	end
	local r = tonumber(value:sub(1, 2), 16)
	local g = tonumber(value:sub(3, 4), 16)
	local b = tonumber(value:sub(5, 6), 16)
	if not r or not g or not b then
		return nil
	end
	return Color3.fromRGB(r, g, b)
end

local function addColorpicker(section, options)
	options = options or {}
	local row = section:AddRow(38)
	newLabel({
		Parent = row,
		Text = options.Name or "Color",
		Pos = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -80, 1, 0),
		Color = "DimText",
		Z = 5
	})
	local dot = newFrame({
		Parent = row,
		Pos = UDim2.new(1, -35, 0.5, -8),
		Size = UDim2.fromOffset(16, 16),
		Color = "Accent",
		Round = 50,
		Z = 5
	})
	local popup = newFrame({
		Parent = umbrella.Holder,
		Size = UDim2.fromOffset(190, 150),
		Color = "Popup",
		Round = 6,
		Visible = false,
		Z = 100
	})
	stroke(popup, umbrella.Theme.PopupBorder, 1)
	local picker = {
		Value = options.Default or umbrella.Theme.Accent,
		Alpha = options.Alpha or 0,
		Popup = popup
	}
	local hex = newTextBox({
		Parent = popup,
		Placeholder = "Hex",
		Pos = UDim2.fromOffset(10, 112),
		Size = UDim2.new(1, -20, 0, 28),
		Color = "Element",
		Round = 6,
		Z = 101
	})
	picker.Set = function(self, color, alpha, silent)
		picker.Value = color
		picker.Alpha = alpha or 0
		dot.BackgroundColor3 = color
		hex.Text = colorHex(color)
		if options.Flag then
			umbrella.Flags[options.Flag] = {
				__color = colorHex(color),
				__alpha = picker.Alpha
			}
		end
		if not silent then
			safeCall(options.Callback, color, picker.Alpha)
		end
	end
	local swatches = {
		Color3.fromRGB(239, 59, 59),
		Color3.fromRGB(245, 93, 97),
		Color3.fromRGB(64, 156, 255),
		Color3.fromRGB(60, 220, 140),
		Color3.fromRGB(240, 180, 60),
		Color3.fromRGB(224, 94, 142),
		Color3.fromRGB(134, 134, 255),
		Color3.fromRGB(245, 245, 245)
	}
	for index, color in ipairs(swatches) do
		local swatch = newButton({
			Parent = popup,
			Text = "",
			Pos = UDim2.fromOffset(10 + ((index - 1) % 4) * 44, 10 + math.floor((index - 1) / 4) * 44),
			Size = UDim2.fromOffset(36, 36),
			RawColor = color,
			Round = 6,
			Z = 101
		})
		swatch.MouseButton1Down:Connect(function()
			picker:Set(color, picker.Alpha)
		end)
	end
	hex.FocusLost:Connect(function()
		local color = parseColor(hex.Text)
		if color then
			picker:Set(color, picker.Alpha)
		end
	end)
	local hit = newButton({
		Parent = row,
		Text = "",
		Pos = UDim2.new(1, -45, 0, 0),
		Size = UDim2.new(0, 45, 1, 0),
		Transparency = 1,
		Z = 6
	})
	hit.MouseButton1Down:Connect(function()
		popup.Position = UDim2.fromOffset(dot.AbsolutePosition.X - 170, dot.AbsolutePosition.Y + 24)
		popup.Visible = not popup.Visible
	end)
	picker:Set(picker.Value, picker.Alpha, true)
	return picker
end

local function addParagraph(section, options)
	options = options or {}
	local contentText = tostring(options.Content or "")
	local textWidth = math.max(120, section.Frame.AbsoluteSize.X - 30)
	local bounds = textService:GetTextBoundsAsync({
		Text = contentText,
		Font = umbrella.Font,
		Size = 13,
		Width = textWidth
	})
	local contentHeight = math.max(20, bounds.Y)
	local row = section:AddRow(28 + contentHeight + 8)
	local title = newLabel({
		Parent = row,
		Text = options.Title or "Paragraph",
		Pos = UDim2.fromOffset(15, 6),
		Size = UDim2.new(1, -30, 0, 17),
		Color = "Text",
		Z = 5
	})
	local content = newLabel({
		Parent = row,
		Text = contentText,
		TextSize = 13,
		Wrapped = true,
		Pos = UDim2.fromOffset(15, 27),
		Size = UDim2.new(1, -30, 0, contentHeight),
		Color = "DimText",
		YAlign = Enum.TextYAlignment.Top,
		Z = 5
	})
	return {
		SetTitle = function(self, text)
			title.Text = text
		end,
		SetContent = function(self, text)
			content.Text = tostring(text or "")
		end
	}
end

function addKeybind(section, toggle, options)
	options = options or {}
	local row = section:AddRow(38)
	newLabel({
		Parent = row,
		Text = options.Name or "Keybind",
		Pos = UDim2.fromOffset(15, 0),
		Size = UDim2.new(1, -100, 1, 0),
		Color = "DimText",
		Z = 5
	})
	local button = newButton({
		Parent = row,
		Text = "None",
		Pos = UDim2.new(1, -65, 0.5, -10),
		Size = UDim2.fromOffset(50, 20),
		Color = "ElementAlt",
		Round = 6,
		Z = 6
	})
	local bind = {
		Key = options.Default,
		Mode = options.Mode or "Toggle",
		Listening = false
	}
	bind.SetKey = function(self, key)
		bind.Key = key
		bind.Listening = false
		button.Text = keyName(key)
		if options.Flag then
			umbrella.Flags[options.Flag] = {
				Key = keyName(key),
				Mode = bind.Mode
			}
		end
	end
	bind.SetMode = function(self, mode)
		bind.Mode = mode
		if options.Flag then
			umbrella.Flags[options.Flag] = {
				Key = keyName(bind.Key),
				Mode = mode
			}
		end
	end
	button.MouseButton1Down:Connect(function()
		bind.Listening = true
		button.Text = "..."
	end)
	connect(userInput.InputBegan, function(input, processed)
		if bind.Listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				if input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.Backspace then
					bind:SetKey(nil)
				else
					bind:SetKey(input.KeyCode)
				end
			elseif input.UserInputType == Enum.UserInputType.MouseButton2 or input.UserInputType == Enum.UserInputType.MouseButton3 then
				bind:SetKey(input.UserInputType)
			end
			return
		end
		if processed or not bind.Key then
			return
		end
		local matches = input.KeyCode == bind.Key or input.UserInputType == bind.Key
		if not matches then
			return
		end
		if bind.Mode == "Hold" then
			if toggle then
				toggle:Set(true)
			end
			safeCall(options.Callback, true)
		elseif bind.Mode == "Always" then
			safeCall(options.Callback, true)
		else
			if toggle then
				toggle:Set(not toggle.Value)
			end
			safeCall(options.Callback, toggle and toggle.Value or true)
		end
	end)
	connect(userInput.InputEnded, function(input)
		if bind.Mode == "Hold" and (input.KeyCode == bind.Key or input.UserInputType == bind.Key) then
			if toggle then
				toggle:Set(false)
			end
			safeCall(options.Callback, false)
		end
	end)
	bind:SetKey(bind.Key)
	return bind
end

umbrella.Toggle = addToggle
umbrella.Slider = addSlider
umbrella.RangeSlider = addRangeSlider
umbrella.Dropdown = addDropdown
umbrella.Textbox = addTextbox
umbrella.Button = addButton
umbrella.Colorpicker = addColorpicker
umbrella.Paragraph = addParagraph
umbrella.Keybind = function(section, options)
	return addKeybind(section, nil, options)
end

umbrella.Unload = function()
	for _, connection in umbrella.Connections do
		connection:Disconnect()
	end
	for _, thread in umbrella.Threads do
		pcall(coroutine.close, thread)
	end
	if uiBlur then
		uiBlur:Destroy()
	end
	if blurEffect then
		if blurOwned then
			blurEffect:Destroy()
		elseif blurPrevious then
			blurEffect.Enabled = blurPrevious.Enabled
			blurEffect.Size = blurPrevious.Size
		end
	end
	if blurHost then
		blurHost:Destroy()
	end
	if umbrella.Holder then
		umbrella.Holder:Destroy()
	end
	if umbrella.UnusedHolder then
		umbrella.UnusedHolder:Destroy()
	end
	environment.Umbrella = nil
end

umbrella.Holder = create("ScreenGui", {
	Parent = holderParent,
	Name = "Umbrella",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Global
})
umbrella.UnusedHolder = create("ScreenGui", {
	Parent = holderParent,
	Name = "UmbrellaUnused",
	Enabled = false,
	ResetOnSpawn = false
})
umbrella.UIScale = create("UIScale", {
	Parent = umbrella.Holder,
	Scale = 1
})
umbrella.ApplyResponsive()
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), function()
	task.wait()
	umbrella.ApplyResponsive()
end)
environment.Umbrella = umbrella

return umbrella
