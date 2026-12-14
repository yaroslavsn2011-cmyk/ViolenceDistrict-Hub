--[[
    VIOLENCE DISTRICT HUB v4 (Final)
    Asymmetric horror: 1 Killer vs 5 Survivors.

    v4 changelog:
      - Полностью новое Rayfield-подобное меню (табы, карточки, акцент)
      - ВСЕ функции выключены по умолчанию (чистый старт)
      - Оптимизация: objectives сканируются 1 раз в секунду (кэш),
        роли игроков кэшируются, ESP рисуется только когда включён,
        Drawing-объекты пересоздаются только при необходимости

    Loader:
      loadstring(game:HttpGet("<RAW url of this file>"))()
    Menu toggle: Right Shift
]]

-- ============================== [0] SANITY ==============================
if not loadstring then warn("[VDH] no loadstring - use executor") return end
if not getgenv then getgenv = setmetatable({}, {}) end
if getgenv().VDH_V4_LOADED then warn("[VDH] already loaded") return end
getgenv().VDH_V4_LOADED = true
print("[VDH] boot v4")

-- ============================== [1] SERVICES ============================
local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UserInput    = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace    = game:GetService("Workspace")
local Lighting     = game:GetService("Lighting")
local StarterGui   = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
end)

-- ============================== [2] CONFIG (ALL OFF) ====================
local Config = {
	-- Auto Parry
	AutoParryEnabled = false,
	ParryMode = "Distance",
	ParryDistance = 14,
	SwingDetectRange = 22,
	-- Killer ESP
	KillerBox = false,
	KillerChams = false,
	KillerTracer = false,
	KillerName = false,
	KillerDistance = false,
	KillerColor = Color3.fromRGB(255, 60, 60),
	NotifyOnKillerNear = false,
	KillerNearDistance = 25,
	-- Survivor ESP
	SurvivorESP = false,
	SurvivorBoxes = false,
	SurvivorNames = false,
	SurvivorDist = false,
	SurvivorTracer = false,
	SurvivorColor = Color3.fromRGB(60, 200, 255),
	-- Objectives
	GenESP = false,
	GenPercent = false,
	ExitGateESP = false,
	ChestESP = false,
	ObjectiveDist = 400,
	-- Visuals
	FullBright = false,
	NoFog = false,
	ShadowOff = false,
	UseCustomFOV = false,
	FieldOfView = 85,
	RemoveTextures = false,
	-- Player
	UseWalkSpeed = false,
	WalkSpeed = 16,
	UseJumpPower = false,
	JumpPower = 50,
}

-- ============================== [3] UTILS ===============================
local function Notify(text, dur)
	pcall(function()
		StarterGui:SetCore("SendNotification", { Title = "VD Hub", Text = text, Duration = dur or 4 })
	end)
end

local function GetCharacter(plr)
	plr = plr or LocalPlayer
	local c = plr.Character
	if c and c.Parent and c:FindFirstChildOfClass("Humanoid") and c:FindFirstChild("HumanoidRootPart") then
		return c
	end
	return nil
end

local function IsAlive(plr)
	local h = plr and plr.Character and plr.Character:FindFirstChildOfClass("Humanoid")
	return h ~= nil and h.Health > 0
end

-- ============================== [4] OPTIMIZED CACHES ====================
local RoleCache = {}          -- [player] = "Killer"/"Survivor"/"Unknown"
local ObjCache = { gens = {}, gates = {}, loot = {}, tick = 0 }

local function ComputeRole(plr)
	local team = plr.Team
	if team then
		local t = string.lower(team.Name)
		if t:find("kill") or t:find("murder") or t:find("slasher") then return "Killer" end
		if t:find("surv") or t:find("crew") or t:find("escape") then return "Survivor" end
	end
	local char = plr.Character
	if char then
		local hl = char:FindFirstChildOfClass("Highlight")
		if hl and hl.FillColor.R > 0.6 and hl.FillColor.G < 0.4 then return "Killer" end
	end
	return "Unknown"
end

-- перекэширование ролей раз в 1 сек (вместо каждого кадра)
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

local function AnchorOf(obj)
	if obj:IsA("BasePart") then return obj end
	return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
end

-- скан мира раз в 1 сек (вместо каждый кадр - главное ускорение)
task.spawn(function()
	while true do
		local gens, gates, loot = {}, {}, {}
		for _, obj in ipairs(Workspace:GetDescendants()) do
			if obj:IsA("Model") or obj:IsA("BasePart") then
				local n = string.lower(obj.Name)
				if n:find("generat") then
					table.insert(gens, obj)
				elseif n:find("gate") or n:find("exitdoor") then
					table.insert(gates, obj)
				elseif n:find("chest") or n:find("toolbox") then
					table.insert(loot, obj)
				end
			end
		end
		ObjCache.gens, ObjCache.gates, ObjCache.loot = gens, gates, loot
		ObjCache.tick = os.clock()
		task.wait(1)
	end
end)

local function GetGenProgress(gen)
	for _, name in ipairs({ "Progress", "Percent", "Completion" }) do
		local v = gen:GetAttribute(name)
		if type(v) == "number" then
			if v <= 1 then v = v * 100 end
			return math.floor(v)
		end
	end
	return nil
end

-- ============================== [5] DRAWING =============================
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

local function KillEntry(entry)
	for _, d in pairs(entry) do
		pcall(function() d:Remove() end)
	end
end

local function MakeEntry(key)
	Drawings[key] = {
		box = NewDrawing("Square", { Thickness = 1, Filled = false, Visible = false }),
		outline = NewDrawing("Square", { Thickness = 3, Filled = false, Visible = false }),
		tracer = NewDrawing("Line", { Thickness = 1, Visible = false }),
		name = NewDrawing("Text", { Size = 13, Center = true, Outline = true, Visible = false }),
		dist = NewDrawing("Text", { Size = 11, Center = true, Outline = true, Visible = false }),
	}
end

local function Cham(model, color)
	if not model or not model.Parent then return end
	if model:FindFirstChild("_VDH_cham") then return end
	pcall(function()
		local hl = Instance.new("Highlight")
		hl.Name = "_VDH_cham"
		hl.FillColor = color
		hl.OutlineColor = Color3.new(0, 0, 0)
		hl.FillTransparency = 0.55
		hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		hl.Adornee = model
		hl.Parent = model
	end)
end

local function UnCham(model)
	local hl = model and model:FindFirstChild("_VDH_cham")
	if hl then pcall(function() hl:Destroy() end) end
end

local HideVec = Vector2.new(0, 0)

-- ============================== [6] ESP LOOP ============================
local AnyESPEnabled = false
local function RecalcAnyESP()
	AnyESPEnabled = Config.KillerBox or Config.KillerName or Config.KillerDistance
		or Config.KillerTracer or Config.KillerChams
		or (Config.SurvivorESP and (Config.SurvivorBoxes or Config.SurvivorNames
			or Config.SurvivorDist or Config.SurvivorTracer))
		or Config.GenESP or Config.ExitGateESP or Config.ChestESP
end

local function RenderESP()
	if not AnyESPEnabled then return end -- главный флаг оптимизации

	local myChar = GetCharacter()
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local halfTan = math.tan(math.rad(Camera.FieldOfView / 2)) * 2
	local vpCenter = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local role = RoleCache[plr]
			if role == "Killer" or role == "Survivor" then
				local char = GetCharacter(plr)
				if char then
					local hrp = char:FindFirstChild("HumanoidRootPart")
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hrp and hum then
						if not Drawings[plr] then MakeEntry(plr) end
						local D = Drawings[plr]

						local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
						local visible = onScreen and hum.Health > 0
						local distance = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0

						if role == "Killer" then
							local col = Config.KillerColor
							if Config.KillerChams then Cham(char, col) else UnCham(char) end

							if visible and Config.KillerBox then
								local scale = 1 / (math.max(screenPos.Z, 0.1) * halfTan) * 100
								local w, h = 5 * scale, 8 * scale
								D.outline.Size = Vector2.new(w + 4, h + 4)
								D.outline.Position = Vector2.new(screenPos.X - w / 2 - 2, screenPos.Y - h / 2 - 2)
								D.box.Size = Vector2.new(w, h)
								D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
								D.box.Color = col
								D.outline.Color = Color3.new(0, 0, 0)
								D.box.Visible = true
								D.outline.Visible = true
							else
								D.box.Visible = false
								D.outline.Visible = false
							end

							if visible and Config.KillerName then
								D.name.Text = "[KILLER] " .. plr.DisplayName
								D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 62)
								D.name.Color = col
								D.name.Visible = true
							else
								D.name.Visible = false
							end

							if visible and Config.KillerDistance and myHRP then
								D.dist.Text = math.floor(distance) .. "m"
								D.dist.Position = Vector2.new(screenPos.X, screenPos.Y + 44)
								D.dist.Color = Color3.fromRGB(255, 150, 150)
								D.dist.Visible = true
							else
								D.dist.Visible = false
							end

							if visible and Config.KillerTracer and myHRP then
								D.tracer.From = vpCenter
								D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 48)
								D.tracer.Color = col
								D.tracer.Visible = true
							else
								D.tracer.Visible = false
							end

							if Config.NotifyOnKillerNear and myHRP and distance <= Config.KillerNearDistance then
								local last = getgenv().VDH_WARN or 0
								if os.clock() - last > 5 then
									getgenv().VDH_WARN = os.clock()
									Notify("Killer nearby! " .. math.floor(distance) .. "m", 2)
								end
							end

						else -- Survivor
							UnCham(char)
							local col = Config.SurvivorColor

							if visible and Config.SurvivorESP and Config.SurvivorBoxes then
								local scale = 1 / (math.max(screenPos.Z, 0.1) * halfTan) * 100
								local w, h = 4 * scale, 6.5 * scale
								D.box.Size = Vector2.new(w, h)
								D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
								D.box.Color = col
								D.box.Visible = true
							else
								D.box.Visible = false
							end

							if visible and Config.SurvivorESP and Config.SurvivorNames then
								D.name.Text = plr.DisplayName
								D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 52)
								D.name.Color = col
								D.name.Visible = true
							else
								D.name.Visible = false
							end

							if visible and Config.SurvivorESP and Config.SurvivorDist and myHRP then
								D.dist.Text = math.floor(distance) .. "m"
								D.dist.Position = Vector2.new(screenPos.X, screenPos.Y + 36)
								D.dist.Color = col
								D.dist.Visible = true
							else
								D.dist.Visible = false
							end

							if visible and Config.SurvivorESP and Config.SurvivorTracer and myHRP then
								D.tracer.From = vpCenter
								D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 40)
								D.tracer.Color = col
								D.tracer.Visible = true
							else
								D.tracer.Visible = false
							end
						end
					end
				end
			else
				-- не игрок роли - убрать временные объекты
				local e = Drawings[plr]
				if e then
					e.box.Visible = false
					e.outline.Visible = false
					e.tracer.Visible = false
					e.name.Visible = false
					e.dist.Visible = false
				end
			end
		end
	end

	-- objectives (из кэша, без GetDescendants)
	local camPos = Camera.CFrame.Position
	local function ShowObjective(obj, tag, label, color, showProg)
		local anchor = AnchorOf(obj)
		if not anchor then return end
		local pos0 = anchor.Position
		local dist = (pos0 - camPos).Magnitude
		local key = "_obj_" .. tag .. "_" .. obj:GetDebugId()
		local D = Drawings[key]
		if not D then D = MakeEntry(key); D = Drawings[key] end
		local inside = dist <= Config.ObjectiveDist
		if inside then
			local pos, vis = Camera:WorldToViewportPoint(pos0)
			if vis then
				local text = label
				if showProg then
					local p = GetGenProgress(obj)
					if p then text = text .. " (" .. p .. "%)" end
				end
				D.name.Color = color
				D.dist.Color = color
				D.name.Text = text
				D.name.Position = Vector2.new(pos.X, pos.Y - 24)
				D.dist.Text = math.floor(dist) .. "m"
				D.dist.Position = Vector2.new(pos.X, pos.Y - 10)
				D.name.Visible = true
				D.dist.Visible = true
				return
			end
		end
		D.name.Visible = false
		D.dist.Visible = false
	end

	if Config.GenESP then
		for _, g in ipairs(ObjCache.gens) do
			ShowObjective(g, "g", "GENERATOR", Color3.fromRGB(120, 255, 120), Config.GenPercent)
		end
	end
	if Config.ExitGateESP then
		for _, g in ipairs(ObjCache.gates) do
			ShowObjective(g, "x", "EXIT GATE", Color3.fromRGB(255, 220, 80), false)
		end
	end
	if Config.ChestESP then
		for _, g in ipairs(ObjCache.loot) do
			ShowObjective(g, "c", "LOOT", Color3.fromRGB(200, 130, 255), false)
		end
	end
end

RunService.RenderStepped:Connect(function()
	local ok, err = pcall(RenderESP)
	if not ok then warn("[VDH ESP] " .. tostring(err)) end
end)

-- ============================== [7] AUTO PARRY ==========================
local VirtualInputManager
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local function IsSwinging(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if not hum then return false end
	local anim = hum:FindFirstChildOfClass("Animator")
	if not anim then return false end
	for _, track in ipairs(anim:GetPlayingAnimationTracks()) do
		local n = string.lower(track.Name)
		if n:find("swing") or n:find("attack") or n:find("slash") or n:find("strike") then
			return true
		end
	end
	return false
end

local lastParry = 0

local function ParryStep()
	if not Config.AutoParryEnabled then return end
	if os.clock() - lastParry < 1.2 then return end

	local myChar = GetCharacter()
	if not myChar or not IsAlive(LocalPlayer) then return end
	local myHRP = myChar:FindFirstChild("HumanoidRootPart")

	local killer
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and RoleCache[plr] == "Killer" then killer = plr break end
	end
	if not killer then return end
	local kChar = GetCharacter(killer)
	if not kChar then return end
	local kHRP = kChar:FindFirstChild("HumanoidRootPart")
	if not kHRP then return end

	local dist = (kHRP.Position - myHRP.Position).Magnitude
	if dist > Config.SwingDetectRange then return end

	local trigger = false
	if Config.ParryMode == "Distance" then
		trigger = dist <= Config.ParryDistance
	elseif Config.ParryMode == "Animation" then
		trigger = IsSwinging(kChar)
	else
		trigger = dist <= Config.ParryDistance or IsSwinging(kChar)
	end
	if not trigger then return end

	lastParry = os.clock()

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

	task.wait(0.05)
	local tool = myChar:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
end

RunService.Heartbeat:Connect(function()
	local ok, err = pcall(ParryStep)
	if not ok then warn("[VDH Parry] " .. tostring(err)) end
end)

-- ============================== [8] VISUALS =============================
local SavedLighting = nil

local function ApplyVisuals()
	if not SavedLighting then
		SavedLighting = {
			bright = Lighting.Brightness,
			amb = Lighting.Ambient,
			out = Lighting.OutdoorAmbient,
			fogEnd = Lighting.FogEnd,
			fogStart = Lighting.FogStart,
		}
	end
	if Config.FullBright then
		Lighting.Brightness = 5
		Lighting.Ambient = Color3.fromRGB(180, 180, 180)
		Lighting.OutdoorAmbient = Color3.fromRGB(180, 180, 180)
	else
		Lighting.Brightness = SavedLighting.bright
		Lighting.Ambient = SavedLighting.amb
		Lighting.OutdoorAmbient = SavedLighting.out
	end
	if Config.NoFog then
		Lighting.FogEnd = 1e9
		Lighting.FogStart = 1e9
	else
		Lighting.FogEnd = SavedLighting.fogEnd
		Lighting.FogStart = SavedLighting.fogStart
	end
	Lighting.GlobalShadows = not Config.ShadowOff
	if Config.RemoveTextures then
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
		end
	end
end

-- player mods: легкий цикл
task.spawn(function()
	while true do
		if Config.UseWalkSpeed or Config.UseJumpPower then
			local char = GetCharacter()
			if char then
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hum then
					if Config.UseWalkSpeed then hum.WalkSpeed = Config.WalkSpeed end
					if Config.UseJumpPower then hum.JumpPower = Config.JumpPower end
				end
			end
		end
		task.wait(0.25)
	end
end)

-- ============================== [9] RAYFIELD-LIKE UI ====================
-- палитра в стиле Rayfield
local THEME = {
	bg       = Color3.fromRGB(18, 18, 22),      -- фон окна
	sidebar  = Color3.fromRGB(23, 23, 28),      -- колонка табов
	card     = Color3.fromRGB(28, 28, 34),      -- карточка элемента
	cardHover= Color3.fromRGB(34, 34, 42),
	stroke   = Color3.fromRGB(45, 45, 55),
	text     = Color3.fromRGB(230, 230, 235),
	subtext  = Color3.fromRGB(160, 160, 170),
	accent   = Color3.fromRGB(78, 136, 255),    -- фирменный синий Rayfield
	green    = Color3.fromRGB(80, 220, 120),
	gray     = Color3.fromRGB(70, 70, 80),
}

local function Create(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end

local function Corner(r, parent)
	return Create("UICorner", { CornerRadius = UDim.new(0, r) }, parent)
end

local Gui = Create("ScreenGui", { Name = "VDHub_Rayfield", ResetOnSpawn = false, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })
local guiParent = LocalPlayer:FindFirstChild("PlayerGui")
Gui.Parent = guiParent or game:GetService("CoreGui")

-- ==== WINDOW ====
local Window = Create("Frame", {
	Size = UDim2.fromOffset(520, 380),
	Position = UDim2.new(0.5, -260, 0.5, -190),
	BackgroundColor3 = THEME.bg,
	BorderSizePixel = 0,
	Active = true,
	Draggable = true,
}, Gui)
Corner(10, Window)
Create("UIStroke", { Color = THEME.stroke, Thickness = 1 }, Window)

-- topbar
local TopBar = Create("Frame", {
	Size = UDim2.new(1, 0, 0, 38),
	BackgroundColor3 = THEME.sidebar,
	BorderSizePixel = 0,
}, Window)
Corner(10, TopBar)
Create("TextLabel", {
	Size = UDim2.new(1, -60, 1, 0),
	Position = UDim2.new(0, 12, 0, 0),
	BackgroundTransparency = 1,
	Text = "Violence District Hub   v4",
	TextColor3 = THEME.text,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, TopBar)
Create("TextLabel", {
	Size = UDim2.new(0, 40, 1, 0),
	Position = UDim2.new(1, -48, 0, 0),
	BackgroundTransparency = 1,
	Text = "RShift",
	TextColor3 = THEME.subtext,
	Font = Enum.Font.Gotham,
	TextSize = 11,
	TextXAlignment = Enum.TextXAlignment.Right,
}, TopBar)

-- sidebar
local Sidebar = Create("Frame", {
	Position = UDim2.new(0, 8, 0, 46),
	Size = UDim2.new(0, 132, 1, -54),
	BackgroundColor3 = THEME.sidebar,
	BorderSizePixel = 0,
}, Window)
Corner(8, Sidebar)
Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Sidebar)
Create("UIPadding", { PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, Sidebar)

-- content
local Content = Create("Frame", {
	Position = UDim2.new(0, 148, 0, 46),
	Size = UDim2.new(1, -156, 1, -54),
	BackgroundColor3 = Color3.fromRGB(21, 21, 26),
	BorderSizePixel = 0,
}, Window)
Corner(8, Content)

local Pages = {}   -- [tabName] = scrolling frame
local TabButtons = {}
local CurrentTab = nil

local function SelectTab(name)
	CurrentTab = name
	for tab, page in pairs(Pages) do
		page.Visible = (tab == name)
	end
	for tab, btnData in pairs(TabButtons) do
		TweenService:Create(btnData.btn, TweenInfo.new(0.12), {
			BackgroundColor3 = (tab == name) and THEME.cardHover or THEME.sidebar
		}):Play()
		TweenService:Create(btnData.bar, TweenInfo.new(0.12), {
			Visible = (tab == name)
		}):Play()
		TweenService:Create(btnData.label, TweenInfo.new(0.12), {
			TextColor3 = (tab == name) and THEME.accent or THEME.text
		}):Play()
	end
end

local function AddTab(name, icon)
	order = nil
	-- кнопка в сайдбаре
	local btn = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 30),
		BackgroundColor3 = THEME.sidebar,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = #Pages + 1,
	}, Sidebar)
	Corner(6, btn)

	local bar = Create("Frame", {
		Size = UDim2.new(0, 3, 0, 18),
		Position = UDim2.new(0, 0, 0.5, -9),
		BackgroundColor3 = THEME.accent,
		BorderSizePixel = 0,
		Visible = false,
	}, btn)
	Corner(2, bar)

	local label = Create("TextLabel", {
		Size = UDim2.new(1, -16, 1, 0),
		Position = UDim2.new(0, 12, 0, 0),
		BackgroundTransparency = 1,
		Text = icon .. "  " .. name,
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, btn)

	-- страница контента
	local page = Create("ScrollingFrame", {
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.new(0, 6, 0, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		CanvasSize = UDim2.fromOffset(0, 0),
		Visible = false,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, Content)
	Create("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	Create("UIPadding", { PaddingRight = UDim.new(0, 8) }, page)

	Pages[name] = page
	TabButtons[name] = { btn = btn, bar = bar, label = label }

	btn.MouseButton1Click:Connect(function() SelectTab(name) end)
	return page
end

-- ==== ELEMENT FACTORY (Rayfield style) ====
local function Section(page, title)
	local holder = Create("Frame", {
		Size = UDim2.new(1, 0, 0, 24),
		BackgroundTransparency = 1,
		LayoutOrder = page:GetLayoutOrder() + 1,
	}, page)
	holder:SetAttribute("order", holder.LayoutOrder)
	-- правильный порядок через следующую запись списка
	return Create("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = string.upper(title),
		TextColor3 = THEME.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = nil,
	}, holder)
end

-- проще: каждая фабрика принимает page и сама назначает LayoutOrder
local layoutCounters = {}
local function NextOrder(page)
	layoutCounters[page] = (layoutCounters[page] or 0) + 1
	return layoutCounters[page]
end

local function AddSection(page, title)
	Create("TextLabel", {
		Size = UDim2.new(1, -4, 0, 20),
		BackgroundTransparency = 1,
		Text = string.upper(title),
		TextColor3 = THEME.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = NextOrder(page),
	}, page)
end

local function AddCard(page, height)
	local card = Create("Frame", {
		Size = UDim2.new(1, -4, 0, height),
		BackgroundColor3 = THEME.card,
		BorderSizePixel = 0,
		LayoutOrder = NextOrder(page),
	}, page)
	Corner(6, card)
	Create("UIStroke", { Color = THEME.stroke, Thickness = 1, Transparency = 0.4 }, card)
	return card
end

local function AddToggle(page, label, desc, default, cb)
	local card = AddCard(page, desc and 44 or 34)
	local state = default

	Create("TextLabel", {
		Size = UDim2.new(1, -64, 0, 18),
		Position = UDim2.new(0, 12, 0, desc and 6 or 8),
		BackgroundTransparency = 1,
		Text = label,
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	if desc then
		Create("TextLabel", {
			Size = UDim2.new(1, -64, 0, 14),
			Position = UDim2.new(0, 12, 0, 24),
			BackgroundTransparency = 1,
			Text = desc,
			TextColor3 = THEME.subtext,
			Font = Enum.Font.Gotham,
			TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, card)
	end

	local sw = Create("TextButton", {
		Size = UDim2.fromOffset(38, 20),
		Position = UDim2.new(1, -50, 0.5, -10),
		BackgroundColor3 = state and THEME.accent or THEME.gray,
		Text = "",
		AutoButtonColor = false,
	}, card)
	Corner(10, sw)

	local knob = Create("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7),
		BackgroundColor3 = Color3.fromRGB(235, 235, 240),
		BorderSizePixel = 0,
	}, sw)
	Corner(7, knob)

	sw.MouseButton1Click:Connect(function()
		state = not state
		TweenService:Create(sw, TweenInfo.new(0.15), {
			BackgroundColor3 = state and THEME.accent or THEME.gray
		}):Play()
		TweenService:Create(knob, TweenInfo.new(0.15), {
			Position = state and UDim2.new(1, -17, 0.5, -7) or UDim2.new(0, 3, 0.5, -7)
		}):Play()
		pcall(cb, state)
	end)
end

local function AddSlider(page, label, mn, mx, startVal, suffix, cb)
	local card = AddCard(page, 50)
	local cur = startVal

	Create("TextLabel", {
		Size = UDim2.new(1, -90, 0, 18),
		Position = UDim2.new(0, 12, 0, 5),
		BackgroundTransparency = 1,
		Text = label,
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	local valLabel = Create("TextLabel", {
		Size = UDim2.new(0, 70, 0, 18),
		Position = UDim2.new(1, -80, 0, 5),
		BackgroundTransparency = 1,
		Text = tostring(cur) .. (suffix or ""),
		TextColor3 = THEME.accent,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Right,
	}, card)

	local track = Create("Frame", {
		Size = UDim2.new(1, -24, 0, 5),
		Position = UDim2.new(0, 12, 0, 32),
		BackgroundColor3 = THEME.gray,
		BorderSizePixel = 0,
	}, card)
	Corner(3, track)

	local ratio0 = (cur - mn) / (mx - mn)
	local fill = Create("Frame", {
		Size = UDim2.new(ratio0, 0, 1, 0),
		BackgroundColor3 = THEME.accent,
		BorderSizePixel = 0,
	}, track)
	Corner(3, fill)

	local dragging = false
	local function Update(x)
		local rel = math.clamp(x - track.AbsolutePosition.X, 0, track.AbsoluteSize.X)
		local r = rel / track.AbsoluteSize.X
		cur = math.floor(mn + (mx - mn) * r + 0.5)
		fill.Size = UDim2.new(r, 0, 1, 0)
		valLabel.Text = tostring(cur) .. (suffix or "")
		pcall(cb, cur)
	end

	track.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			Update(i.Position.X)
		end
	end)
	UserInput.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			Update(i.Position.X)
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

local function AddDropdown(page, label, opts, startVal, cb)
	local card = AddCard(page, 56)
	local open = false
	local idx = 1
	for i, v in ipairs(opts) do if v == startVal then idx = i break end end

	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.new(0, 12, 0, 5),
		BackgroundTransparency = 1,
		Text = label,
		TextColor3 = THEME.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)

	local head = Create("TextButton", {
		Size = UDim2.new(1, -24, 0, 26),
		Position = UDim2.new(0, 12, 0, 24),
		BackgroundColor3 = Color3.fromRGB(36, 36, 44),
		Text = "",
		AutoButtonColor = false,
	}, card)
	Corner(6, head)

	local headLabel = Create("TextLabel", {
		Size = UDim2.new(1, -30, 1, 0),
		Position = UDim2.new(0, 10, 0, 0),
		BackgroundTransparency = 1,
		Text = opts[idx],
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, head)
	Create("TextLabel", {
		Size = UDim2.new(0, 20, 1, 0),
		Position = UDim2.new(1, -24, 0, 0),
		BackgroundTransparency = 1,
		Text = "v",
		TextColor3 = THEME.subtext,
		Font = Enum.Font.GothamBold,
		TextSize = 10,
		TextXAlignment = Enum.TextXAlignment.Center,
	}, head)

	local list = Create("Frame", {
		Size = UDim2.new(1, -24, 0, #opts * 24),
		Position = UDim2.new(0, 12, 0, 52),
		BackgroundColor3 = Color3.fromRGB(36, 36, 44),
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5,
	}, card)
	Corner(6, list)
	Create("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	for i, opt in ipairs(opts) do
		local obtn = Create("TextButton", {
			Size = UDim2.new(1, -4, 0, 22),
			BackgroundColor3 = THEME.card,
			Text = "  " .. opt,
			TextColor3 = THEME.text,
			Font = Enum.Font.Gotham,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Left,
			AutoButtonColor = false,
			ZIndex = 6,
			LayoutOrder = i,
		}, list)
		Corner(4, obtn)
		obtn.MouseButton1Click:Connect(function()
			idx = i
			headLabel.Text = opt
			list.Visible = false
			open = false
			pcall(cb, opt)
		end)
	end

	head.MouseButton1Click:Connect(function()
		open = not open
		list.Visible = open
		card.Size = UDim2.new(1, -4, 0, open and (56 + #opts * 26) or 56)
	end)
end

local function AddButton(page, label, cb)
	local card = AddCard(page, 34)
	local btn = Create("TextButton", {
		Size = UDim2.new(1, -24, 1, -10),
		Position = UDim2.new(0, 12, 0, 5),
		BackgroundColor3 = Color3.fromRGB(36, 36, 44),
		Text = label,
		TextColor3 = THEME.text,
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		AutoButtonColor = false,
	}, card)
	Corner(6, btn)
	btn.MouseEnter:Connect(function() btn.BackgroundColor3 = Color3.fromRGB(44, 44, 54) end)
	btn.MouseLeave:Connect(function() btn.BackgroundColor3 = Color3.fromRGB(36, 36, 44) end)
	btn.MouseButton1Click:Connect(function() pcall(cb) end)
end

-- helper: центрированная карточка-инфо на главной
local function AddParagraph(page, title, body)
	local card = AddCard(page, 66)
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 16),
		Position = UDim2.new(0, 12, 0, 6),
		BackgroundTransparency = 1,
		Text = title,
		TextColor3 = THEME.accent,
		Font = Enum.Font.GothamBold,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, card)
	Create("TextLabel", {
		Size = UDim2.new(1, -24, 0, 40),
		Position = UDim2.new(0, 12, 0, 22),
		BackgroundTransparency = 1,
		Text = body,
		TextColor3 = THEME.subtext,
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	}, card)
end

-- ==== TABS ====
local TabHome = AddTab("Home", "🏠")
local TabParry = AddTab("Combat", "⚔")
local TabPlayer = AddTab("Players", "👥")
local TabWorld = AddTab("World", "🗺")
local TabVis = AddTab("Visuals", "🎨")
local TabCfg = AddTab("Misc", "⚙")

RecalcAnyESP()
local function EspCallback(fn)
	return function(v)
		fn(v)
		RecalcAnyESP()
	end
end

-- ---------------- HOME ----------------
AddParagraph(TabHome, "Welcome!",
	"All features are OFF by default. Open a tab, enable what you need." ..
	"\n\n• Combat - Auto Parry (Parrying Dagger, 0.8s window)" ..
	"\n• Players - Killer & Survivor ESP" ..
	"\n• World - Generators / Exit Gates / Loot ESP" ..
	"\n• Visuals - FullBright, No Fog, FOV" ..
	"\n\nMenu toggle: Right Shift.")

AddSection(TabHome, "Status")
AddParagraph(TabHome, "Game info",
	"Asymmetric horror: 1 Killer vs 5 Survivors." ..
	"\nRepair generators (5 of 8), open exit gates, survive." ..
	"\nParry staggers the killer for 4s (cooldown ~60s).")

-- ---------------- COMBAT ----------------
AddSection(TabParry, "Auto Parry")
AddToggle(TabParry, "Enable Auto Parry", "Auto triggers dagger stance", Config.AutoParryEnabled,
	function(v) Config.AutoParryEnabled = v end)
AddDropdown(TabParry, "Detection mode", { "Distance", "Animation", "Hybrid" }, Config.ParryMode,
	function(v) Config.ParryMode = v end)
AddSlider(TabParry, "Trigger distance", 5, 30, Config.ParryDistance, "m",
	function(v) Config.ParryDistance = v end)
AddSlider(TabParry, "Detect range", 10, 40, Config.SwingDetectRange, "m",
	function(v) Config.SwingDetectRange = v end)
AddParagraph(TabParry, "How it works",
	"Distance mode: activates stance when the killer is closer than Trigger distance.\n" ..
	"Animation mode: reacts to the killer's swing animation.\n" ..
	"Hybrid: both combined. Parry window in-game is 0.8s, stagger lasts 4s.")

-- ---------------- PLAYERS ----------------
AddSection(TabPlayer, "Killer ESP")
AddToggle(TabPlayer, "Killer Box", nil, Config.KillerBox, EspCallback(function(v) Config.KillerBox = v end))
AddToggle(TabPlayer, "Killer Chams", "Highlight through walls", Config.KillerChams,
	EspCallback(function(v) Config.KillerChams = v end))
AddToggle(TabPlayer, "Killer Name", nil, Config.KillerName, EspCallback(function(v) Config.KillerName = v end))
AddToggle(TabPlayer, "Killer Distance", nil, Config.KillerDistance, EspCallback(function(v) Config.KillerDistance = v end))
AddToggle(TabPlayer, "Killer Tracer", nil, Config.KillerTracer, EspCallback(function(v) Config.KillerTracer = v end))

AddSection(TabPlayer, "Alerts")
AddToggle(TabPlayer, "Alert: killer near", "Notification when close", Config.NotifyOnKillerNear,
	function(v) Config.NotifyOnKillerNear = v end)
AddSlider(TabPlayer, "Alert distance", 5, 50, Config.KillerNearDistance, "m",
	function(v) Config.KillerNearDistance = v end)

AddSection(TabPlayer, "Survivor ESP")
AddToggle(TabPlayer, "Survivor ESP (master)", nil, Config.SurvivorESP, EspCallback(function(v) Config.SurvivorESP = v end))
AddToggle(TabPlayer, "Survivor Boxes", nil, Config.SurvivorBoxes, EspCallback(function(v) Config.SurvivorBoxes = v end))
AddToggle(TabPlayer, "Survivor Names", nil, Config.SurvivorNames, EspCallback(function(v) Config.SurvivorNames = v end))
AddToggle(TabPlayer, "Survivor Distance", nil, Config.SurvivorDist, EspCallback(function(v) Config.SurvivorDist = v end))
AddToggle(TabPlayer, "Survivor Tracer", nil, Config.SurvivorTracer, EspCallback(function(v) Config.SurvivorTracer = v end))

-- ---------------- WORLD ----------------
AddSection(TabWorld, "Objective ESP")
AddToggle(TabWorld, "Generator ESP", nil, Config.GenESP, EspCallback(function(v) Config.GenESP = v end))
AddToggle(TabWorld, "Generator Percent", "Shows repair %", Config.GenPercent,
	EspCallback(function(v) Config.GenPercent = v end))
AddToggle(TabWorld, "Exit Gate ESP", nil, Config.ExitGateESP, EspCallback(function(v) Config.ExitGateESP = v end))
AddToggle(TabWorld, "Loot ESP", nil, Config.ChestESP, EspCallback(function(v) Config.ChestESP = v end))
AddSlider(TabWorld, "Render distance", 100, 1000, Config.ObjectiveDist, "m",
	function(v) Config.ObjectiveDist = v end)

-- ---------------- VISUALS ----------------
AddSection(TabVis, "Environment")
AddToggle(TabVis, "Full Bright", "Removes darkness", Config.FullBright, function(v)
	Config.FullBright = v
	ApplyVisuals()
end)
AddToggle(TabVis, "No Fog", nil, Config.NoFog, function(v)
	Config.NoFog = v
	ApplyVisuals()
end)
AddToggle(TabVis, "No Shadows", nil, Config.ShadowOff, function(v)
	Config.ShadowOff = v
	ApplyVisuals()
end)

AddSection(TabVis, "Camera")
AddToggle(TabVis, "Custom FOV", nil, Config.UseCustomFOV, function(v)
	Config.UseCustomFOV = v
	ApplyVisuals()
end)
AddSlider(TabVis, "Field of View", 60, 120, Config.FieldOfView, "", function(v)
	Config.FieldOfView = v
	if Config.UseCustomFOV then ApplyVisuals() end
end)

AddSection(TabVis, "Cleanup")
AddToggle(TabVis, "Remove Textures", nil, Config.RemoveTextures, function(v)
	Config.RemoveTextures = v
	ApplyVisuals()
end)

-- ---------------- PLAYER MODS (in Visuals? нет - отдельный блок в Misc) ---
-- переносим speed/jump в tab Player mods под World? Лучше в Misc.

AddSection(TabPlayer, "Movement")
AddToggle(TabPlayer, "Use WalkSpeed", nil, Config.UseWalkSpeed, function(v) Config.UseWalkSpeed = v end)
AddSlider(TabPlayer, "Walk Speed", 8, 60, Config.WalkSpeed, "", function(v) Config.WalkSpeed = v end)
AddToggle(TabPlayer, "Use Jump Power", nil, Config.UseJumpPower, function(v) Config.UseJumpPower = v end)
AddSlider(TabPlayer, "Jump Power", 20, 150, Config.JumpPower, "", function(v) Config.JumpPower = v end)

-- ---------------- MISC ----------------
AddSection(TabCfg, "Window")
AddButton(TabCfg, "Toggle interface (Right Shift)", function()
	Window.Visible = not Window.Visible
end)
AddButton(TabCfg, "Unload hub (cleanup ESP)", function()
	for _, entry in pairs(Drawings) do KillEntry(entry) end
	Drawings = {}
	getgenv().VDH_V4_LOADED = nil
	Gui:Destroy()
	ApplyVisualsForce = nil
	-- восстановить свет
	if SavedLighting then
		Lighting.Brightness = SavedLighting.bright
		Lighting.Ambient = SavedLighting.amb
		Lighting.OutdoorAmbient = SavedLighting.out
		Lighting.FogEnd = SavedLighting.fogEnd
		Lighting.FogStart = SavedLighting.fogStart
		Lighting.GlobalShadows = true
	end
	Notify("Unloaded!", 3)
end)

AddSection(TabCfg, "About")
AddParagraph(TabCfg, "VD Hub v4 Final",
	"Rayfield-style UI • All features OFF by default\n" ..
	"Optimized: world scan & role detection cached every 1s,\n" ..
	"ESP renders only when something is enabled.\n" ..
	"Use responsibly.")

SelectTab("Home")

-- hotkey
UserInput.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == Enum.KeyCode.RightShift then
		Window.Visible = not Window.Visible
	end
end)

-- ============================== [10] BOOT ===============================
task.defer(function()
	Notify("VD Hub v4 loaded! All features OFF. Right Shift = menu", 5)
	print("[VDH] v4 ready - Right Shift opens GUI, Home tab shows status")
end)
