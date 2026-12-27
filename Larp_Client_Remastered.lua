local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local UIS = game:GetService("UserInputService")
local LocalPlayer = Players.LocalPlayer

local env = type(getgenv) == "function" and getgenv() or _G
if env.LarpMobileUnload then env.LarpMobileUnload() end

local conns, made = {}, {}
local logged = {}
local function guard(name, fn, ...)
    local good, err = pcall(fn, ...)
    if not good and not logged[name .. tostring(err)] then
        logged[name .. tostring(err)] = true
        warn("[LarpMobile] " .. name .. ": " .. tostring(err))
    end
    return good
end
local function connect(sig, fn)
    local c = sig:Connect(function(...) guard("event", fn, ...) end)
    table.insert(conns, c)
    return c
end
local function new(class, props, parent)
    local i = Instance.new(class)
    for k, v in pairs(props) do i[k] = v end
    i.Parent = parent
    return i
end
local function owned(class, props, parent)
    local i = new(class, props, parent)
    made[i] = true
    return i
end
local function drop(i) if i then made[i] = nil i:Destroy() end end

local S, appliers, initial = {}, {}, {}
local RGB = Color3.fromRGB

local gui = new("ScreenGui", {Name = "LarpMobile", ResetOnSpawn = false, DisplayOrder = 50})
local ok, core = pcall(function() return game:GetService("CoreGui") end)
if not (ok and pcall(function() gui.Parent = core end)) then
    gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end

local TweenService = game:GetService("TweenService")
local function tween(obj, time, props, easing)
    TweenService:Create(obj, TweenInfo.new(time, easing or Enum.EasingStyle.Quint, Enum.EasingDirection.Out), props):Play()
end
local function press(b)
    local s = new("UIScale", {}, b)
    connect(b.InputBegan, function(i)
        if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
            tween(s, 0.08, {Scale = 0.95})
        end
    end)
    connect(b.InputEnded, function() tween(s, 0.25, {Scale = 1}, Enum.EasingStyle.Back) end)
end
local THEME = {bg = RGB(8, 8, 10), side = RGB(12, 12, 14), card = RGB(20, 20, 23), line = RGB(40, 40, 45),
    text = RGB(242, 242, 245), dim = RGB(125, 125, 134), off = RGB(46, 46, 52)}
local accent = RGB(240, 240, 245)
local painters = {}
local function repaint() for _, f in ipairs(painters) do f() end end
local function paint(f) table.insert(painters, f) f() end

local function round(i, r) new("UICorner", {CornerRadius = UDim.new(0, r or 8)}, i) end
local function outline(i) new("UIStroke", {Color = THEME.line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, i) end
local function style(i) round(i, 8) end
local function frame(parent, size, pos, color)
    return new("Frame", {Size = size, Position = pos, BackgroundColor3 = color, BorderSizePixel = 0}, parent)
end
local function text(parent, value, size, pos, textSize, color)
    return new("TextLabel", {Size = size, Position = pos, BackgroundTransparency = 1, Text = value,
        TextColor3 = color or THEME.text, Font = Enum.Font.GothamBold, TextSize = textSize,
        TextXAlignment = Enum.TextXAlignment.Left}, parent)
end
local function isPress(i)
    return i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1
end

local function draggable(handle, target, onTap)
    local drag, start, origin, moved
    connect(handle.InputBegan, function(i)
        if not drag and isPress(i) then drag, start, origin, moved = i, i.Position, target.Position, false end
    end)
    connect(UIS.InputChanged, function(i)
        local mouse = drag and drag.UserInputType == Enum.UserInputType.MouseButton1
            and i.UserInputType == Enum.UserInputType.MouseMovement
        if drag and (i == drag or mouse) then
            local d = i.Position - start
            if d.Magnitude > 8 then moved = true end
            if moved then
                target.Position = UDim2.new(origin.X.Scale, origin.X.Offset + d.X, origin.Y.Scale, origin.Y.Offset + d.Y)
            end
        end
    end)
    connect(UIS.InputEnded, function(i)
        local mouse = drag and drag.UserInputType == Enum.UserInputType.MouseButton1
            and i.UserInputType == Enum.UserInputType.MouseButton1
        if drag and (i == drag or mouse) then
            drag = nil
            if not moved and onTap then onTap() end
        end
    end)
end

local W, H = 440, 270
local main = frame(gui, UDim2.fromOffset(W, H), UDim2.fromScale(0.5, 0.5), THEME.bg)
main.AnchorPoint, main.ClipsDescendants = Vector2.new(0.5, 0.5), true
round(main, 12) outline(main)
local scale = new("UIScale", {}, main)
local userScale = 1
local border = main:FindFirstChildOfClass("UIStroke")
border.Color, border.Thickness = RGB(255, 255, 255), 1.5
local shine = new("UIGradient", {Color = ColorSequence.new({
    ColorSequenceKeypoint.new(0, THEME.line), ColorSequenceKeypoint.new(0.5, RGB(255, 255, 255)),
    ColorSequenceKeypoint.new(1, THEME.line)})}, border)
connect(RunService.RenderStepped, function() shine.Rotation = (os.clock() * 60) % 360 end)
local function fit()
    local v = workspace.CurrentCamera.ViewportSize
    scale.Scale = math.min(1, (v.X - 20) / W, (v.Y - 20) / H) * userScale
end
fit()
connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), fit)
local shown, turn = true, 0
local function setOpen(v)
    shown, turn = v, turn + 1
    local mine = turn
    fit()
    local full = scale.Scale
    if v then
        main.Visible = true
        scale.Scale = full * 0.8
        tween(scale, 0.35, {Scale = full}, Enum.EasingStyle.Back)
    else
        tween(scale, 0.18, {Scale = full * 0.8})
        task.delay(0.18, function()
            if mine == turn then main.Visible = false fit() end
        end)
    end
end

local side = frame(main, UDim2.new(0, 104, 1, 0), UDim2.new(), THEME.side)
round(side, 12)
local edge = frame(side, UDim2.new(0, 12, 1, 0), UDim2.new(1, -12, 0, 0), THEME.side)
edge.ZIndex = 0
text(side, "Larp Client\nRemastered", UDim2.new(1, -10, 0, 40), UDim2.fromOffset(10, 0), 12)
local tabs = new("ScrollingFrame", {Size = UDim2.new(1, -10, 1, -44), Position = UDim2.fromOffset(5, 44),
    BorderSizePixel = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2}, side)
tabs.BackgroundTransparency = 1
new("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, tabs)

local top = frame(main, UDim2.new(1, -104, 0, 40), UDim2.fromOffset(104, 0), THEME.bg)
top.Active = true
top.BackgroundTransparency = 1
local title = text(top, "", UDim2.new(1, -52, 1, 0), UDim2.fromOffset(12, 0), 14)
local close = new("TextButton", {Size = UDim2.fromOffset(34, 30), Position = UDim2.new(1, -40, 0, 5),
    BackgroundColor3 = THEME.card, Text = "X", TextColor3 = THEME.dim, Font = Enum.Font.GothamBold,
    TextSize = 14, BorderSizePixel = 0}, top)
round(close, 7)
connect(close.Activated, function() setOpen(false) end)
press(close)
draggable(top, main)

local open = new("TextButton", {Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 12, 0.3, 0),
    BackgroundColor3 = THEME.side, TextColor3 = THEME.text, Text = "LARP", Font = Enum.Font.GothamBold,
    TextSize = 11, ZIndex = 10}, gui)
round(open, 23) outline(open)
draggable(open, open, function() setOpen(not shown) end)
press(open)
local ring = open:FindFirstChildOfClass("UIStroke")
local LOGO = "rbxthumb://type=Asset&id=84451090518248&w=420&h=420"
local icon = new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = LOGO,
    ZIndex = 11}, open)
round(icon, 23)
connect(icon:GetPropertyChangedSignal("IsLoaded"), function() open.Text = icon.IsLoaded and "" or "LARP" end)
local badge = new("ImageLabel", {Size = UDim2.fromOffset(26, 26), Position = UDim2.fromOffset(6, 7),
    BackgroundTransparency = 1, Image = LOGO}, side)
round(badge, 6)
for _, d in ipairs(side:GetChildren()) do
    if d:IsA("TextLabel") then d.Position, d.Size = UDim2.fromOffset(37, 0), UDim2.new(1, -39, 0, 40) d.TextSize = 10 end
end
connect(RunService.RenderStepped, function()
    ring.Color, ring.Thickness = accent, 1.5 + math.sin(os.clock() * 3) * 0.7
end)
local strip = frame(main, UDim2.new(1, -104, 0, 2), UDim2.fromOffset(104, 39), RGB(255, 255, 255))
local sweep = new("UIGradient", {Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 1),
    NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1)})}, strip)
paint(function() strip.BackgroundColor3 = accent end)
connect(RunService.RenderStepped, function()
    sweep.Offset = Vector2.new((os.clock() * 0.5) % 2 - 1, 0)
end)

local pages, page, order, current = {}, nil, 0, nil
local function select(name)
    current = name
    title.Text = name
    for n, p in pairs(pages) do p.page.Visible = n == name end
    if pages[name] then
        pages[name].page.Position = UDim2.fromOffset(132, 40)
        tween(pages[name].page, 0.3, {Position = UDim2.fromOffset(104, 40)})
    end
    repaint()
end
local function header(name)
    order = order + 1
    local tab = new("TextButton", {Size = UDim2.new(1, 0, 0, 34), LayoutOrder = order, Text = name,
        BackgroundColor3 = THEME.card, Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0}, tabs)
    round(tab, 7)
    page = new("ScrollingFrame", {Size = UDim2.new(1, -104, 1, -40), Position = UDim2.fromOffset(104, 40),
        BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, Visible = false}, main)
    new("UIGridLayout", {CellSize = UDim2.new(0.5, -9, 0, 40), CellPadding = UDim2.fromOffset(6, 6),
        SortOrder = Enum.SortOrder.LayoutOrder}, page)
    new("UIPadding", {PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8)}, page)
    pages[name] = {page = page}
    connect(tab.Activated, function() select(name) end)
    paint(function()
        local on = current == name
        tween(tab, 0.2, {BackgroundTransparency = on and 0 or 1, TextColor3 = on and accent or THEME.dim})
    end)
end

local cards = {}
local function button(name, onTap)
    order = order + 1
    local b = new("TextButton", {Text = "", LayoutOrder = order, BackgroundColor3 = THEME.card,
        AutoButtonColor = true, BorderSizePixel = 0}, page)
    round(b, 10) outline(b) press(b)
    new("UIGradient", {Rotation = 90, Color = ColorSequence.new(RGB(255, 255, 255), RGB(190, 190, 205))}, b)
    local label = text(b, name, UDim2.new(1, -44, 1, 0), UDim2.fromOffset(8, 0), 11)
    label.TextWrapped = true
    table.insert(cards, {b, name:lower(), name})
    if onTap then connect(b.Activated, function() onTap(b) end) end
    return b, label
end
local function toggle(name, key, onChange)
    local b, label = button(name)
    initial[key] = false
    appliers[key] = function() if onChange then onChange(S[key] == true) end end
    local track = frame(b, UDim2.fromOffset(30, 16), UDim2.new(1, -36, 0.5, -8), THEME.off)
    round(track, 8)
    local knob = frame(track, UDim2.fromOffset(12, 12), UDim2.fromOffset(2, 2), THEME.text)
    round(knob, 6)
    paint(function()
        local on = S[key] == true
        tween(track, 0.2, {BackgroundColor3 = on and accent or THEME.off})
        tween(knob, 0.25, {Position = UDim2.fromOffset(on and 16 or 2, 2),
            BackgroundColor3 = on and THEME.bg or THEME.text}, Enum.EasingStyle.Back)
    end)
    connect(b.Activated, function()
        S[key] = not S[key]
        repaint()
        if onChange then onChange(S[key]) end
    end)
    return b, label
end
local function cycle(name, key, values, onChange)
    S[key], initial[key] = values[1], values[1]
    appliers[key] = function() if onChange then onChange(S[key]) end end
    local b = button(name)
    local value = text(b, "", UDim2.new(0.5, -6, 1, 0), UDim2.fromScale(0.5, 0), 10)
    value.TextXAlignment = Enum.TextXAlignment.Right
    paint(function() value.Text, value.TextColor3 = tostring(S[key]), accent end)
    connect(b.Activated, function()
        local i = (table.find(values, S[key]) or 0) % #values + 1
        S[key] = values[i]
        repaint()
        if onChange then onChange(values[i]) end
    end)
end

local held = {}
local FOGS = {Grey = RGB(60, 60, 70), Red = RGB(90, 20, 25), Blue = RGB(30, 60, 120), Green = RGB(30, 90, 50),
    Purple = RGB(70, 30, 100)}
local SKIES_REF = {Night = {0, RGB(40, 45, 80)}, Sunset = {17.9, RGB(130, 80, 70)},
    Dawn = {5.9, RGB(110, 90, 120)}, Space = {0, RGB(20, 20, 40)}, Crimson = {0, RGB(95, 12, 22)},
    Void = {0, RGB(10, 10, 14)}, Aurora = {0, RGB(30, 120, 100)}, Galaxy = {0, RGB(60, 30, 100)},
    BloodMoon = {0, RGB(140, 10, 10)}, NorthernLights = {0, RGB(20, 150, 130)}}
local function light(prop, value)
    if value == nil then
        if held[prop] ~= nil then Lighting[prop] = held[prop] held[prop] = nil end
        return
    end
    if held[prop] == nil then held[prop] = Lighting[prop] end
    if Lighting[prop] ~= value then Lighting[prop] = value end
end
local grade = owned("ColorCorrectionEffect", {Enabled = false}, Lighting)
local bloom = owned("BloomEffect", {Enabled = false, Intensity = 1, Size = 24, Threshold = 0.8}, Lighting)
local rays = owned("SunRaysEffect", {Enabled = false, Intensity = 0.2}, Lighting)
local grades = {Vaporwave = {RGB(255, 170, 240), 0.3, 0.1}, Cyberpunk = {RGB(170, 195, 255), 0.45, 0.3},
    Noir = {RGB(255, 255, 255), -1, 0.35}, Warm = {RGB(255, 218, 175), 0.15, 0.05},
    Cold = {RGB(185, 215, 255), 0, 0.1},
    Toxic = {RGB(185, 255, 160), 0.2, 0.2}, Dreamy = {RGB(255, 232, 245), 0.15, -0.12},
    Blood = {RGB(255, 150, 150), 0.1, 0.3}, Retro = {RGB(255, 225, 180), -0.3, 0.2},
    VHS = {RGB(210, 200, 255), -0.2, -0.1}, Thermal = {RGB(255, 90, 40), 1, 0.8},
    NightVision = {RGB(90, 255, 90), -0.6, 0.4}, Underwater = {RGB(90, 180, 220), 0.1, 0},
    Cosmic = {RGB(170, 130, 255), 0.4, 0.2}}

header("World")
cycle("Time", "time", {"Game", 0, 6, 12, 18})
toggle("Fullbright", "bright")
toggle("Fog", "fog")
cycle("Grade", "grade", {"None", "Vaporwave", "Cyberpunk", "Noir", "Warm", "Cold", "Toxic", "Dreamy", "Blood", "Retro", "VHS", "Thermal", "NightVision", "Underwater", "Cosmic"})
toggle("Bloom", "bloom", function(v) bloom.Enabled = v end)
toggle("Sun Rays", "rays", function(v) rays.Enabled = v end)

local sky = owned("Part", {Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false,
    Transparency = 1, Size = Vector3.new(70, 1, 70)}, workspace.CurrentCamera)
local weather = new("ParticleEmitter", {Enabled = false, Shape = Enum.ParticleEmitterShape.Box}, sky)
local kinds = {Snow = {RGB(255, 255, 255), 0.25, 120, 12}, Sakura = {RGB(255, 165, 200), 0.28, 60, 7},
    Rain = {RGB(170, 200, 255), 0.12, 250, 60},
    Embers = {RGB(255, 140, 40), 0.2, 70, 5}, Fireflies = {RGB(200, 255, 90), 0.2, 40, 2},
    Bubbles = {RGB(150, 230, 255), 0.45, 40, 3}, Confetti = {RGB(255, 210, 60), 0.22, 150, 12},
    Leaves = {RGB(200, 120, 40), 0.35, 50, 6}, Meteors = {RGB(255, 170, 80), 0.6, 8, 70},
    Stars = {RGB(255, 255, 210), 0.18, 80, 0.5}, Particles = {RGB(200, 220, 255), 0.1, 120, 1}}
cycle("Weather", "weather", {"None", "Snow", "Rain", "Sakura", "Embers", "Fireflies", "Bubbles", "Confetti", "Leaves", "Meteors", "Stars", "Particles"}, function(v)
    local k = kinds[v]
    weather.Enabled = k ~= nil
    if not k then return end
    weather.Color, weather.Size = ColorSequence.new(k[1]), NumberSequence.new(k[2])
    weather.Rate, weather.Speed = k[3], NumberRange.new(k[4])
    weather.Lifetime, weather.EmissionDirection = NumberRange.new(3), Enum.NormalId.Bottom
end)

header("Avatar")
local hidden, painted, fx, orbs = {}, {}, {}, {}
local function restoreHidden() for p, v in pairs(hidden) do p.Transparency = v end hidden = {} end
local function restorePaint() for p, v in pairs(painted) do p.Material, p.Color = v[1], v[2] end painted = {} end
local function clearFx() for _, i in pairs(fx) do drop(i) end fx = {} end

cycle("Material", "material", {"Default", "Neon", "ForceField", "Glass"}, restorePaint)
toggle("Self Highlight", "chams")
toggle("Trail", "trail", clearFx)
toggle("Aura", "aura", clearFx)
toggle("Glow Light", "glow", clearFx)
toggle("Orbiting Orbs", "orbs")

header("Screen")
local fovSaved
cycle("Field of View", "fov", {"Game", 80, 95, 110}, function(v)
    local cam = workspace.CurrentCamera
    if v == "Game" then
        if fovSaved then cam.FieldOfView = fovSaved fovSaved = nil end
    elseif not fovSaved then
        fovSaved = cam.FieldOfView
    end
end)
local cross = new("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(6, 6), BackgroundColor3 = RGB(240, 240, 245), Visible = false}, gui)
new("UICorner", {CornerRadius = UDim.new(1, 0)}, cross)
toggle("Crosshair Dot", "cross", function(v) cross.Visible = v end)
local stats = new("TextLabel", {AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 4),
    Size = UDim2.fromOffset(110, 22), BackgroundTransparency = 0.3, BackgroundColor3 = RGB(12, 12, 14),
    TextColor3 = RGB(240, 240, 245), Font = Enum.Font.GothamBold, TextSize = 12, Visible = false}, gui)
style(stats)
toggle("FPS Counter", "fps", function(v) stats.Visible = v end)

local function hide(p)
    if hidden[p] == nil then hidden[p] = p.Transparency end
    p.Transparency = 1
end

local frames, since = 0, 0
connect(RunService.RenderStepped, function(dt)
    local cam = workspace.CurrentCamera
    frames, since = frames + 1, since + dt
    if since >= 0.5 then stats.Text = math.floor(frames / since + 0.5) .. " fps"
        .. (S.ping and ("  " .. math.floor(LocalPlayer:GetNetworkPing() * 1000) .. " ms") or "") frames, since = 0, 0 end

    local mood = SKIES_REF[S.sky]
    local t = (S.time ~= "Game" and S.time) or (mood and mood[1]) or nil
    local amb = (S.bright and Color3.new(1, 1, 1))
        or (S.rainbowamb and Color3.fromHSV((os.clock() * 0.08) % 1, 0.65, 1)) or (mood and mood[2]) or nil
    if S.noshadow or S.bright then light("GlobalShadows", false) else light("GlobalShadows", nil) end
    light("ExposureCompensation", S.exp ~= 0 and S.exp or nil)
    light("ClockTime", t)
    light("Ambient", amb)
    light("OutdoorAmbient", amb)
    light("FogColor", S.fog and FOGS[S.fogcol or "Grey"] or nil)
    light("FogStart", S.fog and 0 or nil)
    light("FogEnd", S.fog and 300 or nil)

    if S.fov ~= "Game" then cam.FieldOfView = S.fov end
    if sky.Parent ~= cam then sky.Parent = cam end
    sky.CFrame = CFrame.new(cam.CFrame.Position + Vector3.new(0, 25, 0))

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    if not root then return end

    if S.material ~= "Default" then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p ~= root then
                if not painted[p] then painted[p] = {p.Material, p.Color} end
                p.Material = Enum.Material[S.material]
            end
        end
    end
    local head = char:FindFirstChild("Head")
    if S.headless and head then
        hide(head)
        for _, d in ipairs(head:GetChildren()) do if d:IsA("Decal") then hide(d) end end
    end
    if S.noacc then
        for _, a in ipairs(char:GetChildren()) do
            local h = a:IsA("Accessory") and a:FindFirstChild("Handle")
            if h then hide(h) end
        end
    end

    if S.chams and not (fx.hl and fx.hl.Parent == char) then
        drop(fx.hl)
        fx.hl = owned("Highlight", {FillTransparency = 0.5, DepthMode = Enum.HighlightDepthMode.Occluded}, char)
    elseif not S.chams and fx.hl then
        drop(fx.hl) fx.hl = nil
    end
    if S.trail and not (fx.trail and fx.trail.Parent == root) then
        drop(fx.trail) drop(fx.a0) drop(fx.a1)
        fx.a0 = owned("Attachment", {Position = Vector3.new(0, 0.9, 0)}, root)
        fx.a1 = owned("Attachment", {Position = Vector3.new(0, -0.9, 0)}, root)
        fx.trail = owned("Trail", {Attachment0 = fx.a0, Attachment1 = fx.a1, Lifetime = 0.7}, root)
    end
    if S.aura and not (fx.aura and fx.aura.Parent == root) then
        drop(fx.aura)
        fx.aura = owned("ParticleEmitter", {Rate = 25, Lifetime = NumberRange.new(1), Speed = NumberRange.new(2),
            SpreadAngle = Vector2.new(180, 180), Size = NumberSequence.new(0.3, 0), LightEmission = 1}, root)
    end
    if S.glow and not (fx.glow and fx.glow.Parent == root) then
        drop(fx.glow)
        fx.glow = owned("PointLight", {Range = 20, Brightness = 2.5}, root)
    end

    for i = 1, 3 do
        if S.orbs then
            if not (orbs[i] and orbs[i].Parent) then
                orbs[i] = owned("Part", {Shape = Enum.PartType.Ball, Material = Enum.Material.Neon,
                    Size = Vector3.new(0.55, 0.55, 0.55), Anchored = true, CanCollide = false,
                    CanQuery = false, CanTouch = false}, cam)
            end
            local a = os.clock() * 2.4 + i * math.pi * 2 / 3
            orbs[i].CFrame = CFrame.new(root.Position + Vector3.new(math.cos(a) * 3, 0, math.sin(a) * 3))
        elseif orbs[i] then
            drop(orbs[i]) orbs[i] = nil
        end
    end
end)

connect(LocalPlayer.CharacterAdded, function() hidden, painted, fx = {}, {}, {} end)

header("Larp")
local COIN_IMAGE = {BTC = "", SOL = "", ETH = ""}
local COINS = {{"BTC", "\226\130\191", RGB(247, 147, 26)}, {"SOL", "SOL", RGB(101, 90, 175)},
    {"ETH", "ETH", RGB(99, 123, 218)}}

local coinAsset, coinFaces = {}, {}
local COIN_URL = {BTC = "bitcoin", SOL = "solana", ETH = "ethereum"}
local function showImage(disc, image)
    disc.BackgroundTransparency = 1
    for _, c in ipairs(disc:GetChildren()) do if c:IsA("TextLabel") then c.Visible = false end end
    new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Image = image}, disc)
end
local function coinFace(parent, coin, size, pos)
    local disc = frame(parent, size, pos, coin[3])
    new("UICorner", {CornerRadius = UDim.new(1, 0)}, disc)
    new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = coin[2],
        TextColor3 = RGB(255, 255, 255), Font = Enum.Font.GothamBold, TextScaled = true}, disc)
    local key = coin[1]
    if coinAsset[key] then showImage(disc, coinAsset[key]) else table.insert(coinFaces, {key, disc}) end
end
task.spawn(function()
    local custom = getcustomasset or getsynasset
    for key, chain in pairs(COIN_URL) do
        local good, image = pcall(function()
            if COIN_IMAGE[key] ~= "" then return "rbxassetid://" .. COIN_IMAGE[key] end
            local file = "larp_" .. chain .. ".png"
            if not (isfile and isfile(file)) then
                local data = game:HttpGet("https://raw.githubusercontent.com/trustwallet/assets/master/blockchains/"
                    .. chain .. "/info/logo.png")
                assert(data:sub(2, 4) == "PNG")
                writefile(file, data)
            end
            return custom(file)
        end)
        if good and image then
            coinAsset[key] = image
            for _, f in ipairs(coinFaces) do if f[1] == key then showImage(f[2], image) end end
        end
    end
end)
title.Size = UDim2.new(1, -150, 1, 0)
for i, coin in ipairs(COINS) do
    coinFace(top, coin, UDim2.fromOffset(26, 26), UDim2.new(1, -140 + (i - 1) * 31, 0, 7))
end

toggle("Korblox Deathspeaker leg", "korblox")
toggle("Headless Horseman", "headless", restoreHidden)
toggle("Remove Accessories", "noacc", restoreHidden)
toggle("Orbiting Crypto", "crypto")
toggle("Zombie Animation", "zombie")
local ITEMS = {{"hat1", "Fiery Horns", 215718515}, {"hat2", "Frozen Horns", 74891470},
    {"hat3", "Poisoned Horns", 1744060292}, {"hat4", "Valkyrie Helm", 1365767},
    {"hat5", "Violet Valkyrie", 1402432199},
    {"new0", "Dominus Messor"}, {"new1", "Dominus Praefectus"}, {"new2", "Dominus Formidulosus"}, {"new3", "Dominus Astra"}, {"new4", "Dominus Vespertilio"}, {"new5", "Wanwood Antlers"}, {"new6", "Antlers of Honor"}, {"new7", "Crimsonwrath"}, {"new8", "Azurewrath"}, {"new9", "Sinister Valkyrie"}, {"new10", "Sparkle Time Valkyrie"}, {"new11", "Classic ROBLOX Wizard"}, {"new12", "Catching Snowflakes"}, {"new13", "The Classic ROBLOX Fedora"}, {"new14", "Shaggy"}, {"new15", "BiggerHead"}, {"new16", "Stitchface"}, {"new17", "Take a Chance"}, {"new18", "Noob Attack"}, {"item0", "Dominus Empyreus"},
    {"item1", "Dominus Aureus"},
    {"item2", "Dominus Infernus"},
    {"item3", "Dominus Rex"},
    {"item4", "Wanwood Crown"},
    {"item5", "Lord of the Federation"},
    {"item6", "The Kleos Aphthiton"},
    {"item7", "Sparkle Time Fedora"},
    {"item8", "Bluesteel Fedora"},
    {"item9", "Sinister Branches"},
    {"item10", "Clockwork Shades"},
    {"item11", "Red Domino Crown"},
    {"item12", "Black Iron Antlers"},
    {"item13", "Golden Antlers"},
    {"item14", "Elegant Crown"},
    {"item15", "Ultimate Victory"},
    {"item16", "Classic ROBLOX Fedora"},
    {"item17", "Workclock Headphones"},
    {"item18", "Ice Valkyrie"},
    {"item19", "Blackvalk"},
    {"item20", "Silverthorn Antlers"},
    {"item21", "Lord of the Wasteland"}}
local labels = {}
for _, it in ipairs(ITEMS) do
    local _, label = toggle(it[2], it[1])
    labels[it[1]] = label
end

local function findId(name)
    local editor = game:GetService("AvatarEditorService")
    local params = CatalogSearchParams.new()
    params.SearchKeyword, params.CreatorName, params.IncludeOffSale = name, "Roblox", true
    local good, pages = pcall(function() return editor:SearchCatalogAsync(params) end)
    if not good then pages = editor:SearchCatalog(params) end
    for _, item in ipairs(pages:GetCurrentPage()) do
        if item.Name:lower() == name:lower() then return item.Id end
    end
end

local function fetch(id)
    local found = {}
    for _, o in ipairs(game:GetObjects("rbxassetid://" .. id)) do
        table.insert(found, o)
        for _, d in ipairs(o:GetDescendants()) do table.insert(found, d) end
    end
    return found
end
local function dummy(hum, field, value)
    local desc = Instance.new("HumanoidDescription")
    desc[field] = value
    return Players:CreateHumanoidModelFromDescription(desc, hum.RigType):GetDescendants()
end
local function strip(part)
    for _, d in ipairs(part:GetDescendants()) do
        if d:IsA("JointInstance") or d:IsA("WeldConstraint") or d:IsA("LuaSourceContainer") or d:IsA("Sound") then
            d:Destroy()
        end
    end
    part.Name = "LarpItem"
    part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Massless = false, false, false, false, true
end
local function weld(part, on, c0, c1)
    part.CFrame = on.CFrame
    new("Weld", {Part0 = on, Part1 = part, C0 = c0, C1 = c1}, part)
end

local source, busy, failed, worn = {}, {}, {}, {}
local function takeOff(key)
    if worn[key] then drop(worn[key].part) worn[key] = nil end
end
local function loadHat(it, hum)
    local key = it[1]
    busy[key] = true
    local function handle(list)
        for _, d in ipairs(list) do
            if d.Name == "Handle" and d:IsA("BasePart") then return d end
        end
    end
    if not it[3] then
        local found, id = pcall(findId, it[2])
        if found then it[3] = id end
    end
    local good, part = pcall(function() return handle(fetch(it[3])) end)
    if not (good and part) then
        good, part = pcall(function() return handle(dummy(hum, "HatAccessory", tostring(it[3]))) end)
    end
    busy[key] = nil
    if good and part then source[key] = part:Clone() else
        failed[key] = true
        labels[key].Text = it[2] .. " (failed)"
    end
end
local function wear(key, char, head)
    local part = source[key]:Clone()
    strip(part)
    local att = part:FindFirstChildOfClass("Attachment")
    local on, spot = head, nil
    if att then
        for _, c in ipairs(char:GetChildren()) do
            local m = c:IsA("BasePart") and c:FindFirstChild(att.Name)
            if m then on, spot = c, m break end
        end
    end
    weld(part, on, spot and spot.CFrame or CFrame.new(0, 0.5, 0), att and att.CFrame or CFrame.new())
    part.Parent = char
    made[part] = true
    worn[key] = {part = part, char = char}
end

local faces, faceOld = {}, {}
local function faceRestore()
    for decal, tex in pairs(faceOld) do decal.Texture = tex end
    faceOld = {}
end
for i, name in ipairs({"Epic Face", "Super Super Happy Face", "Playful Vampire",
    "Blue Wistful Wink", "Winning Smile", "ROBLOX Madness Face"}) do
    local key = "face" .. i
    local _, label
    _, label = toggle(name, key, function(on)
        faceRestore()
        if not on then return end
        for j = 1, 6 do if j ~= i then S["face" .. j] = false end end
        repaint()
        task.spawn(function()
            local good = pcall(function()
                if not faces[key] then
                    for _, o in ipairs(fetch(findId(name))) do
                        if o:IsA("Decal") then faces[key] = o.Texture end
                    end
                end
                local decal = LocalPlayer.Character.Head:FindFirstChildOfClass("Decal")
                if S[key] then
                    faceOld[decal] = decal.Texture
                    decal.Texture = assert(faces[key])
                end
            end)
            label.Text = good and name or (name .. " (failed)")
        end)
    end)
end

local JOINTS = {RightUpperLeg = "RightHipRigAttachment", RightLowerLeg = "RightKneeRigAttachment",
    RightFoot = "RightAnkleRigAttachment"}
local legs, legBusy, legFailed, leg = {}, false, false, nil
local function legOff()
    if not leg then return end
    for _, p in ipairs(leg.added) do drop(p) end
    for _, p in ipairs(leg.hidden) do p.LocalTransparencyModifier = 0 end
    for _, m in ipairs(leg.moved) do if leg.char.Parent then m.Parent = leg.char end end
    leg = nil
end
local function loadLeg(hum, r6)
    legBusy = true
    local function collect(list)
        local f = {}
        for _, d in ipairs(list) do
            if d:IsA("CharacterMesh") and d.BodyPart == Enum.BodyPart.RightLeg then f.mesh = d
            elseif d:IsA("MeshPart") and JOINTS[d.Name] and (not f[d.Name] or d.Parent.Name == "R15Fixed") then
                f[d.Name] = d
            end
        end
        if r6 then return f.mesh and f end
        return f.RightUpperLeg and f.RightLowerLeg and f.RightFoot and f
    end
    local good, f = pcall(function() return collect(dummy(hum, "RightLeg", 139607718)) end)
    if not (good and f) then good, f = pcall(function() return collect(fetch(139607718)) end) end
    legBusy = false
    if good and f then legs[r6] = f else legFailed = true end
end
local function legOn(char, src, r6)
    leg = {char = char, added = {}, hidden = {}, moved = {}}
    if r6 then
        for _, c in ipairs(char:GetChildren()) do
            if c:IsA("CharacterMesh") and c.BodyPart == Enum.BodyPart.RightLeg then
                table.insert(leg.moved, c)
                c.Parent = nil
            end
        end
        local mesh = src.mesh:Clone()
        mesh.Parent = char
        made[mesh] = true
        table.insert(leg.added, mesh)
        return
    end
    for name, joint in pairs(JOINTS) do
        local original = char:FindFirstChild(name)
        if original then
            local part = src[name]:Clone()
            strip(part)
            local a, b = original:FindFirstChild(joint), part:FindFirstChild(joint)
            weld(part, original, a and a.CFrame or CFrame.new(), b and b.CFrame or CFrame.new())
            part.Parent = char
            made[part] = true
            table.insert(leg.added, part)
            table.insert(leg.hidden, original)
        end
    end
end

local ZOMBIE = {idle = {616158929, 616160636}, walk = {616168032}, run = {616163682}, jump = {616161997},
    fall = {616157476}, climb = {616156119}, swim = {616165109}, swimidle = {616166655}}
local anim
local function reload(animate, hum)
    animate.Disabled = true
    local animator = hum:FindFirstChildOfClass("Animator")
    if animator then
        for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop(0) end
    end
    animate.Disabled = false
end
local function animOff()
    if not anim then return end
    if anim.char.Parent then
        for a, id in pairs(anim.original) do a.AnimationId = id end
        reload(anim.animate, anim.hum)
    end
    anim = nil
end
local function animOn(char, hum)
    local animate = char:FindFirstChild("Animate")
    if not animate then return end
    local original = {}
    for folder, ids in pairs(ZOMBIE) do
        local value = animate:FindFirstChild(folder)
        local i = 0
        for _, a in ipairs(value and value:GetChildren() or {}) do
            if a:IsA("Animation") then
                i = i + 1
                original[a] = a.AnimationId
                a.AnimationId = "rbxassetid://" .. ids[math.min(i, #ids)]
            end
        end
    end
    if next(original) then
        anim = {char = char, hum = hum, animate = animate, original = original}
        reload(animate, hum)
    end
end

local coins = {}
local function coinsOff()
    for i, p in pairs(coins) do drop(p) coins[i] = nil end
end
local function coinPart(coin, cam)
    local part = owned("Part", {Shape = Enum.PartType.Cylinder, Size = Vector3.new(0.13, 1.08, 1.08),
        Color = coin[3], Material = Enum.Material.Metal, Anchored = true, CanCollide = false,
        CanQuery = false, CanTouch = false, CastShadow = false}, cam)
    for _, side in ipairs({Enum.NormalId.Right, Enum.NormalId.Left}) do
    local gui3d = new("SurfaceGui", {Face = side, LightInfluence = 0,
        SizingMode = Enum.SurfaceGuiSizingMode.FixedSize, CanvasSize = Vector2.new(128, 128)}, part)
    coinFace(gui3d, coin, UDim2.fromScale(1, 1), UDim2.new())
    end
    return part
end

connect(RunService.RenderStepped, function()
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    local cam = workspace.CurrentCamera
    if not (hum and root and head) then coinsOff() return end
    local r6 = hum.RigType == Enum.HumanoidRigType.R6

    for _, it in ipairs(ITEMS) do
        local key = it[1]
        if not S[key] then
            takeOff(key)
            if failed[key] then failed[key] = nil labels[key].Text = it[2] end
        else
            if worn[key] and (worn[key].char ~= char or not worn[key].part.Parent) then takeOff(key) end
            if not source[key] then
                if not busy[key] and not failed[key] then task.spawn(loadHat, it, hum) end
            elseif not worn[key] then
                wear(key, char, head)
            end
        end
    end

    if not S.korblox then
        legOff()
        legFailed = false
    else
        if leg and leg.char ~= char then legOff() end
        if not legs[r6] then
            if not legBusy and not legFailed then task.spawn(loadLeg, hum, r6) end
        elseif not leg then
            legOn(char, legs[r6], r6)
        end
        if leg then for _, p in ipairs(leg.hidden) do p.LocalTransparencyModifier = 1 end end
    end

    if anim and (anim.char ~= char or not S.zombie) then animOff() end
    if S.zombie and not anim and not r6 then animOn(char, hum) end

    if not S.crypto then coinsOff() return end
    for i, coin in ipairs(COINS) do
        if not (coins[i] and coins[i].Parent == cam) then
            drop(coins[i])
            coins[i] = coinPart(coin, cam)
        end
        local a = os.clock() * 2.4 + i * math.pi * 2 / 3
        local pos = root.Position + Vector3.new(math.cos(a) * 3.2, math.sin(os.clock() * 3 + i) * 0.8,
            math.sin(a) * 3.2)
        coins[i].CFrame = CFrame.lookAt(pos, cam.CFrame.Position) * CFrame.Angles(0, math.pi / 2, 0)
    end
end)

local function larpCleanup() legOff() animOff() faceRestore() end

header("Extra")
cycle("Sky Mood", "sky", {"None", "Night", "Sunset", "Dawn", "Space", "Crimson", "Void", "Aurora", "Galaxy", "BloodMoon", "NorthernLights"})
cycle("Saturation", "sat", {0, 0.5, 1, -0.5, -1})
cycle("Contrast", "con", {0, 0.25, 0.5, -0.25})
cycle("Exposure", "exp", {0, 0.5, 1, -0.5, -1})
toggle("No Shadows", "noshadow")
toggle("Rainbow Ambient", "rainbowamb")
cycle("Blur", "blur", {0, 6, 14, 24})
toggle("Motion Blur", "motion")
toggle("Depth of Field", "dof")
toggle("Disco", "disco")

local changed, decals = {}, {}
local function restoreMap()
    for part, o in pairs(changed) do part.Material, part.LocalTransparencyModifier = o, 0 end
    for d, t in pairs(decals) do d.Transparency = t end
    changed, decals = {}, {}
end
local function inCharacter(obj)
    local model = obj:FindFirstAncestorOfClass("Model")
    return model ~= nil and model:FindFirstChildOfClass("Humanoid") ~= nil
end
local function paintMap()
    restoreMap()
    local mat = S.wmat ~= "Default" and Enum.Material[S.wmat] or nil
    local x = S.xray or 0
    if not (mat or x > 0 or S.notex) then return end
    for _, o in ipairs(workspace:GetDescendants()) do
        if not inCharacter(o) then
            if o:IsA("BasePart") and not o:IsA("Terrain") and not made[o] then
                changed[o] = o.Material
                if mat then o.Material = mat end
                o.LocalTransparencyModifier = x
            elseif S.notex and o:IsA("Decal") then
                decals[o] = o.Transparency
                o.Transparency = 1
            end
        end
    end
end
cycle("World Material", "wmat", {"Default", "Neon", "ForceField", "Glass", "Ice", "SmoothPlastic"}, paintMap)
cycle("X-Ray", "xray", {0, 0.4, 0.7}, paintMap)
toggle("No Textures", "notex", paintMap)

toggle("China Hat", "chinahat")
toggle("Foot Ring", "footring")
toggle("Jump Rings", "jumprings")
toggle("Self Rainbow", "selfrainbow")
cycle("Avatar Opacity", "opacity", {0, 0.3, 0.6, 0.9})
cycle("Stretched Res", "stretch", {0, 15, 30, 50})
local zoom
local function cameraApply()
    local p = LocalPlayer
    if not zoom then zoom = {p.CameraMinZoomDistance, p.CameraMaxZoomDistance, p.CameraMode} end
    p.CameraMinZoomDistance = zoom[1]
    p.CameraMaxZoomDistance = S.unlockzoom and 500 or zoom[2]
    p.CameraMode = zoom[3]
    if S.third then p.CameraMode, p.CameraMinZoomDistance = Enum.CameraMode.Classic, 12 end
end
toggle("Unlock Zoom", "unlockzoom", cameraApply)
toggle("Third Person", "third", cameraApply)

local music
toggle("Intro Music", "music", function(on)
    drop(music) music = nil
    if on then
        music = owned("Sound", {SoundId = "rbxassetid://139204474811483", Volume = 0.8, Looped = true}, gui)
        music.TimePosition = 47
        music:Play()
    end
end)

local flakes = {}
toggle("Menu Snow", "menusnow", function(on)
    for i = 1, 25 do
        drop(flakes[i]) flakes[i] = nil
        if on then
            flakes[i] = owned("Frame", {Size = UDim2.fromOffset(3, 3), BorderSizePixel = 0,
                Position = UDim2.fromScale(math.random(), math.random())}, main)
        end
    end
end)
local notice = text(gui, "", UDim2.fromOffset(240, 24), UDim2.new(0.5, -120, 1, -34), 12)
notice.TextXAlignment = Enum.TextXAlignment.Center
local function notify(msg)
    notice.Text = msg
    task.delay(2, function() notice.Text = "" end)
end
toggle("Show Ping", "ping")

local tung, tungState
local function tungOff()
    drop(tung) tung, tungState = nil, nil
    local char = LocalPlayer.Character
    for _, d in ipairs(char and char:GetDescendants() or {}) do
        if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end
    end
end
local function tungLoad()
    tungState = "loading"
    local good = pcall(function()
        local rig = owned("Model", {}, nil)
        for _, o in ipairs(game:GetObjects("rbxassetid://132837055772351")) do o.Parent = rig end
        local count = 0
        for _, d in ipairs(rig:GetDescendants()) do
            if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("Humanoid") then d:Destroy()
            elseif d:IsA("BasePart") then
                count = count + 1
                d.Anchored, d.CanCollide, d.CanQuery, d.CanTouch = true, false, false, false
            end
        end
        assert(count > 0)
        rig:ScaleTo(rig:GetScale() * 6 / rig:GetExtentsSize().Y)
        if S.tung then tung = rig else drop(rig) end
    end)
    if not good then tungState = "failed" notify("Tung Tung failed to load") end
end
toggle("Tung Tung Sahur", "tung", function(on) if not on then tungOff() end end)

local function save()
    if not writefile then return notify("No file functions") end
    writefile("larp_mobile.json", game:GetService("HttpService"):JSONEncode(S))
    notify("Saved")
end
local function load()
    if not (readfile and isfile and isfile("larp_mobile.json")) then return notify("No saved config") end
    local good, data = pcall(function()
        return game:GetService("HttpService"):JSONDecode(readfile("larp_mobile.json"))
    end)
    if not good then return notify("Config is unreadable") end
    for k, v in pairs(data) do
        if appliers[k] and type(v) == type(S[k] == nil and false or S[k]) then S[k] = v appliers[k]() end
    end
    repaint()
    notify("Loaded")
end
button("Save Config", save)
button("Load Config", load)

local hat, ring, jumps, wasAir = nil, nil, {}, false
local function adorn(class, props)
    props.Color3 = accent
    return owned(class, props, gui)
end
local flat = CFrame.Angles(math.rad(90), 0, 0)
connect(RunService.RenderStepped, function(dt)
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local head = char and char:FindFirstChild("Head")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    for _, f in pairs(flakes) do
        f.Position = UDim2.fromScale(f.Position.X.Scale, (f.Position.Y.Scale + dt * 0.12) % 1)
    end
    if not (root and head and hum) then return end

    if S.chinahat then
        if not hat then
            hat = adorn("ConeHandleAdornment", {Radius = 1.5, Height = 0.9, CFrame = CFrame.new(0, 0.6, 0) * flat,
                Transparency = 0.3})
        end
        hat.Adornee, hat.Color3 = head, accent
    elseif hat then drop(hat) hat = nil end

    if S.footring then
        if not ring then
            ring = adorn("CylinderHandleAdornment", {Radius = 2.7, InnerRadius = 2.5, Height = 0.05,
                CFrame = CFrame.new(0, -2.8, 0) * flat})
        end
        ring.Adornee, ring.Color3 = root, accent
    elseif ring then drop(ring) ring = nil end

    local air = hum.FloorMaterial == Enum.Material.Air
    if S.jumprings and air and not wasAir then
        local anchor = owned("Part", {Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1,
            CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0))}, workspace.CurrentCamera)
        local a = adorn("CylinderHandleAdornment", {Adornee = anchor, Height = 0.05, CFrame = flat})
        table.insert(jumps, {anchor, a, os.clock()})
    end
    wasAir = air
    for i = #jumps, 1, -1 do
        local j, age = jumps[i], os.clock() - jumps[i][3]
        if age > 0.7 then
            drop(j[1]) drop(j[2]) table.remove(jumps, i)
        else
            j[2].Radius, j[2].InnerRadius = 1 + age * 11, 0.8 + age * 11
        end
    end

    local rainbow = S.selfrainbow and Color3.fromHSV((os.clock() * 0.25) % 1, 0.8, 1)
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p ~= root then
            if rainbow and S.material ~= "Default" then p.Color = rainbow end
            if S.opacity > 0 then p.LocalTransparencyModifier = S.opacity end
        end
    end
    if rainbow and fx.hl then fx.hl.FillColor = rainbow end

    if S.tung then
        if not tung then
            if not tungState then task.spawn(tungLoad) end
        else
            tung.Parent = workspace.CurrentCamera
            tung:PivotTo(root.CFrame)
            for _, d in ipairs(char:GetDescendants()) do
                if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 1 end
            end
        end
    end
end)

RunService:BindToRenderStep("LarpStretch", Enum.RenderPriority.Camera.Value + 2, function()
    local v = S.stretch or 0
    if v > 0 then
        local cam = workspace.CurrentCamera
        cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, 1 - v / 100, 0, 0, 0, 1)
    end
end)

local blur = owned("BlurEffect", {Size = 0}, Lighting)
local depth = owned("DepthOfFieldEffect", {Enabled = false, FocusDistance = 30, InFocusRadius = 20,
    FarIntensity = 0.7}, Lighting)
local lastLook
local function effects()
    local look = workspace.CurrentCamera.CFrame.LookVector
    local turn = lastLook and (look - lastLook).Magnitude or 0
    lastLook = look
    blur.Size = S.blur + (S.motion and math.min(turn * 160, 24) or 0)
    depth.Enabled = S.dof == true
    local g = grades[S.grade]
    grade.Enabled = g ~= nil or S.disco == true or S.sat ~= 0 or S.con ~= 0
    grade.TintColor = S.disco and Color3.fromHSV((os.clock() * 0.35) % 1, 0.45, 1) or (g and g[1] or Color3.new(1, 1, 1))
    grade.Saturation = math.clamp((g and g[2] or 0) + S.sat, -1, 1)
    grade.Contrast = (g and g[3] or 0) + S.con
end
connect(RunService.RenderStepped, effects)

local function extraCleanup()
    restoreMap() tungOff()
    RunService:UnbindFromRenderStep("LarpStretch")
    if zoom then S.unlockzoom, S.third = false, false cameraApply() end
end

local function setupMore()
local particles, shapes, items = {}, {}, {}
local function char() return LocalPlayer.Character end
local function part(name) local c = char() return c and c:FindFirstChild(name) end

header("FX")
cycle("Fog Colour", "fogcol", {"Grey", "Red", "Blue", "Green", "Purple"})
toggle("Animated Body Colors", "animcolor", function(on) if not on then restorePaint() end end)
toggle("Holographic Body", "holo", function(on) if not on then restorePaint() end end)
toggle("Metal Body", "metal", function(on) if not on then restorePaint() end end)
toggle("Animated Outline", "outline1")
toggle("Double Outline", "outline2")
local EMIT = {{"Footsteps", "HumanoidRootPart", RGB(200, 200, 200), 12, 1, 0.4, -2.8},
    {"Floating Particles", "HumanoidRootPart", RGB(255, 255, 255), 10, 1, 0.15},
    {"Shoulder Particles", "UpperTorso", RGB(170, 120, 255), 15, 1, 0.2, 0.9},
    {"Hand Particles", "RightHand", RGB(80, 220, 255), 20, 1, 0.2}, {"Head Particles", "Head", RGB(255, 220, 90), 12, 1, 0.2, 1},
    {"Animated Aura", "HumanoidRootPart", RGB(255, 255, 255), 30, 2, 0.35},
    {"Lightning Aura", "HumanoidRootPart", RGB(120, 190, 255), 90, 14, 0.12},
    {"Flame Aura", "HumanoidRootPart", RGB(255, 100, 20), 60, 3, 0.6},
    {"Smoke Aura", "HumanoidRootPart", RGB(80, 80, 80), 25, 1, 1.2},
    {"Energy Aura", "HumanoidRootPart", RGB(60, 255, 160), 50, 5, 0.25}}
for i, e in ipairs(EMIT) do
    toggle(e[1], "emit" .. i)
end
toggle("Floating Halo", "halo")
toggle("Animated Halo", "halospin")
cycle("Wings", "wings", {"Off", "Angel", "Demon", "Floating"})
toggle("Animated Wings", "flap")
toggle("Shoulder Pets", "pets")
toggle("Lightning Storm", "storm")
toggle("Film Grain", "grain")

header("Items+")
toggle("Float Worn Items", "float")
toggle("Orbit Worn Items", "orbitItems")
toggle("Stack Worn Items", "stack")
cycle("Move Up", "offy", {0, 0.5, 1, 2, -0.5})
cycle("Move Forward", "offz", {0, 0.5, 1, -0.5, -1})
cycle("Rotate", "rot", {0, 45, 90, 180, 270})
cycle("Item Size", "isize", {1, 1.5, 2, 0.5, 0.75})
toggle("Built-in Effects Off", "fxoff")
cycle("Effect Intensity", "fxrate", {1, 2, 0.5})
cycle("Effect Size", "fxsize", {1, 1.5, 2, 0.5})
cycle("Effect Speed", "fxspeed", {1, 2, 0.5})

header("UI")
cycle("UI Transparency", "alpha", {0, 0.2, 0.4}, function(v) main.BackgroundTransparency, side.BackgroundTransparency = v, v
    edge.BackgroundTransparency = v == 0 and 0 or 1 end)
local uiBlur = owned("BlurEffect", {Size = 0}, Lighting)
toggle("UI Blur", "uiblur")
cycle("Font", "font", {"GothamBold", "Code", "Arcade", "SciFi", "Fantasy"}, function(v)
    for _, d in ipairs(gui:GetDescendants()) do
        if d:IsA("TextLabel") or d:IsA("TextButton") then d.Font = Enum.Font[v] end
    end
end)
local backdrop = new("ImageLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    ImageTransparency = 0.7, ZIndex = 0}, main)
round(backdrop, 12)
local box = new("TextBox", {Text = "", PlaceholderText = "Background image ID", LayoutOrder = 999,
    BackgroundColor3 = THEME.card, TextColor3 = THEME.text, TextSize = 11, ClearTextOnFocus = false}, pages.UI.page)
connect(box.FocusLost, function() backdrop.Image = "rbxassetid://" .. box.Text:gsub("%D", "") end)
toggle("Watermark", "mark")
toggle("Session Timer", "timer")
toggle("Performance Monitor", "perf")
toggle("FPS Graph", "fpsgraph")
toggle("Ping Graph", "pinggraph")
toggle("Notifications Off", "quiet")
cycle("Music Volume", "volume", {0.8, 0.4, 0.1, 1})
cycle("Profile", "profile", {1, 2, 3})
local function path() return "larp_profile" .. S.profile .. ".json" end
button("Save Profile", function()
    if not writefile then return notify("No file functions") end
    writefile(path(), game:GetService("HttpService"):JSONEncode(S))
    notify("Profile saved")
end)
local function applyAll(data)
    for k, v in pairs(data) do
        if appliers[k] and k ~= "profile" then S[k] = v appliers[k]() end
    end
    repaint()
end
button("Load Profile", function()
    if not (readfile and isfile and isfile(path())) then return notify("Empty profile") end
    local good, data = pcall(function() return game:GetService("HttpService"):JSONDecode(readfile(path())) end)
    if good then applyAll(data) else notify("Profile is unreadable") end
end)
button("Reset Settings", function() applyAll(initial) end)
button("Hide All UI", function() setOpen(false) open.BackgroundTransparency, open.TextTransparency = 0.9, 0.9 end)
connect(open.Activated, function() open.BackgroundTransparency, open.TextTransparency = 0, 0 end)

local hud = text(gui, "", UDim2.fromOffset(220, 40), UDim2.new(0.5, -110, 0, 26), 11)
hud.TextXAlignment = Enum.TextXAlignment.Center
local bars, grains = {}, {}
for i = 1, 30 do
    bars[i] = frame(gui, UDim2.fromOffset(3, 1), UDim2.new(1, -110 + i * 3, 0, 60), THEME.text)
    bars[i].Visible = false
    grains[i] = frame(gui, UDim2.fromOffset(2, 2), UDim2.new(), THEME.text)
    grains[i].Visible, grains[i].BackgroundTransparency = false, 0.5
end
local started, tick, flash = os.clock(), 0, 0
local outlines = {}
local function hl(i, on, color)
    if on and not (outlines[i] and outlines[i].Parent == char()) then
        drop(outlines[i])
        outlines[i] = owned("Highlight", {FillTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded}, char())
    elseif not on and outlines[i] then
        drop(outlines[i]) outlines[i] = nil
    end
    if on then outlines[i].OutlineColor = color end
end
local function shape(key, class, on, adornee, cf, props)
    if not on or not adornee then drop(shapes[key]) shapes[key] = nil return end
    if not shapes[key] then props.Color3 = accent shapes[key] = owned(class, props, gui) end
    shapes[key].Adornee, shapes[key].CFrame = adornee, cf
end

local seen = setmetatable({}, {__mode = "k"})
local function tune(d)
    local o = seen[d]
    if d:IsA("ParticleEmitter") then
        if not o then o = {d.Enabled, d.Rate, d.Size, d.TimeScale} seen[d] = o end
        d.Enabled, d.Rate, d.TimeScale = o[1] and not S.fxoff, o[2] * S.fxrate, math.min(1, o[4] * S.fxspeed)
        if o[5] == S.fxsize then return end
        o[5] = S.fxsize
        local keys = {}
        for i, k in ipairs(o[3].Keypoints) do
            keys[i] = NumberSequenceKeypoint.new(k.Time, k.Value * S.fxsize, k.Envelope * S.fxsize)
        end
        d.Size = NumberSequence.new(keys)
    elseif d:IsA("Fire") or d:IsA("Smoke") then
        if not o then o = {d.Enabled, d.Size} seen[d] = o end
        d.Enabled, d.Size = o[1] and not S.fxoff, o[2] * S.fxsize
    elseif d:IsA("Sparkles") or d:IsA("Trail") or d:IsA("Beam") then
        if not o then o = {d.Enabled} seen[d] = o end
        d.Enabled = o[1] and not S.fxoff
    elseif d:IsA("PointLight") then
        if not o then o = {d.Enabled, d.Brightness, d.Range} seen[d] = o end
        d.Enabled, d.Brightness, d.Range = o[1] and not S.fxoff, o[2] * S.fxrate, o[3] * S.fxsize
    end
end

connect(RunService.RenderStepped, function(dt)
    local t, c, root = os.clock(), char(), part("HumanoidRootPart")
    uiBlur.Size = (S.uiblur and main.Visible) and 12 or 0
    if music then music.Volume = S.volume end
    notice.Visible = not S.quiet
    for i, g in ipairs(grains) do
        g.Visible = S.grain == true
        if S.grain then g.Position = UDim2.fromScale(math.random(), math.random()) end
    end
    flash = math.max(0, flash - dt * 3)
    if S.storm and math.random() < dt * 0.25 then flash = 0.6 end
    if flash > 0 then grade.Enabled, grade.Brightness = true, flash else grade.Brightness = 0 end

    tick = tick + dt
    if tick >= 0.25 then
        tick = 0
        local ping = math.floor(LocalPlayer:GetNetworkPing() * 1000)
        local lines = {}
        if S.mark then table.insert(lines, "Larp Client Remastered") end
        if S.timer then table.insert(lines, string.format("%02d:%02d", (t - started) // 60, (t - started) % 60)) end
        if S.perf then
            table.insert(lines, string.format("%.1f ms  %d MB", dt * 1000,
                game:GetService("Stats"):GetTotalMemoryUsageMb()))
        end
        hud.Text = table.concat(lines, "  |  ")
        local value = S.pinggraph and ping / 8 or 1 / math.max(dt, 0.001) / 2
        for i = 1, 29 do bars[i].Size = bars[i + 1].Size end
        bars[30].Size = UDim2.fromOffset(2, math.clamp(value, 1, 40))
        for _, b in ipairs(bars) do b.Visible = S.fpsgraph == true or S.pinggraph == true end
    end
    if not root then return end

    local rainbow = Color3.fromHSV((t * 0.3) % 1, 0.7, 1)
    if S.animcolor or S.holo or S.metal then
        for _, p in ipairs(c:GetDescendants()) do
            if p:IsA("BasePart") and p ~= root then
                if not painted[p] then painted[p] = {p.Material, p.Color} end
                if S.metal then p.Material = Enum.Material.Metal end
                if S.holo then p.Material, p.Color = Enum.Material.ForceField, rainbow end
                if S.animcolor then p.Color = rainbow end
            end
        end
    end
    hl(1, S.outline1, rainbow)
    hl(2, S.outline2, accent)
    for i, e in ipairs(EMIT) do
        local on, host = S["emit" .. i], part(e[2]) or root
        local p = particles[i]
        if on and not (p and p[1].Parent == host) then
            if p then drop(p[2]) drop(p[1]) end
            local at = owned("Attachment", {Position = Vector3.new(0, e[7] or 0, 0)}, host)
            local em = owned("ParticleEmitter", {Color = ColorSequence.new(e[3]), Rate = e[4], Speed = NumberRange.new(e[5]),
                Size = NumberSequence.new(e[6], 0), Lifetime = NumberRange.new(0.8), SpreadAngle = Vector2.new(180, 180),
                LightEmission = 0.8}, at)
            particles[i] = {at, em}
        elseif not on and p then
            drop(p[2]) drop(p[1]) particles[i] = nil
        end
    end

    local head, torso = part("Head"), part("UpperTorso") or part("Torso")
    local spin = S.halospin and CFrame.Angles(0, t * 3, 0.2) or CFrame.new()
    shape("halo", "CylinderHandleAdornment", S.halo or S.halospin, head,
        CFrame.new(0, 1.3, 0) * spin * flat, {Radius = 0.9, InnerRadius = 0.7, Height = 0.1})
    local style = S.wings
    local beat = S.flap and math.sin(t * 5) * 0.35 or 0
    for side2 = -1, 1, 2 do
        for f = 1, 5 do
            local gap = style == "Floating" and 0.8 or 0
            local angle = side2 * (0.5 + beat)
            local cf = CFrame.new(side2 * (0.4 + gap), 0.3, 0.7) * CFrame.Angles(0, -angle, 0)
                * CFrame.new(side2 * f * 0.45, (style == "Demon" and 0.5 or 0.2) * f - f * f * 0.07, 0)
            shape("wing" .. side2 .. f, "BoxHandleAdornment", style ~= "Off", torso, cf,
                {Size = Vector3.new(0.4, 2.4 - f * 0.3, 0.08), Transparency = 0.15})
            local w = shapes["wing" .. side2 .. f]
            if w then w.Color3 = style == "Demon" and RGB(120, 10, 20) or RGB(245, 245, 255) end
        end
        shape("pet" .. side2, "SphereHandleAdornment", S.pets, root,
            CFrame.new(side2 * 2, 1.8 + math.sin(t * 3 + side2) * 0.3, 0), {Radius = 0.4})
    end

    local n = 0
    for _, w in pairs(worn) do
        n = n + 1
        local p = w.part
        local weld2 = p:FindFirstChildOfClass("Weld")
        if weld2 then
            if not items[p] then items[p] = {weld2.C0, p.Size} end
            local base = items[p]
            local y = S.offy + (S.float and S.fheight + math.sin(t * S.fspeed + n) * 0.3 or 0) + (S.stack and (n - 1) * 0.8 or 0)
            local turn = (S.opause and 0 or t * S.ospeed) * (S.odir or 1) + n * (S.ospace or 2) + math.rad(S.ostart)
            local axis = S.oaxis == "Vertical" and CFrame.Angles(turn, 0, 0) or CFrame.Angles(0, turn, 0)
            local orbit = S.orbitItems and axis * CFrame.new(0, 0, -(S.orad or 3)) or CFrame.new()
            if S.orbitItems and S.path == "Figure8" then
                orbit = CFrame.new(math.sin(turn) * S.orad, 0, math.sin(turn * 2) * S.orad / 2)
            end
            weld2.C0 = orbit * CFrame.new(0, y, -S.offz) * CFrame.Angles(0, math.rad(S.rot) + t * S.rspeed, 0) * base[1]
            local mesh = p:FindFirstChildOfClass("SpecialMesh")
            if mesh then
                items[p][3] = items[p][3] or mesh.Scale
                mesh.Scale = items[p][3] * S.isize
            else
                p.Size = base[2] * S.isize
            end
            for _, d in ipairs(p:GetDescendants()) do tune(d) end
        end
    end
end)
end
setupMore()

local function setupVisuals()
local features, held2 = {}, {}
local function hold(obj, prop, value)
    local saved = held2[obj] or {}
    held2[obj] = saved
    if value == nil then
        if saved[prop] ~= nil then obj[prop] = saved[prop] saved[prop] = nil end
    else
        if saved[prop] == nil then saved[prop] = obj[prop] end
        obj[prop] = value
    end
end
local function feature(name, fn) table.insert(features, {name = name, fn = fn, wait = 0}) end

header("World+")
cycle("Sky Event", "event", {"Off", "Eclipse", "Solar Flare"})
toggle("Shooting Stars", "shoot")
toggle("Fireworks", "fireworks")
cycle("Particles+", "dust", {"Off", "Ash", "Embers", "Dust", "Sandstorm"})
toggle("Animated Fog", "fogmove")
toggle("Animated Clouds", "clouds")
cycle("Terrain Water", "water", {"Game", "Blue", "Pink", "Green", "Black"})
cycle("Water Clarity", "clear", {"Game", 0, 0.5, 1})
toggle("Surface Reflections", "reflect")

local event = owned("ColorCorrectionEffect", {Enabled = false}, Lighting)
feature("sky event", function(t)
    event.Enabled = S.event ~= "Off"
    local eclipse = S.event == "Eclipse"
    event.Brightness = eclipse and -0.3 or 0.15 + math.sin(t * 3) * 0.08
    event.TintColor = eclipse and RGB(140, 120, 200) or RGB(255, 210, 150)
end)
local WATER = {Blue = RGB(20, 110, 200), Pink = RGB(230, 90, 170), Green = RGB(30, 160, 90), Black = RGB(5, 5, 10)}
feature("water", function()
    hold(workspace.Terrain, "WaterColor", WATER[S.water])
    hold(workspace.Terrain, "WaterTransparency", S.clear ~= "Game" and S.clear or nil)
    hold(Lighting, "EnvironmentSpecularScale", S.reflect and 1 or nil)
end)
feature("clouds", function(t)
    local layer = workspace.Terrain:FindFirstChildOfClass("Clouds")
    if layer then hold(layer, "Cover", S.clouds and 0.6 + math.sin(t * 0.3) * 0.25 or nil) end
end)
feature("animated fog", function(t)
    if S.fog and S.fogmove then Lighting.FogEnd = 300 + math.sin(t) * 150 end
end)

local cloud = owned("Part", {Anchored = true, CanCollide = false, CanQuery = false, Transparency = 1,
    Size = Vector3.new(80, 1, 80)}, workspace.CurrentCamera)
local dust = new("ParticleEmitter", {Enabled = false, Shape = Enum.ParticleEmitterShape.Box}, cloud)
local DUST = {Ash = {RGB(120, 120, 120), 0.2, 60, 3}, Embers = {RGB(255, 120, 30), 0.15, 60, 4},
    Dust = {RGB(180, 160, 120), 0.3, 80, 2}, Sandstorm = {RGB(210, 170, 100), 1.2, 250, 45}}
feature("dust", function()
    local d = DUST[S.dust]
    dust.Enabled = d ~= nil
    if not d then return end
    cloud.CFrame = CFrame.new(workspace.CurrentCamera.CFrame.Position + Vector3.new(0, 15, 0))
    dust.Color, dust.Size = ColorSequence.new(d[1]), NumberSequence.new(d[2])
    dust.Rate, dust.Speed, dust.Lifetime = d[3], NumberRange.new(d[4]), NumberRange.new(3)
    dust.EmissionDirection = S.dust == "Sandstorm" and Enum.NormalId.Right or Enum.NormalId.Bottom
    dust.Transparency = NumberSequence.new(0.4)
end)

local sparks = {}
local function spark(pos, velocity, color, life)
    local p = owned("Part", {Anchored = true, CanCollide = false, CanQuery = false, Material = Enum.Material.Neon,
        Color = color, Size = Vector3.new(0.6, 0.6, 0.6), CFrame = CFrame.new(pos)}, workspace.CurrentCamera)
    local a = owned("Attachment", {Position = Vector3.new(0, 0.3, 0)}, p)
    local b = owned("Attachment", {Position = Vector3.new(0, -0.3, 0)}, p)
    owned("Trail", {Attachment0 = a, Attachment1 = b, Color = ColorSequence.new(color), Lifetime = 0.5}, p)
    table.insert(sparks, {p, velocity, os.clock() + life})
end
local nextStar, nextBoom = 0, 0
feature("fireworks and stars", function(t, dt)
    local eye = workspace.CurrentCamera.CFrame.Position
    local at = eye + Vector3.new(math.random(-150, 150), math.random(80, 130), math.random(-150, 150))
    if S.shoot and t > nextStar then
        nextStar = t + 1.5
        spark(at, Vector3.new(90, -30, 40), RGB(255, 255, 255), 1.2)
    end
    if S.fireworks and t > nextBoom then
        nextBoom = t + 2
        local color = Color3.fromHSV(math.random(), 0.8, 1)
        for i = 1, 14 do
            spark(at, Vector3.new(math.random(-30, 30), math.random(-20, 35), math.random(-30, 30)), color, 1)
        end
    end
    for i = #sparks, 1, -1 do
        local k = sparks[i]
        if t > k[3] then drop(k[1]) table.remove(sparks, i)
        else k[1].CFrame = k[1].CFrame + k[2] * dt end
    end
end)

header("Looks+")
cycle("Skin Material", "skin", {"Off", "Marble", "Chrome", "Iridescent", "Glass"})
toggle("Pulsing Glow", "pulse")
toggle("Body Part Outlines", "boxes")
toggle("Nameplate", "plate")
cycle("Symbols", "symbol", {"Off", "Hearts", "Stars", "Diamonds", "Crowns"})
cycle("Item Colour", "icolor", {"Game", "Red", "Gold", "White", "Black", "Rainbow"})
cycle("Item Material", "imat", {"Game", "Neon", "Glass", "ForceField", "Metal"})
cycle("Item Opacity", "ialpha", {0, 0.3, 0.6})
cycle("Orbit Radius", "orad", {3, 5, 2})
cycle("Orbit Spacing", "ospace", {2, 1, 3})
cycle("Orbit Axis", "oaxis", {"Horizontal", "Vertical"})
cycle("Orbit Direction", "odir", {1, -1})

local function character() return LocalPlayer.Character end
local skinned = {}
feature("skin material", function(t)
    local c = character()
    if S.skin == "Off" then
        for p, o in pairs(skinned) do p.Material, p.Color, p.Reflectance = o[1], o[2], o[3] skinned[p] = nil end
        return
    end
    for _, p in ipairs(c and c:GetDescendants() or {}) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            skinned[p] = skinned[p] or {p.Material, p.Color, p.Reflectance}
            local o = skinned[p]
            p.Material = (S.skin == "Marble" and Enum.Material.Marble) or (S.skin == "Glass" and Enum.Material.Glass)
                or Enum.Material.SmoothPlastic
            p.Reflectance = S.skin == "Chrome" and 0.6 or 0.1
            p.Color = S.skin == "Iridescent" and Color3.fromHSV((t * 0.1 + p.Position.Y * 0.1) % 1, 0.5, 1) or o[2]
        end
    end
end)
local glow, boxes = nil, {}
feature("pulsing glow", function(t)
    local root = character() and character():FindFirstChild("HumanoidRootPart")
    if not (S.pulse and root) then drop(glow) glow = nil return end
    if not (glow and glow.Parent == root) then drop(glow) glow = owned("PointLight", {Range = 18}, root) end
    glow.Color, glow.Brightness = accent, 2 + math.sin(t * 4) * 1.5
end)
feature("part outlines", function()
    for part, box in pairs(boxes) do
        if not S.boxes or not part.Parent or box.Adornee ~= part then drop(box) boxes[part] = nil end
    end
    for _, p in ipairs(S.boxes and character() and character():GetChildren() or {}) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" and not boxes[p] then
            boxes[p] = owned("SelectionBox", {Adornee = p, LineThickness = 0.02, Color3 = accent}, gui)
        end
    end
end)
local SYMBOLS = {Hearts = "\226\153\165", Stars = "\226\152\133", Diamonds = "\226\151\134", Crowns = "\226\153\155"}
local boards = {}
feature("nameplate and symbols", function(t)
    local head = character() and character():FindFirstChild("Head")
    for i = 0, 5 do
        local value = i == 0 and (S.plate and LocalPlayer.DisplayName) or (i > 0 and SYMBOLS[S.symbol]) or nil
        local b = boards[i]
        if not (value and head) then
            if b then drop(b) boards[i] = nil end
        else
            if not (b and b.Parent) then
                b = owned("BillboardGui", {Size = UDim2.fromOffset(160, 24)}, gui)
                new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextSize = 18,
                    Font = Enum.Font.GothamBold, TextStrokeTransparency = 0}, b)
                boards[i] = b
            end
            b.Adornee = head
            local a = t + i * 1.26
            b.StudsOffset = i == 0 and Vector3.new(0, 2.2, 0)
                or Vector3.new(math.cos(a) * 2.5, math.sin(a * 2) * 0.5, math.sin(a) * 2.5)
            local label = b:FindFirstChildOfClass("TextLabel")
            label.Text, label.TextColor3 = value, accent
        end
    end
end)
local ITEM_COLORS = {Red = RGB(220, 30, 40), Gold = RGB(255, 200, 40), White = RGB(255, 255, 255), Black = RGB(10, 10, 10)}
local dressed = setmetatable({}, {__mode = "k"})
feature("item look", function(t)
    for _, w in pairs(worn) do
        local p = w.part
        local o = dressed[p]
        if not o then
            local mesh = p:FindFirstChildOfClass("SpecialMesh")
            o = {p.Color, p.Material, p.Transparency, mesh, mesh and mesh.TextureId, mesh and mesh.VertexColor}
            dressed[p] = o
        end
        local color = S.icolor == "Rainbow" and Color3.fromHSV((t * 0.3) % 1, 0.8, 1) or ITEM_COLORS[S.icolor]
        p.Color = color or o[1]
        p.Material = S.imat ~= "Game" and Enum.Material[S.imat] or o[2]
        p.Transparency = math.max(o[3], S.ialpha)
        if o[4] then
            o[4].TextureId = color and "" or o[5]
            o[4].VertexColor = color and Vector3.new(color.R, color.G, color.B) or o[6]
        end
    end
end)

header("Fix")
button("Retry Failed Items", function()
    for k in pairs(failed) do failed[k] = nil labels[k].Text = labels[k].Text:gsub(" %(failed%)", "") end
    legFailed, tungState = false, tung and tungState or nil
    notify("Retrying")
end)

connect(RunService.RenderStepped, function(dt)
    local t = os.clock()
    for _, f in ipairs(features) do
        if t >= f.wait and not guard(f.name, f.fn, t, dt) then f.wait = t + 3 end
    end
end)
return function()
    for obj, saved in pairs(held2) do
        for prop, v in pairs(saved) do guard("restore", function() obj[prop] = v end) end
    end
    for p, o in pairs(skinned) do p.Material, p.Color, p.Reflectance = o[1], o[2], o[3] end
end
end
local visualsCleanup = setupVisuals()

local function setupPreview()
local GuiService = game:GetService("GuiService")
header("Profile")
toggle("Avatar Preview", "preview")
toggle("Show With Roblox Menu", "menupreview")
toggle("Spin Preview", "previewspin")

local panel = frame(gui, UDim2.fromOffset(150, 210), UDim2.new(1, -160, 0.5, -105), THEME.bg)
panel.Visible, panel.Active, panel.ZIndex = false, true, 20
round(panel, 12) outline(panel)
draggable(panel, panel)
text(panel, LocalPlayer.DisplayName, UDim2.new(1, -16, 0, 22), UDim2.fromOffset(8, 2), 11)
local view = new("ViewportFrame", {Size = UDim2.new(1, -8, 1, -28), Position = UDim2.fromOffset(4, 24),
    BackgroundTransparency = 1, Ambient = RGB(180, 180, 180)}, panel)
local world = new("WorldModel", {}, view)
local camera = new("Camera", {FieldOfView = 40}, view)
view.CurrentCamera = camera

local model
local function makeCopy()
    local source = (S.tung and tung) or LocalPlayer.Character
    if not source then return end
    local archivable = source.Archivable
    source.Archivable = true
    for _, d in ipairs(source:GetDescendants()) do
        if d:IsA("BasePart") or d:IsA("Decal") then d:SetAttribute("LarpHidden", d.LocalTransparencyModifier) end
    end
    local copy = source:Clone()
    source.Archivable = archivable
    if not copy then return end
    for _, d in ipairs(copy:GetDescendants()) do
        if d:IsA("LuaSourceContainer") or d:IsA("Sound") then
            d:Destroy()
        elseif d:IsA("BasePart") or d:IsA("Decal") then
            d.Transparency = math.max(d.Transparency, d:GetAttribute("LarpHidden") or 0)
            if d:IsA("BasePart") then d.Anchored = true end
        end
    end
    return copy
end
local function snapshot()
    local copy = makeCopy()
    if not copy then return end
    if model then model:Destroy() end
    model = copy
    model.Parent = world
end

local nextShot = 0
connect(RunService.RenderStepped, function()
    local visible = S.preview == true or (S.menupreview == true and GuiService.MenuIsOpen)
    panel.Visible = visible
    if not visible then return end
    local t = os.clock()
    if t >= nextShot then
        nextShot = t + 0.5
        snapshot()
    end
    if model then
        local cf, size = model:GetBoundingBox()
        local source = (S.tung and tung) or LocalPlayer.Character
        local root = source and source:FindFirstChild("HumanoidRootPart")
        local look = root and root.CFrame.LookVector or Vector3.new(0, 0, -1)
        local angle = S.previewspin and t * S.pspin or 0
        local dir = CFrame.Angles(0, angle, 0):VectorToWorldSpace(Vector3.new(look.X, 0, look.Z).Unit)
        local distance = math.max(size.Y, size.X) * 1.6 / S.pzoom
        camera.CFrame = CFrame.lookAt(cf.Position + dir * distance, cf.Position)
    end
end)

-- Roblox's avatar pictures are flat images, so a 3D copy is drawn over the ones that show you
local overlays = {}
local function isMine(image)
    local text2 = image:lower() .. "&"
    local id = tostring(LocalPlayer.UserId)
    if not (text2:find("thumb", 1, true) or text2:find("avatar", 1, true)) then return false end
    return text2:find("[?&]id=" .. id .. "&") ~= nil or text2:find("userid=" .. id .. "&") ~= nil
end
local function removeOverlay(label)
    local o = overlays[label]
    if not o then return end
    overlays[label] = nil
    drop(o.view)
    if label.Parent then label.ImageTransparency = o.alpha end
end
local function removeOverlays()
    for label in pairs(overlays) do removeOverlay(label) end
end
local function addOverlay(label)
    local v = owned("ViewportFrame", {Size = UDim2.fromScale(1, 1), ZIndex = label.ZIndex + 1,
        BackgroundColor3 = RGB(57, 59, 66), BorderSizePixel = 0, Ambient = RGB(180, 180, 180)}, label)
    local corner = label:FindFirstChildOfClass("UICorner")
    if corner then corner:Clone().Parent = v end
    local cam = new("Camera", {FieldOfView = 30}, v)
    v.CurrentCamera = cam
    overlays[label] = {view = v, world = new("WorldModel", {}, v), camera = cam, alpha = label.ImageTransparency}
end
local function refreshOverlay(label, o)
    local copy = makeCopy()
    if not copy then return end
    o.world:ClearAllChildren()
    copy.Parent = o.world
    local head = copy:FindFirstChild("Head")
    local root = copy:FindFirstChild("HumanoidRootPart")
    if not (head and root) then return removeOverlay(label) end
    local close = label.Image:find("HeadShot") ~= nil
    local focus, distance = head.Position, 6
    if not close then
        -- back the camera off until the whole avatar, hats included, fits the frame
        local box, size = copy:GetBoundingBox()
        local shape = o.view.AbsoluteSize
        local aspect = shape.X / math.max(shape.Y, 1)
        local half = math.tan(math.rad(o.camera.FieldOfView / 2))
        local tall = math.max(size.Y, math.max(size.X, size.Z) / math.max(aspect, 0.1))
        focus, distance = box.Position, tall / 2 / half * 1.15 + size.Z / 2
    end
    o.camera.CFrame = CFrame.lookAt(focus + root.CFrame.LookVector * distance, focus)
    label.ImageTransparency = 1
end

toggle("Replace Menu Avatar", "thumbs", function(on) if not on then removeOverlays() end end)
-- some of Roblox's own objects refuse to be read, so each one is checked on its own
local function scan()
    local mine, all, blocked = {}, {}, 0
    local good, list = pcall(function() return game:GetService("CoreGui"):GetDescendants() end)
    if not good then return mine, all, -1 end
    for _, d in ipairs(list) do
        local read = pcall(function()
            if d:IsDescendantOf(gui) then return end
            if d:IsA("ImageLabel") or d:IsA("ImageButton") then
                local image = d.Image
                if isMine(image) then table.insert(mine, d) end
                if image:lower():find("thumb", 1, true) then table.insert(all, image .. "  " .. d:GetFullName()) end
            elseif d:IsA("ViewportFrame") then
                table.insert(all, "ViewportFrame  " .. d:GetFullName())
            end
        end)
        if not read then blocked = blocked + 1 end
    end
    return mine, all, blocked
end
local function status()
    local mine, all, blocked = scan()
    if blocked < 0 then return "Your executor can't read Roblox menus", all end
    return "Yours: " .. #mine .. "  Seen: " .. #all .. "  Blocked: " .. blocked, all
end
button("Check Menu Avatar", function()
    local message, all = status()
    if setclipboard then setclipboard(message .. "\n" .. table.concat(all, "\n")) end
    notify(message)
end)

button("Copy Examine Screen Info", function()
    local good, lines = pcall(function()
        for _, d in ipairs(game:GetService("CoreGui"):GetDescendants()) do
            local read, title = pcall(function() return d:IsA("TextLabel") and d.Text:find("'s Avatar") end)
            if read and title then
                local top = d
                for _ = 1, 4 do top = top.Parent or top end
                local out = {top:GetFullName()}
                for _, c in ipairs(top:GetDescendants()) do
                    pcall(function()
                        local extra = (c:IsA("TextLabel") and c.Text) or (c:IsA("ImageLabel") and c.Image) or ""
                        table.insert(out, c.ClassName .. " " .. c:GetFullName():sub(#top:GetFullName() + 2) .. " " .. extra)
                    end)
                end
                return out
            end
        end
    end)
    if not (good and lines) then return notify("Open Examine Avatar first") end
    if not setclipboard then return notify("No clipboard access") end
    setclipboard(table.concat(lines, "\n"):sub(1, 30000))
    notify("Copied " .. #lines .. " lines")
end)

local nextScan = 0
connect(RunService.RenderStepped, function()
    local t = os.clock()
    if not S.thumbs or t < nextScan then return end
    nextScan = t + 0.7
    for _, d in ipairs((scan())) do
        if not overlays[d] then guard("menu avatar", addOverlay, d) end
    end
    for label, o in pairs(overlays) do
        if not label.Parent or not o.view.Parent or not isMine(label.Image) then
            removeOverlay(label)
        else
            guard("menu avatar", refreshOverlay, label, o)
        end
    end
end)
gui.Destroying:Connect(removeOverlays)
end
setupPreview()

local function unload()
    guard("visuals cleanup", visualsCleanup)
    guard("larp cleanup", larpCleanup)
    guard("extra cleanup", extraCleanup)
    for _, c in ipairs(conns) do c:Disconnect() end
    for prop, v in pairs(held) do Lighting[prop] = v end
    if fovSaved then workspace.CurrentCamera.FieldOfView = fovSaved end
    restoreHidden() restorePaint()
    for i in pairs(made) do i:Destroy() end
    gui:Destroy()
    env.LarpMobileUnload = nil
end
env.LarpMobileUnload = unload
header("Settings")
local accents = {White = RGB(240, 240, 245), Silver = RGB(150, 150, 160), Red = RGB(235, 40, 55),
    Crimson = RGB(170, 20, 40)}
cycle("Accent", "accent", {"White", "Silver", "Red", "Crimson"}, function(v) accent = accents[v] repaint() end)
cycle("Menu Size", "size", {"100%", "85%", "115%"}, function(v)
    userScale = tonumber((v:gsub("%%", ""))) / 100
    fit()
end)
button("Unload", unload)
local sharedSlider
local function setupMobile()
local HttpService = game:GetService("HttpService")
local saved = {}
local function hold(obj, prop, value)
    if not obj then return end
    local o = saved[obj] or {}
    saved[obj] = o
    if value == nil then
        if o[prop] ~= nil then obj[prop] = o[prop] o[prop] = nil end
    else
        if o[prop] == nil then o[prop] = obj[prop] end
        obj[prop] = value
    end
end
local function slider(name, key, low, high, default, step)
    S[key], initial[key] = default, default
    appliers[key] = function() end
    local b, label = button(name)
    local scroller = b.Parent
    label.Size = UDim2.new(1, -16, 0, 22)
    local bar = frame(b, UDim2.new(1, -20, 0, 4), UDim2.new(0, 10, 1, -11), THEME.off)
    local fill = frame(bar, UDim2.fromScale(0, 1), UDim2.new(), accent)
    local knob = frame(bar, UDim2.fromOffset(12, 12), UDim2.new(0, -6, 0.5, -6), THEME.text)
    round(knob, 6)
    paint(function()
        local r = math.clamp((S[key] - low) / (high - low), 0, 1)
        fill.Size, fill.BackgroundColor3 = UDim2.fromScale(r, 1), accent
        knob.Position = UDim2.new(r, -6, 0.5, -6)
        label.Text = name .. ":  " .. string.format(step < 1 and "%.2f" or "%.0f", S[key])
    end)
    local drag
    local function move(input)
        local r = math.clamp((input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        S[key] = math.clamp(math.floor((low + r * (high - low)) / step + 0.5) * step, low, high)
        repaint()
    end
    connect(b.InputBegan, function(input)
        if isPress(input) then drag, scroller.ScrollingEnabled = input, false move(input) end
    end)
    connect(UIS.InputChanged, function(input)
        if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseMovement) then move(input) end
    end)
    connect(UIS.InputEnded, function(input)
        if drag and (input == drag or input.UserInputType == Enum.UserInputType.MouseButton1) then
            drag, scroller.ScrollingEnabled = nil, true
        end
    end)
end

sharedSlider = slider
header("Sliders")
slider("Sun Latitude", "latitude", -90, 90, 0, 1)
slider("Brightness", "brightness", 0, 6, 2, 0.1)
slider("Shadow Softness", "soft", 0, 1, 0.2, 0.05)
slider("Moon Size", "moon", 0, 60, 11, 1)
slider("Sun Size", "sunsize", 0, 60, 21, 1)
slider("Star Count", "starcount", 0, 5000, 3000, 100)
slider("God Ray Strength", "godray", 0, 1, 0.2, 0.05)
slider("Wind East", "windx", -50, 50, 0, 1)
slider("Wind North", "windz", -50, 50, 0, 1)
slider("Cloud Density", "density", 0, 1, 0.4, 0.05)
slider("World Tint Hue", "tint", 0, 360, 0, 5)
slider("Orbit Speed", "ospeed", 0, 6, 1.5, 0.1)
slider("Orbit Start Angle", "ostart", 0, 360, 0, 15)
slider("Float Height", "fheight", 0, 4, 0.6, 0.1)
slider("Float Speed", "fspeed", 0, 8, 2, 0.5)
slider("Item Spin Speed", "rspeed", 0, 8, 0, 0.5)
slider("Preview Zoom", "pzoom", 0.5, 2, 1, 0.1)
slider("Preview Spin Speed", "pspin", 0.2, 4, 1, 0.2)
toggle("Pause Orbit", "opause")
cycle("Movement Path", "path", {"Circle", "Figure8"})
toggle("Sunset Transition", "sunset")

header("Find")
local query = new("TextBox", {Text = "", PlaceholderText = "Search features", LayoutOrder = 0,
    BackgroundColor3 = THEME.card, TextColor3 = THEME.text, TextSize = 12, ClearTextOnFocus = false}, pages.Find.page)
round(query, 10)
connect(query:GetPropertyChangedSignal("Text"), function()
    local q = query.Text:lower()
    for _, c in ipairs(cards) do
        c[1].Visible = q == "" or c[2]:find(q, 1, true) ~= nil or c[1].Parent == pages.Find.page
    end
end)
local HEAVY = {"fireworks", "shoot", "grain", "disco", "motion", "dof", "storm", "crypto", "pets", "boxes",
    "fpsgraph", "pinggraph", "menusnow", "uiblur"}
button("Low Performance Mode", function()
    for _, k in ipairs(HEAVY) do
        if S[k] and appliers[k] then S[k] = false appliers[k]() end
    end
    for i = 1, 10 do
        local k = "emit" .. i
        if S[k] then S[k] = false end
    end
    repaint()
    notify("Heavy effects are off")
end)
button("Count Active Features", function()
    local n = 0
    for k in pairs(appliers) do
        if initial[k] == false and S[k] == true then n = n + 1 end
    end
    notify(n .. " toggles are on")
end)
button("Compatibility Check", function()
    local missing = {}
    for name, f in pairs({writefile = writefile, readfile = readfile, setclipboard = setclipboard,
        getcustomasset = getcustomasset or getsynasset}) do
        if type(f) ~= "function" then table.insert(missing, name) end
    end
    notify(#missing == 0 and "Executor functions found" or ("Missing: " .. table.concat(missing, ", ")))
end)
button("Panic Unload", unload)

header("Config")
local AUTO = "larp_auto.json"
local function encode() return HttpService:JSONEncode(S) end
local function apply(json)
    local good, data = pcall(function() return HttpService:JSONDecode(json) end)
    if not good or type(data) ~= "table" then return false end
    for k, v in pairs(data) do
        if appliers[k] and (S[k] == nil or type(v) == type(S[k])) then
            S[k] = v
            guard("config " .. k, appliers[k])
        end
    end
    repaint()
    return true
end
toggle("Auto Save", "autosave", function(on)
    if not on and writefile and isfile and isfile(AUTO) then writefile(AUTO, "{}") end
end)
button("Export To Clipboard", function()
    if not setclipboard then return notify("No clipboard access") end
    setclipboard(encode())
    notify("Config copied")
end)
local import = new("TextBox", {Text = "", PlaceholderText = "Paste config to import", LayoutOrder = 999,
    BackgroundColor3 = THEME.card, TextColor3 = THEME.text, TextSize = 11, ClearTextOnFocus = false}, pages.Config.page)
connect(import.FocusLost, function()
    if import.Text == "" then return end
    notify(apply(import.Text) and "Config imported" or "That isn't a valid config")
    import.Text = ""
end)

local mine = owned("ColorCorrectionEffect", {Enabled = false}, Lighting)
local nextTick, last = 0, ""
connect(RunService.RenderStepped, function()
    local t = os.clock()
    local terrain = workspace.Terrain
    local function changed(key) if S[key] ~= initial[key] then return S[key] end end
    local sky2 = Lighting:FindFirstChildOfClass("Sky")
    hold(Lighting, "GeographicLatitude", changed("latitude"))
    hold(Lighting, "Brightness", not S.bright and changed("brightness") or nil)
    hold(Lighting, "ShadowSoftness", changed("soft"))
    hold(sky2, "MoonAngularSize", changed("moon"))
    hold(sky2, "SunAngularSize", changed("sunsize"))
    hold(sky2, "StarCount", changed("starcount"))
    hold(rays, "Intensity", changed("godray"))
    local wind = (changed("windx") or changed("windz")) and Vector3.new(S.windx, 0, S.windz) or nil
    hold(workspace, "GlobalWind", wind)
    hold(terrain:FindFirstChildOfClass("Clouds"), "Density", changed("density"))
    if S.sunset then hold(Lighting, "ClockTime", 16 + (t * 0.1) % 3) elseif saved[Lighting] then
        hold(Lighting, "ClockTime", nil)
    end
    mine.Enabled = S.tint > 0
    if S.tint > 0 then mine.TintColor = Color3.fromHSV(S.tint / 360, 0.3, 1) end
    if t >= nextTick then
        nextTick = t + 5
        if S.autosave and writefile then
            local now = encode()
            if now ~= last then last = now writefile(AUTO, now) end
        end
    end
end)
gui.Destroying:Connect(function()
    for obj, o in pairs(saved) do
        for prop, v in pairs(o) do guard("restore", function() obj[prop] = v end) end
    end
end)
return function()
    if isfile and readfile and isfile(AUTO) then guard("auto load", function() apply(readfile(AUTO)) end) end
end
end
local autoLoad = setupMobile()
local function setupCosmetics()
local function names(list)
    local out = {"Off"}
    for _, e in ipairs(list) do table.insert(out, e[1]) end
    return out
end
local function find(list, name)
    for _, e in ipairs(list) do if e[1] == name then return e end end
end
-- name, first colour, second colour, rate, speed, size
local AURAS = {{"Celestial", RGB(150, 190, 255), RGB(255, 255, 255), 30, 2, 0.3}, {"Divine", RGB(255, 235, 150), RGB(255, 255, 255), 40, 3, 0.35},
    {"Void", RGB(40, 0, 60), RGB(0, 0, 0), 45, 1, 0.9}, {"Royal", RGB(160, 60, 255), RGB(255, 200, 40), 30, 2, 0.35},
    {"Arcane", RGB(80, 80, 255), RGB(220, 80, 255), 35, 3, 0.3}, {"Ethereal", RGB(180, 255, 230), RGB(255, 255, 255), 20, 1, 0.6},
    {"Radiant", RGB(255, 255, 210), RGB(255, 170, 40), 60, 5, 0.2}, {"Shadow", RGB(30, 30, 35), RGB(0, 0, 0), 40, 1, 1.1},
    {"Crystal", RGB(190, 240, 255), RGB(100, 180, 255), 25, 2, 0.2}, {"Prismatic", RGB(255, 80, 120), RGB(80, 220, 255), 45, 3, 0.25},
    {"Solar", RGB(255, 150, 20), RGB(255, 60, 0), 55, 4, 0.45}, {"Lunar", RGB(200, 210, 255), RGB(90, 100, 160), 20, 1, 0.35},
    {"Frost", RGB(210, 245, 255), RGB(120, 200, 255), 40, 1, 0.25}, {"Ember", RGB(255, 120, 30), RGB(120, 20, 0), 35, 4, 0.2},
    {"Spectral", RGB(120, 255, 170), RGB(30, 90, 70), 25, 2, 0.5}}
local TRAILS = {{"Starlight", RGB(255, 255, 255), RGB(140, 170, 255)}, {"Prism", RGB(255, 60, 90), RGB(60, 200, 255)},
    {"Crystal", RGB(200, 250, 255), RGB(90, 160, 255)}, {"Comet", RGB(255, 240, 190), RGB(255, 80, 0)},
    {"Stardust", RGB(255, 210, 255), RGB(120, 80, 200)}, {"Rune", RGB(80, 255, 220), RGB(20, 60, 120)},
    {"Feather", RGB(255, 255, 255), RGB(200, 200, 210)}, {"Petal", RGB(255, 170, 200), RGB(255, 100, 150)},
    {"Glitch", RGB(0, 255, 120), RGB(255, 0, 200)}, {"Aurora", RGB(60, 255, 170), RGB(130, 80, 255)},
    {"Celestial", RGB(170, 200, 255), RGB(255, 230, 150)}, {"Shadow", RGB(40, 30, 50), RGB(0, 0, 0)},
    {"Golden", RGB(255, 215, 80), RGB(170, 110, 0)}, {"Diamond", RGB(235, 255, 255), RGB(120, 220, 255)},
    {"Ethereal", RGB(190, 255, 235), RGB(255, 255, 255)}}
local ORBITS = {{"Crowns", "\226\153\155"}, {"Crystals", "\226\151\134"}, {"Stars", "\226\152\133"}, {"Moons", "\226\152\190"},
    {"Swords", "\226\154\148"}, {"Diamonds", "\226\151\135"}, {"Runes", "\225\154\177"}, {"Butterflies", "\202\154\201\158"},
    {"Feathers", "\226\157\166"}, {"Hearts", "\226\153\165"}, {"Gemstones", "\226\157\150"}, {"Planets", "\226\151\143"},
    {"Rings", "\226\151\139"}, {"Lanterns", "\226\150\174"}, {"Fragments", "\226\150\178"}}
local M = Enum.Material
-- name, material, colour (nil means animated), reflectance, transparency
local MATS = {{"Iridescent", M.SmoothPlastic, nil, 0.3, 0}, {"Holographic", M.ForceField, nil, 0, 0},
    {"Opalescent", M.Glass, nil, 0.2, 0.2}, {"Pearl", M.SmoothPlastic, RGB(245, 240, 230), 0.3, 0},
    {"Obsidian", M.Glass, RGB(15, 10, 22), 0.25, 0}, {"Marble", M.Marble, RGB(225, 225, 230), 0, 0},
    {"Galaxy", M.Neon, RGB(50, 20, 100), 0, 0}, {"Diamond", M.Glass, RGB(200, 245, 255), 0.6, 0.2},
    {"Crystal", M.Glass, RGB(120, 190, 255), 0.3, 0.35}, {"LiquidMetal", M.Metal, RGB(180, 185, 195), 0.7, 0},
    {"FrostedGlass", M.Ice, RGB(215, 235, 255), 0.1, 0.3}, {"NeonGradient", M.Neon, nil, 0, 0},
    {"Spectrum", M.SmoothPlastic, nil, 0, 0}, {"Prismatic", M.Glass, nil, 0.4, 0.1}, {"Celestial", M.Neon, RGB(170, 200, 255), 0, 0.15}}
-- name, body part, shape, size, offsets from that part
local V, C = Vector3.new, CFrame.new
local ORNAMENTS = {
    {"Decorative Horns", "Head", "cone", V(0.2, 0.9, 0), {C(-0.5, 0.8, 0), C(0.5, 0.8, 0)}},
    {"Earrings", "Head", "ball", V(0.14, 0, 0), {C(-0.65, -0.35, 0), C(0.65, -0.35, 0)}},
    {"Face Jewelry", "Head", "ball", V(0.09, 0, 0), {C(0, 0.35, -0.62)}},
    {"Floating Mask", "Head", "box", V(1.1, 0.5, 0.06), {C(0, 0.1, -0.9)}},
    {"Necklace", "UpperTorso", "ring", V(0.62, 0.55, 0.08), {C(0, 0.75, 0), C(0, 0.6, 0)}},
    {"Pendant", "UpperTorso", "ball", V(0.18, 0, 0), {C(0, 0.25, -0.6)}},
    {"Shoulder Ornaments", "UpperTorso", "ball", V(0.3, 0, 0), {C(-1.2, 0.8, 0), C(1.2, 0.8, 0)}},
    {"Shoulder Mantle", "UpperTorso", "box", V(2.6, 0.25, 1.25), {C(0, 0.85, 0)}},
    {"Royal Sash", "UpperTorso", "box", V(0.35, 2.3, 1.1), {C(0, -0.1, 0) * CFrame.Angles(0, 0, 0.75)}},
    {"Decorative Belt", "LowerTorso", "box", V(2.15, 0.25, 1.15), {C(0, 0, 0)}},
    {"Waist Chains", "LowerTorso", "ring", V(1.35, 1.27, 0.08), {C(0, -0.15, 0), C(0, -0.35, 0)}},
    {"Waist Drapes", "LowerTorso", "box", V(0.8, 1.4, 0.06), {C(0, -0.8, -0.58), C(0, -0.8, 0.58)}},
    {"Back Ornament", "UpperTorso", "ring", V(1.1, 0.95, 0.1), {C(0, 0.3, 0.75) * CFrame.Angles(math.rad(90), 0, 0)}},
    {"Arm Cuffs", "LeftUpperArm", "ring", V(0.75, 0.62, 0.3), {C(0, 0, 0)}, "RightUpperArm"},
    {"Bracelets", "LeftHand", "ring", V(0.7, 0.6, 0.1), {C(0, 0.3, 0), C(0, 0.5, 0)}, "RightHand"},
    {"Ankle Ornaments", "LeftFoot", "ring", V(0.72, 0.62, 0.15), {C(0, 0.3, 0)}, "RightFoot"}}

header("Cosmetics")
cycle("Aura Collection", "aurapick", names(AURAS))
cycle("Trail Collection", "trailpick", names(TRAILS))
cycle("Orbit Objects", "orbitpick", names(ORBITS))
cycle("Body Finish", "matpick", names(MATS))
sharedSlider("Colour Hue (0 = preset)", "chue", 0, 360, 0, 5)
sharedSlider("Effect Intensity", "cpower", 0.2, 3, 1, 0.2)
sharedSlider("Effect Radius", "cradius", 1.5, 8, 3.5, 0.5)
sharedSlider("Cosmetic Speed", "cspeed", 0, 4, 1, 0.2)
sharedSlider("Orbit Count", "ccount", 1, 10, 4, 1)
header("Wearables")
for i, o in ipairs(ORNAMENTS) do toggle(o[1], "orn" .. i) end
toggle("Animated Cape", "cape")
toggle("Ribbons", "ribbons")
header("Premium FX")
toggle("Entrance Burst", "entrance")
toggle("Landing Burst", "landing")
toggle("Golden Shimmer", "shimmer")
toggle("Ethereal Mist", "mist")
toggle("Ambient Sparkle", "sparkle")
toggle("Rune Circle", "runes")
toggle("Name Sigil", "sigil")

local parts = {}
local function keep(key, on, make, host)
    local i = parts[key]
    if i and (not on or (host and i.Parent ~= host)) then drop(i) parts[key], i = nil, nil end
    if on and not i then i = make() parts[key] = i end
    return i
end
local function tint(default)
    if S.chue > 0 then return Color3.fromHSV(S.chue / 360, 0.75, 1) end
    return default
end
local function emitter(host, props)
    props.LightEmission, props.SpreadAngle = 0.8, Vector2.new(180, 180)
    return owned("ParticleEmitter", props, host)
end
local function burst(root, color)
    local e = emitter(root, {Enabled = false, Color = ColorSequence.new(color), Speed = NumberRange.new(12),
        Lifetime = NumberRange.new(0.7), Size = NumberSequence.new(0.5, 0)})
    e:Emit(60)
    task.delay(1, function() drop(e) end)
end
local function billboard(root, size)
    local b = owned("BillboardGui", {Size = UDim2.fromScale(size, size), Adornee = root}, gui)
    new("TextLabel", {Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, TextScaled = true,
        Font = Enum.Font.GothamBold, TextStrokeTransparency = 0.4}, b)
    return b
end
local KINDS = {cone = "ConeHandleAdornment", ball = "SphereHandleAdornment", box = "BoxHandleAdornment",
    ring = "CylinderHandleAdornment"}
local function adornment(kind, size)
    local a = owned(KINDS[kind], {}, gui)
    if kind == "cone" then a.Radius, a.Height = size.X, size.Y
    elseif kind == "ball" then a.Radius = size.X
    elseif kind == "box" then a.Size = size
    else a.Radius, a.InnerRadius, a.Height = size.X, size.Y, size.Z end
    return a
end
local originals, grounded, seenChar, hadEntrance = {}, true, nil, false

connect(RunService.RenderStepped, function()
    local t = os.clock()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not (root and hum) then return end

    local a = find(AURAS, S.aurapick)
    local aura = keep("aura", a ~= nil, function() return emitter(root, {Lifetime = NumberRange.new(1.2)}) end, root)
    if aura then
        aura.Color = ColorSequence.new(tint(a[2]), a[3])
        aura.Rate, aura.Speed = a[4] * S.cpower, NumberRange.new(a[5] * S.cspeed)
        aura.Size = NumberSequence.new(a[6] * S.cradius / 3.5, 0)
    end
    local tr = find(TRAILS, S.trailpick)
    local top = keep("top", tr ~= nil, function() return owned("Attachment", {Position = V(0, 1, 0)}, root) end, root)
    local bottom = keep("bottom", tr ~= nil, function() return owned("Attachment", {Position = V(0, -1.4, 0)}, root) end, root)
    local trail = keep("trail", tr ~= nil, function()
        return owned("Trail", {Attachment0 = top, Attachment1 = bottom, LightEmission = 0.8,
            Transparency = NumberSequence.new(0.1, 1)}, root)
    end, root)
    if trail then trail.Color, trail.Lifetime = ColorSequence.new(tint(tr[2]), tr[3]), 0.5 * S.cpower end

    local orbit = find(ORBITS, S.orbitpick)
    for i = 1, 10 do
        local b = keep("orbit" .. i, orbit ~= nil and i <= S.ccount, function() return billboard(root, 1) end)
        if b then
            local turn = t * S.cspeed + i / S.ccount * math.pi * 2
            b.Adornee = root
            b.StudsOffsetWorldSpace = V(math.cos(turn) * S.cradius, math.sin(turn * 2) * 0.5, math.sin(turn) * S.cradius)
            local label = b:FindFirstChildOfClass("TextLabel")
            label.Text, label.TextColor3 = orbit[2], tint(accent)
        end
    end

    local m = find(MATS, S.matpick)
    if m then
        for i, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") and p ~= root then
                originals[p] = originals[p] or {p.Material, p.Color, p.Reflectance, p.Transparency}
                p.Material, p.Reflectance = m[2], m[4]
                p.Color = m[3] or Color3.fromHSV((t * 0.2 * S.cspeed + i * 0.03) % 1, 0.55, 1)
                p.Transparency = math.max(originals[p][4], m[5])
            end
        end
    else
        for p, o in pairs(originals) do
            p.Material, p.Color, p.Reflectance, p.Transparency = o[1], o[2], o[3], o[4]
            originals[p] = nil
        end
    end

    for i, o in ipairs(ORNAMENTS) do
        for side, hostName in ipairs({o[2], o[6]}) do
            local host = char:FindFirstChild(hostName) or (hostName:find("Torso") and char:FindFirstChild("Torso"))
            for j, offset in ipairs(o[5]) do
                local d = keep("orn" .. i .. "_" .. side .. "_" .. j, S["orn" .. i] == true and host ~= nil,
                    function() return adornment(o[3], o[4]) end)
                if d then
                    d.Adornee, d.Color3 = host, tint(RGB(255, 205, 70))
                    local lay = (o[3] == "ring" and o[1] ~= "Back Ornament") or o[3] == "cone"
                    d.CFrame = offset * (lay and CFrame.Angles(math.rad(90), 0, 0) or C())
                end
            end
        end
    end

    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local moving = hum.MoveDirection.Magnitude > 0
    local hinge = C(0, 0.8, 0.6)
    for i = 1, 6 do
        local d = keep("cape" .. i, S.cape == true and torso ~= nil, function()
            return adornment("box", V(1.8, 0.55, 0.06))
        end)
        local lift = (moving and 0.5 or 0.12) + math.sin(t * 4 * S.cspeed - i * 0.6) * 0.07
        hinge = hinge * CFrame.Angles(-lift / (i == 1 and 1 or 6), 0, 0)
        if d then d.Adornee, d.CFrame, d.Color3 = torso, hinge * C(0, -0.25, 0), tint(RGB(120, 15, 30)) end
        hinge = hinge * C(0, -0.5, 0)
    end
    for i = 1, 8 do
        local d = keep("ribbon" .. i, S.ribbons == true, function() return adornment("box", V(0.5, 0.12, 0.04)) end)
        if d then
            local turn = t * S.cspeed * 2 + i * 0.35
            d.Adornee, d.Color3 = root, tint(RGB(255, 90, 150))
            d.CFrame = C(math.cos(turn) * 2, -1.5 + i * 0.4, math.sin(turn) * 2) * CFrame.Angles(0, -turn, 0.3)
        end
    end

    if S.entrance and (seenChar ~= char or not hadEntrance) then burst(root, tint(RGB(255, 235, 150))) end
    seenChar, hadEntrance = char, S.entrance == true
    local onGround = hum.FloorMaterial ~= Enum.Material.Air
    if S.landing and onGround and not grounded then burst(root, tint(RGB(150, 190, 255))) end
    grounded = onGround

    local shimmer = keep("shimmer", S.shimmer == true, function()
        return owned("Highlight", {OutlineTransparency = 1, DepthMode = Enum.HighlightDepthMode.Occluded}, char)
    end, char)
    if shimmer then
        shimmer.FillColor, shimmer.FillTransparency = tint(RGB(255, 200, 50)), 0.75 + math.sin(t * 3 * S.cspeed) * 0.2
    end
    local mist = keep("mist", S.mist == true, function()
        return emitter(root, {Rate = 8, Speed = NumberRange.new(1), Lifetime = NumberRange.new(3),
            Size = NumberSequence.new(1.5, 4), Transparency = NumberSequence.new(0.8, 1)})
    end, root)
    if mist then mist.Color = ColorSequence.new(tint(RGB(210, 240, 255))) end
    local sparkle = keep("sparkle", S.sparkle == true, function() return owned("Sparkles", {}, root) end, root)
    if sparkle then sparkle.SparkleColor = tint(RGB(255, 255, 255)) end
    for i = 1, 2 do
        local d = keep("rune" .. i, S.runes == true, function()
            return adornment("ring", V(2 + i * 0.7, 1.9 + i * 0.7, 0.05))
        end)
        if d then
            d.Adornee, d.Color3 = root, tint(RGB(90, 220, 255))
            d.CFrame = C(0, -2.8, 0) * CFrame.Angles(math.rad(90), 0, t * S.cspeed)
            d.Transparency = 0.3 + math.sin(t * 3 + i) * 0.2
        end
    end
    local sigil = keep("sigil", S.sigil == true, function() return billboard(root, 2) end)
    if sigil then
        sigil.Adornee, sigil.StudsOffsetWorldSpace = root, V(0, 4.5 + math.sin(t * 2) * 0.2, 0)
        local label = sigil:FindFirstChildOfClass("TextLabel")
        label.Text, label.TextColor3 = "\226\157\150", tint(accent)
    end
end)
gui.Destroying:Connect(function()
    for p, o in pairs(originals) do p.Material, p.Color, p.Reflectance, p.Transparency = o[1], o[2], o[3], o[4] end
end)
end
setupCosmetics()

autoLoad()
select("World")
setOpen(true)
