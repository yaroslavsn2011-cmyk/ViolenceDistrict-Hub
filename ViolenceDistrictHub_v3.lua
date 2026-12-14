--[[ VIOLENCE DISTRICT HUB v3 (clean build)
Asymmetric horror 1 Killer vs 5 Survivors.
Auto Parry, ESP (Killer/Survivors/Generators/Gates/Loot), Visuals, Player mods.
Loader: loadstring(game:HttpGet("<RAW url to this file>"))()
Menu toggle: Right Shift
]]

-- ============================== [0] SANITY ==============================
if not loadstring then warn("[VDH] no loadstring - use executor") return end
if not getgenv then getgenv = setmetatable({}, {}) end -- fallback
if getgenv().VDH_LOADED then warn("[VDH] already loaded") return end
getgenv().VDH_LOADED = true
print("[VDH] boot v3")

-- ============================== [1] SERVICES ============================
local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UserInput    = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Workspace    = game:GetService("Workspace")
local Lighting     = game:GetService("Lighting")
local HttpService  = game:GetService("HttpService")
local StarterGui   = game:GetService("StarterGui")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera
Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
	if Workspace.CurrentCamera then Camera = Workspace.CurrentCamera end
end)

-- ============================== [2] CONFIG ==============================
local Config = {
	-- Auto Parry
	AutoParryEnabled = false,
	ParryMode = "Distance", -- Distance / Animation / Hybrid
	ParryDistance = 14,
	SwingDetectRange = 22,
	ParryDelay = 0.05,
	-- Killer ESP
	KillerBox = true,
	KillerChams = true,
	KillerTracer = false,
	KillerName = true,
	KillerDistance = true,
	KillerColor = Color3.fromRGB(255, 60, 60),
	NotifyOnKillerNear = true,
	KillerNearDistance = 25,
	-- Survivor ESP
	SurvivorESP = true,
	SurvivorBoxes = true,
	SurvivorNames = true,
	SurvivorDist = true,
	SurvivorTracer = false,
	SurvivorColor = Color3.fromRGB(60, 200, 255),
	-- Objectives
	GenESP = true,
	GenPercent = true,
	ExitGateESP = true,
	ChestESP = false,
	ObjectiveColor = Color3.fromRGB(120, 255, 120),
	ObjectiveDist = 400,
	-- Visuals
	FullBright = true,
	NoFog = true,
	ShadowOff = true,
	UseCustomFOV = false,
	FieldOfView = 85,
	RemoveTextures = false,
	-- Player
	WalkSpeed = 16,
	UseWalkSpeed = false,
	JumpPower = 50,
	UseJumpPower = false,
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

local function GetRole(plr)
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

local function GuessKiller()
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer and GetRole(plr) == "Killer" then return plr end
	end
	return nil
end

local function Create(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do inst[k] = v end
	if parent then inst.Parent = parent end
	return inst
end

-- ============================== [4] DRAWING =============================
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
	pcall(Create, "Highlight", {
		Name = "_VDH_cham",
		FillColor = color,
		OutlineColor = Color3.new(0, 0, 0),
		FillTransparency = 0.55,
		DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		Adornee = model,
	}, model)
end

local function UnCham(model)
	local hl = model and model:FindFirstChild("_VDH_cham")
	if hl then pcall(function() hl:Destroy() end) end
end

-- ============================== [5] OBJECTIVES ==========================
local function AnchorOf(obj)
	if obj:IsA("BasePart") then return obj end
	return obj.PrimaryPart or obj:FindFirstChildWhichIsA("BasePart")
end

local function ScanFolder(root, lowerTag)
	local out = {}
	for _, obj in ipairs(root:GetDescendants()) do
		if obj:IsA("BasePart") or obj:IsA("Model") then
			local n = string.lower(obj.Name)
			if n:find(lowerTag) then
				table.insert(out, obj)
			end
		end
	end
	return out
end

local function CollectObjectives()
	local camPos = Camera.CFrame.Position
	local function filter(list)
		local out = {}
		for _, o in ipairs(list) do
			local a = AnchorOf(o)
			if a and (a.Position - camPos).Magnitude <= Config.ObjectiveDist then
				table.insert(out, o)
			end
		end
		return out
	end
	local gens = {}
	for _, o in ipairs(ScanFolder(Workspace, "generat")) do table.insert(gens, o) end
	local gates = ScanFolder(Workspace, "gate")
	for _, o in ipairs(ScanFolder(Workspace, "exitdoor")) do table.insert(gates, o) end
	local loot = ScanFolder(Workspace, "chest")
	for _, o in ipairs(ScanFolder(Workspace, "toolbox")) do table.insert(loot, o) end
	return filter(gens), filter(gates), filter(loot)
end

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

-- ============================== [6] ESP LOOP ============================
local function HideAll(entry)
	entry.box.Visible = false
	entry.outline.Visible = false
	entry.tracer.Visible = false
	entry.name.Visible = false
	entry.dist.Visible = false
end

local function RenderESP()
	-- cleanup dead entries
	for key, entry in pairs(Drawings) do
		if typeof(key) == "Instance" then
			if not key.Parent or not Players:FindFirstChild(key.Name) then
				KillEntry(entry)
				Drawings[key] = nil
			end
		end
	end

	local myChar = GetCharacter()
	local myHRP = myChar and myChar:FindFirstChild("HumanoidRootPart")

	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= LocalPlayer then
			local char = GetCharacter(plr)
			if char then
				local hrp = char:FindFirstChild("HumanoidRootPart")
				local hum = char:FindFirstChildOfClass("Humanoid")
				if hrp and hum then
					if not Drawings[plr] then MakeEntry(plr) end
					local D = Drawings[plr]

					local screenPos, onScreen = Camera:WorldToViewportPoint(hrp.Position)
					local role = GetRole(plr)
					local isKiller = role == "Killer"
					local visible = onScreen and IsAlive(plr)
					local distance = myHRP and (hrp.Position - myHRP.Position).Magnitude or 0
					local scale = 1 / (math.max(screenPos.Z, 0.1) * math.tan(math.rad(Camera.FieldOfView / 2)) * 2) * 100

					if isKiller then
						local col = Config.KillerColor
						D.box.Color = col
						D.outline.Color = Color3.new(0, 0, 0)
						D.name.Color = col
						D.dist.Color = Color3.fromRGB(255, 150, 150)
						D.tracer.Color = col

						if Config.KillerChams then
							Cham(char, col)
						else
							UnCham(char)
						end

						if visible and Config.KillerBox then
							local w, h = 5 * scale, 8 * scale
							D.outline.Size = Vector2.new(w + 4, h + 4)
							D.outline.Position = Vector2.new(screenPos.X - w / 2 - 2, screenPos.Y - h / 2 - 2)
							D.box.Size = Vector2.new(w, h)
							D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
							D.box.Visible = true
							D.outline.Visible = true
						else
							D.box.Visible = false
							D.outline.Visible = false
						end

						if visible and Config.KillerName then
							D.name.Text = "[KILLER] " .. plr.DisplayName
							D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 62)
							D.name.Visible = true
						else
							D.name.Visible = false
						end

						if visible and Config.KillerDistance and myHRP then
							D.dist.Text = math.floor(distance) .. "m"
							D.dist.Position = Vector2.new(screenPos.X, screenPos.Y + 44)
							D.dist.Visible = true
						else
							D.dist.Visible = false
						end

						if visible and Config.KillerTracer and myHRP then
							D.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
							D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 48)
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

					elseif Config.SurvivorESP then
						local col = Config.SurvivorColor
						D.box.Color = col
						D.name.Color = col
						D.dist.Color = col
						D.tracer.Color = col
						UnCham(char)

						if visible and Config.SurvivorBoxes then
							local w, h = 4 * scale, 6.5 * scale
							D.box.Size = Vector2.new(w, h)
							D.box.Position = Vector2.new(screenPos.X - w / 2, screenPos.Y - h / 2)
							D.box.Visible = true
							D.outline.Visible = false
						else
							D.box.Visible = false
							D.outline.Visible = false
						end

						if visible and Config.SurvivorNames then
							D.name.Text = plr.DisplayName
							D.name.Position = Vector2.new(screenPos.X, screenPos.Y - 52)
							D.name.Visible = true
						else
							D.name.Visible = false
						end

						if visible and Config.SurvivorDist and myHRP then
							D.dist.Text = math.floor(distance) .. "m"
							D.dist.Position = Vector2.new(screenPos.X, screenPos.Y + 36)
							D.dist.Visible = true
						else
							D.dist.Visible = false
						end

						if visible and Config.SurvivorTracer and myHRP then
							D.tracer.From = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y)
							D.tracer.To = Vector2.new(screenPos.X, screenPos.Y + 40)
							D.tracer.Visible = true
						else
							D.tracer.Visible = false
						end

					else
						HideAll(D)
					end
				end
			end
		end
	end

	-- objectives
	local gens, gates, loot = CollectObjectives()
	local function ShowObjective(entry, anchor, label, color, progress)
		local pos, vis = Camera:WorldToViewportPoint(anchor.Position)
		local dist = (anchor.Position - Camera.CFrame.Position).Magnitude
		if vis and dist <= Config.ObjectiveDist then
			local text = label
			if progress then
				local p = GetGenProgress(progress)
				if p then text = text .. " (" .. p .. "%)" end
			end
			entry.name.Color = color
			entry.dist.Color = color
			entry.name.Text = text
			entry.name.Position = Vector2.new(pos.X, pos.Y - 24)
			entry.dist.Text = math.floor(dist) .. "m"
			entry.dist.Position = Vector2.new(pos.X, pos.Y - 10)
			entry.name.Visible = true
			entry.dist.Visible = true
		else
			entry.name.Visible = false
			entry.dist.Visible = false
		end
	end

	if Config.GenESP then
		for _, g in ipairs(gens) do
			local a = AnchorOf(g)
			if a then
				local key = "_obj_" .. g:GetDebugId()
				if not Drawings[key] then MakeEntry(key) end
				ShowObjective(Drawings[key], a, "GENERATOR", Config.ObjectiveColor, Config.GenPercent and g or nil)
			end
		end
	end
	if Config.ExitGateESP then
		for _, g in ipairs(gates) do
			local a = AnchorOf(g)
			if a then
				local key = "_obj_" .. g:GetDebugId()
				if not Drawings[key] then MakeEntry(key) end
				ShowObjective(Drawings[key], a, "EXIT GATE", Color3.fromRGB(255, 220, 80), nil)
			end
		end
	end
	if Config.ChestESP then
		for _, g in ipairs(loot) do
			local a = AnchorOf(g)
			if a then
				local key = "_obj_" .. g:GetDebugId()
				if not Drawings[key] then MakeEntry(key) end
				ShowObjective(Drawings[key], a, "LOOT", Color3.fromRGB(200, 130, 255), nil)
			end
		end
	end
end

-- ============================== [7] AUTO PARRY ==========================
local VirtualInputManager
pcall(function() VirtualInputManager = game:GetService("VirtualInputManager") end)

local function PressKey(code)
	if VirtualInputManager then
		VirtualInputManager:SendKeyEvent(true, code, false, game)
		task.delay(0.25, function()
			pcall(function()
				VirtualInputManager:SendKeyEvent(false, code, false, game)
			end)
		end)
	end
end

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

	local killer = GuessKiller()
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

	-- equip dagger-like tool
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

	task.wait(Config.ParryDelay)

	local tool = myChar:FindFirstChildOfClass("Tool")
	if tool then
		pcall(function() tool:Activate() end)
	end
	PressKey(Enum.KeyCode.E)
end

-- ============================== [8] VISUALS =============================
local SavedLighting = nil

local function ApplyVisuals()
	if not SavedLighting then
		SavedLighting = {
			bright = Lighting.Brightness,
			amb = Lighting.Ambient,
			out = Lighting.OutdoorAmbient,
			shad = Lighting.GlobalShadows,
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
	if Config.UseCustomFOV then
		Camera.FieldOfView = Config.FieldOfView
	end
	if Config.RemoveTextures then
		for _, d in ipairs(Workspace:GetDescendants()) do
			if d:IsA("Decal") or d:IsA("Texture") then d.Transparency = 1 end
		end
	end
end

-- ============================== [9] LOOPS ===============================
task.spawn(function()
	while true do
		local char = GetCharacter()
		if char then
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				if Config.UseWalkSpeed then hum.WalkSpeed = Config.WalkSpeed end
				if Config.UseJumpPower then hum.JumpPower = Config.JumpPower end
			end
		end
		task.wait(0.2)
	end
end)

RunService.RenderStepped:Connect(function()
	local ok, err = pcall(RenderESP)
	if not ok then warn("[VDH ESP] " .. tostring(err)) end
end)

RunService.Heartbeat:Connect(function()
	local ok, err = pcall(ParryStep)
	if not ok then warn("[VDH Parry] " .. tostring(err)) end
end)

-- ============================== [10] GUI ================================
local Gui = Create("ScreenGui", {
	Name = "VDHub_GUI",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})

local guiParent = LocalPlayer:FindFirstChild("PlayerGui")
if guiParent then
	Gui.Parent = guiParent
else
	Gui.Parent = game:GetService("CoreGui")
end

local MainFrame = Create("Frame", {
	Size = UDim2.fromOffset(310, 400),
	Position = UDim2.new(0.03, 0, 0.12, 0),
	BackgroundColor3 = Color3.fromRGB(18, 18, 22),
	BorderSizePixel = 0,
	Active = true,
	Selectable = true,
	Draggable = true,
}, Gui)
Create("UICorner", { CornerRadius = UDim.new(0, 8) }, MainFrame)
Create("UIStroke", { Color = Color3.fromRGB(90, 90, 110), Thickness = 1 }, MainFrame)

local Title = Create("Frame", {
	Size = UDim2.new(1, 0, 0, 30),
	BackgroundColor3 = Color3.fromRGB(28, 28, 36),
	BorderSizePixel = 0,
}, MainFrame)
Create("UICorner", { CornerRadius = UDim.new(0, 8) }, Title)
Create("TextLabel", {
	Size = UDim2.new(1, -20, 1, 0),
	Position = UDim2.new(0, 10, 0, 0),
	BackgroundTransparency = 1,
	Text = "VIOLENCE DISTRICT HUB v3",
	TextColor3 = Color3.fromRGB(240, 240, 245),
	Font = Enum.Font.GothamBold,
	TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Title)

local Scroll = Create("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 36),
	Size = UDim2.new(1, -16, 1, -44),
	BackgroundTransparency = 1,
	ScrollBarThickness = 4,
	CanvasSize = UDim2.fromOffset(0, 1050),
}, MainFrame)
Create("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Scroll)

local order = 0

local function AddSection(name)
	order = order + 1
	Create("TextLabel", {
		Size = UDim2.new(1, -4, 0, 22),
		BackgroundTransparency = 1,
		Text = "> " .. name,
		TextColor3 = Color3.fromRGB(255, 80, 80),
		Font = Enum.Font.GothamBold,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
		LayoutOrder = order,
	}, Scroll)
end

local function AddToggle(label, start, cb)
	order = order + 1
	local state = start
	local btn = Create("TextButton", {
		Size = UDim2.new(1, -4, 0, 26),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38),
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = order,
	}, Scroll)
	Create("UICorner", { CornerRadius = UDim.new(0, 5) }, btn)
	local dot = Create("Frame", {
		Size = UDim2.fromOffset(14, 14),
		Position = UDim2.new(0, 6, 0.5, -7),
		BackgroundColor3 = state and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(70, 70, 80),
	}, btn)
	Create("UICorner", { CornerRadius = UDim.new(1, 0) }, dot)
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
		dot.BackgroundColor3 = state and Color3.fromRGB(80, 220, 120) or Color3.fromRGB(70, 70, 80)
		pcall(cb, state)
	end)
end

local function AddSlider(label, mn, mx, start, cb)
	order = order + 1
	local holder = Create("Frame", {
		Size = UDim2.new(1, -4, 0, 42),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38),
		LayoutOrder = order,
	}, Scroll)
	Create("UICorner", { CornerRadius = UDim.new(0, 5) }, holder)
	local cur = start
	local valueLbl = Create("TextLabel", {
		Size = UDim2.new(1, -16, 0, 18),
		Position = UDim2.new(0, 8, 0, 2),
		BackgroundTransparency = 1,
		Text = label .. ": " .. tostring(cur),
		TextColor3 = Color3.fromRGB(220, 220, 225),
		Font = Enum.Font.Gotham,
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, holder)
	local bar = Create("Frame", {
		Size = UDim2.new(1, -16, 0, 5),
		Position = UDim2.new(0, 8, 0, 27),
		BackgroundColor3 = Color3.fromRGB(50, 50, 60),
	}, holder)
	Create("UICorner", { CornerRadius = UDim.new(1, 0) }, bar)
	local fill = Create("Frame", {
		Size = UDim2.new((cur - mn) / (mx - mn), 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(255, 80, 80),
	}, bar)
	Create("UICorner", { CornerRadius = UDim.new(1, 0) }, fill)
	local dragging = false
	bar.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
		end
	end)
	UserInput.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
	RunService.RenderStepped:Connect(function()
		if dragging then
			local m = UserInput:GetMouseLocation()
			local rel = math.clamp(m.X - bar.AbsolutePosition.X, 0, bar.AbsoluteSize.X)
			local ratio = rel / bar.AbsoluteSize.X
			cur = math.floor(mn + (mx - mn) * ratio + 0.5)
			fill.Size = UDim2.new(ratio, 0, 1, 0)
			valueLbl.Text = label .. ": " .. tostring(cur)
			pcall(cb, cur)
		end
	end)
end

local function AddDropdown(label, opts, start, cb)
	order = order + 1
	local holder = Create("Frame", {
		Size = UDim2.new(1, -4, 0, 46),
		BackgroundColor3 = Color3.fromRGB(30, 30, 38),
		LayoutOrder = order,
	}, Scroll)
	Create("UICorner", { CornerRadius = UDim.new(0, 5) }, holder)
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
	for i, v in ipairs(opts) do
		if v == start then idx = i end
	end
	local btn = Create("TextButton", {
		Size = UDim2.new(1, -16, 0, 22),
		Position = UDim2.new(0, 8, 0, 20),
		BackgroundColor3 = Color3.fromRGB(44, 44, 54),
		Text = "< " .. opts[idx] .. " >",
		TextColor3 = Color3.fromRGB(235, 235, 240),
		Font = Enum.Font.Gotham,
		TextSize = 11,
	}, holder)
	Create("UICorner", { CornerRadius = UDim.new(0, 4) }, btn)
	btn.MouseButton1Click:Connect(function()
		idx = (idx % #opts) + 1
		btn.Text = "< " .. opts[idx] .. " >"
		pcall(cb, opts[idx])
	end)
end

-- ---- sections ----
AddSection("AUTO PARRY")
AddToggle("Enable Auto Parry", Config.AutoParryEnabled, function(v) Config.AutoParryEnabled = v end)
AddDropdown("Parry Mode", { "Distance", "Animation", "Hybrid" }, Config.ParryMode, function(v) Config.ParryMode = v end)
AddSlider("Trigger distance", 5, 30, Config.ParryDistance, function(v) Config.ParryDistance = v end)
AddSlider("Detect range", 10, 40, Config.SwingDetectRange, function(v) Config.SwingDetectRange = v end)

AddSection("KILLER ESP")
AddToggle("Killer Box", Config.KillerBox, function(v) Config.KillerBox = v end)
AddToggle("Killer Chams", Config.KillerChams, function(v)
	Config.KillerChams = v
	if not v then
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then UnCham(plr.Character) end
		end
	end
end)
AddToggle("Killer Tracer", Config.KillerTracer, function(v) Config.KillerTracer = v end)
AddToggle("Killer Name", Config.KillerName, function(v) Config.KillerName = v end)
AddToggle("Killer Distance", Config.KillerDistance, function(v) Config.KillerDistance = v end)
AddToggle("Alert: killer near", Config.NotifyOnKillerNear, function(v) Config.NotifyOnKillerNear = v end)
AddSlider("Alert distance", 5, 50, Config.KillerNearDistance, function(v) Config.KillerNearDistance = v end)

AddSection("SURVIVOR ESP")
AddToggle("Survivor ESP", Config.SurvivorESP, function(v) Config.SurvivorESP = v end)
AddToggle("Survivor Boxes", Config.SurvivorBoxes, function(v) Config.SurvivorBoxes = v end)
AddToggle("Survivor Names", Config.SurvivorNames, function(v) Config.SurvivorNames = v end)
AddToggle("Survivor Distance", Config.SurvivorDist, function(v) Config.SurvivorDist = v end)
AddToggle("Survivor Tracer", Config.SurvivorTracer, function(v) Config.SurvivorTracer = v end)

AddSection("OBJECTIVES")
AddToggle("Generator ESP", Config.GenESP, function(v) Config.GenESP = v end)
AddToggle("Generator Percent", Config.GenPercent, function(v) Config.GenPercent = v end)
AddToggle("Exit Gate ESP", Config.ExitGateESP, function(v) Config.ExitGateESP = v end)
AddToggle("Loot ESP", Config.ChestESP, function(v) Config.ChestESP = v end)
AddSlider("Render distance", 100, 1000, Config.ObjectiveDist, function(v) Config.ObjectiveDist = v end)

AddSection("VISUALS")
AddToggle("Full Bright", Config.FullBright, function(v) Config.FullBright = v ApplyVisuals() end)
AddToggle("No Fog", Config.NoFog, function(v) Config.NoFog = v ApplyVisuals() end)
AddToggle("No Shadows", Config.ShadowOff, function(v) Config.ShadowOff = v ApplyVisuals() end)
AddToggle("Custom FOV", Config.UseCustomFOV, function(v) Config.UseCustomFOV = v ApplyVisuals() end)
AddSlider("FOV", 60, 120, Config.FieldOfView, function(v)
	Config.FieldOfView = v
	if Config.UseCustomFOV then ApplyVisuals() end
end)
AddToggle("Remove Textures", Config.RemoveTextures, function(v) Config.RemoveTextures = v ApplyVisuals() end)

AddSection("PLAYER")
AddToggle("Use WalkSpeed", Config.UseWalkSpeed, function(v) Config.UseWalkSpeed = v end)
AddSlider("Walk Speed", 8, 60, Config.WalkSpeed, function(v) Config.WalkSpeed = v end)
AddToggle("Use JumpPower", Config.UseJumpPower, function(v) Config.UseJumpPower = v end)
AddSlider("Jump Power", 20, 150, Config.JumpPower, function(v) Config.JumpPower = v end)

AddSection("MENU")
order = order + 1
local hideBtn = Create("TextButton", {
	Size = UDim2.new(1, -4, 0, 28),
	BackgroundColor3 = Color3.fromRGB(50, 50, 60),
	Text = "Hide / Show (Right Shift)",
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

-- ============================== [11] BOOT ===============================
task.defer(function()
	ApplyVisuals()
	Notify("VD Hub v3 loaded! Right Shift = menu", 5)
	print("[VDH] ready - Right Shift opens GUI")
end)
