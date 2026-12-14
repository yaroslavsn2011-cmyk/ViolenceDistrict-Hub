--[[
    ═══════════════════════════════════════════════════════════════
      VIOLENCE DISTRICT HUB — UNIVERSAL EDITION
      Один файл: авто-детект ПК / телефона, красивый загрузчик,
      русский интерфейс, конфиги, темы, полный набор функций.
    ═══════════════════════════════════════════════════════════════
    Loader:
      loadstring(game:HttpGet("<RAW-ссылка на этот файл>"))()
    Открытие меню: ПК — Right Shift; Телефон — шарик «VD»
--]]

-- ============================ [0] ЗАЩИТА ================================
if not loadstring then warn("[VDH] Нет loadstring — нужен executor") return end
if not getgenv then getgenv = setmetatable({}, {}) end
if getgenv().VDH_UNI_LOADED then warn("[VDH] Уже загружен") return end
getgenv().VDH_UNI_LOADED = true

-- ============================ [1] СЕРВИСЫ ===============================
local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UserInput    = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace    = game:GetService("Workspace")
local Lighting     = game:GetService("Lighting")
local StarterGui   = game:GetService("StarterGui")
local HttpService  = game:GetService("HttpService")
local GuiService   = game:GetService("GuiService")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
end)

-- ==================== [2] ДЕТЕКТ УСТРОЙСТВА =============================
local function DetectDevice()
	local info = {
		touch     = UserInput.TouchEnabled or false,
		keyboard  = UserInput.KeyboardEnabled or false,
		mouse     = UserInput.MouseEnabled or false,
		gamepad   = false,
		gyro      = UserInput.GyroscopeEnabled or false,
		accel     = UserInput.AccelerometerEnabled or false,
		nav       = tostring(GuiService.NavWheelOptions and "wheel" or "-"),
		platform  = "Неизвестно",
		isPhone   = false,
	}
	pcall(function() info.gamepad = UserInput.GamepadEnabled end)
	-- Признаки телефона: тач + гироскоп/акселерометр, без мыши
	info.isPhone = info.touch and info.gyro and not info.mouse
	local navDev = "?"
	pcall(function()
		-- точный тип устройства там, где API доступен
		navDev = tostring(UserInput:GetConnectedGamepads() and "" or "")
	end)
	if info.touch and not info.keyboard then
		info.platform = info.isPhone and "Смартфон" or "Планшет / сенсорное устройство"
	elseif info.touch then
		info.platform = "Гибрид (тач + клавиатура)"
	else
		info.platform = "Персональный компьютер"
	end
	return info
end

local DEVICE = DetectDevice()
local IsMobile = DEVICE.touch -- сенсорное управление => мобильный layout
print("[VDH] Устройство: " .. DEVICE.platform .. (DEVICE.isPhone and " (телефон)" or ""))

-- ==================== [3] ЗАГРУЗОЧНЫЙ ЭКРАН =============================
local SplashGui = Instance.new("ScreenGui")
SplashGui.Name = "VDH_Boot"
SplashGui.ResetOnSpawn = false
SplashGui.IgnoreGuiInset = true
SplashGui.DisplayOrder = 999
local pg = LocalPlayer:FindFirstChild("PlayerGui")
SplashGui.Parent = pg or game:GetService("CoreGui")

local BootBg = Instance.new("Frame")
BootBg.Size = UDim2.fromScale(1, 1)
BootBg.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
BootBg.BorderSizePixel = 0
BootBg.Parent = SplashGui

local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0,   Color3.fromRGB(12, 12, 20)),
	ColorSequenceKeypoint.new(0.5, Color3.fromRGB(24, 20, 40)),
	ColorSequenceKeypoint.new(1,   Color3.fromRGB(10, 10, 14)),
})
grad.Rotation = 90
grad.Parent = BootBg

local Logo = Instance.new("TextLabel")
Logo.AnchorPoint = Vector2.new(0.5, 0.5)
Logo.Position = UDim2.new(0.5, 0, 0.42, 0)
Logo.Size = UDim2.new(1, -40, 0, 40)
Logo.BackgroundTransparency = 1
Logo.Text = "VIOLENCE DISTRICT HUB"
Logo.Font = Enum.Font.GothamBlack
Logo.TextSize = IsMobile and 22 or 30
Logo.TextColor3 = Color3.fromRGB(235, 238, 255)
Logo.Parent = BootBg

local LogoGrad = Instance.new("UIGradient")
LogoGrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 140, 255)),
})
LogoGrad.Parent = Logo

local SubTitle = Instance.new("TextLabel")
SubTitle.AnchorPoint = Vector2.new(0.5, 0.5)
SubTitle.Position = UDim2.new(0.5, 0, 0.49, 0)
SubTitle.Size = UDim2.new(1, -40, 0, 20)
SubTitle.BackgroundTransparency = 1
SubTitle.Text = "Универсальная версия • " .. (IsMobile and "Мобильное устройство" or "ПК")
SubTitle.Font = Enum.Font.Gotham
SubTitle.TextSize = 13
SubTitle.TextColor3 = Color3.fromRGB(150, 155, 175)
SubTitle.Parent = BootBg

local Spinner = Instance.new("Frame")
Spinner.AnchorPoint = Vector2.new(0.5, 0.5)
Spinner.Position = UDim2.new(0.5, 0, 0.58, 0)
Spinner.Size = UDim2.fromOffset(30, 30)
Spinner.BackgroundTransparency = 1
Spinner.Parent = BootBg
local SpinDot = Instance.new("Frame")
SpinDot.Size = UDim2.new(1, 0, 1, 0)
SpinDot.BackgroundTransparency = 1
SpinDot.Parent = Spinner
for i = 1, 4 do
	local seg = Instance.new("Frame")
	seg.Size = UDim2.new(0, 5, 0, 5)
	seg.Position = UDim2.fromOffset(i == 1 and 0 or (i == 3 and 25 or 12), i <= 2 and 0 or 25)
	seg.BackgroundColor3 = Color3.fromRGB(120, 160, 255)
	seg.BorderSizePixel = 0
	seg.Rotation = 45
	seg.Parent = SpinDot
	local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(1, 0); c.Parent = seg
end
task.spawn(function()
	while SplashGui.Parent do
		SpinDot.Rotation = (SpinDot.Rotation + 6) % 360
		task.wait(0.03)
	end
end)

local BarBG = Instance.new("Frame")
BarBG.AnchorPoint = Vector2.new(0.5, 0.5)
BarBG.Position = UDim2.new(0.5, 0, 0.66, 0)
BarBG.Size = UDim2.new(0.5, 0, 0, 6)
BarBG.BackgroundColor3 = Color3.fromRGB(35, 35, 48)
BarBG.BorderSizePixel = 0
BarBG.Parent = BootBg
local bgc = Instance.new("UICorner"); bgc.CornerRadius = UDim.new(1, 0); bgc.Parent = BarBG

local BarFill = Instance.new("Frame")
BarFill.Size = UDim2.fromScale(0, 1)
BarFill.BackgroundColor3 = Color3.fromRGB(90, 140, 255)
BarFill.BorderSizePixel = 0
BarFill.Parent = BarBG
local fgc = Instance.new("UICorner"); fgc.CornerRadius = UDim.new(1, 0); fgc.Parent = BarFill
local fgrad = Instance.new("UIGradient")
fgrad.Color = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 90, 90)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(90, 140, 255)),
})
fgrad.Parent = BarFill

local StageText = Instance.new("TextLabel")
StageText.AnchorPoint = Vector2.new(0.5, 0.5)
StageText.Position = UDim2.new(0.5, 0, 0.71, 0)
StageText.Size = UDim2.new(1, -40, 0, 18)
StageText.BackgroundTransparency = 1
StageText.Text = "Инициализация..."
StageText.Font = Enum.Font.Gotham
StageText.TextSize = 12
StageText.TextColor3 = Color3.fromRGB(140, 145, 165)
StageText.Parent = BootBg

local VersionText = Instance.new("TextLabel")
VersionText.AnchorPoint = Vector2.new(1, 1)
VersionText.Position = UDim2.new(1, -14, 1, -10)
VersionText.Size = UDim2.fromOffset(200, 16)
VersionText.BackgroundTransparency = 1
VersionText.Text = "Universal Edition • авто-детект"
VersionText.Font = Enum.Font.Gotham
VersionText.TextSize = 11
VersionText.TextColor3 = Color3.fromRGB(90, 95, 115)
VersionText.TextXAlignment = Enum.TextXAlignment.Right
VersionText.Parent = BootBg

local function BootStage(text, pct)
	StageText.Text = text
	TweenService:Create(BarFill, TweenInfo.new(0.18, Enum.EasingStyle.Quad), {
		Size = UDim2.fromScale(pct / 100, 1)
	}):Play()
end

task.spawn(function()
	BootStage("Проверка устройства...", 10); task.wait(0.2)
	BootStage("Платформа: " .. DEVICE.platform, 30); task.wait(0.2)
	BootStage("Загрузка модулей ESP и парри...", 55); task.wait(0.25)
	BootStage("Сборка интерфейса...", 80); task.wait(0.2)
	BootStage("Готово!", 100); task.wait(0.25)
	local tw = TweenService:Create(BootBg, TweenInfo.new(0.5), { BackgroundTransparency = 1 })
	Logo.Visible = false; SubTitle.Visible = false
	Spinner.Visible = false; BarBG.Visible = false
	StageText.Visible = false; VersionText.Visible = false
	tw:Play(); tw.Completed:Wait()
	SplashGui:Destroy()
end)

-- ==================== [4] КОНФИГУРАЦИЯ (ВЫКЛ ПО УМОЛЧ.) ==================
local Config = {
	-- Реактивное парри (по замаху/снаряду убийцы, радиус 3–5 м)
	ReactiveParry    = false,
	ReactRadius      = 4,
	ReactSmartKillers = true,  -- особая обработка Hidden/Veil/Рыцарь/Butcher
	-- Проактивное парри (по дистанции)
	ProactiveParry   = false,
	ProactRadius     = 14,
	ParryHoldDelay   = 0.05,
	-- ESP
	KillerESP        = false, KillerBox=false, KillerChams=false, KillerName=false,
	KillerDist=false, KillerTrace=false, KillerSkell=false,
	KillerColor      = Color3.fromRGB(255, 70, 70),
	KillerGlow       = false, GlowRadius = 12,
	SurvivorESP      = false, SurvBox=false, SurvName=false, SurvDist=false,
	SurvTrace=false, SurvSkell=false,
	SurvivorColor    = Color3.fromRGB(70, 200, 255),
	BotESP           = false, BotBox=false, BotName=false, BotDist=false, BotSkell=false,
	BotColor         = Color3.fromRGB(180, 120, 255),
	ZombieColor      = Color3.fromRGB(120, 230, 120),
	AlertNear        = false, AlertDist = 25,
	-- Генераторы
	GenESP           = false, GenBar = true, GenPercent = true, GenMaxDist = 350,
	GateESP          = false, ChestESP = false,
	-- Визуалы
	FullBright=false, NoFog=false, ShadowOff=false, CustomFOV=false, FOV=85,
	SkyPreset        = "Стандарт",
	-- Эффекты
	MySkeleton       = false,
	EffectTrail=false, EffectAura=false, EffectSparkle=false, MyHat=false,
	-- Прочее
	FastVault        = false, VaultMult = 2,
	UseWS=false, WS=16, UseJP=false, JP=50,
	UITheme          = "Неон",
	MobileLayout     = IsMobile, -- авто, но можно переключить вручную
}

-- ==================== [5] ТЕМЫ ===========================================
local THEMES = {
	["Классика"] = { bg=Color3.fromRGB(18,18,22),  panel=Color3.fromRGB(24,24,29),  card=Color3.fromRGB(30,30,37),
		stroke=Color3.fromRGB(52,52,64),  text=Color3.fromRGB(232,232,238), sub=Color3.fromRGB(158,158,172), accent=Color3.fromRGB(120,120,140) },
	["Неон"]     = { bg=Color3.fromRGB(14,14,20),  panel=Color3.fromRGB(20,20,30),  card=Color3.fromRGB(26,26,40),
		stroke=Color3.fromRGB(60,60,95),  text=Color3.fromRGB(235,240,255), sub=Color3.fromRGB(150,160,190), accent=Color3.fromRGB(0,170,255) },
	["Изумруд"]  = { bg=Color3.fromRGB(12,18,15),  panel=Color3.fromRGB(18,26,22),  card=Color3.fromRGB(24,34,28),
		stroke=Color3.fromRGB(50,80,60),  text=Color3.fromRGB(230,245,235), sub=Color3.fromRGB(150,185,160), accent=Color3.fromRGB(60,220,130) },
	["Закат"]    = { bg=Color3.fromRGB(22,14,18),  panel=Color3.fromRGB(30,20,26),  card=Color3.fromRGB(40,26,32),
		stroke=Color3.fromRGB(90,55,65),  text=Color3.fromRGB(250,235,235), sub=Color3.fromRGB(190,150,160), accent=Color3.fromRGB(255,130,80) },
	["Кровь"]    = { bg=Color3.fromRGB(20,10,12),  panel=Color3.fromRGB(28,14,18),  card=Color3.fromRGB(36,18,22),
		stroke=Color3.fromRGB(95,40,50),  text=Color3.fromRGB(250,225,228), sub=Color3.fromRGB(190,140,148), accent=Color3.fromRGB(230,50,70) },
	["Моно"]     = { bg=Color3.fromRGB(16,16,16),  panel=Color3.fromRGB(22,22,22),  card=Color3.fromRGB(28,28,28),
		stroke=Color3.fromRGB(60,60,60),  text=Color3.fromRGB(240,240,240), sub=Color3.fromRGB(160,160,160), accent=Color3.fromRGB(220,220,220) },
}
local Theme = nil
local ThemedRegistry = {}  -- { {inst, prop} } для перекраски

local function Bind(inst, prop)
	table.insert(ThemedRegistry, { inst = inst, prop = prop })
	return inst[prop]
end

local function ApplyTheme(name)
	if THEMES[name] then
		Config.UITheme = name
		Theme = THEMES[name]
	end
	if not Theme then Theme = THEMES["Неон"] end
	for _, rec in ipairs(ThemedRegistry) do
		local inst, prop = rec.inst, rec.prop
		if inst and inst.Parent ~= nil then
			if prop == "bg" then inst.BackgroundColor3 = Theme.bg
			elseif prop == "panel" then inst.BackgroundColor3 = Theme.panel
			elseif prop == "card" then inst.BackgroundColor3 = Theme.card
			elseif prop == "stroke" then inst.Color = Theme.stroke
			elseif prop == "text" then inst.TextColor3 = Theme.text
			elseif prop == "sub" then inst.TextColor3 = Theme.sub
			elseif prop == "accent" then inst.BackgroundColor3 = Theme.accent
			elseif prop == "accent_text" then inst.TextColor3 = Theme.accent
			end
		end
	end
end

-- ==================== [6] УТИЛИТЫ ========================================
local function Notify(text, dur)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "VD Hub", Text = text, Duration = dur or 4 })
	end)
end

local function GetChar(plr)
	plr = plr or LocalPlayer
	local c = plr.Character
	if c and c.Parent and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChild("HumanoidRootPart") then
		return c
	end
	return nil
end

local function Alive(plr)
	local h = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

local function Mk(class, props, parent)
	local i = Instance.new(class)
	for k, v in pairs(props) do i[k] = v end
	if parent then i.Parent = parent end
	return i
end

local function Corn(r, p) return Mk("UICorner", { CornerRadius = UDim.new(0, r) }, p) end

local function AnchorOf(o)
	if o:IsA("BasePart") then return o end
	return o.PrimaryPart or o:FindFirstChildWhichIsA("BasePart")
end

-- Роль игрока по команде/подсветке
local function ComputeRole(plr)
	local team = plr.Team
	if team then
		local t = string.lower(team.Name)
		if t:find("kill") or t:find("murder") or t:find("slasher") then return "Killer" end
		if t:find("surv") or t:find("crew") or t:find("escape") then return "Survivor" end
	end
	local c = plr.Character
	if c then
		local hl = c:FindFirstChildOfClass("Highlight")
		if hl and hl.Name ~= "_VDH_glow" and hl.FillColor.R > 0.6 and hl.FillColor.G < 0.4 then
			return "Killer"
		end
	end
	return "Unknown"
end

-- ==================== [7] КЭШИ (ОПТИМИЗАЦИЯ) =============================
local RoleCache = {}
local NPCList = {}      -- боты/зомби: модели с гуманоидом без владельца
local ObjCache = { gens = {}, gates = {}, chests = {} }

task.spawn(function()
	while true do
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				RoleCache[plr] = ComputeRole(plr)
			end
		end
		task.wait(1)
	end
end)

task.spawn(function()
	while true do
		-- NPC: модели с Humanoid, не принадлежащие игрокам
		local npcs = {}
		for _, m in ipairs(Workspace:GetDescendants()) do
			if m:IsA("Model") and m:FindFirstChildOfClass("Humanoid") then
				local owned = false
				for _, plr in ipairs(Players:GetPlayers()) do
					if plr.Character == m then owned = true break end
				end
				if not owned then
					table.insert(npcs, m)
				end
			end
		end
		NPCList = npcs
		task.wait(1.2)
	end
end)

task.spawn(function()
	while true do
		local gens, gates, chests = {}, {}, {}
		for _, o in ipairs(Workspace:GetDescendants()) do
			if o:IsA("Model") or o:IsA("BasePart") then
				local n = string.lower(o.Name)
				if n:find("generat") then table.insert(gens, o)
				elseif n:find("gate") or n:find("exitdoor") then table.insert(gates, o)
				elseif n:find("chest") or n:find("toolbox") then table.insert(chests, o)
				end
			end
		end
		ObjCache.gens, ObjCache.gates, ObjCache.chests = gens, gates, chests
		task.wait(1)
	end
end)

-- ==================== [8] СОСТОЯНИЕ ГЕНЕРАТОРА ===========================
-- Цвет: красный = откат, оранжевый = никто не чинит, жёлтый = чинят, зелёный = починен
local GEN_COLORS = {
	regress  = Color3.fromRGB(255, 60, 60),
	idle     = Color3.fromRGB(255, 160, 40),
	repair   = Color3.fromRGB(255, 220, 60),
	done     = Color3.fromRGB(80, 230, 100),
}
local GEN_LABEL = { regress = "ОТКАТ", idle = "ЖДЁТ", repair = "ЧИНЯТ", done = "ПОЧИНЕН" }

local function GenStateAndProgress(gen)
	local prog
	for _, nm in ipairs({ "Progress", "Percent", "Completion", "FixedAmount", "Charge" }) do
		local v = gen:GetAttribute(nm) or (gen:IsA("BasePart") and nil)
		if type(v) ~= "number" then
			local nv = gen:FindFirstChild(nm)
			if nv and (nv:IsA("NumberValue") or nv:IsA("IntValue")) then v = nv.Value end
		end
		if type(v) == "number" then prog = v break end
	end
	local pct = prog and (prog <= 1 and math.floor(prog * 100) or math.floor(prog)) or nil

	for _, nm in ipairs({ "Completed", "Done", "Finished", "Fixed" }) do
		if gen:GetAttribute(nm) == true then return "done", pct or 100 end
	end
	for _, nm in ipairs({ "Regression", "Regressing", "Penalty", "FailedCheck" }) do
		if gen:GetAttribute(nm) == true then return "regress", pct end
	end
	if pct ~= nil and pct >= 100 then return "done", 100 end

	local anchor = AnchorOf(gen)
	-- «чинят»: есть ли игрок-выживший вплотную
	if anchor then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= LocalPlayer then
				local c = plr.Character
				local hrp = c and c:FindFirstChild("HumanoidRootPart")
				if hrp and (hrp.Position - anchor.Position).Magnitude < 6 then
					return "repair", pct
				end
			end
		end
	end
	return "idle", pct
end

-- ==================== [9] DRAWING =======================================
local Drawings = {}

local function NDrawing(class, props)
	local ok, obj = pcall(function()
		local d = Drawing.new(class)
		for k, v in pairs(props) do d[k] = v end
		return d
	end)
	return ok and obj or nil
end

local function EntryNew(key)
	local e = {
		box    = NDrawing("Square", { Thickness = 1, Filled = false, Visible = false }),
		outln  = NDrawing("Square", { Thickness = 3, Filled = false, Visible = false }),
		trace  = NDrawing("Line",   { Thickness = 1, Visible = false }),
		name   = NDrawing("Text",   { Size = 13, Center = true, Outline = true, Visible = false }),
		dist   = NDrawing("Text",   { Size = 11, Center = true, Outline = true, Visible = false }),
		-- бар генератора
		barbg  = NDrawing("Square", { Thickness = 1, Filled = true,  Visible = false }),
		barfl  = NDrawing("Square", { Thickness = 0, Filled = true,  Visible = false }),
		barlbl = NDrawing("Text",   { Size = 12, Center = true, Outline = true, Visible = false }),
		bones  = {},
	}
	Drawings[key] = e
	return e
end

local function KillEntry(e)
	for _, d in pairs(e) do
		if typeof(d) == "table" then
			for _, dd in ipairs(d) do pcall(function() dd:Remove() end) end
		else
			pcall(function() d:Remove() end)
		end
	end
end

local function MakeBones(e, needed)
	while #e.bones < needed do
		local l = NDrawing("Line", { Thickness = 2, Visible = false })
		if not l then break end
		table.insert(e.bones, l)
	end
	for i = needed + 1, #e.bones do
		e.bones[i].Visible = false
	end
end

local function HideEntry(e)
	e.box.Visible = false; e.outln.Visible = false; e.trace.Visible = false
	e.name.Visible = false; e.dist.Visible = false
	e.barbg.Visible = false; e.barfl.Visible = false; e.barlbl.Visible = false
	MakeBones(e, 0)
end

-- --- Скелет: линии по Motor6D джоинтам ----------------------------------
local function DrawSkeleton(e, char, skelColor, alpha)
	local motors = {}
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") then table.insert(motors, d) end
	end
	MakeBones(e, #motors)
	for i, mot in ipairs(motors) do
		local l = e.bones[i]
		if l then
			local ok, p0, p1 = pcall(function()
				local w0 = mot.Part0 and (mot.Part0.CFrame * mot.C0).Position
				local w1 = mot.Part1 and (mot.Part1.CFrame * mot.C1).Position
				return w0, w1
			end)
			if ok and p0 and p1 then
				local s0, v0 = Camera:WorldToViewportPoint(p0)
				local s1, v1 = Camera:WorldToViewportPoint(p1)
				if v0 and v1 then
					l.From = Vector2.new(s0.X, s0.Y)
					l.To = Vector2.new(s1.X, s1.Y)
					l.Color = skelColor
					l.Transparency = alpha or 0.9
					l.Visible = true
				else
					l.Visible = false
				end
			else
				l.Visible = false
			end
		end
	end
end

-- --- Chams / Glow --------------------------------------------------------
local function Cham(model, color, isGlow, glowRange)
	if not model or not model.Parent then return end
	local ex = model:FindFirstChild("_VDH_cham")
	if not ex then
		ex = Mk("Highlight", {
			Name = "_VDH_cham", FillColor = color, OutlineColor = Color3.new(0, 0, 0),
			FillTransparency = isGlow and 0.25 or 0.55, OutlineTransparency = 0.1,
			DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Adornee = model,
		}, model)
	else
		ex.FillColor = color
		ex.FillTransparency = isGlow and 0.25 or 0.55
	end
	if isGlow then
		local hrp = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChildWhichIsA("BasePart")
		if hrp then
			local lt = model:FindFirstChild("_VDH_light")
			if not lt then
				lt = Mk("PointLight", { Name = "_VDH_light", Brightness = 2.5, Color = color, Range = glowRange or 12 }, hrp)
			end
			lt.Range = glowRange or 12
			lt.Color = color
		end
	end
end

local function UnCham(model)
	local hl = model and model:FindFirstChild("_VDH_cham")
	if hl then pcall(function() hl:Destroy() end) end
	local lt = model and model:FindFirstChild("_VDH_light")
	if lt then pcall(function() lt:Destroy() end) end
end

-- ==================== [10] ESP ЦИКЛ ======================================
local AnyESP = false
local function RecalcESP()
	AnyESP = Config.KillerESP or Config.SurvivorESP or Config.BotESP
		or Config.GenESP or Config.GateESP or Config.ChestESP
		or Config.MySkeleton or Config.KillerGlow
end

local VP = Vector2.new(0, 0)

local function ESPTarget(e, char, col, opts, myHRP)
	local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChildWhichIsA("BasePart")
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hrp then HideEntry(e) return end

	local sp, onScr = Camera:WorldToViewportPoint(hrp.Position)
	local visible = onScr and (hum == nil or hum.Health > 0)
	local distance = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0
	local headY = opts.headOffset or 62

	if opts.chams then Cham(char, col, false) else UnCham(char) end

	if opts.skel then
		DrawSkeleton(e, char, col, 0.9)
	else
		MakeBones(e, 0)
	end

	if visible and opts.box then
		local halfTan = math.tan(math.rad(Camera.FieldOfView / 2)) * 2
		local scale = 1 / (math.max(sp.Z, 0.1) * halfTan) * 100
		local w, h = (opts.scale or 4) * scale, (opts.vscale or 6.5) * scale
		e.outln.Size = Vector2.new(w + 4, h + 4)
		e.outln.Position = Vector2.new(sp.X - w / 2 - 2, sp.Y - h / 2 - 2)
		e.outln.Color = Color3.fromRGB(0, 0, 0)
		e.outln.Visible = true
		e.box.Size = Vector2.new(w, h)
		e.box.Position = Vector2.new(sp.X - w / 2, sp.Y - h / 2)
		e.box.Color = col
		e.box.Visible = true
	else
		e.box.Visible = false; e.outln.Visible = false
	end

	if visible and opts.name then
		e.name.Text = opts.label or ""
		e.name.Position = Vector2.new(sp.X, sp.Y - headY)
		e.name.Color = col
		e.name.Visible = true
	else
		e.name.Visible = false
	end

	if visible and opts.dist and myHRP then
		e.dist.Text = math.floor(distance) .. "м"
		e.dist.Position = Vector2.new(sp.X, sp.Y + (opts.distOff or 42))
		e.dist.Color = col
		e.dist.Visible = true
	else
		e.dist.Visible = false
	end

	if visible and opts.trace and myHRP then
		e.trace.From = VP
		e.trace.To = Vector2.new(sp.X, sp.Y + (opts.distOff or 42) + 6)
		e.trace.Color = col
		e.trace.Visible = true
	else
		e.trace.Visible = false
	end
end

local function RenderESP()
	if not AnyESP then return end
	VP = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
	local myChar = GetChar()
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local role = RoleCache[plr]
			local active = (role == "Killer" and Config.KillerESP) or (role == "Survivor" and Config.SurvivorESP)
			local e = Drawings[plr]
			if not active then
				if e then HideEntry(e) end
				if role ~= "Killer" and plr.Character then UnCham(plr.Character) end
				continue
			end
			local char = GetChar(plr)
			if not char then continue end
			if not e then e = EntryNew(plr) end

			if role == "Killer" then
				ESPTarget(e, char, Config.KillerColor, {
					box=Config.KillerBox, chams=Config.KillerChams, name=Config.KillerName,
					label="[КИЛЛЕР] " .. plr.DisplayName, dist=Config.KillerDist,
					trace=Config.KillerTrace, skel=Config.KillerSkell, headOffset=68,
					scale=5, vscale=8, distOff=48,
				}, myHRP)
				if Config.KillerGlow then
					Cham(char, Config.KillerColor, true, Config.GlowRadius)
				end
				if Config.AlertNear and myHRP then
					local kc = char:FindFirstChild("HumanoidRootPart")
					if kc then
						local d = (kc.Position - myHRP.Position).Magnitude
						local last = getgenv().VDH_WARN or 0
						if d <= Config.AlertDist and os.clock() - last > 5 then
							getgenv().VDH_WARN = os.clock()
							Notify("Киллер рядом! " .. math.floor(d) .. "м", 2)
						end
					end
				end
			else
				ESPTarget(e, char, Config.SurvivorColor, {
					box=Config.SurvBox, chams=false, name=Config.SurvName,
					label=plr.DisplayName, dist=Config.SurvDist,
					trace=Config.SurvTrace, skel=Config.SurvSkell,
				}, myHRP)
			end
		end
	end

	-- Боты и зомби
	if Config.BotESP then
		for _, npc in ipairs(NPCList) do
			local anchor = AnchorOf(npc)
			if anchor then
				local camD = (anchor.Position - Camera.CFrame.Position).Magnitude
				if camD < 300 then
					local nm = string.lower(npc.Name)
					local isZ = nm:find("zomb") or nm:find("мардк") or nm:find("undead")
					local col = isZ and Config.ZombieColor or Config.BotColor
					local e = Drawings[npc]
					if not e then e = EntryNew(npc) end
					ESPTarget(e, npc, col, {
						box=Config.BotBox, chams=false, name=Config.BotName,
						label=isZ and "ЗОМБИ" or "БОТ", dist=Config.BotDist,
						trace=false, skel=Config.BotSkell, headOffset=55,
						scale=4, vscale=6, distOff=38,
					}, myHRP)
				end
			end
		end
	else
		for key in pairs(Drawings) do
			if typeof(key) == "Instance" and not key:IsA("Player") then
				HideEntry(Drawings[key]); UnCham(key)
				KillEntry(Drawings[key]); Drawings[key] = nil
			end
		end
	end

	-- Генераторы / ворота / лут
	local camPos = Camera.CFrame.Position
	local function ObjAnchor(obj) return AnchorOf(obj) end

	if Config.GenESP then
		for _, g in ipairs(ObjCache.gens) do
			local a = ObjAnchor(g)
			if a then
				local d = (a.Position - camPos).Magnitude
				local key = "_gen_" .. g:GetDebugId()
				local e = Drawings[key]
				if not e then e = EntryNew(key) end
				if d <= Config.GenMaxDist then
					local state, pct = GenStateAndProgress(g)
					local col = GEN_COLORS[state]
					local sp, vis = Camera:WorldToViewportPoint(a.Position)
					if vis then
						local bx, by = sp.X, sp.Y
						-- проценты сверху
						if Config.GenPercent then
							e.barlbl.Text = (pct ~= nil and (pct .. "%") or "--") .. " • " .. GEN_LABEL[state]
							e.barlbl.Color = col
							e.barlbl.Position = Vector2.new(bx, by - 34)
							e.barlbl.Visible = true
						else
							e.barlbl.Visible = false
						end
						-- полоска прогресса
						if Config.GenBar then
							local bw, bh = 46, 5
							e.barbg.Size = Vector2.new(bw + 2, bh + 2)
							e.barbg.Position = Vector2.new(bx - bw / 2 - 1, by - 18)
							e.barbg.Color = Color3.fromRGB(20, 20, 26)
							e.barbg.Visible = true
							local ratio = (pct or 0) / 100
							e.barfl.Size = Vector2.new(math.max(bw * ratio, 1), bh)
							e.barfl.Position = Vector2.new(bx - bw / 2, by - 17)
							e.barfl.Color = col
							e.barfl.Transparency = 0
							e.barfl.Visible = true
						else
							e.barbg.Visible = false; e.barfl.Visible = false
						end
						e.name.Text = "ГЕНЕРАТОР"
						e.name.Color = col
						e.name.Position = Vector2.new(bx, by + 4)
						e.name.Visible = true
						e.dist.Text = math.floor(d) .. "м"
						e.dist.Position = Vector2.new(bx, by + 20)
						e.dist.Color = col
						e.dist.Visible = true
					else
						HideEntry(e)
					end
				else
					HideEntry(e)
				end
			end
		end
	end

	local function ShowSimple(list, cfgFlag, label, col)
		if not cfgFlag then return end
		for _, o in ipairs(list) do
			local a = ObjAnchor(o)
			if a then
				local d = (a.Position - camPos).Magnitude
				local key = "_" .. label .. "_" .. o:GetDebugId()
				local e = Drawings[key]
				if not e then e = EntryNew(key) end
				if d <= Config.GenMaxDist then
					local sp, vis = Camera:WorldToViewportPoint(a.Position)
					if vis then
						e.name.Text = label
						e.name.Color = col
						e.name.Position = Vector2.new(sp.X, sp.Y - 18)
						e.name.Visible = true
						e.dist.Text = math.floor(d) .. "м"
						e.dist.Position = Vector2.new(sp.X, sp.Y - 3)
						e.dist.Color = col
						e.dist.Visible = true
					else
						HideEntry(e)
					end
				else
					HideEntry(e)
				end
			end
		end
	end
	ShowSimple(ObjCache.gates,  Config.GateESP,  "ВЫХОД",  Color3.fromRGB(255, 220, 80))
	ShowSimple(ObjCache.chests, Config.ChestESP, "ЛОТ",    Color3.fromRGB(200, 130, 255))
end

RunService.RenderStepped:Connect(function()
	local ok, err = pcall(RenderESP)
	if not ok then warn("[VDH ESP] " .. tostring(err)) end
end)

-- ==================== [11] AUTO PARRY (2 ВЕРСИИ) =========================
--[[
  ВЕРСИЯ 1 — Реактивная: реагирует на фактическое действие убийцы
  (замах/выпад/выстрел снаряда) в радиусе ReactRadius (3–5 м).

  Особая обработка «обманщиков»:
   • The Hidden  — Mark/Leap: прыжок может быть финтом, следим за любой атакующей анимацией
   • The Veil    — копья Pierced Vow летят КАК ОБЫЧНАЯ АТАКА: отслеживаем летящие
                   снаряды (Parts) рядом и парируем их наравне с melee
   • Рыцарь (Abysswalker) — Dark Severance/Burst
   • The Butcher — цепь Your Heart Is Mine летит с дистанции (50 studs): снаряд/верёвка

  ВЕРСИЯ 2 — Проактивная: включает стойку, когда киллер ближе ProactRadius.
--]]

local SPECIAL_KILLERS = { "hidden", "veil", "vail", "abysswalk", "artorias", "knight", "butcher", "рыцар" }

local function KillerNameLower(killer)
	local n = killer and killer.DisplayName or ""
	n = string.lower(n)
	local c = killer.Character
	if c then
		n = n .. " " .. string.lower(c.Name)
		local t = c:FindFirstChildOfClass("Tool")
		if t then n = n .. " " .. string.lower(t.Name) end
	end
	return n
end

local function IsSpecialKiller(killer)
	local n = KillerNameLower(killer)
	for _, pat in ipairs(SPECIAL_KILLERS) do
		if n:find(pat) then return true end
	end
	return false
end

local function AttackingAnim(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local anim = hum:FindFirstChildOfClass("Animator")
	if not anim then return false end
	for _, tr in ipairs(anim:GetPlayingAnimationTracks()) do
		local n = string.lower(tr.Name)
		if n:find("swing") or n:find("attack") or n:find("slash") or n:find("strike")
			or n:find("lunge") or n:find("pierce") or n:find("vow") or n:find("spear")
			or n:find("chain") or n:find("sever") or n:find("burst") or n:find("leap")
			or n:find("stab") or n:find("hit") then
			return true
		end
	end
	return false
end

-- Летящий снаряд рядом (копья Veil, цепь Butcher)
local function ProjectileIncoming(myHRP, radius)
	for _, part in ipairs(Workspace:GetPartsInPart(nil) or {}) do end -- noop guard
	local found = false
	for _, obj in ipairs(Workspace:GetChildren()) do
		local p = obj:IsA("BasePart") and obj or (obj:IsA("Model") and obj.PrimaryPart)
		if p and p.AssemblyLinearVelocity.Magnitude > 25 then
			local d = (p.Position - myHRP.Position).Magnitude
			if d <= radius then
				-- движется примерно в нашу сторону?
				local dir = (myHRP.Position - p.Position).Unit
				local vel = p.AssemblyLinearVelocity.Unit
				if dir:Dot(vel) > 0.4 then found = true break end
			end
		end
	end
	-- более точный скан вокруг нас
	if not found then
		for _, part in ipairs(Workspace:GetPartBoundsInRadius(myHRP.Position, radius)) do
			if part.CanCollide and part.Anchored == false then
				local v = part.AssemblyLinearVelocity
				if v.Magnitude > 25 then
					local dir = (myHRP.Position - part.Position).Unit
					if dir:Dot(v.Unit) > 0.4 then found = true break end
				end
			end
		end
	end
	return found
end

local function ActivateParry()
	local myChar = GetChar()
	if not myChar then return end
	local hum = myChar:FindFirstChildOfClass("Humanoid")
	if hum and not myChar:FindFirstChildOfClass("Tool") then
		local bp = LocalPlayer:FindFirstChild("Backpack")
		if bp then
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") then
					local n = string.lower(item.Name)
					if n:find("parry") or n:find("dagger") or n:find("knife") then
						hum:EquipTool(item)
						break
					end
				end
			end
		end
	end
	task.wait(Config.ParryHoldDelay)
	local tool = myChar:FindFirstChildOfClass("Tool")
	if tool then pcall(function() tool:Activate() end) end
end

local function FindKiller()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and RoleCache[plr] == "Killer" then return plr end
	end
	return nil
end

local lastReact, lastProact = 0, 0

local function ParryTick()
	local myChar = GetChar()
	if not myChar then return end
	local myHRP = myChar:FindFirstChild("HumanoidRootPart")
	if not myHRP then return end
	local killer = FindKiller()
	local kChar = killer and GetChar(killer)
	local kHRP = kChar and kChar:FindFirstChild("HumanoidRootPart")

	-- ВЕРСИЯ 1: реактивное парри
	if Config.ReactiveParry and killer and kHRP and os.clock() - lastReact > 0.8 then
		local d = (kHRP.Position - myHRP.Position).Magnitude
		local smart = Config.ReactSmartKillers and IsSpecialKiller(killer)
		local radius = Config.ReactRadius + (smart and 1.5 or 0) -- обманщикам чуть больший охват
		if d <= radius then
			local trigger = AttackingAnim(kChar)                     -- обычный замах
				or (smart and ProjectileIncoming(myHRP, radius + 4)) -- копья/цепи обманщиков
			if trigger then
				lastReact = os.clock()
				ActivateParry()
			end
		elseif smart then
			-- снаряд может прилететь и дальше стандартного радиуса (цепь Butcher — 50 stud)
			if ProjectileIncoming(myHRP, 8) and os.clock() - lastReact > 1.2 then
				lastReact = os.clock()
				ActivateParry()
			end
		end
	end

	-- ВЕРСИЯ 2: проактивное парри
	if Config.ProactiveParry and kHRP and os.clock() - lastProact > 1.2 then
		local d = (kHRP.Position - myHRP.Position).Magnitude
		if d <= Config.ProactRadius then
			lastProact = os.clock()
			ActivateParry()
		end
	end
end

RunService.Heartbeat:Connect(function()
	local ok, err = pcall(ParryTick)
	if not ok then warn("[VDH Parry] " .. tostring(err)) end
end)

-- ==================== [12] FAST VAULT + СВОЙ СКЕЛЕТ ======================
task.spawn(function()
	while true do
		if Config.FastVault then
			local c = GetChar()
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			local anim = hum and hum:FindFirstChildOfClass("Animator")
			if anim then
				for _, tr in ipairs(anim:GetPlayingAnimationTracks()) do
					local n = string.lower(tr.Name)
					if n:find("vault") or n:find("climb") or n:find("mantle") or n:find("window") then
						pcall(function() tr:AdjustSpeed(Config.VaultMult) end)
					end
				end
			end
		end
		if Config.MySkeleton then
			local c = GetChar()
			if c then
				local e = Drawings["_myskel"]
				if not e then e = EntryNew("_myskel") end
				DrawSkeleton(e, c, Theme and Theme.accent or Color3.fromRGB(120, 170, 255), 1)
			end
		else
			local e = Drawings["_myskel"]
			if e then MakeBones(e, 0) end
		end
		task.wait(0.08)
	end
end)

-- ==================== [13] ЭФФЕКТЫ / ШАПКА / СВЕЧЕНИЕ ====================
local AppliedFx = {}

local function ClearFX(tag)
	local fx = AppliedFx[tag]
	if fx then
		for _, inst in ipairs(fx) do pcall(function() inst:Destroy() end) end
		AppliedFx[tag] = nil
	end
end

local function AddFX(tag, creator)
	ClearFX(tag)
	local list = creator(GetChar())
	if list then AppliedFx[tag] = list end
end

local function RefreshOwnFX()
	local accent = Theme and Theme.accent or Color3.fromRGB(90, 150, 255)
	local tags = { "trail", "aura", "sparkle", "hat" }
	for _, t in ipairs(tags) do ClearFX(t) end

	if Config.EffectTrail then
		local c = GetChar()
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hrp then
			local a0 = Mk("Attachment", { Parent = hrp }); a0.WorldPosition = hrp.Position + Vector3.new(0, 1, 0)
			local a1 = Mk("Attachment", { Parent = hrp }); a1.WorldPosition = hrp.Position - Vector3.new(0, 1, 0)
			local tr = Mk("Trail", {
				Attachment0 = a0, Attachment1 = a1, Lifetime = 0.35,
				Color = ColorSequence.new(accent), Transparency = NumberSequence.new(0.3, 1),
				WidthScale = NumberSequence.new(1, 0.2), FaceCamera = true,
			}, hrp)
			AppliedFx["trail"] = { a0, a1, tr }
		end
	end

	if Config.EffectAura then
		local c = GetChar()
		local hrp = c and c:FindFirstChild("HumanoidRootPart")
		if hrp then
			local lt = Mk("PointLight", { Brightness = 1.6, Color = accent, Range = 9, Parent = hrp })
			local sk = Mk("Sparkles", { SparkleColor = accent, Enabled = true, Parent = hrp })
			AppliedFx["aura"] = { lt, sk }
		end
	end

	if Config.EffectSparkle then
		local c = GetChar()
		local head = c and c:FindFirstChild("Head")
		if head then
			local sk = Mk("Sparkles", { SparkleColor = Color3.fromRGB(255, 230, 120), Enabled = true, Parent = head })
			AppliedFx["sparkle"] = { sk }
		end
	end

	if Config.MyHat then
		local c = GetChar()
		local head = c and c:FindFirstChild("Head")
		if head then
			local hat = Mk("Part", {
				Size = Vector3.new(1.35, 0.35, 1.35), CanCollide = false, Massless = true,
				Color = Theme and Theme.accent or Color3.fromRGB(90, 150, 255),
				Material = Enum.Material.Neon, Name = "_VDH_hat",
			}, c)
			Mk("Weld", { Part0 = head, Part1 = hat, C0 = CFrame.new(0, 0.72, 0) }, hat)
			local brim = Mk("Part", {
				Size = Vector3.new(2, 0.12, 2), CanCollide = false, Massless = true,
				Color = Theme and Theme.accent or Color3.fromRGB(90, 150, 255),
				Material = Enum.Material.SmoothPlastic, Name = "_VDH_brim",
			}, c)
			Mk("Weld", { Part0 = head, Part1 = brim, C0 = CFrame.new(0, 0.58, 0) }, brim)
			AppliedFx["hat"] = { hat, brim }
		end
	end
end

task.spawn(function()
	-- эффекты часто слетают при респавне — мягкий рефреш
	while true do
		task.wait(3)
		if Config.EffectTrail or Config.EffectAura or Config.EffectSparkle or Config.MyHat then
			local c = GetChar()
			if c then
				local needs = {}
				if Config.EffectTrail and not AppliedFx["trail"] then table.insert(needs, 1) end
				if Config.EffectAura and not AppliedFx["aura"] then table.insert(needs, 2) end
				if Config.EffectSparkle and not AppliedFx["sparkle"] then table.insert(needs, 3) end
				if Config.MyHat and not AppliedFx["hat"] then table.insert(needs, 4) end
				if #needs > 0 then RefreshOwnFX() end
			end
		end
	end
end)

-- ==================== [14] НЕБО / СВЕТ ===================================
local SavedLighting = nil
local SkyPresets = {
	["Стандарт"] = {},
	["Закат"] = { ClockTime=17.6, Brightness=3.2, Ambient=Color3.fromRGB(120,90,95),
		OutdoorAmbient=Color3.fromRGB(200,130,100), FogColor=Color3.fromRGB(255,160,120), FogEnd=600, AtmosDensity=0.42 },
	["Аврора"] = { ClockTime=14, Brightness=2.6, Ambient=Color3.fromRGB(90,140,140),
		OutdoorAmbient=Color3.fromRGB(140,210,205), FogColor=Color3.fromRGB(120,220,210), FogEnd=800, AtmosDensity=0.35 },
	["Глубокая ночь"] = { ClockTime=0, Brightness=1.2, Ambient=Color3.fromRGB(40,42,60),
		OutdoorAmbient=Color3.fromRGB(60,64,90), FogColor=Color3.fromRGB(30,32,50), FogEnd=450, AtmosDensity=0.5 },
	["Рассвет"] = { ClockTime=6.2, Brightness=2.4, Ambient=Color3.fromRGB(150,120,110),
		OutdoorAmbient=Color3.fromRGB(215,180,160), FogColor=Color3.fromRGB(255,200,170), FogEnd=650, AtmosDensity=0.4 },
	["Космос"] = { ClockTime=2, Brightness=2, Ambient=Color3.fromRGB(60,50,90),
		OutdoorAmbient=Color3.fromRGB(90,75,130), FogColor=Color3.fromRGB(70,60,110), FogEnd=500, AtmosDensity=0.55 },
}

local function ApplyVisuals()
	if not SavedLighting then
		SavedLighting = {
			br = Lighting.Brightness, am = Lighting.Ambient, oa = Lighting.OutdoorAmbient,
			ct = Lighting.ClockTime, fogC = Lighting.FogColor, fogE = Lighting.FogEnd,
			fogS = Lighting.FogStart, sh = Lighting.GlobalShadows,
		}
	end
	if Config.FullBright then
		Lighting.Brightness = 5
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
		Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
	else
		Lighting.Brightness = SavedLighting.br
		Lighting.Ambient = SavedLighting.am
		Lighting.OutdoorAmbient = SavedLighting.oa
	end
	if Config.NoFog then
		Lighting.FogEnd = 1e9; Lighting.FogStart = 1e9
	else
		Lighting.FogEnd = SavedLighting.fogE
		Lighting.FogStart = SavedLighting.fogS
	end
	Lighting.GlobalShadows = not Config.ShadowOff

	if Config.CustomFOV then
		Camera.FieldOfView = Config.FOV
	else
		Camera.FieldOfView = 70
	end

	-- Пресет неба
	local preset = SkyPresets[Config.SkyPreset]
	if preset and next(preset) ~= nil then
		Lighting.ClockTime = preset.ClockTime
		Lighting.Brightness = Config.FullBright and 5 or preset.Brightness
		Lighting.Ambient = Config.FullBright and Color3.fromRGB(180,180,180) or preset.Ambient
		Lighting.OutdoorAmbient = Config.FullBright and Color3.fromRGB(180,180,180) or preset.OutdoorAmbient
		Lighting.FogColor = preset.FogColor
		Lighting.FogEnd = Config.NoFog and 1e9 or preset.FogEnd
		local atm = Lighting:FindFirstChildOfClass("Atmosphere")
		if atm then atm.Density = preset.AtmosDensity end
	end
end

-- ==================== [15] ДВИЖЕНИЕ / СПИДЫ ==============================
task.spawn(function()
	while true do
		if Config.UseWS or Config.UseJP then
			local c = GetChar()
			local hum = c and c:FindFirstChildOfClass("Humanoid")
			if hum then
				if Config.UseWS then hum.WalkSpeed = Config.WS end
				if Config.UseJP then
					if hum.UseJumpPower then hum.JumpPower = Config.JP
					else hum.JumpHeight = Config.JP / 7 end
				end
			end
		end
		task.wait(0.2)
	end
end)

-- ==================== [16] КОНФИГИ (СОХРАНЕНИЕ) ==========================
local function EncodeColors(cfg)
	local out = {}
	for k, v in pairs(cfg) do
		if typeof(v) == "Color3" then
			out[k] = { _col = true, r = v.R, g = v.G, b = v.B }
		else
			out[k] = v
		end
	end
	return out
end

local function DecodeColors(t)
	local out = {}
	for k, v in pairs(t) do
		if type(v) == "table" and v._col then
			out[k] = Color3.new(v.r, v.g, v.b)
		else
			out[k] = v
		end
	end
	return out
end

local CFG_PREFIX = "VDHub_config_slot_"

local function SaveSlot(slot)
	if not writefile then Notify("writefile не поддерживается", 3) return end
	local payload = HttpService:JSONEncode(EncodeColors(Config))
	writefile(CFG_PREFIX .. slot .. ".json", payload)
	Notify("Конфиг «" .. slot .. "» сохранён!", 3)
end

local function LoadSlot(slot)
	if readfile and isfile and isfile(CFG_PREFIX .. slot .. ".json") then
		local ok, dec = pcall(function()
			return HttpService:JSONDecode(readfile(CFG_PREFIX .. slot .. ".json"))
		end)
		if ok and type(dec) == "table" then
			for k, v in pairs(DecodeColors(dec)) do
				Config[k] = v
			end
			RecalcESP(); ApplyVisuals(); RefreshOwnFX()
			Notify("Конфиг «" .. slot .. "» загружен!", 3)
			return
		end
	end
	Notify("Слот «" .. slot .. "» пуст", 3)
end

local function DeleteSlot(slot)
	if writefile and isfile and isfile(CFG_PREFIX .. slot .. ".json") then
		pcall(function() delfile(CFG_PREFIX .. slot .. ".json") end)
		Notify("Слот «" .. slot .. "» удалён", 3)
	end
end

-- ==================== [17] ИНТЕРФЕЙС =====================================
local L = Config.MobileLayout and "M" or "D"
local ROW_H  = L == "M" and 44 or 34
local PAD    = L == "M" and 12 or 10
local FS     = L == "M" and 15 or 13

local Gui = Mk("ScreenGui", { Name = "VDH_UI", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling },
	LocalPlayer:FindFirstChild("PlayerGui") or game:GetService("CoreGui"))

-- повторный прогон темы по элементам
local function RebuildThemeBindings() ApplyTheme(Config.UITheme) end

local Pages, TabButtons = {}, {}

local vp = Camera.ViewportSize
local winW = L == "M" and math.clamp(vp.X * 0.92, 290, 460) or 540
local winH = L == "M" and math.clamp(vp.Y * 0.62, 320, 540) or 400

local Window = Mk("Frame", {
	Size = UDim2.fromOffset(winW, winH),
	Position = UDim2.new(0.5, -winW / 2, 0.5, -winH / 2),
	BackgroundColor3 = Theme and Theme.bg or Color3.fromRGB(14, 14, 20),
	BorderSizePixel = 0, Active = true, Draggable = true, Visible = false,
}, Gui)
Bind(Window, "bg"); Corn(10, Window)
Mk("UIStroke", { Color = Color3.fromRGB(50, 50, 62), Thickness = 1 }, Window)

local Header = Mk("Frame", {
	Size = UDim2.new(1, 0, 0, L == "M" and 42 or 38),
	BackgroundColor3 = Color3.fromRGB(20, 20, 28), BorderSizePixel = 0,
}, Window)
Bind(Header, "panel"); Corn(10, Header)

Mk("TextLabel", {
	Size = UDim2.new(1, -20, 1, 0), Position = UDim2.new(0, 12, 0, 0),
	BackgroundTransparency = 1, Text = "Violence District Hub — Universal",
	TextColor3 = Color3.fromRGB(240, 240, 248), Font = Enum.Font.GothamBold,
	TextSize = L == "M" and 14 or 13, TextXAlignment = Enum.TextXAlignment.Left,
}, Header)
local hl = Header:FindFirstChildWhichIsA("TextLabel")
if hl then Bind(hl, "text") end

Mk("TextLabel", {
	Size = UDim2.new(0, 90, 1, 0), Position = UDim2.new(1, -96, 0, 0),
	BackgroundTransparency = 1, Text = L == "M" and "шарик ☰" or "Right Shift",
	TextColor3 = Color3.fromRGB(140, 145, 165), Font = Enum.Font.Gotham,
	TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
}, Header)
local hh = Header:FindFirstChild("TextLabel")
-- (второй лейбл с подсказкой не тематизируем — приглушённый)

-- Область контента
local Body = Mk("Frame", {
	Position = UDim2.new(0, 0, 0, Header.Size.Y.Offset),
	Size = UDim2.new(1, 0, 1, -Header.Size.Y.Offset),
	BackgroundColor3 = Color3.fromRGB(21, 21, 27), BorderSizePixel = 0,
}, Window)
Bind(Body, "bg"); Corn(10, Body)

local TabStrip, SidePanel
if L == "M" then
	TabStrip = Mk("ScrollingFrame", {
		Size = UDim2.new(1, 0, 0, 42), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 0, AutomaticCanvasSize = Enum.AutomaticSize.X,
		CanvasSize = UDim2.fromOffset(0, 0), ScrollingDirection = Enum.ScrollingDirection.X,
	}, Body)
	Mk("UIListLayout", { Padding = UDim.new(0, 6), FillDirection = Enum.FillDirection.Horizontal,
		SortOrder = Enum.SortOrder.LayoutOrder }, TabStrip)
	Mk("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 8) }, TabStrip)
else
	SidePanel = Mk("Frame", {
		Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 138, 1, -16),
		BackgroundColor3 = Color3.fromRGB(24, 24, 31), BorderSizePixel = 0,
	}, Body)
	Bind(SidePanel, "panel"); Corn(8, SidePanel)
	Mk("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, SidePanel)
	Mk("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, SidePanel)
end

local PageHost = Mk("Frame", {
	Position = L == "M" and UDim2.new(0, 0, 0, 48) or UDim2.new(0, 154, 0, 8),
	Size = L == "M" and UDim2.new(1, 0, 1, -48) or UDim2.new(1, -162, 1, -16),
	BackgroundTransparency = 1,
}, Body)

local counters = {}
local function NX(page)
	counters[page] = (counters[page] or 0) + 1
	return counters[page]
end

local function SelectTab(name)
	for tab, page in pairs(Pages) do page.Visible = (tab == name) end
	for tab, bd in pairs(TabButtons) do
		local on = tab == name
		if L == "M" then
			bd.btn.BackgroundColor3 = on and (Theme and Theme.accent or Color3.fromRGB(0, 170, 255)) or (Theme and Theme.card)
			bd.lbl.TextColor3 = on and Color3.fromRGB(255, 255, 255) or (Theme and Theme.text)
		else
			bd.btn.BackgroundColor3 = on and (Theme and Theme.card) or (Theme and Theme.panel)
			bd.lbl.TextColor3 = on and (Theme and Theme.accent) or (Theme and Theme.text)
		end
	end
end

local function AddTab(title, orderIdx)
	local btn
	if L == "M" then
		btn = Mk("TextButton", {
			Size = UDim2.fromOffset(math.max(#title * 10 + 30, 82), 30),
			BackgroundColor3 = Color3.fromRGB(30, 30, 40), Text = "", AutoButtonColor = false,
			LayoutOrder = orderIdx,
		}, TabStrip)
	else
		btn = Mk("TextButton", {
			Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Color3.fromRGB(28, 28, 36),
			Text = "", AutoButtonColor = false, LayoutOrder = orderIdx,
		}, SidePanel)
	end
	Corn(L == "M" and 14 or 6, btn)
	local lbl = Mk("TextLabel", {
		Size = UDim2.new(1, -10, 1, 0), Position = UDim2.new(0, 8, 0, 0),
		BackgroundTransparency = 1, Text = title,
		TextColor3 = Color3.fromRGB(225, 225, 235), Font = Enum.Font.GothamMedium,
		TextSize = L == "M" and 13 or 12, TextXAlignment = Enum.TextXAlignment.Center,
	}, btn)
	local page = Mk("ScrollingFrame", {
		Size = UDim2.new(1, -14, 1, -14), Position = UDim2.new(0, 7, 0, 7),
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 4,
		Visible = false, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0),
	}, PageHost)
	Mk("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	Mk("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8) }, page)
	Pages[title] = page
	TabButtons[title] = { btn = btn, lbl = lbl }
	btn.MouseButton1Click:Connect(function() SelectTab(title) end)
	return page
end

-- --- фабрики элементов ---
local function Sec(page, t)
	Mk("TextLabel", {
		Size = UDim2.new(1, -4, 0, 20), BackgroundTransparency = 1,
		Text = string.upper(t), TextColor3 = Color3.fromRGB(150, 152, 168),
		Font = Enum.Font.GothamBold, TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NX(page),
	}, page)
end

local function Card(page, h)
	local c = Mk("Frame", {
		Size = UDim2.new(1, -4, 0, h), BackgroundColor3 = Color3.fromRGB(30, 30, 38),
		BorderSizePixel = 0, LayoutOrder = NX(page),
	}, page)
	Bind(c, "card"); Corn(8, c)
	local st = Mk("UIStroke", { Color = Color3.fromRGB(52, 52, 64), Thickness = 1, Transparency = 0.4 }, c)
	Bind(st, "stroke")
	return c
end

local function Tgl(page, label, desc, def, cb)
	local c = Card(page, L == "M" and 52 or (desc and 44 or 34))
	local state = def
	Mk("TextLabel", {
		Size = UDim2.new(1, -74, 0, 18), Position = UDim2.new(0, PAD, 0, desc and 6 or 8),
		BackgroundTransparency = 1, Text = label,
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = FS, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	if desc then
		Mk("TextLabel", {
			Size = UDim2.new(1, -74, 0, 14), Position = UDim2.new(0, PAD, 0, 24),
			BackgroundTransparency = 1, Text = desc, TextColor3 = Color3.fromRGB(150, 152, 168),
			Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
		}, c)
	end
	local swW = L == "M" and 46 or 38
	local sw = Mk("TextButton", {
		Size = UDim2.fromOffset(swW, L == "M" and 24 or 20),
		Position = UDim2.new(1, -(swW + PAD), 0.5, -(L == "M" and 12 or 10)),
		BackgroundColor3 = state and Color3.fromRGB(0, 170, 255) or Color3.fromRGB(66, 66, 78),
		Text = "", AutoButtonColor = false,
	}, c)
	Bind(sw, state and "accent" or nil); Corn(12, sw)
	local kn = Mk("Frame", {
		Size = UDim2.fromOffset(L == "M" and 18 or 14, L == "M" and 18 or 14),
		Position = state and UDim2.new(1, -(L == "M" and 21 or 17), 0.5, -(L == "M" and 9 or 7))
			or UDim2.new(0, 3, 0.5, -(L == "M" and 9 or 7)),
		BackgroundColor3 = Color3.fromRGB(238, 238, 244), BorderSizePixel = 0,
	}, sw)
	Corn(10, kn)
	sw.MouseButton1Click:Connect(function()
		state = not state
		TweenService:Create(sw, TweenInfo.new(0.15), {
			BackgroundColor3 = state and (Theme and Theme.accent) or Color3.fromRGB(66, 66, 78)
		}):Play()
		TweenService:Create(kn, TweenInfo.new(0.15), {
			Position = state and UDim2.new(1, -(L == "M" and 21 or 17), 0.5, -(L == "M" and 9 or 7))
				or UDim2.new(0, 3, 0.5, -(L == "M" and 9 or 7))
		}):Play()
		pcall(cb, state)
	end)
end

local function Slider(page, label, mn, mx, sv, suf, cb)
	local c = Card(page, L == "M" and 58 or 50)
	local cur = sv
	Mk("TextLabel", {
		Size = UDim2.new(1, -92, 0, 18), Position = UDim2.new(0, PAD, 0, 5),
		BackgroundTransparency = 1, Text = label,
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = L == "M" and 14 or 12, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	local vl = Mk("TextLabel", {
		Size = UDim2.new(0, 76, 0, 18), Position = UDim2.new(1, -(76 + PAD), 0, 5),
		BackgroundTransparency = 1, Text = tostring(sv) .. (suf or ""),
		TextColor3 = Color3.fromRGB(0, 170, 255), Font = Enum.Font.GothamBold,
		TextSize = L == "M" and 14 or 12, TextXAlignment = Enum.TextXAlignment.Right,
	}, c)
	Bind(vl, "accent_text")
	local tr = Mk("Frame", {
		Size = UDim2.new(1, -PAD * 2, 0, L == "M" and 8 or 5),
		Position = UDim2.new(0, PAD, 0, L == "M" and 36 or 32),
		BackgroundColor3 = Color3.fromRGB(64, 64, 76), BorderSizePixel = 0,
	}, c)
	Corn(4, tr)
	local fl = Mk("Frame", {
		Size = UDim2.new((sv - mn) / (mx - mn), 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(0, 170, 255), BorderSizePixel = 0,
	}, tr)
	Bind(fl, "accent"); Corn(4, fl)
	local dragging = false
	local function upd(x)
		local rel = math.clamp(x - tr.AbsolutePosition.X, 0, tr.AbsoluteSize.X)
		local r = rel / math.max(tr.AbsoluteSize.X, 1)
		cur = math.floor(mn + (mx - mn) * r + 0.5)
		fl.Size = UDim2.new(r, 0, 1, 0)
		vl.Text = tostring(cur) .. (suf or "")
		pcall(cb, cur)
	end
	tr.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true; upd(i.Position.X)
		end
	end)
	UserInput.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			upd(i.Position.X)
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function DD(page, label, opts, sv, cb)
	local closedH = L == "M" and 66 or 56
	local c = Card(page, closedH)
	local open = false
	local idx = 1
	for i, v in ipairs(opts) do if v == sv then idx = i break end end
	Mk("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, PAD, 0, 5),
		BackgroundTransparency = 1, Text = label,
		TextColor3 = Color3.fromRGB(150, 152, 168), Font = Enum.Font.Gotham,
		TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	local headH = L == "M" and 32 or 26
	local head = Mk("TextButton", {
		Size = UDim2.new(1, -PAD * 2, 0, headH),
		Position = UDim2.new(0, PAD, 0, closedH - headH - 8),
		BackgroundColor3 = Color3.fromRGB(38, 38, 48), Text = "", AutoButtonColor = false,
	}, c)
	Corn(6, head)
	local hl2 = Mk("TextLabel", {
		Size = UDim2.new(1, -30, 1, 0), Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1, Text = opts[idx],
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = L == "M" and 14 or 12, TextXAlignment = Enum.TextXAlignment.Left,
	}, head)
	Mk("TextLabel", {
		Size = UDim2.new(0, 20, 1, 0), Position = UDim2.new(1, -24, 0, 0),
		BackgroundTransparency = 1, Text = "▾", TextColor3 = Color3.fromRGB(140, 142, 158),
		Font = Enum.Font.GothamBold, TextSize = 12,
	}, head)
	local listH = #opts * (L == "M" and 32 or 26)
	local list = Mk("ScrollingFrame", {
		Size = UDim2.new(1, -PAD * 2, 0, listH),
		Position = UDim2.new(0, PAD, 0, closedH + 2),
		BackgroundColor3 = Color3.fromRGB(38, 38, 48), BorderSizePixel = 0, Visible = false,
		ScrollBarThickness = 3, AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.fromOffset(0, 0), ZIndex = 5,
	}, c)
	Corn(6, list)
	Mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)
	for i, opt in ipairs(opts) do
		local ob = Mk("TextButton", {
			Size = UDim2.new(1, -8, 0, L == "M" and 30 or 24), BackgroundColor3 = Color3.fromRGB(30, 30, 38),
			Text = "  " .. opt, TextColor3 = Color3.fromRGB(225, 225, 235), Font = Enum.Font.Gotham,
			TextSize = L == "M" and 14 or 12, TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false, ZIndex = 6, LayoutOrder = i,
		}, list)
		Corn(5, ob)
		ob.MouseButton1Click:Connect(function()
			hl2.Text = opt; list.Visible = false; open = false
			c.Size = UDim2.new(1, -4, 0, closedH)
			pcall(cb, opt)
		end)
	end
	head.MouseButton1Click:Connect(function()
		open = not open
		list.Visible = open
		c.Size = UDim2.new(1, -4, 0, open and (closedH + listH + 8) or closedH)
	end)
end

local function Btn(page, label, cb)
	local c = Card(page, L == "M" and 44 or 34)
	local b = Mk("TextButton", {
		Size = UDim2.new(1, -PAD * 2, 1, -10), Position = UDim2.new(0, PAD, 0, 5),
		BackgroundColor3 = Color3.fromRGB(38, 38, 48), Text = label,
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = L == "M" and 14 or 12, AutoButtonColor = false,
	}, c)
	Corn(6, b)
	b.MouseEnter:Connect(function() b.BackgroundColor3 = Color3.fromRGB(48, 48, 60) end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = Color3.fromRGB(38, 38, 48) end)
	b.MouseButton1Click:Connect(function() pcall(cb) end)
end

-- Кнопка выбора цвета: перебирает палитру по клику
local PALETTE = {
	Color3.fromRGB(255, 70, 70), Color3.fromRGB(255, 160, 40), Color3.fromRGB(255, 220, 60),
	Color3.fromRGB(80, 230, 100), Color3.fromRGB(60, 200, 255), Color3.fromRGB(120, 120, 255),
	Color3.fromRGB(200, 130, 255), Color3.fromRGB(255, 255, 255),
}
local function ColorPick(page, label, get, set)
	local c = Card(page, L == "M" and 46 or 38)
	Mk("TextLabel", {
		Size = UDim2.new(1, -70, 1, 0), Position = UDim2.new(0, PAD, 0, 0),
		BackgroundTransparency = 1, Text = label,
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = L == "M" and 14 or 12, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	local chip = Mk("TextButton", {
		Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -(56 + PAD), 0.5, -12),
		BackgroundColor3 = get(), Text = "", AutoButtonColor = false, BorderSizePixel = 0,
	}, c)
	Corn(6, chip)
	local idx = 1
	for i, cc in ipairs(PALETTE) do
		if cc == get() then idx = i break end
	end
	chip.MouseButton1Click:Connect(function()
		idx = (idx % #PALETTE) + 1
		chip.BackgroundColor3 = PALETTE[idx]
		set(PALETTE[idx])
		RecalcESP()
	end)
end

local function Para(page, t, body)
	local c = Card(page, L == "M" and 88 or 74)
	Mk("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16), Position = UDim2.new(0, PAD, 0, 6),
		BackgroundTransparency = 1, Text = t,
		TextColor3 = Color3.fromRGB(90, 160, 255), Font = Enum.Font.GothamBold,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	}, c)
	Mk("TextLabel", {
		Size = UDim2.new(1, -PAD * 2, 0, L == "M" and 60 or 46), Position = UDim2.new(0, PAD, 0, 22),
		BackgroundTransparency = 1, Text = body, TextColor3 = Color3.fromRGB(150, 152, 168),
		Font = Enum.Font.Gotham, TextSize = 11, TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	}, c)
end

-- --- ТАБЫ ---
local TГлавная  = AddTab("Главная", 1)
local TБой      = AddTab("Бой", 2)
local TИгроки   = AddTab("Игроки", 3)
local TМир      = AddTab("Мир", 4)
local TВизуал   = AddTab("Визуал", 5)
local TЭффекты  = AddTab("Эффекты", 6)
local TТемы     = AddTab("Темы", 7)
local TКонфиги  = AddTab("Конфиги", 8)
local TИнфо     = AddTab("Инфо", 9)

RecalcESP()
local function ECB(fn) return function(v) fn(v) RecalcESP() end end

-- ГЛАВНАЯ
Para(TГлавная, "Добро пожаловать!",
	"Все функции выключены по умолчанию — включайте нужные в табах." ..
	"\n• Бой — два авто-парри (реактивный + проактивный)" ..
	"\n• Игроки — ESP киллера / выживших, скелеты" ..
	"\n• Мир — генераторы (цвет = состояние), ворота, лут" ..
	"\n• Визуал — яркость, небо, FOV • Эффекты — шапка, аура" ..
	"\n\n" .. (L == "M" and "Меню: шарик «VD» на экране." or "Меню: Right Shift."))

Sec(TГлавная, "Состояние")
Para(TГлавная, "Как пользоваться парри",
	"ВЕРСИЯ 1 (реактивный): срабатывает на сам замах/удар убийцы в радиусе 3–5 м. " ..
	"Для Hidden, Veil, Рыцаря и Butcher — расширенный режим: ловит финты и летящие снаряды " ..
	"(копья Veil, цепь Butcher).\nВЕРСИЯ 2 (проактивный): держит готовность, когда киллер близко." ..
	"\nОкно парри в игре — 0.8 сек, оглушение киллера — 4 сек.")

-- БОЙ
Sec(TБой, "Парри №1 — Реактивный")
Tgl(TБой, "Включить реактивный", "Реагирует на замах/снаряд киллера", Config.ReactiveParry,
	function(v) Config.ReactiveParry = v end)
Tgl(TБой, "Умный режим (Hidden / Veil / Рыцарь / Butcher)", "Ловит финты и летящие копья/цепи",
	Config.ReactSmartKillers, function(v) Config.ReactSmartKillers = v end)
Slider(TБой, "Радиус реакции", 3, 5, Config.ReactRadius, " м", function(v) Config.ReactRadius = v end)

Sec(TБой, "Парри №2 — Проактивный")
Tgl(TБой, "Включить проактивный", "Стойка, когда киллер близко", Config.ProactiveParry,
	function(v) Config.ProactiveParry = v end)
Slider(TБой, "Радиус готовности", 5, 25, Config.ProactRadius, " м", function(v) Config.ProactRadius = v end)
Slider(TБой, "Задержка активации", 0, 15, math.floor(Config.ParryHoldDelay * 100), " мс",
	function(v) Config.ParryHoldDelay = v / 100 end)

Sec(TБой, "Быстрое перепрыгивание")
Tgl(TБой, "Fast Vault (всегда)", "Ускоряет прыжки через окна", Config.FastVault,
	function(v) Config.FastVault = v end)
Slider(TБой, "Множитель скорости", 1, 3, Config.VaultMult, "x", function(v) Config.VaultMult = v end)

-- ИГРОКИ
Sec(TИгроки, "ESP Киллера")
Tgl(TИгроки, "Включить ESP киллера", nil, Config.KillerESP, ECB(function(v) Config.KillerESP = v end))
Tgl(TИгроки, "Коробка", nil, Config.KillerBox, ECB(function(v) Config.KillerBox = v end))
Tgl(TИгроки, "Подсветка сквозь стены", nil, Config.KillerChams, ECB(function(v) Config.KillerChams = v end))
Tgl(TИгроки, "Имя", nil, Config.KillerName, ECB(function(v) Config.KillerName = v end))
Tgl(TИгроки, "Дистанция", nil, Config.KillerDist, ECB(function(v) Config.KillerDist = v end))
Tgl(TИгроки, "Трейс", nil, Config.KillerTrace, ECB(function(v) Config.KillerTrace = v end))
Tgl(TИгроки, "Скелет", "Рисует кости киллера", Config.KillerSkell, ECB(function(v) Config.KillerSkell = v end))
ColorPick(TИгроки, "Цвет киллера", function() return Config.KillerColor end,
	function(v) Config.KillerColor = v end)

Sec(TИгроки, "Свечение киллера")
Tgl(TИгроки, "Красное свечение (радиус)", "Highlight + источник света", Config.KillerGlow,
	function(v) Config.KillerGlow = v RecalcESP() end)
Slider(TИгроки, "Радиус свечения", 4, 30, Config.GlowRadius, " м", function(v) Config.GlowRadius = v end)

Sec(TИгроки, "Предупреждение")
Tgl(TИгроки, "Уведомлять о близости", nil, Config.AlertNear, function(v) Config.AlertNear = v end)
Slider(TИгроки, "Дистанция уведомления", 5, 50, Config.AlertDist, " м", function(v) Config.AlertDist = v end)

Sec(TИгроки, "ESP Выживших")
Tgl(TИгроки, "Включить ESP выживших", nil, Config.SurvivorESP, ECB(function(v) Config.SurvivorESP = v end))
Tgl(TИгроки, "Коробка", nil, Config.SurvBox, ECB(function(v) Config.SurvBox = v end))
Tgl(TИгроки, "Имя", nil, Config.SurvName, ECB(function(v) Config.SurvName = v end))
Tgl(TИгроки, "Дистанция", nil, Config.SurvDist, ECB(function(v) Config.SurvDist = v end))
Tgl(TИгроки, "Трейс", nil, Config.SurvTrace, ECB(function(v) Config.SurvTrace = v end))
Tgl(TИгроки, "Скелет", nil, Config.SurvSkell, ECB(function(v) Config.SurvSkell = v end))
ColorPick(TИгроки, "Цвет выживших", function() return Config.SurvivorColor end,
	function(v) Config.SurvivorColor = v end)

Sec(TИгроки, "ESP Ботов и Зомби")
Tgl(TИгроки, "Включить ESP ботов", "NPC, боты и зомби в мире", Config.BotESP, ECB(function(v) Config.BotESP = v end))
Tgl(TИгроки, "Коробка", nil, Config.BotBox, ECB(function(v) Config.BotBox = v end))
Tgl(TИгроки, "Имя (БОТ / ЗОМБИ)", nil, Config.BotName, ECB(function(v) Config.BotName = v end))
Tgl(TИгроки, "Дистанция", nil, Config.BotDist, ECB(function(v) Config.BotDist = v end))
Tgl(TИгроки, "Скелет", nil, Config.BotSkell, ECB(function(v) Config.BotSkell = v end))
ColorPick(TИгроки, "Цвет ботов", function() return Config.BotColor end, function(v) Config.BotColor = v end)
ColorPick(TИгроки, "Цвет зомби", function() return Config.ZombieColor end, function(v) Config.ZombieColor = v end)

Sec(TИгроки, "Передвижение")
Tgl(TИгроки, "Своя скорость", nil, Config.UseWS, function(v) Config.UseWS = v end)
Slider(TИгроки, "Walk Speed", 8, 60, Config.WS, "", function(v) Config.WS = v end)
Tgl(TИгроки, "Свои прыжки", nil, Config.UseJP, function(v) Config.UseJP = v end)
Slider(TИгроки, "Jump Power", 20, 150, Config.JP, "", function(v) Config.JP = v end)

-- МИР
Sec(TМир, "Генераторы")
Tgl(TМир, "ESP генераторов", nil, Config.GenESP, ECB(function(v) Config.GenESP = v end))
Tgl(TМир, "Полоска прогресса", "Цвет = состояние генератора", Config.GenBar, ECB(function(v) Config.GenBar = v end))
Tgl(TМир, "Проценты сверху", nil, Config.GenPercent, ECB(function(v) Config.GenPercent = v end))
Slider(TМир, "Дальность отрисовки", 100, 600, Config.GenMaxDist, " м", function(v) Config.GenMaxDist = v end)
Para(TМир, "Цвета генераторов",
	"🔴 Красный — идёт откат (упустил чек)\n🟠 Оранжевый — никто не чинит\n🟡 Жёлтый — сейчас ремонтируют\n🟢 Зелёный — починен")

Sec(TМир, "Прочее")
Tgl(TМир, "ESP выходных ворот", nil, Config.GateESP, ECB(function(v) Config.GateESP = v end))
Tgl(TМир, "ESP лута (ящики)", nil, Config.ChestESP, ECB(function(v) Config.ChestESP = v end))

-- ВИЗУАЛ
Sec(TВизуал, "Освещение")
Tgl(TВизуал, "Полная яркость", "Свет во тьме хоррор-карты", Config.FullBright, function(v) Config.FullBright = v ApplyVisuals() end)
Tgl(TВизуал, "Без тумана", nil, Config.NoFog, function(v) Config.NoFog = v ApplyVisuals() end)
Tgl(TВизуал, "Без теней", nil, Config.ShadowOff, function(v) Config.ShadowOff = v ApplyVisuals() end)
Tgl(TВизуал, "Свой FOV", nil, Config.CustomFOV, function(v) Config.CustomFOV = v ApplyVisuals() end)
Slider(TВизуал, "Угол обзора", 60, 120, Config.FOV, "", function(v)
	Config.FOV = v if Config.CustomFOV then ApplyVisuals() end end)

Sec(TВизуал, "Красивое небо")
DD(TВизуал, "Пресет неба", { "Стандарт", "Закат", "Аврора", "Глубокая ночь", "Рассвет", "Космос" },
	Config.SkyPreset, function(v)
		Config.SkyPreset = v
		if v == "Стандарт" and SavedLighting then
			Lighting.ClockTime = SavedLighting.ct
			Lighting.FogColor = SavedLighting.fogC
			local atm = Lighting:FindFirstChildOfClass("Atmosphere")
			if atm and SavedLighting.atm then atm.Density = SavedLighting.atm end
		end
		ApplyVisuals()
	end)

-- ЭФФЕКТЫ
Sec(TЭффекты, "Эффекты персонажа")
Tgl(TЭффекты, "Скелет моего персонажа", "Виден только вам", Config.MySkeleton, function(v)
	Config.MySkeleton = v RecalcESP()
end)
Tgl(TЭффекты, "Шлейф (Trail)", "След за персонажем", Config.EffectTrail, function(v)
	Config.EffectTrail = v RefreshOwnFX()
end)
Tgl(TЭффекты, "Аура (свет + блёстки)", nil, Config.EffectAura, function(v)
	Config.EffectAura = v RefreshOwnFX()
end)
Tgl(TЭффекты, "Искры над головой", nil, Config.EffectSparkle, function(v)
	Config.EffectSparkle = v RefreshOwnFX()
end)
Tgl(TЭффекты, "Шапочка", "Неоновая шляпа в цвет темы", Config.MyHat, function(v)
	Config.MyHat = v RefreshOwnFX()
end)
Para(TЭффекты, "Совет", "Эффекты перекрашиваются под активную тему на вкладке «Темы». " ..
	"Шапочка появляется в цвет акцента интерфейса.")

-- ТЕМЫ
Sec(TТемы, "Темы интерфейса")
for name, _ in pairs(THEMES) do
	Btn(TТемы, "Тема: " .. name, function()
		ApplyTheme(name)
		SelectTab("Главная")
		Notify("Тема применена: " .. name, 2)
	end)
end
Para(TТемы, "Про темы", "Тема мгновенно перекрашивает меню, шапочку и эффекты персонажа. " ..
	"Сохраняется вместе с конфиг-слотом.")

-- КОНФИГИ
Sec(TКонфиги, "Слоты конфигов")
for slot = 1, 5 do
	local row = Card(TКонфиги, L == "M" and 44 or 34)
	local slotStr = tostring(slot)
	Mk("TextLabel", {
		Size = UDim2.new(0, 120, 1, 0), Position = UDim2.new(0, PAD, 0, 0),
		BackgroundTransparency = 1, Text = "Слот " .. slotStr,
		TextColor3 = Color3.fromRGB(228, 228, 236), Font = Enum.Font.GothamMedium,
		TextSize = FS, TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local bY = UDim2.new(0.5, -13, 0.5, -13)
	local bs = Mk("TextButton", {
		Size = UDim2.fromOffset(58, 26), Position = UDim2.new(1, -198, 0.5, -13),
		BackgroundColor3 = Color3.fromRGB(40, 70, 50), Text = "Сохран.",
		TextColor3 = Color3.fromRGB(230, 240, 230), Font = Enum.Font.Gotham,
		TextSize = 11, AutoButtonColor = false,
	}, row)
	Corn(6, bs)
	bs.MouseButton1Click:Connect(function() SaveSlot(slotStr) end)
	local bl = Mk("TextButton", {
		Size = UDim2.fromOffset(58, 26), Position = UDim2.new(1, -134, 0.5, -13),
		BackgroundColor3 = Color3.fromRGB(40, 55, 80), Text = "Загруз.",
		TextColor3 = Color3.fromRGB(225, 235, 250), Font = Enum.Font.Gotham,
		TextSize = 11, AutoButtonColor = false,
	}, row)
	Corn(6, bl)
	bl.MouseButton1Click:Connect(function() LoadSlot(slotStr) end)
	local bd = Mk("TextButton", {
		Size = UDim2.fromOffset(50, 26), Position = UDim2.new(1, -(50 + PAD + 8), 0.5, -13),
		BackgroundColor3 = Color3.fromRGB(80, 40, 45), Text = "Удал.",
		TextColor3 = Color3.fromRGB(250, 225, 228), Font = Enum.Font.Gotham,
		TextSize = 11, AutoButtonColor = false,
	}, row)
	Corn(6, bd)
	bd.MouseButton1Click:Connect(function() DeleteSlot(slotStr) end)
end

-- ИНФО
Sec(TИнфо, "Устройство")
local devInfoCard = Card(TИнфо, 118)
Mk("TextLabel", {
	Size = UDim2.new(1, -PAD * 2, 0, 108), Position = UDim2.new(0, PAD, 0, 5),
	BackgroundTransparency = 1, TextYAlignment = Enum.TextYAlignment.Top,
	Text = "Платформа: " .. DEVICE.platform ..
		"\nСенсорный ввод: " .. (DEVICE.touch and "Да" or "Нет") ..
		"\nКлавиатура: " .. (DEVICE.keyboard and "Да" or "Нет") ..
		"\nМышь: " .. (DEVICE.mouse and "Да" or "Нет") ..
		"\nГироскоп: " .. (DEVICE.gyro and "Да" or "Нет") ..
		"\nАкселерометр: " .. (DEVICE.accel and "Да" or "Нет") ..
		"\nГеймпад: " .. (DEVICE.gamepad and "Да" or "Нет") ..
		"\nВыбран интерфейс: " .. (L == "M" and "Мобильный (авто)" or "ПК (классика)"),
	TextColor3 = Color3.fromRGB(150, 152, 168), Font = Enum.Font.Gotham,
	TextSize = 12, TextWrapped = true,
}, devInfoCard)

if DEVICE.isPhone then
	Para(TИнфо, "Обнаружен телефон",
		"Мы определили смартфон и автоматически включили мобильный интерфейс: " ..
		"вкладки сверху чипами и плавающий шарик «VD». Он удобнее на маленьком экране. " ..
		"Правый Shift на телефоне недоступен — меню управляется шариком.")
elseif L == "M" then
	Para(TИнфо, "Сенсорное устройство",
		"Используется мобильный layout, т.к. найдено сенсорное управление без клавиатуры. " ..
		"Меню открывается шариком «VD».")
else
	Para(TИнфо, "ПК",
		"Классический layout: окно со вкладками слева. Открытие меню — Right Shift.")
end

Sec(TИнфо, "Прочее")
Btn(TИнфо, "Скрыть/показать меню", function() Window.Visible = not Window.Visible end)
Btn(TИнфо, "Выгрузить хаб (полная очистка)", function()
	for _, e in pairs(Drawings) do KillEntry(e) end
	Drawings = {}
	local tags = { "trail", "aura", "sparkle", "hat" }
	for _, t in ipairs(tags) do ClearFX(t) end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr.Character then UnCham(plr.Character) end
	end
	if SavedLighting then
		Lighting.Brightness = SavedLighting.br
		Lighting.Ambient = SavedLighting.am
		Lighting.OutdoorAmbient = SavedLighting.oa
		Lighting.ClockTime = SavedLighting.ct
		Lighting.FogColor = SavedLighting.fogC
		Lighting.FogEnd = SavedLighting.fogE
		Lighting.FogStart = SavedLighting.fogS
		Lighting.GlobalShadows = SavedLighting.sh
	end
	getgenv().VDH_UNI_LOADED = nil
	Gui:Destroy()
	Notify("Хаб выгружен", 3)
end)
Para(TИнфо, "VD Hub Universal", "Авто-детект устройства • русское меню • конфиг-слоты • темы\n" ..
	"Оптимизировано: кэш сканов мира и ролей каждые 1 сек.\nИспользуйте разумно.")

SelectTab("Главная")
RebuildThemeBindings()
ApplyTheme(Config.UITheme)
RefreshOwnFX()

-- ==================== [18] ШАРИК + ХОТКЕЙ ================================
local Bubble = Mk("TextButton", {
	Size = UDim2.fromOffset(52, 52),
	Position = UDim2.new(0, 18, 0.5, -26),
	BackgroundColor3 = Color3.fromRGB(0, 170, 255),
	Text = "VD", TextColor3 = Color3.fromRGB(255, 255, 255),
	Font = Enum.Font.GothamBlack, TextSize = 16,
	BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 50,
}, Gui)
Bind(Bubble, "accent")
Corn(26, Bubble)
Mk("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 1.5, Transparency = 0.5 }, Bubble)

local bDrag, bMoved, bStart = false, false, nil
Bubble.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		bDrag, bMoved, bStart = true, false, i.Position
	end
end)
UserInput.InputChanged:Connect(function(i)
	if bDrag and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local delta = i.Position - bStart
		if math.abs(delta.X) > 6 or math.abs(delta.Y) > 6 then
			bMoved = true
			local ap = Bubble.AbsolutePosition
			Bubble.Position = UDim2.fromOffset(ap.X + delta.X, ap.Y + delta.Y)
			bStart = i.Position
		end
	end
end)
UserInput.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if bDrag and not bMoved then
			Window.Visible = not Window.Visible
		end
		bDrag = false
	end
end)

UserInput.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		Window.Visible = not Window.Visible
	end
end)

-- ==================== [19] ФИНАЛ ========================================
-- конфиг по умолчанию = просто тема Неон (всё остальное выключено)
ApplyTheme(Config.UITheme)

task.defer(function()
	-- окно не открываем сами на старте — пусть игрок решает
	if DEVICE.isPhone then
		Notify("Обнаружен телефон: мобильный интерфейс готов. Тапните шарик VD.", 6)
	elseif L == "M" then
		Notify("Сенсорное устройство: мобильный интерфейс. Шарик VD = меню.", 5)
	else
		Notify("ПК-режим. Right Shift = меню. Все функции выключены.", 5)
	end
	print("[VDH] Universal готов • " .. DEVICE.platform)
end)
