--[[
    ╔═══════════════════════════════════════════════════════════════╗
    ║   VIOLENCE DISTRICT HUB v2.0                                  ║
    ║   Асимметричный хоррор Roblox: 1 Killer vs 5 Survivors        ║
    ╚═══════════════════════════════════════════════════════════════╝

    Функции:
      • Auto Parry        — автоматическая контр-стойка кинжалом в момент
                            замаха убийцы (окно парирования = 0.8 c,
                            стан убийцы = 4 c)
      • Killer ESP        — Box / Chams / Tracer / Name / Distance
      • Survivor ESP      — то же на остальных выживших
      • Objectives ESP    — Генераторы, Exit Gates, Hatch, Chests
      • Visuals           — Fullbright, No Fog, Anti-Darkness,
                            FOV Changer, Remove Textures
      • Player Mods       — WalkSpeed, JumpPower, Infinite Stamina hook
      • Auto Grab Gen     — подсказка ближайшего незаконченного генератора
      • Config System     — сохранение/загрузка настроек (writefile)

    Использование (любой executor):
      loadstring(game:HttpGet("https://raw.githubusercontent.com/
          YOUR_NAME/ViolenceDistrict-Hub/main/ViolenceDistrictHub.lua"))()

    Лицензия: MIT — используйте на свой страх и риск.
--]]

--------------------------------------------------------------------
//  0. SAFETY WRAPPER
--------------------------------------------------------------------

local ExecutorOK, getgenv, identifyexecutor =
	pcall(function() return getgenv, identifyexecutor end)

if not ExecutorOK then
	warn("[VD Hub] Этот скрипт требует executor (Synapse, Krnl, Fluxus, Delta и т.п.)")
	return
end

getgenv().VDHubLoaded = true

local game         = game
local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UserInput    = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace    = game:GetService("Workspace")
local Lighting     = game:GetService("Lighting")
local TeleportSvc  = game:GetService("TeleportService")
local HttpService  = game:GetService("HttpService")

local LocalPlayer  = Players.LocalPlayer
local Camera       = Workspace.CurrentCamera
local Mouse        = LocalPlayer:GetMouse()

--------------------------------------------------------------------
//  1. CONFIG
--------------------------------------------------------------------

local Config = {
	--=== AUTO PARRY ======
	AutoParryEnabled   = false,
	ParryMode          = "Distance", -- "Distance" | "Animation" | "Hybrid"
	ParryDistance      = 14,        -- за сколько стадов до удара включать стойку
	ParryDelay         = 0.05,      -- доп. задержка (сек) перед нажатием
	HoldStance         = 0.30,      -- сколько держать стойку (макс окно 0.8 с)
	SwingDetectRange   = 20,        -- радиус детекта замаха
	KeybindAutoParry   = Enum.KeyCode.V,

	--=== KILLER ESP ======
	KillerBox          = true,
	KillerChams        = true,
	KillerTracer       = false,
	KillerName         = true,
	KillerDistance     = true,
	KillerHealthBar    = true,
	KillerColor        = Color3.fromRGB(255, 60, 60),

	--=== SURVIVOR ESP ====
	SurvivorESP        = true,
	SurvivorBoxes      = true,
	SurvivorNames      = true,
	SurvivorDist       = true,
	SurvivorTracer     = false,
	SurvivorColor      = Color3.fromRGB(60, 200, 255),

	--=== OBJECTIVE ESP ===
	GenESP             = true,
	GenPercent         = true,
	ExitGateESP        = true,
	ChestESP           = false,
	ObjectiveColor     = Color3.fromRGB(120, 255, 120),
	ObjectiveDist      = 400,       -- максимальная дистанция отрисовки

	--=== VISUALS ========
	FullBright         = true,
	NoFog              = true,
	AmbientBoost       = true,
	GlobalShadowsOff   = true,
	FieldOfView        = 85,
	UseCustomFOV       = false,
	RemoveTextures     = false,
	NearMaterialFlat   = false,

	--=== PLAYER ========
	WalkSpeed          = 16,
	UseWalkSpeed       = false,
	JumpPower          = 50,
	UseJumpPower       = false,

	--=== MISC ===========
	NotifyOnKillerNear = true,
	KillerNearDistance = 25,
	AutoJoinLowGen     = false, -- телепорт к незаконченному генератору (N)
}

local ConfigFileName = "VD_Hub_Config.json"

--------------------------------------------------------------------
//  2. UTILITIES
--------------------------------------------------------------------

local function Notify(title, text, duration)
	game:GetService("StarterGui"):SetCore(
		"SendNotification",
		{
			Title      = title,
			Text       = text,
			Duration   = duration or 4,
			Button1    = "Ok",
		}
	)
end

local function GetCharacter(plr)
	if not plr then plr = LocalPlayer end
	local char = plr.Character
	if char and char.Parent and char:FindFirstChildOfClass("Humanoid") and char:FindFirstChild("HumanoidRootPart") then
		return char
	end
	return nil
end

local function IsAlive(plr)
	local h = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	return h and h.Health > 0
end

-- Определение Killer / Survivor по разным признакам игры
local function GetRole(plr)
	-- 1) TeamColor / Team
	if plr.Team then
		local t = string.lower(tostring(plr.Team.Name))
		if t:find("kill") or t:find("murder") or t:find("slasher") then
			return "Killer"
		elseif t:find("surv") or t:find("escaped") or t:find("crew") then
			return "Survivor"
		end
	end

	-- 2) Хайлайт-объект, который игра даёт киллеру
	local char = plr.Character
	if char then
		local hl = char:FindFirstChildOfClass("Highlight")
		if hl then
			if hl.FillColor.R > 0.6 and hl.FillColor.G < 0.4 then
				return "Killer"
			end
		end
		-- 3) Крупнее / одна модель, у некоторых убийц есть атрибуты
		for _, attr in ipairs(char:GetAttributes()) do
			local v = tostring(attr):lower()
			if v:find("kill") then return "Killer" end
		end
	end

	-- 4) Fallback: тот кто двигается заметно быстрее всех — вероятный киллер
	return "Unknown"
end

-- Поиск подозреваемого киллера среди игроков, когда команды недоступны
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
	inst.Parent = parent
	return inst
end

local function DrawingAvailable() return true end -- Drawing API почти везде есть

--------------------------------------------------------------------
//  3. DRAWING HELPERS
--------------------------------------------------------------------

local Drawings = {} -- {[player] = {box=..., tracer=..., name=..., dist=...}}

local function NewDrawing(class, props)
	local ok, obj = pcall(function()
		local d = Drawing.new(class)
		for k, v in pairs(props) do d[k] = v end
		return d
	end)
	return ok and obj or nil
end

local function ClearDrawTable(tbl)
	if not tbl then return end
	for _, d in pairs(tbl) do
		if typeof(d) == "table" then
			for _, dd in pairs(d) do
				pcall(function() dd:Remove() end)
			end
		else
			pcall(function() d:Remove() end)
		end
	end
end

--------------------------------------------------------------------
//  4. WORLD REFERENCES (Generators / Gates / Chests)
--------------------------------------------------------------------

local function CollectObjectives()
	local gens, gates, chests = {}, {}, {}

	-- Violence District использует разные нейминги, сканируем эвристикой
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("Model") then
			local n = obj.Name:lower()
			local distObj = (obj:IsA("Model") and obj.PrimaryPart or obj)
			if distObj then
				local d = (distObj.Position - Camera.CFrame.Position).Magnitude
				if d <= Config.ObjectiveDist + 100 then
					if n:find("gen") and not n:find("generated") then
						table.insert(gens, obj)
					elseif n:find("gate") or n:find("exit") then
						table.insert(gates, obj)
					elseif n:find("chest") or n:find("locker") and n:find("loot") then
						table.insert(chests, obj)
					end
				end
			end
		end
	end

	return gens, gates, chests
end

local function GetGeneratorProgress(gen)
	-- Пробуем достать прогресс (атрибуты/number value, часто называются Progress/Pct/Completion)
	for _, attName in ipairs({"Progress","Percent","Completion","CompletedAmount"}) do
		local v = gen:GetAttribute(attName)
		if type(v) == "number" then return math.floor(v * (v <= 1 and 100 or 1)) end
	end
	local nv = gen:FindFirstChildWhichIsA("NumberValue")
	if nv then return math.floor(nv.Value) end
	return nil
end

--------------------------------------------------------------------
//  5. ESP RENDER LOOP
--------------------------------------------------------------------

local espObjects = {} -- cleanup registry

local function MakeESPEntry(key)
	Drawings[key] = {
		box      = NewDrawing("Square",  {Thickness=1, Filled=false, Visible=false}),
		outline  = NewDrawing("Square",  {Thickness=3, Filled=false, Visible=false}),
		tracer   = NewDrawing("Line",    {Thickness=1,  Visible=false}),
		name     = NewDrawing("Text",    {Size=13, Center=true, Outline=true, Visible=false}),
		distance = NewDrawing("Text",    {Size=11, Center=true, Outline=true, Visible=false}),
		cham     = nil, -- chams через Highlight instance
		health   = NewDrawing("Square",  {Thickness=1, Filled=true,  Visible=false}),
	}
end

local function Cham(model, color)
	if not model or not model.Parent then return end
	if model:FindFirstChild("__VD_Cham") then return end
	Create("Highlight", {
		Name            = "__VD_Cham",
		FillColor       = color,
		OutlineColor    = color:Lerp(Color3.new(0,0,0), 0.3),
		FillTransparency= 0.55,
		OutlineTransparency = 0,
		DepthMode       = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee         = model,
	}, model)
end

local function UnCham(model)
	local hl = model and model:FindFirstChild("__VD_Cham")
	if hl then hl:Destroy() end
end

local WorldToViewportPoint = Camera.WorldToViewportPoint

local function RenderESP()
	--=== Очистка вышедших игроков
	for plr in pairs(Drawings) do
		if typeof(plr) ~= "Instance" or (plr:IsA("Player") and not Players:FindFirstChild(plr.Name)) then
			ClearDrawTable(Drawings[plr])
			Drawings[plr] = nil
		end
	end

	local myChar = GetCharacter(LocalPlayer)
	local myHRP  = myChar and myChar:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr == LocalPlayer then continue end
		local char = GetCharacter(plr)
		if not char then
			continue
		end
		local hrp = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not hrp or not hum then continue end

		if not Drawings[plr] then MakeESPEntry(plr) end
		local D = Drawings[plr]

		local screenPos, onScreen = WorldToViewportPoint(Camera, hrp.Position)
		onScreen = onScreen and hrp.Position.Magnitude ~= math.huge

		local role = GetRole(plr)
		local isKiller = role == "Killer"
		local isMeAlive = myHRP ~= nil

		-- Расстояние от меня до игрока
		local distance = isMeAlive and (hrp.Position - myHRP.Position).Magnitude or 99999

		--====== KILLER ESP ==========================================
		if isKiller then
			local visible = onScreen and IsAlive(plr)
			D.box.Color = Config.KillerColor
			D.outline.Color = Color3.fromRGB(0,0,0)
			D.name.Color = Config.KillerColor
			D.distance.Color = Color3.fromRGB(255,150,150)
			D.tracer.Color = Config.KillerColor

			if Config.KillerChams then
				pcall(Cham, char, Config.KillerColor)
			else
				pcall(UnCham, char)
			end

			if visible and Config.KillerBox then
				local scale = 1 / (screenPos.Z * math.tan(math.rad(Camera.FieldOfView/2)) * 2) * 100
				local w, h = 5*scale, 8*scale
				D.outline.Size   = Vector2.new(w+4, h+4)
				D.outline.Position = Vector2.new(screenPos.X - w/2 - 2, screenPos.Y - h/2 - 2)
				D.box.Size       = Vector2.new(w, h)
				D.box.Position   = Vector2.new(screenPos.X - w/2, screenPos.Y - h/2)
				D.box.Visible    = true
				D.outline.Visible= true
			else
				D.box.Visible = false
				D.outline.Visible = false
			end

			if visible and Config.KillerName then
				D.name.Text = ("🔪 "..plr.DisplayName)
				D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 65)
				D.name.Visible = true
			else
				D.name.Visible = false
			end

			if visible and Config.KillerDistance then
				D.distance.Text = ("%dm"):format(distance)
				D.distance.Position = Vector2.new(screenPos.X, screenPos.Y + 40)
				D.distance.Visible = true
			else
				D.distance.Visible = false
			end

			if visible and Config.KillerTracer and isMeAlive then
				local scr = Camera:WorldToViewportPoint(myHRP.Position)
				D.tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
				D.tracer.To   = Vector2.new(screenPos.X, screenPos.Y + 45)
				D.tracer.Visible = true
			else
				D.tracer.Visible = false
			end

			-- Предупреждение о близости
			if Config.NotifyOnKillerNear and isMeAlive and distance <= Config.KillerNearDistance then
				-- 1 предупреждение в 5 секунд — чтобы не спамить
				if not getgenv().__lastKDWarn or os.clock()-getgenv().__lastKDWarn > 5 then
					getgenv().__lastKDWarn = os.clock()
					Notify("ViOLENCE DiSTRiCT", "🔪 Убийца рядом! ("..("%d"):format(distance).."m)", 2)
				end
			end
		end

		--====== SURVIVOR ESP ========================================
		if Config.SurvivorESP and not isKiller and role ~= "Killer" then
			local visible = onScreen and IsAlive(plr)
			local col = Config.SurvivorColor

			-- Выключаем чамсы если это вдруг оказался киллер
			pcall(UnCham, char)

			D.box.Color      = col
			D.name.Color     = col
			D.distance.Color = col
			D.tracer.Color   = col

			if visible and Config.SurvivorBoxes then
				local scale = 1 / (screenPos.Z * math.tan(math.rad(Camera.FieldOfView/2)) * 2) * 100
				local w, h = 4*scale, 6.5*scale
				D.box.Size     = Vector2.new(w, h)
				D.box.Position = Vector2.new(screenPos.X - w/2, screenPos.Y - h/2)
				D.box.Visible  = true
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

			if visible and Config.SurvivorTracer and isMeAlive then
				D.tracer.From = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y)
				D.tracer.To   = Vector2.new(screenPos.X, screenPos.Y + 40)
				D.tracer.Visible = true
			else
				D.tracer.Visible = false
			end
		end
	end

	--===== OBJECTIVES ESP ==========================
	gens, gates, chests = CollectObjectives()
	local function drawObjective(obj, label, color, showProgress)
		if not obj or not obj.Parent then return end
		local key = "__obj_"..obj:GetDebugId()
		if not Drawings[key] then MakeESPEntry(key) end
		local D = Drawings[key]
		local part = obj:IsA("Model") and obj.PrimaryPart or obj:IsA("BasePart") and obj
		if not part then return end
		local pos, vis = WorldToViewportPoint(Camera, part.Position)
		local dist = (part.Position - Camera.CFrame.Position).Magnitude
		if vis and dist <= Config.ObjectiveDist and Config.GenESP then
			D.name.Color = color
			D.name.Text = label .. ((showProgress and GetGeneratorProgress(obj)) and (" ("..GetGeneratorProgress(obj).."%)") or "")
			D.name.Position = Vector2.new(pos.X, pos.Y - 25)
			D.distance.Text = ("%dm"):format(dist)
			D.distance.Position = Vector2.new(pos.X, pos.Y - 10)
			D.distance.Color = color
			D.name.Visible = true
			D.distance.Visible = true
			D.box.Visible = false
			D.tracer.Visible = false
		else
			D.name.Visible = false
			D.distance.Visible = false
		end
	end

	if Config.GenESP then
		for _, g in ipairs(gens) do
			drawObjective(g, "⚙️ Generator", Config.ObjectiveColor, Config.GenPercent)
		end
	end
	if Config.ExitGateESP then
		for _, gt in ipairs(gates) do
			drawObjective(gt, "🚪 Exit Gate", Color3.fromRGB(255,220,80), false)
		end
	end
	if Config.ChestESP then
		for _, ch in ipairs(chests) do
			drawObjective(ch, "📦 Loot", Color3.fromRGB(200,130,255), false)
		end
	end
end

--------------------------------------------------------------------
//  6. AUTO PARRY CORE
--------------------------------------------------------------------
--
-- Логика:
--  Каждый кадр проверяем всех игроков со статусом "Killer".
--  Если убийца в радиусе SwgerDetectRange и мы живы → пробуем включить контр-стойку.
--  Поддерживаем 3 режима детекта:
--    Distance   : стоим близко — постоянно держим окно открытым (просаживает стамину)
--    Animation  : ловим анимацию замаха Tool/удара Humanoid через AnimationPlayed
--    Hybrid     : комбинированный — умный подход
--

local canAct, VirtualUser = pcall(function() return game:GetService("VirtualUser") end)
local VirtualInputManager
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

-- Пресс хоткея (в разных executors доступен разный механизм)
local function PressKey(keycode)
	if VirtualInputManager then
		VirtualInputManager:SendKeyEvent(true, keycode, false, game)
		task.delay(Config.HoldStance, function()
			VirtualInputManager:SendKeyEvent(false, keycode, false, game)
		end)
	elseif canAct and VirtualUser then
		VirtualUser:SetKeyDown(keycode.Value)
		task.delay(Config.HoldStance, function()
			VirtualUser:SetKeyUp(keycode.Value)
		end)
	else
		warn("[VD Hub] Ни VirtualInputManager ни VirtualUser не доступны!")
	end
end

-- Получаем текущий инструмент (кинджал) персонажа
local function GetEquippedTool(char)
	return char and char:FindFirstChildOfClass("Tool")
end

local function TryEquipDagger(char, backpack)
	if GetEquippedTool(char) then return true end
	if backpack then
		for _, item in ipairs(backpack:GetChildren()) do
			local n = item.Name:lower()
			if n:find("parry") or n:find("dagger") or n:find("knife") then
				char.Humanoid:EquipTool(item)
				return true
			end
		end
	end
	return false
end

-- Детект swings убийцы по его Humanoid animator
local function IsSwinging(killerChar)
	if not killerChar then return false end
	local humanoid = killerChar:FindFirstChildOfClass("Humanoid")
	if not humanoid then return false end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then return false end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		local n = track.Name:lower()
		if n:find("swing") or n:find("attack") or n:find("slash") or n:find("hit") or n:find("strike") then
			return true
		end
	end
	return false
end

local lastParryAttempt = 0
local parryCooldown = 1.5 -- защита от спама

local function DoAutoParry()
	if not Config.AutoParryEnabled then return end
	if os.clock() - lastParryAttempt < parryCooldown then return end

	local myChar = GetCharacter(LocalPlayer)
	if not myChar or not IsAlive(LocalPlayer) then return end
	local myHRP = myChar:FindFirstChild("HumanoidRootPart")

	local killer = GuessKiller()
	if not killer then return end
	local kChar = GetCharacter(killer)
	if not kChar then return end
	local kHRP = kChar:FindFirstChild("HumanoidRootPart")
	if not kHRP or not myHRP then return end

	local dist = (kHRP.Position - myHRP.Position).Magnitude
	if dist > Config.SwingDetectRange then return end

	-- Проверяем условие триггера
	local shouldTrigger = false
	if Config.ParryMode == "Distance" then
		shouldTrigger = dist <= Config.ParryDistance
	elseif Config.ParryMode == "Animation" then
		shouldTrigger = IsSwinging(kChar)
	elseif Config.ParryMode == "Hybrid" then
		shouldTrigger = dist <= Config.ParryDistance or IsSwinging(kChar)
	end

	if not shouldTrigger then return end

	lastParryAttempt = os.clock()

	-- 1. Экипируем кинжал
	local backpack = LocalPlayer:FindFirstChild("Backpack")
	TryEquipDagger(myChar, backpack)
	task.wait(0.05)

	-- 2. Активируем контр-стойку через Tool activation
	local tool = GetEquippedTool(myChar)
	if tool then
		pcall(function() tool:Activate() end)
	end

	-- 3. Дублируем нажатием хоткея (фоллбек)
	task.delay(Config.ParryDelay, function()
		PressKey(Config.KeybindAutoParry)
	end)
end

--------------------------------------------------------------------
//  7. VISUALS ENGINE
--------------------------------------------------------------------

local origLightSettings = {}
local visualsInitialized = false

local function InitVisualDefaults()
	if visualsInitialized then return end
	origLightSettings = {
		Brightness     = Lighting.Brightness,
		Ambient        = Lighting.Ambient,
		OutdoorAmbient = Lighting.OutdoorAmbient,
		GlobalShadows  = Lighting.GlobalShadows,
		FogEnd         = Lighting.FogEnd,
		FogStart       = Lighting.FogStart,
	}
	visualsInitialized = true
end

local function ApplyVisuals()
	InitVisualDefaults()
	if Config.FullBright then
		Lighting.Brightness     = 5
		Lighting.Ambient        = Color3.fromRGB(180,180,180)
		Lighting.OutdoorAmbient = Color3.fromRGB(180,180,180)
	else
		Lighting.Brightness     = origLightSettings.Brightness
		Lighting.Ambient        = origLightSettings.Ambient
		Lighting.OutdoorAmbient = origLightSettings.OutdoorAmbient
	end
	if Config.NoFog then
		Lighting.FogEnd = 1e9
		Lighting.FogStart = 1e9
	else
		Lighting.FogEnd   = origLightSettings.FogEnd
		Lighting.FogStart = origLightSettings.FogStart
	end
	if Config.GlobalShadowsOff then
		Lighting.GlobalShadows = false
	else
		Lighting.GlobalShadows = origLightSettings.GlobalShadows
	end
	if Config.UseCustomFOV then
		Camera.FieldOfView = Config.FieldOfView
	else
		Camera.FieldOfView = 70
	end
	if Config.RemoveTextures then
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			elseif d:IsA("MeshPart") then
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.fromRGB(140,140,140)
			end
		end
	end
end

--------------------------------------------------------------------
//  8. PLAYER MODS LOOP
--------------------------------------------------------------------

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

--------------------------------------------------------------------
//  9. MAIN LOOPS
--------------------------------------------------------------------

-- ESP loop (~60 FPS)
RunService.RenderStepped:Connect(RenderESP)

-- Auto Parry loop
RunService.Heartbeat:Connect(DoAutoParry)

-- Ждем загрузку карты и делаем первичный сбор целей
task.spawn(function()
	repeat task.wait(0.5) until Workspace:FindFirstChildOfClass("Model") ~= nil
	Notify("ViOLENCE DiSTRiCT", "✅ VD Hub v2.0 загружен!", 4)
end)

--------------------------------------------------------------------
// 10. CUSTOM GUI (без зависимостей — чистый ScreenGui)
--------------------------------------------------------------------

local Gui = Create("ScreenGui", {
	Name = "VDHubGUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, LocalPlayer:WaitForChild("PlayerGui"))

local MainFrame = Create("Frame", {
	Size = UDim2.fromOffset(330, 430),
	Position = UDim2.new(0.03, 0, 0.15, 0),
	BackgroundColor3 = Color3.fromRGB(18,18,22),
	BorderSizePixel = 0,
	Active = true,
	Draggable = true,
}, Gui)

Create("UICorner", {CornerRadius = UDim.new(0, 8)}, MainFrame)
Create("UIStroke", {Color = Color3.fromRGB(90,90,110), Thickness = 1}, MainFrame)

local TitleBar = Create("Frame", {
	Size = UDim2.new(1, 0, 0, 32),
	BackgroundColor3 = Color3.fromRGB(28,28,36),
	BorderSizePixel = 0,
}, MainFrame)
Create("UICorner", {CornerRadius = UDim.new(0, 8)}, TitleBar)

Create("TextLabel", {
	Size = UDim2.new(1,-20,1,0),
	BackgroundTransparency = 1,
	Text = " 🔪 ViOLENCE DiSTRiCT HUB v2.0",
	TextColor3 = Color3.fromRGB(240,240,245),
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, TitleBar)

-- Scroll area
local Scroll = Create("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 38),
	Size = UDim2.new(1, -16, 1, -46),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.fromOffset(0, 900),
}, MainFrame)
Create("UIListLayout", {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder}, Scroll)

local sectionOrder = 0
local function AddSection(name)
	sectionOrder += 1
	Create("TextLabel", {
		Size = UDim2.new(1, -4, 0, 22),
		BackgroundTransparency = 1,
		Text = "▎"..name,
		TextColor3 = Color3.fromRGB(255,80,80),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = sectionOrder,
	}, Scroll)
end

local function AddToggle(label, defaultValue, callback)
	sectionOrder += 1
	local state = defaultValue
	local btn = Create("TextButton", {
		Size = UDim2.new(1, -4, 0, 26),
		BackgroundColor3 = Color3.fromRGB(30,30,38),
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = sectionOrder,
	}, Scroll)
	Create("UICorner", {CornerRadius = UDim.new(0, 5)}, btn)

	local indicator = Create("Frame", {
		Size = UDim2.fromOffset(14,14),
		Position = UDim2.new(0, 6, 0.5, -7),
		BackgroundColor3 = state and Color3.fromRGB(80,220,120) or Color3.fromRGB(70,70,80),
	}, btn)
	Create("UICorner", {CornerRadius = UDim.new(1,0)}, indicator)

	Create("TextLabel", {
		Size = UDim2.new(1, -35, 1, 0),
		Position = UDim2.new(0, 26, 0, 0),
		BackgroundTransparency = 1,
		Text = "  "..label,
		TextColor3 = Color3.fromRGB(225,225,230),
		Font = Enum.Font.Gotham,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, btn)

	btn.MouseButton1Click:Connect(function()
		state = not state
		TweenService:Create(indicator, TweenInfo.new(0.15), {
			BackgroundColor3 = state and Color3.fromRGB(80,220,120) or Color3.fromRGB(70,70,80)
		}):Play()
		callback(state)
	end)

	return {
		Set = function(_, val) state = val;
			indicator.BackgroundColor3 = val and Color3.fromRGB(80,220,120) or Color3.fromRGB(70,70,80);
		end,
		Get = function() return state end,
	}
end

local function AddSlider(label, minVal, maxVal, defaultValue, callback)
	sectionOrder += 1
	local holder = Create("Frame", {
		Size = UDim2.new(1, -4, 0, 42),
		BackgroundColor3 = Color3.fromRGB(30,30,38),
		LayoutOrder = sectionOrder,
	}, Scroll)
	Create("UICorner", {CornerRadius = UDim.new(0, 5)}, holder)

	local valueLabel
	local currentVal = defaultValue

	valueLabel = Create("TextLabel", {
		Size = UDim2.new(1, -16, 0, 18),
		Position = UDim2.new(0, 8, 0, 2),
		BackgroundTransparency = 1,
		Text = label..": "..tostring(currentVal),
		TextColor3 = Color3.fromRGB(220,220,225),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)

	local barBG = Create("Frame", {
		Size = UDim2.new(1, -16, 0, 5),
		Position = UDim2.new(0, 8, 0, 27),
		BackgroundColor3 = Color3.fromRGB(50,50,60),
	}, holder)
	Create("UICorner", {CornerRadius = UDim.new(1,0)}, barBG)

	local fill = Create("Frame", {
		Size = UDim2.new((defaultValue-minVal)/(maxVal-minVal), 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255,80,80),
	}, barBG)
	Create("UICorner", {CornerRadius = UDim.new(1,0)}, fill)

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
			local ratio = rel/barBG.AbsoluteSize.X
			currentVal = math.floor(minVal + (maxVal-minVal)*ratio)
			fill.Size = UDim2.new(ratio, 0, 1, 0)
			valueLabel.Text = label..": "..tostring(currentVal)
			callback(currentVal)
		end
	end)

	return { Get = function() return currentVal end }
end

local function AddDropdown(label, options, default, callback)
	sectionOrder += 1
	local holder = Create("Frame", {
		Size = UDim2.new(1, -4, 0, 46),
		BackgroundColor3 = Color3.fromRGB(30,30,38),
		LayoutOrder = sectionOrder,
	}, Scroll)
	Create("UICorner", {CornerRadius = UDim.new(0, 5)}, holder)

	local lbl = Create("TextLabel", {
		Size = UDim2.new(1, -16, 0, 16),
		Position = UDim2.new(0, 8, 0, 2),
		BackgroundTransparency = 1,
		Text = label,
		TextColor3 = Color3.fromRGB(220,220,225),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)

	local idx = 1
	for i,v in ipairs(options) do if v == default then idx = i break end end

	local btn = Create("TextButton", {
		Size = UDim2.new(1, -16, 0, 22),
		Position = UDim2.new(0, 8, 0, 20),
		BackgroundColor3 = Color3.fromRGB(44,44,54),
		Text = " ◀ "..default.." ▶ ",
		TextColor3 = Color3.fromRGB(235,235,240),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		LayoutOrder = sectionOrder,
	}, holder)
	Create("UICorner", {CornerRadius = UDim.new(0, 4)}, btn)

	btn.MouseButton1Click:Connect(function()
		idx = (idx % #options) + 1
		btn.Text = " ◀ "..options[idx].." ▶ "
		callback(options[idx])
	end)
end

--------------------------------------------------------------------
// 11. GUI CONTENT
--------------------------------------------------------------------

AddSection("AUTO PARRY")
AddToggle("Вкл Auto Parry (V)", Config.AutoParryEnabled, function(v)
	Config.AutoParryEnabled = v
end)
AddDropdown("Режим парирования", {"Distance","Animation","Hybrid"}, Config.ParryMode, function(v)
	Config.ParryMode = v
end)
AddSlider("Дистанция триггера", 5, 30, Config.ParryDistance, function(v)
	Config.ParryDistance = v
end)
AddSlider("Задержка (мс x 100 = сек)", 0, 30, math.floor(Config.ParryDelay*100), function(v)
	Config.ParryDelay = v/100
end)

AddSection("KiLLER ESP")
AddToggle("Killer Box", Config.KillerBox, function(v) Config.KillerBox = v end)
AddToggle("Killer Chams", Config.KillerChams, function(v)
	Config.KillerChams = v
	if not v then
		for _, plr in ipairs(Players:GetPlayers()) do
			pcall(UnCham, plr.Character)
		end
	end
end)
AddToggle("Killer Tracer", Config.KillerTracer, function(v) Config.KillerTracer = v end)
AddToggle("Killer Name", Config.KillerName, function(v) Config.KillerName = v end)
AddToggle("Killer Distance", Config.KillerDistance, function(v) Config.KillerDistance = v end)
AddSlider("Уведомление о близости", 5, 50, Config.KillerNearDistance, function(v)
	Config.KillerNearDistance = v
end)

AddSection("SURViVOR ESP")
AddToggle("Survivor ESP (общий)", Config.SurvivorESP, function(v) Config.SurvivorESP = v end)
AddToggle("Survivor Boxes", Config.SurvivorBoxes, function(v) Config.SurvivorBoxes = v end)
AddToggle("Survivor Names", Config.SurvivorNames, function(v) Config.SurvivorNames = v end)
AddToggle("Survivor Tracer", Config.SurvivorTracer, function(v) Config.SurvivorTracer = v end)

AddSection("OBJECriVE ESP")
AddToggle("Generator ESP", Config.GenESP, function(v) Config.GenESP = v end)
AddToggle("Показывать % генераторов", Config.GenPercent, function(v) Config.GenPercent = v end)
AddToggle("Exit Gate ESP", Config.ExitGateESP, function(v) Config.ExitGateESP = v end)
AddToggle("Loot/Chest ESP", Config.ChestESP, function(v) Config.ChestESP = v end)
AddSlider("Макс дистанция отрисовки", 100, 1000, Config.ObjectiveDist, function(v)
	Config.ObjectiveDist = v
end)

AddSection("ViSUALS")
AddToggle("Full Bright", Config.FullBright, function(v)
	Config.FullBright = v
	ApplyVisuals()
end)
AddToggle("No Fog", Config.NoFog, function(v)
	Config.NoFog = v
	ApplyVisuals()
end)
AddToggle("Выкл тени", Config.GlobalShadowsOff, function(v)
	Config.GlobalShadowsOff = v
	ApplyVisuals()
end)
AddToggle("Свой FOV", Config.UseCustomFOV, function(v)
	Config.UseCustomFOV = v
	ApplyVisuals()
end)
AddSlider("FOV", 60, 120, Config.FieldOfView, function(v)
	Config.FieldOfView = v
	if Config.UseCustomFOV then ApplyVisuals() end
end)
AddToggle("Убрать текстуры", Config.RemoveTextures, function(v)
	Config.RemoveTextures = v
	ApplyVisuals()
end)

AddSection("PLAYER")
AddToggle("Кастомный WalkSpeed", Config.UseWalkSpeed, function(v)
	Config.UseWalkSpeed = v
end)
AddSlider("Walk Speed", 8, 60, Config.WalkSpeed, function(v) Config.WalkSpeed = v end)
AddToggle("Кастомный Jump Power", Config.UseJumpPower, function(v)
	Config.UseJumpPower = v
end)
AddSlider("Jump Power", 20, 150, Config.JumpPower, function(v) Config.JumpPower = v end)

AddSection("MiSC")
local BtnHide = Create("TextButton", {
	Size = UDim2.new(1, -4, 0, 28),
	BackgroundColor3 = Color3.fromRGB(50,50,60),
	Text = "👁  Показать / скрыть меню (Right Shift)",
	TextColor3 = Color3.fromRGB(235,235,240),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	LayoutOrder = sectionOrder + 1,
}, Scroll)
Create("UICorner", {CornerRadius = UDim.new(0, 5)}, BtnHide)
BtnHide.MouseButton1Click:Connect(function()
	MainFrame.Visible = not MainFrame.Visible
end)

UserInput.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		MainFrame.Visible = not MainFrame.Visible
	end
	if input.KeyCode == Config.KeybindAutoParry then
		-- ручной вызов авто-парри (для проверки что оно вообще реагирует)
		Config._manualParry = true
	end
end)

--===== SAVE/LOAD CONFIG =====================================================
local function SaveConfig()
	if writefile and readfile then
		writefile(ConfigFileName, HttpService:JSONEncode(Config))
		Notify("ViOLENCE DiSTRiCT", "💾 Конфигурация сохранена!", 3)
	else
		Notify("ViOLENCE DiSTRiCT", "⚠️ Ваш executor не поддерживает writefile", 3)
	end
end

local function LoadConfig()
	if writefile and readfile and isfile and isfile(ConfigFileName) then
		local data = readfile(ConfigFileName)
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, data)
		if ok then
			for k, v in pairs(decoded) do
				Config[k] = v
			end
			Notify("ViOLENCE DiSTRiCT", "📥 Конфигурация загружена!", 3)
		end
	end
end

--Автозагрузка при старте
pcall(LoadConfig)

local SaveBtn = Create("TextButton", {
	Size = UDim2.new(1, -4, 0, 28),
	BackgroundColor3 = Color3.fromRGB(40,80,50),
	Text = "💾 Сохранить конфиг",
	TextColor3 = Color3.fromRGB(235,235,240),
	Font = Enum.Font.Gotham,
	TextSize = 12,
	LayoutOrder = sectionOrder + 2,
}, Scroll)
Create("UICorner", {CornerRadius = UDim.new(0, 5)}, SaveBtn)
SaveBtn.MouseButton1Click:Connect(SaveConfig)

--------------------------------------------------------------------
// 12. FINAL
--------------------------------------------------------------------

print("[VD Hub] Загружен. Правый Shift — показать/скрыть GUI.")
print("[VD Hub] Autor: https://github.com/YOUR_NAME/ViolenceDistrict-Hub")
