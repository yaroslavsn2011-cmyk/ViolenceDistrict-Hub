if typeof(loadstring) ~= "function" then
warn("[VD Hub] loadstring отсутствует. Запускай скрипт из окна EXECUTOR, а не из консоли Studio/чата!")
return
end

if not getgenv then
warn("[VD Hub] getgenv отсутствует — среда не похожа на executor.")
return
end

if getgenv().VDHubLoaded then
warn("[VD Hub] Уже загружен. Правый Shift — меню.")
return
end
getgenv().VDHubLoaded = true

-- [1] SERVICES
local game = game
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInput = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
local cam = Workspace.CurrentCamera
if cam then Camera = cam end
end)

-- [2] CONFIG
local Config = {
-- Auto Parry --------------------------------------------------
AutoParryEnabled = false,
ParryMode = "Distance", -- "Distance" | "Animation" | "Hybrid"
ParryDistance = 14,
ParryDelay = 0.05,
HoldStance = 0.30,
SwingDetectRange = 22,

Копировать
-- Killer ESP ---------------------------------------------------
KillerBox          = true,
KillerChams        = true,
KillerTracer       = false,
KillerName         = true,
KillerDistance     = true,
KillerColor        = Color3.fromRGB(255, 60, 60),
NotifyOnKillerNear = true,
KillerNearDistance = 25,

-- Survivor ESP -------------------------------------------------
SurvivorESP        = true,
SurvivorBoxes      = true,
SurvivorNames      = true,
SurvivorDist       = true,
SurvivorTracer     = false,
SurvivorColor      = Color3.fromRGB(60, 200, 255),

-- Objective ESP ------------------------------------------------
GenESP             = true,
GenPercent         = true,
ExitGateESP        = true,
ChestESP           = false,
ObjectiveColor     = Color3.fromRGB(120, 255, 120),
ObjectiveDist      = 400,

-- Visuals ------------------------------------------------------
FullBright         = true,
NoFog              = true,
GlobalShadowsOff   = true,
UseCustomFOV       = false,
FieldOfView        = 85,
RemoveTextures     = false,

-- Player -------------------------------------------------------
WalkSpeed          = 16,
UseWalkSpeed       = false,
JumpPower          = 50,
UseJumpPower       = false,
}

local ConfigFileName = "VD_Hub_Config.json"

-- [3] UTILITIES
local function SafeSet(core, method, data)
pcall(function()
StarterGui:SetCore(method, data)
end)
end

local function Notify(title, text, duration)
SafeSet(StarterGui, "SendNotification", {
Title = title, Text = text, Duration = duration or 4,
})
end

local function GetCharacter(plr)
plr = plr or LocalPlayer
local char = plr.Character
if char and char.Parent
and char:FindFirstChildOfClass("Humanoid")
and char:FindFirstChild("HumanoidRootPart") then
return char
end
return nil
end

local function IsAlive(plr)
local h = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
return h ~= nil and h.Health > 0
end

-- Определение роли: Team -> Highlight -> атрибуты
local function GetRole(plr)
if plr.Team then
local t = string.lower(tostring(plr.Team.Name))
if t:find("kill") or t:find("murder") or t:find("slasher") then
return "Killer"
elseif t:find("surv") or t:find("escaped") or t:find("crew") then
return "Survivor"
end
end

Копировать
local char = plr.Character
if char then
    local hl = char:FindFirstChildOfClass("Highlight")
    if hl and hl.FillColor.R > 0.6 and hl.FillColor.G < 0.4 then
        return "Killer"
    end
    for _, attr in ipairs(char:GetAttributes()) do
        if tostring(attr):lower():find("kill") then
            return "Killer"
        end
    end
end

return "Unknown"
end

local function GuessKiller()
for _, plr in ipairs(Players:GetPlayers()) do
if plr ~= LocalPlayer and GetRole(plr) == "Killer" then
return plr
end
end
return nil
end

local function Create(class, props, parent)
local inst = Instance.new(class)
for k, v in pairs(props) do
inst[k] = v
end
if parent then inst.Parent = parent end
return inst
end

-- [4] DRAWING HELPERS
local Drawings = {}

local function NewDrawing(class, props)
local ok, obj = pcall(function()
local d = Drawing.new(class)
for k, v in pairs(props) do d[k] = v end
return d
end)
if ok then return obj end
return nil
end

local function ClearDrawTable(tbl)
if not tbl then return end
for _, d in pairs(tbl) do
pcall(function() d:Remove() end)
end
end

local function MakeESPEntry(key)
Drawings[key] = {
box = NewDrawing("Square", { Thickness = 1, Filled = false, Visible = false }),
outline = NewDrawing("Square", { Thickness = 3, Filled = false, Visible = false }),
tracer = NewDrawing("Line", { Thickness = 1, Visible = false }),
name = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
distance = NewDrawing("Text", { Size = 11, Center = true, Outline = true, Visible = false }),
}
end

local function Cham(model, color)
if not model or not model.Parent then return end
if model:FindFirstChild("__VD_Cham") then return end
Create("Highlight", {
Name = "__VD_Cham",
FillColor = color,
OutlineColor = color:Lerp(Color3.new(0, 0, 0), 0.3),
FillTransparency = 0.55,
OutlineTransparency = 0,
DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
Adornee = model,
}, model)
end

local function UnCham(model)
local hl = model and model:FindFirstChild("__VD_Cham")
if hl then pcall(function() hl:Destroy() end) end
end

-- [5] OBJECTIVES (Generators / Gates / Loot)
local function CollectObjectives()
local gens, gates, chests = {}, {}, {}
local camPos = Camera.CFrame.Position

Копировать
for _, obj in ipairs(Workspace:GetDescendants()) do
    if obj:IsA("BasePart") or obj:IsA("Model") then
        local anchor = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
        if anchor then
            local n = obj.Name:lower()
            if n:find("generator") or (n:find("gen") and not n:find("generic")) then
                table.insert(gens, obj)
            elseif n:find("gate") or n:find("exitdoor") then
                table.insert(gates, obj)
            elseif n:find("chest") or n:find("toolbox") then
                table.insert(chests, obj)
            end
        end
    end
end

-- Ограничиваем по дистанции
local near = function(list)
    local out = {}
    for _, o in ipairs(list) do
        local anchor = o:IsA("Model") and (o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart")) or o
        if anchor and (anchor.Position - camPos).Magnitude <= Config.ObjectiveDist then
            table.insert(out, o)
        end
    end
    return out
end

return near(gens), near(gates), near(chests)
end

local function GetGeneratorProgress(gen)
for _, name in ipairs({ "Progress", "Percent", "Completion", "FixedAmount" }) do
local v = gen:GetAttribute(name)
if type(v) == "number" then
return math.floor(v * (v <= 1 and 100 or 1))
end
end
return nil
end

-- [6] ESP RENDER LOOP
local function RenderESP()
-- Чистка исчезнувших записей
for key in pairs(Drawings) do
local entry = Drawings[key]
local target
if typeof(key) == "Instance" then
target = key
end
if target and (not target.Parent or not Players:FindFirstChild(target.Name)) then
ClearDrawTable(entry)
Drawings[key] = nil
end
end

Копировать
-- Скрываем Objective-записи вне зоны
for key, entry in pairs(Drawings) do
    if typeof(key) == "string" and key:sub(1, 6) == "__obj_" then
        local visibleThisFrame = false -- управляется ниже в drawObjective
    end
end

local myChar = GetCharacter(LocalPlayer)
local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

for _, plr in ipairs(Players:GetPlayers()) do
    if plr == LocalPlayer then continue end

    local char = GetCharacter(plr)
    if not char then continue end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or not hum then continue end

    if not Drawings[plr] then MakeESPEntry(plr) end
    local D = Drawings[plr]

    local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
    local role = GetRole(plr)
    local isKiller = (role == "Killer")
    local alive = IsAlive(plr)
    local distance = myHRP and (hrp.Position - myHRP.Position).Magnitude or 99999
    local visible = onScreen and alive

    local scale = 1 / (screenPos.Z * math.tan(math.rad(Camera.FieldOfView / 2)) * 2) * 100

    if isKiller then
        local col = Config.KillerColor
        D.box.Color, D.outline.Color = col, Color3.fromRGB(0, 0, 0)
        D.name.Color, D.distance.Color, D.tracer.Color = col, Color3.fromRGB(255, 150, 150), col

        if Config.KillerChams then
            pcall(Cham, char, col)
        else
            pcall(UnCham, char)
        end

        if visible and Config.KillerBox then
            local w, h = 5 * scale, 8 * scale
            D.outline.Size = Vector2.new(w + 4, h + 4)
            D.outline.Position = Vector2.new(screenPos.X - w / 2 - 2, screenPos.Y - h / 2 - 2)
            D.box.Size = Vector2.new(w, h)
            D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
            D.box.Visible, D.outline.Visible = true, true
        else
            D.box.Visible, D.outline.Visible = false, false
        end

        if visible and Config.KillerName then
            D.name.Text = "[KILLER] " .. plr.DisplayName
            D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 65)
            D.name.Visible = true
        else
            D.name.Visible = false
        end

        if visible and Config.KillerDistance then
            D.distance.Text = ("%dm"):format(distance)
            D.distance.Position = Vector2.new(screenPos.X, screenPos.Y + 42)
            D.distance.Visible = true
        else
            D.distance.Visible = false
        end

        if visible and Config.KillerTracer and myHRP then
            D.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
            D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 48)
            D.tracer.Visible = true
        else
            D.tracer.Visible = false
        end

        if Config.NotifyOnKillerNear and myHRP and distance <= Config.KillerNearDistance then
            local last = getgenv().__VD_lastWarn or 0
            if os.clock() - last > 5 then
                getgenv().__VD_lastWarn = os.clock()
                Notify("ViOLENCE DiSTRiCT", ("Killer near (%dm)!"):format(distance), 2)
            end
        end

    elseif Config.SurvivorESP then
        local col = Config.SurvivorColor
        D.box.Color, D.name.Color, D.distance.Color, D.tracer.Color = col, col, col, col
        pcall(UnCham, char)

        if visible and Config.SurvivorBoxes then
            local w, h = 4 * scale, 6.5 * scale
            D.box.Size = Vector2.new(w, h)
            D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
            D.box.Visible = true
        else
            D.box.Visible = false
        end

        if visible and Config.SurvivorNames then
            D.name.Text = plr.DisplayName
            D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 55)
            D.name.Visible = true
        else
            D.name.Visible = false
        end

        if visible and Config.SurvivorDist then
            D.distance.Text = ("%dm"):format(distance)
            D.distance.Position = Vector2.new(screenPos.X, screenPos.Y + 35)
            D.distance.Visible = true
        else
            D.distance.Visible = false
        end

        if visible and Config.SurvivorTracer and myHRP then
            D.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
            D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 40)
            D.tracer.Visible = true
        else
            D.tracer.Visible = false
        end
    end
end

-- ==== OBJECTIVES ====
local gens, gates, chests = CollectObjectives()

local function drawObjective(obj, label, color, showProgress)
    local anchor = obj:IsA("Model") and (obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")) or obj
    if not anchor then return end
    local key = "__obj_" .. obj:GetDebugId()
    if not Drawings[key] then MakeESPEntry(key) end
    local D = Drawings[key]
    local pos, vis = Camera:WorldToViewportPoint(anchor.Position)
    local dist = (anchor.Position - Camera.CFrame.Position).Magnitude

    if vis and dist <= Config.ObjectiveDist then
        local txt = label
        if showProgress then
            local pct = GetGeneratorProgress(obj)
            if pct then txt = txt .. " (" .. pct .. "%)" end
        end
        D.name.Color = color
        D.name.Text = txt
        D.name.Position = Vector2.new(pos.X, pos.Y - 26)
        D.distance.Color = color
        D.distance.Text = ("%dm"):format(dist)
        D.distance.Position = Vector2.new(pos.X, pos.Y - 11)
        D.name.Visible, D.distance.Visible = true, true
    else
        D.name.Visible, D.distance.Visible = false, false
    end
end

if Config.GenESP then
    for _, g in ipairs(gens) do
        drawObjective(g, "GENERATOR", Config.ObjectiveColor, Config.GenPercent)
    end
end
if Config.ExitGateESP then
    for _, gt in ipairs(gates) do
        drawObjective(gt, "EXIT GATE", Color3.fromRGB(255, 220, 80), false)
    end
end
if Config.ChestESP then
    for _, ch in ipairs(chests) do
        drawObjective(ch, "LOOT", Color3.fromRGB(200, 130, 255), false)
    end
end
end

-- [7] AUTO PARRY
local VirtualInputManager
pcall(function()
VirtualInputManager = game:GetService("VirtualInputManager")
end)
local VirtualUser
pcall(function()
VirtualUser = game:GetService("VirtualUser")
end)

local function PressKey(keycode)
local released = false
if VirtualInputManager then
VirtualInputManager:SendKeyEvent(true, keycode, false, game)
released = true
elseif VirtualUser then
VirtualUser:SetKeyDown(keycode.Value)
released = true
end
if released then
task.delay(Config.HoldStance, function()
if VirtualInputManager then
VirtualInputManager:SendKeyEvent(false, keycode, false, game)
elseif VirtualUser then
VirtualUser:SetKeyUp(keycode.Value)
end
end)
end
end

local function GetEquippedTool(char)
return char and char:FindFirstChildOfClass("Tool")
end

local function TryEquipDagger(char)
if GetEquippedTool(char) then return true end
local backpack = LocalPlayer:FindFirstChild("Backpack")
if not backpack then return false end
for _, item in ipairs(backpack:GetChildren()) do
if item:IsA("Tool") then
local n = item.Name:lower()
if n:find("parry") or n:find("dagger") or n:find("knife") then
local hum = char:FindFirstChildOfClass("Humanoid")
if hum then
hum:EquipTool(item)
return true
end
end
end
end
return false
end

local function IsSwinging(killerChar)
if not killerChar then return false end
local humanoid = killerChar:FindFirstChildOfClass("Humanoid")
if not humanoid then return false end
local animator = humanoid:FindFirstChildOfClass("Animator")
if not animator then return false end
for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
local n = track.Name:lower()
if n:find("swing") or n:find("attack") or n:find("slash")
or n:find("hit") or n:find("strike") then
return true
end
end
return false
end

local lastParryAttempt = 0

local function DoAutoParryStep()
if not Config.AutoParryEnabled then return end
if os.clock() - lastParryAttempt < 1.2 then return end

Копировать
local myChar = GetCharacter(LocalPlayer)
if not myChar or not IsAlive(LocalPlayer) then return end
local myHRP = myChar.HumanoidRootPart

local killer = GuessKiller()
if not killer then return end
local kChar = GetCharacter(killer)
if not kChar then return end
local kHRP = kChar:FindFirstChild("HumanoidRootPart")
if not kHRP then return end

local dist = (kHRP.Position - myHRP.Position).Magnitude
if dist > Config.SwingDetectRange then return end

local shouldTrigger = false
if Config.ParryMode == "Distance" then
    shouldTrigger = dist <= Config.ParryDistance
elseif Config.ParryMode == "Animation" then
    shouldTrigger = IsSwinging(kChar)
else -- Hybrid
    shouldTrigger = dist <= Config.ParryDistance or IsSwinging(kChar)
end
if not shouldTrigger then return end

lastParryAttempt = os.clock()

TryEquipDagger(myChar)
task.wait(0.05)

local tool = GetEquippedTool(myChar)
if tool then
    pcall(function() tool:Activate() end)
end

task.delay(Config.ParryDelay, function()
    PressKey(Enum.KeyCode.ButtonL2) -- фоллбек; основной способ — Tool:Activate выше
end)
end

-- [8] VISUALS
local origLight = nil

local function ApplyVisuals()
if not origLight then
origLight = {
Brightness = Lighting.Brightness,
Ambient = Lighting.Ambient,
OutdoorAmbient = Lighting.OutdoorAmbient,
GlobalShadows = Lighting.GlobalShadows,
FogEnd = Lighting.FogEnd,
FogStart = Lighting.FogStart,
}
end

Копировать
if Config.FullBright then
    Lighting.Brightness = 5
    Lighting.Ambient = Color3.fromRGB(180, 180, 180)
    Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
else
    Lighting.Brightness = origLight.Brightness
    Lighting.Ambient = origLight.Ambient
    Lighting.OutdoorAmbient = origLight.OutdoorAmbient
end

if Config.NoFog then
    Lighting.FogEnd = 1e9
    Lighting.FogStart = 1e9
else
    Lighting.FogEnd = origLight.FogEnd
    Lighting.FogStart = origLight.FogStart
end

if Config.GlobalShadowsOff then
    Lighting.GlobalShadows = false
else
    Lighting.GlobalShadows = origLight.GlobalShadows
end

if Config.UseCustomFOV then
    Camera.FieldOfView = Config.FieldOfView
end

if Config.RemoveTextures then
    for _, d in ipairs(Workspace:GetDescendants()) do
        if d:IsA("Decal") or d:IsA("Texture") then
            d.Transparency = 1
        elseif d:IsA("MeshPart") then
            d.Material = Enum.Material.SmoothPlastic
        end
    end
end
end

-- [9] MAIN LOOPS
task.spawn(function()
while true do
local char = GetCharacter(LocalPlayer)
if char then
local hum = char:FindFirstChildOfClass("Humanoid")
if hum then
if Config.UseWalkSpeed then hum.WalkSpeed = Config.WalkSpeed end
if Config.UseJumpPower and hum.UseJumpPower then hum.JumpPower = Config.JumpPower end
end
end
task.wait(0.2)
end
end)

RunService.RenderStepped:Connect(pcall and function() end)
RunService.RenderStepped:Connect(function()
local ok, err = pcall(RenderESP)
if not ok then warn("[VD Hub ESP] " .. tostring(err)) end
end)

RunService.Heartbeat:Connect(function()
local ok, err = pcall(DoAutoParryStep)
if not ok then warn("[VD Hub Parry] " .. tostring(err)) end
end)

task.spawn(function()
repeat task.wait(0.5) until #Players:GetPlayers() >= 1
ApplyVisuals()
Notify("ViOLENCE DiSTRiCT", "VD Hub v2.1 loaded! Right Shift = menu", 4)
end)

-- [10] GUI
local Gui = Create("ScreenGui", {
Name = "VDHubGUI",
ResetOnSpawn = false,
ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(function()
Gui.Parent = LocalPlayer:WaitForChild("PlayerGui", 5)
end)
if not Gui.Parent then Gui.Parent = game:GetService("CoreGui") end

local MainFrame = Create("Frame", {
Size = UDim2.fromOffset(320, 420),
Position = UDim2.new(0.03, 0, 0.12, 0),
BackgroundColor3 = Color3.fromRGB(18, 18, 22),
BorderSizePixel = 0,
Active = true,
Draggable = true,
}, Gui)
Create("UICorner", { CornerRadius = UDim.new(0, 8) }, MainFrame)
Create("UIStroke", { Color = Color3.fromRGB(90, 90, 110), Thickness = 1 }, MainFrame)

local TitleBar = Create("Frame", {
Size = UDim2.new(1, 0, 0, 30),
BackgroundColor3 = Color3.fromRGB(28, 28, 36),
BorderSizePixel = 0,
}, MainFrame)
Create("UICorner", { CornerRadius = UDim.new(0, 8) }, TitleBar)
Create("TextLabel", {
Size = UDim2.new(1, -16, 1, 0),
Position = UDim2.new(0, 10, 0, 0),
BackgroundTransparency = 1,
Text = "VIOLENCE DISTRICT HUB v2.1",
TextColor3 = Color3.fromRGB(240, 240, 245),
Font = Enum.Font.GothamBold,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
}, TitleBar)

local Scroll = Create("ScrollingFrame", {
Position = UDim2.new(0, 8, 0, 36),
Size = UDim2.new(1, -16, 1, -44),
BackgroundTransparency = 1,
ScrollBarThickness = 4,
CanvasSize = UDim2.fromOffset(0, 950),
}, MainFrame)
Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Scroll)

local order = 0

local function AddSection(name)
order += 1
Create("TextLabel", {
Size = UDim2.new(1, -4, 0, 22),
BackgroundTransparency = 1,
Text = "| " .. name,
TextColor3 = Color3.fromRGB(255, 80, 80),
Font = Enum.Font.GothamBold,
TextSize = 13,
TextXAlignment = Enum.TextXAlignment.Left,
LayoutOrder = order,
}, Scroll)
end

local function AddToggle(label, defaultValue, callback)
order += 1
local state = defaultValue
local btn = Create("TextButton", {
Size = UDim2.new(1, -4, 0, 26),
BackgroundColor3 = Color3.fromRGB(30, 30, 38),
Text = "",
AutoButtonColor = false,
LayoutOrder = order,
}, Scroll)
Create("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)

Копировать
local indicator = Create("Frame", {
    Size = UDim2.fromOffset(14, 14),
    Position = UDim2.new(0, 6, 0.5, -7),
    BackgroundColor3 = state and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(70, 70, 80),
}, btn)
Create("UICorner", { CornerRadius = UDim.new(1, 0) }, indicator)

Create("TextLabel", {
    Size = UDim2.new(1, -34, 1, 0),
    Position = UDim2.new(0, 26, 0, 0),
    BackgroundTransparency = 1,
    Text = label,
    TextColor3 = Color3.fromRGB(225, 225, 230),
    Font = Enum.Font.Gotham,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left,
}, btn)

btn.MouseButton1Click:Connect(function()
    state = not state
    TweenService:Create(indicator, TweenInfo.new(0.15), {
        BackgroundColor3 = state and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(70, 70, 80),
    }):Play()
    pcall(callback, state)
end)
end

local function AddSlider(label, minVal, maxVal, defaultValue, callback)
order += 1
local holder = Create("Frame", {
Size = UDim2.new(1, -4, 0, 42),
BackgroundColor3 = Color3.fromRGB(30, 30, 38),
LayoutOrder = order,
}, Scroll)
Create("UICorner", { CornerRadius = UDim.new(0, 5) }, holder)

Копировать
local currentVal = defaultValue
local valueLabel = Create("TextLabel", {
    Size = UDim2.new(1, -16, 0, 18),
    Position = UDim2.new(0, 8, 0, 2),
    BackgroundTransparency = 1,
    Text = label .. ": " .. tostring(currentVal),
    TextColor3 = Color3.fromRGB(220, 220, 225),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, holder)

local barBG = Create("Frame", {
    Size = UDim2.new(1, -16, 0, 5),
    Position = UDim2.new(0, 8, 0, 27),
    BackgroundColor3 = Color3.fromRGB(50, 50, 60),
}, holder)
Create("UICorner", { CornerRadius = UDim.new(1, 0) }, barBG)

local fill = Create("Frame", {
    Size = UDim2.new((currentVal - minVal) / (maxVal - minVal), 0, 1, 0),
    BackgroundColor3 = Color3.fromRGB(255, 80, 80),
}, barBG)
Create("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)

local dragging = false
barBG.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = true end
end)
UserInput.InputEnded:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = false end
end)
RunService.RenderStepped:Connect(function()
    if dragging then
        local mousePos = UserInput:GetMouseLocation()
        local rel = math.clamp(mousePos.X - barBG.AbsolutePosition.X, 0, barBG.AbsoluteSize.X)
        local ratio = rel / barBG.AbsoluteSize.X
        currentVal = math.floor(minVal + (maxVal - minVal) * ratio)
        fill.Size = UDim2.new(ratio, 0, 1, 0)
        valueLabel.Text = label .. ": " .. tostring(currentVal)
        pcall(callback, currentVal)
    end
end)
end

local function AddDropdown(label, options, default, callback)
order += 1
local holder = Create("Frame", {
Size = UDim2.new(1, -4, 0, 46),
BackgroundColor3 = Color3.fromRGB(30, 30, 38),
LayoutOrder = order,
}, Scroll)
Create("UICorner", { CornerRadius = UDim.new(0, 5) }, holder)

Копировать
Create("TextLabel", {
    Size = UDim2.new(1, -16, 0, 16),
    Position = UDim2.new(0, 8, 0, 2),
    BackgroundTransparency = 1,
    Text = label,
    TextColor3 = Color3.fromRGB(220, 220, 225),
    Font = Enum.Font.Gotham,
    TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Left,
}, holder)

local idx = 1
for i, v in ipairs(options) do
    if v == default then idx = i break end
end

local btn = Create("TextButton", {
    Size = UDim2.new(1, -16, 0, 22),
    Position = UDim2.new(0, 8, 0, 20),
    BackgroundColor3 = Color3.fromRGB(44, 44, 54),
    Text = "< " .. options[idx] .. " >",
    TextColor3 = Color3.fromRGB(235, 235, 240),
    Font = Enum.Font.Gotham,
    TextSize = 11,
}, holder)
Create("UICorner", { CornerRadius = UDim.new(0, 4) }, btn)

btn.MouseButton1Click:Connect(function()
    idx = (idx % #options) + 1
    btn.Text = "< " .. options[idx] .. " >"
    pcall(callback, options[idx])
end)
end

-- [11] GUI CONTENT
AddSection("AUTO PARRY")
AddToggle("Enable Auto Parry", Config.AutoParryEnabled, function(v) Config.AutoParryEnabled = v end)
AddDropdown("Parry Mode", { "Distance", "Animation", "Hybrid" }, Config.ParryMode, function(v) Config.ParryMode = v end)
AddSlider("Trigger distance", 5, 30, Config.ParryDistance, function(v) Config.ParryDistance = v end)
AddSlider("Swing detect range", 10, 40, Config.SwingDetectRange, function(v) Config.SwingDetectRange = v end)

AddSection("KILLER ESP")
AddToggle("Killer Box", Config.KillerBox, function(v) Config.KillerBox = v end)
AddToggle("Killer Chams", Config.KillerChams, function(v)
Config.KillerChams = v
if not v then
for _, plr in ipairs(Players:GetPlayers()) do
if plr.Character then pcall(UnCham, plr.Character) end
end
end
end)
AddToggle("Killer Tracer", Config.KillerTracer, function(v) Config.KillerTracer = v end)
AddToggle("Killer Name", Config.KillerName, function(v) Config.KillerName = v end)
AddToggle("Killer Distance", Config.KillerDistance, function(v) Config.KillerDistance = v end)
AddToggle("Notify: killer near", Config.NotifyOnKillerNear, function(v) Config.NotifyOnKillerNear = v end)
AddSlider("Notify distance", 5, 50, Config.KillerNearDistance, function(v) Config.KillerNearDistance = v end)

AddSection("SURVIVOR ESP")
AddToggle("Survivor ESP", Config.SurvivorESP, function(v) Config.SurvivorESP = v end)
AddToggle("Survivor Boxes", Config.SurvivorBoxes, function(v) Config.SurvivorBoxes = v end)
AddToggle("Survivor Names", Config.SurvivorNames, function(v) Config.SurvivorNames = v end)
AddToggle("Survivor Distance", Config.SurvivorDist, function(v) Config.SurvivorDist = v end)
AddToggle("Survivor Tracer", Config.SurvivorTracer, function(v) Config.SurvivorTracer = v end)

AddSection("OBJECTIVE ESP")
AddToggle("Generator ESP", Config.GenESP, function(v) Config.GenESP = v end)
AddToggle("Generator percent", Config.GenPercent, function(v) Config.GenPercent = v end)
AddToggle("Exit Gate ESP", Config.ExitGateESP, function(v) Config.ExitGateESP = v end)
AddToggle("Chest/Loot ESP", Config.ChestESP, function(v) Config.ChestESP = v end)
AddSlider("Max render dist", 100, 1000, Config.ObjectiveDist, function(v) Config.ObjectiveDist = v end)

AddSection("VISUALS")
AddToggle("Full Bright", Config.FullBright, function(v) Config.FullBright = v; ApplyVisuals() end)
AddToggle("No Fog", Config.NoFog, function(v) Config.NoFog = v; ApplyVisuals() end)
AddToggle("Disable shadows", Config.GlobalShadowsOff, function(v) Config.GlobalShadowsOff = v; ApplyVisuals() end)
AddToggle("Custom FOV", Config.UseCustomFOV, function(v) Config.UseCustomFOV = v; ApplyVisuals() end)
AddSlider("FOV", 60, 120, Config.FieldOfView, function(v)
Config.FieldOfView = v
if Config.UseCustomFOV then ApplyVisuals() end
end)
AddToggle("Remove textures", Config.RemoveTextures, function(v) Config.RemoveTextures = v; ApplyVisuals() end)

AddSection("PLAYER")
AddToggle("Use WalkSpeed", Config.UseWalkSpeed, function(v) Config.UseWalkSpeed = v end)
AddSlider("Walk Speed", 8, 60, Config.WalkSpeed, function(v) Config.WalkSpeed = v end)
AddToggle("Use JumpPower", Config.UseJumpPower, function(v) Config.UseJumpPower = v end)
AddSlider("Jump Power", 20, 150, Config.JumpPower, function(v) Config.JumpPower = v end)

AddSection("CONFIG")
order += 1
local saveBtn = Create("TextButton", {
Size = UDim2.new(1, -4, 0, 28),
BackgroundColor3 = Color3.fromRGB(40, 80, 50),
Text = "Save config",
TextColor3 = Color3.fromRGB(235, 235, 240),
Font = Enum.Font.Gotham,
TextSize = 12,
LayoutOrder = order,
}, Scroll)
Create("UICorner", { CornerRadius = UDim.new(0, 5) }, saveBtn)

saveBtn.MouseButton1Click:Connect(function()
if writefile and HttpService then
writefile(ConfigFileName, HttpService:JSONEncode(Config))
Notify("VD Hub", "Config saved!", 3)
else
Notify("VD Hub", "writefile not supported", 3)
end
end)

order += 1
local hideBtn = Create("TextButton", {
Size = UDim2.new(1, -4, 0, 28),
BackgroundColor3 = Color3.fromRGB(50, 50, 60),
Text = "Hide/Show menu (Right Shift)",
TextColor3 = Color3.fromRGB(235, 235, 240),
Font = Enum.Font.Gotham,
TextSize = 12,
LayoutOrder = order,
}, Scroll)
Create("UICorner", { CornerRadius = UDim.new(0, 5) }, hideBtn)
hideBtn.MouseButton1Click:Connect(function()
MainFrame.Visible = not MainFrame.Visible
end)

UserInput.InputBegan:Connect(function(input, gp)
if gp then return end
if input.KeyCode == Enum.KeyCode.RightShift then
MainFrame.Visible = not MainFrame.Visible
end
end)

-- Автозагрузка конфига
pcall(function()
if readfile and isfile and isfile(ConfigFileName) then
local ok, decoded = pcall(function()
return HttpService:JSONDecode(readfile(ConfigFileName))
end)
if ok and type(decoded) == "table" then
for k, v in pairs(decoded) do
Config[k] = v
end
end
end
end)

print("[VD Hub v2.1] Loaded OK. Right Shift = toggle GUI.")
