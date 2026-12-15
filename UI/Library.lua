--[[
================================================================================
  UmbrellaUI v1.0.0
  A WindUI / Blossom style UI library for Roblox client scripts.
  Visual language: dark glass, red accent, soft rounded cards, sidebar tabs.
  Inspired by the "Heroes Overlay / UmbrellaMenu" ImGui replica.

  License: MIT
  ---------------------------------------------------------------------------
  QUICK START
    local UI = loadstring(readfile("UI/library/UmbrellaUI.lua"))() -- or require
    UI:LoadAssets("UI/Assets")            -- icons (uses executor getcustomasset)
    local Win = UI:Window({ Title = "Umbrella UI" })
    local Tab = Win:Tab({ Name = "Main", Icon = "star" })
    local Sec = Tab:Section({ Name = "General" })
    Sec:Toggle({ Name = "Enable", Icon = "check", Flag = "enable", Default = true,
                 Callback = function(v) print("enable", v) end })
    Sec:Slider({ Name = "Radius", Min = 80, Max = 1000, Suffix = "px", Default = 110 })
    Sec:Dropdown({ Name = "Show On", Items = {"Enemies","Allies","Local"}, Multi = true })
    Sec:Keybind({ Name = "Toggle Key", Default = "Insert" })
  ---------------------------------------------------------------------------
  See README.md for the full API.
================================================================================
]]

local UI = {}
UI.Version = "1.0.0"
UI.Flags = {}          -- Values of all controls (by Flag)
UI.Windows = {}        -- Created windows
UI.Controls = {}       -- Every registered control (config save/load)
UI.Keybinds = {}       -- Keybind controls (global key processing)
UI.Icons = {}          -- name -> image asset id (filled by UI:LoadAssets / UI:SetIcon)
UI.IconIds = {}        -- optional manual map. name -> "rbxassetid://..."
UI.AssetFolder = "UI/Assets"
UI.Assets = { Logo = "" }
UI.Watermarks = {}

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local TextService = game:GetService("TextService")

-- ============================================================================
-- Small helpers
-- ============================================================================
local function Create(className, props, parent)
    local inst = Instance.new(className)
    if props then
        for k, v in pairs(props) do
            if k ~= "Parent" then
                local ok = pcall(function() inst[k] = v end)
                if not ok then
                    -- try a soft assignment without erroring the whole UI
                    pcall(function() inst[k] = v end)
                end
            end
        end
    end
    if parent then inst.Parent = parent end
    return inst
end

local function Connect(signal, fn)
    if signal and signal.Connect then
        return signal:Connect(fn)
    end
    return nil
end

local function Disconnect(conn)
    if conn then pcall(function() conn:Disconnect() end) end
end

local function Clamp(v, a, b)
    if v < a then return a end
    if v > b then return b end
    return v
end

local function Round(v) return math.floor(v + 0.5) end

local function NormalizeFlag(s)
    s = tostring(s or "flag")
    s = s:gsub("%s+", "_")
    s = s:gsub("[^%w_]", "")
    return s
end

local function Truncate(s, n)
    if #s <= n then return s end
    return s:sub(1, n - 1) .. "..."
end

local function CopyTable(t)
    local out = {}
    for k, v in pairs(t) do out[k] = v end
    return out
end

-- Tween helper: every duration is multiplied by the global "Animation Duration" setting (10..250%)
local function Tween(inst, props, duration, style, dir)
    local mul = (UI.Settings and UI.Settings.AnimDur or 120) / 100
    local info = TweenInfo.new(
        math.max(0.01, (duration or 0.14) * mul),
        style or Enum.EasingStyle.Quad,
        dir or Enum.EasingDirection.Out
    )
    local tw = TweenService:Create(inst, info, props)
    tw:Play()
    return tw
end

-- ============================================================================
-- Fonts (built-in Gotham SSm; falls back to legacy Enum.Font)
-- ============================================================================
local FontCache = {}
local function GetFont(weight)
    weight = weight or "Regular"
    if FontCache[weight] ~= nil then return FontCache[weight] end
    local ok, f = pcall(function()
        local w = Enum.FontWeight[weight]
        return Font.new("rbxasset://fonts/families/GothamSSm.json", w, Enum.FontStyle.Normal)
    end)
    if ok and f then
        FontCache[weight] = f
        return f
    end
    FontCache[weight] = false
    return false
end
local function ApplyFont(obj, weight)
    weight = weight or "Regular"
    local f = GetFont(weight)
    if f then
        pcall(function() obj.FontFace = f end)
    else
        local legacy = Enum.Font.Gotham
        if weight == "Bold" then legacy = Enum.Font.GothamBold
        elseif weight == "Medium" or weight == "SemiBold" then legacy = Enum.Font.GothamMedium end
        pcall(function() obj.Font = legacy end)
    end
end

-- ============================================================================
-- Settings (global, changed by UI:SettingsWindow or directly)
-- ============================================================================
UI.Settings = {
    Scale        = 100,                        -- 100 / 125 / 150 / 175 / 200 ("Menu Scale")
    AnimDur      = 120,                        -- 10..250  ("Animation Duration", %)
    Blur         = true,                       -- native UIBlur (or BlurEffect fallback)
    BlurFactor   = 0.55,                       -- 0.05..1  ("Menu Blur Factor")
    Theme        = 1,                          -- index in UI.Themes (7 = custom)
    CustomAccent = Color3.fromRGB(207, 54, 54),-- used when Theme == 7
    ToggleKey    = Enum.KeyCode.Insert,        -- global show/hide key ("Menu Bind")
    Watermark    = true,
    CloseButton  = true,
}

-- ============================================================================
-- Themes & palette (colors taken from the C++ "Heroes Overlay" replica)
-- ============================================================================
UI.Themes = {
    { Name = "Umbrella", Swatch = Color3.fromRGB(16, 17, 21),  Accent = Color3.fromRGB(207, 54, 54), Light = false, Tint = Vector3.new(1, 2, 6) },
    { Name = "Light",    Swatch = Color3.fromRGB(230,230,230), Accent = Color3.fromRGB(207, 54, 54), Light = true,  Tint = Vector3.new(0, 0, 0) },
    { Name = "Crimson",  Swatch = Color3.fromRGB(18, 10, 10),  Accent = Color3.fromRGB(239, 59, 59), Light = false, Tint = Vector3.new(0, 0, 0) },
    { Name = "Rose",     Swatch = Color3.fromRGB(14, 15, 22),  Accent = Color3.fromRGB(224, 94, 142), Light = false, Tint = Vector3.new(-1, 0, 6) },
    { Name = "Mono",     Swatch = Color3.fromRGB(6, 6, 6),     Accent = Color3.fromRGB(118,118,118), Light = false, Tint = Vector3.new(-6, -6, -6) },
    { Name = "Frost",    Swatch = Color3.fromRGB(14, 16, 20),  Accent = Color3.fromRGB(125,158,203), Light = false, Tint = Vector3.new(-1, 1, 5) },
}
UI.ThemeCount = 6 -- real (non custom) themes

local P = {} -- current palette (Color3 values)
UI.Palette = P

local function ClampByte(n) return math.clamp and math.clamp(n, 0, 255) or math.max(0, math.min(255, n)) end

local function BuildPalette(themeIndex, customAccent)
    local th = UI.Themes[themeIndex]
    local out = {}
    local accent
    if th then accent = th.Accent else accent = customAccent or UI.Settings.CustomAccent end
    out.accent = accent
    out.white = Color3.fromRGB(255, 255, 255)

    local function Tint(r, g, b, t)
        t = t or Vector3.new(0, 0, 0)
        return Color3.fromRGB(ClampByte(r + t.X), ClampByte(g + t.Y), ClampByte(b + t.Z))
    end

    if th and th.Light then
        out.side       = Color3.fromRGB(238, 238, 240)
        out.content    = Color3.fromRGB(226, 226, 230)
        out.border1    = Color3.fromRGB(214, 214, 219)
        out.border2    = Color3.fromRGB(218, 218, 222)
        out.outer      = Color3.fromRGB(205, 205, 210)
        out.card       = Color3.fromRGB(247, 247, 248)
        out.cardBorder = Color3.fromRGB(218, 218, 222)
        out.sep        = Color3.fromRGB(230, 230, 233)
        out.sel        = Color3.fromRGB(222, 226, 230)
        out.combo      = Color3.fromRGB(234, 235, 238)
        out.comboHover = Color3.fromRGB(224, 226, 230)
        out.text       = Color3.fromRGB(78, 78, 82)
        out.textBright = Color3.fromRGB(18, 18, 20)
        out.title      = Color3.fromRGB(120, 120, 126)
        out.sideText   = Color3.fromRGB(92, 95, 105)
        out.icon       = Color3.fromRGB(70, 72, 82)
        out.crumb      = Color3.fromRGB(140, 145, 155)
        out.hdrIcon    = Color3.fromRGB(140, 140, 145)
        out.placeholder= Color3.fromRGB(140, 140, 145)
        out.iconOff    = Color3.fromRGB(165, 165, 170)
        out.offTrack   = Color3.fromRGB(222, 223, 227)
        out.knobOff    = Color3.fromRGB(170, 170, 175)
        out.sliderBg   = Color3.fromRGB(220, 222, 228)
        out.knob       = Color3.fromRGB(255, 255, 255)
        out.popup      = Color3.fromRGB(250, 250, 251)
        out.popupBorder= Color3.fromRGB(214, 214, 218)
        out.popupSep   = Color3.fromRGB(232, 232, 236)
        out.keyBox     = Color3.fromRGB(226, 228, 233)
        out.keyText    = Color3.fromRGB(60, 60, 64)
        out.winBorder  = Color3.fromRGB(210, 210, 214)
        out.searchBorder = Color3.fromRGB(222, 222, 226)
        out.dim        = Color3.fromRGB(0, 0, 0)
        out.light      = true
    else
        local t = (th and th.Tint) or Vector3.new(0, 0, 0)
        out.side       = Tint(19, 19, 20, t)
        out.content    = Tint(9, 9, 9, t)
        out.border1    = Tint(32, 32, 37, t)
        out.border2    = Tint(26, 26, 29, t)
        out.outer      = Tint(30, 30, 34, t)
        out.card       = Tint(15, 15, 15, t)
        out.cardBorder = Tint(26, 26, 26, t)
        out.sep        = Tint(27, 27, 30, t)
        out.sel        = Tint(22, 28, 30, t)
        out.combo      = Tint(22, 25, 28, t)
        out.comboHover = Tint(30, 33, 37, t)
        out.text       = Color3.fromRGB(175, 175, 175)
        out.textBright = Color3.fromRGB(245, 245, 245)
        out.title      = Color3.fromRGB(142, 142, 142)
        out.sideText   = Color3.fromRGB(150, 153, 163)
        out.icon       = Color3.fromRGB(204, 207, 221)
        out.crumb      = Color3.fromRGB(84, 89, 100)
        out.hdrIcon    = Color3.fromRGB(109, 109, 109)
        out.placeholder= Color3.fromRGB(111, 111, 111)
        out.iconOff    = Color3.fromRGB(102, 102, 102)
        out.offTrack   = Tint(23, 24, 27, t)
        out.knobOff    = Color3.fromRGB(102, 102, 102)
        out.sliderBg   = Tint(35, 38, 45, t)
        out.knob       = Color3.fromRGB(255, 255, 255)
        out.popup      = Tint(22, 22, 22, t)
        out.popupBorder= Tint(38, 38, 38, t)
        out.popupSep   = Tint(31, 31, 33, t)
        out.keyBox     = Tint(36, 39, 44, t)
        out.keyText    = Color3.fromRGB(172, 172, 172)
        out.winBorder  = Tint(26, 26, 26, t)
        out.searchBorder = Tint(23, 23, 23, t)
        out.dim        = Color3.fromRGB(0, 0, 0)
        out.light      = false
    end
    return out
end

-- Theme bindings: {inst, property, role}
local ThemeBinds = {}
local AlphaBinds = {}   -- {inst, property, role}  role = "window" | "sidebar" | "card"
local RefreshList = {}  -- functions called on theme / blur change

local function Bind(inst, prop, role)
    ThemeBinds[#ThemeBinds + 1] = { inst, prop, role }
    inst[prop] = P[role]
    return inst
end

local function BindAlpha(inst, prop, role)
    AlphaBinds[#AlphaBinds + 1] = { inst, prop, role }
    inst[prop] = 0
    return inst
end

local function OnRefresh(fn)
    RefreshList[#RefreshList + 1] = fn
end

-- background transparency roles (glassy look when blur is on)
local function AlphaFor(role)
    if not UI.Settings.Blur then return 0 end
    if role == "window" then return 0.12 end
    if role == "sidebar" then return 0.30 end
    if role == "card" then return 0.45 end
    if role == "row" then return 0.0 end
    return 0
end

local ApplyTheme -- defined later (needs blur updater). Declared here for forward use.

-- ============================================================================
-- Assets: loading icons from the Assets folder with the executor
-- ============================================================================
local function ReadAsset(path)
    local ok, content = pcall(function()
        if readfile and isfile and isfile(path) then return readfile(path) end
        return nil
    end)
    if ok and content and #content > 0 then return content end
    return nil
end

-- Register a single icon from a file path
function UI:RegisterIconFile(name, path)
    if self.IconIds[name] then
        self.Icons[name] = self.IconIds[name]
        return self.Icons[name]
    end
    local content = ReadAsset(path)
    if not content then return nil end
    local ok, id = pcall(function()
        if getcustomasset then return getcustomasset(path) end
        error("getcustomasset is not available")
    end)
    if ok and id then
        self.Icons[name] = id
        return id
    end
    return nil
end

-- Load every icon from <folder>/Icons/*.png (or .svg). Uses cached list file when available
-- (listfiles may not exist in some executors).
function UI:LoadAssets(folder)
    folder = folder or self.AssetFolder
    self.AssetFolder = folder
    local loaded, failed = 0, 0
    local list = nil
    local okList = pcall(function()
        if listfiles then list = listfiles(folder .. "/Icons") end
    end)
    if not (okList and list) then
        -- fallback: try known names from UI.IconNames
        list = {}
        for _, n in ipairs(self.IconNames or {}) do
            for _, ext in ipairs({".png", ".svg"}) do
                local p = folder .. "/Icons/" .. n .. ext
                local okf, exists = pcall(function() return isfile and isfile(p) end)
                if okf and exists then list[#list + 1] = p end
            end
        end
    end
    for _, file in ipairs(list) do
        local name = tostring(file):match("([^/\\]+)%.%w+$")
        if name then
            local id = self:RegisterIconFile(name, file)
            if id then loaded = loaded + 1 else failed = failed + 1 end
        end
    end
    -- logo
    for _, ext in ipairs({".png", ".svg"}) do
        local p = folder .. "/Logo/logo" .. ext
        local okf, exists = pcall(function() return isfile and isfile(p) end)
        if okf and exists then
            self:RegisterIconFile("__logo", p)
            if self.Icons["__logo"] then self.Assets.Logo = self.Icons["__logo"] end
            break
        end
    end
    for _, fn in ipairs(RefreshList) do pcall(fn) end
    return loaded, failed
end

-- Manual icon setter: UI:SetIcon("gear", "rbxassetid://123")
function UI:SetIcon(name, assetId)
    self.IconIds[name] = assetId
    self.Icons[name] = assetId
    for _, fn in ipairs(RefreshList) do pcall(fn) end
end
function UI:GetIcon(name)
    if not name then return nil end
    if self.Icons[name] then return self.Icons[name] end
    if self.IconIds[name] then
        self.Icons[name] = self.IconIds[name]
        return self.Icons[name]
    end
    -- try lazy file load
    local folder = self.AssetFolder or "UI/Assets"
    for _, ext in ipairs({".png", ".svg"}) do
        local id = self:RegisterIconFile(name, folder .. "/Icons/" .. name .. ext)
        if id then return id end
    end
    return nil
end

-- ============================================================================
-- Blur manager — uses the new native UIBlur (2025), falls back to BlurEffect
--   UIBlur: child of a GuiObject, blurs everything behind its parent.
--   Props: Strength (Light/Medium/Heavy), Color, Transparency, Enabled.
--   Limits (client): max 10 active blurs, combined area <= 1.5x screen.
--   No effect inside CanvasGroup / SurfaceGui / BillboardGui.
-- ============================================================================
local BlurManager = { items = {}, fallback = nil, lastMode = "none" }
UI.BlurManager = BlurManager

local function UIScaleOf()
    return (UI.Settings.Scale or 100) / 100
end

function BlurManager:SetFallback(enabled)
    -- Global BlurEffect on the camera (old technique) — only when UIBlur is unavailable
    local cam = workspace.CurrentCamera
    if not cam then return end
    if enabled then
        if not self.fallback or not self.fallback.Parent then
            self.fallback = Lighting:FindFirstChild("UmbrellaUI_BlurEffect")
            if not self.fallback then
                self.fallback = Instance.new("BlurEffect")
                self.fallback.Name = "UmbrellaUI_BlurEffect"
                self.fallback.Parent = Lighting
            end
        end
        self.fallback.Enabled = true
        local strength = 6 + 20 * (UI.Settings.BlurFactor or 0.5)
        Tween(self.fallback, { Size = strength }, 0.15)
    else
        if self.fallback and self.fallback.Parent then
            local tw = Tween(self.fallback, { Size = 0, Enabled = false }, 0.15)
            task.delay(0.2, function()
                if self.fallback and self.fallback.Parent then self.fallback:Destroy() end
                self.fallback = nil
            end)
        end
    end
end

function BlurManager:Attach(host, strengthName, check)
    -- host: a Frame (GuiObject). Returns a blur record.
    if not host then return nil end
    local rec = { host = host, uiBlur = nil, enabled = false, check = check }
    local ok, blur = pcall(function() return Instance.new("UIBlur") end)
    if ok and blur then
        blur.Name = "UmbrellaBlur"
        blur.Strength = strengthName or Enum.UIBlurStrength.Medium
        blur.Color = Color3.fromRGB(0, 0, 0)
        blur.Enabled = UI.Settings.Blur
        blur.Transparency = UI.Settings.Blur and 0.25 or 1
        blur.Parent = host
        rec.uiBlur = blur
        self.lastMode = "uiblur"
    else
        self.lastMode = "blureffect"
    end
    self.items[#self.items + 1] = rec
    self:Update()
    return rec
end

function BlurManager:Detach(rec)
    if not rec then return end
    if rec.uiBlur then pcall(function() rec.uiBlur:Destroy() end) end
    for i, r in ipairs(self.items) do
        if r == rec then table.remove(self.items, i) break end
    end
end

function BlurManager:Update()
    local on = UI.Settings.Blur == true
    local anyBlur = false
    local factor = Clamp(UI.Settings.BlurFactor or 0.5, 0.05, 1)
    for _, rec in ipairs(self.items) do
        if rec.uiBlur then
            local visible
            if rec.check then
                local okc, res = pcall(rec.check)
                visible = on and okc and res == true
            else
                visible = on and rec.host ~= nil and rec.host.Parent ~= nil and rec.host.Visible
            end
            rec.uiBlur.Enabled = visible
            if visible then
                anyBlur = true
                -- map factor to UIBlur strength
                if factor < 0.34 then rec.uiBlur.Strength = Enum.UIBlurStrength.Light
                elseif factor < 0.67 then rec.uiBlur.Strength = Enum.UIBlurStrength.Medium
                else rec.uiBlur.Strength = Enum.UIBlurStrength.Heavy end
                rec.uiBlur.Transparency = Clamp(0.55 - factor * 0.6, 0.05, 0.9)
            end
        end
    end
    if self.lastMode == "blureffect" then
        self:SetFallback(on and anyBlur)
    end
end

function BlurManager:AnyVisible()
    for _, rec in ipairs(self.items) do
        if rec.uiBlur and rec.uiBlur.Enabled then return true end
    end
    return false
end

-- ============================================================================
-- Notifications (toasts, bottom-right like the original) + Log
-- ============================================================================
UI.Log = {}
function UI:Log(text)
    local line = string.format("[%7.2f] %s", os.clock() % 1000, tostring(text))
    self.Log[#self.Log + 1] = line
    if #self.Log > 200 then table.remove(self.Log, 1) end
end

local ToastGui
local function EnsureToastGui()
    if ToastGui and ToastGui.Parent then return ToastGui end
    ToastGui = Create("ScreenGui", {
        Name = "UmbrellaUI_Toasts",
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 99999,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    }, game:GetService("CoreGui") or Players.LocalPlayer:WaitForChild("PlayerGui"))
    return ToastGui
end

function UI:Notify(text, opts)
    opts = opts or {}
    local parent = opts.Parent or EnsureToastGui()
    local life = opts.Lifetime or 3.2
    local scale = UI.Settings.Scale / 100
    local width = 46 * scale -- icon + paddings, text measured below
    local holder = Create("Frame", {
        Name = "Toast",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(1, 1),
        Position = UDim2.new(1, -20 * scale + 40, 1, -20 * scale),
        AutomaticSize = Enum.AutomaticSize.X,
        Size = UDim2.new(0, 0, 0, 36 * scale),
        Visible = false,
    }, parent)
    local bg = Create("Frame", {
        Name = "Bg",
        BackgroundColor3 = P.popup,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundTransparency = 0,
    }, holder)
    Create("UICorner", { CornerRadius = UDim.new(0, 12 * scale) }, bg)
    Create("UIStroke", { Color = P.popupBorder, Thickness = 1 }, bg)
    local stripe = Create("Frame", {
        BackgroundColor3 = P.accent, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 8 * scale), Size = UDim2.new(0, 2.5 * scale, 1, -16 * scale),
    }, bg)
    Create("UICorner", { CornerRadius = UDim.new(1, 0) }, stripe)
    local icon = Create("ImageLabel", {
        BackgroundTransparency = 1,
        Image = self:GetIcon(opts.Icon or "bell") or "",
        ImageColor3 = P.accent,
        ImageSize = UDim2.new(0, 15 * scale, 0, 15 * scale),
        Position = UDim2.new(0, 14 * scale, 0.5, -7.5 * scale),
        Size = UDim2.new(0, 15 * scale, 0, 15 * scale),
        Visible = (self:GetIcon(opts.Icon or "bell") ~= nil),
    }, bg)
    local label = Create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(0, 38 * scale, 0, 0),
        Size = UDim2.new(1, -52 * scale, 1, 0),
        Font = Enum.Font.Gotham, -- overridden below by ApplyFont
        Text = tostring(text),
        TextColor3 = P.textBright,
        TextSize = 14 * scale,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        AutomaticSize = Enum.AutomaticSize.X,
    }, bg)
    ApplyFont(label, "Medium")
    -- measure: set min width
    local ts = TextService:GetTextSize(tostring(text), 14 * scale, Enum.Font.Gotham, Vector2.new(400, 100))
    holder.Size = UDim2.new(0, ts.X + 66 * scale, 0, 36 * scale)
    -- animate in
    holder.Visible = true
    Tween(holder, { Position = UDim2.new(1, -20 * scale, 1, -20 * scale) }, 0.22)
    task.delay(life, function()
        if not holder.Parent then return end
        Tween(holder, { Position = UDim2.new(1, 10, 1, -20 * scale) }, 0.18)
        task.delay(0.22, function() if holder then holder:Destroy() end end)
    end)
    return holder
end

local function Notify(text, opts) return UI:Notify(text, opts) end

-- ============================================================================
-- Shared visual helpers
-- ============================================================================
local function SafeParentGui()
    local ok, cg = pcall(function() return game:GetService("CoreGui") end)
    if ok and cg then return cg end
    return Players.LocalPlayer:WaitForChild("PlayerGui")
end

local GuiCounter = 0
local function NewScreenGui(name)
    GuiCounter = GuiCounter + 1
    return Create("ScreenGui", {
        Name = name .. "_" .. GuiCounter,
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        DisplayOrder = 100 + GuiCounter,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        Enabled = false,
    }, SafeParentGui())
end

-- Image icon with lazy asset loading. Returns ImageLabel with attribute "iconVisible".
local function MakeIcon(parent, name, size, color)
    local img = Create("ImageLabel", {
        Name = "Icon_" .. tostring(name),
        BackgroundTransparency = 1,
        Image = "",
        ImageColor3 = color or P.text,
        ImageTransparency = 0,
        Size = UDim2.new(0, size, 0, size),
        AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 0, 0.5, 0),
        ScaleType = Enum.ScaleType.Fit,
        ZIndex = 2,
    }, parent)
    img:SetAttribute("iconName", name or "")
    local function refresh()
        local id = UI:GetIcon(name)
        img.Image = id or ""
        img.Visible = (id ~= nil) and (img:GetAttribute("iconVisible") ~= false)
    end
    img:SetAttribute("iconVisible", true)
    OnRefresh(refresh)
    refresh()
    return img
end

local function SetIconVisible(img, visible)
    if not img then return end
    img:SetAttribute("iconVisible", visible == true)
    local id = UI:GetIcon(img:GetAttribute("iconName"))
    img.Image = id or img.Image
    img.Visible = (visible == true) and (id ~= nil)
end

local function MakeCorner(parent, radius)
    return Create("UICorner", { CornerRadius = UDim.new(0, radius) }, parent)
end

local function MakeStroke(parent, color, thickness, role)
    local s = Create("UIStroke", { Color = color or P.cardBorder, Thickness = thickness or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, parent)
    if role then Bind(s, "Color", role) end
    return s
end

local function MakeLabel(parent, props, weight)
    local lbl = Create("TextLabel", props, parent)
    lbl.BackgroundTransparency = lbl.BackgroundTransparency == 0 and 1 or lbl.BackgroundTransparency
    lbl.BorderSizePixel = 0
    ApplyFont(lbl, weight or "Regular")
    return lbl
end

-- global tooltip
local TipGui, TipLabel
function UI:Tooltip(text, x, y)
    if not text or text == "" then
        if TipGui then TipGui.Enabled = false end
        return
    end
    if not TipGui then
        TipGui = Create("ScreenGui", { Name = "UmbrellaUI_Tooltip", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 100000, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, SafeParentGui())
        local holder = Create("Frame", { Name = "Tip", BackgroundColor3 = P.popup, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.XY, Size = UDim2.new(0, 0, 0, 22), ZIndex = 1 }, TipGui)
        MakeCorner(holder, 6)
        MakeStroke(holder, P.popupBorder, 1)
        Create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) }, holder)
        TipLabel = MakeLabel(holder, { Text = "", TextSize = 13, TextColor3 = P.textBright, Size = UDim2.new(0, 0, 0, 16), AutomaticSize = Enum.AutomaticSize.X, TextXAlignment = Enum.TextXAlignment.Left }, "Regular")
        TipGui:SetAttribute("holder", holder)
    end
    local holder = TipGui:FindFirstChild("Tip")
    TipLabel.Text = text
    TipGui.Enabled = true
    holder.Position = UDim2.new(0, x + 14, 0, y - 28)
end
UI.HideTooltip = function() if TipGui then TipGui.Enabled = false end end

-- drag helper (moves window around the screen)
local function MakeDraggable(handle, target, getScale)
    local dragging, dragStart, startPos = false, nil, nil
    local function update(input)
        local delta = Vector2.new(input.Position.X, input.Position.Y) - dragStart
        local sc = (getScale and getScale()) or 1
        if sc <= 0 then sc = 1 end
        target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X / sc, startPos.Y.Scale, startPos.Y.Offset + delta.Y / sc)
    end
    Connect(handle.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            dragStart = Vector2.new(input.Position.X, input.Position.Y)
            startPos = target.Position
            local connMove, connEnd
            connMove = Connect(UserInputService.InputChanged, function(changed)
                if dragging and (changed.UserInputType == Enum.UserInputType.MouseMovement or changed.UserInputType == Enum.UserInputType.Touch) then
                    update(changed)
                end
            end)
            connEnd = Connect(UserInputService.InputEnded, function(ended)
                if ended.UserInputType == Enum.UserInputType.MouseButton1 or ended.UserInputType == Enum.UserInputType.Touch then
                    dragging = false
                    Disconnect(connMove); Disconnect(connEnd)
                end
            end)
        end
    end)
end

-- ============================================================================
-- Window
-- ============================================================================
local Window = {}
Window.__index = Window
UI.WindowClass = Window

function UI:Window(opts)
    opts = opts or {}
    local self = setmetatable({}, Window)

    self.Id = opts.Id or ("window_" .. tostring(GuiCounter + 1))
    self.Title = opts.Title or "Umbrella UI"
    self.Tabs = {}
    self.Pages = {}
    self.Sections = {}
    self.ActiveTab = nil
    self.Visible = false
    self.SearchQuery = ""
    self.PopupList = {}       -- transient popups (closed on backdrop click / Esc)
    self.Scale = 1

    local gui = NewScreenGui("UmbrellaUI_Window")
    self.Gui = gui
    gui.Enabled = false

    -- backdrop (blocks clicks to the game, dims the screen)
    local backdrop = Create("Frame", {
        Name = "Backdrop",
        BackgroundColor3 = Color3.fromRGB(0, 0, 0),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0),
        Visible = false,
        Active = true,
        ZIndex = 1,
    }, gui)
    self.Backdrop = backdrop
    Connect(backdrop.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            self:CloseTransient()
            if opts.CloseOnBackdropClick == true then self:Hide() end
        end
    end)

    -- scaled content root
    local root = Create("Frame", {
        Name = "Root",
        BackgroundTransparency = 1,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 868, 0, 630),
        ZIndex = 2,
    }, gui)
    self.Root = root
    local uiScale = Create("UIScale", { Scale = 1 }, root)
    self.UIScaleObj = uiScale

    -- main panel 838 x 559 (inside 868 wide root => 15 px margins for title bar/shadow)
    local main = Create("Frame", {
        Name = "Main",
        BackgroundTransparency = 0,
        BorderSizePixel = 0,
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.new(0.5, 0, 0.5, 0),
        Size = UDim2.new(0, 838, 0, 559),
        ZIndex = 2,
        ClipsDescendants = false,
    }, root)
    self.Main = main
    MakeCorner(main, 6)
    Bind(main, "BackgroundColor3", "content")
    BindAlpha(main, "BackgroundTransparency", "window")
    local mainStroke = Create("UIStroke", { Color = P.outer, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, main)
    Bind(mainStroke, "Color", "outer")

    -- drop shadow (cheap: 4 offset transparent frames) — controlled by UI.Settings
    local shadowHolder = Create("Frame", { Name = "Shadow", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), ZIndex = 1, ClipsDescendants = false }, main)
    self.ShadowHolder = shadowHolder
    local function addShadow(off, spread, transparency)
        local f = Create("Frame", {
            BackgroundColor3 = Color3.fromRGB(0, 0, 0), BackgroundTransparency = transparency, BorderSizePixel = 0,
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, off),
            Size = UDim2.new(1, spread, 1, spread), ZIndex = 0,
        }, shadowHolder)
        MakeCorner(f, 10)
        return f
    end
    self.ShadowFrames = { addShadow(6, 12, 0.82), addShadow(12, 28, 0.9), addShadow(20, 46, 0.94) }

    local function updateShadow()
        local on = not UI.Settings.DisableShadows
        shadowHolder.Visible = on
    end

    -- blur: UIBlur attached to the main frame (native), or global BlurEffect fallback
    self.BlurRec = UI.BlurManager:Attach(main, Enum.UIBlurStrength.Medium, function() return self.Visible == true end)

    -- ---------------------------------------------------------------- title bar
    local title = Create("Frame", { Name = "TitleBar", BackgroundTransparency = 1, Position = UDim2.new(0, 2, 0, -30), Size = UDim2.new(1, -4, 0, 24), ZIndex = 3 }, main)
    self.TitleBar = title
    local titleIcon = Create("ImageLabel", { Name = "TitleIcon", BackgroundTransparency = 1, Image = "", Size = UDim2.new(0, 18, 0, 18), Position = UDim2.new(0, 0, 0, 3), ImageColor3 = P.accent, ZIndex = 3 }, title)
    self.TitleIcon = titleIcon
    local titleFallback = Create("Frame", { Name = "TitleDot", BackgroundColor3 = P.accent, BorderSizePixel = 0, Size = UDim2.new(0, 14, 0, 14), Position = UDim2.new(0, 2, 0, 5), ZIndex = 3 }, title)
    MakeCorner(titleFallback, 7)
    Bind(titleFallback, "BackgroundColor3", "accent")
    local titleText = MakeLabel(title, { Name = "Title", BackgroundTransparency = 1, Position = UDim2.new(0, 26, 0, 0), Size = UDim2.new(1, -60, 1, 0), Text = self.Title, TextSize = 15, TextColor3 = P.textBright, TextXAlignment = Enum.TextXAlignment.Left }, "Medium")
    Bind(titleText, "TextColor3", "textBright")
    self.TitleLabel = titleText
    local function refreshTitleIcon()
        local id = UI.Icons["__logo"]
        titleIcon.Image = id or ""
        titleIcon.Visible = id ~= nil
        titleFallback.Visible = id == nil
    end
    OnRefresh(refreshTitleIcon); refreshTitleIcon()

    -- close button (top-right, outside the window like in the original)
    local closeBtn = Create("TextButton", { Name = "CloseButton", BackgroundTransparency = 1, Text = "", AutoButtonColor = false, Position = UDim2.new(1, 0, 0, -30), Size = UDim2.new(0, 24, 0, 24), ZIndex = 3 }, main)
    local closeIcon = MakeIcon(closeBtn, "xmark", 15, P.text)
    closeIcon.AnchorPoint = Vector2.new(0.5, 0.5)
    closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    closeBtn.MouseEnter:Connect(function() closeIcon.ImageColor3 = P.textBright end)
    closeBtn.MouseLeave:Connect(function() closeIcon.ImageColor3 = P.text end)
    closeBtn.MouseButton1Click:Connect(function() self:Hide() end)
    self.CloseButton = closeBtn
    OnRefresh(function()
        closeIcon.ImageColor3 = P.text
        closeBtn.Visible = UI.Settings.CloseButton ~= false
    end)
    closeBtn.Visible = UI.Settings.CloseButton ~= false

    MakeDraggable(title, root, function() return self.UIScaleObj.Scale end)

    -- ---------------------------------------------------------------- rail (left strip 49px)
    local rail = Create("Frame", { Name = "Rail", BackgroundTransparency = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 49, 1, 0), ZIndex = 3 }, main)
    MakeCorner(rail, 6)
    Bind(rail, "BackgroundColor3", "side")
    BindAlpha(rail, "BackgroundTransparency", "sidebar")
    -- square off the right corners of the rail
    local railCover = Create("Frame", { Name = "RailCover", BackgroundColor3 = P.side, BorderSizePixel = 0, Position = UDim2.new(0, 42, 0, 1), Size = UDim2.new(0, 7, 1, -2), ZIndex = 3 }, rail)
    Bind(railCover, "BackgroundColor3", "side")
    BindAlpha(railCover, "BackgroundTransparency", "sidebar")
    local railLine = Create("Frame", { Name = "RailLine", BackgroundColor3 = P.border1, BorderSizePixel = 0, Position = UDim2.new(0, 48, 0, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 4 }, rail)
    Bind(railLine, "BackgroundColor3", "border1")
    self.Rail = rail

    -- logo badge at the top of the rail
    local logoBadge = Create("Frame", { Name = "LogoBadge", BackgroundTransparency = 1, Position = UDim2.new(0, 9.5, 0, 10), Size = UDim2.new(0, 30, 0, 30), ZIndex = 4 }, rail)
    local logoImg = Create("ImageLabel", { Name = "Logo", BackgroundTransparency = 1, Image = "", Size = UDim2.new(0, 22, 0, 22), Position = UDim2.new(0, 4, 0, 4), ImageColor3 = Color3.fromRGB(255, 255, 255), ZIndex = 4 }, logoBadge)
    local logoFallback = Create("Frame", { Name = "LogoDot", BackgroundColor3 = P.accent, BorderSizePixel = 0, Size = UDim2.new(0, 12, 0, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), ZIndex = 4 }, logoBadge)
    MakeCorner(logoFallback, 6)
    Bind(logoFallback, "BackgroundColor3", "accent")
    OnRefresh(function()
        local id = UI.Icons["__logo"]
        logoImg.Image = id or ""
        logoImg.Visible = id ~= nil
        logoFallback.Visible = id == nil
    end)

    -- ---------------------------------------------------------------- sidebar (162px)
    local sidebar = Create("Frame", { Name = "Sidebar", BackgroundTransparency = 0, Position = UDim2.new(0, 49, 0, 0), Size = UDim2.new(0, 162, 1, 0), ZIndex = 3 }, main)
    Bind(sidebar, "BackgroundColor3", "side")
    BindAlpha(sidebar, "BackgroundTransparency", "sidebar")
    local sideLine = Create("Frame", { Name = "SideLine", BackgroundColor3 = P.border2, BorderSizePixel = 0, Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 1, 1, 0), ZIndex = 4 }, sidebar)
    Bind(sideLine, "BackgroundColor3", "border2")
    self.Sidebar = sidebar

    local sideTitle = MakeLabel(sidebar, { Name = "SideTitle", BackgroundTransparency = 1, Position = UDim2.new(0, 17, 0, 24), Size = UDim2.new(1, -24, 0, 20), Text = self.Title, TextSize = 15, TextColor3 = P.sideText, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd }, "Medium")
    Bind(sideTitle, "TextColor3", "sideText")
    self.SideTitle = sideTitle

    local tabScroll = Create("ScrollingFrame", {
        Name = "Tabs", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 0, 0, 55), Size = UDim2.new(1, 0, 1, -55),
        CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = P.accent, ScrollBarImageTransparency = 0.4,
        ScrollingDirection = Enum.ScrollingDirection.Y,
        ZIndex = 3,
    }, sidebar)
    self.TabScroll = tabScroll

    -- ---------------------------------------------------------------- content frame
    local content = Create("Frame", { Name = "Content", BackgroundTransparency = 1, Position = UDim2.new(0, 211.5, 0, 0), Size = UDim2.new(1, -211.5, 1, 0), ZIndex = 3 }, main)
    self.Content = content

    -- header: breadcrumbs (Main / <page>)
    local crumbs = Create("Frame", { Name = "Crumbs", BackgroundTransparency = 1, Position = UDim2.new(0, 10.5, 0, 22), Size = UDim2.new(0, 300, 0, 24), ZIndex = 4 }, content)
    local crumbLayout = Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8) }, crumbs)
    local crumbMain = MakeLabel(crumbs, { Name = "CrumbMain", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = "Main", TextSize = 15, TextColor3 = P.crumb, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 1 }, "Regular")
    local crumbSlash = MakeLabel(crumbs, { Name = "CrumbSlash", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = "/", TextSize = 15, TextColor3 = P.crumb, LayoutOrder = 2 }, "Regular")
    local crumbPage = MakeLabel(crumbs, { Name = "CrumbPage", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, Text = "", TextSize = 15, TextColor3 = P.accent, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 3 }, "Medium")
    Bind(crumbMain, "TextColor3", "crumb"); Bind(crumbSlash, "TextColor3", "crumb")
    OnRefresh(function() crumbPage.TextColor3 = P.accent end)
    self.CrumbPage = crumbPage

    -- header: search box
    local searchBox = Create("Frame", { Name = "Search", BackgroundColor3 = P.card, BorderSizePixel = 0, Position = UDim2.new(1, -224, 0, 20.5), Size = UDim2.new(0, 213, 0, 27.5), ZIndex = 4 }, content)
    MakeCorner(searchBox, 4)
    Bind(searchBox, "BackgroundColor3", "card")
    local searchStroke = Create("UIStroke", { Color = P.searchBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, searchBox)
    Bind(searchStroke, "Color", "searchBorder")
    local searchIcon = MakeIcon(searchBox, "search", 15, P.placeholder)
    searchIcon.Position = UDim2.new(0, 14, 0.5, 0)
    local searchInput = Create("TextBox", {
        Name = "Input", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 27, 0, 0), Size = UDim2.new(1, -36, 1, 0),
        PlaceholderText = "Search", PlaceholderColor3 = P.placeholder, Text = "",
        TextSize = 15, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Left,
        ClearTextOnFocus = false, ZIndex = 4,
    }, searchBox)
    ApplyFont(searchInput, "Regular")
    self.SearchInput = searchInput
    OnRefresh(function()
        searchInput.TextColor3 = P.text
        searchInput.PlaceholderColor3 = P.placeholder
        searchIcon.ImageColor3 = P.placeholder
    end)
    self.SearchBox = searchBox
    Connect(searchInput:GetPropertyChangedSignal("Text"), function()
        self.SearchQuery = string.lower(searchInput.Text)
        self:ApplySearch()
    end)

    -- page holder (each tab owns a ScrollingFrame placed here)
    local cards = Create("Frame", {
        Name = "Pages", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 10.5, 0, 60), Size = UDim2.new(1, -22.5, 1, -72),
        ZIndex = 3, ClipsDescendants = true,
    }, content)
    self.Cards = cards

    OnRefresh(updateShadow)
    updateShadow()

    table.insert(UI.Windows, self)
    if UI._InstallGlobalKeys then pcall(function() UI:_InstallGlobalKeys() end) end
    return self
end

-- ============================================================================
-- Window methods
-- ============================================================================
function Window:SetTitle(title)
    self.Title = title
    self.TitleLabel.Text = title
    self.SideTitle.Text = title
end

function Window:Show()
    if self.Visible then return end
    self.Visible = true
    self.Gui.Enabled = true
    self.Scale = (UI.Settings.Scale or 100) / 100
    self.UIScaleObj.Scale = self.Scale * 0.96
    self.Root.BackgroundTransparency = 1
    self.Backdrop.BackgroundTransparency = 1
    self.Backdrop.Visible = true
    if self.ActiveTab then self.ActiveTab:SetActive(true) end
    self:UpdateBlur()
    Tween(self.UIScaleObj, { Scale = self.Scale }, 0.14, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
    Tween(self.Backdrop, { BackgroundTransparency = 0.35 }, 0.16)
end

function Window:Hide()
    if not self.Visible then return end
    self.Visible = false
    self:CloseTransient()
    Tween(self.UIScaleObj, { Scale = self.Scale * 0.96 }, 0.12)
    local tw = Tween(self.Backdrop, { BackgroundTransparency = 1 }, 0.12)
    task.delay(0.14, function()
        if not self.Visible then
            self.Gui.Enabled = false
            self.Backdrop.Visible = false
        end
    end)
    self:UpdateBlur()
end

function Window:Toggle()
    if self.Visible then self:Hide() else self:Show() end
end

function Window:UpdateBlur()
    if UI.BlurManager then UI.BlurManager:Update() end
end

function Window:Destroy()
    self:CloseTransient()
    if self.BlurRec then UI.BlurManager:Detach(self.BlurRec) end
    if self.Gui then self.Gui:Destroy() end
    for i, w in ipairs(UI.Windows) do if w == self then table.remove(UI.Windows, i) break end end
end

-- ------------------------------------------------------------------ Tabs
function Window:Tab(opts)
    opts = opts or {}
    local tab = { Window = self, Name = opts.Name or "Tab", Icon = opts.Icon, Siblings = {} }
    tab.Sections = {}
    tab.Siblings = self.Tabs
    self.Tabs[#self.Tabs + 1] = tab

    -- sidebar item
    local item = Create("TextButton", {
        Name = "Tab_" .. tostring(tab.Name), BackgroundTransparency = 1, BorderSizePixel = 0,
        AutoButtonColor = false, Text = "",
        Position = UDim2.new(0, 11.5, 0, 2 + (#self.Tabs - 1) * 33), Size = UDim2.new(0, 140, 0, 27.5),
        ZIndex = 4,
    }, self.TabScroll)
    tab.Button = item
    local bg = Create("Frame", { Name = "Bg", BackgroundColor3 = P.sel, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 4 }, item)
    MakeCorner(bg, 4)
    tab.Bg = bg
    Bind(bg, "BackgroundColor3", "sel")
    local bar = Create("Frame", { Name = "Bar", BackgroundColor3 = P.accent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, -7, 0.5, 0), Size = UDim2.new(0, 2, 0, 0), ZIndex = 5 }, item)
    MakeCorner(bar, 1)
    tab.Bar = bar
    Bind(bar, "BackgroundColor3", "accent")
    local icon = MakeIcon(item, opts.Icon or "circle", 16, P.sideText)
    icon.Position = UDim2.new(0, 15, 0.5, 0)
    icon.ZIndex = 5
    tab.IconImg = icon
    local label = MakeLabel(item, { Name = "Label", BackgroundTransparency = 1, Position = UDim2.new(0, 33, 0, 0), Size = UDim2.new(1, -36, 1, 0), Text = tab.Name, TextSize = 15, TextColor3 = P.sideText, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 5 }, "Regular")
    tab.Label = label

    -- page (scrolling frame)
    local page = Create("ScrollingFrame", {
        Name = "Page_" .. tostring(tab.Name), BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 1, 0), CanvasSize = UDim2.new(0, 0, 0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y,
        ScrollBarThickness = 2, ScrollBarImageColor3 = P.accent, ScrollBarImageTransparency = 0.45,
        ScrollingDirection = Enum.ScrollingDirection.Y, Visible = false, ZIndex = 3, ClipsDescendants = true,
    }, self.Cards)
    tab.Page = page
    Create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 12) }, page)
    Create("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 12) }, page)

    function tab:Section(o) return UI.TabSection(self, o) end

    -- state
    tab.Active = false
    function tab:SetActive(active, silent)
        active = active == true
        if self.Active == active then return end
        self.Active = active
        if active then
            for _, other in ipairs(self.Siblings) do
                if other ~= self then other:SetActive(false, true) end
            end
            self.Window.ActiveTab = self
            self.Window.CrumbPage.Text = self.Name
            self.Window.CrumbPage.TextColor3 = P.accent
        end
        if not silent or not active then
            self.Page.Visible = active
        else
            self.Page.Visible = false
        end
        self.Page.Visible = active
        Tween(self.Bg, { BackgroundTransparency = active and 0 or 1 }, 0.12)
        Tween(self.Bar, { Size = UDim2.new(0, 2, 0, active and 12 or 0) }, 0.14)
        self.Label.TextColor3 = active and P.accent or P.sideText
        self.IconImg.ImageColor3 = active and P.accent or P.sideText
        if active then
            local sc = self.Page:FindFirstChildOfClass("ScrollingFrame")
            if sc then sc.CanvasPosition = Vector2.new(0, 0) end
        end
    end

    item.MouseEnter:Connect(function()
        if not tab.Active then
            self.Label.TextColor3 = P.textBright
            item.BackgroundTransparency = 0
            Tween(bg, { BackgroundTransparency = 0.6 }, 0.1)
        end
        if opts.Description then UI:Tooltip(opts.Description, item.AbsolutePosition.X + item.AbsoluteSize.X, item.AbsolutePosition.Y + 6) end
    end)
    item.MouseLeave:Connect(function()
        UI.HideTooltip()
        if not tab.Active then
            self.Label.TextColor3 = P.sideText
            Tween(bg, { BackgroundTransparency = 1 }, 0.1)
        end
    end)
    item.MouseButton1Click:Connect(function()
        self:SelectTab(tab)
    end)
    item.MouseButton2Click:Connect(function()
        -- right click on tab -> copy Lua flag path (WindUI style convenience)
        local p = self.Id .. "." .. NormalizeFlag(tab.Name):lower()
        pcall(function() if setclipboard then setclipboard(p) end end)
        Notify("Copied: " .. p, { Icon = "copy" })
    end)

    if #self.Tabs == 1 then
        self:SelectTab(tab)
    end
    OnRefresh(function()
        tab.Label.TextColor3 = tab.Active and P.accent or P.sideText
        tab.IconImg.ImageColor3 = tab.Active and P.accent or P.sideText
    end)
    return tab
end

function Window:SelectTab(tab)
    for _, t in ipairs(self.Tabs) do
        t:SetActive(t == tab)
    end
    self:ApplySearch()
end

function Window:GetTabByName(name)
    for _, t in ipairs(self.Tabs) do
        if t.Name == name then return t end
    end
    return nil
end

-- --------------------------------------------------------------- search
function Window:ApplySearch()
    local q = self.SearchQuery or ""
    for _, tab in ipairs(self.Tabs) do
        for _, sec in ipairs(tab.Sections) do
            local anyVisible = false
            for _, ctrl in ipairs(sec.Controls) do
                local match = true
                if q ~= "" then
                    local hay = string.lower(ctrl.Name .. " " .. (sec.Name or ""))
                    match = string.find(hay, q, 1, true) ~= nil
                end
                ctrl:SetSearchVisible(match)
                if match and q ~= "" then anyVisible = true end
            end
            if q ~= "" then
                sec:SetVisible(anyVisible)
            else
                sec:SetVisible(true)
            end
        end
    end
end

-- --------------------------------------------------- transient popups lock
function Window:AddTransient(frame)
    self.PopupList[#self.PopupList + 1] = frame
    return frame
end
function Window:RemoveTransient(frame)
    for i, f in ipairs(self.PopupList) do
        if f == frame then table.remove(self.PopupList, i) break end
    end
end
function Window:CloseTransient()
    local list = self.PopupList
    self.PopupList = {}
    for _, f in ipairs(list) do
        if f and f.Parent then pcall(function() f:Destroy() end) end
    end
end

function Window:ApplyScale()
    self.Scale = (UI.Settings.Scale or 100) / 100
    self.UIScaleObj.Scale = self.Scale
end


-- ============================================================================
-- Popup manager (dropdown lists + context menus) — parented to window.Root
-- ============================================================================
local function RootLocalPos(win, absPos)
    local rootPos = win.Root.AbsolutePosition
    local sc = win.UIScaleObj.Scale
    if sc <= 0 then sc = 1 end
    return Vector2.new((absPos.X - rootPos.X) / sc, (absPos.Y - rootPos.Y) / sc)
end

-- opens a list popup; returns frame
-- opts: { win, anchor (GuiObject), width (px unscaled), items = {{text=..., selected=bool, icon=...}}, onPick(i), onHover(i) }
function UI:_ListPopup(opts)
    local win = opts.win
    if not win then return nil end
    local items = opts.items or {}
    local itemH = 25
    local pad = 3
    local h = #items * itemH + pad * 2
    local w = opts.width or 108
    local frame = Create("Frame", {
        Name = "ListPopup", BackgroundColor3 = P.popup, BorderSizePixel = 0,
        Size = UDim2.new(0, w, 0, h), ZIndex = 50, ClipsDescendants = false, Active = true,
    }, win.Root)
    MakeCorner(frame, 4)
    local stroke = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
    OnRefresh(function() frame.BackgroundColor3 = P.popup; stroke.Color = P.popupBorder end)

    -- position: under the anchor (or above when no space)
    local abs = opts.anchor.AbsolutePosition
    local absSize = opts.anchor.AbsoluteSize
    local sc = win.UIScaleObj.Scale
    local localPos = RootLocalPos(win, abs)
    local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
    local screenY = abs.Y + absSize.Y + 4 * sc
    if screenY + h * sc > vp.Y - 4 then
        screenY = abs.Y - h * sc - 4 * sc
    end
    frame.Position = UDim2.new(0, localPos.X, 0, (screenY - win.Root.AbsolutePosition.Y) / sc)

    for i, it in ipairs(items) do
        local row = Create("TextButton", {
            Name = "Item" .. i, BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
            Position = UDim2.new(0, pad, 0, pad + (i - 1) * itemH), Size = UDim2.new(1, -pad * 2, 0, itemH), ZIndex = 51,
        }, frame)
        local hov = Create("Frame", { Name = "Hov", BackgroundColor3 = P.comboHover, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 51 }, row)
        MakeCorner(hov, 3)
        if opts.multi then
            -- checkbox square
            local box = Create("Frame", { Name = "Box", BackgroundColor3 = it.selected and P.accent or P.combo, BorderSizePixel = 0, Position = UDim2.new(0, 9, 0.5, -5), Size = UDim2.new(0, 10, 0, 10), ZIndex = 52 }, row)
            MakeCorner(box, 2)
            local chk = MakeIcon(row, "check", 9, Color3.fromRGB(255, 255, 255))
            chk.Position = UDim2.new(0, 9.5, 0.5, 0); chk.ZIndex = 53; chk.Visible = it.selected
            local lbl = MakeLabel(row, { BackgroundTransparency = 1, Position = UDim2.new(0, 26, 0, 0), Size = UDim2.new(1, -30, 1, 0), Text = it.text, TextSize = 14, TextColor3 = it.selected and P.accent or P.textBright, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 52 }, "Regular")
            row.MouseEnter:Connect(function() hov.BackgroundTransparency = 0.35 end)
            row.MouseLeave:Connect(function() hov.BackgroundTransparency = 1 end)
            row.MouseButton1Click:Connect(function()
                if opts.onPick then opts.onPick(i) end
                frame:Destroy()
                win:RemoveTransient(frame)
            end)
        else
            local isSel = it.selected
            local ic = isSel and MakeIcon(row, "check", 13, P.accent) or nil
            if ic then ic.Position = UDim2.new(0, 10, 0.5, 0); ic.ZIndex = 52 end
            local lbl = MakeLabel(row, { BackgroundTransparency = 1, Position = UDim2.new(0, isSel and 28 or 10, 0, 0), Size = UDim2.new(1, -34, 1, 0), Text = it.text, TextSize = 14, TextColor3 = isSel and P.accent or P.textBright, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 52 }, "Regular")
            row.MouseEnter:Connect(function() hov.BackgroundTransparency = 0.35 end)
            row.MouseLeave:Connect(function() hov.BackgroundTransparency = 1 end)
            row.MouseButton1Click:Connect(function()
                if opts.onPick then opts.onPick(i) end
                frame:Destroy()
                win:RemoveTransient(frame)
            end)
        end
    end
    win:AddTransient(frame)
    return frame
end

-- ============================================================================
-- Control base
-- ============================================================================
local Control = {}
Control.__index = Control
UI.ControlClass = Control

local GlobalRowOrder = 0

function Control.new(sec, kind, opts)
    opts = opts or {}
    local self = setmetatable({}, Control)
    self.Section = sec
    self.Window = sec.Tab.Window
    self.Kind = kind
    self.Name = opts.Name or kind
    self.Flag = opts.Flag and NormalizeFlag(opts.Flag) or nil
    self.Description = opts.Description
    self.Destroyed = false
    self.SearchVisible = true
    GlobalRowOrder = GlobalRowOrder + 1

    self.Row = Create("Frame", {
        Name = "Row_" .. tostring(self.Name),
        BackgroundTransparency = 1, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, opts.Height or 38),
        LayoutOrder = opts.Order or GlobalRowOrder,
        ZIndex = 3, ClipsDescendants = false,
    }, sec.Body)
    self.RowHeight = opts.Height or 38
    self.Row:SetAttribute("rowHeight", self.RowHeight)

    -- separator at top (hidden for the first row)
    if not opts.NoSeparator then
        self.Sep = Create("Frame", { Name = "Sep", BackgroundColor3 = P.sep, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -24, 0, 1), ZIndex = 3 }, self.Row)
        Bind(self.Sep, "BackgroundColor3", "sep")
    end

    -- icon + label
    if opts.Icon ~= false then
        self.IconImg = MakeIcon(self.Row, opts.Icon or "circle", 16, P.accent)
        self.IconImg.Position = UDim2.new(0, 22, 0, (opts.IconY or (self.RowHeight * 0.5)), 0)
        self.IconImg.AnchorPoint = Vector2.new(0.5, 0.5)
    end
    if opts.Label ~= false then
        self.Label = MakeLabel(self.Row, {
            Name = "Label", BackgroundTransparency = 1,
            Position = UDim2.new(0, 40, 0, (opts.LabelY or (self.RowHeight * 0.5)), 0),
            AnchorPoint = Vector2.new(0, 0.5),
            Size = UDim2.new(1, -40 - (opts.RightReserve or 52), 0, 20),
            Text = self.Name, TextSize = 15, TextColor3 = P.text,
            TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 4, TextWrapped = false,
        }, "Regular")
    end

    sec.Controls[#sec.Controls + 1] = self
    UI.Controls[#UI.Controls + 1] = self
    if self.Flag then
        -- do not overwrite an existing flag value set by config load
        if UI.Flags[self.Flag] == nil then UI.Flags[self.Flag] = opts.Default end
    end
    return self
end

function Control:SetVisible(v)
    self.Visible = v
    if self.Row then self.Row.Visible = v and self.SearchVisible end
end
function Control:SetSearchVisible(v)
    self.SearchVisible = v
    if self.Row then self.Row.Visible = (self.Visible ~= false) and v end
end

-- tooltip on row hover (description)
function Control:AttachDescription()
    if not self.Description or not self.Row then return end
    self.Row.MouseEnter:Connect(function()
        local abs = self.Row.AbsolutePosition
        UI:Tooltip(self.Description, abs.X + 40, abs.Y + 4)
    end)
    self.Row.MouseLeave:Connect(function() UI.HideTooltip() end)
end

-- right click context menu (Reset to default / Copy Lua path)
function Control:AttachContext(defVal)
    if not self.Row then return end
    self.Row.MouseButton2Click:Connect(function()
        local win = self.Window
        local items = {
            { text = "Reset to default" },
            { text = "Copy Lua path" },
        }
        local pop = UI:_ListPopup({
            win = win, anchor = self.Row, width = 130, items = items,
            onPick = function(i)
                if i == 1 then
                    self:ResetToDefault(defVal)
                    Notify("Reset to default: " .. self.Name, { Icon = "trash" })
                elseif i == 2 then
                    local p = win.Id .. "." .. NormalizeFlag(self.Section.Name):lower() .. "." .. (self.Flag and string.lower(self.Flag) or NormalizeFlag(self.Name):lower())
                    pcall(function() if setclipboard then setclipboard(p) end end)
                    Notify("Copied: " .. p, { Icon = "copy" })
                end
            end,
        })
    end)
end

function Control:ResetToDefault(defVal) end -- overridden per widget

-- ============================================================================
-- Section (card)
-- ============================================================================
local Section = {}
Section.__index = Section
UI.SectionClass = Section

-- called from Tab:Section(opts) (defined in window methods file)
function UI.TabSection(tab, opts)
    opts = opts or {}
    local sec = setmetatable({}, Section)
    sec.Tab = tab
    sec.Window = tab.Window
    sec.Name = opts.Name or "Section"
    sec.Controls = {}
    sec.Tab.Sections[#sec.Tab.Sections + 1] = sec

    local card = Create("Frame", {
        Name = "Section_" .. tostring(sec.Name), BackgroundColor3 = P.card, BorderSizePixel = 0,
        Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = #sec.Tab.Sections, ZIndex = 3, ClipsDescendants = false,
    }, tab.Page)
    sec.Card = card
    MakeCorner(card, 5)
    Bind(card, "BackgroundColor3", "card")
    BindAlpha(card, "BackgroundTransparency", "card")
    local stroke = Create("UIStroke", { Color = P.cardBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, card)
    Bind(stroke, "Color", "cardBorder")

    -- subtle inner sheen so the card is still readable when blur is on
    local sheen = Create("Frame", { Name = "Sheen", BackgroundColor3 = P.card, BackgroundTransparency = 0.55, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2 }, card)
    MakeCorner(sheen, 5)
    Bind(sheen, "BackgroundColor3", "card")

    -- header
    local header = Create("TextButton", {
        Name = "Header", BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.new(1, 0, 0, 34), ZIndex = 3,
    }, card)
    sec.Header = header
    local title = MakeLabel(header, {
        Name = "Title", BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 9.5), Size = UDim2.new(1, -44, 0, 18),
        Text = sec.Name, TextSize = 15, TextColor3 = P.title, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 4,
    }, "Regular")
    sec.Title = title
    Bind(title, "TextColor3", "title")
    local chev = MakeIcon(header, "chevron-down", 14, P.title)
    chev.AnchorPoint = Vector2.new(0.5, 0.5)
    chev.Position = UDim2.new(1, -20, 0, 17)
    chev.Rotation = opts.Collapsed and -90 or 0
    sec.Chevron = chev

    -- body
    local body = Create("Frame", { Name = "Body", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 34), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, ClipsDescendants = false }, card)
    sec.Body = body
    Create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 0) }, body)

    sec.Collapsed = opts.Collapsed == true
    if sec.Collapsed then body.Visible = false end
    header.MouseButton1Click:Connect(function()
        sec.Collapsed = not sec.Collapsed
        body.Visible = not sec.Collapsed
        chev.Rotation = sec.Collapsed and -90 or 0
    end)

    function sec:SetVisible(v)
        card.Visible = v
    end

    if opts.Collapsed == nil and opts.Collapsible == false then
        -- header is not clickable when Collapsible == false
        header.Active = false
        header.MouseButton1Click:Connect(function() end)
        chev.Visible = false
    end

    return sec
end



-- ============================================================================
-- Widgets
-- ============================================================================
local Section = UI.SectionClass

local function LerpC(a, b, t)
    if type(a) == "table" and a.Lerp then return a:Lerp(b, t) end
    return a
end
local function WithAlpha(c, a) return Color3.new(c.R, c.G, c.B) end

-- Hover-animated row background highlight
local function RowHover(row, bgFrame) end

-- Full-row clickable area used by toggles/buttons/labels
local function AddRowHit(row, height)
    return Create("TextButton", {
        Name = "Hit", BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        Size = UDim2.new(1, 0, 0, height or 38), ZIndex = 5,
    }, row)
end

local function AddHoverBg(row, height)
    local hov = Create("Frame", { Name = "Hover", BackgroundColor3 = P.comboHover, BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, height or 38), ZIndex = 3 }, row)
    MakeCorner(hov, 4)
    Bind(hov, "BackgroundColor3", "comboHover")
    return hov
end

-- --------------------------------------------------------------------- Toggle
function Control.Toggle(sec, opts)
    opts = opts or {}
    local self = Control.new(sec, "Toggle", opts)
    local row, h = self.Row, self.RowHeight
    local hov = AddHoverBg(row, h)
    local hit = AddRowHit(row, h)

    -- track + knob
    local track = Create("Frame", { Name = "Track", BackgroundColor3 = P.offTrack, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, h * 0.5), Size = UDim2.new(0, 30, 0, 16), ZIndex = 5 }, row)
    MakeCorner(track, 8)
    local knob = Create("Frame", { Name = "Knob", BackgroundColor3 = P.knobOff, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.new(0, 16, 0, 16), ZIndex = 6 }, track)
    MakeCorner(knob, 8)

    local value = UI.Flags[self.Flag] ~= nil and UI.Flags[self.Flag] or opts.Default or false
    value = value == true
    self.Value = value

    local function paint(on, instant)
        local onTrack = LerpC(P.card, P.accent, 0.25)
        if instant then
            track.BackgroundColor3 = on and onTrack or P.offTrack
            knob.BackgroundColor3 = on and P.accent or P.knobOff
            knob.Position = UDim2.new(0, on and 22 or 8, 0.5, 0)
        else
            Tween(track, { BackgroundColor3 = on and onTrack or P.offTrack }, 0.12)
            Tween(knob, { BackgroundColor3 = on and P.accent or P.knobOff, Position = UDim2.new(0, on and 22 or 8, 0.5, 0) }, 0.13)
        end
    end
    paint(value, true)

    function self:Set(v, silent)
        v = v == true
        if self.Value == v then return end
        self.Value = v
        paint(v, false)
        if self.Flag then UI.Flags[self.Flag] = v end
        if not silent and opts.Callback then pcall(opts.Callback, v) end
    end
    function self:Get() return self.Value end
    function self:ResetToDefault(d) self:Set(d == true) end
    self.ResetToDefault = function(_, d) self:Set(d == true) end

    -- store default for reset
    self.Default = value

    hit.MouseEnter:Connect(function() hov.BackgroundTransparency = 0.6 end)
    hit.MouseLeave:Connect(function() hov.BackgroundTransparency = 1 end)
    hit.MouseButton1Click:Connect(function()
        self:Set(not self.Value)
        UI:Log(self.Name .. (self.Value and " -> on" or " -> off"))
    end)
    self:AttachDescription()
    self:AttachContext(self.Default)
    return self
end

-- --------------------------------------------------------------------- Button
function Control.Button(sec, opts)
    opts = opts or {}
    local self = Control.new(sec, "Button", opts)
    local row, h = self.Row, self.RowHeight
    local hov = AddHoverBg(row, h)
    local hit = AddRowHit(row, h)

    -- trailing arrow/icon
    local arrow = MakeIcon(row, opts.RightIcon or "chevron-right", 14, P.iconOff)
    arrow.AnchorPoint = Vector2.new(0.5, 0.5)
    arrow.Position = UDim2.new(1, -20, 0, h * 0.5)

    if self.Label then self.Label.Size = UDim2.new(1, -70, 0, 20) end

    hit.MouseEnter:Connect(function()
        hov.BackgroundTransparency = 0.6
        if self.Label then self.Label.TextColor3 = P.textBright end
        arrow.ImageColor3 = P.textBright
    end)
    hit.MouseLeave:Connect(function()
        hov.BackgroundTransparency = 1
        if self.Label then self.Label.TextColor3 = P.text end
        arrow.ImageColor3 = P.iconOff
    end)
    hit.MouseButton1Click:Connect(function()
        if opts.Callback then pcall(opts.Callback, self) end
    end)
    function self:Set(v, silent) end
    function self:Get() return nil end
    self:AttachDescription()
    return self
end

-- --------------------------------------------------------------------- Divider
function Control.Divider(sec, opts)
    opts = opts or {}
    opts = CopyTable(opts)
    opts.Name = opts.Name or "Divider"
    opts.Label = false
    opts.Icon = false
    opts.Height = opts.Height or 9
    opts.NoSeparator = true
    opts.RightReserve = 0
    local self = Control.new(sec, "Divider", opts)
    Create("Frame", { Name = "Line", BackgroundColor3 = P.sep, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0.5, 0), Size = UDim2.new(1, -24, 0, 1), ZIndex = 4 }, self.Row)
    Bind(self.Row:FindFirstChild("Line"), "BackgroundColor3", "sep")
    function self:Set(v) end
    function self:Get() end
    return self
end

-- --------------------------------------------------------------------- Label (paragraph)
function Control.Label(sec, opts)
    opts = opts or {}
    opts = CopyTable(opts)
    opts.Name = opts.Name or "Label"
    opts.Height = opts.Height or 46
    opts.Icon = opts.Icon or false
    opts.Label = false
    local self = Control.new(sec, "Label", opts)
    local row, h = self.Row, self.RowHeight
    local text = MakeLabel(row, {
        Name = "Text", BackgroundTransparency = 1,
        Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -28, 0, h - 16),
        Text = opts.Text or opts.Name, TextSize = 14, TextColor3 = P.text,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        TextWrapped = true, ZIndex = 4,
    }, "Regular")
    Bind(text, "TextColor3", "text")
    function self:SetText(t) text.Text = tostring(t) end
    function self:Set(v) end
    function self:Get() end
    return self
end


-- Bind widget factories onto the Section class (tab:Section():Toggle(...) etc.)
Section.Toggle = function(self, opts) return Control.Toggle(self, opts) end
Section.Button = function(self, opts) return Control.Button(self, opts) end
Section.Divider = function(self, opts) return Control.Divider(self, opts) end
Section.Label = function(self, opts) return Control.Label(self, opts) end

-- Define factory functions on the Section metatable (tab:Section() returns Section,
-- controls are attached through __index below).
local Section = UI.SectionClass

-- --------------------------------------------------------------------- Slider
function Section:Slider(opts)
    opts = opts or {}
    local min, max = opts.Min or 0, opts.Max or 100
    if max <= min then max = min + 1 end
    local default = opts.Default or min
    local fmt = opts.Suffix or ""
    local decimals = opts.Decimals or (fmt:find("%%") and 0 or (opts.Step and opts.Step < 1 and 1 or 0))

    -- layout: label row (18) + track row (20)
    local o = CopyTable(opts)
    o.Height = 54
    o.IconY = 18
    o.LabelY = 18
    o.NoSeparator = opts.NoSeparator
    o.RightReserve = 110
    local self = Control.new(self, "Slider", o)
    local row = self.Row

    local valueBox = MakeLabel(row, { Name = "Value", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, 18), Size = UDim2.new(0, 90, 0, 18), Text = "", TextSize = 15, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, "Regular")
    Bind(valueBox, "TextColor3", "text")

    local trackY = 39
    local track = Create("Frame", { Name = "Track", BackgroundColor3 = P.sliderBg, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0, trackY - 2.5), Size = UDim2.new(1, -24, 0, 5), ZIndex = 4 }, row)
    MakeCorner(track, 3)
    Bind(track, "BackgroundColor3", "sliderBg")
    local fill = Create("Frame", { Name = "Fill", BackgroundColor3 = P.accent, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(0, 0, 1, 0), ZIndex = 5 }, track)
    MakeCorner(fill, 3)
    Bind(fill, "BackgroundColor3", "accent")
    local knob = Create("Frame", { Name = "Knob", BackgroundColor3 = P.knob, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 0, 0.5, 0), Size = UDim2.new(0, 12, 0, 12), ZIndex = 6 }, track)
    MakeCorner(knob, 6)
    Bind(knob, "BackgroundColor3", "knob")

    local hit = Create("TextButton", { Name = "Hit", BackgroundTransparency = 1, BorderSizePixel = 0, AutoButtonColor = false, Text = "", Position = UDim2.new(0, 0, 0, trackY - 14), Size = UDim2.new(1, 0, 0, 28), ZIndex = 7 }, row)
    self.Hit = hit

    local value = UI.Flags[self.Flag] ~= nil and UI.Flags[self.Flag] or default
    self.Default = default
    self.Value = value

    local function formatText(v)
        if opts.Format then
            local ok, s = pcall(opts.Format, v); if ok then return tostring(s) end
        end
        local txt
        if decimals > 0 then txt = string.format("%." .. decimals .. "f", v) else txt = tostring(Round(v)) end
        return txt .. fmt
    end

    local function paint()
        local t = Clamp((self.Value - min) / (max - min), 0, 1)
        fill.Size = UDim2.new(t, 0, 1, 0)
        knob.Position = UDim2.new(t, 0, 0.5, 0)
        valueBox.Text = formatText(self.Value)
    end

    local function setFromX(x)
        local absTrack = track.AbsolutePosition
        local w = track.AbsoluteSize.X
        if w <= 0 then return end
        local t = Clamp((x - absTrack.X) / w, 0, 1)
        local nv = min + (max - min) * t
        if opts.Step then
            nv = math.floor((nv - min) / opts.Step + 0.5) * opts.Step + min
        elseif decimals == 0 then
            nv = Round(nv)
        end
        nv = Clamp(nv, min, max)
        if nv ~= self.Value then
            self.Value = nv
            paint()
            if self.Flag then UI.Flags[self.Flag] = nv end
            if opts.Callback then pcall(opts.Callback, nv) end
            if opts.OnChange and not opts.Callback then pcall(opts.OnChange, nv) end
        end
    end

    local dragging = false
    Connect(hit.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            setFromX(input.Position.X)
            Tween(knob, { Size = UDim2.new(0, 15, 0, 15) }, 0.08)
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
            setFromX(input.Position.X)
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
            dragging = false
            Tween(knob, { Size = UDim2.new(0, 12, 0, 12) }, 0.1)
        end
    end)

    function self:Set(v, silent)
        v = Clamp(tonumber(v) or min, min, max)
        self.Value = v
        paint()
        if self.Flag then UI.Flags[self.Flag] = v end
        if not silent and opts.Callback then pcall(opts.Callback, v) end
    end
    function self:Get() return self.Value end
    self.ResetToDefault = function(_, d) self:Set(d or default) end

    paint()
    -- repaint value text when the palette changes
    OnRefresh(function() valueBox.TextColor3 = P.text end)
    self:AttachDescription()
    self:AttachContext(default)
    return self
end

-- --------------------------------------------------------------------- Keybind
local MouseButtons = {
    [Enum.UserInputType.MouseButton1] = "Mouse1",
    [Enum.UserInputType.MouseButton2] = "Mouse2",
    [Enum.UserInputType.MouseButton3] = "Mouse3",
}

local function KeyCodeToName(kc)
    if kc == nil then return "None" end
    local name = tostring(kc):gsub("Enum.KeyCode.", "")
    return name
end

-- Global listener (registered once): fills the currently listening keybind
function UI:_BeginListening(kb)
    if self._Listening then
        self._Listening:SetListening(false)
    end
    self._Listening = kb
    kb:SetListening(true)
end
function UI:_EndListening()
    if self._Listening then
        local kb = self._Listening
        self._Listening = nil
        kb:SetListening(false)
    end
end

function Section:Keybind(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 38
    o.RightReserve = 96
    local self = Control.new(self, "Keybind", o)
    local row, h = self.Row, self.RowHeight
    local hov = AddHoverBg(row, h)

    local box = Create("TextButton", { Name = "KeyBox", BackgroundColor3 = P.keyBox, BorderSizePixel = 0, AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, h * 0.5), Size = UDim2.new(0, 46, 0, 22), ZIndex = 5 }, row)
    MakeCorner(box, 3)
    Bind(box, "BackgroundColor3", "keyBox")
    local boxLabel = MakeLabel(box, { Name = "KeyText", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "None", TextSize = 13, TextColor3 = P.keyText, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, "Medium")
    Bind(boxLabel, "TextColor3", "keyText")
    local dots = MakeLabel(box, { Name = "Dots", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 1, 0), Text = "• • •", TextSize = 12, TextColor3 = P.keyText, TextXAlignment = Enum.TextXAlignment.Center, Visible = false, ZIndex = 6 }, "Medium")

    local current = UI.Flags[self.Flag] ~= nil and UI.Flags[self.Flag] or opts.Default or "None"
    if typeof and typeof(current) == "EnumItem" then current = KeyCodeToName(current) end
    current = tostring(current)
    if current == "" then current = "None" end
    self.Default = current
    self.Value = current
    self.Listening = false
    self.Mode = opts.Mode or "Toggle" -- Toggle | Hold
    self.KeyDown = false
    self.Toggled = false
    self.Callback = opts.Callback

    local function paint()
        if self.Listening then
            boxLabel.Visible = false
            dots.Visible = true
        else
            dots.Visible = false
            boxLabel.Visible = true
            boxLabel.Text = Truncate(tostring(self.Value), 6)
        end
        local w = math.max(46, #tostring(self.Value) * 8 + 14)
        box.Size = UDim2.new(0, self.Listening and 46 or w, 0, 22)
    end

    function self:SetListening(on)
        self.Listening = on == true
        paint()
        if on then
            boxLabel.Visible = false
            dots.Visible = true
            Tween(box, { BackgroundColor3 = P.accent }, 0.1)
        else
            Tween(box, { BackgroundColor3 = P.keyBox }, 0.1)
        end
    end

    function self:Set(v, silent)
        if typeof and typeof(v) == "EnumItem" then v = KeyCodeToName(v) end
        v = tostring(v or "None")
        if v == "" then v = "None" end
        local changed = self.Value ~= v
        self.Value = v
        if self.Flag then UI.Flags[self.Flag] = v end
        paint()
        if changed and not silent and opts.Callback then pcall(opts.Callback, v) end
    end
    function self:Get() return self.Value end
    function self:IsDown() return self.KeyDown end
    self.ResetToDefault = function(_, d) self:Set(d or default, true) end

    box.MouseButton1Click:Connect(function()
        if self.Listening then UI:_EndListening() else UI:_BeginListening(self) end
    end)
    box.MouseEnter:Connect(function() hov.BackgroundTransparency = 0.6 end)
    box.MouseLeave:Connect(function() hov.BackgroundTransparency = 1 end)

    paint()
    UI.Keybinds[#UI.Keybinds + 1] = self
    self:AttachDescription()
    self:AttachContext(default)
    return self
end

-- Global input handling for keybinds (single connection, created on first Keybind)
function UI:_InstallKeyListener()
    if self._KeyListenerInstalled then return end
    self._KeyListenerInstalled = true

    Connect(UserInputService.InputBegan, function(input, gameProcessed)
        -- capture mode
        local kb = self._Listening
        if kb then
            if input.UserInputType == Enum.UserInputType.Keyboard then
                local kc = input.KeyCode
                self:_EndListening()
                if kc == Enum.KeyCode.Escape then
                    kb:Set("None")
                else
                    kb:Set(KeyCodeToName(kc))
                end
                return
            elseif MouseButtons[input.UserInputType] then
                self:_EndListening()
                kb:Set(MouseButtons[input.UserInputType])
                return
            end
        end
        if gameProcessed then return end
        -- normal keybind processing (works while the window is hidden)
        for _, k in ipairs(self.Keybinds) do
            if k.Value ~= "None" and not k.Destroyed then
                local pressed = false
                if input.UserInputType == Enum.UserInputType.Keyboard then
                    pressed = KeyCodeToName(input.KeyCode) == k.Value
                elseif MouseButtons[input.UserInputType] then
                    pressed = MouseButtons[input.UserInputType] == k.Value
                end
                if pressed and k.Mode == "Hold" then
                    k.KeyDown = true
                end
            end
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        for _, k in ipairs(self.Keybinds) do
            if k.Value == "None" or k.Destroyed then continue end
            local released = false
            if input.UserInputType == Enum.UserInputType.Keyboard then
                released = KeyCodeToName(input.KeyCode) == k.Value
            elseif MouseButtons[input.UserInputType] then
                released = MouseButtons[input.UserInputType] == k.Value
            end
            if released then k.KeyDown = false end
        end
    end)
end

-- --------------------------------------------------------------------- Dropdown
local function ComboButton(self, row, w, h, text)
    local combo = Create("TextButton", {
        Name = "Combo", BackgroundColor3 = P.combo, BorderSizePixel = 0, AutoButtonColor = false, Text = "",
        AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, h * 0.5),
        Size = UDim2.new(0, w, 0, 24), ZIndex = 5,
    }, row)
    MakeCorner(combo, 4)
    Bind(combo, "BackgroundColor3", "combo")
    local label = MakeLabel(combo, { Name = "Text", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -26, 1, 0), Text = text or "", TextSize = 14, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 6 }, "Regular")
    Bind(label, "TextColor3", "text")
    local chev = MakeIcon(combo, "chevron-down", 13, P.text)
    chev.AnchorPoint = Vector2.new(0.5, 0.5)
    chev.Position = UDim2.new(1, -11, 0.5, 0.5)
    chev.ZIndex = 6
    combo.MouseEnter:Connect(function() combo.BackgroundColor3 = P.comboHover end)
    combo.MouseLeave:Connect(function() combo.BackgroundColor3 = P.combo end)
    return combo, label, chev
end

local function BuildItems(names, value, multi)
    local items = {}
    if multi then
        for i, n in ipairs(names) do
            items[i] = { text = n, selected = value[n] == true }
        end
    else
        for i, n in ipairs(names) do
            items[i] = { text = n, selected = value == n }
        end
    end
    return items
end

local function ComboTextOf(names, value, multi, ph)
    if multi then
        local t = {}
        for _, n in ipairs(names) do if value[n] then t[#t + 1] = n end end
        if #t == 0 then return ph or "-" end
        return table.concat(t, ", ")
    end
    return tostring(value or ph or "-")
end

function Section:Dropdown(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.RightReserve = 130
    local names = {}
    for i, it in ipairs(opts.Items or {}) do
        if type(it) == "table" then names[i] = tostring(it.Name or it[1] or it.Text or it[2] or it)
        else names[i] = tostring(it) end
    end
    local multi = opts.Multi == true
    local self = Control.new(self, "Dropdown", o)
    local row, h = self.Row, self.RowHeight
    local combo, comboLabel, chev = ComboButton(self, row, 108, h, "")
    self.Combo = combo

    -- value
    local value
    local stored = UI.Flags[self.Flag]
    if multi then
        value = {}
        if type(stored) == "table" then for k, v in pairs(stored) do value[k] = v end end
    else
        value = stored or opts.Default or names[1]
    end
    self.Default = multi and {} or (opts.Default or names[1])
    if multi and type(opts.Default) == "table" then
        for k, v in pairs(opts.Default) do self.Default[k] = v end
    end
    self.Value = value
    self.Multi = multi

    local function paint()
        comboLabel.Text = ComboTextOf(names, self.Value, multi, opts.Placeholder)
        if self.Flag then UI.Flags[self.Flag] = self.Value end
    end

    local openPopup
    openPopup = function()
        self.Window:CloseTransient()
        local items = BuildItems(names, self.Value, multi)
        UI:_ListPopup({
            win = self.Window, anchor = combo, width = math.max(108, combo.AbsoluteSize.X), multi = multi, items = items,
            onPick = function(i)
                if multi then
                    self.Value[names[i]] = not self.Value[names[i]]
                    paint()
                    if opts.Callback then pcall(opts.Callback, self.Value) end
                    task.defer(openPopup)
                else
                    local nv = names[i]
                    local changed = nv ~= self.Value
                    self.Value = nv
                    paint()
                    if changed and opts.Callback then pcall(opts.Callback, nv) end
                end
            end,
        })
    end
    combo.MouseButton1Click:Connect(openPopup)

    function self:Set(v, silent)
        if multi then
            if type(v) == "table" then self.Value = CopyTable(v) elseif type(v) == "string" then self.Value[v] = true end
        else
            self.Value = tostring(v)
        end
        paint()
        if not silent and opts.Callback then pcall(opts.Callback, self.Value) end
    end
    function self:Get() return self.Value end
    self.ResetToDefault = function(_, d)
        if multi then self.Value = {}; if type(d) == "table" then for k, vv in pairs(d) do self.Value[k] = vv end end
        else self.Value = d or names[1] end
        paint()
    end

    paint()
    OnRefresh(function() comboLabel.TextColor3 = P.text; chev.ImageColor3 = P.text end)
    self:AttachDescription()
    self:AttachContext(self.Default)
    return self
end

-- --------------------------------------------------------------------- Textbox
function Section:Textbox(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.RightReserve = 130
    local self = Control.new(self, "Textbox", o)
    local row, h = self.Row, self.RowHeight

    local boxW = opts.BoxWidth or 108
    local box = Create("Frame", { Name = "Box", BackgroundColor3 = P.combo, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, h * 0.5), Size = UDim2.new(0, boxW, 0, 24), ZIndex = 5 }, row)
    MakeCorner(box, 4)
    Bind(box, "BackgroundColor3", "combo")
    local input = Create("TextBox", {
        Name = "Input", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -16, 1, 0),
        PlaceholderText = opts.Placeholder or "", PlaceholderColor3 = P.placeholder,
        Text = "", TextSize = 14, TextColor3 = P.text, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true, ZIndex = 6,
    }, box)
    ApplyFont(input, "Regular")
    self.Input = input

    local function apply(text, silent)
        if opts.Numeric then
            local n = tonumber(text)
            if n == nil then n = tonumber(self.Value) or opts.Default or 0 end
            if opts.Min then n = math.max(opts.Min, n) end
            if opts.Max then n = math.min(opts.Max, n) end
            text = tostring(n)
        end
        self.Value = text
        input.Text = text
        if self.Flag then UI.Flags[self.Flag] = text end
        if not silent and opts.Callback then pcall(opts.Callback, text) end
    end

    local stored = UI.Flags[self.Flag]
    self.Value = stored ~= nil and stored or opts.Default or ""
    self.Default = self.Value
    input.Text = tostring(self.Value)

    input.FocusLost:Connect(function()
        apply(input.Text)
    end)
    Connect(input:GetPropertyChangedSignal("Text"), function()
        if opts.Live and not opts.Numeric then apply(input.Text) end
    end)

    function self:Set(v, silent) apply(tostring(v), silent) end
    function self:Get() return self.Value end
    self.ResetToDefault = function(_, d) apply(tostring(d or self.Default), true) end

    OnRefresh(function() input.TextColor3 = P.text; input.PlaceholderColor3 = P.placeholder end)
    self:AttachDescription()
    self:AttachContext(self.Default)
    return self
end

-- --------------------------------------------------------------------- ColorPicker
local function ColorToHSV(c)
    local h, s, v = Color3.toHSV(c)
    return h, s, v
end

function Section:ColorPicker(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.RightReserve = 104
    local self = Control.new(self, "ColorPicker", o)
    local row, h = self.Row, self.RowHeight

    local stored = UI.Flags[self.Flag]
    self.Value = typeof and typeof(stored) == "Color3" and stored or opts.Default or Color3.fromRGB(207, 54, 54)
    self.Default = self.Value

    local swatch = Create("TextButton", { Name = "Swatch", BackgroundTransparency = 1, AutoButtonColor = false, Text = "", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, h * 0.5), Size = UDim2.new(0, 64, 0, 24), ZIndex = 5 }, row)
    local swBg = Create("Frame", { Name = "Bg", BackgroundColor3 = self.Value, BorderSizePixel = 0, Position = UDim2.new(0, 24, 0, 0), Size = UDim2.new(0, 40, 0, 24), ZIndex = 5 }, swatch)
    MakeCorner(swBg, 4)
    local swStroke = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, swBg)
    local swHex = MakeLabel(row, { Name = "Hex", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -80, 0, h * 0.5), Size = UDim2.new(0, 60, 0, 16), Text = "", TextSize = 12, TextColor3 = P.crumb, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, "Regular")
    Bind(swHex, "TextColor3", "crumb")
    self.Swatch = swatch

    local function hexOf(c)
        return string.format("#%02X%02X%02X", Round(c.R * 255), Round(c.G * 255), Round(c.B * 255))
    end
    local function paint()
        swBg.BackgroundColor3 = self.Value
        swHex.Text = hexOf(self.Value)
        if self.Flag then UI.Flags[self.Flag] = self.Value end
    end
    paint()

    -- ---------------- picker popup (HSV)
    local function openPicker()
        local win = self.Window
        win:CloseTransient()
        local PW, PH = 186, 236
        local frame = Create("Frame", { Name = "ColorPicker", BackgroundColor3 = P.popup, BorderSizePixel = 0, Size = UDim2.new(0, PW, 0, PH), ZIndex = 60 }, win.Root)
        MakeCorner(frame, 5)
        local fStroke = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
        OnRefresh(function() frame.BackgroundColor3 = P.popup; fStroke.Color = P.popupBorder end)

        local sc = win.UIScaleObj.Scale; if sc <= 0 then sc = 1 end
        local anchor = swatch.AbsolutePosition
        local rootAbs = win.Root.AbsolutePosition
        local px = (anchor.X - rootAbs.X) / sc - PW + 64
        local py = (anchor.Y - rootAbs.Y) / sc + 30
        local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1920, 1080)
        local screenX = rootAbs.X + px * sc
        local screenY = rootAbs.Y + py * sc
        if screenX + PW * sc > vp.X - 6 then px = (vp.X - 6) / sc - rootAbs.X / sc - PW end
        if screenY + PH * sc > vp.Y - 6 then py = (anchor.Y - rootAbs.Y) / sc - PH - 8 end
        frame.Position = UDim2.new(0, math.max(4, px), 0, math.max(4, py))

        local title = MakeLabel(frame, { BackgroundTransparency = 1, Position = UDim2.new(0, 10, 0, 8), Size = UDim2.new(1, -20, 0, 16), Text = "Pick color", TextSize = 13, TextColor3 = P.title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61 }, "Regular")
        Bind(title, "TextColor3", "title")

        -- SV area
        local areaW, areaH = PW - 20, 120
        local area = Create("Frame", { Name = "SV", BackgroundColor3 = Color3.fromHSV(0, 1, 1), BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, 28), Size = UDim2.new(0, areaW, 0, areaH), ZIndex = 61, ClipsDescendants = true }, frame)
        MakeCorner(area, 4)
        local white = Create("Frame", { Name = "White", BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 62 }, area)
        Create("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 255, 255)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, white)
        local black = Create("Frame", { Name = "Black", BackgroundColor3 = Color3.fromRGB(0, 0, 0), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 63 }, area)
        Create("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(0, 0, 0), Color3.fromRGB(0, 0, 0)), Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0) }) }, black)
        local dot = Create("Frame", { Name = "Dot", BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 10, 0, 10), ZIndex = 65 }, area)
        MakeCorner(dot, 5)
        Create("UIStroke", { Color = Color3.fromRGB(0, 0, 0), Thickness = 1.5, Transparency = 0.4 }, dot)

        -- Hue bar
        local hueBar = Create("Frame", { Name = "Hue", BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, 158), Size = UDim2.new(0, areaW, 0, 14), ZIndex = 61, ClipsDescendants = true }, frame)
        MakeCorner(hueBar, 3)
        local hueImg = Create("Frame", { BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 61 }, hueBar)
        local stops = {}
        for i = 0, 6 do
            stops[#stops + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6, 1, 1))
        end
        Create("UIGradient", { Color = ColorSequence.new(stops) }, hueImg)
        local hueKnob = Create("Frame", { Name = "Knob", BackgroundColor3 = Color3.fromRGB(255, 255, 255), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.new(0, 6, 0, 18), ZIndex = 64 }, hueBar)
        MakeCorner(hueKnob, 3)

        -- Preview + hex
        local prev = Create("Frame", { Name = "Preview", BorderSizePixel = 0, Position = UDim2.new(0, 10, 0, 186), Size = UDim2.new(0, 52, 0, 26), ZIndex = 61 }, frame)
        MakeCorner(prev, 4)
        local pStroke = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, prev)
        local hexBox = Create("TextBox", { Name = "HexInput", BackgroundColor3 = P.keyBox, BorderSizePixel = 0, Position = UDim2.new(0, 68, 0, 186), Size = UDim2.new(1, -78, 0, 26), Text = "", PlaceholderText = "#RRGGBB", PlaceholderColor3 = P.placeholder, TextSize = 14, TextColor3 = P.keyText, ClearTextOnFocus = false, ZIndex = 61 }, frame)
        ApplyFont(hexBox, "Regular")
        MakeCorner(hexBox, 4)

        local h, s, v = ColorToHSV(self.Value)
        local function applyHSV(silent)
            self.Value = Color3.fromHSV(h, s, v)
            paint()
            area.BackgroundColor3 = Color3.fromHSV(h, 1, 1)
            white.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
            dot.Position = UDim2.new(s, 0, 1 - v, 0)
            hueKnob.Position = UDim2.new(h, 0, 0.5, 0)
            prev.BackgroundColor3 = self.Value
            hexBox.Text = hexOf(self.Value)
            if not silent and opts.Callback then pcall(opts.Callback, self.Value) end
        end
        applyHSV(true)

        local draggingSV, draggingHue = false, false
        local function svFrom(x, y)
            local ap, asz = area.AbsolutePosition, area.AbsoluteSize
            s = Clamp((x - ap.X) / asz.X, 0, 1)
            v = Clamp(1 - (y - ap.Y) / asz.Y, 0, 1)
            applyHSV()
        end
        local function hueFrom(x)
            local ap, asz = hueBar.AbsolutePosition, hueBar.AbsoluteSize
            h = Clamp((x - ap.X) / asz.X, 0, 1)
            applyHSV()
        end
        local svHit = Create("TextButton", { BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 1, 0), ZIndex = 64 }, area)
        svHit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingSV = true; svFrom(inp.Position.X, inp.Position.Y)
            end
        end)
        local hueHit = Create("TextButton", { BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 1, 0), ZIndex = 64 }, hueBar)
        hueHit.InputBegan:Connect(function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingHue = true; hueFrom(inp.Position.X)
            end
        end)
        Connect(UserInputService.InputChanged, function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch then
                if draggingSV then svFrom(inp.Position.X, inp.Position.Y)
                elseif draggingHue then hueFrom(inp.Position.X) end
            end
        end)
        Connect(UserInputService.InputEnded, function(inp)
            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                draggingSV, draggingHue = false, false
            end
        end)
        hexBox.FocusLost:Connect(function()
            local str = hexBox.Text:gsub("#", "")
            local r = tonumber(str:sub(1, 2), 16); local g = tonumber(str:sub(3, 4), 16); local b = tonumber(str:sub(5, 6), 16)
            if r and g and b then
                local nc = Color3.fromRGB(r, g, b)
                h, s, v = ColorToHSV(nc)
                applyHSV()
            else
                hexBox.Text = hexOf(self.Value)
            end
        end)
        win:AddTransient(frame)
    end
    swatch.MouseButton1Click:Connect(openPicker)

    function self:Set(c, silent)
        if typeof and typeof(c) == "Color3" then
            self.Value = c
            paint()
            if not silent and opts.Callback then pcall(opts.Callback, c) end
        end
    end
    function self:Get() return self.Value end
    self.ResetToDefault = function(_, d) self:Set(d or self.Default) end

    self:AttachDescription()
    self:AttachContext(self.Default)
    return self
end

-- Bind section control factories (lazy lookup via metatable of Section instances)
Section.Toggle2 = Section.Toggle

-- --------------------------------------------------------------------- Input (redesigned Textbox row: Name + TextBox) - alias
function Section:Input(opts) return Section.Textbox(self, opts) end

-- --------------------------------------------------------------------- MultiInput / Tags
function Section:Tags(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.RightReserve = 130
    local self = Control.new(self, "Tags", o)
    local row, h = self.Row, self.RowHeight
    local box, boxLabel, chev = ComboButton(self, row, 108, h, "")
    self.Value = CopyTable(opts.Default or {})

    local function paint()
        if #self.Value == 0 then boxLabel.Text = opts.Placeholder or "-"
        else boxLabel.Text = table.concat(self.Value, ", ") end
        if self.Flag then UI.Flags[self.Flag] = self.Value end
    end

    box.MouseButton1Click:Connect(function()
        self.Window:CloseTransient()
        local win = self.Window
        local PW, PH = 150, 76
        local frame = Create("Frame", { Name = "TagsPopup", BackgroundColor3 = P.popup, BorderSizePixel = 0, Size = UDim2.new(0, PW, 0, PH), ZIndex = 60 }, win.Root)
        MakeCorner(frame, 5)
        local st = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, frame)
        OnRefresh(function() frame.BackgroundColor3 = P.popup; st.Color = P.popupBorder end)
        local sc = win.UIScaleObj.Scale; if sc <= 0 then sc = 1 end
        local abs = box.AbsolutePosition
        local lp = RootLocalPos(win, abs)
        frame.Position = UDim2.new(0, lp.X + (box.AbsoluteSize.X - PW * sc) / sc, 0, lp.Y + box.AbsoluteSize.Y / sc + 4)
        local entry = Create("TextBox", { BackgroundColor3 = P.keyBox, BorderSizePixel = 0, Position = UDim2.new(0, 6, 0, 8), Size = UDim2.new(1, -12, 0, 26), PlaceholderText = "Add tag...", PlaceholderColor3 = P.placeholder, Text = "", TextSize = 13, TextColor3 = P.keyText, ClearTextOnFocus = false, ZIndex = 61 }, frame)
        ApplyFont(entry, "Regular")
        MakeCorner(entry, 4)
        local addBtn = Create("TextButton", { BackgroundColor3 = P.accent, BorderSizePixel = 0, Position = UDim2.new(0, 6, 0, 42), Size = UDim2.new(1, -12, 0, 26), Text = "Add", TextSize = 13, TextColor3 = Color3.fromRGB(255,255,255), AutoButtonColor = false, ZIndex = 61 }, frame)
        ApplyFont(addBtn, "Medium")
        MakeCorner(addBtn, 4)
        addBtn.MouseButton1Click:Connect(function()
            if entry.Text ~= "" then
                table.insert(self.Value, entry.Text)
                entry.Text = ""
                paint()
                if opts.Callback then pcall(opts.Callback, self.Value) end
            end
        end)
        entry.FocusLost:Connect(function(enter)
            if enter and entry.Text ~= "" then
                table.insert(self.Value, entry.Text)
                entry.Text = ""
                paint()
                if opts.Callback then pcall(opts.Callback, self.Value) end
            end
        end)
        win:AddTransient(frame)
    end)

    function self:Set(v, silent) if type(v) == "table" then self.Value = CopyTable(v); paint() end end
    function self:Get() return self.Value end
    paint()
    return self
end

-- --------------------------------------------------------------------- MultiDropdown (checkbox list inside a popup)
function Section:MultiDropdown(opts)
    opts = CopyTable(opts or {})
    opts.Multi = true
    return Section.Dropdown(self, opts)
end

-- --------------------------------------------------------------------- SearchBox (standalone searchable box, like the header search)
function Section:SearchBox(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.RightReserve = 130
    local self = Control.new(self, "SearchBox", o)
    local row, h = self.Row, self.RowHeight

    local boxW = opts.BoxWidth or 108
    local box = Create("Frame", { Name = "Box", BackgroundColor3 = P.combo, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0, h * 0.5), Size = UDim2.new(0, boxW, 0, 24), ZIndex = 5 }, row)
    MakeCorner(box, 4)
    Bind(box, "BackgroundColor3", "combo")
    local searchIcon = MakeIcon(box, "search", 13, P.placeholder)
    searchIcon.Position = UDim2.new(0, 6, 0.5, 0)
    local input = Create("TextBox", {
        Name = "Input", BackgroundTransparency = 1, BorderSizePixel = 0,
        Position = UDim2.new(0, 22, 0, 0), Size = UDim2.new(1, -26, 1, 0),
        PlaceholderText = opts.Placeholder or "Search", PlaceholderColor3 = P.placeholder,
        Text = "", TextSize = 14, TextColor3 = P.text, ClearTextOnFocus = false,
        TextXAlignment = Enum.TextXAlignment.Left, ClipsDescendants = true, ZIndex = 6,
    }, box)
    ApplyFont(input, "Regular")
    self.Value = UI.Flags[self.Flag] or opts.Default or ""
    input.Text = self.Value
    Connect(input:GetPropertyChangedSignal("Text"), function()
        self.Value = input.Text
        if self.Flag then UI.Flags[self.Flag] = self.Value end
        if opts.Callback then pcall(opts.Callback, self.Value) end
    end)
    function self:Set(v, silent) self.Value = tostring(v or ""); input.Text = self.Value end
    function self:Get() return self.Value end
    OnRefresh(function() input.TextColor3 = P.text; input.PlaceholderColor3 = P.placeholder; searchIcon.ImageColor3 = P.placeholder end)
    return self
end

-- --------------------------------------------------------------------- ProgressBar (read-only bar)
function Section:ProgressBar(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 44
    o.IconY = 22
    o.LabelY = 12
    o.Label = opts.Label ~= false
    local self = Control.new(self, "ProgressBar", o)
    local row, h = self.Row, self.RowHeight
    local pct = MakeLabel(row, { Name = "Val", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, 12), Size = UDim2.new(0, 60, 0, 16), Text = "0%", TextSize = 13, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 4 }, "Regular")
    Bind(pct, "TextColor3", "text")
    local track = Create("Frame", { Name = "Track", BackgroundColor3 = P.sliderBg, BorderSizePixel = 0, Position = UDim2.new(0, 12, 0, 27), Size = UDim2.new(1, -24, 0, 5), ZIndex = 4 }, row)
    MakeCorner(track, 3)
    Bind(track, "BackgroundColor3", "sliderBg")
    local fill = Create("Frame", { Name = "Fill", BackgroundColor3 = P.accent, BorderSizePixel = 0, Size = UDim2.new(0, 0, 1, 0), ZIndex = 5 }, track)
    MakeCorner(fill, 3)
    Bind(fill, "BackgroundColor3", "accent")
    self.Value = opts.Default or 0
    function self:SetFraction(t)
        t = Clamp(t or 0, 0, 1)
        self.Value = t
        Tween(fill, { Size = UDim2.new(t, 0, 1, 0) }, 0.15)
        pct.Text = tostring(Round(t * 100)) .. "%"
        if self.Flag then UI.Flags[self.Flag] = t end
    end
    function self:Set(v, silent)
        local t = tonumber(v) or 0
        if opts.Max then t = t / opts.Max elseif t > 1 then t = t / 100 end
        self:SetFraction(t)
        if not silent and opts.Callback then pcall(opts.Callback, self.Value) end
    end
    function self:Get() return self.Value end
    self:SetFraction(opts.Default or 0)
    return self
end

-- --------------------------------------------------------------------- Paragraph / Label alias
function Section:Paragraph(opts) return Control.Label(self, opts) end

-- --------------------------------------------------------------------- Badge (colored pill with text)
function Section:Badge(opts)
    opts = opts or {}
    local o = CopyTable(opts)
    o.Height = 38
    o.RightReserve = 120
    local self = Control.new(self, "Badge", o)
    local row, h = self.Row, self.RowHeight
    local pill = Create("Frame", { Name = "Pill", BackgroundColor3 = P.combo, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0, h * 0.5), Size = UDim2.new(0, 0, 0, 20), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 5 }, row)
    MakeCorner(pill, 10)
    Bind(pill, "BackgroundColor3", "combo")
    Create("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8) }, pill)
    local lbl = MakeLabel(pill, { Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 1, 0), AutomaticSize = Enum.AutomaticSize.X, Text = opts.Text or opts.Default or "", TextSize = 13, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Center, ZIndex = 6 }, "Medium")
    Bind(lbl, "TextColor3", "text")
    self.Value = opts.Text or opts.Default or ""
    function self:SetText(t) self.Value = tostring(t); lbl.Text = self.Value end
    function self:Set(v) self:SetText(v) end
    function self:Get() return self.Value end
    return self
end

-- --------------------------------------------------------------------- Section footer helpers
function Section:ResetAll()
    for _, c in ipairs(self.Controls) do
        if c.ResetToDefault then pcall(c.ResetToDefault, c, c.Default) end
    end
end

-- ============================================================================
-- Global theme application / refresh
-- ============================================================================
ApplyTheme = function()
    P = BuildPalette(UI.Settings.Theme, UI.Settings.CustomAccent)
    -- copy into the shared table so previously bound references stay valid
    for k in pairs(UI.Palette) do UI.Palette[k] = nil end
    for k, v in pairs(P) do UI.Palette[k] = v end

    for _, b in ipairs(ThemeBinds) do
        local inst, prop, role = b[1], b[2], b[3]
        if inst and inst.Parent ~= nil then
            local c = P[role]
            if c then inst[prop] = c end
        end
    end
    local blurOn = UI.Settings.Blur == true
    for _, b in ipairs(AlphaBinds) do
        local inst, prop, role = b[1], b[2], b[3]
        if inst and inst.Parent ~= nil then
            inst[prop] = AlphaFor(role)
        end
    end
    for _, fn in ipairs(RefreshList) do pcall(fn) end
    if UI.BlurManager then UI.BlurManager:Update() end
    for _, w in ipairs(UI.Windows) do
        if w.ActiveTab then w.CrumbPage.TextColor3 = P.accent end
        if w.ApplyScale then w:ApplyScale() end
    end
end
UI.ApplyTheme = ApplyTheme

function UI:SetTheme(index)
    if index == 7 then
        self.Settings.Theme = 7
    else
        self.Settings.Theme = Clamp(index or 1, 1, UI.ThemeCount)
    end
    ApplyTheme()
end

-- ============================================================================
-- Watermark (small island at the top center, like the original "Binds Island")
-- ============================================================================
local WatermarkFrame, WatermarkLabel, WatermarkDot
local function EnsureWatermark()
    if WatermarkFrame and WatermarkFrame.Parent then return end
    local gui = NewScreenGui("UmbrellaUI_Watermark")
    gui.Enabled = true
    WatermarkFrame = Create("Frame", { Name = "WM", BackgroundColor3 = Color3.fromRGB(10, 10, 12), BackgroundTransparency = 0.08, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.new(0, 0, 0, 26), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 2 }, gui)
    MakeCorner(WatermarkFrame, 13)
    local stroke = Create("UIStroke", { Color = P.popupBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, WatermarkFrame)
    Create("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12) }, WatermarkFrame)
    local layout = Create("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6) }, WatermarkFrame)
    WatermarkDot = Create("Frame", { Name = "Dot", BackgroundColor3 = P.accent, BorderSizePixel = 0, Size = UDim2.new(0, 7, 0, 7), LayoutOrder = 1 }, WatermarkFrame)
    MakeCorner(WatermarkDot, 4)
    WatermarkLabel = MakeLabel(WatermarkFrame, { Name = "Text", BackgroundTransparency = 1, Size = UDim2.new(0, 0, 0, 18), AutomaticSize = Enum.AutomaticSize.X, Text = "Umbrella UI", TextSize = 13, TextColor3 = P.textBright, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = 2 }, "Medium")
    local wmGui = gui
    OnRefresh(function()
        WatermarkDot.BackgroundColor3 = P.accent
        WatermarkLabel.TextColor3 = P.textBright
        stroke.Color = P.popupBorder
    end)
    UI._WatermarkGui = wmGui
    local function loop()
        while WatermarkFrame and WatermarkFrame.Parent do
            WatermarkFrame.Visible = (UI.Settings.Watermark ~= false)
            if WatermarkFrame.Visible then
                WatermarkLabel.Text = string.format("%s  |  %d FPS  |  %s", UI.Name or "Umbrella UI", math.floor(1 / math.max(game:GetService("RunService").RenderStepped:Wait(), 1e-3)), os.date("%H:%M:%S"))
            end
            task.wait(0.5)
        end
    end
    task.spawn(loop)
end

function UI:SetWatermark(text)
    self.Name = text
    EnsureWatermark()
    WatermarkFrame.Visible = self.Settings.Watermark ~= false
end

-- ============================================================================
-- Global key handling: toggle key + keybinds
-- ============================================================================
function UI:_InstallGlobalKeys()
    if self._GlobalKeysInstalled then return end
    self._GlobalKeysInstalled = true
    self:_InstallKeyListener()

    Connect(UserInputService.InputBegan, function(input, gameProcessed)
        if input.UserInputType ~= Enum.UserInputType.Keyboard then return end
        -- don't capture the toggle key while the user is binding keys
        if self._Listening then return end
        local kc = input.KeyCode
        local tk = self.Settings.ToggleKey
        local tkName = nil
        if type(tk) == "string" then tkName = tk elseif typeof(tk) == "EnumItem" then tkName = KeyCodeToName(tk) end

        if tkName and KeyCodeToName(kc) == tkName then
            local typing = false
            for _, w in ipairs(self.Windows) do
                if w.SearchInput and w.SearchInput:IsFocused() then typing = true end
                for _, c in ipairs(self.Controls) do
                    if c.Input and c.Input.IsFocused and c.Input:IsFocused() then typing = true end
                end
            end
            if typing and not (self.Windows[1] and self.Windows[1].Visible) then
                return
            end
            for _, w in ipairs(self.Windows) do
                if w.Visible then
                    -- only hide if user isn't typing in a textbox
                    local anyTyping = false
                    if w.SearchInput and w.SearchInput:IsFocused() then anyTyping = true end
                    for _, c in ipairs(self.Controls) do
                        if c.Input and c.Input.IsFocused and c.Input:IsFocused() then anyTyping = true end
                    end
                    if not anyTyping then w:Hide() end
                else
                    w:Show()
                end
            end
        end

        -- keybind callbacks (Toggle mode fires here; Hold is polled in RunService below)
        for _, k in ipairs(self.Keybinds) do
            if not k.Destroyed and k.Value ~= "None" then
                local pressed = KeyCodeToName(kc) == k.Value
                if pressed then
                    if k.Mode == "Hold" then
                        k.KeyDown = true
                        if k.Callback then pcall(k.Callback, true) end
                    else
                        k.Toggled = not k.Toggled
                        if k.Callback then pcall(k.Callback, k.Toggled) end
                    end
                end
            end
        end
    end)

    Connect(UserInputService.InputEnded, function(input)
        for _, k in ipairs(self.Keybinds) do
            if not k.Destroyed and k.Value ~= "None" then
                local released = false
                if input.UserInputType == Enum.UserInputType.Keyboard then
                    released = KeyCodeToName(input.KeyCode) == k.Value
                elseif MouseButtons and MouseButtons[input.UserInputType] then
                    released = MouseButtons[input.UserInputType] == k.Value
                end
                if released and k.Mode == "Hold" then
                    k.KeyDown = false
                    if k.Callback then pcall(k.Callback, false) end
                end
            end
        end
    end)

    -- Esc closes transient popups
    Connect(UserInputService.InputBegan, function(input, gameProcessed)
        if input.KeyCode == Enum.KeyCode.Escape and not gameProcessed then
            for _, w in ipairs(self.Windows) do
                if w.Visible then w:CloseTransient() end
            end
        end
    end)
end

-- ============================================================================
-- Settings window (the "Settings" panel from the original: Theme / Scale / Blur)
-- ============================================================================
function UI:SettingsWindow(opts)
    opts = opts or {}
    if self._SettingsWin then return self._SettingsWin end

    local gui = NewScreenGui("UmbrellaUI_Settings")
    local win = {}
    self._SettingsWin = win
    win.Gui = gui

    local root = Create("Frame", { Name = "Root", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -20, 0, 20), Size = UDim2.new(0, 323, 0, 530), ZIndex = 2 }, gui)
    local us = Create("UIScale", { Scale = 1 }, root)
    win.UIScale = us

    local panel = Create("Frame", { Name = "Panel", BackgroundColor3 = P.popup, BorderSizePixel = 0, Size = UDim2.new(1, 0, 1, 0), ZIndex = 2 }, root)
    MakeCorner(panel, 6)
    local pStroke = Create("UIStroke", { Color = P.winBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, panel)
    local blurRec = UI.BlurManager:Attach(panel, Enum.UIBlurStrength.Heavy, function() return gui.Enabled == true end)

    local titleIcon = MakeIcon(panel, "folder", 15, P.text)
    titleIcon.Position = UDim2.new(0, 8, 0, 15)
    local title = MakeLabel(panel, { BackgroundTransparency = 1, Position = UDim2.new(0, 26, 0, 5), Size = UDim2.new(1, -60, 0, 20), Text = "Settings", TextSize = 15, TextColor3 = P.textBright, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3 }, "Medium")
    local close = Create("TextButton", { BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Position = UDim2.new(1, -32, 0, 4), Size = UDim2.new(0, 24, 0, 24), ZIndex = 3 }, panel)
    local closeIcon = MakeIcon(close, "xmark", 15, P.text)
    closeIcon.AnchorPoint = Vector2.new(0.5, 0.5); closeIcon.Position = UDim2.new(0.5, 0, 0.5, 0)
    close.MouseButton1Click:Connect(function() gui.Enabled = false end)
    local line = Create("Frame", { BackgroundColor3 = P.winBorder, BorderSizePixel = 0, Position = UDim2.new(0, 0, 0, 27), Size = UDim2.new(1, 0, 0, 1), ZIndex = 3 }, panel)
    MakeDraggable(title, root, function() return us.Scale end)

    -- content built with real UI controls embedded in this little window
    local holder = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 14.5, 0, 41.5), Size = UDim2.new(1, -29, 0, 0), ZIndex = 3 }, panel)
    Create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10) }, holder)

    local fakeWin = { Id = "Settings", Root = root, UIScaleObj = us, AddTransient = function() end, RemoveTransient = function() end, CloseTransient = function() end }
    local function card(titleText)
        local c = Create("Frame", { BackgroundColor3 = P.card, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3, ClipsDescendants = false }, holder)
        MakeCorner(c, 5)
        Bind(c, "BackgroundColor3", "card")
        local s = Create("UIStroke", { Color = P.cardBorder, Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, c)
        Bind(s, "Color", "cardBorder")
        local t = MakeLabel(c, { BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 10), Size = UDim2.new(1, -24, 0, 16), Text = titleText, TextSize = 14, TextColor3 = P.title, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, "Regular")
        Bind(t, "TextColor3", "title")
        local body = Create("Frame", { BackgroundTransparency = 1, Position = UDim2.new(0, 0, 0, 30), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 3 }, c)
        Create("UIListLayout", { FillDirection = Enum.FillDirection.Vertical, SortOrder = Enum.SortOrder.LayoutOrder }, body)
        return body
    end

    -- hack: reuse the section widget code by giving it a tiny host object
    local function makeSection(bodyFrame, name)
        local tab = { Window = fakeWin, Sections = {} }
        local sec = setmetatable({ Tab = tab, Window = fakeWin, Name = name, Controls = {} }, UI.SectionClass)
        sec.Body = bodyFrame
        sec.Card = bodyFrame.Parent
        return sec
    end

    local mainBody = card("Main")

    local secMain = makeSection(mainBody, "Main")
    local rowSlider = Section.Slider
    -- Menu Scale
    rowSlider(secMain, { Name = "Menu Scale", Icon = "expand", Flag = "ui_scale", Min = 100, Max = 200, Step = 25, Default = UI.Settings.Scale, Suffix = "%",
        Callback = function(v) UI.Settings.Scale = Round(v); ApplyTheme() end })
    -- Animation duration
    rowSlider(secMain, { Name = "Animation Duration", Icon = "clock", Flag = "ui_animdur", Min = 10, Max = 250, Step = 5, Default = UI.Settings.AnimDur, Suffix = "%",
        Callback = function(v) UI.Settings.AnimDur = Round(v) end })
    local Toggle = Control.Toggle
    Toggle(secMain, { Name = "Menu Blur", Icon = "droplet", Flag = "ui_blur", Default = UI.Settings.Blur,
        Callback = function(v) UI.Settings.Blur = v; ApplyTheme() end })

    local visBody = card("Visual")
    local secVis = makeSection(visBody, "Visual")
    rowSlider(secVis, { Name = "Blur Factor", Icon = "droplet", Flag = "ui_blurfactor", Min = 0.05, Max = 1, Decimals = 2, Default = UI.Settings.BlurFactor,
        Callback = function(v) UI.Settings.BlurFactor = v; if UI.BlurManager then UI.BlurManager:Update() end end })
    Toggle(secVis, { Name = "Disable Shadows", Icon = "circle-half", Flag = "ui_shadows", Default = UI.Settings.DisableShadows, NoSeparator = true,
        Callback = function(v) UI.Settings.DisableShadows = v; ApplyTheme() end })

    -- theme swatches row
    local themeRow = Create("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 99, ZIndex = 3 }, visBody)
    local themeLbl = MakeLabel(themeRow, { BackgroundTransparency = 1, Position = UDim2.new(0, 12, 0, 14), Size = UDim2.new(0, 90, 0, 16), Text = "Theme", TextSize = 14, TextColor3 = P.text, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 4 }, "Regular")
    Bind(themeLbl, "TextColor3", "text")
    local swatches = {}
    for i = 1, 7 do
        local c = Create("TextButton", { BackgroundTransparency = 1, AutoButtonColor = false, Text = "", Position = UDim2.new(0, 95 + (i - 1) * 26, 0, 12), Size = UDim2.new(0, 22, 0, 22), ZIndex = 4 }, themeRow)
        local bgc = Create("Frame", { BackgroundColor3 = (UI.Themes[i] and UI.Themes[i].Swatch) or Color3.fromRGB(30, 30, 32), BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 15, 0, 15), ZIndex = 4 }, c)
        MakeCorner(bgc, 8)
        local dot = Create("Frame", { BackgroundColor3 = (UI.Themes[i] and UI.Themes[i].Accent) or UI.Settings.CustomAccent, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 8, 0, 8), ZIndex = 5 }, c)
        MakeCorner(dot, 4)
        local ring = Create("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 0), Size = UDim2.new(0, 19, 0, 19), ZIndex = 5 }, c)
        MakeCorner(ring, 10)
        local rs = Create("UIStroke", { Color = (UI.Themes[i] and UI.Themes[i].Accent) or UI.Settings.CustomAccent, Thickness = 1.3, Enabled = (UI.Settings.Theme == i), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, ring)
        swatches[i] = rs
        if i == 7 then
            local plus = MakeIcon(c, "plus", 11, P.text)
            plus.AnchorPoint = Vector2.new(0.5, 0.5); plus.Position = UDim2.new(0.5, 0, 0.5, 0)
        end
        c.MouseButton1Click:Connect(function()
            UI:SetTheme(i)
            for k, s in ipairs(swatches) do s.Enabled = (UI.Settings.Theme == k) end
            Notify("Theme: " .. ((UI.Themes[i] and UI.Themes[i].Name) or "Custom"), { Icon = "palette" })
        end)
    end
    OnRefresh(function()
        for i, s in ipairs(swatches) do
            if s.Parent then s.Color = (UI.Themes[i] and UI.Themes[i].Accent) or UI.Settings.CustomAccent end
        end
        for i, c in ipairs(themeRow:GetChildren()) do
            if c:IsA("TextButton") then
                for _, ch in ipairs(c:GetChildren()) do
                    if ch:IsA("Frame") and ch.Size == UDim2.new(0, 8, 0, 8) then
                        ch.BackgroundColor3 = (UI.Themes[i] and UI.Themes[i].Accent) or UI.Settings.CustomAccent
                    end
                end
            end
        end
        pStroke.Color = P.winBorder
        line.BackgroundColor3 = P.winBorder
        title.TextColor3 = P.textBright
        titleIcon.ImageColor3 = P.text
        closeIcon.ImageColor3 = P.text
        panel.BackgroundColor3 = P.popup
    end)

    win.Show = function()
        gui.Enabled = true
        us.Scale = (UI.Settings.Scale or 100) / 100
        UI.BlurManager:Update()
    end
    win.Hide = function() gui.Enabled = false; UI.BlurManager:Update() end
    win.Toggle = function()
        if gui.Enabled then win.Hide() else win.Show() end
    end
    OnRefresh(function() us.Scale = (UI.Settings.Scale or 100) / 100 end)
    gui.Enabled = false
    return win
end

-- ============================================================================
-- Public API: LoadAssets / Unload / Init
-- ============================================================================
function UI:Unload()
    for _, w in ipairs(CopyTable(self.Windows)) do pcall(function() w:Destroy() end) end
    self.Windows = {}
    if self._WatermarkGui then pcall(function() self._WatermarkGui:Destroy() end); self._WatermarkGui = nil; WatermarkFrame = nil end
    if self._SettingsWin and self._SettingsWin.Gui then pcall(function() self._SettingsWin.Gui:Destroy() end); self._SettingsWin = nil end
    if self._GlobalKeys then pcall(function() self._GlobalKeys:Disconnect() end) end
end

function UI:Show()
    for _, w in ipairs(self.Windows) do w:Show() end
end
function UI:Hide()
    for _, w in ipairs(self.Windows) do w:Hide() end
end
function UI:GetWindow(id)
    for _, w in ipairs(self.Windows) do if w.Id == id then return w end end
    return self.Windows[1]
end

return UI
