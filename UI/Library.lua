local tweenService = game:GetService("TweenService")
local userInput = game:GetService("UserInputService")
local runService = game:GetService("RunService")
local textService = game:GetService("TextService")
local lighting = game:GetService("Lighting")
local players = game:GetService("Players")
local httpService = game:GetService("HttpService")

local library = { version = "3.0.0" }
library.flags = {}
library.windows = {}
library.controls = {}
library.keybinds = {}
library.icons = {}
library.iconIds = {}
library.assets = { logo = "" }
library.logs = {}
library.logListeners = {}
library.settings = {
    scale = 100,
    animation = 120,
    blur = true,
    blurFactor = 0.55,
    theme = 1,
    customAccent = Color3.fromRGB(207, 54, 54),
    toggleKey = Enum.KeyCode.Insert,
    watermark = false,
    shadows = true,
}

local themes = {
    { name = "Umbrella", swatch = Color3.fromRGB(16, 17, 21), accent = Color3.fromRGB(207, 54, 54), tint = Vector3.new(1, 2, 6) },
    { name = "Light", swatch = Color3.fromRGB(230, 230, 230), accent = Color3.fromRGB(207, 54, 54), light = true },
    { name = "Crimson", swatch = Color3.fromRGB(18, 10, 10), accent = Color3.fromRGB(239, 59, 59) },
    { name = "Rose", swatch = Color3.fromRGB(14, 15, 22), accent = Color3.fromRGB(224, 94, 142), tint = Vector3.new(-1, 0, 6) },
    { name = "Mono", swatch = Color3.fromRGB(6, 6, 6), accent = Color3.fromRGB(118, 118, 118), tint = Vector3.new(-6, -6, -6) },
    { name = "Frost", swatch = Color3.fromRGB(14, 16, 20), accent = Color3.fromRGB(125, 158, 203), tint = Vector3.new(-1, 1, 5) },
}
library.themes = themes

local palette = {}
library.palette = palette

local themeBindings = setmetatable({}, { __mode = "k" })
local alphaBindings = setmetatable({}, { __mode = "k" })
local refreshCallbacks = {}

local function roundNumber(value)
    return math.floor(value + 0.5)
end

local function create(class, props, parent)
    local instance = Instance.new(class)
    for key, value in pairs(props or {}) do
        instance[key] = value
    end
    if parent then
        local ok = pcall(function()
            instance.Parent = parent
        end)
        if not ok then
            pcall(function()
                instance.Parent = players.LocalPlayer:WaitForChild("PlayerGui")
            end)
        end
    end
    return instance
end

local function tween(instance, goal, duration, style, direction)
    local factor = math.clamp(library.settings.animation / 100, 0.1, 2.5)
    local info = TweenInfo.new(math.max(0.01, (duration or 0.14) * factor), style or Enum.EasingStyle.Quad, direction or Enum.EasingDirection.Out)
    local animation = tweenService:Create(instance, info, goal)
    animation:Play()
    return animation
end

local function flagName(name)
    name = tostring(name or "flag"):gsub("%s+", "_")
    return (name:gsub("[^%w_]", ""))
end

local function truncate(text, length)
    if #text <= length then
        return text
    end
    return text:sub(1, length - 1) .. "..."
end

local function copyTable(source)
    local out = {}
    for key, value in pairs(source) do
        out[key] = value
    end
    return out
end

local fontCache = {}
local function applyFont(instance, weight)
    weight = weight or "Regular"
    local cached = fontCache[weight]
    if cached == nil then
        local ok, font = pcall(function()
            return Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight[weight], Enum.FontStyle.Normal)
        end)
        if ok and font then
            cached = font
        else
            cached = string.find(tostring(weight), "Bold") and Enum.Font.GothamBold or Enum.Font.Gotham
        end
        fontCache[weight] = cached
    end
    if typeof(cached) == "EnumItem" then
        instance.Font = cached
    else
        local ok = pcall(function()
            instance.FontFace = cached
        end)
        if not ok then
            instance.Font = Enum.Font.Gotham
        end
    end
end

local function buildPalette(themeIndex)
    local theme = themes[themeIndex]
    local accent = theme and theme.accent or library.settings.customAccent
    local out = { accent = accent, white = Color3.fromRGB(255, 255, 255) }
    local function tint(red, green, blue)
        local offset = (theme and theme.tint) or Vector3.new(0, 0, 0)
        return Color3.fromRGB(math.clamp(red + offset.X, 0, 255), math.clamp(green + offset.Y, 0, 255), math.clamp(blue + offset.Z, 0, 255))
    end

    if theme and theme.light then
        out.rail = Color3.fromRGB(232, 232, 235)
        out.side = Color3.fromRGB(238, 238, 240)
        out.content = Color3.fromRGB(226, 226, 230)
        out.border = Color3.fromRGB(214, 214, 219)
        out.border2 = Color3.fromRGB(218, 218, 222)
        out.outer = Color3.fromRGB(205, 205, 210)
        out.card = Color3.fromRGB(247, 247, 248)
        out.cardBorder = Color3.fromRGB(218, 218, 222)
        out.separator = Color3.fromRGB(230, 230, 233)
        out.select = Color3.fromRGB(222, 226, 230)
        out.combo = Color3.fromRGB(234, 235, 238)
        out.comboHover = Color3.fromRGB(224, 226, 230)
        out.text = Color3.fromRGB(78, 78, 82)
        out.textBright = Color3.fromRGB(18, 18, 20)
        out.title = Color3.fromRGB(120, 120, 126)
        out.sideText = Color3.fromRGB(92, 95, 105)
        out.icon = Color3.fromRGB(70, 72, 82)
        out.crumb = Color3.fromRGB(140, 145, 155)
        out.headerIcon = Color3.fromRGB(140, 140, 145)
        out.placeholder = Color3.fromRGB(140, 140, 145)
        out.iconOff = Color3.fromRGB(165, 165, 170)
        out.trackOff = Color3.fromRGB(222, 223, 227)
        out.knobOff = Color3.fromRGB(170, 170, 175)
        out.sliderBg = Color3.fromRGB(220, 222, 228)
        out.knob = Color3.fromRGB(255, 255, 255)
        out.popup = Color3.fromRGB(250, 250, 251)
        out.popupBorder = Color3.fromRGB(214, 214, 218)
        out.popupSeparator = Color3.fromRGB(232, 232, 236)
        out.keyBox = Color3.fromRGB(226, 228, 233)
        out.keyText = Color3.fromRGB(60, 60, 64)
        out.windowBorder = Color3.fromRGB(210, 210, 214)
        out.searchBorder = Color3.fromRGB(222, 222, 226)
        out.logBg = Color3.fromRGB(240, 240, 242)
        out.light = true
    else
        out.rail = tint(16, 16, 17)
        out.side = tint(19, 19, 20)
        out.content = tint(9, 9, 9)
        out.border = tint(32, 32, 37)
        out.border2 = tint(26, 26, 29)
        out.outer = tint(30, 30, 34)
        out.card = tint(15, 15, 15)
        out.cardBorder = tint(26, 26, 26)
        out.separator = tint(27, 27, 30)
        out.select = tint(22, 28, 30)
        out.combo = tint(22, 25, 28)
        out.comboHover = tint(30, 33, 37)
        out.text = Color3.fromRGB(175, 175, 175)
        out.textBright = Color3.fromRGB(245, 245, 245)
        out.title = Color3.fromRGB(142, 142, 142)
        out.sideText = Color3.fromRGB(150, 153, 163)
        out.icon = Color3.fromRGB(204, 207, 221)
        out.crumb = Color3.fromRGB(84, 89, 100)
        out.headerIcon = Color3.fromRGB(109, 109, 109)
        out.placeholder = Color3.fromRGB(111, 111, 111)
        out.iconOff = Color3.fromRGB(102, 102, 102)
        out.trackOff = tint(23, 24, 27)
        out.knobOff = Color3.fromRGB(102, 102, 102)
        out.sliderBg = tint(35, 38, 45)
        out.knob = Color3.fromRGB(255, 255, 255)
        out.popup = tint(22, 22, 22)
        out.popupBorder = tint(38, 38, 38)
        out.popupSeparator = tint(31, 31, 33)
        out.keyBox = tint(36, 39, 44)
        out.keyText = Color3.fromRGB(172, 172, 172)
        out.windowBorder = tint(26, 26, 26)
        out.searchBorder = tint(23, 23, 23)
        out.logBg = tint(10, 10, 10)
        out.light = false
    end
    return out
end

local function bind(instance, property, role)
    themeBindings[instance] = { property, role }
    instance[property] = palette[role]
    return instance
end

local function bindAlpha(instance, property, role)
    alphaBindings[instance] = { property, role }
    instance[property] = 0
    return instance
end

local function roleAlpha(role)
    if not library.settings.blur then
        return 0
    end
    if role == "window" then
        return 0.1
    elseif role == "sidebar" then
        return 0.3
    elseif role == "card" then
        return 0.5
    end
    return 0
end

local function onRefresh(callback)
    refreshCallbacks[#refreshCallbacks + 1] = callback
end

local function refreshAll()
    for _, callback in ipairs(refreshCallbacks) do
        pcall(callback)
    end
end

local function corner(parent, radius)
    return create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function makeLabel(parent, props, weight)
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    local label = create("TextLabel", props, parent)
    applyFont(label, weight)
    return label
end

local function makeButton(parent, props)
    props.BackgroundTransparency = 1
    props.BorderSizePixel = 0
    props.AutoButtonColor = false
    props.Text = ""
    return create("TextButton", props, parent)
end


local function log(level, message)
    local line = string.format("[%s] %-5s %s", os.date("%H:%M:%S"), level, tostring(message))
    library.logs[#library.logs + 1] = line
    if #library.logs > 400 then
        table.remove(library.logs, 1)
    end
    for _, listener in ipairs(library.logListeners) do
        pcall(listener, line, level)
    end
    return line
end

function library:log(message)
    return log("INFO", message)
end

function library:logWarn(message)
    return log("WARN", message)
end

function library:logError(message)
    return log("ERROR", message)
end

local function describeError(err)
    return (tostring(err):gsub("\n.*", ""))
end

function library:safeCall(label, callback, ...)
    local ok, result = pcall(callback, ...)
    if ok then
        return result
    end
    log("ERROR", label .. " -> " .. describeError(result))
    if library.notify then
        pcall(library.notify, library, "Error: " .. label .. " (see log)", { icon = "triangle-alert" })
    end
    return nil
end

library:log("Umbrella UI v" .. library.version .. " initialising")

local assetRoot = "UmbrellaUI"
local assetBase = "https://cdn.jsdelivr.net/gh/Perp1xed/Umbrella@main/UI/Assets"
library.assetBase = assetBase

local iconList = {}
library.iconList = iconList

local function readFile(path)
    local ok, content = pcall(function()
        if readfile and isfile and isfile(path) then
            return readfile(path)
        end
    end)
    if ok and typeof(content) == "string" and #content > 0 then
        return content
    end
    return nil
end

local function assetId(path)
    local ok, id = pcall(function()
        return getcustomasset(path)
    end)
    if ok and type(id) == "string" and #id > 0 then
        return id
    end
    local ok2, id2 = pcall(function()
        return getsynasset(path)
    end)
    if ok2 and type(id2) == "string" and #id2 > 0 then
        return id2
    end
    return nil
end

local function ensureFolder(path)
    if isfolder and not isfolder(path) and makefolder then
        pcall(makefolder, path)
    end
end

local function registerIcon(name, id)
    if id and id ~= "" then
        library.icons[name] = id
        return id
    end
    return nil
end

local function localIconId(name)
    if not (isfile and isfile) then
        return nil
    end
    for _, ext in ipairs({ "png", "svg" }) do
        local path = assetRoot .. "/Icons/" .. name .. "." .. ext
        if isfile(path) then
            local id = assetId(path)
            if id then
                library.icons[name] = id
                return id
            end
        end
    end
    return nil
end

function library:setIcon(name, source)
    if tonumber(source) then
        source = "rbxassetid://" .. tostring(source)
    end
    library.iconIds[name] = source
    return registerIcon(name, source)
end

function library:getIcon(name)
    if not name then
        return nil
    end
    local id = library.icons[name] or library.iconIds[name]
    if id then
        library.icons[name] = id
        return id
    end
    if type(name) == "string" and string.find(name, "^rbxasset") then
        library.icons[name] = name
        return name
    end
    if name ~= "circle" and name ~= "circle-dot" then
        id = library.icons.__fallback
        if id then
            return id
        end
    end
    return nil
end

local function requestFunction()
    if syn and syn.request then
        return syn.request
    end
    if http and http.request then
        return http.request
    end
    if http_request then
        return http_request
    end
    if request then
        return request
    end
    return nil
end

local function httpRequest(url)
    local handler = requestFunction()
    if not handler then
        local okGet, body = pcall(function()
            return game:HttpGet(url)
        end)
        if okGet and type(body) == "string" and #body > 0 then
            return { StatusCode = 200, Body = body }
        end
        return nil
    end
    local ok, response = pcall(handler, { Url = url, Method = "GET" })
    if not ok then
        ok, response = pcall(function()
            return handler(url, { Method = "GET" })
        end)
    end
    if ok and type(response) == "table" then
        return response
    end
    return nil
end

local function decodeManifest(content)
    local ok, decoded = pcall(function()
        return httpService:JSONDecode(content)
    end)
    if ok and type(decoded) == "table" and type(decoded.icons) == "table" then
        iconList = decoded.icons
        library.iconList = iconList
        return true
    end
    return false
end

local function manifestNames()
    if #iconList > 0 then
        return iconList
    end
    local content = readFile(assetRoot .. "/icons.json")
    if content and decodeManifest(content) then
        return iconList
    end
    local response = httpRequest(library.assetBase .. "/icons.json")
    if response and response.StatusCode == 200 and response.Body then
        if decodeManifest(response.Body) and writefile then
            ensureFolder(assetRoot)
            pcall(writefile, assetRoot .. "/icons.json", response.Body)
        end
    end
    return iconList
end

local function loadIconFile(name)
    if library.icons[name] then
        return true
    end
    if library.iconIds[name] then
        return registerIcon(name, library.iconIds[name]) ~= nil
    end
    return localIconId(name) ~= nil
end

local function download(fileName, folder)
    if not writefile then
        return nil
    end
    local response = httpRequest(library.assetBase .. "/" .. folder .. "/" .. fileName .. ".png")
    if not response or response.StatusCode ~= 200 or not response.Body then
        return nil
    end
    local targetFolder = assetRoot .. "/" .. folder
    local targetPath = targetFolder .. "/" .. fileName .. ".png"
    ensureFolder(assetRoot)
    ensureFolder(targetFolder)
    if not pcall(writefile, targetPath, response.Body) then
        return nil
    end
    return assetId(targetPath)
end

local function canFetch()
    if requestFunction() then
        return true
    end
    local okGet, body = pcall(function()
        return game:HttpGet(library.assetBase .. "/icons.json")
    end)
    return okGet and type(body) == "string" and #body > 0
end

function library:loadAssets(base)
    if base then
        library.assetBase = base
    end
    local started = os.clock()
    local names = manifestNames()
    if #names == 0 then
        log("WARN", "assets: icon list is empty (no icons.json from disk or network)")
        return 0, 0
    end
    log("INFO", "assets: " .. #names .. " icons in manifest")
    local loaded, pending = 0, 0
    for _, name in ipairs(names) do
        if loadIconFile(name) then
            loaded = loaded + 1
        else
            pending = pending + 1
        end
    end
    for _, ext in ipairs({ "png", "svg" }) do
        local path = assetRoot .. "/Logo/logo." .. ext
        if not isfile or isfile(path) then
            local id = assetId(path)
            if id then
                library.assets.logo = id
                break
            end
        end
    end
    registerIcon("__fallback", library.icons.circle or library.icons["circle-dot"])
    log("INFO", string.format("assets: %d cached, %d to download (took %.0f ms)", loaded, pending, (os.clock() - started) * 1000))
    if pending > 0 then
        if not canFetch() then
            log("WARN", "assets: no request/http_request available and no local files - icons disabled")
        elseif not writefile then
            log("WARN", "assets: writefile is not available - icons cannot be downloaded")
        else
            task.spawn(function()
                local written, failed = 0, 0
                local clock = os.clock()
                for _, name in ipairs(names) do
                    if not library.icons[name] and not library.iconIds[name] then
                        local id = download(name, "Icons")
                        if id then
                            library.icons[name] = id
                            written = written + 1
                            if written % 8 == 0 then
                                refreshAll()
                            end
                        else
                            failed = failed + 1
                        end
                        task.wait(0.02)
                    end
                end
                local logoId = download("logo", "Logo")
                if logoId then
                    library.assets.logo = logoId
                end
                refreshAll()
                log(failed == 0 and "INFO" or "WARN", string.format("assets: downloaded %d, failed %d (%.1f s)", written, failed, os.clock() - clock))
            end)
        end
    else
        refreshAll()
    end
    return loaded, pending
end

local blurStrengths
do
    local ok, enum = pcall(function()
        return Enum.UIBlurStrength
    end)
    if ok and enum then
        local okLight, light = pcall(function()
            return enum.Light
        end)
        local okHeavy, heavy = pcall(function()
            return enum.Heavy
        end)
        if okLight and okHeavy and light and heavy then
            blurStrengths = { light = light, medium = enum.Medium, heavy = heavy }
        end
    end
end
library.blurStrengths = blurStrengths

local blurManager = { items = {}, fallbackEffect = nil, mode = "none" }
library.blurManager = blurManager

function blurManager:attach(host, strength, isActive)
    if not host then
        return nil
    end
    local record = { host = host, blur = nil, check = isActive }
    if blurStrengths then
        local ok, blur = pcall(function()
            return Instance.new("UIBlur")
        end)
        if ok and blur then
            blur.Name = "UmbrellaBlur"
            blur.Color = Color3.fromRGB(0, 0, 0)
            blur.Transparency = 0.25
            blur.Enabled = false
            local strengthName = type(strength) == "string" and strength or "medium"
            pcall(function()
                blur.Strength = blurStrengths[strengthName] or blurStrengths.medium
            end)
            pcall(function()
                blur.Parent = host
            end)
            record.blur = blur
            blurManager.mode = "uiblur"
        end
    end
    if not record.blur then
        blurManager.mode = "blureffect"
    end
    blurManager.items[#blurManager.items + 1] = record
    return record
end

function blurManager:detach(record)
    if not record then
        return
    end
    if record.blur then
        pcall(function()
            record.blur:Destroy()
        end)
    end
    for index, item in ipairs(blurManager.items) do
        if item == record then
            table.remove(blurManager.items, index)
            break
        end
    end
end

function blurManager:updateFallback(active)
    if not workspace.CurrentCamera then
        return
    end
    if active then
        if not blurManager.fallbackEffect or not blurManager.fallbackEffect.Parent then
            local existing = lighting:FindFirstChild("UmbrellaBlurEffect")
            if existing then
                blurManager.fallbackEffect = existing
            else
                local effect = Instance.new("BlurEffect")
                effect.Name = "UmbrellaBlurEffect"
                effect.Parent = lighting
                blurManager.fallbackEffect = effect
            end
        end
        blurManager.fallbackEffect.Enabled = true
        local strength = 6 + 20 * (library.settings.blurFactor or 0.5)
        tween(blurManager.fallbackEffect, { Size = strength }, 0.15)
    elseif blurManager.fallbackEffect then
        local effect = blurManager.fallbackEffect
        blurManager.fallbackEffect = nil
        tween(effect, { Size = 0 }, 0.15)
        task.delay(0.2, function()
            if effect then
                effect:Destroy()
            end
        end)
    end
end

function blurManager:update()
    local enabled = library.settings.blur == true
    local factor = math.clamp(library.settings.blurFactor or 0.5, 0.05, 1)
    local anyActive = false
    for _, record in ipairs(blurManager.items) do
        local blur = record.blur
        if blur then
            local active = false
            if enabled then
                if record.check then
                    local ok, result = pcall(record.check)
                    active = ok and result == true
                elseif record.host then
                    active = record.host.Parent ~= nil and record.host.Visible
                end
            end
            pcall(function()
                blur.Enabled = active
                if active and blurStrengths then
                    if factor < 0.34 then
                        blur.Strength = blurStrengths.light
                    elseif factor < 0.67 then
                        blur.Strength = blurStrengths.medium
                    else
                        blur.Strength = blurStrengths.heavy
                    end
                    blur.Transparency = math.clamp(0.55 - factor * 0.6, 0.05, 0.9)
                end
            end)
            if active then
                anyActive = true
            end
        end
    end
    if blurManager.mode == "blureffect" then
        blurManager:updateFallback(enabled and anyActive)
    end
end

local coreGui
do
    local ok, service = pcall(function()
        return game:GetService("CoreGui")
    end)
    if ok then
        coreGui = service
    end
end

local guiParent
local function safeGuiParent()
    if guiParent then
        return guiParent
    end
    local okHidden, hidden = pcall(function()
        if gethui then
            return gethui()
        end
    end)
    if okHidden and hidden then
        guiParent = hidden
        library:log("GUI parent: gethui()")
        return guiParent
    end
    if coreGui then
        local ok = pcall(function()
            local probe = Instance.new("Folder")
            probe.Parent = coreGui
            probe:Destroy()
        end)
        if ok then
            guiParent = coreGui
            library:log("GUI parent: CoreGui")
            return guiParent
        end
    end
    guiParent = players.LocalPlayer:WaitForChild("PlayerGui")
    library:log("GUI parent: PlayerGui")
    return guiParent
end

local guiCounter = 0
local function newScreenGui(name, layer)
    guiCounter = guiCounter + 1
    return create("ScreenGui", {
        Name = name .. "_" .. guiCounter,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = layer or (100 + guiCounter),
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = true,
    }, safeGuiParent())
end

local tooltipGui
local tooltipLabel
function library:tooltip(text, x, y)
    if not text or text == "" then
        if tooltipGui then
            tooltipGui.Enabled = false
        end
        return
    end
    if not tooltipGui then
        tooltipGui = newScreenGui("UmbrellaTooltip", 100000)
        local holder = create("Frame", {
            Name = "Tip",
            BackgroundColor3 = palette.popup,
            BorderSizePixel = 0,
            AutomaticSize = Enum.AutomaticSize.XY,
            Size = UDim2.new(0, 0, 0, 22),
        }, tooltipGui)
        corner(holder, 6)
        local stroke = create("UIStroke", { Color = palette.popupBorder, Thickness = 1 }, holder)
        create("UIPadding", {
            PaddingLeft = UDim.new(0, 8),
            PaddingRight = UDim.new(0, 8),
            PaddingTop = UDim.new(0, 3),
            PaddingBottom = UDim.new(0, 3),
        }, holder)
        tooltipLabel = makeLabel(holder, {
            Size = UDim2.new(0, 0, 0, 16),
            AutomaticSize = Enum.AutomaticSize.X,
            Text = "",
            TextSize = 13,
            TextColor3 = palette.textBright,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Regular")
        tooltipGui:SetAttribute("holder", holder)
        onRefresh(function()
            holder.BackgroundColor3 = palette.popup
            stroke.Color = palette.popupBorder
            tooltipLabel.TextColor3 = palette.textBright
        end)
    end
    local holder = tooltipGui:FindFirstChild("Tip")
    tooltipLabel.Text = text
    tooltipGui.Enabled = true
    holder.Position = UDim2.new(0, x + 14, 0, y - 28)
end

function library:hideTooltip()
    if tooltipGui then
        tooltipGui.Enabled = false
    end
end

local toasts
local function ensureToasts()
    if toasts and toasts.Parent then
        return toasts
    end
    toasts = newScreenGui("UmbrellaToasts", 99999)
    return toasts
end

function library:notify(text, options)
    options = options or {}
    local parent = options.parent or ensureToasts()
    local life = options.lifetime or 3.2
    local scale = library.settings.scale / 100
    local holder = create("Frame", {
        Name = "Toast",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20 * scale + 40, 1, -20 * scale),
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 0, 36 * scale),
        Visible = false,
    }, parent)
    local background = create("Frame", {
        Name = "Bg",
        BackgroundColor3 = palette.popup,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
    }, holder)
    corner(background, 12 * scale)
    create("UIStroke", { Color = palette.popupBorder, Thickness = 1 }, background)
    local bar = create("Frame", {
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 8 * scale),
        Size = UDim2.new(0, 2.5 * scale, 1, -16 * scale),
    }, background)
    corner(bar, 99)
    local iconId = library:getIcon(options.icon or "bell")
    create("ImageLabel", {
        BackgroundTransparency = 1,
        Image = iconId or "",
        ImageColor3 = palette.accent,
        Position = UDim2.new(0, 14 * scale, 0, 0.5, -7.5 * scale),
        Size = UDim2.new(0, 15 * scale, 0, 15 * scale),
        Visible = iconId ~= nil,
    }, background)
    local label = makeLabel(background, {
        Position = UDim2.new(0, 38 * scale, 0, 0),
        Size = UDim2.new(1, -52 * scale, 1, 0),
        Text = tostring(text),
        TextColor3 = palette.textBright,
        TextSize = 14 * scale,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutomaticSize = Enum.AutomaticSize.X,
    }, "Medium")
    local measured = textService:GetTextSize(tostring(text), 14 * scale, Enum.Font.Gotham, Vector2.new(400, 100))
    holder.Size = UDim2.new(0, measured.X + 66 * scale, 0, 36 * scale)
    holder.Visible = true
    tween(holder, { Position = UDim2.new(1, -20 * scale, 1, -20 * scale) }, 0.22)
    task.delay(life, function()
        if not holder.Parent then
            return
        end
        tween(holder, { Position = UDim2.new(1, 10, 1, -20 * scale) }, 0.18)
        task.delay(0.22, function()
            holder:Destroy()
        end)
    end)
    log("INFO", "notify: " .. tostring(text))
    return holder
end

local function makeDraggable(handle, target, getScale)
    local dragging, startInput, startPosition = false, nil, nil
    pcall(function()
        handle.Active = true
    end)
    handle.InputBegan:Connect(function(input)
        if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end
        dragging = true
        startInput = Vector2.new(input.Position.X, input.Position.Y)
        startPosition = target.Position
        local moveConnection
        moveConnection = userInput.InputChanged:Connect(function(changed)
            if not dragging then
                return
            end
            if changed.UserInputType ~= Enum.UserInputType.MouseMovement and changed.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            local delta = Vector2.new(changed.Position.X, changed.Position.Y) - startInput
            local scale = getScale and getScale() or 1
            if scale <= 0 then
                scale = 1
            end
            target.Position = UDim2.new(startPosition.X.Scale, startPosition.X.Offset + delta.X / scale, startPosition.Y.Scale, startPosition.Y.Offset + delta.Y / scale)
        end)
        local endConnection
        endConnection = userInput.InputEnded:Connect(function(ended)
            if ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch then
                dragging = false
                moveConnection:Disconnect()
                endConnection:Disconnect()
            end
        end)
    end)
end


local window = {}
window.__index = window
library.windowClass = window

local function refreshIconLabel(label)
    local name = label:GetAttribute("iconName")
    local visible = label:GetAttribute("iconVisible") ~= false
    local id = library:getIcon(name)
    label.Image = id or ""
    label.Visible = visible and id ~= nil
end

local function makeIcon(parent, name, size, color)
    local label = create("ImageLabel", {
        Name = "Icon",
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = color or palette.text,
        Size = UDim2.new(0, size, 0, size),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 2,
    }, parent)
    label:SetAttribute("iconName", name or "")
    label:SetAttribute("iconVisible", true)
    onRefresh(function()
        refreshIconLabel(label)
    end)
    refreshIconLabel(label)
    return label
end

function library:window(options)
    options = options or {}
    local self = setmetatable({}, window)
    self.id = options.id or ("window_" .. tostring(guiCounter + 1))
    self.title = options.title or ""
    self.tabs = {}
    self.activeTab = nil
    self.visible = false
    self.searchQuery = ""
    self.popups = {}

    local gui = newScreenGui("UmbrellaWindow", 100 + guiCounter)
    self.gui = gui
    gui.Enabled = false

    local root = create("Frame", {
        Name = "Root",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 838, 0, 559),
        ZIndex = 2,
    }, gui)
    self.root = root
    local scaleObject = create("UIScale", { Scale = 1 }, root)
    self.scaleObject = scaleObject

    local main = create("Frame", {
        Name = "Main",
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 838, 0, 559),
        ZIndex = 2,
        ClipsDescendants = false,
    }, root)
    self.main = main
    corner(main, 6)
    bind(main, "BackgroundColor3", "content")
    bindAlpha(main, "BackgroundTransparency", "window")
    bind(create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, main), "Color", "outer")

    local shadowHolder = create("Frame", {
        Name = "Shadow",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 1,
    }, main)
    for _, spec in ipairs({ { 5, 10, 0.86 }, { 11, 24, 0.92 }, { 18, 42, 0.96 } }) do
        local frame = create("Frame", {
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BackgroundTransparency = spec[3],
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Position = UDim2.new(0.5, 0, 0.5, spec[1]),
            Size = UDim2.new(1, spec[2], 1, spec[2]),
            ZIndex = 0,
        }, shadowHolder)
        corner(frame, 10)
    end
    local function updateShadow()
        shadowHolder.Visible = library.settings.shadows ~= false and not library.settings.blur
    end
    onRefresh(updateShadow)
    updateShadow()

    self.blurRecord = blurManager:attach(main, "medium", function()
        return self.visible == true
    end)

    local rail = create("Frame", {
        Name = "Rail",
        BackgroundTransparency = 0,
        Size = UDim2.new(0, 49, 1, 0),
        ZIndex = 3,
    }, main)
    corner(rail, 6)
    bind(rail, "BackgroundColor3", "rail")
    local railCover = create("Frame", {
        Name = "RailCover",
        BackgroundColor3 = palette.rail,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 42, 0, 1),
        Size = UDim2.new(0, 7, 1, -2),
        ZIndex = 3,
    }, rail)
    bind(railCover, "BackgroundColor3", "rail")
    local railLine = create("Frame", {
        Name = "RailLine",
        BorderSizePixel = 0,
        Position = UDim2.new(0, 48, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
        ZIndex = 4,
    }, rail)
    bind(railLine, "BackgroundColor3", "border")
    bindAlpha(rail, "BackgroundTransparency", "sidebar")

    local logoBadge = create("Frame", {
        Name = "LogoBadge",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 9.5, 0, 10),
        Size = UDim2.new(0, 26, 0, 26),
        ZIndex = 4,
    }, rail)
    local logoImage = create("ImageLabel", {
        Name = "Logo",
        BackgroundTransparency = 1,
        Image = "",
        Size = UDim2.new(0, 24, 0, 24),
        Position = UDim2.new(0, 0, 0, 0),
        ImageColor3 = Color3.fromRGB(255, 255, 255),
        ZIndex = 4,
    }, logoBadge)
    local logoDot = create("Frame", {
        Name = "LogoDot",
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 12, 0, 12),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        ZIndex = 4,
    }, logoBadge)
    corner(logoDot, 6)
    bind(logoDot, "BackgroundColor3", "accent")

    self.railButtons = {}
    local railButtons = self.railButtons
    local function addRailButton(tooltip, iconName, key)
        local index = #railButtons + 1
        local button = makeButton(rail, {
            Name = "RailButton" .. index,
            Position = UDim2.new(0, 6.5, 0, 64 + (index - 1) * 42),
            Size = UDim2.new(0, 36, 0, 32.5),
            ZIndex = 4,
        })
        local bg = create("Frame", {
            Name = "Bg",
            BackgroundColor3 = palette.select,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 4,
        }, button)
        corner(bg, 4)
        bind(bg, "BackgroundColor3", "select")
        local bar = create("Frame", {
            Name = "Bar",
            BackgroundColor3 = palette.accent,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, -4, 0.5, 0),
            Size = UDim2.new(0, 2, 0, 0),
            ZIndex = 5,
        }, button)
        corner(bar, 1)
        bind(bar, "BackgroundColor3", "accent")
        local icon = makeIcon(button, iconName, 16, palette.icon)
        icon.AnchorPoint = Vector2.new(0.5, 0.5)
        icon.Position = UDim2.new(0.5, 0, 0.5, 0)
        icon.ZIndex = 5
        local record = { button = button, bg = bg, bar = bar, icon = icon, active = false, tooltip = tooltip, key = key }
        railButtons[index] = record
        button.MouseEnter:Connect(function()
            if not record.active then
                tween(bg, { BackgroundTransparency = 0.55 }, 0.1)
                icon.ImageColor3 = palette.textBright
            end
        end)
        button.MouseLeave:Connect(function()
            if not record.active then
                tween(bg, { BackgroundTransparency = 1 }, 0.1)
                icon.ImageColor3 = palette.icon
            end
        end)
        return record
    end

    addRailButton("Information", "info", "info_rail")
    addRailButton("Log", "file-text", "log_rail")
    addRailButton("Settings", "settings", "settings_rail")

    local sidebar = create("Frame", {
        Name = "Sidebar",
        BackgroundTransparency = 0,
        Position = UDim2.new(0, 49, 0, 0),
        Size = UDim2.new(0, 162, 1, 0),
        ZIndex = 3,
    }, main)
    bind(sidebar, "BackgroundColor3", "side")
    bindAlpha(sidebar, "BackgroundTransparency", "sidebar")
    bind(create("Frame", {
        Name = "SideLine",
        BorderSizePixel = 0,
        Position = UDim2.new(1, 0, 0, 0),
        Size = UDim2.new(0, 1, 1, 0),
        ZIndex = 4,
    }, sidebar), "BackgroundColor3", "border2")

    local sideTitle = makeLabel(sidebar, {
        Name = "CategoryTitle",
        Position = UDim2.new(0, 17, 0, 24),
        Size = UDim2.new(1, -24, 0, 20),
        Text = options.category or "Info Screen",
        TextSize = 15,
        TextColor3 = palette.sideText,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, "Medium")
    bind(sideTitle, "TextColor3", "sideText")
    self.sideTitle = sideTitle

    local tabHolder = create("Frame", {
        Name = "Tabs",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 55),
        Size = UDim2.new(1, 0, 1, -55),
        ZIndex = 3,
        ClipsDescendants = true,
    }, sidebar)
    self.tabHolder = tabHolder

    local content = create("Frame", {
        Name = "Content",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 211.5, 0, 0),
        Size = UDim2.new(1, -211.5, 1, 0),
        ZIndex = 3,
    }, main)
    self.content = content

    local crumbs = create("Frame", {
        Name = "Crumbs",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 10.5, 0, 22),
        Size = UDim2.new(0, 300, 0, 24),
        ZIndex = 4,
    }, content)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 8),
    }, crumbs)
    local crumbMain = makeLabel(crumbs, {
        Size = UDim2.new(0, 0, 0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = "Main",
        TextSize = 15,
        TextColor3 = palette.crumb,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 1,
    }, "Regular")
    local crumbSlash = makeLabel(crumbs, {
        Size = UDim2.new(0, 0, 0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = "/",
        TextSize = 15,
        TextColor3 = palette.crumb,
        LayoutOrder = 2,
    }, "Regular")
    local crumbPage = makeLabel(crumbs, {
        Size = UDim2.new(0, 0, 0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = "",
        TextSize = 15,
        TextColor3 = palette.accent,
        TextXAlignment = Enum.TextXAlignment.Left,
        LayoutOrder = 3,
    }, "Medium")
    bind(crumbMain, "TextColor3", "crumb")
    bind(crumbSlash, "TextColor3", "crumb")
    onRefresh(function()
        crumbPage.TextColor3 = palette.accent
    end)
    self.crumbPage = crumbPage

    local function dragScale()
        local value = scaleObject.Scale
        if type(value) == "number" and value > 0 then
            return value
        end
        return 1
    end
    makeDraggable(crumbs, root, dragScale)
    makeDraggable(sideTitle, root, dragScale)
    makeDraggable(rail, root, dragScale)
    makeDraggable(railLine, root, dragScale)

    local headerBook = makeIcon(content, "book-open", 15, palette.headerIcon)
    headerBook.Name = "HeaderBook"
    headerBook.AnchorPoint = Vector2.new(0.5, 0.5)
    headerBook.Position = UDim2.new(0, 360.5, 0, 34)
    headerBook.ZIndex = 4
    local headerCloud = makeIcon(content, "cloud", 15, palette.headerIcon)
    headerCloud.Name = "HeaderCloud"
    headerCloud.AnchorPoint = Vector2.new(0.5, 0.5)
    headerCloud.Position = UDim2.new(0, 383.5, 0, 34)
    headerCloud.ZIndex = 4
    onRefresh(function()
        headerBook.ImageColor3 = palette.headerIcon
        headerCloud.ImageColor3 = palette.headerIcon
    end)

    local searchBox = create("Frame", {
        Name = "Search",
        BackgroundColor3 = palette.card,
        BorderSizePixel = 0,
        Position = UDim2.new(1, -224, 0, 20.5),
        Size = UDim2.new(0, 213, 0, 27.5),
        ZIndex = 4,
    }, content)
    corner(searchBox, 4)
    bind(searchBox, "BackgroundColor3", "card")
    bind(create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, searchBox), "Color", "searchBorder")
    local searchIcon = makeIcon(searchBox, "search", 15, palette.placeholder)
    searchIcon.Position = UDim2.new(0, 14, 0.5, 0)
    local searchInput = create("TextBox", {
        Name = "Input",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 27, 0, 0),
        Size = UDim2.new(1, -36, 1, 0),
        PlaceholderText = "Search",
        PlaceholderColor3 = palette.placeholder,
        Text = "",
        TextSize = 15,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false,
        ZIndex = 4,
    }, searchBox)
    applyFont(searchInput, "Regular")
    self.searchInput = searchInput
    onRefresh(function()
        searchInput.TextColor3 = palette.text
        searchInput.PlaceholderColor3 = palette.placeholder
        searchIcon.ImageColor3 = palette.placeholder
    end)
    searchInput:GetPropertyChangedSignal("Text"):Connect(function()
        self.searchQuery = string.lower(searchInput.Text)
        self:applySearch()
    end)

    local pagesHolder = create("Frame", {
        Name = "Pages",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10.5, 0, 60),
        Size = UDim2.new(1, -22.5, 1, -72),
        ZIndex = 3,
        ClipsDescendants = true,
    }, content)
    self.pagesHolder = pagesHolder

    local subTabHolder = create("Frame", {
        Name = "SubTabs",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 30),
        Visible = false,
        ZIndex = 5,
    }, pagesHolder)
    create("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        VerticalAlignment = Enum.VerticalAlignment.Center,
        SortOrder = Enum.SortOrder.LayoutOrder,
        Padding = UDim.new(0, 6),
    }, subTabHolder)
    self.subTabHolder = subTabHolder

    railButtons[1].button.MouseButton1Click:Connect(function()
        self:openInfo()
    end)
    railButtons[2].button.MouseButton1Click:Connect(function()
        self:toggleLog()
    end)
    railButtons[3].button.MouseButton1Click:Connect(function()
        self:toggleSettings()
    end)
    self.pages = {}
    self:buildPages()

    onRefresh(function()
        logoImage.Image = library.assets.logo or ""
        logoImage.Visible = (library.assets.logo or "") ~= ""
        logoDot.Visible = not logoImage.Visible
        updateShadow()
    end)
    logoImage.Image = library.assets.logo or ""
    logoImage.Visible = (library.assets.logo or "") ~= ""
    logoDot.Visible = not logoImage.Visible

    library.windows[#library.windows + 1] = self
    if library.installKeys then
        library:installKeys()
    end
    library:log("Window created: " .. self.id)
    return self
end

local function viewSize(inst)
    local abs = inst and inst.AbsoluteSize
    if typeof(abs) == "Vector2" then
        return abs.X, abs.Y
    end
    return 0, 0
end

local function layoutCard(card, x, y, width)
    card.frame.Visible = true
    local cursor = card.headerHeight
    for _, row in ipairs(card.rows) do
        local shown = row.visible and row.searchVisible and not card.collapsed
        row.frame.Visible = shown
        if shown then
            row.frame.Position = UDim2.new(0, 0, 0, cursor)
            row.frame.Size = UDim2.new(1, 0, 0, row.height)
            cursor = cursor + row.height
        end
    end
    card.height = cursor
    card.frame.Position = UDim2.new(0, x, 0, y)
    card.frame.Size = UDim2.new(0, width, 0, cursor)
    return cursor
end

local layoutWidth = 604

local function layoutTab(tab)
    local width, height = viewSize(tab.page)
    local win = tab.window
    local scale = 1
    if win and win.scaleObject then
        local value = win.scaleObject.Scale
        if type(value) == "number" and value > 0 then
            scale = value
        end
    end
    width = width / scale
    height = height / scale
    if width <= 0 then
        width = layoutWidth
    end
    local gap = 12
    local columnWidth = tab.twoColumns and math.floor((width - gap) / 2) or width
    local cards = {}
    for _, card in ipairs(tab.cards) do
        if card.visible ~= false then
            cards[#cards + 1] = card
        else
            card.frame.Visible = false
        end
    end
    local y = 0
    local index = 1
    local count = #cards
    while index <= count do
        local card = cards[index]
        local partner = cards[index + 1]
        local sideBySide = tab.twoColumns and card.column ~= "wide" and partner ~= nil and partner.column ~= "wide"
        if sideBySide then
            local firstHeight = layoutCard(card, 0, y, columnWidth)
            local secondHeight = layoutCard(partner, columnWidth + gap, y, columnWidth)
            y = y + math.max(firstHeight, secondHeight) + gap
            index = index + 2
        else
            local cardHeight = layoutCard(card, 0, y, width)
            y = y + cardHeight + gap
            index = index + 1
        end
    end
    local total = math.max(0, y - gap)
    tab.page.CanvasSize = UDim2.new(0, 0, 0, total + 8)
    local maxScroll = math.max(0, total + 8 - height)
    local position = tab.page.CanvasPosition
    local currentY = typeof(position) == "Vector2" and position.Y or 0
    tab.page.CanvasPosition = Vector2.new(0, math.clamp(currentY, 0, maxScroll))
end
library.layoutTab = layoutTab

function window:setTitle(title)
    self.title = title
end

function window:layoutTabs()
    for index, tab in ipairs(self.tabs) do
        local handle = tab.handle
        handle.button.Position = UDim2.new(0, 11.5, 0, 2 + (index - 1) * 33)
    end
end

function window:syncSubTabs(show)
    local tab = self.activeTab
    local hasSubs = show ~= false and self.openPageKey == nil and tab ~= nil and #tab.subTabs > 0
    self.subTabHolder.Visible = hasSubs
    local page = self:activePage()
    for _, item in ipairs(self.tabs) do
        if item ~= tab then
            item.page.Visible = false
            for _, sub in ipairs(item.subTabs) do
                sub.page.Visible = false
            end
        end
    end
    if not tab then
        return
    end
    if hasSubs then
        local sub = page
        tab.page.Visible = false
        for _, item in ipairs(tab.subTabs) do
            item.page.Visible = item == sub
            local handle = item.handle
            tween(handle.bg, { BackgroundTransparency = item == sub and 0 or 1 }, 0.12)
            tween(handle.bar, { BackgroundTransparency = item == sub and 0 or 1 }, 0.12)
            handle.label.TextColor3 = item == sub and palette.accent or palette.sideText
        end
        sub.page.Position = UDim2.new(0, 0, 0, 34)
        sub.page.Size = UDim2.new(1, 0, 1, -34)
        library.layoutTab(sub)
    else
        tab.page.Position = UDim2.new(0, 0, 0, 0)
        tab.page.Size = UDim2.new(1, 0, 1, 0)
        tab.page.Visible = true
        for _, item in ipairs(tab.subTabs) do
            item.page.Visible = false
        end
        library.layoutTab(tab)
    end
end

function window:activePage()
    local tab = self.activeTab
    if not tab then
        return nil
    end
    if #tab.subTabs > 0 then
        return tab.activeSub or tab.subTabs[1]
    end
    return tab
end

function window:applySearch()
    local query = self.searchQuery or ""
    for _, tab in ipairs(self.tabs) do
        local pages = tab.subTabs
        if #pages == 0 then
            pages = { tab }
        end
        for _, page in ipairs(pages) do
            for _, card in ipairs(page.cards) do
                local anyVisible = false
                for _, row in ipairs(card.rows) do
                    local match = true
                    if query ~= "" then
                        local haystack = string.lower(row.name .. " " .. (card.name or ""))
                        match = string.find(haystack, query, 1, true) ~= nil
                    end
                    row.searchVisible = match
                    if match then
                        anyVisible = true
                    end
                end
                card.visible = query == "" or anyVisible
            end
            library.layoutTab(page)
        end
    end
end

function window:show()
    if self.visible then
        return
    end
    self.visible = true
    self.gui.Enabled = true
    local scale = math.clamp(library.settings.scale / 100, 0.5, 2)
    self.scaleObject.Scale = scale * 0.94
    blurManager:update()
    if not self.openPageKey then
        self:syncSubTabs()
    end
    tween(self.scaleObject, { Scale = scale }, 0.16, Enum.EasingStyle.Back)
    local function settle()
        if self.visible and not self.openPageKey then
            self:syncSubTabs()
        end
    end
    task.defer(settle)
    task.delay(0.3, settle)
    library:log("Window shown")
end

function window:hide()
    if not self.visible then
        return
    end
    self.visible = false
    self:closePopups()
    local scale = math.clamp(library.settings.scale / 100, 0.5, 2)
    tween(self.scaleObject, { Scale = scale * 0.94 }, 0.12)
    task.delay(0.16, function()
        if not self.visible then
            self.gui.Enabled = false
        end
    end)
    blurManager:update()
    library:log("Window hidden")
end

function window:toggle()
    if self.visible then
        self:hide()
    else
        self:show()
    end
end

function window:applyScale()
    self.scaleObject.Scale = math.clamp(library.settings.scale / 100, 0.5, 2)
    if self.visible and not self.openPageKey then
        self:syncSubTabs()
    end
end

function window:destroy()
    self:closePopups()
    blurManager:detach(self.blurRecord)
    self.gui:Destroy()
    for index, item in ipairs(library.windows) do
        if item == self then
            table.remove(library.windows, index)
            break
        end
    end
    library:log("Window destroyed")
end

function window:addPopup(frame)
    self.popups[#self.popups + 1] = frame
    return frame
end

function window:removePopup(frame)
    for index, item in ipairs(self.popups) do
        if item == frame then
            table.remove(self.popups, index)
            break
        end
    end
end

function window:closePopups()
    local list = self.popups
    self.popups = {}
    for _, frame in ipairs(list) do
        if frame and frame.Parent then
            frame:Destroy()
        end
    end
end

local subTabCounter = 0

function window:tab(options)
    options = options or {}
    local tab = { window = self, name = options.name or "Tab", icon = options.icon, active = false, cards = {}, subTabs = {}, activeSub = nil }
    tab.twoColumns = options.columns ~= 1
    self.tabs[#self.tabs + 1] = tab
    subTabCounter = subTabCounter + 1
    tab.index = subTabCounter

    local item = makeButton(self.tabHolder, {
        Name = "Tab_" .. tostring(tab.name),
        Position = UDim2.new(0, 11.5, 0, 2 + (#self.tabs - 1) * 33),
        Size = UDim2.new(0, 140, 0, 27.5),
        ZIndex = 4,
    })
    local itemBg = create("Frame", {
        Name = "Bg",
        BackgroundColor3 = palette.select,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 4,
    }, item)
    corner(itemBg, 4)
    bind(itemBg, "BackgroundColor3", "select")
    local itemBar = create("Frame", {
        Name = "Bar",
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, -7, 0.5, 0),
        Size = UDim2.new(0, 2, 0, 0),
        ZIndex = 5,
    }, item)
    corner(itemBar, 1)
    bind(itemBar, "BackgroundColor3", "accent")
    local itemIcon = makeIcon(item, options.icon or "circle", 16, palette.sideText)
    itemIcon.Position = UDim2.new(0, 15, 0.5, 0)
    itemIcon.ZIndex = 5
    local itemLabel = makeLabel(item, {
        Name = "Label",
        Position = UDim2.new(0, 33, 0, 0),
        Size = UDim2.new(1, -36, 1, 0),
        Text = tab.name,
        TextSize = 15,
        TextColor3 = palette.sideText,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 5,
    }, "Regular")
    tab.handle = { button = item, bg = itemBg, bar = itemBar, icon = itemIcon, label = itemLabel }

    local page = create("ScrollingFrame", {
        Name = "Page_" .. tostring(tab.name),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        CanvasSize = UDim2.new(0, 0, 0, 0),
        ScrollBarThickness = 2,
        ScrollBarImageColor3 = palette.accent,
        ScrollBarImageTransparency = 0.45,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        Visible = false,
        ZIndex = 3,
        ClipsDescendants = true,
    }, self.pagesHolder)
    tab.page = page

    function tab:subtab(subOptions)
        subOptions = subOptions or {}
        local sub = { window = self.window, tab = self, name = subOptions.name or self.name, icon = subOptions.icon or self.icon, active = false, cards = {} }
        sub.twoColumns = (subOptions.columns or (tab.twoColumns and 2 or 1)) ~= 1

        local chip = makeButton(self.window.subTabHolder, {
            Name = "SubTab_" .. tostring(sub.name),
            BackgroundColor3 = palette.select,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(0, 96, 0, 26),
            LayoutOrder = #self.subTabs + 1,
            ZIndex = 5,
        })
        corner(chip, 4)
        bind(chip, "BackgroundColor3", "select")
        local width = 84
        pcall(function()
            width = textService:GetTextSize(sub.name, 14, Enum.Font.GothamMedium, Vector2.new(1000, 100)).X
        end)
        chip.Size = UDim2.new(0, math.floor(width) + 40, 0, 26)
        local chipIcon = makeIcon(chip, sub.icon or "circle", 14, palette.sideText)
        chipIcon.AnchorPoint = Vector2.new(0, 0.5)
        chipIcon.Position = UDim2.new(0, 10, 0.5, 0)
        chipIcon.ZIndex = 6
        local chipLabel = makeLabel(chip, {
            Name = "Label",
            Position = UDim2.new(0, 29, 0, 0),
            Size = UDim2.new(1, -35, 1, 0),
            Text = sub.name,
            TextSize = 14,
            TextColor3 = palette.sideText,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 6,
        }, "Regular")
        local chipBar = create("Frame", {
            Name = "Bar",
            BackgroundColor3 = palette.accent,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 1),
            Position = UDim2.new(0.5, 0, 1, 0),
            Size = UDim2.new(1, -12, 0, 2),
            ZIndex = 6,
        }, chip)
        corner(chipBar, 1)
        bind(chipBar, "BackgroundColor3", "accent")
        sub.handle = { button = chip, bg = chip, icon = chipIcon, label = chipLabel, bar = chipBar }

        local subPage = create("ScrollingFrame", {
            Name = "SubPage_" .. tostring(sub.name),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, 34),
            Size = UDim2.new(1, 0, 1, -34),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = palette.accent,
            ScrollBarImageTransparency = 0.45,
            ScrollingDirection = Enum.ScrollingDirection.Y,
            Visible = false,
            ZIndex = 3,
            ClipsDescendants = true,
        }, self.window.pagesHolder)
        sub.page = subPage

        function sub:setActive(active)
            active = active == true
            if self.active == active then
                return
            end
            self.active = active
            if active then
                for _, other in ipairs(self.tab.subTabs) do
                    if other ~= self then
                        other:setActive(false)
                    end
                end
                self.tab.activeSub = self
            end
            local handle = self.handle
            self.page.Visible = active and self.tab.window.openPageKey == nil and self.tab.active
            tween(handle.bg, { BackgroundTransparency = active and 0 or 1 }, 0.12)
            tween(handle.bar, { BackgroundTransparency = active and 0 or 1 }, 0.12)
            handle.label.TextColor3 = active and palette.accent or palette.sideText
            handle.icon.ImageColor3 = handle.label.TextColor3
            if active then
                self.tab.window.crumbPage.Text = self.name
                self.tab.window.crumbPage.TextColor3 = palette.accent
                if self.tab.active and self.tab.window.openPageKey == nil then
                    library.layoutTab(self)
                end
                library:log("Tab selected: " .. self.name)
            end
        end

        function sub:section(sectionOptions)
            return library.createSection(self, sectionOptions)
        end

        chip.MouseEnter:Connect(function()
            if not sub.active then
                chipLabel.TextColor3 = palette.textBright
                tween(chip, { BackgroundTransparency = 0.55 }, 0.1)
            end
        end)
        chip.MouseLeave:Connect(function()
            if not sub.active then
                chipLabel.TextColor3 = palette.sideText
                tween(chip, { BackgroundTransparency = 1 }, 0.1)
            end
        end)
        chip.MouseButton1Click:Connect(function()
            if self.window.activeTab ~= self then
                self.window:selectTab(self)
                return
            end
            sub:setActive(true)
            self.window:syncSubTabs()
        end)
        chip.MouseButton2Click:Connect(function()
            local path = self.window.id .. "." .. flagName(sub.name):lower()
            pcall(function()
                if setclipboard then
                    setclipboard(path)
                end
            end)
            library:notify("Copied: " .. path, { icon = "copy" })
        end)
        onRefresh(function()
            local handle = sub.handle
            handle.label.TextColor3 = sub.active and palette.accent or palette.sideText
            handle.icon.ImageColor3 = handle.label.TextColor3
        end)

        self.subTabs[#self.subTabs + 1] = sub
        if #self.subTabs == 1 then
            sub.active = true
            self.activeSub = sub
            local handle = sub.handle
            handle.bg.BackgroundTransparency = 0
            handle.bar.BackgroundTransparency = 0
            handle.label.TextColor3 = palette.accent
            handle.icon.ImageColor3 = palette.accent
        end
        return sub
    end

    function tab:section(sectionOptions)
        local sub = self.activeSub or self.subTabs[1]
        if sub then
            return library.createSection(sub, sectionOptions)
        end
        return library.createSection(self, sectionOptions)
    end

    function tab:setActive(active)
        active = active == true
        if self.active == active then
            return
        end
        self.active = active
        if active then
            for _, other in ipairs(self.window.tabs) do
                if other ~= self then
                    other:setActive(false)
                end
            end
            self.window.activeTab = self
        end
        local handle = self.handle
        tween(handle.bg, { BackgroundTransparency = active and 0 or 1 }, 0.12)
        tween(handle.bar, { Size = UDim2.new(0, 2, 0, active and 12 or 0) }, 0.16)
        handle.label.TextColor3 = active and palette.accent or palette.sideText
        handle.icon.ImageColor3 = handle.label.TextColor3
        if active then
            if self.window.sideTitle then
                self.window.sideTitle.Text = self.name
            end
            self.window.crumbPage.Text = self.name
            self.window.crumbPage.TextColor3 = palette.accent
            self.window:syncRail()
        end
    end

    item.MouseEnter:Connect(function()
        if not tab.active then
            itemLabel.TextColor3 = palette.textBright
            tween(itemBg, { BackgroundTransparency = 0.6 }, 0.1)
        end
    end)
    item.MouseLeave:Connect(function()
        if not tab.active then
            itemLabel.TextColor3 = palette.sideText
            tween(itemBg, { BackgroundTransparency = 1 }, 0.1)
        end
    end)
    item.MouseButton1Click:Connect(function()
        self:selectTab(tab)
    end)
    item.MouseButton2Click:Connect(function()
        local path = self.id .. "." .. flagName(tab.name):lower()
        pcall(function()
            if setclipboard then
                setclipboard(path)
            end
        end)
        library:notify("Copied: " .. path, { icon = "copy" })
    end)

    if #self.tabs == 1 then
        self:selectTab(tab)
    end
    onRefresh(function()
        local handle = tab.handle
        handle.label.TextColor3 = tab.active and palette.accent or palette.sideText
        handle.icon.ImageColor3 = handle.label.TextColor3
    end)
    return tab
end

function window:selectTab(tab)
    if self.openPageKey then
        self:closePage()
    end
    for _, item in ipairs(self.tabs) do
        item:setActive(item == tab)
    end
    self:applySearch()
    self:syncSubTabs()
end

function window:getTab(name)
    for _, tab in ipairs(self.tabs) do
        if tab.name == name then
            return tab
        end
        for _, sub in ipairs(tab.subTabs) do
            if sub.name == name then
                return sub
            end
        end
    end
    return nil
end

local function rootLocalPosition(win, absolute)
    local scale = win.scaleObject.Scale
    if scale <= 0 then
        scale = 1
    end
    local rootPosition = win.root.AbsolutePosition
    return Vector2.new((absolute.X - rootPosition.X) / scale, (absolute.Y - rootPosition.Y) / scale)
end

function library:listPopup(options)
    local win = options.window
    local items = options.items or {}
    local itemHeight = 25
    local padding = 3
    local height = #items * itemHeight + padding * 2
    local width = options.width or 108
    local frame = create("Frame", {
        Name = "ListPopup",
        BackgroundColor3 = palette.popup,
        BorderSizePixel = 0,
        Size = UDim2.new(0, width, 0, height),
        ZIndex = 50,
        Active = true,
        ClipsDescendants = false,
    }, win.root)
    corner(frame, 4)
    local frameStroke = create("UIStroke", {
        Color = palette.popupBorder,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, frame)
    onRefresh(function()
        frame.BackgroundColor3 = palette.popup
        frameStroke.Color = palette.popupBorder
    end)

    local anchorPosition = options.anchor.AbsolutePosition
    local anchorSize = options.anchor.AbsoluteSize
    local scale = win.scaleObject.Scale
    if scale <= 0 then
        scale = 1
    end
    local localPosition = rootLocalPosition(win, anchorPosition)
    local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local screenY = anchorPosition.Y + anchorSize.Y + 4 * scale
    if screenY + height * scale > viewport.Y - 4 then
        screenY = anchorPosition.Y - height * scale - 4 * scale
    end
    frame.Position = UDim2.new(0, localPosition.X, 0, (screenY - win.root.AbsolutePosition.Y) / scale)

    for index, item in ipairs(items) do
        local row = makeButton(frame, {
            Name = "Item" .. index,
            Position = UDim2.new(0, padding, 0, padding + (index - 1) * itemHeight),
            Size = UDim2.new(1, -padding * 2, 0, itemHeight),
            ZIndex = 51,
        })
        local hover = create("Frame", {
            Name = "Hover",
            BackgroundColor3 = palette.comboHover,
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 51,
        }, row)
        corner(hover, 3)
        if options.multi then
            local box = create("Frame", {
                Name = "Box",
                BackgroundColor3 = item.selected and palette.accent or palette.combo,
                BorderSizePixel = 0,
                Position = UDim2.new(0, 9, 0.5, -5),
                Size = UDim2.new(0, 10, 0, 10),
                ZIndex = 52,
            }, row)
            corner(box, 2)
            local check = makeIcon(row, "check", 9, Color3.fromRGB(255, 255, 255))
            check.Position = UDim2.new(0, 9.5, 0.5, 0)
            check.ZIndex = 53
            check.Visible = item.selected == true
        end
        makeLabel(row, {
            Position = UDim2.new(0, options.multi and 26 or (item.selected and 28 or 10), 0, 0),
            Size = UDim2.new(1, -34, 1, 0),
            Text = item.text,
            TextSize = 14,
            TextColor3 = item.selected and palette.accent or palette.textBright,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 52,
        }, options.multi and "Regular" or "Regular")
        if not options.multi and item.selected then
            local check = makeIcon(row, "check", 13, palette.accent)
            check.Position = UDim2.new(0, 10, 0.5, 0)
            check.ZIndex = 52
        end
        row.MouseEnter:Connect(function()
            hover.BackgroundTransparency = 0.35
        end)
        row.MouseLeave:Connect(function()
            hover.BackgroundTransparency = 1
        end)
        row.MouseButton1Click:Connect(function()
            if options.onPick then
                options.onPick(index)
            end
            frame:Destroy()
            win:removePopup(frame)
        end)
    end
    win:addPopup(frame)
    return frame
end

local control = {}
control.__index = control
library.controlClass = control

local rowCounter = 0
function control.new(section, kind, options)
    options = options or {}
    local self = setmetatable({}, control)
    self.section = section
    self.window = section.tab.window
    self.kind = kind
    self.name = options.name or kind
    self.flag = options.flag and flagName(options.flag) or nil
    self.description = options.description
    self.searchVisible = true
    self.visible = true
    self.height = options.height or 38
    self.rowHeight = self.height
    rowCounter = rowCounter + 1
    self.order = options.order or rowCounter

    local row = create("Frame", {
        Name = "Row_" .. tostring(self.name),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, self.height),
        ZIndex = 3,
        ClipsDescendants = false,
    }, section.frame)
    self.row = row
    self.frame = row
    self.fields = {}

    if not options.noSeparator and #section.rows > 0 then
        local separator = create("Frame", {
            Name = "Separator",
            BackgroundColor3 = palette.separator,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 12, 0, 0),
            Size = UDim2.new(1, -24, 0, 1),
            ZIndex = 3,
        }, row)
        bind(separator, "BackgroundColor3", "separator")
    end

    if options.icon ~= false then
        self.icon = makeIcon(row, options.icon or "circle", 16, palette.accent)
        self.icon.Position = UDim2.new(0, 22, 0, options.iconY or (self.height * 0.5))
        self.icon.AnchorPoint = Vector2.new(0.5, 0.5)
    end
    if options.label ~= false then
        self.label = makeLabel(row, {
            Name = "Label",
            Position = UDim2.new(0, 40, 0, options.labelY or (self.height * 0.5)),
            AnchorPoint = Vector2.new(0, 0.5),
            Size = UDim2.new(1, -40 - (options.rightReserve or 52), 0, 20),
            Text = self.name,
            TextSize = 15,
            TextColor3 = palette.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 4,
        }, "Regular")
    end

    section.rows[#section.rows + 1] = self
    library.controls[#library.controls + 1] = self
    if self.flag and library.flags[self.flag] == nil then
        library.flags[self.flag] = options.default
    end
    if section.tab and section.tab.window then
        library.layoutTab(section.tab)
    end
    return self
end

function control:refreshLayout()
    if self.section and self.section.tab then
        library.layoutTab(self.section.tab)
    end
end

function control:setSearchVisible(visible)
    self.searchVisible = visible == true
    self:refreshLayout()
end

function control:setVisible(visible)
    self.visible = visible == true
    self:refreshLayout()
end

function control:attachDescription()
    if not self.description then
        return
    end
    self.row.MouseEnter:Connect(function()
        local absolute = self.row.AbsolutePosition
        library:tooltip(self.description, absolute.X + 40, absolute.Y + 4)
    end)
    self.row.MouseLeave:Connect(function()
        library:hideTooltip()
    end)
end

function control:attachContext(defaultValue)
    local function handler()
        library:listPopup({
            window = self.window,
            anchor = self.row,
            width = 132,
            items = { { text = "Reset to default" }, { text = "Copy Lua path" } },
            onPick = function(index)
                if index == 1 then
                    library:safeCall("reset " .. self.name, function()
                        self:resetToDefault(defaultValue)
                    end)
                    library:notify("Reset to default: " .. self.name, { icon = "trash-2" })
                    library:log("Reset to default: " .. self.name)
                elseif index == 2 then
                    local path = self.window.id .. "." .. flagName(self.section.name):lower() .. "." .. (self.flag and string.lower(self.flag) or flagName(self.name):lower())
                    pcall(function()
                        if setclipboard then
                            setclipboard(path)
                        end
                    end)
                    library:notify("Copied: " .. path, { icon = "copy" })
                    library:log("Copied path: " .. path)
                end
            end,
        })
    end
    local function bind(surface)
        if not surface then
            return
        end
        pcall(function()
            surface.MouseButton2Click:Connect(handler)
        end)
    end
    bind(self.row)
    for _, child in ipairs(self.row:GetChildren()) do
        if child:IsA("GuiButton") then
            bind(child)
        end
    end
    pcall(function()
        self.row.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton2 then
                handler()
            end
        end)
    end)
end

function control:resetToDefault() end
function control:set() end
function control:get() end

local rowHover = {}
function rowHover.hoverBackground(row, height)
    local hover = create("Frame", {
        Name = "Hover",
        BackgroundColor3 = palette.comboHover,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, height),
        ZIndex = 3,
    }, row)
    corner(hover, 4)
    bind(hover, "BackgroundColor3", "comboHover")
    return hover
end

function rowHover.hitArea(row, height)
    return makeButton(row, {
        Name = "Hit",
        Size = UDim2.new(1, 0, 0, height),
        ZIndex = 5,
    })
end

function rowHover.comboButton(row, width, height, text)
    local combo = makeButton(row, {
        Name = "Combo",
        BackgroundColor3 = palette.combo,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, height * 0.5),
        Size = UDim2.new(0, width, 0, 24),
        ZIndex = 5,
    })
    corner(combo, 4)
    bind(combo, "BackgroundColor3", "combo")
    local label = makeLabel(combo, {
        Name = "Text",
        Position = UDim2.new(0, 8, 0, 0),
        Size = UDim2.new(1, -26, 1, 0),
        Text = text or "",
        TextSize = 14,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 6,
    }, "Regular")
    bind(label, "TextColor3", "text")
    local chevron = makeIcon(combo, "chevron-down", 13, palette.text)
    chevron.AnchorPoint = Vector2.new(0.5, 0.5)
    chevron.Position = UDim2.new(1, -11, 0.5, 0.5)
    chevron.ZIndex = 6
    onRefresh(function()
        chevron.ImageColor3 = palette.text
    end)
    combo.MouseEnter:Connect(function()
        combo.BackgroundColor3 = palette.comboHover
    end)
    combo.MouseLeave:Connect(function()
        combo.BackgroundColor3 = palette.combo
    end)
    return combo, label, chevron
end

local section = {}
section.__index = section
library.sectionClass = section

function library.createSection(tab, options)
    options = options or {}
    local self = setmetatable({}, section)
    self.tab = tab
    self.window = tab.window
    self.name = options.name or "Section"
    self.rows = {}
    self.visible = true
    self.collapsed = options.collapsed == true
    self.collapsible = options.collapsible ~= false
    self.column = options.wide == true and "wide" or "flow"
    self.headerHeight = 34
    self.height = self.headerHeight

    local frame = create("Frame", {
        Name = "Card_" .. tostring(self.name),
        BackgroundColor3 = palette.card,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 0, 0),
        ZIndex = 3,
        ClipsDescendants = false,
    }, tab.page)
    self.frame = frame
    self.card = frame
    corner(frame, 5)
    bind(frame, "BackgroundColor3", "card")
    bindAlpha(frame, "BackgroundTransparency", "card")
    bind(create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame), "Color", "cardBorder")

    local sheen = create("Frame", {
        Name = "Sheen",
        BackgroundColor3 = palette.card,
        BackgroundTransparency = 0.6,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        ZIndex = 2,
    }, frame)
    corner(sheen, 5)
    bind(sheen, "BackgroundColor3", "card")

    local header = makeButton(frame, {
        Name = "Header",
        Size = UDim2.new(1, 0, 0, 34),
        ZIndex = 3,
    })
    self.header = header
    local title = makeLabel(header, {
        Name = "Title",
        Position = UDim2.new(0, 12, 0, 9.5),
        Size = UDim2.new(1, -44, 0, 18),
        Text = self.name,
        TextSize = 15,
        TextColor3 = palette.title,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 4,
    }, "Regular")
    self.titleLabel = title
    bind(title, "TextColor3", "title")
    local chevron = makeIcon(header, "chevron-down", 14, palette.title)
    chevron.AnchorPoint = Vector2.new(0.5, 0.5)
    chevron.Position = UDim2.new(1, -20, 0, 17)
    chevron.Rotation = self.collapsed and -90 or 0
    self.chevron = chevron
    onRefresh(function()
        chevron.ImageColor3 = palette.title
    end)

    if self.collapsible then
        header.MouseButton1Click:Connect(function()
            self.collapsed = not self.collapsed
            chevron.Rotation = self.collapsed and -90 or 0
            library.layoutTab(self.tab)
            library:log((self.collapsed and "Card collapsed: " or "Card expanded: ") .. self.name)
        end)
        header.MouseEnter:Connect(function()
            title.TextColor3 = palette.textBright
        end)
        header.MouseLeave:Connect(function()
            title.TextColor3 = palette.title
        end)
    else
        header.Active = false
        chevron.Visible = false
    end

    tab.cards[#tab.cards + 1] = self
    library.layoutTab(tab)
    return self
end

function section:setVisible(visible)
    self.visible = visible == true
    library.layoutTab(self.tab)
end

function section:toggle(options)
    options = options or {}
    local self = control.new(self, "toggle", options)
    local row = self.row
    local hover = rowHover.hoverBackground(row, self.rowHeight)
    local hit = rowHover.hitArea(row, self.rowHeight)

    local track = create("Frame", {
        Name = "Track",
        BackgroundColor3 = palette.trackOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, 30, 0, 16),
        ZIndex = 5,
    }, row)
    corner(track, 8)
    local knob = create("Frame", {
        Name = "Knob",
        BackgroundColor3 = palette.knobOff,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Size = UDim2.new(0, 16, 0, 16),
        ZIndex = 6,
    }, track)
    corner(knob, 8)

    local value = library.flags[self.flag]
    if value == nil then
        value = options.default
    end
    value = value == true
    self.value = value

    local function paint(active, instant)
        local trackOn = palette.card:Lerp(palette.accent, 0.25)
        if instant then
            track.BackgroundColor3 = active and trackOn or palette.trackOff
            knob.BackgroundColor3 = active and palette.accent or palette.knobOff
            knob.Position = UDim2.new(0, active and 22 or 8, 0.5, 0)
        else
            tween(track, { BackgroundColor3 = active and trackOn or palette.trackOff }, 0.12)
            tween(knob, { BackgroundColor3 = active and palette.accent or palette.knobOff, Position = UDim2.new(0, active and 22 or 8, 0.5, 0) }, 0.13)
        end
    end
    paint(value, true)

    function self:set(nextValue, silent)
        nextValue = nextValue == true
        if self.value == nextValue then
            return
        end
        self.value = nextValue
        paint(nextValue, false)
        if self.flag then
            library.flags[self.flag] = nextValue
        end
        if not silent and options.callback then
            pcall(options.callback, nextValue)
        end
    end

    function self:get()
        return self.value
    end

    function self:resetToDefault(defaultValue)
        self:set(defaultValue == true)
    end

    self.default = value
    onRefresh(function()
        paint(self.value, true)
    end)

    hit.MouseEnter:Connect(function()
        hover.BackgroundTransparency = 0.6
    end)
    hit.MouseLeave:Connect(function()
        hover.BackgroundTransparency = 1
    end)
    hit.MouseButton1Click:Connect(function()
        self:set(not self.value)
        library:log(self.name .. (self.value and " -> on" or " -> off"))
    end)
    self:attachDescription()
    self:attachContext(self.default)
    return self
end

function section:button(options)
    options = options or {}
    local self = control.new(self, "button", options)
    local row = self.row
    local hover = rowHover.hoverBackground(row, self.rowHeight)
    local hit = rowHover.hitArea(row, self.rowHeight)
    local arrow = makeIcon(row, options.rightIcon or "chevron-right", 14, palette.iconOff)
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(1, -20, 0, self.rowHeight * 0.5)
    if self.label then
        self.label.Size = UDim2.new(1, -70, 0, 20)
    end

    hit.MouseEnter:Connect(function()
        hover.BackgroundTransparency = 0.6
        if self.label then
            self.label.TextColor3 = palette.textBright
        end
        arrow.ImageColor3 = palette.textBright
    end)
    hit.MouseLeave:Connect(function()
        hover.BackgroundTransparency = 1
        if self.label then
            self.label.TextColor3 = palette.text
        end
        arrow.ImageColor3 = palette.iconOff
    end)
    hit.MouseButton1Click:Connect(function()
        if options.callback then
            library:safeCall("button " .. self.name, options.callback, self)
        end
        library:log("Button pressed: " .. self.name)
    end)
    onRefresh(function()
        if self.label then
            self.label.TextColor3 = palette.text
        end
        arrow.ImageColor3 = palette.iconOff
    end)
    self:attachDescription()
    return self
end

function section:divider(options)
    options = copyTable(options or {})
    options.name = options.name or "Divider"
    options.label = false
    options.icon = false
    options.height = options.height or 9
    options.noSeparator = true
    options.rightReserve = 0
    local self = control.new(self, "divider", options)
    local line = create("Frame", {
        Name = "Line",
        BackgroundColor3 = palette.separator,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 12, 0.5, 0),
        Size = UDim2.new(1, -24, 0, 1),
        ZIndex = 4,
    }, self.row)
    bind(line, "BackgroundColor3", "separator")
    return self
end

function section:label(options)
    options = copyTable(options or {})
    options.name = options.name or "Label"
    options.height = options.height or 46
    options.icon = options.icon or false
    options.label = false
    local self = control.new(self, "label", options)
    local text = makeLabel(self.row, {
        Name = "Text",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 8),
        Size = UDim2.new(1, -28, 0, self.rowHeight - 16),
        Text = options.text or options.name,
        TextSize = 14,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true,
        ZIndex = 4,
    }, "Regular")
    bind(text, "TextColor3", "text")
    function self:setText(nextText)
        text.Text = tostring(nextText)
    end
    return self
end

function section:paragraph(options)
    return section.label(self, options)
end

function section:slider(options)
    options = options or {}
    local minimum = options.min or 0
    local maximum = options.max or 100
    if maximum <= minimum then
        maximum = minimum + 1
    end
    local default = options.default or minimum
    local suffix = options.suffix or ""
    local decimals = options.decimals or 0

    local settings = copyTable(options)
    settings.height = 54
    settings.iconY = 18
    settings.labelY = 18
    settings.rightReserve = 110
    local self = control.new(self, "slider", settings)
    local row = self.row

    local valueLabel = makeLabel(row, {
        Name = "Value",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0, 18),
        Size = UDim2.new(0, 90, 0, 18),
        Text = "",
        TextSize = 15,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 4,
    }, "Regular")
    bind(valueLabel, "TextColor3", "text")

    local trackY = 39
    local track = create("Frame", {
        Name = "Track",
        BackgroundColor3 = palette.sliderBg,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 12, 0, trackY - 2.5),
        Size = UDim2.new(1, -24, 0, 5),
        ZIndex = 4,
    }, row)
    corner(track, 3)
    bind(track, "BackgroundColor3", "sliderBg")
    local fill = create("Frame", {
        Name = "Fill",
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        ZIndex = 5,
    }, track)
    corner(fill, 3)
    bind(fill, "BackgroundColor3", "accent")
    local knob = create("Frame", {
        Name = "Knob",
        BackgroundColor3 = palette.knob,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        Size = UDim2.new(0, 12, 0, 12),
        ZIndex = 6,
    }, track)
    corner(knob, 6)
    bind(knob, "BackgroundColor3", "knob")

    local hit = create("TextButton", {
        Name = "Hit",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        Position = UDim2.new(0, 0, 0, trackY - 14),
        Size = UDim2.new(1, 0, 0, 28),
        ZIndex = 7,
    }, row)
    self.hit = hit

    local value = library.flags[self.flag]
    if value == nil then
        value = default
    end
    self.value = value
    self.default = default

    local function formatValue(current)
        if options.format then
            local ok, formatted = pcall(options.format, current)
            if ok then
                return tostring(formatted)
            end
        end
        local text
        if decimals > 0 then
            text = string.format("%." .. decimals .. "f", current)
        else
            text = tostring(roundNumber(current))
        end
        return text .. suffix
    end

    local function paint()
        local alpha = math.clamp((self.value - minimum) / (maximum - minimum), 0, 1)
        fill.Size = UDim2.new(alpha, 0, 1, 0)
        knob.Position = UDim2.new(alpha, 0, 0.5, 0)
        valueLabel.Text = formatValue(self.value)
    end

    local function setFromPosition(x)
        local trackPosition = track.AbsolutePosition
        local trackWidth = track.AbsoluteSize.X
        if trackWidth <= 0 then
            return
        end
        local alpha = math.clamp((x - trackPosition.X) / trackWidth, 0, 1)
        local nextValue = minimum + (maximum - minimum) * alpha
        if options.step then
            nextValue = math.floor((nextValue - minimum) / options.step + 0.5) * options.step + minimum
        elseif decimals == 0 then
            nextValue = roundNumber(nextValue)
        end
        nextValue = math.clamp(nextValue, minimum, maximum)
        if nextValue ~= self.value then
            self.value = nextValue
            paint()
            if self.flag then
                library.flags[self.flag] = nextValue
            end
            if options.callback then
                pcall(options.callback, nextValue)
            end
        end
    end

    local dragging = false
    hit.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromPosition(input.Position.X)
            tween(knob, { Size = UDim2.new(0, 15, 0, 15) }, 0.08)
        end
    end)
    userInput.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromPosition(input.Position.X)
        end
    end)
    userInput.InputEnded:Connect(function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            tween(knob, { Size = UDim2.new(0, 12, 0, 12) }, 0.1)
            library:log(self.name .. " = " .. formatValue(self.value))
        end
    end)

    function self:set(nextValue, silent)
        nextValue = math.clamp(tonumber(nextValue) or minimum, minimum, maximum)
        self.value = nextValue
        paint()
        if self.flag then
            library.flags[self.flag] = nextValue
        end
        if not silent and options.callback then
            pcall(options.callback, nextValue)
        end
    end

    function self:get()
        return self.value
    end

    function self:resetToDefault()
        self:set(default)
    end

    paint()
    self:attachDescription()
    self:attachContext(default)
    return self
end


local mouseButtonNames = {
    [Enum.UserInputType.MouseButton1] = "Mouse1",
    [Enum.UserInputType.MouseButton2] = "Mouse2",
    [Enum.UserInputType.MouseButton3] = "Mouse3",
}

local function keyName(keyCode)
    if keyCode == nil then
        return "None"
    end
    return (tostring(keyCode):gsub("Enum.KeyCode.", ""))
end

function library:beginListening(keybind)
    if library.listening then
        library.listening:setListening(false)
    end
    library.listening = keybind
    keybind:setListening(true)
end

function library:endListening()
    local keybind = library.listening
    if keybind then
        library.listening = nil
        keybind:setListening(false)
    end
end

function section:keybind(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 38
    settings.rightReserve = 96
    local self = control.new(self, "keybind", settings)
    local row = self.row
    local hover = rowHover.hoverBackground(row, self.rowHeight)
    local holdConnection

    local box = create("TextButton", {
        Name = "KeyBox",
        BackgroundColor3 = palette.keyBox,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, 46, 0, 22),
        ZIndex = 5,
    }, row)
    corner(box, 3)
    bind(box, "BackgroundColor3", "keyBox")
    local boxLabel = makeLabel(box, {
        Name = "KeyText",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = "None",
        TextSize = 13,
        TextColor3 = palette.keyText,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 6,
    }, "Medium")
    bind(boxLabel, "TextColor3", "keyText")
    local dots = makeLabel(box, {
        Name = "Dots",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 1, 0),
        Text = "• • •",
        TextSize = 12,
        TextColor3 = palette.keyText,
        TextXAlignment = Enum.TextXAlignment.Center,
        Visible = false,
        ZIndex = 6,
    }, "Medium")

    local current = library.flags[self.flag]
    if current == nil then
        current = options.default or "None"
    end
    if typeof(current) == "EnumItem" then
        current = keyName(current)
    end
    current = tostring(current)
    if current == "" then
        current = "None"
    end
    self.value = current
    self.default = current
    self.listening = false
    self.mode = options.mode or "Toggle"
    self.keyDown = false
    self.toggled = false
    self.callback = options.callback

    local function paint()
        if self.listening then
            boxLabel.Visible = false
            dots.Visible = true
            box.Size = UDim2.new(0, 46, 0, 22)
        else
            dots.Visible = false
            boxLabel.Visible = true
            boxLabel.Text = truncate(tostring(self.value), 6)
            box.Size = UDim2.new(0, math.max(46, #self.value * 8 + 14), 0, 22)
        end
    end

    function self:setListening(active)
        self.listening = active == true
        paint()
        tween(box, { BackgroundColor3 = self.listening and palette.accent or palette.keyBox }, 0.1)
    end

    function self:set(nextValue, silent)
        if typeof(nextValue) == "EnumItem" then
            nextValue = keyName(nextValue)
        end
        nextValue = tostring(nextValue or "None")
        if nextValue == "" then
            nextValue = "None"
        end
        local changed = self.value ~= nextValue
        self.value = nextValue
        if self.flag then
            library.flags[self.flag] = nextValue
        end
        paint()
        if self.mode == "Hold" then
            if holdConnection then
                holdConnection:Disconnect()
                holdConnection = nil
            end
            local key = self.value
            if key ~= "None" and options.callback then
                holdConnection = userInput.InputBegan:Connect(function(input)
                    if self.destroyed then
                        return
                    end
                    local pressed = false
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        pressed = keyName(input.KeyCode) == key
                    elseif mouseButtonNames[input.UserInputType] then
                        pressed = mouseButtonNames[input.UserInputType] == key
                    end
                    if pressed then
                        pcall(options.callback, true)
                    end
                end)
                userInput.InputEnded:Connect(function(input)
                    if self.destroyed or self.value ~= key then
                        return
                    end
                    local released = false
                    if input.UserInputType == Enum.UserInputType.Keyboard then
                        released = keyName(input.KeyCode) == key
                    elseif mouseButtonNames[input.UserInputType] then
                        released = mouseButtonNames[input.UserInputType] == key
                    end
                    if released then
                        pcall(options.callback, false)
                    end
                end)
            end
        end
        if changed and not silent and options.callback and self.mode ~= "Hold" then
            pcall(options.callback, nextValue)
        end
    end

    function self:get()
        return self.value
    end

    function self:isDown()
        return self.keyDown
    end

    function self:resetToDefault()
        self:set(self.default, true)
    end

    box.MouseButton1Click:Connect(function()
        if self.listening then
            library:endListening()
        else
            library:beginListening(self)
        end
    end)
    box.MouseEnter:Connect(function()
        hover.BackgroundTransparency = 0.6
    end)
    box.MouseLeave:Connect(function()
        hover.BackgroundTransparency = 1
    end)

    paint()
    library.keybinds[#library.keybinds + 1] = self
    self:attachDescription()
    self:attachContext(self.default)
    return self
end

local function comboText(names, value, multi, placeholder)
    if multi then
        local parts = {}
        for _, name in ipairs(names) do
            if value[name] then
                parts[#parts + 1] = name
            end
        end
        if #parts == 0 then
            return placeholder or "-"
        end
        return table.concat(parts, ", ")
    end
    return tostring(value or placeholder or "-")
end

local function comboItems(names, value, multi)
    local items = {}
    for index, name in ipairs(names) do
        items[index] = { text = name, selected = multi and value[name] == true or value == name }
    end
    return items
end

function section:dropdown(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.rightReserve = 130
    local names = {}
    for index, item in ipairs(options.items or {}) do
        if type(item) == "table" then
            names[index] = tostring(item.name or item[1] or item.text or item[2] or item)
        else
            names[index] = tostring(item)
        end
    end
    local multi = options.multi == true
    local self = control.new(self, "dropdown", settings)
    local row = self.row
    local combo, comboLabel = rowHover.comboButton(row, 108, self.rowHeight, "")
    self.combo = combo

    local value
    local stored = library.flags[self.flag]
    if multi then
        value = {}
        if type(stored) == "table" then
            for key, storedValue in pairs(stored) do
                value[key] = storedValue
            end
        elseif type(options.default) == "table" then
            for key, storedValue in pairs(options.default) do
                value[key] = storedValue
            end
        end
    else
        value = stored or options.default or names[1]
    end
    self.value = value
    self.multi = multi
    if multi then
        self.default = {}
        if type(options.default) == "table" then
            for key, defaultValue in pairs(options.default) do
                self.default[key] = defaultValue
            end
        end
    else
        self.default = options.default or names[1]
    end

    local function paint()
        comboLabel.Text = comboText(names, self.value, multi, options.placeholder)
        if self.flag then
            library.flags[self.flag] = self.value
        end
    end

    local function openPopup()
        self.window:closePopups()
        library:listPopup({
            window = self.window,
            anchor = combo,
            width = math.max(108, combo.AbsoluteSize.X),
            multi = multi,
            items = comboItems(names, self.value, multi),
            onPick = function(index)
                if multi then
                    self.value[names[index]] = not self.value[names[index]]
                    paint()
                    if options.callback then
                        library:safeCall("dropdown " .. self.name, options.callback, self.value)
                    end
                    library:log(self.name .. " -> " .. comboText(names, self.value, multi, options.placeholder))
                    task.defer(openPopup)
                else
                    local nextValue = names[index]
                    local changed = nextValue ~= self.value
                    self.value = nextValue
                    paint()
                    if changed and options.callback then
                        library:safeCall("dropdown " .. self.name, options.callback, nextValue)
                    end
                    if changed then
                        library:log(self.name .. " = " .. nextValue)
                    end
                end
            end,
        })
    end
    combo.MouseButton1Click:Connect(openPopup)

    function self:set(nextValue, silent)
        if multi then
            if type(nextValue) == "table" then
                self.value = copyTable(nextValue)
            elseif type(nextValue) == "string" then
                self.value[nextValue] = true
            end
        else
            self.value = tostring(nextValue)
        end
        paint()
        if not silent and options.callback then
            pcall(options.callback, self.value)
        end
    end

    function self:get()
        return self.value
    end

    function self:resetToDefault()
        if multi then
            self.value = {}
            for key, defaultValue in pairs(self.default) do
                self.value[key] = defaultValue
            end
        else
            self.value = self.default or names[1]
        end
        paint()
    end

    paint()
    self:attachDescription()
    self:attachContext(self.default)
    return self
end

function section:multiDropdown(options)
    options = copyTable(options or {})
    options.multi = true
    return section.dropdown(self, options)
end

function section:textbox(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.rightReserve = 130
    local self = control.new(self, "textbox", settings)
    local row = self.row
    local boxWidth = options.boxWidth or 108

    local box = create("Frame", {
        Name = "Box",
        BackgroundColor3 = palette.combo,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, boxWidth, 0, 24),
        ZIndex = 5,
    }, row)
    corner(box, 4)
    bind(box, "BackgroundColor3", "combo")
    local input = create("TextBox", {
        Name = "Input",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 8, 0, 0),
        Size = UDim2.new(1, -16, 1, 0),
        PlaceholderText = options.placeholder or "",
        PlaceholderColor3 = palette.placeholder,
        Text = "",
        TextSize = 14,
        TextColor3 = palette.text,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        ZIndex = 6,
    }, box)
    applyFont(input, "Regular")
    self.input = input

    local function apply(text, silent)
        if options.numeric then
            local number = tonumber(text)
            if number == nil then
                number = tonumber(self.value) or options.default or 0
            end
            if options.min then
                number = math.max(options.min, number)
            end
            if options.max then
                number = math.min(options.max, number)
            end
            text = tostring(number)
        end
        self.value = text
        input.Text = text
        if self.flag then
            library.flags[self.flag] = text
        end
        if not silent and options.callback then
            pcall(options.callback, text)
        end
    end

    local stored = library.flags[self.flag]
    self.value = stored ~= nil and stored or options.default or ""
    self.default = self.value
    input.Text = tostring(self.value)

    input.FocusLost:Connect(function()
        apply(input.Text)
        library:log(self.name .. " = " .. tostring(self.value))
    end)
    if options.live and not options.numeric then
        input:GetPropertyChangedSignal("Text"):Connect(function()
            apply(input.Text)
        end)
    end

    function self:set(nextValue, silent)
        apply(tostring(nextValue), silent)
    end

    function self:get()
        return self.value
    end

    function self:resetToDefault()
        apply(tostring(self.default), true)
    end

    onRefresh(function()
        input.TextColor3 = palette.text
        input.PlaceholderColor3 = palette.placeholder
    end)
    self:attachDescription()
    self:attachContext(self.default)
    return self
end

function section:input(options)
    return section.textbox(self, options)
end


local function hexColor(color)
    return string.format("#%02X%02X%02X", roundNumber(color.R * 255), roundNumber(color.G * 255), roundNumber(color.B * 255))
end

function section:colorPicker(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.rightReserve = 104
    local self = control.new(self, "colorPicker", settings)
    local row = self.row

    local stored = library.flags[self.flag]
    self.value = typeof(stored) == "Color3" and stored or options.default or palette.accent
    self.default = self.value

    local swatch = create("TextButton", {
        Name = "Swatch",
        BackgroundTransparency = 1,
        AutoButtonColor = false,
        Text = "",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, 64, 0, 24),
        ZIndex = 5,
    }, row)
    local swatchBg = create("Frame", {
        Name = "Bg",
        BackgroundColor3 = self.value,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 24, 0, 0),
        Size = UDim2.new(0, 40, 0, 24),
        ZIndex = 5,
    }, swatch)
    corner(swatchBg, 4)
    create("UIStroke", { Color = palette.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, swatchBg)
    local swatchHex = makeLabel(row, {
        Name = "Hex",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -80, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, 60, 0, 16),
        Text = "",
        TextSize = 12,
        TextColor3 = palette.crumb,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 4,
    }, "Regular")
    bind(swatchHex, "TextColor3", "crumb")

    local function paint()
        swatchBg.BackgroundColor3 = self.value
        swatchHex.Text = hexColor(self.value)
        if self.flag then
            library.flags[self.flag] = self.value
        end
    end
    paint()

    local function openPicker()
        local win = self.window
        win:closePopups()
        local pickerWidth, pickerHeight = 186, 236
        local frame = create("Frame", {
            Name = "ColorPicker",
            BackgroundColor3 = palette.popup,
            BorderSizePixel = 0,
            Size = UDim2.new(0, pickerWidth, 0, pickerHeight),
            ZIndex = 60,
            Active = true,
        }, win.root)
        corner(frame, 5)
        local frameStroke = create("UIStroke", {
            Color = palette.popupBorder,
            Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, frame)
        onRefresh(function()
            frame.BackgroundColor3 = palette.popup
            frameStroke.Color = palette.popupBorder
        end)

        local scale = win.scaleObject.Scale
        if scale <= 0 then
            scale = 1
        end
        local anchorPosition = swatch.AbsolutePosition
        local rootPosition = win.root.AbsolutePosition
        local offsetX = (anchorPosition.X - rootPosition.X) / scale - pickerWidth + 64
        local offsetY = (anchorPosition.Y - rootPosition.Y) / scale + 30
        local viewport = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
        if rootPosition.X + offsetX * scale + pickerWidth * scale > viewport.X - 6 then
            offsetX = (viewport.X - 6) / scale - rootPosition.X / scale - pickerWidth
        end
        if rootPosition.Y + offsetY * scale + pickerHeight * scale > viewport.Y - 6 then
            offsetY = (anchorPosition.Y - rootPosition.Y) / scale - pickerHeight - 8
        end
        frame.Position = UDim2.new(0, math.max(4, offsetX), 0, math.max(4, offsetY))

        makeLabel(frame, {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 10, 0, 8),
            Size = UDim2.new(1, -20, 0, 16),
            Text = "Pick color",
            TextSize = 13,
            TextColor3 = palette.title,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 61,
        }, "Regular")

        local areaWidth, areaHeight = pickerWidth - 20, 120
        local saturationArea = create("Frame", {
            Name = "Saturation",
            BackgroundColor3 = Color3.fromHSV(0, 1, 1),
            BorderSizePixel = 0,
            Position = UDim2.new(0, 10, 0, 28),
            Size = UDim2.new(0, areaWidth, 0, areaHeight),
            ZIndex = 61,
            ClipsDescendants = true,
        }, frame)
        corner(saturationArea, 4)
        local whiteOverlay = create("Frame", {
            Name = "White",
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 62,
        }, saturationArea)
        create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
        }, whiteOverlay)
        local blackOverlay = create("Frame", {
            Name = "Black",
            BackgroundColor3 = Color3.fromRGB(0, 0, 0),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 63,
        }, saturationArea)
        create("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(1, 0),
            }),
        }, blackOverlay)
        local saturationDot = create("Frame", {
            Name = "Dot",
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(0, 10, 0, 10),
            ZIndex = 65,
        }, saturationArea)
        corner(saturationDot, 5)
        create("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 1.5, Transparency = 0.4 }, saturationDot)

        local hueBar = create("Frame", {
            Name = "Hue",
            BorderSizePixel = 0,
            Position = UDim2.new(0, 10, 0, 158),
            Size = UDim2.new(0, areaWidth, 0, 14),
            ZIndex = 61,
            ClipsDescendants = true,
        }, frame)
        corner(hueBar, 3)
        local hueGradient = create("Frame", {
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 61,
        }, hueBar)
        local hueStops = {}
        for index = 0, 6 do
            hueStops[#hueStops + 1] = ColorSequenceKeypoint.new(index / 6, Color3.fromHSV(index / 6, 1, 1))
        end
        create("UIGradient", { Color = ColorSequence.new(hueStops) }, hueGradient)
        local hueKnob = create("Frame", {
            Name = "Knob",
            BackgroundColor3 = Color3.fromRGB(255, 255, 255),
            BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.new(0, 6, 0, 18),
            ZIndex = 64,
        }, hueBar)
        corner(hueKnob, 3)

        local preview = create("Frame", {
            Name = "Preview",
            BorderSizePixel = 0,
            Position = UDim2.new(0, 10, 0, 186),
            Size = UDim2.new(0, 52, 0, 26),
            ZIndex = 61,
        }, frame)
        corner(preview, 4)
        create("UIStroke", { Color = palette.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, preview)
        local hexInput = create("TextBox", {
            Name = "HexInput",
            BackgroundColor3 = palette.keyBox,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 68, 0, 186),
            Size = UDim2.new(1, -78, 0, 26),
            Text = "",
            PlaceholderText = "#RRGGBB",
            PlaceholderColor3 = palette.placeholder,
            TextSize = 14,
            TextColor3 = palette.keyText,
            ClearTextOnFocus = false,
            ZIndex = 61,
        }, frame)
        applyFont(hexInput, "Regular")
        corner(hexInput, 4)

        local hue, saturation, brightness = Color3.toHSV(self.value)
        local function applyColor(silent)
            self.value = Color3.fromHSV(hue, saturation, brightness)
            paint()
            saturationArea.BackgroundColor3 = Color3.fromHSV(hue, 1, 1)
            saturationDot.Position = UDim2.new(saturation, 0, 1 - brightness, 0)
            hueKnob.Position = UDim2.new(hue, 0, 0.5, 0)
            preview.BackgroundColor3 = self.value
            hexInput.Text = hexColor(self.value)
            if not silent and options.callback then
                pcall(options.callback, self.value)
            end
        end
        applyColor(true)

        local draggingSaturation, draggingHue = false, false
        local function setSaturation(position)
            local areaPosition = saturationArea.AbsolutePosition
            local areaSize = saturationArea.AbsoluteSize
            saturation = math.clamp((position.X - areaPosition.X) / areaSize.X, 0, 1)
            brightness = math.clamp(1 - (position.Y - areaPosition.Y) / areaSize.Y, 0, 1)
            applyColor()
        end
        local function setHue(position)
            local barPosition = hueBar.AbsolutePosition
            local barSize = hueBar.AbsoluteSize
            hue = math.clamp((position.X - barPosition.X) / barSize.X, 0, 1)
            applyColor()
        end

        local saturationHit = create("TextButton", {
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 64,
        }, saturationArea)
        saturationHit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingSaturation = true
                setSaturation(input.Position)
            end
        end)
        local hueHit = create("TextButton", {
            BackgroundTransparency = 1,
            AutoButtonColor = false,
            Text = "",
            Size = UDim2.new(1, 0, 1, 0),
            ZIndex = 64,
        }, hueBar)
        hueHit.InputBegan:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                draggingHue = true
                setHue(input.Position)
            end
        end)
        local moveConnection = userInput.InputChanged:Connect(function(input)
            if input.UserInputType ~= Enum.UserInputType.MouseMovement and input.UserInputType ~= Enum.UserInputType.Touch then
                return
            end
            if draggingSaturation then
                setSaturation(input.Position)
            elseif draggingHue then
                setHue(input.Position)
            end
        end)
        userInput.InputEnded:Connect(function(input)
            if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                if draggingSaturation or draggingHue then
                    draggingSaturation, draggingHue = false, false
                end
            end
        end)
        local function cleanup()
            moveConnection:Disconnect()
        end
        hexInput.FocusLost:Connect(function()
            library:log(self.name .. " hex input: " .. hexInput.Text)
            local raw = hexInput.Text:gsub("#", "")
            local red = tonumber(raw:sub(1, 2), 16)
            local green = tonumber(raw:sub(3, 4), 16)
            local blue = tonumber(raw:sub(5, 6), 16)
            if red and green and blue then
                hue, saturation, brightness = Color3.toHSV(Color3.fromRGB(red, green, blue))
                applyColor()
            else
                hexInput.Text = hexColor(self.value)
            end
        end)
        frame.Destroying:Connect(cleanup)
        win:addPopup(frame)
    end
    swatch.MouseButton1Click:Connect(openPicker)

    function self:set(nextColor, silent)
        if typeof(nextColor) == "Color3" then
            self.value = nextColor
            paint()
            if not silent and options.callback then
                pcall(options.callback, nextColor)
            end
        end
    end

    function self:get()
        return self.value
    end

    function self:resetToDefault()
        self:set(self.default)
    end

    self:attachDescription()
    self:attachContext(self.default)
    return self
end

function section:tags(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.rightReserve = 130
    local self = control.new(self, "tags", settings)
    local row = self.row
    local combo, comboLabel = rowHover.comboButton(row, 108, self.rowHeight, "")
    self.value = copyTable(options.default or {})

    local function paint()
        if #self.value == 0 then
            comboLabel.Text = options.placeholder or "-"
        else
            comboLabel.Text = table.concat(self.value, ", ")
        end
        if self.flag then
            library.flags[self.flag] = self.value
        end
    end
    paint()

    combo.MouseButton1Click:Connect(function()
        local win = self.window
        win:closePopups()
        local frame = create("Frame", {
            Name = "TagsPopup",
            BackgroundColor3 = palette.popup,
            BorderSizePixel = 0,
            Size = UDim2.new(0, 150, 0, 76),
            ZIndex = 60,
            Active = true,
        }, win.root)
        corner(frame, 5)
        local frameStroke = create("UIStroke", {
            Color = palette.popupBorder,
            Thickness = 1,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, frame)
        onRefresh(function()
            frame.BackgroundColor3 = palette.popup
            frameStroke.Color = palette.popupBorder
        end)
        local scale = win.scaleObject.Scale
        if scale <= 0 then
            scale = 1
        end
        local localPosition = rootLocalPosition(win, combo.AbsolutePosition)
        frame.Position = UDim2.new(0, localPosition.X + (combo.AbsoluteSize.X - 150 * scale) / scale, 0, localPosition.Y + combo.AbsoluteSize.Y / scale + 4)
        local entry = create("TextBox", {
            BackgroundColor3 = palette.keyBox,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 6, 0, 8),
            Size = UDim2.new(1, -12, 0, 26),
            PlaceholderText = "Add tag...",
            PlaceholderColor3 = palette.placeholder,
            Text = "",
            TextSize = 13,
            TextColor3 = palette.keyText,
            ClearTextOnFocus = false,
            ZIndex = 61,
        }, frame)
        applyFont(entry, "Regular")
        corner(entry, 4)
        local addButton = create("TextButton", {
            BackgroundColor3 = palette.accent,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 6, 0, 42),
            Size = UDim2.new(1, -12, 0, 26),
            Text = "Add",
            TextSize = 13,
            TextColor3 = Color3.fromRGB(255, 255, 255),
            AutoButtonColor = false,
            ZIndex = 61,
        }, frame)
        applyFont(addButton, "Medium")
        corner(addButton, 4)
        local function addTag()
            if entry.Text ~= "" then
                table.insert(self.value, entry.Text)
                entry.Text = ""
                paint()
                if options.callback then
                    pcall(options.callback, self.value)
                end
            end
        end
        addButton.MouseButton1Click:Connect(addTag)
        entry.FocusLost:Connect(function(enterPressed)
            if enterPressed then
                addTag()
            end
        end)
        win:addPopup(frame)
    end)

    function self:set(nextValue)
        if type(nextValue) == "table" then
            self.value = copyTable(nextValue)
            paint()
        end
    end

    function self:get()
        return self.value
    end

    self:attachDescription()
    return self
end

function section:searchBox(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.rightReserve = 130
    local self = control.new(self, "searchBox", settings)
    local row = self.row
    local boxWidth = options.boxWidth or 108

    local box = create("Frame", {
        Name = "Box",
        BackgroundColor3 = palette.combo,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -10, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, boxWidth, 0, 24),
        ZIndex = 5,
    }, row)
    corner(box, 4)
    bind(box, "BackgroundColor3", "combo")
    local searchIcon = makeIcon(box, "search", 13, palette.placeholder)
    searchIcon.Position = UDim2.new(0, 6, 0.5, 0)
    local input = create("TextBox", {
        Name = "Input",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 22, 0, 0),
        Size = UDim2.new(1, -26, 1, 0),
        PlaceholderText = options.placeholder or "Search",
        PlaceholderColor3 = palette.placeholder,
        Text = "",
        TextSize = 14,
        TextColor3 = palette.text,
        ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left,
        ClipsDescendants = true,
        ZIndex = 6,
    }, box)
    applyFont(input, "Regular")
    self.value = library.flags[self.flag] or options.default or ""
    input.Text = self.value
    input:GetPropertyChangedSignal("Text"):Connect(function()
        self.value = input.Text
        if self.flag then
            library.flags[self.flag] = self.value
        end
        if options.callback then
            pcall(options.callback, self.value)
        end
    end)
    function self:set(nextValue)
        self.value = tostring(nextValue or "")
        input.Text = self.value
    end
    function self:get()
        return self.value
    end
    onRefresh(function()
        input.TextColor3 = palette.text
        input.PlaceholderColor3 = palette.placeholder
        searchIcon.ImageColor3 = palette.placeholder
    end)
    return self
end

function section:progressBar(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 44
    settings.iconY = 22
    settings.labelY = 12
    settings.label = options.label ~= false
    local self = control.new(self, "progressBar", settings)
    local row = self.row

    local percentage = makeLabel(row, {
        Name = "Value",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0, 12),
        Size = UDim2.new(0, 60, 0, 16),
        Text = "0%",
        TextSize = 13,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Right,
        ZIndex = 4,
    }, "Regular")
    bind(percentage, "TextColor3", "text")
    local track = create("Frame", {
        Name = "Track",
        BackgroundColor3 = palette.sliderBg,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 12, 0, 27),
        Size = UDim2.new(1, -24, 0, 5),
        ZIndex = 4,
    }, row)
    corner(track, 3)
    bind(track, "BackgroundColor3", "sliderBg")
    local fill = create("Frame", {
        Name = "Fill",
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        Size = UDim2.new(0, 0, 1, 0),
        ZIndex = 5,
    }, track)
    corner(fill, 3)
    bind(fill, "BackgroundColor3", "accent")

    function self:setFraction(fraction)
        fraction = math.clamp(fraction or 0, 0, 1)
        self.value = fraction
        tween(fill, { Size = UDim2.new(fraction, 0, 1, 0) }, 0.15)
        percentage.Text = tostring(roundNumber(fraction * 100)) .. "%"
        if self.flag then
            library.flags[self.flag] = fraction
        end
    end
    function self:set(nextValue, silent)
        local fraction = tonumber(nextValue) or 0
        if options.max then
            fraction = fraction / options.max
        elseif fraction > 1 then
            fraction = fraction / 100
        end
        self:setFraction(fraction)
        if not silent and options.callback then
            pcall(options.callback, self.value)
        end
    end
    function self:get()
        return self.value
    end

    self:setFraction(options.default or 0)
    return self
end

function section:badge(options)
    options = options or {}
    local settings = copyTable(options)
    settings.height = 38
    settings.rightReserve = 120
    local self = control.new(self, "badge", settings)
    local row = self.row

    local pill = create("Frame", {
        Name = "Pill",
        BackgroundColor3 = palette.combo,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -12, 0, self.rowHeight * 0.5),
        Size = UDim2.new(0, 0, 0, 20),
        AutomaticSize = Enum.AutomaticSize.X,
        ZIndex = 5,
    }, row)
    corner(pill, 10)
    bind(pill, "BackgroundColor3", "combo")
    create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, pill)
    local textLabel = makeLabel(pill, {
        Name = "Text",
        BackgroundTransparency = 1,
        Size = UDim2.new(0, 0, 1, 0),
        AutomaticSize = Enum.AutomaticSize.X,
        Text = options.text or options.default or "",
        TextSize = 13,
        TextColor3 = palette.text,
        TextXAlignment = Enum.TextXAlignment.Center,
        ZIndex = 6,
    }, "Medium")
    bind(textLabel, "TextColor3", "text")
    self.value = options.text or options.default or ""

    function self:setText(nextText)
        self.value = tostring(nextText)
        textLabel.Text = self.value
    end
    function self:set(nextValue)
        self:setText(nextValue)
    end
    function self:get()
        return self.value
    end
    return self
end

function library:applyTheme()
    local nextPalette = buildPalette(library.settings.theme)
    for key in pairs(palette) do
        palette[key] = nil
    end
    for key, value in pairs(nextPalette) do
        palette[key] = value
    end
    for instance, details in pairs(themeBindings) do
        if instance.Parent ~= nil then
            local color = palette[details[2]]
            if color then
                instance[details[1]] = color
            end
        end
    end
    for instance, details in pairs(alphaBindings) do
        if instance.Parent ~= nil then
            instance[details[1]] = roleAlpha(details[2])
        end
    end
    refreshAll()
    blurManager:update()
    for _, win in ipairs(library.windows) do
        if win.activeTab then
            win.crumbPage.TextColor3 = palette.accent
        end
        win:applyScale()
    end
end

function library:setTheme(index)
    if index == 7 then
        library.settings.theme = 7
    else
        library.settings.theme = math.clamp(index or 1, 1, #themes)
    end
    library:applyTheme()
    library:log("Theme -> " .. ((themes[index] and themes[index].name) or "Custom"))
end

local watermarkFrame
local watermarkLabel
local watermarkGui
local function ensureWatermark()
    if watermarkFrame and watermarkFrame.Parent then
        return
    end
    watermarkGui = newScreenGui("UmbrellaWatermark", 98)
    watermarkFrame = create("Frame", {
        Name = "Watermark",
        BackgroundColor3 = Color3.fromRGB(10, 10, 12),
        BackgroundTransparency = 0.08,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0),
        Position = UDim2.new(0.5, 0, 0, 10),
        Size = UDim2.new(0, 200, 0, 26),
        ZIndex = 2,
    }, watermarkGui)
    corner(watermarkFrame, 13)
    local stroke = create("UIStroke", {
        Color = palette.popupBorder,
        Thickness = 1,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, watermarkFrame)
    local dot = create("Frame", {
        Name = "Dot",
        BackgroundColor3 = palette.accent,
        BorderSizePixel = 0,
        Position = UDim2.new(0, 10, 0.5, -3.5),
        Size = UDim2.new(0, 7, 0, 7),
    }, watermarkFrame)
    corner(dot, 4)
    watermarkLabel = makeLabel(watermarkFrame, {
        Name = "Text",
        Position = UDim2.new(0, 23, 0, 0),
        Size = UDim2.new(1, -33, 1, 0),
        Text = library.name or "Umbrella UI",
        TextSize = 13,
        TextColor3 = palette.textBright,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, "Medium")
    onRefresh(function()
        if dot.Parent then
            dot.BackgroundColor3 = palette.accent
            watermarkLabel.TextColor3 = palette.textBright
            stroke.Color = palette.popupBorder
        end
    end)
    task.spawn(function()
        while watermarkFrame and watermarkFrame.Parent do
            watermarkFrame.Visible = library.settings.watermark ~= false
            if watermarkFrame.Visible then
                local delta = runService.RenderStepped:Wait()
                local text = string.format("%s  |  %d FPS  |  %s", library.name or "Umbrella UI", math.floor(1 / math.max(delta, 1e-3)), os.date("%H:%M:%S"))
                watermarkLabel.Text = text
                watermarkFrame.Size = UDim2.new(0, 46 + #text * 6.6, 0, 26)
            else
                task.wait(0.5)
            end
        end
    end)
end

function library:setWatermark(text)
    library.name = text
    ensureWatermark()
    library:log("Watermark: " .. tostring(text))
end

local keyListenerInstalled = false
local function installKeyListener()
    if keyListenerInstalled then
        return
    end
    keyListenerInstalled = true
    userInput.InputBegan:Connect(function(input, processed)
        local captured = library.listening
        if captured then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local keyCode = input.KeyCode
                library:endListening()
                captured:set(keyCode == Enum.KeyCode.Escape and "None" or keyName(keyCode))
                library:log("Keybind captured: " .. captured.name .. " = " .. captured.value)
                return
            elseif mouseButtonNames[input.UserInputType] then
                library:endListening()
                captured:set(mouseButtonNames[input.UserInputType])
                return
            end
        end
        if processed then
            return
        end
        for _, keybind in ipairs(library.keybinds) do
            if keybind.value ~= "None" and not keybind.destroyed and keybind.mode ~= "Hold" then
                local pressed = false
                if input.UserInputType == Enum.UserInputType.Keyboard then
                    pressed = keyName(input.KeyCode) == keybind.value
                elseif mouseButtonNames[input.UserInputType] then
                    pressed = mouseButtonNames[input.UserInputType] == keybind.value
                end
                if pressed then
                    if keybind.keyDown then
                        return
                    end
                    keybind.toggled = not keybind.toggled
                    library:log("Keybind " .. keybind.name .. " (" .. keybind.value .. ") -> " .. tostring(keybind.toggled))
                    if keybind.callback then
                        library:safeCall("keybind " .. keybind.name, keybind.callback, keybind.toggled)
                    end
                end
            end
        end
    end)
    userInput.InputEnded:Connect(function(input)
        for _, keybind in ipairs(library.keybinds) do
            if keybind.value ~= "None" and not keybind.destroyed and keybind.mode == "Hold" then
                local released = false
                if input.UserInputType == Enum.UserInputType.Keyboard then
                    released = keyName(input.KeyCode) == keybind.value
                elseif mouseButtonNames[input.UserInputType] then
                    released = mouseButtonNames[input.UserInputType] == keybind.value
                end
                if released and keybind.keyDown then
                    keybind.keyDown = false
                    if keybind.callback then
                        library:safeCall("keybind " .. keybind.name, keybind.callback, false)
                    end
                end
            end
        end
    end)
end
library.installKeyListener = installKeyListener

local globalKeysInstalled = false
function library:installKeys()
    if globalKeysInstalled then
        return
    end
    globalKeysInstalled = true
    installKeyListener()
    userInput.InputBegan:Connect(function(input, processed)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then
            return
        end
        if library.listening then
            return
        end
        local toggleKey = library.settings.toggleKey
        local toggleName
        if type(toggleKey) == "string" then
            toggleName = toggleKey
        elseif typeof(toggleKey) == "EnumItem" then
            toggleName = keyName(toggleKey)
        end
        if toggleName and keyName(input.KeyCode) == toggleName then
            local typing = false
            for _, win in ipairs(library.windows) do
                if win.searchInput and win.searchInput:IsFocused() then
                    typing = true
                end
                for _, item in ipairs(library.controls) do
                    if item.input and item.input:IsFocused() then
                        typing = true
                    end
                end
            end
            if not typing then
                for _, win in ipairs(library.windows) do
                    win:toggle()
                end
            end
        end
        if input.KeyCode == Enum.KeyCode.Escape and not processed then
            for _, win in ipairs(library.windows) do
                if win.visible then
                    win:closePopups()
                end
            end
        end
    end)
    library:log("Global keys installed")
end

local function buildPage(win, name)
    local page = create("Frame", {
        Name = "Page_" .. name,
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Visible = false,
        ZIndex = 3,
        ClipsDescendants = true,
    }, win.pagesHolder)
    local header = create("Frame", {
        Name = "Header",
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 30),
        ZIndex = 3,
    }, page)
    local title = makeLabel(header, {
        Position = UDim2.new(0, 2, 0, 2),
        Size = UDim2.new(1, -60, 0, 20),
        Text = name,
        TextSize = 16,
        TextColor3 = palette.textBright,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, "Medium")
    bind(title, "TextColor3", "textBright")
    local closeButton = makeButton(header, {
        Name = "Close",
        AnchorPoint = Vector2.new(1, 0.5),
        Position = UDim2.new(1, -4, 0, 12),
        Size = UDim2.new(0, 24, 0, 24),
        ZIndex = 5,
    })
    local closeIcon = makeIcon(closeButton, "x", 14, palette.text)
    closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    closeButton.MouseButton1Click:Connect(function()
        win:closePage()
    end)
    local body = create("Frame", {
        Name = "Body",
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 0, 0, 34),
        Size = UDim2.new(1, 0, 1, -34),
        ZIndex = 3,
    }, page)
    return page, body
end

function window:openPage(key)
    if self.openPageKey == key then
        self:closePage()
        return
    end
    self:closePage()
    self.openPageKey = key
    for _, tab in ipairs(self.tabs) do
        tab.page.Visible = false
        for _, sub in ipairs(tab.subTabs) do
            sub.page.Visible = false
        end
    end
    if self.subTabHolder then
        self.subTabHolder.Visible = false
    end
    local page = self.pages[key]
    if not page.built then
        page.built = true
        page.build()
    end
    page.frame.Visible = true
    self:syncRail()
end

function window:closePage()
    if not self.openPageKey then
        return
    end
    local page = self.pages[self.openPageKey]
    if page then
        page.frame.Visible = false
    end
    self.openPageKey = nil
    self:syncSubTabs()
    self:syncRail()
end

function window:syncRail()
    local current = self.openPageKey
    local records = self.railButtons
    if not records then
        return
    end
    for _, record in ipairs(records) do
        local active
        if record.tab then
            active = current == nil and self.activeTab == record.tab and record.tab.active
        else
            active = current ~= nil and record.key == (current .. "_rail")
        end
        record.active = active
        record.bg.BackgroundTransparency = active and 0 or 1
        record.icon.ImageColor3 = active and palette.accent or palette.icon
        record.bar.Size = UDim2.new(0, 2, 0, active and 12 or 0)
    end
end

function window:toggleLog()
    self:openPage("log")
end

function window:toggleSettings()
    self:openPage("settings")
end

function window:openInfo()
    self:openPage("info")
end

function window:buildPages()
    local infoFrame, infoBody = buildPage(self, "Information")
    self.pages.info = { frame = infoFrame, build = function()
        local logo = create("ImageLabel", {
            BackgroundTransparency = 1,
            Image = library.assets.logo or "",
            Size = UDim2.new(0, 44, 0, 44),
            Position = UDim2.new(0, 2, 0, 4),
            ImageColor3 = Color3.fromRGB(255, 255, 255),
        }, infoBody)
        local name = makeLabel(infoBody, {
            Position = UDim2.new(0, 56, 0, 6),
            Size = UDim2.new(1, -60, 0, 20),
            Text = library.name or "Umbrella UI",
            TextSize = 18,
            TextColor3 = palette.textBright,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Medium")
        local version = makeLabel(infoBody, {
            Position = UDim2.new(0, 56, 0, 26),
            Size = UDim2.new(1, -60, 0, 18),
            Text = "version " .. library.version,
            TextSize = 13,
            TextColor3 = palette.title,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Regular")
        local card = create("Frame", {
            BackgroundColor3 = palette.card,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, 62),
            Size = UDim2.new(1, 0, 0, 132),
        }, infoBody)
        corner(card, 5)
        bind(card, "BackgroundColor3", "card")
        bind(create("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card), "Color", "cardBorder")
        local iconCount = 0
        for key in pairs(library.icons) do
            if key ~= "__fallback" then
                iconCount = iconCount + 1
            end
        end
        local blurText = blurManager.mode == "uiblur" and "UIBlur (native)" or "BlurEffect (fallback)"
        local lines = {
            "blur: " .. blurText,
            "icons loaded: " .. iconCount .. " / " .. #library.iconList,
            "theme: " .. ((themes[library.settings.theme] and themes[library.settings.theme].name) or "Custom"),
            "scale: " .. library.settings.scale .. "%   animation: " .. library.settings.animation .. "%",
            "toggle key: " .. keyName(library.settings.toggleKey),
        }
        for index, text in ipairs(lines) do
            makeLabel(card, {
                Position = UDim2.new(0, 12, 0, 8 + (index - 1) * 24),
                Size = UDim2.new(1, -24, 0, 20),
                Text = text,
                TextSize = 14,
                TextColor3 = palette.text,
                TextXAlignment = Enum.TextXAlignment.Left,
            }, "Regular")
        end
    end }

    local logFrame, logBody = buildPage(self, "Log")
    self.pages.log = { frame = logFrame, build = function()
        local liveLabel = makeLabel(logBody, {
            Position = UDim2.new(0, 2, 0, 2),
            Size = UDim2.new(0, 140, 0, 18),
            Text = "Live output",
            TextSize = 13,
            TextColor3 = palette.title,
            TextXAlignment = Enum.TextXAlignment.Left,
        }, "Regular")
        local scroller = create("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Position = UDim2.new(0, 0, 0, 26),
            Size = UDim2.new(1, 0, 1, -26),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = palette.accent,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, logBody)
        local lineHeight = 18
        local lines = {}
        local function pushLine(line)
            local index = #lines + 1
            local label = makeLabel(scroller, {
                Position = UDim2.new(0, 2, 0, (index - 1) * lineHeight),
                Size = UDim2.new(1, -12, 0, lineHeight),
                Text = line,
                TextSize = 13,
                TextColor3 = palette.text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
            }, "Regular")
            lines[index] = label
            scroller.CanvasSize = UDim2.new(0, 0, 0, index * lineHeight + 6)
            scroller.CanvasPosition = Vector2.new(0, math.max(0, index * lineHeight - scroller.AbsoluteSize.Y + lineHeight))
            if index > 200 then
                lines[1]:Destroy()
                table.remove(lines, 1)
                for lineIndex, lineLabel in ipairs(lines) do
                    lineLabel.Position = UDim2.new(0, 2, 0, (lineIndex - 1) * lineHeight)
                end
            end
        end
        for _, line in ipairs(library.logs) do
            pushLine(line)
        end
        library.logListeners[#library.logListeners + 1] = function(line)
            if line then
                task.defer(function()
                    if scroller.Parent then
                        pushLine(line)
                    end
                end)
            end
        end
    end }

    local settingsFrame, settingsBody = buildPage(self, "Settings")
    self.pages.settings = { frame = settingsFrame, build = function()
        local scroll = create("ScrollingFrame", {
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
            Size = UDim2.new(1, 0, 1, 0),
            CanvasSize = UDim2.new(0, 0, 0, 0),
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = palette.accent,
            ScrollingDirection = Enum.ScrollingDirection.Y,
        }, settingsBody)
        local fakeTab = { window = self, page = scroll, cards = {}, twoColumns = false, name = "Settings" }
        fakeTab.setActive = function() end
        self.settingsTab = fakeTab
        local mainCard = library.createSection(fakeTab, { name = "Main" })
        section.slider(mainCard, {
            name = "Menu Scale", icon = "expand", flag = "ui_scale",
            min = 100, max = 200, step = 25, default = library.settings.scale, suffix = "%",
            callback = function(value)
                library.settings.scale = roundNumber(value)
                library:applyTheme()
            end,
        })
        section.slider(mainCard, {
            name = "Animation Duration", icon = "clock", flag = "ui_animation",
            min = 10, max = 250, step = 5, default = library.settings.animation, suffix = "%",
            callback = function(value)
                library.settings.animation = roundNumber(value)
            end,
        })
        section.toggle(mainCard, {
            name = "Menu Blur", icon = "droplet", flag = "ui_blur", default = library.settings.blur,
            callback = function(value)
                library.settings.blur = value
                library:applyTheme()
            end,
        })
        section.toggle(mainCard, {
            name = "Disable Shadows", icon = "circle-half", flag = "ui_shadows", default = library.settings.shadows == false,
            callback = function(value)
                library.settings.shadows = not value
                library:applyTheme()
            end,
        })
        local visualCard = library.createSection(fakeTab, { name = "Visual" })
        section.slider(visualCard, {
            name = "Blur Factor", icon = "droplet", flag = "ui_blurFactor",
            min = 0.05, max = 1, decimals = 2, default = library.settings.blurFactor,
            callback = function(value)
                library.settings.blurFactor = value
                blurManager:update()
            end,
        })
        local themeRow = create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.new(0, 0, 0, 0),
            Size = UDim2.new(1, 0, 0, 44),
            ZIndex = 4,
        }, visualCard.frame)
        local themeLabel = makeLabel(themeRow, {
            Position = UDim2.new(0, 12, 0, 14),
            Size = UDim2.new(0, 90, 0, 16),
            Text = "Theme",
            TextSize = 15,
            TextColor3 = palette.text,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 4,
        }, "Regular")
        bind(themeLabel, "TextColor3", "text")
        self.themeRings = {}
        for index = 1, 7 do
            local theme = themes[index]
            local swatchColor = theme and theme.swatch or Color3.fromRGB(30, 30, 32)
            local accentColor = theme and theme.accent or library.settings.customAccent
            local button = makeButton(themeRow, {
                Position = UDim2.new(0, 95 + (index - 1) * 26, 0, 12),
                Size = UDim2.new(0, 22, 0, 22),
                ZIndex = 5,
            })
            local background = create("Frame", {
                BackgroundColor3 = swatchColor,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, 15, 0, 15),
                ZIndex = 5,
            }, button)
            corner(background, 8)
            local dot = create("Frame", {
                BackgroundColor3 = accentColor,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, 8, 0, 8),
                ZIndex = 6,
            }, button)
            corner(dot, 4)
            local ring = create("Frame", {
                BackgroundTransparency = 1,
                BorderSizePixel = 0,
                AnchorPoint = Vector2.new(0.5, 0.5),
                Position = UDim2.new(0.5, 0, 0.5, 0),
                Size = UDim2.new(0, 19, 0, 19),
                ZIndex = 6,
            }, button)
            corner(ring, 10)
            self.themeRings[index] = create("UIStroke", {
                Color = accentColor,
                Thickness = 1.3,
                Enabled = library.settings.theme == index,
                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            }, ring)
            if index == 7 then
                local plus = makeIcon(button, "plus", 11, palette.text)
                plus.AnchorPoint = Vector2.new(0.5, 0.5)
                plus.Position = UDim2.new(0.5, 0, 0.5, 0)
            end
            button.MouseButton1Click:Connect(function()
                library:setTheme(index)
                for ringIndex, ringStroke in ipairs(self.themeRings) do
                    ringStroke.Enabled = library.settings.theme == ringIndex
                end
                library:notify("Theme: " .. ((themes[index] and themes[index].name) or "Custom"), { icon = "palette" })
            end)
        end
        onRefresh(function()
            for index, ringStroke in ipairs(self.themeRings) do
                local theme = themes[index]
                ringStroke.Color = theme and theme.accent or library.settings.customAccent
            end
        end)
        local spacer = create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0) }, visualCard.frame)
        local baseHeight = visualCard.headerHeight
        for _, row in ipairs(visualCard.rows) do
            baseHeight = baseHeight + row.height
        end
        themeRow.Position = UDim2.new(0, 0, 0, baseHeight)
        visualCard.rows[#visualCard.rows + 1] = { frame = themeRow, height = 46, visible = true, searchVisible = true, name = "Theme" }
        library.layoutTab(fakeTab)
    end }
end

function library:show()
    for _, win in ipairs(library.windows) do
        win:show()
    end
end

function library:hide()
    for _, win in ipairs(library.windows) do
        win:hide()
    end
end

function library:getWindow(id)
    for _, win in ipairs(library.windows) do
        if win.id == id then
            return win
        end
    end
    return library.windows[1]
end

function library:unload()
    for _, win in ipairs(copyTable(library.windows)) do
        pcall(function()
            win:destroy()
        end)
    end
    library.windows = {}
    if watermarkGui then
        pcall(function()
            watermarkGui:Destroy()
        end)
        watermarkGui = nil
        watermarkFrame = nil
    end
    library:log("Unloaded")
end

library:applyTheme()
library:log("Umbrella UI ready")
return library
