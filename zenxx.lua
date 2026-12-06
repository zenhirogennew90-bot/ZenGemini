-- ZeFera Hub v5.0 (LocalScript / loadstring compatible)
local __ok, __err = xpcall(function()

if not game:IsLoaded() then game.Loaded:Wait() end

local conns = {}
local function track(c) table.insert(conns, c) return c end

local Players = game:GetService("Players")
local RunService = (function()
	local rs = game:GetService("RunService")
	local function wrap(sig)
		return { Connect = function(_, fn) return track(sig:Connect(fn)) end }
	end
	return { Heartbeat = wrap(rs.Heartbeat), RenderStepped = wrap(rs.RenderStepped), Stepped = wrap(rs.Stepped) }
end)()
local UIS = (function()
	local u = game:GetService("UserInputService")
	local function wrap(sig)
		return { Connect = function(_, fn) return track(sig:Connect(fn)) end }
	end
	return { InputBegan = wrap(u.InputBegan), InputChanged = wrap(u.InputChanged), InputEnded = wrap(u.InputEnded) }
end)()
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local playerGui = player:WaitForChild("PlayerGui")
local guiParent = playerGui
do
	local ok, h = pcall(function() return (not (getgenv and getgenv().ZF_PLAYERGUI)) and gethui and gethui() end)
	if ok and typeof(h) == "Instance" then guiParent = h end
end
pcall(function()
	local g = getgenv()
	if g.ZeFeraUnload then g.ZeFeraUnload() end
end)
for _, p in ipairs({ playerGui, guiParent }) do
	for _, n in ipairs({ "ZeFeraHub", "ZeFeraTint" }) do
		local old = p:FindFirstChild(n)
		if old then old:Destroy() end
	end
end

----------------------------------------------------------------
-- State
----------------------------------------------------------------
local flySpeed, walkSpeed = 60, 50
local up, down = false, false
local dPad = { F = false, B = false, L = false, R = false, U = false, D = false }
local flying, noclip, airwalk, speedUp, unliJump = false, false, false, false, false
local flyLockOn, flyLockCF = false, nil
local espOn, hbOn, hbHide = false, false, false
local hbSize, hbTrans = 12, 0.7
local tintOn, tintStrength = false, 45
local tpDepth = 8
local attachOn, attachToggle, tpTarget = false, nil, nil
local spectateOn, spectateToggle = false, nil
local ext = { f3 = false, f1 = false, zoom = 400, floatPos = {}, udBox = nil }
local tpRandom, tpBtn, darkToggle
local tpLocked = false
local targets, targetEspOn = {}, false
local avatarHideOn, skelOn, skelOnlyTarget = false, false, false
local isOpen = false
local unloadHub, toggleCfg
local espToggle, targetEspToggle, avatarToggle, skelToggle, skelFolder, gfxToggle, xToggle
local airPart, platY, origWalk
local fly = { att = nil, lv = nil, ao = nil }

----------------------------------------------------------------
-- GUI dasar
----------------------------------------------------------------

local gui = Instance.new("ScreenGui")
gui.Name = "ZeFeraHub"
gui.ResetOnSpawn = false
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
gui.Parent = guiParent

local tintGui = Instance.new("ScreenGui")
tintGui.Name = "ZeFeraTint"
tintGui.ResetOnSpawn = false
tintGui.IgnoreGuiInset = true
tintGui.DisplayOrder = 500
tintGui.Parent = guiParent

local tint = Instance.new("Frame")
tint.Size = UDim2.fromScale(1, 1)
tint.BackgroundTransparency = 1
tint.BorderSizePixel = 0
tint.Active = false
tint.Parent = tintGui

local tintTarget, tintColor = 1, Color3.new(1, 1, 1)
RunService.RenderStepped:Connect(function(dt)
	tint.BackgroundColor3 = tintColor
	local a = tint.BackgroundTransparency
	tint.BackgroundTransparency = a + (tintTarget - a) * math.min(1, dt * 10)
end)

local rgbStrokes = {}
local function addStroke(parent, thickness, offset)
	local s = Instance.new("UIStroke")
	s.Thickness = math.min(thickness, 1.5)
	s.Color = Color3.new(1, 1, 1)
	s.Transparency = 0.1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	local gr = Instance.new("UIGradient")
	gr.Rotation = 45
	gr.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(220, 228, 240)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(175, 188, 210)),
	})
	gr.Parent = s
	return s
end

local function corner(parent, r)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, r)
	c.Parent = parent
	return c
end

local panels = {}
local menuTrans = 0
local function applySoftLight(root)
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") or d:IsA("TextButton") or d:IsA("TextBox") then
			if d.TextColor3 == Color3.new(1, 1, 1) and d.BackgroundTransparency > 0.5 then
				d.TextColor3 = Color3.fromRGB(35, 45, 65)
			end
		end
	end
end
local function registerPanel(f)
	table.insert(panels, f)
	f.BackgroundTransparency = menuTrans
	if f:IsA("GuiObject") then
		f.BackgroundColor3 = Color3.fromRGB(240, 244, 250)
		addStroke(f, 1.2, 0)
		task.defer(applySoftLight, f)
	end
end

local function toast(text)
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromOffset(250, 30)
	t.Position = UDim2.new(0.5, -125, 0, 12)
	t.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
	t.BackgroundTransparency = 0.2
	t.Text = text
	t.Font = Enum.Font.GothamBold
	t.TextSize = 13
	t.TextColor3 = Color3.new(1, 1, 1)
	t.Parent = gui
	corner(t, 10)
	local st = Instance.new("UIStroke", t)
	st.Thickness = 1
	st.Transparency = 0.5
	task.delay(1.8, function()
		local tw = TweenService:Create(t, TweenInfo.new(0.4), { BackgroundTransparency = 1, TextTransparency = 1 })
		tw:Play()
		tw.Completed:Wait()
		t:Destroy()
	end)
end

local vp = camera.ViewportSize
local MENU_W = math.clamp(vp.X - 90, 380, 620)
local MENU_H = math.clamp(vp.Y - 40, 220, 280)
local FULL = UDim2.fromOffset(MENU_W, MENU_H)
local CLOSED = UDim2.fromOffset(MENU_W, 0)

local main = Instance.new("Frame")
main.Size = CLOSED
main.Position = UDim2.new(0, 70, 0.1, 0)
main.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
main.BorderSizePixel = 0
main.ClipsDescendants = true
main.Visible = false
main.Parent = gui
corner(main, 14)
addStroke(main, 2.5, 0)

local function applyMenuTransparency(t)
	menuTrans = t
	main.BackgroundTransparency = t
	for _, f in ipairs(panels) do f.BackgroundTransparency = t end
end

local header = Instance.new("Frame")
header.Size = UDim2.new(1, 0, 0, 40)
header.BackgroundTransparency = 1
header.Active = true
header.Parent = main

local title = Instance.new("TextLabel")
title.Size = UDim2.fromOffset(148, 40)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Text = "ZEFERA HUB v4.9"
title.Font = Enum.Font.GothamBlack
title.TextSize = 14
title.TextColor3 = Color3.fromRGB(35, 45, 65)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = header

local waBtn = Instance.new("TextButton")
waBtn.Size = UDim2.fromOffset(36, 24)
waBtn.Position = UDim2.fromOffset(162, 8)
waBtn.BackgroundColor3 = Color3.fromRGB(30, 110, 65)
waBtn.Text = "WA"
waBtn.Font = Enum.Font.GothamBold
waBtn.TextSize = 11
waBtn.TextColor3 = Color3.new(1, 1, 1)
waBtn.Parent = header
corner(waBtn, 7)
waBtn.MouseButton1Click:Connect(function()
	local num = "085769823868"
	local copyFn = setclipboard or toclipboard
	if copyFn then
		pcall(copyFn, num)
		toast("WA disalin: " .. num)
	else
		toast("WA: " .. num)
	end
end)

local waNote = Instance.new("TextLabel")
waNote.Size = UDim2.new(1, -368, 0, 24)
waNote.Position = UDim2.fromOffset(204, 8)
waNote.BackgroundTransparency = 1
waNote.Text = "Lapor Bug & Saran Fitur Baru"
waNote.Font = Enum.Font.GothamBold
waNote.TextSize = 11
waNote.TextColor3 = Color3.fromRGB(30, 125, 75)
waNote.TextXAlignment = Enum.TextXAlignment.Left
waNote.TextTruncate = Enum.TextTruncate.AtEnd
waNote.Parent = header

local uiSoundOn = true
local clickSfx = Instance.new("Sound")
clickSfx.Name = "ZF_ClickSfx"
clickSfx.SoundId = "rbxassetid://6895079853"
clickSfx.Volume = 0.55
clickSfx.PlaybackSpeed = 1.15
clickSfx.Parent = gui

-- AUTO SOFT LIGHT NEUMORPHISM THEME
local function toSoftLight(obj)
	if not obj:IsA("GuiObject") then return end
	if obj:IsA("Frame") or obj:IsA("ScrollingFrame") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		local c = obj.BackgroundColor3
		local lum = (c.R + c.G + c.B) / 3
		if obj.BackgroundTransparency < 0.9 and lum < 0.28 then
			obj.BackgroundColor3 = (obj == main) and Color3.fromRGB(232, 237, 245) or Color3.fromRGB(240, 244, 250)
			local st = obj:FindFirstChildOfClass("UIStroke") or Instance.new("UIStroke", obj)
			st.Thickness = 1.2
			st.Color = Color3.new(1, 1, 1)
			st.Transparency = 0.15
			if not st:FindFirstChildOfClass("UIGradient") then
				local gr = Instance.new("UIGradient", st)
				gr.Rotation = 45
				gr.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(185, 196, 214)),
				})
			end
		end
	end
	if obj:IsA("TextLabel") or obj:IsA("TextButton") or obj:IsA("TextBox") then
		local tc = obj.TextColor3
		local bgLum = (obj.BackgroundColor3.R + obj.BackgroundColor3.G + obj.BackgroundColor3.B) / 3
		if (obj.BackgroundTransparency > 0.5 or bgLum > 0.7) and (tc.R + tc.G + tc.B) / 3 > 0.75 then
			obj.TextColor3 = Color3.fromRGB(35, 45, 65)
		end
	end
end
task.defer(function()
	for _, d in ipairs(gui:GetDescendants()) do toSoftLight(d) end
	gui.DescendantAdded:Connect(function(d) task.defer(toSoftLight, d) end)
end)

local function playClickSfx(pitch)
	if not uiSoundOn or not clickSfx or not clickSfx.Parent then return end
	clickSfx.PlaybackSpeed = pitch or 1.15
	clickSfx:Play()
end

local hookedClickBtn = setmetatable({}, { __mode = "k" })
local function attachClickSfx(inst)
	if not inst:IsA("GuiButton") or hookedClickBtn[inst] then return end
	hookedClickBtn[inst] = true
	if inst:GetAttribute("NoDragSound") then
		inst.MouseButton1Click:Connect(function() playClickSfx(1.25) end)
	else
		inst.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				playClickSfx(1.15)
			end
		end)
	end
end

for _, d in ipairs(gui:GetDescendants()) do
	attachClickSfx(d)
end
gui.DescendantAdded:Connect(attachClickSfx)

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.fromOffset(28, 28)
closeBtn.Position = UDim2.new(1, -38, 0, 6)
closeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
closeBtn.Text = "X"
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 14
closeBtn.TextColor3 = Color3.new(1, 1, 1)
closeBtn.Parent = header
corner(closeBtn, 8)

local unloadBtn = Instance.new("TextButton")
unloadBtn.Size = UDim2.fromOffset(34, 28)
unloadBtn.Position = UDim2.new(1, -76, 0, 6)
unloadBtn.BackgroundColor3 = Color3.fromRGB(120, 30, 45)
unloadBtn.Text = "DEL"
unloadBtn.Font = Enum.Font.GothamBold
unloadBtn.TextSize = 11
unloadBtn.TextColor3 = Color3.new(1, 1, 1)
unloadBtn.Parent = header
corner(unloadBtn, 8)
do
	local armed = false
	unloadBtn.MouseButton1Click:Connect(function()
		if armed then
			if unloadHub then unloadHub() end
			return
		end
		armed = true
		unloadBtn.Text = "OK?"
		task.delay(2, function()
			armed = false
			if unloadBtn.Parent then unloadBtn.Text = "DEL" end
		end)
	end)
end

local cfgBtn = Instance.new("TextButton")
cfgBtn.Size = UDim2.fromOffset(34, 28)
cfgBtn.Position = UDim2.new(1, -114, 0, 6)
cfgBtn.BackgroundColor3 = Color3.fromRGB(40, 70, 140)
cfgBtn.Text = "CFG"
cfgBtn.Font = Enum.Font.GothamBold
cfgBtn.TextSize = 11
cfgBtn.TextColor3 = Color3.new(1, 1, 1)
cfgBtn.Parent = header
corner(cfgBtn, 8)
cfgBtn.MouseButton1Click:Connect(function() if toggleCfg then toggleCfg() end end)

local autoCfgBtn = Instance.new("TextButton")
autoCfgBtn.Size = UDim2.fromOffset(40, 28)
autoCfgBtn.Position = UDim2.new(1, -158, 0, 6)
autoCfgBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
autoCfgBtn.Text = "AUTO"
autoCfgBtn.Font = Enum.Font.GothamBold
autoCfgBtn.TextSize = 10
autoCfgBtn.TextColor3 = Color3.new(1, 1, 1)
autoCfgBtn.Parent = header
corner(autoCfgBtn, 8)

-- Navigasi tab & Pencarian Cepat
local TAB_Y = 42
ext.searchItems = {}
ext.isSearching = false

local tabBar = Instance.new("ScrollingFrame")
tabBar.Position = UDim2.fromOffset(10, TAB_Y)
tabBar.Size = UDim2.new(1, -20, 0, 30)
tabBar.BackgroundTransparency = 1
tabBar.BorderSizePixel = 0
tabBar.ScrollBarThickness = 0
tabBar.CanvasSize = UDim2.new()
tabBar.AutomaticCanvasSize = Enum.AutomaticSize.X
tabBar.ScrollingDirection = Enum.ScrollingDirection.X
tabBar.Parent = main
local tabLayout = Instance.new("UIListLayout", tabBar)
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.VerticalAlignment = Enum.VerticalAlignment.Center
tabLayout.Padding = UDim.new(0, 6)
tabLayout.SortOrder = Enum.SortOrder.LayoutOrder
local tabPad = Instance.new("UIPadding", tabBar)
tabPad.PaddingLeft = UDim.new(0, 2)
tabPad.PaddingRight = UDim.new(0, 2)

local pageHolder = Instance.new("Frame")
pageHolder.Position = UDim2.fromOffset(0, TAB_Y + 34)
pageHolder.Size = UDim2.new(1, 0, 1, -(TAB_Y + 68))
pageHolder.BackgroundTransparency = 1
pageHolder.ClipsDescendants = true
pageHolder.Parent = main

local scrolls = {}
local function makeColumn(parent, index)
	local s = Instance.new("ScrollingFrame")
	s.Position = UDim2.new(index / 2, index == 0 and 10 or 4, 0, 0)
	s.Size = UDim2.new(0.5, -14, 1, -6)
	s.BackgroundTransparency = 1
	s.BorderSizePixel = 0
	s.ScrollBarThickness = 4
	s.CanvasSize = UDim2.new()
	s.AutomaticCanvasSize = Enum.AutomaticSize.Y
	s.ScrollingDirection = Enum.ScrollingDirection.Y
	s.Parent = parent
	local l = Instance.new("UIListLayout", s)
	l.Padding = UDim.new(0, 7)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	local p = Instance.new("UIPadding", s)
	p.PaddingTop = UDim.new(0, 2)
	p.PaddingBottom = UDim.new(0, 6)
	p.PaddingRight = UDim.new(0, 8)
	p.PaddingLeft = UDim.new(0, 2)
	table.insert(scrolls, s)
	return s
end

local tabs, pages = {}, {}
local currentTab = 0

do
    local searchWrap = Instance.new("Frame")
	searchWrap.BackgroundColor3 = Color3.fromRGB(22, 22, 32)
	ext.searchWrap = searchWrap
	corner(searchWrap, 8)
	addStroke(searchWrap, 1.3, 0.1)
	registerPanel(searchWrap)
	local searchInput = Instance.new("TextBox")
	searchInput.Position = UDim2.fromOffset(8, 0)
	searchInput.Size = UDim2.new(1, -30, 1, 0)
	searchInput.BackgroundTransparency = 1
	searchInput.Font = Enum.Font.GothamBold
	searchInput.TextSize = 11
	searchInput.TextColor3 = Color3.new(1, 1, 1)
	searchInput.PlaceholderText = "Cari fitur..."
	searchInput.PlaceholderColor3 = Color3.fromRGB(140, 140, 165)
	searchInput.Text = ""
	searchInput.ClearTextOnFocus = false
	searchInput.TextXAlignment = Enum.TextXAlignment.Left
	searchInput.Parent = searchWrap

	local clearSearchBtn = Instance.new("TextButton")
	clearSearchBtn.Position = UDim2.new(1, -22, 0.5, -9)
	clearSearchBtn.Size = UDim2.fromOffset(18, 18)
	clearSearchBtn.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
	clearSearchBtn.Text = "X"
	clearSearchBtn.Font = Enum.Font.GothamBold
	clearSearchBtn.TextSize = 10
	clearSearchBtn.TextColor3 = Color3.new(1, 1, 1)
	clearSearchBtn.Visible = false
	clearSearchBtn.Parent = searchWrap
	corner(clearSearchBtn, 6)

	local searchPage = Instance.new("Frame")
	searchPage.Size = UDim2.fromScale(1, 1)
	searchPage.BackgroundTransparency = 1
	searchPage.Visible = false
	searchPage.Parent = pageHolder
	local sColA, sColB = makeColumn(searchPage, 0), makeColumn(searchPage, 1)

	local function restoreSearchItems()
		for _, item in ipairs(ext.searchItems) do
			if item.obj and item.obj.Parent ~= item.origParent then
				item.obj.LayoutOrder = item.origOrder
				item.obj.Parent = item.origParent
			end
		end
	end

	local function updateSearch()
		local q = string.lower((searchInput.Text:gsub("^%s+", ""):gsub("%s+$", "")))
		clearSearchBtn.Visible = (q ~= "")
		if q == "" then
			if ext.isSearching then
				ext.isSearching = false
				restoreSearchItems()
				searchPage.Visible = false
				if pages[currentTab] then pages[currentTab].Visible = true end
			end
			return
		end

		ext.isSearching = true
		for _, p in ipairs(pages) do p.Visible = false end
		searchPage.Visible = true

		local count = 0
		for _, item in ipairs(ext.searchItems) do
			if item.obj then
				if string.find(item.name, q, 1, true) then
					count += 1
					item.obj.LayoutOrder = count
					item.obj.Parent = (count % 2 == 1) and sColA or sColB
				elseif item.obj.Parent ~= item.origParent then
					item.obj.LayoutOrder = item.origOrder
					item.obj.Parent = item.origParent
				end
			end
		end
	end

	ext.clearSearch = function()
		searchInput.Text = ""
	end

	searchInput:GetPropertyChangedSignal("Text"):Connect(updateSearch)
	clearSearchBtn.MouseButton1Click:Connect(ext.clearSearch)
end

local function showTab(i)
	if ext.isSearching and ext.clearSearch then
		ext.clearSearch()
	end
	if currentTab == i and pages[i] and pages[i].Visible then return end
	currentTab = i
	for k, p in ipairs(pages) do
		if k == i then
			p.Visible = true
			p.Position = UDim2.new(0, 18, 0, 0)
			TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 0) }):Play()
		else
			p.Visible = false
		end
		if tabs[k] then
			tabs[k].BackgroundColor3 = (k == i) and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(26, 26, 36)
		end
	end
end

local function addTab(label)
	local idx = #tabs + 1
	local btn = Instance.new("TextButton")
	btn.Size = UDim2.fromOffset(94, 26)
	btn.LayoutOrder = idx
	btn.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	btn.Text = label
	btn.Font = Enum.Font.GothamBold
	btn.TextSize = 11
	btn.TextColor3 = Color3.new(1, 1, 1)
	btn.TextTruncate = Enum.TextTruncate.AtEnd
	btn.Parent = tabBar
	corner(btn, 9)
	addStroke(btn, 1.5, idx * 0.2)
	registerPanel(btn)

	local page = Instance.new("Frame")
	page.Size = UDim2.fromScale(1, 1)
	page.BackgroundTransparency = 1
	page.Visible = false
	page.Parent = pageHolder

	tabs[idx], pages[idx] = btn, page
	btn.MouseButton1Click:Connect(function() showTab(idx) end)
	return makeColumn(page, 0), makeColumn(page, 1)
end

local gA, gB = addTab("GERAK")
local tA, tB = addTab("TELEPORT")
local vA, vB = addTab("VISUAL")
local rA, rB = addTab("ESP TARGET")
local oA, oB = addTab("OPTIMASI")
local pA, pB = addTab("POPUP")
local sA, sB = addTab("PENGATURAN")
local svA, svB = addTab("SERVER")
showTab(1)
local openBtn = Instance.new("TextButton")
openBtn.Size = UDim2.fromOffset(46, 46)
openBtn.Position = UDim2.new(0, 12, 0.1, 0)
openBtn.BackgroundColor3 = Color3.fromRGB(16, 14, 26)
openBtn.Text = ""
openBtn.Parent = gui
openBtn:SetAttribute("NoDragSound", true)
corner(openBtn, 23)
addStroke(openBtn, 2.5, 0.15)

do
	local bgGrad = Instance.new("UIGradient")
	bgGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(32, 18, 52)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(12, 16, 28)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(14, 38, 48)),
	})
	bgGrad.Rotation = 45
	bgGrad.Parent = openBtn

	local shard1 = Instance.new("Frame")
	shard1.Size = UDim2.fromOffset(28, 28)
	shard1.Position = UDim2.fromScale(0.5, 0.5)
	shard1.AnchorPoint = Vector2.new(0.5, 0.5)
	shard1.Rotation = 25
	shard1.BackgroundTransparency = 1
	shard1.Parent = openBtn
	corner(shard1, 7)
	local st1 = Instance.new("UIStroke")
	st1.Color = Color3.fromRGB(0, 240, 255)
	st1.Thickness = 1.4
	st1.Transparency = 0.35
	st1.Parent = shard1

	local shard2 = Instance.new("Frame")
	shard2.Size = UDim2.fromOffset(26, 26)
	shard2.Position = UDim2.fromScale(0.5, 0.5)
	shard2.AnchorPoint = Vector2.new(0.5, 0.5)
	shard2.Rotation = -20
	shard2.BackgroundTransparency = 1
	shard2.Parent = openBtn
	corner(shard2, 6)
	local st2 = Instance.new("UIStroke")
	st2.Color = Color3.fromRGB(255, 55, 200)
	st2.Thickness = 1.4
	st2.Transparency = 0.35
	st2.Parent = shard2

	local zLbl = Instance.new("TextLabel")
	zLbl.Size = UDim2.fromOffset(24, 24)
	zLbl.Position = UDim2.fromOffset(9, 8)
	zLbl.BackgroundTransparency = 1
	zLbl.Text = "Z"
	zLbl.Font = Enum.Font.GothamBlack
	zLbl.TextSize = 20
	zLbl.TextColor3 = Color3.fromRGB(0, 245, 255)
	zLbl.Rotation = -8
	zLbl.Parent = openBtn

	local fLbl = Instance.new("TextLabel")
	fLbl.Size = UDim2.fromOffset(24, 24)
	fLbl.Position = UDim2.fromOffset(17, 15)
	fLbl.BackgroundTransparency = 1
	fLbl.Text = "F"
	fLbl.Font = Enum.Font.GothamBlack
	fLbl.TextSize = 18
	fLbl.TextColor3 = Color3.fromRGB(255, 65, 205)
	fLbl.Rotation = 8
	fLbl.Parent = openBtn
end

do
	local dragging, activeTouch, dragStart, startAbs = false, nil, nil, nil
	openBtn.InputBegan:Connect(function(input)
		if not tpLocked and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1) then
			dragging = true
			activeTouch = input
			dragStart = input.Position
			startAbs = openBtn.AbsolutePosition
		end
	end)
	UIS.InputChanged:Connect(function(input)
		if not dragging then return end
		if input == activeTouch or input.UserInputType == Enum.UserInputType.MouseMovement then
			local delta = input.Position - dragStart
			local screen = camera.ViewportSize
			local newX = math.clamp(startAbs.X + delta.X, 4, screen.X - 50)
			local newY = math.clamp(startAbs.Y + delta.Y, 4, screen.Y - 50)
			openBtn.Position = UDim2.fromOffset(newX, newY)
		end
	end)
	UIS.InputEnded:Connect(function(input)
		if input == activeTouch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
			activeTouch = nil
		end
	end)
end

----------------------------------------------------------------


-- Builder komponen
----------------------------------------------------------------
local toggleReg, sliderReg = {}, {}
local order = 0
local function nextOrder() order += 1 return order end

local function addHeader(parent, text)
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 0, 16)
	l.BackgroundTransparency = 1
	l.Text = text
	l.Font = Enum.Font.GothamBold
	l.TextSize = 11
	l.TextColor3 = Color3.fromRGB(150, 150, 170)
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.LayoutOrder = nextOrder()
	l.Parent = parent
end

local function addToggle(parent, text, callback)
	local obj = { on = false }
	toggleReg[text] = obj

	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	b.Text = ""
	b.LayoutOrder = nextOrder()
	b.Parent = parent
	table.insert(ext.searchItems, { name = string.lower(text), obj = b, origParent = parent, origOrder = b.LayoutOrder })
	corner(b, 10)
	addStroke(b, 1.5, order * 0.07)
	registerPanel(b)

	local lbl = Instance.new("TextLabel")
	lbl.Size = UDim2.new(1, -66, 1, 0)
	lbl.Position = UDim2.fromOffset(10, 0)
	lbl.BackgroundTransparency = 1
	lbl.Text = text
	lbl.Font = Enum.Font.GothamBold
	lbl.TextSize = 13
	lbl.TextColor3 = Color3.new(1, 1, 1)
	lbl.TextXAlignment = Enum.TextXAlignment.Left
	lbl.TextTruncate = Enum.TextTruncate.AtEnd
	lbl.Parent = b

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromOffset(40, 20)
	pill.Position = UDim2.new(1, -48, 0.5, -10)
	pill.BackgroundColor3 = Color3.fromRGB(60, 60, 75)
	pill.Parent = b
	corner(pill, 10)

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(16, 16)
	dot.Position = UDim2.fromOffset(2, 2)
	dot.BackgroundColor3 = Color3.new(1, 1, 1)
	dot.Parent = pill
	corner(dot, 8)

	function obj.set(v)
		obj.on = v
		TweenService:Create(dot, TweenInfo.new(0.2, Enum.EasingStyle.Quad), {
			Position = v and UDim2.fromOffset(22, 2) or UDim2.fromOffset(2, 2),
		}):Play()
		TweenService:Create(pill, TweenInfo.new(0.2), {
			BackgroundColor3 = v and Color3.fromRGB(70, 220, 120) or Color3.fromRGB(60, 60, 75),
		}):Play()
		callback(v)
	end

	b.MouseButton1Click:Connect(function() obj.set(not obj.on) end)
	return obj
end

local function addButton(parent, text, callback)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 34)
	b.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.TextColor3 = Color3.new(1, 1, 1)
	b.LayoutOrder = nextOrder()
	b.Parent = parent
	table.insert(ext.searchItems, { name = string.lower(text), obj = b, origParent = parent, origOrder = b.LayoutOrder })
	corner(b, 10)
	addStroke(b, 1.5, order * 0.07)
	registerPanel(b)
	b.MouseButton1Click:Connect(callback)
	return b
end

local function addSlider(parent, scrollFrame, labelText, min, max, initial, onChange, suffix, typeMax)
	local value = initial
	suffix = suffix or ""

	local row = Instance.new("Frame")
	row.Size = UDim2.new(1, 0, 0, 44)
	row.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	row.LayoutOrder = nextOrder()
	row.Parent = parent
	table.insert(ext.searchItems, { name = string.lower(labelText), obj = row, origParent = parent, origOrder = row.LayoutOrder })
	corner(row, 10)
	addStroke(row, 1.5, order * 0.07)
	registerPanel(row)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(0.42, -8, 1, 0)
	label.Position = UDim2.fromOffset(10, 0)
	label.BackgroundTransparency = 1
	label.Font = Enum.Font.GothamBold
	label.TextSize = 11.5
	label.TextWrapped = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = row

	local hit = Instance.new("Frame")
	hit.Size = UDim2.new(0.58, -14, 0, 24)
	hit.Position = UDim2.new(0.42, 4, 0.5, -12)
	hit.BackgroundTransparency = 1
	hit.Active = true
	hit.Parent = row

	local bar = Instance.new("Frame")
	bar.Size = UDim2.new(1, 0, 0, 6)
	bar.Position = UDim2.new(0, 0, 0.5, -3)
	bar.BackgroundColor3 = Color3.fromRGB(50, 50, 65)
	bar.BorderSizePixel = 0
	bar.Parent = hit
	corner(bar, 3)

	local fill = Instance.new("Frame")
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = Color3.new(1, 1, 1)
	fill.Parent = bar
	corner(fill, 3)
	local fg = Instance.new("UIGradient", fill)
	fg.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 60, 120)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 220, 60)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 200, 255)),
	})

	local knob = Instance.new("Frame")
	knob.Size = UDim2.fromOffset(16, 16)
	knob.AnchorPoint = Vector2.new(0.5, 0.5)
	knob.BackgroundColor3 = Color3.new(1, 1, 1)
	knob.Parent = hit
	corner(knob, 8)

	local defaultValue = initial
	local upperLimit = typeMax or max
	local lastTap = 0

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.fromOffset(18, 18)
	minusBtn.Position = UDim2.new(0.42, 2, 0.5, -9)
	minusBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 50)
	minusBtn.Text = "-"
	minusBtn.Font = Enum.Font.GothamBlack
	minusBtn.TextSize = 13
	minusBtn.TextColor3 = Color3.new(1, 1, 1)
	minusBtn.Parent = row
	corner(minusBtn, 6)
	registerPanel(minusBtn)

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.fromOffset(18, 18)
	plusBtn.Position = UDim2.new(1, -22, 0.5, -9)
	plusBtn.BackgroundColor3 = Color3.fromRGB(36, 36, 50)
	plusBtn.Text = "+"
	plusBtn.Font = Enum.Font.GothamBlack
	plusBtn.TextSize = 13
	plusBtn.TextColor3 = Color3.new(1, 1, 1)
	plusBtn.Parent = row
	corner(plusBtn, 6)
	registerPanel(plusBtn)

	hit.Size = UDim2.new(0.58, -50, 0, 24)
	hit.Position = UDim2.new(0.42, 23, 0.5, -12)

	local box
	if typeMax then
		hit.Size = UDim2.new(0.58, -50, 0, 22)
		hit.Position = UDim2.new(0.42, 23, 1, -24)
		minusBtn.Position = UDim2.new(0.42, 2, 1, -21)
		plusBtn.Position = UDim2.new(1, -22, 1, -21)
		box = Instance.new("TextBox")
		box.Size = UDim2.fromOffset(48, 18)
		box.Position = UDim2.new(1, -56, 0, 3)
		box.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
		box.Font = Enum.Font.GothamBold
		box.TextSize = 11
		box.TextColor3 = Color3.new(1, 1, 1)
		box.ClearTextOnFocus = true
		box.Text = tostring(value)
		box.Parent = row
		corner(box, 6)
	end

	local function refresh()
		local rel = math.clamp((value - min) / (max - min), 0, 1)
		fill.Size = UDim2.fromScale(rel, 1)
		knob.Position = UDim2.fromScale(rel, 0.5)
		if box then
			label.Text = labelText
			box.Text = tostring(value)
		else
			label.Text = labelText .. ": " .. value .. suffix
		end
	end

	local function applyVal(v)
		value = math.clamp(math.floor(v + 0.5), min, upperLimit)
		refresh()
		onChange(value)
	end

	refresh()

	minusBtn.MouseButton1Click:Connect(function()
		applyVal(value - 1)
	end)

	plusBtn.MouseButton1Click:Connect(function()
		applyVal(value + 1)
	end)

	label.Active = true
	label.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			local now = tick()
			if (now - lastTap) <= 0.35 then
				lastTap = 0
				applyVal(defaultValue)
				toast(labelText .. " direset ke " .. tostring(defaultValue))
			else
				lastTap = now
			end
		end
	end)

	if box then
		box.FocusLost:Connect(function()
			local n = tonumber(box.Text)
			if n then
				applyVal(n)
			else
				refresh()
			end
		end)
	end

	sliderReg[labelText] = {
		get = function() return value end,
		set = function(v)
			applyVal(v)
		end,
	}

	local dragInput = nil
	local function setFromX(x)
		local rel = math.clamp((x - hit.AbsolutePosition.X) / hit.AbsoluteSize.X, 0, 1)
		value = math.floor(min + rel * (max - min) + 0.5)
		refresh()
		onChange(value)
	end
	hit.InputBegan:Connect(function(i)
		if sliderReg._active ~= nil then return end
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			sliderReg._active = hit
			dragInput = i
			if row.Parent and row.Parent:IsA("ScrollingFrame") then row.Parent.ScrollingEnabled = false end
			setFromX(i.Position.X)
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if sliderReg._active == hit and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
			setFromX(i.Position.X)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if sliderReg._active == hit and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseButton1) then
			sliderReg._active = nil
			dragInput = nil
			if row.Parent and row.Parent:IsA("ScrollingFrame") then row.Parent.ScrollingEnabled = true end
		end
	end)
end


local function getChar()
	local c = player.Character
	return c, c and c:FindFirstChild("HumanoidRootPart"), c and c:FindFirstChildOfClass("Humanoid")
end

registerPanel(closeBtn)
registerPanel(openBtn)

----------------------------------------------------------------
-- TAB 1: GERAK
----------------------------------------------------------------
addHeader(gA, "GERAK")
local function stopFly()
	flying = false
	flyLockCF = nil
	if fly.lv then fly.lv:Destroy() fly.lv = nil end
	if fly.ao then fly.ao:Destroy() fly.ao = nil end
	if fly.att then fly.att:Destroy() fly.att = nil end
	local _, _, hum = getChar()
	if hum then
		hum.AutoRotate = true
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local flyToggle
flyToggle = addToggle(gA, "Fly", function(on)
	local _, root, hum = getChar()
	if on then
		if not (root and hum) then
			flying = false
			return
		end
		stopFly()
		flying = true
		flyLockCF = root.CFrame.Rotation
		hum.AutoRotate = false
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero

		fly.att = Instance.new("Attachment")
		fly.att.Name = "ZF_FlyAtt"
		fly.att.Parent = root

		fly.lv = Instance.new("LinearVelocity")
		fly.lv.Name = "ZF_FlyLV"
		fly.lv.Attachment0 = fly.att
		fly.lv.MaxForce = math.huge
		fly.lv.VectorVelocity = Vector3.zero
		fly.lv.Parent = root

		fly.ao = Instance.new("AlignOrientation")
		fly.ao.Name = "ZF_FlyAO"
		fly.ao.Mode = Enum.OrientationAlignmentMode.OneAttachment
		fly.ao.Attachment0 = fly.att
		fly.ao.MaxTorque = math.huge
		fly.ao.Responsiveness = 45
		fly.ao.CFrame = root.CFrame.Rotation
		fly.ao.Parent = root
	else
		stopFly()
	end
end)

addToggle(gA, "Fly Bebas Lihat", function(on)
	flyLockOn = on
	local _, root = getChar()
	flyLockCF = on and (root and root.CFrame.Rotation or nil) or nil
end)
local noclipToggle = addToggle(gA, "Noclip", function(on) noclip = on end)

do
	ext.swimT = addToggle(gA, "Air Swim", function(on)
		ext.swim = on
		local _, root, hum = getChar()
		if hum then
			hum:SetStateEnabled(Enum.HumanoidStateType.GettingUp, not on)
			if on then
				hum:ChangeState(Enum.HumanoidStateType.Swimming)
			else
				hum:ChangeState(Enum.HumanoidStateType.GettingUp)
			end
		end
		if not on and root then
			root.AssemblyLinearVelocity = Vector3.zero
		end
	end)

	RunService.Heartbeat:Connect(function()
		if not ext.swim then return end
		local _, root, hum = getChar()
		if not (root and hum) then return end
		if hum:GetState() ~= Enum.HumanoidStateType.Swimming then
			hum:ChangeState(Enum.HumanoidStateType.Swimming)
		end
		local vy = 1.6
		if up then vy = 36 elseif down then vy = -36 end
		local v = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(v.X, vy, v.Z)
	end)
end

RunService.Stepped:Connect(function(_, dt)
	if not noclip then return end
	local char = player.Character
	if not char then return end
	local root = char:FindFirstChild("HumanoidRootPart")
	local hum = char:FindFirstChildOfClass("Humanoid")

	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then
			p.CanCollide = false
		end
	end

	if root and hum and hum.MoveDirection.Magnitude > 0.05 then
		local stepDist = math.clamp((hum.WalkSpeed or 16) * (dt or 0.016) * 0.45, 0.02, 0.45)
		local moveFlat = Vector3.new(hum.MoveDirection.X, 0, hum.MoveDirection.Z)
		if moveFlat.Magnitude > 0.01 then
			root.CFrame = root.CFrame + (moveFlat.Unit * stepDist)
		end
	end
end)

local function destroyAir()
	if airPart then airPart:Destroy() airPart = nil end
end

local airToggle
airToggle = addToggle(gA, "Airwalk", function(on)
	airwalk = on
	if on then
		local _, root, hum = getChar()
		if not (root and hum) then airwalk = false return end
		airPart = Instance.new("Part")
		airPart.Name = "AirwalkPlatform"
		airPart.Size = Vector3.new(10, 1, 10)
		airPart.Anchored = true
		airPart.CanCollide = true
		airPart.Material = Enum.Material.Neon
		airPart.Transparency = 0.45
		airPart.TopSurface = Enum.SurfaceType.Smooth
		airPart.BottomSurface = Enum.SurfaceType.Smooth
		airPart.Parent = workspace
		local feet = (hum.RigType == Enum.HumanoidRigType.R15) and (hum.HipHeight + (root.Size.Y * 0.5)) or 3.1
		platY = root.Position.Y - feet - (airPart.Size.Y * 0.5)
	else
		destroyAir()
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if not (airwalk and airPart) then return end
	local _, root, hum = getChar()
	if not (root and hum) then return end
	if up then platY += 25 * dt end
	if down then platY -= 25 * dt end
	if hum.FloorMaterial == Enum.Material.Air and root.Position.Y < (platY + airPart.Size.Y * 0.5 - 1.5) and not (up or down) then
		platY = root.Position.Y - ((hum.RigType == Enum.HumanoidRigType.R15) and (hum.HipHeight + root.Size.Y * 0.5) or 3.1) - (airPart.Size.Y * 0.5)
	end
	pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false) end)
	airPart.CFrame = CFrame.new(root.Position.X, platY, root.Position.Z)
	airPart.Color = Color3.fromHSV((tick() * 0.25) % 1, 1, 1)
end)

local comboToggle
comboToggle = addToggle(gA, "NoClip+Airwalk", function(on)
	if noclipToggle.on ~= on then noclipToggle.set(on) end
	if airToggle.on ~= on then airToggle.set(on) end
end)



local infJumpToggle = addToggle(gA, "Unli Jump", function(on) unliJump = on end)
track(game:GetService("UserInputService").JumpRequest:Connect(function()
	if not unliJump then return end
	local _, _, hum = getChar()
	if hum then
		hum:ChangeState(Enum.HumanoidStateType.Jumping)
	end
end))

do
	local parachuteOn = false
	local fallLimit = 14

	ext.parachuteT = addToggle(gA, "Parachute", function(on)
		parachuteOn = on
		toast(on and "Parachute: AKTIF" or "Parachute: MATI")
	end)

	addSlider(gA, gA, "Kecepatan Jatuh", 4, 45, fallLimit, function(v)
		fallLimit = v
	end, " st", 120)

	RunService.Heartbeat:Connect(function()
		if not parachuteOn or flying or airwalk or ext.swim then return end
		local _, root = getChar()
		if not root then return end
		local vel = root.AssemblyLinearVelocity
		if vel.Y < -fallLimit then
			root.AssemblyLinearVelocity = Vector3.new(vel.X, -fallLimit, vel.Z)
		end
	end)
end

addHeader(gB, "MOVEMENT+")

local suicideArmed = false
local function doSuicide()
	if not suicideArmed then
		suicideArmed = true
		toast("Tekan sekali lagi (2 dtk) untuk konfirmasi")
		task.delay(2, function() suicideArmed = false end)
		return
	end
	suicideArmed = false
	local char, _, hum = getChar()
	if hum then pcall(function() hum.Health = 0 end) end
	if char then pcall(function() char:BreakJoints() end) end
end
addButton(gB, "Bunuh Diri", doSuicide)

local speedToggle = addToggle(gB, "Speed Up", function(on)
	speedUp = on
	local _, _, hum = getChar()
	if on and hum and not origWalk then
		origWalk = hum.WalkSpeed
	elseif not on and hum and origWalk then
		hum.WalkSpeed = origWalk
		origWalk = nil
	end
end)

	RunService.Heartbeat:Connect(function()
	if not speedUp then return end
	local _, _, hum = getChar()
	if hum then hum.WalkSpeed = walkSpeed end
end)

addSlider(gB, gB, "Fly Speed", 10, 300, flySpeed, function(v) flySpeed = v end, nil, 1000)
addSlider(gB, gB, "Walk Speed", 16, 200, walkSpeed, function(v) walkSpeed = v end, nil, 500)
do
	addHeader(gB, "PROTEKSI")
	local lastSafeCF = nil

	ext.afT = addToggle(gB, "Anti-Fling", function(on)
		ext.antiFling = on
	end)

	ext.avT = addToggle(gB, "Anti-Void", function(on)
		ext.antiVoid = on
	end)
	
	local lastBlast = 0
	local safeBlastCF = nil
	local healthConn = nil
	local hookedRemote = false
	local forceClasses = {
		BodyVelocity = true, BodyForce = true, BodyThrust = true,
		BodyAngularVelocity = true, LinearVelocity = true, VectorForce = true,
	}

	local function installRemoteShield()
		if hookedRemote or not (hookmetamethod and getnamecallmethod and checkcaller) then return end
		hookedRemote = true
		pcall(function()
			local oldNamecall
			oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
				local method = getnamecallmethod()
				if ext.antiBlast and not checkcaller() and (method == "FireServer" or method == "InvokeServer") then
					local rn = string.lower(tostring(self.Name))
					if string.find(rn, "mine") or string.find(rn, "bomb") or string.find(rn, "explos")
						or string.find(rn, "kill") or string.find(rn, "damage") or string.find(rn, "hurt")
						or string.find(rn, "ragdoll") or string.find(rn, "die") or string.find(rn, "death") then
						return nil
					end
				end
				return oldNamecall(self, ...)
			end)
		end)
	end

	local function neutralizeExplosion(inst)
		if not ext.antiBlast then return end
		if inst:IsA("Explosion") then
			lastBlast = tick()
			pcall(function()
				inst.BlastPressure = 0
				inst.BlastRadius = 0
				inst.DestroyJointRadiusPercent = 0
			end)
		end
	end

	workspace.DescendantAdded:Connect(neutralizeExplosion)

	local function protectChar(char)
		if healthConn then healthConn:Disconnect() healthConn = nil end
		if not (ext.antiBlast and char) then return end
		local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 3)
		if not hum then return end
		pcall(function()
			hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
			hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
			hum.BreakJointsOnDeath = false
		end)
		healthConn = hum.HealthChanged:Connect(function(hp)
			if ext.antiBlast and hp < hum.MaxHealth then
				hum.Health = hum.MaxHealth
			end
		end)
	end

	track(player.CharacterAdded:Connect(function(char)
		if ext.antiBlast then
			task.defer(protectChar, char)
		end
	end))

	ext.blastT = addToggle(gB, "Bypass Ledakan", function(on)
		ext.antiBlast = on
		local char, _, hum = getChar()
		if on then
			installRemoteShield()
			if char then protectChar(char) end
		else
			if healthConn then healthConn:Disconnect() healthConn = nil end
			if hum then
				pcall(function()
					hum:SetStateEnabled(Enum.HumanoidStateType.Dead, true)
					hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
					hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
					hum.BreakJointsOnDeath = true
				end)
			end
		end
		toast(on and "Bypass Ledakan: AKTIF" or "Bypass Ledakan: MATI")
	end)

	RunService.Stepped:Connect(function()
		if ext.antiFling then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player and plr.Character then
					for _, p in ipairs(plr.Character:GetDescendants()) do
						if p:IsA("BasePart") and p.CanCollide then
							p.CanCollide = false
						end
					end
				end
			end
			local _, root = getChar()
			if root then
				root.AssemblyAngularVelocity = Vector3.zero
				if not flying and root.AssemblyLinearVelocity.Magnitude > 220 then
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end
		end

		if ext.antiVoid then
			local _, root, hum = getChar()
			if root and hum and hum.Health > 0 then
				local voidY = workspace.FallenPartsDestroyHeight
				if hum.FloorMaterial ~= Enum.Material.Air and root.Position.Y > voidY + 15 then
					lastSafeCF = root.CFrame
				elseif root.Position.Y <= voidY + 12 and lastSafeCF then
					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
					root.CFrame = lastSafeCF + Vector3.new(0, 4, 0)
					toast("Anti-Void: Dikembalikan ke posisi aman")
				end
			end
		end
		
		if ext.antiBlast then
			local char, root, hum = getChar()
			if char and root and hum then
				if hum.Health < hum.MaxHealth then
					hum.Health = hum.MaxHealth
				end
				if not attachOn then hum.PlatformStand = false end
				local st = hum:GetState()
				if st == Enum.HumanoidStateType.Dead or st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown then
					hum:ChangeState(Enum.HumanoidStateType.GettingUp)
				end
				for _, d in ipairs(char:GetDescendants()) do
					if forceClasses[d.ClassName] and not string.find(d.Name, "^ZF_") then
						pcall(function() d:Destroy() end)
					elseif d:IsA("Motor6D") and not d.Enabled then
						d.Enabled = true
					end
				end
				local curSpeed = speedUp and walkSpeed or 16
				local vel = root.AssemblyLinearVelocity
				local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude
				local blasted = (tick() - lastBlast) < 0.7
				local knocked = (not flying) and (horizSpeed > (curSpeed + 22) or vel.Y > 55)
				if blasted or knocked then
					root.AssemblyLinearVelocity = Vector3.zero
					root.AssemblyAngularVelocity = Vector3.zero
					if safeBlastCF then
						root.CFrame = safeBlastCF
					end
				else
					safeBlastCF = root.CFrame
				end
			end
		end
	end)
end

do
	local ghostConn = nil
	local jumpConn = nil
	local ghostPart = nil
	local ghostHl = nil
	local originCF = nil
	local ghostSpeed = 42

	local function cleanupGhost()
		if ghostConn then ghostConn:Disconnect() ghostConn = nil end
		if jumpConn then jumpConn:Disconnect() jumpConn = nil end
		if ghostHl then pcall(function() ghostHl:Destroy() end) ghostHl = nil end
		if ghostPart then pcall(function() ghostPart:Destroy() end) ghostPart = nil end
		local _, root, hum = getChar()
		if root then
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.Anchored = false
			if originCF then
				root.CFrame = originCF
			end
		end
		if hum then
			workspace.CurrentCamera.CameraSubject = hum
		end
		originCF = nil
	end

	ext.ghostT = addToggle(gB, "Ghost Mode (Scout)", function(on)
		ext.ghostMode = on
		if not on then
			cleanupGhost()
			if toggleReg["Popup TP Ghost"] and toggleReg["Popup TP Ghost"].on then
				toggleReg["Popup TP Ghost"].set(false)
			end
			toast("Ghost Mode: MATI (Kembali ke tubuh)")
			return
		end

		local char, root, hum = getChar()
		if not (char and root and hum) then
			ext.ghostMode = false
			toast("Karakter tidak ditemukan!")
			return
		end

		originCF = root.CFrame
		root.AssemblyLinearVelocity = Vector3.zero
		root.AssemblyAngularVelocity = Vector3.zero
		root.Anchored = true

		ghostPart = Instance.new("Part")
		ghostPart.Name = "ZF_GhostScout"
		ghostPart.Size = Vector3.new(2, 3, 1.5)
		ghostPart.CFrame = originCF
		ghostPart.Anchored = true
		ghostPart.CanCollide = false
		ghostPart.CanTouch = false
		ghostPart.CanQuery = false
		ghostPart.Material = Enum.Material.Neon
		ghostPart.Color = Color3.fromRGB(90, 210, 255)
		ghostPart.Transparency = 0.45
		ghostPart.Parent = workspace

		ghostHl = Instance.new("Highlight")
		ghostHl.FillColor = Color3.fromRGB(90, 210, 255)
		ghostHl.OutlineColor = Color3.fromRGB(255, 255, 255)
		ghostHl.FillTransparency = 0.5
		ghostHl.Parent = ghostPart

		workspace.CurrentCamera.CameraSubject = ghostPart

		local ascending = false
		jumpConn = game:GetService("UserInputService").JumpRequest:Connect(function()
			if ext.ghostMode then
				ascending = true
				task.delay(0.18, function() ascending = false end)
			end
		end)

		ghostConn = RunService.RenderStepped:Connect(function(dt)
			if not (ext.ghostMode and ghostPart and hum) then return end
			local moveDir = hum.MoveDirection
			local cam = workspace.CurrentCamera
			local moveVec = Vector3.zero

			if moveDir.Magnitude > 0.05 then
				local camLook = cam.CFrame.LookVector
				local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
				if flatLook.Magnitude > 0.01 then
					local forwardDot = moveDir:Dot(flatLook.Unit)
					moveVec = moveDir + Vector3.new(0, camLook.Y * forwardDot, 0)
				else
					moveVec = moveDir
				end
			end

			if ascending or hum.Jump then
				moveVec = moveVec + Vector3.new(0, 1, 0)
			end

			if moveVec.Magnitude > 0.01 then
				local yaw = math.atan2(-cam.CFrame.LookVector.X, -cam.CFrame.LookVector.Z)
				local nextPos = ghostPart.Position + (moveVec.Unit * ghostSpeed * dt)
				ghostPart.CFrame = CFrame.new(nextPos) * CFrame.Angles(0, yaw, 0)
			end
		end)

		if toggleReg["Popup TP Ghost"] and not toggleReg["Popup TP Ghost"].on then
			toggleReg["Popup TP Ghost"].set(true)
		end
		toast("Ghost Mode: AKTIF (Analog & Lompat untuk gerak)")
	end)

	ext.tpToGhost = function()
		if not (ext.ghostMode and ghostPart and ext.ghostT) then
			toast("Aktifkan Ghost Mode dulu!")
			return
		end
		originCF = ghostPart.CFrame
		ext.ghostT.set(false)
		toast("TP ke posisi Ghost!")
	end

	addButton(gB, "TP ke Lokasi Ghost", function()
		if ext.tpToGhost then ext.tpToGhost() end
	end)

	addSlider(gB, gB, "Speed Ghost", 10, 200, ghostSpeed, function(v)
		ghostSpeed = v
	end, "", 500)

	track(player.CharacterAdded:Connect(function()
		if ext.ghostMode then
			ext.ghostMode = false
			cleanupGhost()
			if toggleReg["Popup TP Ghost"] and toggleReg["Popup TP Ghost"].on then
				toggleReg["Popup TP Ghost"].set(false)
			end
		end
	end))
end

do
	local uis = game:GetService("UserInputService")
	local udBox = Instance.new("Frame")
	udBox.Name = "StealthFlyCtrl"
	ext.udBox = udBox
	udBox.Size = UDim2.fromOffset(300, 170)
	udBox.AnchorPoint = Vector2.new(1, 0)
	udBox.Position = UDim2.new(1, -14, 0.14, 0)
	udBox.BackgroundColor3 = Color3.fromRGB(16, 18, 26)
	udBox.BackgroundTransparency = 0.15
	udBox.Visible = false
	udBox.Parent = main.Parent
	corner(udBox, 12)
	addStroke(udBox, 1.5, 0.2)

	local dpadLocked = false

	local udLabel = Instance.new("TextLabel")
	udLabel.Size = UDim2.new(1, 0, 0, 20)
	udLabel.Position = UDim2.fromOffset(0, 4)
	udLabel.BackgroundTransparency = 1
	udLabel.Text = "STEALTH D-PAD"
	udLabel.Font = Enum.Font.GothamBold
	udLabel.TextSize = 11
	udLabel.TextColor3 = Color3.fromRGB(160, 195, 255)
	udLabel.Parent = udBox

		local dpadHidden = false

	local hideDpadBtn = Instance.new("TextButton")
	hideDpadBtn.Size = UDim2.fromOffset(22, 20)
	hideDpadBtn.AnchorPoint = Vector2.new(1, 0)
	hideDpadBtn.Position = UDim2.new(1, -10, 0, 4)
	hideDpadBtn.BackgroundColor3 = Color3.fromRGB(135, 35, 50)
	hideDpadBtn.Text = "X"
	hideDpadBtn.Font = Enum.Font.GothamBold
	hideDpadBtn.TextSize = 10
	hideDpadBtn.TextColor3 = Color3.new(1, 1, 1)
	hideDpadBtn.Parent = udBox
	corner(hideDpadBtn, 6)
	addStroke(hideDpadBtn, 1.2, 0.55)
	registerPanel(hideDpadBtn)

	local lockDpadBtn = Instance.new("TextButton")
	lockDpadBtn.Size = UDim2.fromOffset(52, 20)
	lockDpadBtn.AnchorPoint = Vector2.new(1, 0)
	lockDpadBtn.Position = UDim2.new(1, -36, 0, 4)
	lockDpadBtn.BackgroundColor3 = Color3.fromRGB(28, 30, 44)
	lockDpadBtn.Text = "KUNCI"
	lockDpadBtn.Font = Enum.Font.GothamBold
	lockDpadBtn.TextSize = 9.5
	lockDpadBtn.TextColor3 = Color3.fromRGB(210, 225, 255)
	lockDpadBtn.Parent = udBox
	corner(lockDpadBtn, 6)
	addStroke(lockDpadBtn, 1.2, 0.35)
	registerPanel(lockDpadBtn)

	local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
	lockDpadBtn.MouseButton1Click:Connect(function()
		dpadLocked = not dpadLocked
		if dpadLocked then dragging = false dragInput = nil end
		lockDpadBtn.Text = dpadLocked and "TERKUNCI" or "KUNCI"
		lockDpadBtn.BackgroundColor3 = dpadLocked and Color3.fromRGB(140, 45, 60) or Color3.fromRGB(28, 30, 44)
		toast(dpadLocked and "Posisi D-Pad dikunci" or "Posisi D-Pad dibuka")
	end)

	hideDpadBtn.MouseButton1Click:Connect(function()
		dpadHidden = true
		udBox.Visible = false
		up, down = false, false
		for k in pairs(dPad) do dPad[k] = false end
		toast("D-Pad disembunyikan (Matikan & nyalakan fitur untuk memunculkan)")
	end)

	udBox.InputBegan:Connect(function(i)
		if not tpLocked and not dpadLocked and not dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging, dragInput, dragStart, startPos = true, i, i.Position, udBox.Position
		end
	end)
	uis.InputChanged:Connect(function(i)
		if dragging and not dpadLocked and (i == dragInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = i.Position - dragStart
			udBox.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	uis.InputEnded:Connect(function(i)
		if i == dragInput then
			dragging = false
			dragInput = nil
		end
	end)

	local dpadBtns = {}
	local function mkBtn(txt, xOff, yOff, key, phase)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(86, 56)
		b.Position = UDim2.fromOffset(xOff, yOff)
		b.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
		b.Text = txt
		b.Font = Enum.Font.GothamBold
		b.TextSize = 12
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = udBox
		corner(b, 9)
		addStroke(b, 1.5, phase)
		registerPanel(b)

		local activeTouches = {}
		local function syncState()
			local pressed = next(activeTouches) ~= nil
			dPad[key] = pressed
			b.BackgroundColor3 = pressed and Color3.fromRGB(60, 90, 150) or Color3.fromRGB(26, 26, 36)
		end

		b.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
				activeTouches[i] = true
				syncState()
			end
		end)
		uis.InputEnded:Connect(function(i)
			if activeTouches[i] then
				activeTouches[i] = nil
				syncState()
			end
		end)
		table.insert(dpadBtns, { btn = b, touches = activeTouches, key = key })
	end

	-- Layout D-Pad 2x Lipat
	mkBtn("ATAS", 10, 32, "U", 0.4)
	mkBtn("MAJU", 106, 32, "F", 0.1)
	mkBtn("BAWAH", 202, 32, "D", 0.8)

	mkBtn("KIRI", 10, 100, "L", 0.3)
	mkBtn("MUNDUR", 106, 100, "B", 0.5)
	mkBtn("KANAN", 202, 100, "R", 0.7)

	local prevFlyActive = false
	RunService.Heartbeat:Connect(function()
		local flyNow = (flying == true)
		if flyNow and not prevFlyActive then
			dpadHidden = false
		end
		prevFlyActive = flyNow

		local active = flyNow and not dpadHidden
		if udBox.Visible ~= active then
			udBox.Visible = active
			if not active then
				for _, item in ipairs(dpadBtns) do
					table.clear(item.touches)
					dPad[item.key] = false
					item.btn.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
				end
			end
		end
	end)
end

----------------------------------------------------------------
-- TAB 2: TELEPORT & ATTACH BAWAH TANAH
----------------------------------------------------------------
do
local function livePlayers(list)
	local out = {}
	for _, plr in ipairs(list) do
		if plr ~= player then
			local c = plr.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if r and h and h.Health > 0 then table.insert(out, plr) end
		end
	end
	return out
end

tpRandom = function()
	local _, root = getChar()
	if not root then return end
	local pool = livePlayers(Players:GetPlayers())
	if #pool == 0 then
		toast("Tidak ada pemain lain")
		return
	end
	local plr = pool[math.random(1, #pool)]
	local target = plr.Character.HumanoidRootPart
	root.AssemblyLinearVelocity = Vector3.zero
	root.CFrame = target.CFrame * CFrame.new(math.random(-3, 3), 0, 5)
	toast("TP ke " .. plr.DisplayName)
end

RunService.Heartbeat:Connect(function()
	if not attachOn then return end
	local char, root, hum = getChar()
	if not (char and root) then return end

	if not (tpTarget and tpTarget.Parent) then
		tpTarget = nil
	end

	local current = tpTarget
	if not current then
		local pool = livePlayers(Players:GetPlayers())
		current = pool[1]
	end

	local tr = current and current.Character and current.Character:FindFirstChild("HumanoidRootPart")
	if not tr then return end

	for _, p in ipairs(char:GetDescendants()) do
		if p:IsA("BasePart") and p.CanCollide then
			p.CanCollide = false
		end
	end
	if hum then hum.PlatformStand = true end
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.CFrame = CFrame.new(tr.Position.X, tr.Position.Y - 3 - tpDepth, tr.Position.Z)
end)

addHeader(tA, "TP PEMAIN")
addButton(tA, "TP Sayang Nyawa", tpRandom)
spectateToggle = addToggle(tA, "Spectate Target", function(on)
	spectateOn = on
	if on then
		if not (tpTarget and tpTarget.Parent and tpTarget.Character) then
			toast("Pilih 1 target dulu di daftar!")
			spectateToggle.set(false)
			return
		end
		toast("Mengintip " .. tpTarget.DisplayName)
	else
		local _, _, hum = getChar()
		if hum then camera.CameraSubject = hum end
		camera.CameraType = Enum.CameraType.Custom
	end
end)

attachToggle = addToggle(tA, "Attach Bawah Tanah", function(on)
	attachOn = on
	if on then
		local current = tpTarget or livePlayers(Players:GetPlayers())[1]
		if not current then
			toast("Target tidak ditemukan")
			attachToggle.set(false)
			return
		end
		toast("Menempel di bawah " .. current.DisplayName)
	else
		local _, _, hum = getChar()
		if hum then hum.PlatformStand = false end
	end
end)
addSlider(tA, tA, "Kedalaman Tanah", 1, 100, tpDepth, function(v) tpDepth = v end, " st", 500)
do
	addHeader(tA, "FOLLOW, ORBIT & AIM")
	local followOn, orbitOn, aimLockOn = false, false, false
	local orbitDist, orbitSpeed, orbitAngle = 6, 4, 0

	ext.followT = addToggle(tA, "Auto Follow Target", function(on)
		followOn = on
		if on then
			if not (tpTarget and tpTarget.Parent and tpTarget.Character) then
				toast("Pilih 1 target dulu di daftar kanan!")
				ext.followT.set(false)
				return
			end
			if orbitOn and ext.orbitT then ext.orbitT.set(false) end
			if attachOn and attachToggle then attachToggle.set(false) end
			toast("Mengikuti " .. tpTarget.DisplayName)
		end
	end)

	ext.orbitT = addToggle(tA, "Orbit Target", function(on)
		orbitOn = on
		if on then
			if not (tpTarget and tpTarget.Parent and tpTarget.Character) then
				toast("Pilih 1 target dulu di daftar kanan!")
				ext.orbitT.set(false)
				return
			end
			if followOn and ext.followT then ext.followT.set(false) end
			if attachOn and attachToggle then attachToggle.set(false) end
			toast("Mengorbit " .. tpTarget.DisplayName)
		end
	end)

	addSlider(tA, tA, "Jarak Follow/Orbit", 2, 30, orbitDist, function(v) orbitDist = v end, " st", 100)
	addSlider(tA, tA, "Kecepatan Orbit", 1, 15, orbitSpeed, function(v) orbitSpeed = v end, "", 50)

	ext.aimT = addToggle(tA, "Aim Lock Kamera", function(on)
		aimLockOn = on
		if on then
			if not (tpTarget and tpTarget.Parent and tpTarget.Character) then
				toast("Pilih 1 target dulu di daftar kanan!")
				ext.aimT.set(false)
				return
			end
			toast("Aim Lock: " .. tpTarget.DisplayName)
		end
	end)

	RunService.Heartbeat:Connect(function(dt)
		if not (followOn or orbitOn) then return end
		if not (tpTarget and tpTarget.Parent) then
			if followOn and ext.followT then ext.followT.set(false) end
			if orbitOn and ext.orbitT then ext.orbitT.set(false) end
			return
		end
		local _, root, hum = getChar()
		local tChar = tpTarget.Character
		local tr = tChar and tChar:FindFirstChild("HumanoidRootPart")
		local th = tChar and tChar:FindFirstChildOfClass("Humanoid")
		if not (root and hum and tr and th and th.Health > 0) then return end

		if followOn then
			local goalPos = (tr.CFrame * CFrame.new(0, 0, orbitDist)).Position
			if (root.Position - goalPos).Magnitude > 22 then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(goalPos, tr.Position)
			else
				hum:MoveTo(goalPos)
			end
		elseif orbitOn then
			orbitAngle = (orbitAngle + orbitSpeed * dt) % (math.pi * 2)
			local offset = Vector3.new(math.cos(orbitAngle) * orbitDist, 0, math.sin(orbitAngle) * orbitDist)
			local pos = tr.Position + offset
			root.AssemblyLinearVelocity = Vector3.zero
			root.AssemblyAngularVelocity = Vector3.zero
			root.CFrame = CFrame.lookAt(pos, Vector3.new(tr.Position.X, pos.Y, tr.Position.Z))
		end
	end)

	RunService.RenderStepped:Connect(function()
		if not aimLockOn then return end
		if not (tpTarget and tpTarget.Parent) then
			if ext.aimT then ext.aimT.set(false) end
			return
		end
		local tChar = tpTarget.Character
		local aimPart = tChar and (tChar:FindFirstChild("HumanoidRootPart") or tChar:FindFirstChild("Head"))
		local th = tChar and tChar:FindFirstChildOfClass("Humanoid")
		if aimPart and th and th.Health > 0 then
			camera.CFrame = CFrame.lookAt(camera.CFrame.Position, aimPart.Position)
		end
	end)

	do
		local flingOn = false
		local savedFlingCF = nil

		local function stopFling()
			flingOn = false
			local _, root, hum = getChar()
			if root then
				root.AssemblyLinearVelocity = Vector3.zero
				root.AssemblyAngularVelocity = Vector3.zero
				if savedFlingCF then
					root.CFrame = savedFlingCF
				end
			end
			if hum then
				hum.PlatformStand = false
			end
			savedFlingCF = nil
		end

		ext.flingT = addToggle(tA, "Fling Target", function(on)
			if on then
				if not (tpTarget and tpTarget.Parent and tpTarget.Character) then
					toast("Pilih 1 target dulu di daftar kanan!")
					ext.flingT.set(false)
					return
				end
				if attachOn and attachToggle then attachToggle.set(false) end
				local _, root = getChar()
				if root then savedFlingCF = root.CFrame end
				flingOn = true
				toast("Menabrak " .. tpTarget.DisplayName)
			else
				stopFling()
			end
		end)

		RunService.Stepped:Connect(function()
			if not flingOn then return end
			local char, root, hum = getChar()
			if not (char and root and hum) then return end
			if not (tpTarget and tpTarget.Parent) then
				ext.flingT.set(false)
				return
			end
			local tChar = tpTarget.Character
			local tr = tChar and tChar:FindFirstChild("HumanoidRootPart")
			local th = tChar and tChar:FindFirstChildOfClass("Humanoid")
			if not (tr and th and th.Health > 0) then
				ext.flingT.set(false)
				toast("Target mati / hilang")
				return
			end

			for _, p in ipairs(char:GetDescendants()) do
				if p:IsA("BasePart") then
					p.CanCollide = (p == root)
				end
			end
			hum.PlatformStand = true
			local pred = tr.Position + (tr.AssemblyLinearVelocity * 0.12)
			root.CFrame = CFrame.new(pred) * CFrame.Angles(math.rad(math.random(0, 360)), math.rad(math.random(0, 360)), 0)
			root.AssemblyAngularVelocity = Vector3.new(9999, 9999, 9999)
			root.AssemblyLinearVelocity = Vector3.new(0, 120, 0)
		end)
	end
end

RunService.Heartbeat:Connect(function()
	if not spectateOn then return end
	if not (tpTarget and tpTarget.Parent) then
		spectateToggle.set(false)
		toast("Spectate berhenti: target keluar")
		return
	end
	local char = tpTarget.Character
	local subj = char and (char:FindFirstChildOfClass("Humanoid") or char:FindFirstChild("HumanoidRootPart"))
	if subj and camera.CameraSubject ~= subj then
		camera.CameraSubject = subj
	end
end)

addHeader(tB, "TP MANUAL TARGET")
addButton(tB, "TP ke Target Pilihan", function()

	local myRoot = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not myRoot then return end
	if not (tpTarget and tpTarget.Parent and tpTarget.Character and tpTarget.Character:FindFirstChild("HumanoidRootPart")) then
		toast("Pilih 1 target dulu di daftar!")
		return
	end
	myRoot.AssemblyLinearVelocity = Vector3.zero
	myRoot.CFrame = tpTarget.Character.HumanoidRootPart.CFrame * CFrame.new(0, 0, 3)
	toast("TP ke " .. tpTarget.DisplayName)
end)

addHeader(tB, "PILIH 1 TARGET TP")
local tpListFrame = Instance.new("Frame")
tpListFrame.Size = UDim2.new(1, 0, 0, 0)
tpListFrame.AutomaticSize = Enum.AutomaticSize.Y
tpListFrame.BackgroundTransparency = 1
tpListFrame.LayoutOrder = nextOrder()
tpListFrame.Parent = tB

local tpListLayout = Instance.new("UIListLayout", tpListFrame)
tpListLayout.Padding = UDim.new(0, 5)
tpListLayout.SortOrder = Enum.SortOrder.LayoutOrder

local function renderTpTargets()
	for _, c in ipairs(tpListFrame:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local selected = (tpTarget == plr)
			local btn = Instance.new("TextButton")
			btn.Size = UDim2.new(1, 0, 0, 30)
			btn.BackgroundColor3 = selected and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(26, 26, 36)
			btn.Text = plr.DisplayName .. " (@" .. plr.Name .. ")"
			btn.Font = Enum.Font.GothamMedium
			btn.TextSize = 12
			btn.TextColor3 = Color3.new(1, 1, 1)
			btn.TextTruncate = Enum.TextTruncate.AtEnd
			btn.Parent = tpListFrame
			corner(btn, 9)
			registerPanel(btn)

			btn.MouseButton1Click:Connect(function()
				if tpTarget == plr then
					tpTarget = nil
					toast("Target TP dilepas")
				else
					tpTarget = plr
					if attachOn then
						toast("Attach pindah ke " .. plr.DisplayName)
					else
						toast("Target TP: " .. plr.DisplayName)
					end
				end
				renderTpTargets()
			end)
		end
	end
end

Players.PlayerAdded:Connect(function() task.wait(0.2) renderTpTargets() end)
Players.PlayerRemoving:Connect(function(plr)
	if tpTarget == plr then tpTarget = nil end
	task.wait(0.1)
	renderTpTargets()
end)
renderTpTargets()

tpBtn = Instance.new("TextButton")
tpBtn.Name = "TPShortcut"
tpBtn.Size = UDim2.fromOffset(54, 54)
tpBtn.Position = UDim2.new(1, -150, 0.5, -27)
tpBtn.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
tpBtn.Text = "TP"
tpBtn.Font = Enum.Font.GothamBlack
tpBtn.TextSize = 16
tpBtn.TextColor3 = Color3.new(1, 1, 1)
tpBtn.Visible = false
tpBtn.Parent = gui
corner(tpBtn, 27)
addStroke(tpBtn, 2.5, 0.5)

addHeader(pB, "KUNCI POP-UP")
addToggle(pB, "Kunci Pop-up", function(on)
	tpLocked = on
	toast(on and "Semua pop-up dikunci" or "Pop-up dibuka")
end)
end

----------------------------------------------------------------
-- TAB 3 & 4: VISUAL (HITBOX) & TARGET (ESP)
----------------------------------------------------------------
local espObjs = {}
local function escapeRich(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function clearEsp(plr)
	local e = espObjs[plr]
	if e then
		if e.gui then e.gui:Destroy() end
		if e.hl then e.hl:Destroy() end
		espObjs[plr] = nil
	end
end

local function buildEsp(plr)
	if plr == player then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end
	clearEsp(plr)

	local bb = Instance.new("BillboardGui")
	bb.Name = "ESP_" .. plr.Name
	bb.Adornee = head
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(120, 34)
	bb.StudsOffset = Vector3.new(0, 2.8, 0)
	bb.MaxDistance = 5000
	bb.Parent = gui

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(12, 12, 18)
	pill.BackgroundTransparency = 0.35
	pill.BorderSizePixel = 0
	pill.Parent = bb
	corner(pill, 8)
	local ps = Instance.new("UIStroke", pill)
	ps.Thickness = 1.5
	table.insert(rgbStrokes, { ps, 0.3 })

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -8, 1, 0)
	label.Position = UDim2.fromOffset(4, 0)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = escapeRich(plr.DisplayName)
	label.Parent = pill

	local hl = Instance.new("Highlight")
	hl.Adornee = char
	hl.FillTransparency = 1
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = char

	espObjs[plr] = { gui = bb, hl = hl, label = label, ps = ps }
end

local function isTarget(plr)
	for _, t in ipairs(targets) do
		if t == plr then return true end
	end
	return false
end

local targetEspObjs = {}

local function clearTargetEsp(plr)
	local e = targetEspObjs[plr]
	if e then
		if e.gui then e.gui:Destroy() end
		if e.hl then e.hl:Destroy() end
		targetEspObjs[plr] = nil
	end
end

local function buildTargetEsp(plr)
	if plr == player then return end
	local char = plr.Character
	local head = char and (char:FindFirstChild("Head") or char:FindFirstChild("HumanoidRootPart"))
	if not head then return end
	clearTargetEsp(plr)

	local bb = Instance.new("BillboardGui")
	bb.Name = "TargetESP_" .. plr.Name
	bb.Adornee = head
	bb.AlwaysOnTop = true
	bb.Size = UDim2.fromOffset(130, 36)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.MaxDistance = 5000
	bb.Parent = gui

	local pill = Instance.new("Frame")
	pill.Size = UDim2.fromScale(1, 1)
	pill.BackgroundColor3 = Color3.fromRGB(28, 22, 10)
	pill.BackgroundTransparency = 0.25
	pill.BorderSizePixel = 0
	pill.Parent = bb
	corner(pill, 8)
	local ps = Instance.new("UIStroke", pill)
	ps.Thickness = 1.8
	ps.Color = Color3.fromRGB(255, 200, 40)

	local label = Instance.new("TextLabel")
	label.Size = UDim2.new(1, -8, 1, 0)
	label.Position = UDim2.fromOffset(4, 0)
	label.BackgroundTransparency = 1
	label.RichText = true
	label.Font = Enum.Font.GothamBold
	label.TextSize = 13
	label.TextColor3 = Color3.fromRGB(255, 215, 90)
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Text = escapeRich(plr.DisplayName)
	label.Parent = pill

	local hl = Instance.new("Highlight")
	hl.Adornee = char
	hl.FillColor = Color3.fromRGB(255, 200, 40)
	hl.FillTransparency = 0.75
	hl.OutlineColor = Color3.fromRGB(255, 215, 60)
	hl.OutlineTransparency = 0
	hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	hl.Parent = char

	targetEspObjs[plr] = { gui = bb, hl = hl, label = label }
end

local function espWanted(plr)
	return plr ~= player and espOn
end

local function refreshEsp()
	for _, plr in ipairs(Players:GetPlayers()) do
		if espWanted(plr) then
			if not espObjs[plr] then buildEsp(plr) end
		else
			clearEsp(plr)
		end

		if targetEspOn and plr ~= player and isTarget(plr) then
			if not targetEspObjs[plr] then buildTargetEsp(plr) end
		else
			clearTargetEsp(plr)
		end
	end
end

local function hookPlayer(plr)
	if plr == player then return end
	track(plr.CharacterAdded:Connect(function()
		if espWanted(plr) then
			task.wait(0.3)
			buildEsp(plr)
		end
	end))
end
for _, p in ipairs(Players:GetPlayers()) do hookPlayer(p) end
track(Players.PlayerAdded:Connect(hookPlayer))
track(Players.PlayerRemoving:Connect(clearEsp))

do
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not (espOn or targetEspOn) then return end
		acc += dt
		if acc < 0.1 then return end
		acc = 0

		local _, myRoot = getChar()
		for plr, e in pairs(espObjs) do
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not espWanted(plr) then
				clearEsp(plr)
			elseif not root or not e.gui.Adornee or not e.gui.Adornee.Parent then
				clearEsp(plr)
				if char and espWanted(plr) then task.defer(buildEsp, plr) end
			elseif myRoot then
				local d = math.floor((root.Position - myRoot.Position).Magnitude + 0.5)
				local nameCol = isTarget(plr) and "rgb(255,215,90)" or "rgb(255,255,255)"
				e.label.Text = string.format(
					'<font color="%s"><b>%s</b></font>\n<font size="11" color="rgb(185,185,205)">%d m</font>',
					nameCol, escapeRich(plr.DisplayName), d
				)
				e.hl.OutlineColor = e.ps.Color
			end
		end
			for plr, e in pairs(targetEspObjs) do
			local char = plr.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if not (targetEspOn and isTarget(plr)) then
				clearTargetEsp(plr)
			elseif not root or not e.gui.Adornee or not e.gui.Adornee.Parent then
				clearTargetEsp(plr)
				if char and targetEspOn and isTarget(plr) then task.defer(buildTargetEsp, plr) end
			elseif myRoot then
				local d = math.floor((root.Position - myRoot.Position).Magnitude + 0.5)
				e.label.Text = string.format(
					'<font color="rgb(255,215,90)"><b>[TARGET] %s</b></font>\n<font size="11" color="rgb(255,240,180)">%d m</font>',
					escapeRich(plr.DisplayName), d
				)
			end
		end
	end)
end

-- Skeleton & Hide Avatar
local avatarSaved = {}
local skelObjs = {}
skelFolder = Instance.new("Folder")
skelFolder.Name = "ZeFeraSkeleton"
skelFolder.Parent = gui

local R15_BONES = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6_BONES = {
    {"Head", "Torso", Vector3.zero, Vector3.new(0, -0.9, 0)},
    {"Torso", "Torso", Vector3.new(-1.5, 0.75, 0), Vector3.new(1.5, 0.75, 0)},
    {"Left Arm", "Left Arm", Vector3.new(0, 0.75, 0), Vector3.new(0, -0.9, 0)},
    {"Right Arm", "Right Arm", Vector3.new(0, 0.75, 0), Vector3.new(0, -0.9, 0)},
    {"Torso", "Torso", Vector3.new(-0.5, -0.9, 0), Vector3.new(0.5, -0.9, 0)},
    {"Left Leg", "Left Leg", Vector3.new(0, 0.9, 0), Vector3.new(0, -0.95, 0)},
    {"Right Leg", "Right Leg", Vector3.new(0, 0.9, 0), Vector3.new(0, -0.95, 0)},
}

local function hideAvatar(char)
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Name ~= "HumanoidRootPart" then
				if avatarSaved[d] == nil and d.Transparency < 1 then
					avatarSaved[d] = d.Transparency
				end
				d.Transparency = 1
			end
		elseif d:IsA("Decal") or d:IsA("Texture") then
			if avatarSaved[d] == nil and d.Transparency < 1 then
				avatarSaved[d] = d.Transparency
			end
			d.Transparency = 1
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum and avatarSaved[hum] == nil then
		avatarSaved[hum] = hum.DisplayDistanceType
		hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end
end

local function restoreAvatars()
	for inst, v in pairs(avatarSaved) do
		if inst and inst.Parent then
			pcall(function()
				if inst:IsA("Humanoid") then
					inst.DisplayDistanceType = v
				else
					inst.Transparency = v
				end
			end)
		end
	end
	table.clear(avatarSaved)
end

local function clearSkeleton(plr)
	local sk = skelObjs[plr]
	if sk then
		for _, b in ipairs(sk.bones) do b.box:Destroy() end
		skelObjs[plr] = nil
	end
end

local function clearAllSkeletons()
	for plr in pairs(skelObjs) do clearSkeleton(plr) end
end

local function buildSkeleton(plr)
	clearSkeleton(plr)
	local char = plr.Character
	if not char then return end
	local list = char:FindFirstChild("UpperTorso") and R15_BONES or R6_BONES
	local bones = {}
	for _, pair in ipairs(list) do
		local pa, pb = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
		if pa and pb and pa:IsA("BasePart") and pb:IsA("BasePart") then
			local box = Instance.new("BoxHandleAdornment")
			box.Adornee = pa
			box.AlwaysOnTop = true
			box.ZIndex = 5
			box.Size = Vector3.new(0.14, 0.14, 0.5)
			box.Transparency = 0
			box.Color3 = Color3.new(1, 1, 1)
			box.Parent = skelFolder
			table.insert(bones, { a = pa, b = pb, oa = pair[3] or Vector3.zero, ob = pair[4] or Vector3.zero, box = box })
		end
	end
	skelObjs[plr] = { char = char, bones = bones }
end

local function skelWanted(plr)
	if plr == player then return false end
	if skelOnlyTarget then return isTarget(plr) end
	return skelOn
end

do
	local acc = 0
	RunService.Heartbeat:Connect(function(dt)
		acc += dt
		if acc < 0.3 then return end
		acc = 0
		if skelFolder and not skelFolder.Parent then
			skelFolder.Parent = gui
		end
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local char = plr.Character
				local hum = char and char:FindFirstChildOfClass("Humanoid")
				local alive = hum ~= nil and hum.Health > 0
				if avatarHideOn and char then hideAvatar(char) end
				if skelWanted(plr) and char and alive then
					local sk = skelObjs[plr]
					local broken = not sk or sk.char ~= char or #sk.bones == 0 or (sk.bones[1] and not sk.bones[1].a.Parent)
					if broken then
						buildSkeleton(plr)
					end
				elseif skelObjs[plr] then
					clearSkeleton(plr)
				end
			end
		end
		for plr in pairs(skelObjs) do
			if not plr.Parent then clearSkeleton(plr) end
		end
	end)

		local skelCols = {
		Color3.fromRGB(255, 255, 255), -- Putih
		Color3.fromRGB(255, 55, 75),   -- Merah
		Color3.fromRGB(60, 150, 255),  -- Biru
		Color3.fromRGB(255, 220, 50),  -- Kuning
	}

	RunService.RenderStepped:Connect(function()
		if not (skelOn or skelOnlyTarget) then return end
		local t = (tick() * 1.2) % #skelCols
		local idx = math.floor(t) + 1
		local nxt = (idx % #skelCols) + 1
		local col = skelCols[idx]:Lerp(skelCols[nxt], t % 1)

		for _, sk in pairs(skelObjs) do
			for _, b in ipairs(sk.bones) do
				if b.a and b.a.Parent and b.b and b.b.Parent then
					local p1 = b.a.CFrame:PointToWorldSpace(b.oa)
					local p2 = b.b.CFrame:PointToWorldSpace(b.ob)
					local dist = (p1 - p2).Magnitude
					if dist > 0.01 then
						local mid = (p1 + p2) * 0.5
						b.box.Color3 = col
						b.box.Size = Vector3.new(0.1, 0.1, dist)
						b.box.CFrame = b.a.CFrame:ToObjectSpace(CFrame.lookAt(mid, p2))
					end
				end
			end
		end
	end)
end

do
	local MAX_TARGETS = 3
	addHeader(rA, "CARI PLAYER")

	local searchBox = Instance.new("TextBox")
	searchBox.Size = UDim2.new(1, 0, 0, 34)
	searchBox.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	searchBox.Font = Enum.Font.GothamBold
	searchBox.TextSize = 13
	searchBox.TextColor3 = Color3.new(1, 1, 1)
	searchBox.PlaceholderText = "Cari username / display name"
	searchBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	searchBox.Text = ""
	searchBox.ClearTextOnFocus = false
	searchBox.LayoutOrder = nextOrder()
	searchBox.Parent = rA
	corner(searchBox, 10)
	addStroke(searchBox, 1.5, 0.2)
	registerPanel(searchBox)

	local function makeListFrame(parent)
		local f = Instance.new("Frame")
		f.Size = UDim2.new(1, 0, 0, 0)
		f.AutomaticSize = Enum.AutomaticSize.Y
		f.BackgroundTransparency = 1
		f.LayoutOrder = nextOrder()
		f.Parent = parent
		local l = Instance.new("UIListLayout", f)
		l.Padding = UDim.new(0, 5)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		return f
	end

	local function listButton(parent, text, color, cb)
		local b = Instance.new("TextButton")
		b.Size = UDim2.new(1, 0, 0, 28)
		b.BackgroundColor3 = color
		b.Text = text
		b.Font = Enum.Font.GothamMedium
		b.TextSize = 12
		b.TextColor3 = Color3.new(1, 1, 1)
		b.TextTruncate = Enum.TextTruncate.AtEnd
		b.Parent = parent
		corner(b, 8)
		b.MouseButton1Click:Connect(cb)
		return b
	end

	local function clearList(f)
		for _, c in ipairs(f:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
	end

	local function listLabel(parent, text)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, 22)
		l.BackgroundTransparency = 1
		l.Text = text
		l.Font = Enum.Font.GothamMedium
		l.TextSize = 11
		l.TextColor3 = Color3.fromRGB(150, 150, 170)
		l.TextXAlignment = Enum.TextXAlignment.Left
		l.Parent = parent
	end

	local resultsFrame = makeListFrame(rA)
	addHeader(rB, "TARGET TERPILIH")
	local targetsFrame = makeListFrame(rB)

	local refreshResults
	local function refreshTargets()
		for i = #targets, 1, -1 do
			if not targets[i].Parent then table.remove(targets, i) end
		end
		clearList(targetsFrame)
		if #targets == 0 then
			listLabel(targetsFrame, "Belum ada target (maks " .. MAX_TARGETS .. ")")
		end
		for _, plr in ipairs(targets) do
			listButton(targetsFrame, plr.DisplayName .. " (@" .. plr.Name .. ")  [x]", Color3.fromRGB(100, 40, 55), function()
				for i, t in ipairs(targets) do
					if t == plr then table.remove(targets, i) break end
				end
				refreshTargets()
			end)
		end
		refreshEsp()
		if refreshResults then refreshResults() end
	end

	refreshResults = function()
		clearList(resultsFrame)
		local q = string.lower(searchBox.Text)
		local list = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= player then
				local hay = string.lower(plr.Name .. " " .. plr.DisplayName)
				if q == "" or string.find(hay, q, 1, true) then table.insert(list, plr) end
			end
		end
		table.sort(list, function(a, b) return string.lower(a.DisplayName) < string.lower(b.DisplayName) end)
		if #list == 0 then listLabel(resultsFrame, "Tidak ada hasil") end
		for i = 1, #list do
			local plr = list[i]
			local color = isTarget(plr) and Color3.fromRGB(40, 100, 60) or Color3.fromRGB(26, 26, 36)
			listButton(resultsFrame, plr.DisplayName .. " (@" .. plr.Name .. ")", color, function()
				if isTarget(plr) then
					for k, t in ipairs(targets) do
						if t == plr then table.remove(targets, k) break end
					end
				elseif #targets >= MAX_TARGETS then
					toast("Target penuh (maks " .. MAX_TARGETS .. ")")
					return
				else
					table.insert(targets, plr)
				end
				refreshTargets()
			end)
		end
	end

	searchBox:GetPropertyChangedSignal("Text"):Connect(function() refreshResults() end)
	track(Players.PlayerAdded:Connect(function() task.wait(0.3) refreshResults() end))
	track(Players.PlayerRemoving:Connect(function() task.defer(refreshTargets) end))

	addHeader(rB, "PENGATURAN ESP")
	espToggle = addToggle(rB, "ESP Nama + Jarak", function(on)
		espOn = on
		refreshEsp()
	end)
	targetEspToggle = addToggle(rB, "ESP Target", function(on)
		targetEspOn = on
		refreshEsp()
	end)
	skelToggle = addToggle(rB, "Skeleton ESP", function(on)
		skelOn = on
		if not on and not skelOnlyTarget then clearAllSkeletons() end
	end)
	addToggle(rB, "Skeleton Hanya Target", function(on)
		skelOnlyTarget = on
		if on and #targets == 0 then
			toast("Pilih target dulu di kolom kiri!")
		end
		if not on and not skelOn then clearAllSkeletons() end
	end)
		do
		local tracerOn, tracerOnlyTarget = false, false
		local tracerLines = {}
		local tracerFolder = Instance.new("Folder")
		tracerFolder.Name = "ZeFeraTracers"
		tracerFolder.Parent = tintGui

		local function hideAllTracers()
			for _, line in pairs(tracerLines) do
				line.Visible = false
			end
		end

		ext.tracerT = addToggle(rB, "Tracer ESP", function(on)
			tracerOn = on
			if not on and not tracerOnlyTarget then hideAllTracers() end
		end)

		ext.tracerOnlyT = addToggle(rB, "Tracer Hanya Target", function(on)
			tracerOnlyTarget = on
			if on and #targets == 0 then
				toast("Pilih target dulu di kolom kiri!")
			end
			if not on and not tracerOn then hideAllTracers() end
		end)

		track(Players.PlayerRemoving:Connect(function(plr)
			if tracerLines[plr] then
				tracerLines[plr]:Destroy()
				tracerLines[plr] = nil
			end
		end))

		RunService.RenderStepped:Connect(function()
			if not (tracerOn or tracerOnlyTarget) then return end
			local vp = camera.ViewportSize
			local origin = Vector2.new(vp.X * 0.5, vp.Y - 6)

			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= player then
					local target = isTarget(plr)
					local wanted = tracerOnlyTarget and target or tracerOn
					local char = plr.Character
					local root = char and char:FindFirstChild("HumanoidRootPart")
					local hum = char and char:FindFirstChildOfClass("Humanoid")

					if wanted and root and hum and hum.Health > 0 then
						local pos, onScreen = camera:WorldToViewportPoint(root.Position)
						if pos.Z < 0 then
							pos = Vector3.new(vp.X - pos.X, vp.Y - 6, pos.Z)
						end
						local dest = Vector2.new(math.clamp(pos.X, 0, vp.X), math.clamp(pos.Y, 0, vp.Y))
						local delta = dest - origin
						local dist = delta.Magnitude

						if dist > 4 and (onScreen or pos.Z < 0) then
							local line = tracerLines[plr]
							if not line then
								line = Instance.new("Frame")
								line.AnchorPoint = Vector2.new(0.5, 0.5)
								line.BorderSizePixel = 0
								line.Parent = tracerFolder
								tracerLines[plr] = line
							end
							local phase = math.floor(tick() * 3) % 3
							local triColor = (phase == 0 and Color3.fromRGB(255, 45, 95))
								or (phase == 1 and Color3.fromRGB(0, 245, 255))
								or Color3.fromRGB(255, 235, 35)
							local mid = (origin + dest) * 0.5
							line.Position = UDim2.fromOffset(mid.X, mid.Y)
							line.Size = UDim2.fromOffset(dist, target and 2.5 or 1.8)
							line.Rotation = math.deg(math.atan2(delta.Y, delta.X))
							line.BackgroundColor3 = triColor
							line.BackgroundTransparency = target and 0.08 or 0.18
							line.Visible = true
						elseif tracerLines[plr] then
							tracerLines[plr].Visible = false
						end
					elseif tracerLines[plr] then
						tracerLines[plr].Visible = false
					end
				end
			end
		end)
	end
end

addHeader(vA, "KAMERA")
do
	local function resetZoom()
		player.CameraMinZoomDistance = 0.5
		player.CameraMaxZoomDistance = 400
	end

	ext.f3T = addToggle(vA, "Paksa Orang Ketiga", function(on)
		ext.f3 = on
		if on then
			if ext.f1 and ext.f1T then ext.f1T.set(false) end
			player.CameraMinZoomDistance = 8
			player.CameraMaxZoomDistance = ext.zoom
		else
			if not ext.f1 then resetZoom() end
		end
	end)

	ext.f1T = addToggle(vA, "Paksa Orang Pertama", function(on)
		ext.f1 = on
		if on then
			if ext.f3 and ext.f3T then ext.f3T.set(false) end
			player.CameraMinZoomDistance = 0.5
			player.CameraMaxZoomDistance = 0.5
		else
			if not ext.f3 then resetZoom() end
		end
	end)

	addSlider(vA, vA, "Jarak Zoom 3rd", 30, 1000, ext.zoom, function(v)
		ext.zoom = v
		if ext.f3 then
			player.CameraMaxZoomDistance = ext.zoom
		end
	end, "", 500)
end

do

	local popperMod = nil
	local origPopperUpdate = nil
	local origOcclusion = player.DevCameraOcclusionMode

	local function hookPopper()
		if popperMod then return true end
		local ok = pcall(function()
			local ps = player:FindFirstChild("PlayerScripts")
			local pm = ps and ps:FindFirstChild("PlayerModule")
			local cm = pm and pm:FindFirstChild("CameraModule")
			local pop = cm and cm:FindFirstChild("Poppercam")
			if pop then
				popperMod = require(pop)
				if popperMod and type(popperMod.Update) == "function" then
					origPopperUpdate = popperMod.Update
				end
			end
		end)
		return ok and popperMod ~= nil and origPopperUpdate ~= nil
	end

	addToggle(vA, "Kamera Tembus Dinding", function(on)

		if on then
			origOcclusion = player.DevCameraOcclusionMode
			pcall(function()
				player.DevCameraOcclusionMode = Enum.DevCameraOcclusionMode.Invisicam
			end)
			if hookPopper() then
				popperMod.Update = function(_, _, desiredCFrame, desiredFocus)
					return desiredCFrame, desiredFocus
				end
			end
			toast("Kamera Tembus Dinding: AKTIF")
		else
			pcall(function()
				player.DevCameraOcclusionMode = origOcclusion
			end)
			if popperMod and origPopperUpdate then
				popperMod.Update = origPopperUpdate
			end
			toast("Kamera Tembus Dinding: MATI")
		end
	end)
end

-- Hitbox Bulat (Tab VISUAL)
local hbSaved = setmetatable({}, { __mode = "k" })

local function restoreHb(part, s)
	if part and part.Parent then
		pcall(function()
			part.Size = s.Size
			part.Shape = s.Shape
			part.Transparency = s.Transparency
			part.CanCollide = s.CanCollide
			part.Material = s.Material
			part.Color = s.Color
		end)
	end
	hbSaved[part] = nil
end

local function restoreAllHb()
	for part, s in pairs(hbSaved) do restoreHb(part, s) end
end

addHeader(vB, "HITBOX")
local hbToggle = addToggle(vB, "Hitbox Bulat", function(on)
	hbOn = on
	if not on then restoreAllHb() end
end)
addToggle(vB, "Sembunyikan Hitbox", function(on) hbHide = on end)

addHeader(vB, "ZONA & UKURAN")
local tintToggle = addToggle(vB, "Zona Hitbox", function(on) tintOn = on end)
tintToggle.set(true)
addSlider(vB, vB, "Kekuatan Zona", 10, 90, tintStrength, function(v) tintStrength = v end, "%")
addSlider(vB, vB, "Besar Hitbox", 2, 350, hbSize, function(v) hbSize = v end, " st")
addSlider(vB, vB, "Transparansi Hitbox", 0, 100, math.floor(hbTrans * 100), function(v) hbTrans = v / 100 end, "%")

RunService.Heartbeat:Connect(function()
	if not hbOn then
		if next(hbSaved) then restoreAllHb() end
		tintTarget = 1
		return
	end
	local hbColor = Color3.fromRGB(255, 60, 120)
	local camPos = camera.CFrame.Position
	local insideColor = nil
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= player then
			local char = plr.Character
			local hrp = char and char:FindFirstChild("HumanoidRootPart")
						if hrp and hrp:IsA("BasePart") then
				if not hbSaved[hrp] then
					local ok, shape = pcall(function() return hrp.Shape end)
					hbSaved[hrp] = {
						Size = hrp.Size,
						Shape = ok and shape or Enum.PartType.Block,
						Transparency = hrp.Transparency,
						CanCollide = hrp.CanCollide,
						Material = hrp.Material,
						Color = hrp.Color,
					}
				end
				hrp.Size = Vector3.new(hbSize, hbSize, hbSize)
				pcall(function() hrp.Shape = Enum.PartType.Ball end)
				hrp.CanCollide = false
				if hbHide then
					hrp.Transparency = 1
				else
					hrp.Transparency = hbTrans
					hrp.Material = Enum.Material.Neon
					hrp.Color = hbColor
					if (hrp.Position - camPos).Magnitude < hbSize / 2 then insideColor = hbColor end
				end
			end
		end
	end
	if insideColor and tintOn then
		tintTarget = 1 - tintStrength / 100
		tintColor = insideColor
	else
		tintTarget = 1
	end
end)

----------------------------------------------------------------
-- TAB 5: OPTIMASI
----------------------------------------------------------------
do
local savedLight
addHeader(oA, "PENCAHAYAAN")
darkToggle = addToggle(oA, "Anti Gelap", function(on)
	if on then
		savedLight = {
			Brightness = Lighting.Brightness,
			ClockTime = Lighting.ClockTime,
			FogEnd = Lighting.FogEnd,
			GlobalShadows = Lighting.GlobalShadows,
			Ambient = Lighting.Ambient,
			OutdoorAmbient = Lighting.OutdoorAmbient,
		}
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.FogEnd = 1e6
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
	elseif savedLight then
		for k, v in pairs(savedLight) do Lighting[k] = v end
	end
end)

do
	local blurOn = false
	local blurSaved = {}
	local fogSaved = nil
	local blurConns = {}

	local function stripBlur(inst)
		if inst:IsA("BlurEffect") or inst:IsA("DepthOfFieldEffect") then
			if inst.Enabled then
				if blurSaved[inst] == nil then blurSaved[inst] = { Enabled = true } end
				inst.Enabled = false
			end
		elseif inst:IsA("Atmosphere") then
			if blurSaved[inst] == nil then
				blurSaved[inst] = { Density = inst.Density, Haze = inst.Haze }
			end
			inst.Density = 0
			inst.Haze = 0
		end
	end

	local function applyBlur()
		blurOn = true
		fogSaved = { FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart }
		Lighting.FogEnd = 1e6
		Lighting.FogStart = 1e6
		for _, root in ipairs({ Lighting, camera }) do
			if root then
				for _, d in ipairs(root:GetDescendants()) do pcall(stripBlur, d) end
				table.insert(blurConns, root.DescendantAdded:Connect(function(d)
					if blurOn then pcall(stripBlur, d) end
				end))
			end
		end
	end

	local function revertBlur()
		blurOn = false
		for _, c in ipairs(blurConns) do pcall(function() c:Disconnect() end) end
		table.clear(blurConns)
		if fogSaved then
			pcall(function()
				Lighting.FogEnd = fogSaved.FogEnd
				Lighting.FogStart = fogSaved.FogStart
			end)
			fogSaved = nil
		end
		for inst, props in pairs(blurSaved) do
			if inst and inst.Parent then
				pcall(function()
					for k, v in pairs(props) do inst[k] = v end
				end)
			end
		end
		table.clear(blurSaved)
	end

	addToggle(oA, "Hapus Kabut", function(on)
		if on then
			applyBlur()
			toast("Hapus Kabut: AKTIF")
		else
			revertBlur()
			toast("Hapus Kabut: MATI")
		end
	end)
end

do
	local timeOn = false
	local customTime = 12
	local origClock = nil

	ext.timeT = addToggle(oA, "Time Changer", function(on)
		timeOn = on
		if on then
			origClock = Lighting.ClockTime
			Lighting.ClockTime = customTime
		elseif origClock ~= nil then
			Lighting.ClockTime = origClock
			origClock = nil
		end
	end)

	addSlider(oA, oA, "Jam Map", 0, 24, customTime, function(v)
		customTime = v
		if timeOn then Lighting.ClockTime = customTime end
	end, ":00")

	RunService.Heartbeat:Connect(function()
		if timeOn and math.abs(Lighting.ClockTime - customTime) > 0.05 then
			Lighting.ClockTime = customTime
		end
	end)
end


addHeader(oA, "AVATAR PLAYER LAIN")
avatarToggle = addToggle(oA, "Hide Avatar", function(on)
	avatarHideOn = on
	if not on then restoreAvatars() end
end)

addHeader(oB, "PERFORMA")
do
	local gfxOn = false
	local gfxSaved = setmetatable({}, { __mode = "k" })
	local gfxEnv, gfxTerr
	local gfxConns = {}

	local function gfxStrip(inst)
		local props
		if inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Beam") or inst:IsA("PostEffect")
			or inst:IsA("Clouds") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") then
			if inst.Enabled then
				props = { Enabled = true }
				inst.Enabled = false
			end
		elseif inst:IsA("Atmosphere") then
			props = { Density = inst.Density, Haze = inst.Haze }
			inst.Density = 0
			inst.Haze = 0
		elseif inst:IsA("BasePart") and not inst:IsA("Terrain") and inst.CastShadow and inst.Name ~= "HumanoidRootPart" then
			props = { CastShadow = true }
			inst.CastShadow = false
		end
		if props and not gfxSaved[inst] then gfxSaved[inst] = props end
	end

	local function gfxApply()
		gfxOn = true
		gfxEnv, gfxTerr = {}, {}
		local lightProps = { GlobalShadows = false, FogEnd = 1e6, FogStart = 1e6, ShadowSoftness = 0 }
		for k, v in pairs(lightProps) do
			pcall(function()
				gfxEnv[k] = Lighting[k]
				Lighting[k] = v
			end)
		end
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			local tp = { WaterWaveSize = 0, WaterWaveSpeed = 0, WaterReflectance = 0 }
			for k, v in pairs(tp) do
				pcall(function()
					gfxTerr[k] = terrain[k]
					terrain[k] = v
				end)
			end
		end
		for _, d in ipairs(Lighting:GetDescendants()) do pcall(gfxStrip, d) end
		table.insert(gfxConns, workspace.DescendantAdded:Connect(function(d) pcall(gfxStrip, d) end))
		table.insert(gfxConns, Lighting.DescendantAdded:Connect(function(d) pcall(gfxStrip, d) end))
		task.spawn(function()
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if not gfxOn then return end
				pcall(gfxStrip, d)
				n += 1
				if n % 300 == 0 then task.wait() end
			end
		end)
	end

	local function gfxRevert()
		gfxOn = false
		for _, c in ipairs(gfxConns) do c:Disconnect() end
		gfxConns = {}
		if gfxEnv then
			for k, v in pairs(gfxEnv) do pcall(function() Lighting[k] = v end) end
			gfxEnv = nil
		end
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and gfxTerr then
			for k, v in pairs(gfxTerr) do pcall(function() terrain[k] = v end) end
		end
		gfxTerr = nil
		task.spawn(function()
			local n = 0
			for inst, props in pairs(gfxSaved) do
				pcall(function()
					for k, v in pairs(props) do inst[k] = v end
				end)
				gfxSaved[inst] = nil
				n += 1
				if n % 300 == 0 then task.wait() end
			end
		end)
	end

		gfxToggle = addToggle(oB, "Hapus Efek & Bayangan", function(on)
		if on then gfxApply() else gfxRevert() end
	end)
end

do
	local xOn = false
	local xSaved = setmetatable({}, { __mode = "k" })
	local xTerr, xQuality
	local xConns = {}

	local function xStrip(inst)
		if inst.Name == "AirwalkPlatform" then return end
		if inst.Parent and inst.Parent:FindFirstChildOfClass("Humanoid") then return end

		if inst:IsA("BasePart") and not inst:IsA("Terrain") then
			if not xSaved[inst] then
				xSaved[inst] = { mat = inst.Material, ref = inst.Reflectance }
			end
			inst.Material = Enum.Material.SmoothPlastic
			inst.Reflectance = 0
		elseif inst:IsA("Decal") or inst:IsA("Texture") then
			if xSaved[inst] == nil then
				xSaved[inst] = inst.Transparency
			end
			inst.Transparency = 1
		elseif inst:IsA("PointLight") or inst:IsA("SpotLight") or inst:IsA("SurfaceLight") then
			if xSaved[inst] == nil then
				xSaved[inst] = inst.Enabled
			end
			inst.Enabled = false
		end
	end

	local function xApply()
		xOn = true
		xTerr = {}
		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			pcall(function()
				xTerr.Decoration = terrain.Decoration
				terrain.Decoration = false
			end)
		end
		pcall(function()
			local r = settings().Rendering
			xQuality = r.QualityLevel
			r.QualityLevel = Enum.QualityLevel.Level01
		end)
		if setfpscap then pcall(setfpscap, 999) end

		table.insert(xConns, workspace.DescendantAdded:Connect(function(d)
			if xOn then pcall(xStrip, d) end
		end))
		task.spawn(function()
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if not xOn then return end
				pcall(xStrip, d)
				n += 1
				if n % 350 == 0 then task.wait() end
			end
		end)
	end

	local function xRevert()
		xOn = false
		for _, c in ipairs(xConns) do pcall(function() c:Disconnect() end) end
		table.clear(xConns)

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain and xTerr then
			for k, v in pairs(xTerr) do pcall(function() terrain[k] = v end) end
		end
		xTerr = nil
		if xQuality then
			pcall(function() settings().Rendering.QualityLevel = xQuality end)
			xQuality = nil
		end
		if setfpscap then pcall(setfpscap, 60) end

		task.spawn(function()
			local n = 0
			for inst, val in pairs(xSaved) do
				if inst and inst.Parent then
					pcall(function()
						if inst:IsA("BasePart") then
							inst.Material = val.mat
							inst.Reflectance = val.ref
						elseif inst:IsA("Decal") or inst:IsA("Texture") then
							inst.Transparency = val
						else
							inst.Enabled = val
						end
					end)
				end
				xSaved[inst] = nil
				n += 1
				if n % 350 == 0 then task.wait() end
			end
		end)
	end

	xToggle = addToggle(oB, "Map Polos & Grafik Low", function(on)
		if on then xApply() else xRevert() end
	end)
end
end

do
	local cleanOn = false
	local debrisNames = { debris = true, shell = true, casing = true, shard = true, rubble = true, crater = true }

	local function runCacheClean()
		task.spawn(function()
			local n = 0
			for _, d in ipairs(workspace:GetDescendants()) do
				if not cleanOn then return end
				pcall(function()
					if d:IsA("Explosion") then
						d:Destroy()
					elseif d:IsA("Sound") and not d.IsPlaying and not d.Looped and not d:FindFirstAncestorOfClass("Player") then
						d:Destroy()
					elseif (d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles")) and not d.Enabled then
						d:Destroy()
					elseif d:IsA("BasePart") and not d.Anchored and not d:IsA("Terrain") and d.Name ~= "AirwalkPlatform" then
						if not d.Parent:FindFirstChildOfClass("Humanoid") and (d.Position.Y < -300 or debrisNames[string.lower(d.Name)]) then
							d:Destroy()
						end
					end
				end)
				n += 1
				if n % 250 == 0 then task.wait() end
			end
			pcall(function() collectgarbage("collect") end)
		end)
	end

	ext.cleanT = addToggle(oB, "Auto Clean Cache Map", function(on)
		cleanOn = on
		if on then
			runCacheClean()
			toast("Auto Clean Cache: AKTIF (tiap 15 dtk)")
		else
			toast("Auto Clean Cache: MATI")
		end
	end)

	local cleanAcc = 0
	RunService.Heartbeat:Connect(function(dt)
		if not cleanOn then return end
		cleanAcc += dt
		if cleanAcc >= 15 then
			cleanAcc = 0
			runCacheClean()
		end
	end)
end

----------------------------------------------------------------
-- TAB 6: POPUP
----------------------------------------------------------------
local floats = {}
do
	local floatSlots = {}

		local function makeFloat(label, onClick, obj, key)
		local n = 1
		while floatSlots[n] do n += 1 end
		floatSlots[n] = true

		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(50, 50)
		local saved = key and ext.floatPos[key]
		if type(saved) == "table" and #saved == 4 then
			btn.Position = UDim2.new(saved[1], saved[2], saved[3], saved[4])
		else
			btn.Position = UDim2.new(1, -66 - math.floor((n - 1) / 6) * 58, 0.1, ((n - 1) % 6) * 56)
		end
		btn.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
		btn.Text = label
		btn.Font = Enum.Font.GothamBlack
		btn.TextSize = 11
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.TextWrapped = true
		btn.Parent = gui
		corner(btn, 25)
		addStroke(btn, 2.5, (n * 0.13) % 1)

		local dragStart, startPos, moved
		btn.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				moved = false
				if not tpLocked then dragStart, startPos = i.Position, btn.Position end
			end
		end)
		local c1 = UIS.InputChanged:Connect(function(i)
			if dragStart and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - dragStart
				if d.Magnitude > 8 then moved = true end
				if moved then
					btn.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				end
			end
		end)
		local c2 = UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				if dragStart and moved and key then
					local p = btn.Position
					ext.floatPos[key] = { p.X.Scale, p.X.Offset, p.Y.Scale, p.Y.Offset }
				end
				dragStart = nil
			end
		end)
		btn.MouseButton1Click:Connect(function()
			if not moved then onClick() end
		end)
		btn.Destroying:Connect(function()
			floatSlots[n] = nil
			pcall(function() c1:Disconnect() end)
			pcall(function() c2:Disconnect() end)
		end)

		table.insert(floats, { btn = btn, obj = obj, key = key })
		return btn
	end

	local function addPopup(parent, text, label, onClick, obj)
		local fl
		addToggle(parent, "Popup " .. text, function(on)
			if on then
				if not fl or not fl.Parent then fl = makeFloat(label, onClick, obj, text) end
			elseif fl then
				fl:Destroy()
				fl = nil
			end
		end)
	end

	addHeader(pA, "TOMBOL ON/OFF")
	addPopup(pA, "Fly", "FLY", function() flyToggle.set(not flyToggle.on) end, flyToggle)
	addPopup(pA, "Noclip", "NOCLIP", function() noclipToggle.set(not noclipToggle.on) end, noclipToggle)
	addPopup(pA, "Airwalk", "AIR", function() airToggle.set(not airToggle.on) end, airToggle)
	addPopup(pA, "Air Swim", "SWIM", function() ext.swimT.set(not ext.swimT.on) end, ext.swimT)
    addPopup(pA, "NoClip+Airwalk", "NC+A", function() comboToggle.set(not comboToggle.on) end, comboToggle)
	addPopup(pA, "Unli Jump", "JUMP", function() infJumpToggle.set(not infJumpToggle.on) end, infJumpToggle)
	addPopup(pA, "Speed Up", "SPEED", function() speedToggle.set(not speedToggle.on) end, speedToggle)
	addPopup(pA, "Attach Tanah", "ATTACH", function() attachToggle.set(not attachToggle.on) end, attachToggle)
	addPopup(pA, "Spectate", "SPEC", function() spectateToggle.set(not spectateToggle.on) end, spectateToggle)
	addPopup(pA, "Aim Lock", "AIM", function() ext.aimT.set(not ext.aimT.on) end, ext.aimT)
	addPopup(pA, "Auto Follow", "FOLLOW", function() ext.followT.set(not ext.followT.on) end, ext.followT)
	addPopup(pA, "Orbit Target", "ORBIT", function() ext.orbitT.set(not ext.orbitT.on) end, ext.orbitT)
	addPopup(pA, "Parachute", "PARA", function() ext.parachuteT.set(not ext.parachuteT.on) end, ext.parachuteT)
	addPopup(pA, "Fling Target", "FLING", function() ext.flingT.set(not ext.flingT.on) end, ext.flingT)
	addPopup(pA, "3rd Person", "3RD", function() ext.f3T.set(not ext.f3T.on) end, ext.f3T)
	addPopup(pA, "1st Person", "1ST", function() ext.f1T.set(not ext.f1T.on) end, ext.f1T)
	addPopup(pA, "ESP", "ESP", function() espToggle.set(not espToggle.on) end, espToggle)
	addPopup(pA, "ESP Target", "TARGET", function() targetEspToggle.set(not targetEspToggle.on) end, targetEspToggle)
	addPopup(pA, "Hitbox", "HIT", function() hbToggle.set(not hbToggle.on) end, hbToggle)
	addPopup(pA, "Hide Avatar", "AVA", function() avatarToggle.set(not avatarToggle.on) end, avatarToggle)
	addPopup(pA, "Skeleton", "SKEL", function() skelToggle.set(not skelToggle.on) end, skelToggle)
	addPopup(pA, "Tracer ESP", "TRACER", function() ext.tracerT.set(not ext.tracerT.on) end, ext.tracerT)
	addHeader(pB, "TOMBOL AKSI")
	addPopup(pB, "TP Acak", "TP", tpRandom)
	addPopup(pB, "Bunuh Diri", "DEAD", doSuicide)
	addPopup(pB, "TP Ghost", "TPG", function()
		if ext.tpToGhost then ext.tpToGhost() end
	end)
end

----------------------------------------------------------------
-- TAB 7: PENGATURAN
----------------------------------------------------------------
addHeader(sA, "TAMPILAN & SUARA")
local sfxToggle = addToggle(sA, "Suara Klik UI", function(on)
	uiSoundOn = on
end)
sfxToggle.set(true)
addSlider(sA, sA, "Transparansi Menu", 0, 80, 0, function(v) applyMenuTransparency(v / 100) end, "%")
local maxW = math.max(420, math.floor(camera.ViewportSize.X - 20))
addSlider(sA, sA, "Lebar Menu", 360, maxW, math.min(MENU_W, maxW), function(v)
	MENU_W = v
	FULL = UDim2.fromOffset(MENU_W, MENU_H)
	CLOSED = UDim2.fromOffset(MENU_W, 0)
	if isOpen then
		TweenService:Create(main, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size = FULL}):Play()
	end
end, " px")

do
	addHeader(sA, "WALLPAPER LOKAL")
	local wpAlpha = 0.35
	local assetFn = getcustomasset or getsynasset

	local function createBgLayer(parent)
		local img = Instance.new("ImageLabel")
		img.Name = "ZF_Wallpaper"
		img.Size = UDim2.fromScale(1, 1)
		img.Position = UDim2.fromOffset(0, 0)
		img.BackgroundTransparency = 1
		img.ScaleType = Enum.ScaleType.Crop
		img.ImageTransparency = wpAlpha
		img.ZIndex = 0
		img.Visible = false
		img.Parent = parent
		return img
	end

	local bgImg1 = createBgLayer(main)
	ext.bgImg1 = bgImg1

	local wpBox = Instance.new("TextBox")
	wpBox.Size = UDim2.new(1, 0, 0, 32)
	wpBox.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	wpBox.Font = Enum.Font.GothamBold
	wpBox.TextSize = 12
	wpBox.TextColor3 = Color3.new(1, 1, 1)
	wpBox.PlaceholderText = "Nama file (contoh: bg.jpg)"
	wpBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	wpBox.Text = ""
	wpBox.ClearTextOnFocus = false
	wpBox.LayoutOrder = nextOrder()
	wpBox.Parent = sA
	corner(wpBox, 10)
	addStroke(wpBox, 1.5, 0.25)
	registerPanel(wpBox)

	ext.applyWallpaper = function(fileName)
		local clean = tostring(fileName or ""):gsub("^%s+", ""):gsub("%s+$", "")
		if clean == "" then
			bgImg1.Visible = false
			if ext.bgImg2 then ext.bgImg2.Visible = false end
			ext.wpFileName = ""
			return
		end
		if type(assetFn) ~= "function" then
			toast("Executor tidak mendukung getcustomasset")
			return
		end
		local fullPath = "ZeFera/" .. clean
		if isfile and not isfile(fullPath) then
			toast("File tidak ada di ZeFera/" .. clean)
			return
		end
		local ok, assetId = pcall(assetFn, fullPath)
		if ok and assetId then
			ext.wpFileName = clean
			wpBox.Text = clean
			bgImg1.Image = assetId
			bgImg1.ImageTransparency = wpAlpha
			bgImg1.Visible = true
			if ext.bgImg2 then
				ext.bgImg2.Image = assetId
				ext.bgImg2.ImageTransparency = wpAlpha
				ext.bgImg2.Visible = true
			end
			toast("Wallpaper dipasang: " .. clean)
		else
			toast("Gagal memuat gambar")
		end
	end

	addButton(sA, "Pasang Wallpaper", function()
		ext.applyWallpaper(wpBox.Text)
	end)

	addButton(sA, "Hapus Wallpaper", function()
		ext.applyWallpaper("")
		wpBox.Text = ""
		toast("Wallpaper dihapus")
	end)

	addSlider(sA, sA, "Transparansi Wallpaper", 0, 90, 35, function(v)
		wpAlpha = v / 100
		bgImg1.ImageTransparency = wpAlpha
		if ext.bgImg2 then ext.bgImg2.ImageTransparency = wpAlpha end
	end, "%")
end

do
	local mapEditMode = false
	local selectedBtn = nil
	local origPos = {}
	local origVis = {}
	local scaleObjs = {}
	local hookedBtn = {}
	local visualTargets = {}
	local disabledLayouts = {}

	local function isMapButton(btn)
		if not btn:IsA("GuiButton") then return false end
		if btn:IsDescendantOf(gui) then return false end
		local sg = btn:FindFirstAncestorWhichIsA("ScreenGui")
		if not sg or not sg.Enabled then return false end
		if sg.Name == "TouchGui" and btn.Name ~= "JumpButton" then return false end
		return btn.Visible
	end

	local function getVisualTarget(btn)
		local isHitbox = btn.BackgroundTransparency >= 0.95
			and (not btn:IsA("TextButton") or btn.Text == "")
			and (not btn:IsA("ImageButton") or btn.Image == "")
		if not isHitbox then return btn end

		local cur = btn
		for _ = 1, 2 do
			local p = cur.Parent
			if p and p:IsA("GuiObject") and not p:IsA("ScreenGui")
				and p.AbsoluteSize.X > 0 and p.AbsoluteSize.X <= 260
				and p.AbsoluteSize.Y > 0 and p.AbsoluteSize.Y <= 120 then
				cur = p
			else
				break
			end
		end
		return cur
	end

	local function setHighlight(btn, state, isSelected)
		local old = btn:FindFirstChild("ZF_MapEditStroke")
		if state then
			local st = old or Instance.new("UIStroke")
			st.Name = "ZF_MapEditStroke"
			st.Color = isSelected and Color3.fromRGB(255, 200, 0) or Color3.fromRGB(0, 220, 255)
			st.Thickness = isSelected and 3 or 2
			st.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			st.Parent = btn
		else
			if old then old:Destroy() end
		end
	end

	local function refreshHighlights()
		for target in pairs(visualTargets) do
			if target and target.Parent then
				setHighlight(target, mapEditMode and target.Visible, target == selectedBtn)
			end
		end
	end

	local function hookMapButton(btn)
		if hookedBtn[btn] then return end
		hookedBtn[btn] = true

		local target = getVisualTarget(btn)
		visualTargets[target] = true

		local dragging, dragInput, dragStart, startPos = false, nil, nil, nil

		btn.InputBegan:Connect(function(input)
			if not mapEditMode then return end
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				selectedBtn = target
				refreshHighlights()

				dragging = true
				dragInput = input
				dragStart = input.Position
				if not origPos[target] then
					origPos[target] = target.Position
				end
				startPos = target.Position

				if target.Parent then
					for _, child in ipairs(target.Parent:GetChildren()) do
						if (child:IsA("UIListLayout") or child:IsA("UIGridLayout")) and not disabledLayouts[child] then
							disabledLayouts[child] = child.Parent
							child.Parent = nil
						end
					end
				end
			end
		end)

		UIS.InputChanged:Connect(function(input)
			if not dragging or not mapEditMode then return end
			if input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement then
				local delta = input.Position - dragStart
				target.Position = UDim2.new(
					startPos.X.Scale, startPos.X.Offset + delta.X,
					startPos.Y.Scale, startPos.Y.Offset + delta.Y
				)
			end
		end)

		UIS.InputEnded:Connect(function(input)
			if input == dragInput then
				dragging = false
				dragInput = nil
			end
		end)
	end

	addHeader(sA, "UI TOMBOL MAP")
	addToggle(sA, "Edit Layout Map", function(on)
		mapEditMode = on
		if not on then
			selectedBtn = nil
		end
		for _, obj in ipairs(player.PlayerGui:GetDescendants()) do
			if isMapButton(obj) then
				hookMapButton(obj)
			end
		end
		refreshHighlights()
		if on then
			toast("Mode Edit Aktif: Ketuk & geser tombol di layar")
		else
			toast("Layout tombol map dikunci")
		end
	end)

	addSlider(sA, sA, "Ukuran Tombol", 50, 200, 100, function(v)
		if not selectedBtn or not selectedBtn.Parent then return end
		local sc = scaleObjs[selectedBtn] or selectedBtn:FindFirstChild("ZF_MapEditScale")
		if not sc then
			sc = Instance.new("UIScale")
			sc.Name = "ZF_MapEditScale"
			sc.Parent = selectedBtn
		end
		scaleObjs[selectedBtn] = sc
		sc.Scale = v / 100
	end, "%")

	addButton(sA, "Hapus Tombol Terpilih", function()
		if not selectedBtn or not selectedBtn.Parent then
			toast("Ketuk 1 tombol map dulu di layar")
			return
		end
		if origVis[selectedBtn] == nil then
			origVis[selectedBtn] = selectedBtn.Visible
		end
		selectedBtn.Visible = false
		setHighlight(selectedBtn, false, false)
		selectedBtn = nil
		toast("Tombol dihapus (Reset untuk memulihkan)")
	end)

	addButton(sA, "Reset Layout Map", function()
		selectedBtn = nil
		for layout, parent in pairs(disabledLayouts) do
			if layout and parent then
				pcall(function() layout.Parent = parent end)
			end
		end
		table.clear(disabledLayouts)

		for btn, pos in pairs(origPos) do
			if btn and btn.Parent then
				pcall(function() btn.Position = pos end)
			end
		end
		table.clear(origPos)

		for _, sc in pairs(scaleObjs) do
			if sc then
				pcall(function() sc:Destroy() end)
			end
		end
		table.clear(scaleObjs)

		for btn, vis in pairs(origVis) do
			if btn and btn.Parent then
				pcall(function() btn.Visible = vis end)
			end
		end
		table.clear(origVis)

		refreshHighlights()
		toast("Layout, ukuran & tombol map direset")
	end)
end
do
	local HttpService = game:GetService("HttpService")
	local AE_STATE = "ZeFera/autoexec.json"
	local SCRIPT_SRC = 'loadstring(game:HttpGet("https://raw.githubusercontent.com/zenhirogennew90-bot/ZenGemini/main/zenxx.lua"))()'
	local qot = queue_on_teleport or (syn and syn.queue_on_teleport) or queueonteleport
	local aeOn = false
	local queued = false

	local function queueScript()
		if queued or type(qot) ~= "function" then return end
		queued = true
		pcall(qot, SCRIPT_SRC)
	end

	local function syncAutoExecFile(on)
		if not writefile then return end
		pcall(function()
			if makefolder and not (isfolder and isfolder("ZeFera")) then makefolder("ZeFera") end
			writefile(AE_STATE, HttpService:JSONEncode({ enabled = on }))
			if isfolder and isfolder("autoexec") then
				if on then
					writefile("autoexec/ZeFeraHub.lua", SCRIPT_SRC)
				elseif isfile and isfile("autoexec/ZeFeraHub.lua") and delfile then
					delfile("autoexec/ZeFeraHub.lua")
				end
			end
		end)
	end

	addHeader(sB, "OTOMATIS")
	local aeToggle = addToggle(sB, "Auto Execute", function(on)
		aeOn = on
		syncAutoExecFile(on)
		if on then
			queueScript()
			toast("Auto Execute: AKTIF")
		else
			toast("Auto Execute: MATI")
		end
	end)

	track(player.OnTeleport:Connect(function()
		if aeOn then queueScript() end
	end))

	if readfile and isfile and isfile(AE_STATE) then
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(AE_STATE)) end)
		if ok and type(data) == "table" and data.enabled == true then
			task.defer(function()
				if not aeToggle.on then aeToggle.set(true) end
			end)
		end
	end
end

do
	local TeleportService = game:GetService("TeleportService")
	local HttpService = game:GetService("HttpService")

	local function findServer(order)
		local url = "https://games.roblox.com/v1/games/" .. game.PlaceId .. "/servers/Public?sortOrder=" .. order .. "&limit=100"
		local ok, raw = pcall(function() return game:HttpGet(url) end)
		if not ok or not raw then return nil, "Gagal mengambil daftar server" end
		local ok2, data = pcall(function() return HttpService:JSONDecode(raw) end)
		if not ok2 or type(data) ~= "table" or type(data.data) ~= "table" then
			return nil, "Data server tidak valid"
		end
		local best = nil
		for _, s in ipairs(data.data) do
			if s.id and s.id ~= game.JobId and (s.playing or 0) < (s.maxPlayers or 0) then
				if not best then
					best = s
				elseif order == "Desc" and (s.playing or 0) > (best.playing or 0) then
					best = s
				elseif order == "Asc" and (s.playing or 0) < (best.playing or 0) then
					best = s
				end
			end
		end
		if not best then return nil, "Server tujuan tidak ditemukan" end
		return best
	end

	addHeader(svA, "SERVER SAAT INI")
	addButton(svA, "Rejoin Server", function()
		toast("Rejoin ke server yang sama...")
		pcall(function()
			TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
		end)
	end)

	addHeader(svB, "PINDAH SERVER")
	addButton(svB, "Join Server Ramai", function()
		toast("Mencari server ramai...")
		task.spawn(function()
			local srv, err = findServer("Desc")
			if not srv then
				toast(err)
				return
			end
			toast("Masuk server (" .. srv.playing .. "/" .. srv.maxPlayers .. ")...")
			TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, player)
		end)
	end)

	addButton(svB, "Join Server Kosong", function()
		toast("Mencari server sepi...")
		task.spawn(function()
			local srv, err = findServer("Asc")
			if not srv then
				toast(err)
				return
			end
			toast("Masuk server (" .. srv.playing .. "/" .. srv.maxPlayers .. ")...")
			TeleportService:TeleportToPlaceInstance(game.PlaceId, srv.id, player)
		end)
	end)
end
----------------------------------------------------------------
-- Gerakan fly & buka/tutup menu
----------------------------------------------------------------
do
	local ctrlMod = nil
	local function getAnalogVec()
		if not ctrlMod then
			pcall(function()
				local ps = player:FindFirstChild("PlayerScripts")
				local pm = ps and ps:FindFirstChild("PlayerModule")
				if pm then ctrlMod = require(pm:WaitForChild("ControlModule")) end
			end)
		end
		if ctrlMod and type(ctrlMod.GetMoveVector) == "function" then
			local ok, mv = pcall(function() return ctrlMod:GetMoveVector() end)
			if ok and typeof(mv) == "Vector3" then
				return mv.Magnitude > 0.12 and mv or Vector3.zero
			end
		end
		return Vector3.zero
	end

	RunService.RenderStepped:Connect(function()
		if not flying then return end
		local _, root, hum = getChar()
		if not (root and hum and fly.lv and fly.ao and fly.lv.Parent) then
			if flyToggle and flyToggle.on then flyToggle.set(false) end
			return
		end

		hum.AutoRotate = false
		local cf = camera.CFrame
		local mv = getAnalogVec()

		local padX = (dPad.R and 1 or 0) - (dPad.L and 1 or 0)
		local padZ = (dPad.B and 1 or 0) - (dPad.F and 1 or 0)
		local moveX = (padX ~= 0) and padX or mv.X
		local moveZ = (padZ ~= 0) and padZ or mv.Z
		local dir = Vector3.zero

		if math.abs(moveX) > 0.01 or math.abs(moveZ) > 0.01 then
			if flyLockOn then
				local lookFlat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
				local rightFlat = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z)
				lookFlat = lookFlat.Magnitude > 0 and lookFlat.Unit or Vector3.zero
				rightFlat = rightFlat.Magnitude > 0 and rightFlat.Unit or Vector3.zero
				dir = (lookFlat * -moveZ) + (rightFlat * moveX)
			else
				dir = (cf.LookVector * -moveZ) + (cf.RightVector * moveX)
			end
		end

		if up or dPad.U then dir += Vector3.yAxis end
		if down or dPad.D then dir -= Vector3.yAxis end

		if dir.Magnitude > 0.01 then
			fly.lv.VectorVelocity = dir.Unit * flySpeed
		else
			fly.lv.VectorVelocity = Vector3.zero
			root.AssemblyLinearVelocity = Vector3.zero
		end

		if flyLockOn then
			flyLockCF = flyLockCF or root.CFrame.Rotation
			fly.ao.CFrame = flyLockCF
		else
			flyLockCF = nil
			fly.ao.CFrame = cf.Rotation
		end
	end)
end

local function setOpen(v)
	if v and ext.setOpen2 then
		ext.setOpen2(false)
	end
	isOpen = v
	if v then
		main.Visible = true
		main.Size = CLOSED
		TweenService:Create(main, TweenInfo.new(0.4, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = FULL }):Play()
	else
		local t = TweenService:Create(main, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = CLOSED })
		t.Completed:Connect(function()
			if not isOpen then main.Visible = false end
		end)
		t:Play()
	end
end

openBtn.MouseButton1Click:Connect(function()
	if ext.isOpen2 then
		ext.setOpen2(false)
	else
		setOpen(not isOpen)
	end
end)
closeBtn.MouseButton1Click:Connect(function() setOpen(false) end)

do
	local dragging, dragStart, startPos
	header.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, main.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.F then flyToggle.set(not flyToggle.on)
	elseif k == Enum.KeyCode.N then noclipToggle.set(not noclipToggle.on)
	elseif k == Enum.KeyCode.RightShift then setOpen(not isOpen)
	elseif k == Enum.KeyCode.T then tpRandom()
	elseif k == Enum.KeyCode.Space then up = true
	elseif k == Enum.KeyCode.LeftShift then down = true end
end)
UIS.InputEnded:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Space then up = false
	elseif i.KeyCode == Enum.KeyCode.LeftShift then down = false end
end)

RunService.RenderStepped:Connect(function()
	local t = tick()
	local h = (t * 0.25) % 1
	for _, e in ipairs(rgbStrokes) do
		if e[1].Parent then
			e[1].Color = Color3.fromHSV((h + e[2]) % 1, 1, 1)
		end
	end
	titleGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(h, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV((h + 0.33) % 1, 1, 1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV((h + 0.66) % 1, 1, 1)),
	})
	titleGrad.Rotation = (t * 90) % 360
	for _, s in ipairs(scrolls) do
		s.ScrollBarImageColor3 = Color3.fromHSV(h, 1, 1)
	end
	for i = #floats, 1, -1 do
		local f = floats[i]
		if not f.btn.Parent then
			table.remove(floats, i)
		elseif f.obj then
			f.btn.BackgroundColor3 = f.obj.on and Color3.fromRGB(26, 90, 52) or Color3.fromRGB(14, 14, 20)
		end
	end
end)

----------------------------------------------------------------
-- Bar Bawah & Panel Catatan Terpisah
----------------------------------------------------------------
do
	local NOTE_DIR = "ZeFera"
	local NOTE_PATH = NOTE_DIR .. "/notes.txt"
	local noteOpen = false

	local footer = Instance.new("Frame")
	footer.Size = UDim2.new(1, 0, 0, 34)
	footer.Position = UDim2.new(0, 0, 1, -34)
	footer.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
	footer.BorderSizePixel = 0
	footer.Parent = main
	ext.footer = footer
	registerPanel(footer)

	local footLine = Instance.new("Frame")
	footLine.Size = UDim2.new(1, -20, 0, 1)
	footLine.Position = UDim2.fromOffset(10, 0)
	footLine.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
	footLine.BorderSizePixel = 0
	footLine.Parent = footer
	local chatNoteBtn = Instance.new("TextButton")
	chatNoteBtn.Size = UDim2.fromOffset(92, 24)
	chatNoteBtn.Position = UDim2.fromOffset(10, 5)
	chatNoteBtn.BackgroundColor3 = Color3.fromRGB(28, 30, 44)
	chatNoteBtn.Text = "💬 CATATAN"
	chatNoteBtn.Font = Enum.Font.GothamBold
	chatNoteBtn.TextSize = 10.5
	chatNoteBtn.TextColor3 = Color3.fromRGB(210, 225, 255)
	chatNoteBtn.Parent = footer
	corner(chatNoteBtn, 8)
	addStroke(chatNoteBtn, 1.3, 0.4)
	registerPanel(chatNoteBtn)

	if ext.searchWrap then
		ext.searchWrap.Position = UDim2.fromOffset(108, 5)
		ext.searchWrap.Size = UDim2.new(1, -260, 0, 24)
		ext.searchWrap.Parent = footer
	end

	local statPill = Instance.new("Frame")
	statPill.Size = UDim2.fromOffset(136, 24)
	statPill.Position = UDim2.new(1, -146, 0, 5)
	statPill.BackgroundColor3 = Color3.fromRGB(22, 24, 34)
	statPill.BorderSizePixel = 0
	statPill.Parent = footer
	corner(statPill, 8)
	addStroke(statPill, 1.3, 0.7)
	registerPanel(statPill)

	local statLbl = Instance.new("TextLabel")
	statLbl.Size = UDim2.fromScale(1, 1)
	statLbl.BackgroundTransparency = 1
	statLbl.RichText = true
	statLbl.Font = Enum.Font.GothamBold
	statLbl.TextSize = 10.5
	statLbl.TextColor3 = Color3.new(1, 1, 1)
	statLbl.Text = "FPS -- | -- ms"
	statLbl.Parent = statPill

	do
		local Stats = game:GetService("Stats")
		local frames, elapsed = 0, 0
		RunService.RenderStepped:Connect(function(dt)
			frames += 1
			elapsed += dt
			if elapsed < 0.5 then return end
			local fps = math.floor((frames / elapsed) + 0.5)
			frames, elapsed = 0, 0

			local ping = 0
			pcall(function()
				ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
			end)

			local fpsCol = fps >= 50 and "rgb(90,235,140)" or (fps >= 30 and "rgb(255,215,80)" or "rgb(255,95,105)")
			local pingCol = ping <= 90 and "rgb(90,235,140)" or (ping <= 180 and "rgb(255,215,80)" or "rgb(255,95,105)")
			statLbl.Text = string.format(
				'<font color="%s">FPS %d</font> <font color="rgb(110,110,130)">|</font> <font color="%s">%d ms</font>',
				fpsCol, fps, pingCol, ping
			)
		end)
	end


	local NOTE_W, NOTE_H = 270, 210
	local noteFrame = Instance.new("Frame")
	noteFrame.Size = UDim2.fromOffset(NOTE_W, 0)
	noteFrame.Position = UDim2.new(0.5, -135, 0.25, 0)
	noteFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
	noteFrame.BorderSizePixel = 0
	noteFrame.ClipsDescendants = true
	noteFrame.Visible = false
	noteFrame.Parent = gui
	corner(noteFrame, 14)
	addStroke(noteFrame, 2.5, 0.7)
	registerPanel(noteFrame)

	local noteHeader = Instance.new("Frame")
	noteHeader.Size = UDim2.new(1, 0, 0, 36)
	noteHeader.BackgroundTransparency = 1
	noteHeader.Active = true
	noteHeader.Parent = noteFrame

	local noteTitle = Instance.new("TextLabel")
	noteTitle.Size = UDim2.new(1, -130, 1, 0)
	noteTitle.Position = UDim2.fromOffset(12, 0)
	noteTitle.BackgroundTransparency = 1
	noteTitle.Text = "CATATAN"
	noteTitle.Font = Enum.Font.GothamBlack
	noteTitle.TextSize = 14
	noteTitle.TextColor3 = Color3.new(1, 1, 1)
	noteTitle.TextXAlignment = Enum.TextXAlignment.Left
	noteTitle.Parent = noteHeader

	local copyNoteBtn = Instance.new("TextButton")
	copyNoteBtn.Size = UDim2.fromOffset(44, 24)
	copyNoteBtn.Position = UDim2.new(1, -124, 0, 6)
	copyNoteBtn.BackgroundColor3 = Color3.fromRGB(40, 70, 140)
	copyNoteBtn.Text = "SALIN"
	copyNoteBtn.Font = Enum.Font.GothamBold
	copyNoteBtn.TextSize = 10
	copyNoteBtn.TextColor3 = Color3.new(1, 1, 1)
	copyNoteBtn.Parent = noteHeader
	corner(copyNoteBtn, 7)

	local clearNoteBtn = Instance.new("TextButton")
	clearNoteBtn.Size = UDim2.fromOffset(36, 24)
	clearNoteBtn.Position = UDim2.new(1, -76, 0, 6)
	clearNoteBtn.BackgroundColor3 = Color3.fromRGB(120, 30, 45)
	clearNoteBtn.Text = "DEL"
	clearNoteBtn.Font = Enum.Font.GothamBold
	clearNoteBtn.TextSize = 10
	clearNoteBtn.TextColor3 = Color3.new(1, 1, 1)
	clearNoteBtn.Parent = noteHeader
	corner(clearNoteBtn, 7)

	local noteClose = Instance.new("TextButton")
	noteClose.Size = UDim2.fromOffset(26, 24)
	noteClose.Position = UDim2.new(1, -36, 0, 6)
	noteClose.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
	noteClose.Text = "X"
	noteClose.Font = Enum.Font.GothamBold
	noteClose.TextSize = 13
	noteClose.TextColor3 = Color3.new(1, 1, 1)
	noteClose.Parent = noteHeader
	corner(noteClose, 7)

	local noteScroll = Instance.new("ScrollingFrame")
	noteScroll.Size = UDim2.new(1, -20, 1, -46)
	noteScroll.Position = UDim2.fromOffset(10, 38)
	noteScroll.BackgroundColor3 = Color3.fromRGB(22, 22, 32)
	noteScroll.BorderSizePixel = 0
	noteScroll.ScrollBarThickness = 4
	noteScroll.CanvasSize = UDim2.new()
	noteScroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	noteScroll.Parent = noteFrame
	corner(noteScroll, 10)
	addStroke(noteScroll, 1.2, 0.2)
	registerPanel(noteScroll)
	table.insert(scrolls, noteScroll)

	local noteBox = Instance.new("TextBox")
	noteBox.Size = UDim2.new(1, -14, 1, -10)
	noteBox.Position = UDim2.fromOffset(7, 5)
	noteBox.AutomaticSize = Enum.AutomaticSize.Y
	noteBox.BackgroundTransparency = 1
	noteBox.Font = Enum.Font.GothamMedium
	noteBox.TextSize = 12
	noteBox.TextColor3 = Color3.new(1, 1, 1)
	noteBox.PlaceholderText = "Tulis catatan di sini..."
	noteBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	noteBox.TextXAlignment = Enum.TextXAlignment.Left
	noteBox.TextYAlignment = Enum.TextYAlignment.Top
	noteBox.MultiLine = true
	noteBox.TextWrapped = true
	noteBox.ClearTextOnFocus = false
	noteBox.Text = ""
	noteBox.Parent = noteScroll

	if readfile and isfile and isfile(NOTE_PATH) then
		pcall(function() noteBox.Text = readfile(NOTE_PATH) end)
	end

	noteBox.FocusLost:Connect(function()
		if writefile then
			pcall(function()
				if makefolder and not (isfolder and isfolder(NOTE_DIR)) then makefolder(NOTE_DIR) end
				writefile(NOTE_PATH, noteBox.Text)
			end)
		end
	end)

	copyNoteBtn.MouseButton1Click:Connect(function()
		local copyFn = setclipboard or toclipboard
		if copyFn then
			pcall(copyFn, noteBox.Text)
			toast("Catatan disalin!")
		else
			toast("Executor tidak mendukung salin")
		end
	end)

	clearNoteBtn.MouseButton1Click:Connect(function()
		noteBox.Text = ""
		if writefile then
			pcall(function() writefile(NOTE_PATH, "") end)
		end
		toast("Catatan dikosongkan")
	end)

	local function toggleNote()
		noteOpen = not noteOpen
		chatNoteBtn.BackgroundColor3 = noteOpen and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(28, 30, 44)
		if noteOpen then
			noteFrame.Visible = true
			noteFrame.Size = UDim2.fromOffset(NOTE_W, 0)
			TweenService:Create(noteFrame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(NOTE_W, NOTE_H) }):Play()
		else
			local t = TweenService:Create(noteFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(NOTE_W, 0) })
			t.Completed:Connect(function()
				if not noteOpen then noteFrame.Visible = false end
			end)
			t:Play()
		end
	end

	chatNoteBtn.MouseButton1Click:Connect(toggleNote)
	noteClose.MouseButton1Click:Connect(function() if noteOpen then toggleNote() end end)

	local dragging, dragStart, startPos
	noteHeader.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, dragStart, startPos = true, i.Position, noteFrame.Position
		end
	end)
	UIS.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - dragStart
			noteFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

----------------------------------------------------------------
-- Panel Config (simpan / muat manual, 3 slot + AUTO)
----------------------------------------------------------------
do
	local HttpService = game:GetService("HttpService")
	local CFG_DIR = "ZeFera"
	local AUTO_PATH = CFG_DIR .. "/autoload.json"
	local cfgSlot, autoLoadOn, cfgOpen = 1, false, false

	local function cfgPath(slot) return CFG_DIR .. "/slot" .. slot .. ".json" end

	local function packPos(u)
		return { u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset }
	end
	local function unpackPos(t)
		return (type(t) == "table" and #t == 4) and UDim2.new(t[1], t[2], t[3], t[4]) or nil
	end

	local function collectCfg()
		local data = { toggles = {}, sliders = {}, floats = {} }
		for k, t in pairs(toggleReg) do data.toggles[k] = t.on end
		for k, sl in pairs(sliderReg) do data.sliders[k] = sl.get() end
		data.tp = packPos(tpBtn.Position)
		data.zf = packPos(openBtn.Position)
		if ext.udBox then data.ud = packPos(ext.udBox.Position) end
		for _, f in ipairs(floats) do
			if f.key and f.btn and f.btn.Parent then
				ext.floatPos[f.key] = packPos(f.btn.Position)
			end
		end
		for k, pos in pairs(ext.floatPos) do
			data.floats[k] = { pos[1], pos[2], pos[3], pos[4] }
		end
		data.wallpaper = ext.wpFileName or ""
		return data
	end

	local function applyCfg(data)
		if type(data) ~= "table" then return end
		if type(data.wallpaper) == "string" and ext.applyWallpaper then
			ext.applyWallpaper(data.wallpaper)
		end
		local zfPos = unpackPos(data.zf)
		if zfPos then openBtn.Position = zfPos end
		local udPos = unpackPos(data.ud)
		if udPos and ext.udBox then ext.udBox.Position = udPos end
		if type(data.floats) == "table" then
			for k, pos in pairs(data.floats) do
				if type(pos) == "table" and #pos == 4 then
					ext.floatPos[k] = { pos[1], pos[2], pos[3], pos[4] }
				end
			end
			for _, f in ipairs(floats) do
				local p = f.key and unpackPos(ext.floatPos[f.key])
				if p and f.btn and f.btn.Parent then f.btn.Position = p end
			end
		end
		for k, v in pairs(data.sliders or {}) do
			local sl = sliderReg[k]
			if sl and type(v) == "number" then sl.set(v) end
		end
		local keys = {}
		for k, v in pairs(data.toggles or {}) do
			if toggleReg[k] and type(v) == "boolean" then table.insert(keys, k) end
		end
		table.sort(keys, function(a, b)
			if a == "NoClip+Airwalk" then return b ~= a end
			if b == "NoClip+Airwalk" then return false end
			return a < b
		end)
		for _, k in ipairs(keys) do
			local t = toggleReg[k]
			local v = data.toggles[k]
			if t.on ~= v then t.set(v) end
		end
		local tpPos = unpackPos(data.tp)
		if tpPos then tpBtn.Position = tpPos end
	end

	local cfgDefaults = collectCfg()

	local function saveSlot(slot)
		if not (writefile and readfile and isfile) then return false, "Executor tidak mendukung simpan file" end
		pcall(function()
			if makefolder and not (isfolder and isfolder(CFG_DIR)) then makefolder(CFG_DIR) end
		end)
		local ok = pcall(function()
			writefile(cfgPath(slot), HttpService:JSONEncode(collectCfg()))
		end)
		return ok, ok and ("Tersimpan di Slot " .. slot) or "Gagal menyimpan"
	end

	local function loadSlot(slot)
		if not (readfile and isfile) then return false, "Executor tidak mendukung baca file" end
		local path = cfgPath(slot)
		if not isfile(path) then return false, "Slot " .. slot .. " masih kosong" end
		local ok, data = pcall(function() return HttpService:JSONDecode(readfile(path)) end)
		if not ok then return false, "File config rusak" end
		applyCfg(data)
		return true, "Slot " .. slot .. " dimuat"
	end

	local function saveAutoState()
		if not writefile then return end
		pcall(function()
			if makefolder and not (isfolder and isfolder(CFG_DIR)) then makefolder(CFG_DIR) end
			writefile(AUTO_PATH, HttpService:JSONEncode({ enabled = autoLoadOn, slot = cfgSlot }))
		end)
	end

	local function refreshAutoBtn()
		autoCfgBtn.BackgroundColor3 = autoLoadOn and Color3.fromRGB(40, 135, 75) or Color3.fromRGB(30, 30, 42)
	end

	local CFG_W, CFG_H = 250, 176
	local cfgFrame = Instance.new("Frame")
	cfgFrame.Size = UDim2.fromOffset(CFG_W, 0)
	cfgFrame.Position = UDim2.new(0.5, -125, 0.3, 0)
	cfgFrame.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
	cfgFrame.BorderSizePixel = 0
	cfgFrame.ClipsDescendants = true
	cfgFrame.Visible = false
	cfgFrame.Parent = gui
	corner(cfgFrame, 14)
	addStroke(cfgFrame, 2.5, 0.5)
	registerPanel(cfgFrame)

	local cfgHeader = Instance.new("Frame")
	cfgHeader.Size = UDim2.new(1, 0, 0, 36)
	cfgHeader.BackgroundTransparency = 1
	cfgHeader.Active = true
	cfgHeader.Parent = cfgFrame

	local cfgTitle = Instance.new("TextLabel")
	cfgTitle.Size = UDim2.new(1, -50, 1, 0)
	cfgTitle.Position = UDim2.fromOffset(12, 0)
	cfgTitle.BackgroundTransparency = 1
	cfgTitle.Text = "CONFIG"
	cfgTitle.Font = Enum.Font.GothamBlack
	cfgTitle.TextSize = 15
	cfgTitle.TextColor3 = Color3.new(1, 1, 1)
	cfgTitle.TextXAlignment = Enum.TextXAlignment.Left
	cfgTitle.Parent = cfgHeader

	local cfgClose = Instance.new("TextButton")
	cfgClose.Size = UDim2.fromOffset(28, 26)
	cfgClose.Position = UDim2.new(1, -36, 0, 5)
	cfgClose.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
	cfgClose.Text = "X"
	cfgClose.Font = Enum.Font.GothamBold
	cfgClose.TextSize = 14
	cfgClose.TextColor3 = Color3.new(1, 1, 1)
	cfgClose.Parent = cfgHeader
	corner(cfgClose, 8)

	local function cfgButton(text, x, y, w, h, cb)
		local b = Instance.new("TextButton")
		b.Size = UDim2.fromOffset(w, h)
		b.Position = UDim2.fromOffset(x, y)
		b.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
		b.Text = text
		b.Font = Enum.Font.GothamBold
		b.TextSize = 13
		b.TextColor3 = Color3.new(1, 1, 1)
		b.Parent = cfgFrame
		corner(b, 10)
		addStroke(b, 1.5, x / 250)
		registerPanel(b)
		b.MouseButton1Click:Connect(cb)
		return b
	end

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.fromOffset(230, 36)
	statusLbl.Position = UDim2.fromOffset(10, 124)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Font = Enum.Font.GothamMedium
	statusLbl.TextSize = 12
	statusLbl.TextWrapped = true
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.TextYAlignment = Enum.TextYAlignment.Top
	statusLbl.TextColor3 = Color3.fromRGB(185, 185, 205)
	statusLbl.Text = ""
	statusLbl.Parent = cfgFrame

	local function setStatus(text, color)
		statusLbl.Text = text
		statusLbl.TextColor3 = color or Color3.fromRGB(185, 185, 205)
	end

	local slotBtns = {}
	local function selectSlot(n)
		cfgSlot = n
		for i, b in ipairs(slotBtns) do
			b.BackgroundColor3 = (i == n) and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(26, 26, 36)
		end
		local has = false
		if isfile then pcall(function() has = isfile(cfgPath(n)) end) end
		setStatus("Slot " .. n .. (has and ": ada config tersimpan" or ": masih kosong"), Color3.fromRGB(185, 185, 205))
		if autoLoadOn then saveAutoState() end
	end

	for i = 1, 3 do
		slotBtns[i] = cfgButton("Slot " .. i, 10 + (i - 1) * 78, 42, 74, 30, function() selectSlot(i) end)
	end

	cfgButton("Save", 10, 80, 74, 34, function()
		local ok, msg = saveSlot(cfgSlot)
		setStatus(msg, ok and Color3.fromRGB(90, 230, 130) or Color3.fromRGB(255, 100, 110))
	end)
	cfgButton("Load", 88, 80, 74, 34, function()
		local ok, msg = loadSlot(cfgSlot)
		setStatus(msg, ok and Color3.fromRGB(90, 230, 130) or Color3.fromRGB(255, 100, 110))
	end)
	cfgButton("Reset", 166, 80, 74, 34, function()
		applyCfg(cfgDefaults)
		setStatus("Pengaturan dikembalikan ke default", Color3.fromRGB(90, 230, 130))
	end)

	toggleCfg = function()
		cfgOpen = not cfgOpen
		if cfgOpen then
			cfgFrame.Visible = true
			cfgFrame.Size = UDim2.fromOffset(CFG_W, 0)
			TweenService:Create(cfgFrame, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = UDim2.fromOffset(CFG_W, CFG_H) }):Play()
			selectSlot(cfgSlot)
		else
			local t = TweenService:Create(cfgFrame, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = UDim2.fromOffset(CFG_W, 0) })
			t.Completed:Connect(function()
				if not cfgOpen then cfgFrame.Visible = false end
			end)
			t:Play()
		end
	end
	cfgClose.MouseButton1Click:Connect(function() if cfgOpen then toggleCfg() end end)

	autoCfgBtn.MouseButton1Click:Connect(function()
		autoLoadOn = not autoLoadOn
		refreshAutoBtn()
		saveAutoState()
		toast(autoLoadOn and ("Autoload ON (Slot " .. cfgSlot .. ")") or "Autoload OFF")
	end)

	do
		local dragging, dragStart, startPos
		cfgHeader.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, dragStart, startPos = true, i.Position, cfgFrame.Position
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - dragStart
				cfgFrame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
			end
		end)
		UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end

	if readfile and isfile and isfile(AUTO_PATH) then
		local ok, info = pcall(function() return HttpService:JSONDecode(readfile(AUTO_PATH)) end)
		if ok and type(info) == "table" then
			cfgSlot = math.clamp(tonumber(info.slot) or 1, 1, 3)
			autoLoadOn = info.enabled == true
			refreshAutoBtn()
			if autoLoadOn then
				task.defer(function()
					local loaded, msg = loadSlot(cfgSlot)
					if loaded then toast("Autoload: " .. msg) end
				end)
			end
		end
	end
end

----------------------------------------------------------------
-- Panel Menu Layar Ke-2 (Tombol Bar Bawah + Tab UTILITAS)
----------------------------------------------------------------
do
	local isOpen2 = false

	-- Tombol LAYAR 2 di Bar Bawah Menu 1 (sebelah tombol CATATAN)
	local toLayer2Btn = Instance.new("TextButton")
	toLayer2Btn.Name = "Layer2SwitchBtn"
	toLayer2Btn.Size = UDim2.fromOffset(74, 24)
	toLayer2Btn.Position = UDim2.fromOffset(108, 5)
	toLayer2Btn.BackgroundColor3 = Color3.fromRGB(28, 30, 44)
	toLayer2Btn.Text = "LAYAR 2"
	toLayer2Btn.Font = Enum.Font.GothamBold
	toLayer2Btn.TextSize = 10.5
	toLayer2Btn.TextColor3 = Color3.fromRGB(210, 225, 255)
	toLayer2Btn.Parent = ext.footer
	corner(toLayer2Btn, 8)
	addStroke(toLayer2Btn, 1.3, 0.25)
	registerPanel(toLayer2Btn)

	-- Geser & sesuaikan lebar kotak pencarian agar sejajar rapi
	if ext.searchWrap then
		ext.searchWrap.Position = UDim2.fromOffset(188, 5)
		ext.searchWrap.Size = UDim2.new(1, -340, 0, 24)
	end

	-- Frame Panel Menu Ke-2 (Rasio Ukuran Identik)
	local main2 = Instance.new("Frame")
	main2.Name = "ZeFeraMenu2"
	main2.Size = CLOSED
	main2.Position = main.Position
	main2.BackgroundColor3 = Color3.fromRGB(14, 14, 20)
	main2.BorderSizePixel = 0
	main2.ClipsDescendants = true
	main2.Visible = false
	main2.Parent = gui
	corner(main2, 14)
	addStroke(main2, 2.5, 0)
	registerPanel(main2)
	ext.main2 = main2

	local bgImg2 = Instance.new("ImageLabel")
	bgImg2.Name = "ZF_Wallpaper2"
	bgImg2.Size = UDim2.fromScale(1, 1)
	bgImg2.Position = UDim2.fromOffset(0, 0)
	bgImg2.BackgroundTransparency = 1
	bgImg2.ScaleType = Enum.ScaleType.Crop
	bgImg2.ZIndex = 0
	bgImg2.Visible = false
	bgImg2.Parent = main2
	ext.bgImg2 = bgImg2
	if ext.bgImg1 and ext.bgImg1.Visible then
		bgImg2.Image = ext.bgImg1.Image
		bgImg2.ImageTransparency = ext.bgImg1.ImageTransparency
		bgImg2.Visible = true
	end

	-- Header Menu 2
	local header2 = Instance.new("Frame")
	header2.Size = UDim2.new(1, 0, 0, 40)
	header2.BackgroundTransparency = 1
	header2.Active = true
	header2.Parent = main2

	local title2 = Instance.new("TextLabel")
	title2.Size = UDim2.fromOffset(220, 40)
	title2.Position = UDim2.fromOffset(12, 0)
	title2.BackgroundTransparency = 1
	title2.Text = "ZEFERA HUB • LAYAR 2"
	title2.Font = Enum.Font.GothamBlack
	title2.TextSize = 14
	title2.TextColor3 = Color3.new(1, 1, 1)
	title2.TextXAlignment = Enum.TextXAlignment.Left
	title2.Parent = header2
	local titleGrad2 = Instance.new("UIGradient", title2)

	local closeBtn2 = Instance.new("TextButton")
	closeBtn2.Size = UDim2.fromOffset(28, 28)
	closeBtn2.Position = UDim2.new(1, -38, 0, 6)
	closeBtn2.BackgroundColor3 = Color3.fromRGB(30, 30, 42)
	closeBtn2.Text = "X"
	closeBtn2.Font = Enum.Font.GothamBold
	closeBtn2.TextSize = 14
	closeBtn2.TextColor3 = Color3.new(1, 1, 1)
	closeBtn2.Parent = header2
	corner(closeBtn2, 8)
	registerPanel(closeBtn2)

	-- Navigasi Tab & Area Konten Layar Ke-2 (Sistem 2 Kolom Identik)
	local tabBar2 = Instance.new("ScrollingFrame")
	tabBar2.Position = UDim2.fromOffset(10, TAB_Y)
	tabBar2.Size = UDim2.new(1, -20, 0, 30)
	tabBar2.BackgroundTransparency = 1
	tabBar2.BorderSizePixel = 0
	tabBar2.ScrollBarThickness = 0
	tabBar2.CanvasSize = UDim2.new()
	tabBar2.AutomaticCanvasSize = Enum.AutomaticSize.X
	tabBar2.ScrollingDirection = Enum.ScrollingDirection.X
	tabBar2.Parent = main2

	local tabLayout2 = Instance.new("UIListLayout", tabBar2)
	tabLayout2.FillDirection = Enum.FillDirection.Horizontal
	tabLayout2.VerticalAlignment = Enum.VerticalAlignment.Center
	tabLayout2.Padding = UDim.new(0, 6)
	tabLayout2.SortOrder = Enum.SortOrder.LayoutOrder

	local tabPad2 = Instance.new("UIPadding", tabBar2)
	tabPad2.PaddingLeft = UDim.new(0, 2)
	tabPad2.PaddingRight = UDim.new(0, 2)

	local pageHolder2 = Instance.new("Frame")
	pageHolder2.Position = UDim2.fromOffset(0, TAB_Y + 34)
	pageHolder2.Size = UDim2.new(1, 0, 1, -(TAB_Y + 68))
	pageHolder2.BackgroundTransparency = 1
	pageHolder2.ClipsDescendants = true
	pageHolder2.Parent = main2
	ext.menu2Body = pageHolder2

	local tabs2, pages2 = {}, {}
	local currentTab2 = 0

	local function showTab2(i)
		if currentTab2 == i and pages2[i] and pages2[i].Visible then return end
		currentTab2 = i
		for k, p in ipairs(pages2) do
			if k == i then
				p.Visible = true
				p.Position = UDim2.new(0, 18, 0, 0)
				TweenService:Create(p, TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Position = UDim2.new(0, 0, 0, 0) }):Play()
			else
				p.Visible = false
			end
			if tabs2[k] then
				tabs2[k].BackgroundColor3 = (k == i) and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(26, 26, 36)
			end
		end
	end

	ext.addTab2 = function(label)
		local idx = #tabs2 + 1
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.fromOffset(94, 26)
		btn.LayoutOrder = idx
		btn.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
		btn.Text = label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 11
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.TextTruncate = Enum.TextTruncate.AtEnd
		btn.Parent = tabBar2
		corner(btn, 9)
		addStroke(btn, 1.5, idx * 0.2)
		registerPanel(btn)

		local page = Instance.new("Frame")
		page.Size = UDim2.fromScale(1, 1)
		page.BackgroundTransparency = 1
		page.Visible = false
		page.Parent = pageHolder2

		tabs2[idx], pages2[idx] = btn, page
		btn.MouseButton1Click:Connect(function() showTab2(idx) end)
		if idx == 1 then showTab2(1) end
		return makeColumn(page, 0), makeColumn(page, 1)
	end

	-- Bar Bawah Menu 2
	local footer2 = Instance.new("Frame")
	footer2.Size = UDim2.new(1, 0, 0, 34)
	footer2.Position = UDim2.new(0, 0, 1, -34)
	footer2.BackgroundColor3 = Color3.fromRGB(18, 18, 26)
	footer2.BorderSizePixel = 0
	footer2.Parent = main2
	registerPanel(footer2)

	local footLine2 = Instance.new("Frame")
	footLine2.Size = UDim2.new(1, -20, 0, 1)
	footLine2.Position = UDim2.fromOffset(10, 0)
	footLine2.BackgroundColor3 = Color3.fromRGB(45, 45, 62)
	footLine2.BorderSizePixel = 0
	footLine2.Parent = footer2

	-- Tombol Kembali ke LAYAR 1 (posisi X = 108 sama persis dengan tombol LAYAR 2)
	local toLayer1Btn = Instance.new("TextButton")
	toLayer1Btn.Name = "Layer1SwitchBtn"
	toLayer1Btn.Size = UDim2.fromOffset(74, 24)
	toLayer1Btn.Position = UDim2.fromOffset(108, 5)
	toLayer1Btn.BackgroundColor3 = Color3.fromRGB(28, 30, 44)
	toLayer1Btn.Text = "LAYAR 1"
	toLayer1Btn.Font = Enum.Font.GothamBold
	toLayer1Btn.TextSize = 10.5
	toLayer1Btn.TextColor3 = Color3.fromRGB(210, 225, 255)
	toLayer1Btn.Parent = footer2
	corner(toLayer1Btn, 8)
	addStroke(toLayer1Btn, 1.3, 0.25)
	registerPanel(toLayer1Btn)

	local layer2InfoLbl = Instance.new("TextLabel")
	layer2InfoLbl.Size = UDim2.new(1, -200, 1, 0)
	layer2InfoLbl.Position = UDim2.fromOffset(190, 0)
	layer2InfoLbl.BackgroundTransparency = 1
	layer2InfoLbl.Text = "Menu Ekstra • Rasio Identik"
	layer2InfoLbl.Font = Enum.Font.GothamBold
	layer2InfoLbl.TextSize = 10.5
	layer2InfoLbl.TextColor3 = Color3.fromRGB(150, 160, 185)
	layer2InfoLbl.TextXAlignment = Enum.TextXAlignment.Left
	layer2InfoLbl.Parent = footer2

	-- Fungsi Buka/Tutup Menu 2 (menghilangkan sementara Menu 1)
	local function setOpen2(v)
		isOpen2 = v
		ext.isOpen2 = v
		if v then
			if isOpen then
				setOpen(false)
			end
			main2.Position = main.Position
			main2.Size = CLOSED
			main2.Visible = true
			TweenService:Create(main2, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Size = FULL }):Play()
		else
			local t = TweenService:Create(main2, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Size = CLOSED })
			t.Completed:Connect(function()
				if not isOpen2 then main2.Visible = false end
			end)
			t:Play()
		end
	end
	ext.setOpen2 = setOpen2

	toLayer2Btn.MouseButton1Click:Connect(function()
		setOpen2(true)
	end)

	toLayer1Btn.MouseButton1Click:Connect(function()
		main.Position = main2.Position
		setOpen2(false)
		setOpen(true)
	end)

	closeBtn2.MouseButton1Click:Connect(function()
		setOpen2(false)
	end)

	main:GetPropertyChangedSignal("Size"):Connect(function()
		if isOpen2 and main2.Visible then
			main2.Size = FULL
		end
	end)

	-- Fitur Drag Header Menu 2
	do
		local dragging, dragStart, startPos
		header2.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging, dragStart, startPos = true, i.Position, main2.Position
			end
		end)
		UIS.InputChanged:Connect(function(i)
			if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
				local d = i.Position - dragStart
				main2.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
				main.Position = main2.Position
			end
		end)
		UIS.InputEnded:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end)
	end
end

-- TAB 1 DI LAYAR KE-2: UTILITAS
do
	local uA, uB = ext.addTab2("UTILITAS")

	addHeader(uA, "TELEPORT CEPAT")
	local clickTpOn = false
	ext.clickTpT = addToggle(uA, "Click TP", function(on)
		clickTpOn = on
		toast(on and "Click TP: Ketuk layar untuk TP" or "Click TP: MATI")
	end)

	UIS.InputBegan:Connect(function(input, gp)
		if gp or not clickTpOn then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			local _, root = getChar()
			if not root then return end
			local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
			local params = RaycastParams.new()
			params.FilterDescendantsInstances = { player.Character }
			params.FilterType = Enum.RaycastFilterType.Exclude
			local hit = workspace:Raycast(ray.Origin, ray.Direction * 2500, params)
			if hit then
				root.AssemblyLinearVelocity = Vector3.zero
				root.CFrame = CFrame.new(hit.Position + Vector3.new(0, 3.2, 0))
			end
		end
	end)

	local respawnHereOn = false
	local lastDeathCF = nil
	ext.respawnHereT = addToggle(uA, "Respawn di Tempat", function(on)
		respawnHereOn = on
		toast(on and "Respawn di Tempat: AKTIF" or "Respawn di Tempat: MATI")
	end)

	RunService.Heartbeat:Connect(function()
		if not respawnHereOn then return end
		local _, root, hum = getChar()
		if root and hum and hum.Health > 0 then
			lastDeathCF = root.CFrame
		end
	end)

	track(player.CharacterAdded:Connect(function(char)
		if respawnHereOn and lastDeathCF then
			local r = char:WaitForChild("HumanoidRootPart", 4)
			if r then
				task.wait(0.15)
				r.AssemblyLinearVelocity = Vector3.zero
				r.CFrame = lastDeathCF
			end
		end
	end))

	addHeader(uB, "KARAKTER & AFK")
	local antiAfkOn = false
	ext.antiAfkT = addToggle(uB, "Anti-AFK (Anti Kick)", function(on)
		antiAfkOn = on
		toast(on and "Anti-AFK: AKTIF" or "Anti-AFK: MATI")
	end)

	local VirtualUser = game:GetService("VirtualUser")
	track(player.Idled:Connect(function()
		if antiAfkOn then
			pcall(function()
				VirtualUser:CaptureController()
				VirtualUser:ClickButton2(Vector2.zero)
			end)
		end
	end))

	local spinOn = false
	local spinSpeed = 12
	ext.spinT = addToggle(uB, "Spin Karakter", function(on)
		spinOn = on
	end)

	addSlider(uB, uB, "Kecepatan Spin", 1, 50, spinSpeed, function(v)
		spinSpeed = v
	end, "", 150)

	RunService.RenderStepped:Connect(function(dt)
		if not spinOn then return end
		local _, root = getChar()
		if root then
			root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(spinSpeed * 60 * dt), 0)
		end
	end)
end

	-- TAB 2 DI LAYAR KE-2: INTERAKSI

	do
	local iA, iB = ext.addTab2("INTERAKSI")

	addHeader(iA, "INTERAKSI MAP")
	local instantPromptOn = false
	local savedPrompts = setmetatable({}, { __mode = "k" })
	local promptConn = nil

	ext.promptT = addToggle(iA, "Instant Interaksi (0s)", function(on)
		instantPromptOn = on
		if on then
			for _, d in ipairs(workspace:GetDescendants()) do
				if d:IsA("ProximityPrompt") then
					if savedPrompts[d] == nil then savedPrompts[d] = d.HoldDuration end
					d.HoldDuration = 0
				end
			end
			promptConn = workspace.DescendantAdded:Connect(function(d)
				if instantPromptOn and d:IsA("ProximityPrompt") then
					if savedPrompts[d] == nil then savedPrompts[d] = d.HoldDuration end
					d.HoldDuration = 0
				end
			end)
			toast("Instant Interaksi: AKTIF")
		else
			if promptConn then promptConn:Disconnect() promptConn = nil end
			for p, dur in pairs(savedPrompts) do
				if p and p.Parent then pcall(function() p.HoldDuration = dur end) end
			end
			table.clear(savedPrompts)
			toast("Instant Interaksi: MATI")
		end
	end)

	local autoClickOn = false
	local clickRate = 8
	ext.autoClickT = addToggle(iA, "Auto Tap / Klik", function(on)
		autoClickOn = on
		toast(on and "Auto Tap: AKTIF" or "Auto Tap: MATI")
	end)

	addSlider(iA, iA, "Kecepatan Tap", 1, 20, clickRate, function(v)
		clickRate = v
	end, "/dtk", 50)

	do
		local VIM = pcall(function() return game:GetService("VirtualInputManager") end) and game:GetService("VirtualInputManager") or nil
		local VU = game:GetService("VirtualUser")
		local clickAcc = 0
		RunService.Heartbeat:Connect(function(dt)
			if not autoClickOn then return end
			clickAcc += dt
			if clickAcc >= (1 / math.max(1, clickRate)) then
				clickAcc = 0
				pcall(function()
					local cx, cy = camera.ViewportSize.X * 0.5, camera.ViewportSize.Y * 0.5
					if VIM then
						VIM:SendMouseButtonEvent(cx, cy, 0, true, game, 1)
						VIM:SendMouseButtonEvent(cx, cy, 0, false, game, 1)
					else
						VU:Button1Down(Vector2.new(cx, cy), camera.CFrame)
						VU:Button1Up(Vector2.new(cx, cy), camera.CFrame)
					end
				end)
			end
		end)
	end

	local grabToolOn = false
	ext.grabToolT = addToggle(iA, "Auto Ambil Tool", function(on)
		grabToolOn = on
		toast(on and "Auto Ambil Tool: AKTIF" or "Auto Ambil Tool: MATI")
	end)

	RunService.Heartbeat:Connect(function()
		if not grabToolOn then return end
		local char, root, hum = getChar()
		if not (char and root and hum and hum.Health > 0) then return end
		for _, obj in ipairs(workspace:GetChildren()) do
			if obj:IsA("Tool") then
				local handle = obj:FindFirstChild("Handle")
				if handle and handle:IsA("BasePart") and (handle.Position - root.Position).Magnitude <= 35 then
					pcall(function() hum:EquipTool(obj) end)
				end
			end
		end
	end)

	addHeader(iB, "KAMERA & GAYA")
	local fovOn = false
	local customFov = 90
	local origFov = camera.FieldOfView

	ext.fovT = addToggle(iB, "Custom FOV", function(on)
		fovOn = on
		if on then
			origFov = camera.FieldOfView
			camera.FieldOfView = customFov
		else
			camera.FieldOfView = origFov
		end
	end)

	addSlider(iB, iB, "Sudut FOV", 70, 120, customFov, function(v)
		customFov = v
		if fovOn then camera.FieldOfView = customFov end
	end, "°")

	RunService.RenderStepped:Connect(function()
		if fovOn and math.abs(camera.FieldOfView - customFov) > 0.2 then
			camera.FieldOfView = customFov
		end
	end)

	local fakeStyleOn = false
	local savedStyleData = {}
	local carryHeadFolder = nil

	local function clearCarryHead()
		if carryHeadFolder then
			pcall(function() carryHeadFolder:Destroy() end)
			carryHeadFolder = nil
		end
	end

	local function applyFakeStyle(char, state)
		if not char then return end
		if state then
			clearCarryHead()
			local folder = Instance.new("Folder")
			folder.Name = "ZF_CarryHead"
			folder.Parent = char
			carryHeadFolder = folder

			-- 1. Sembunyikan Kepala Asli & Kumpulkan Aksesoris
			local head = char:FindFirstChild("Head")
			local headAccHandles = {}
			if head and head:IsA("BasePart") then
				if savedStyleData[head] == nil then savedStyleData[head] = head.Transparency end
				head.Transparency = 1
				for _, d in ipairs(head:GetChildren()) do
					if d:IsA("Decal") then
						if savedStyleData[d] == nil then savedStyleData[d] = d.Transparency end
						d.Transparency = 1
					end
				end
			end

			for _, acc in ipairs(char:GetChildren()) do
				if acc:IsA("Accessory") then
					local handle = acc:FindFirstChild("Handle")
					if handle and handle:IsA("BasePart") then
						local isHeadAcc = false
						for _, att in ipairs(handle:GetChildren()) do
							if att:IsA("Attachment") and (att.Name:find("Head") or att.Name:find("Hair") or att.Name:find("Hat") or att.Name:find("Face")) then
								isHeadAcc = true
								break
							end
						end
						if isHeadAcc then
							if savedStyleData[handle] == nil then savedStyleData[handle] = handle.Transparency end
							handle.Transparency = 1
							table.insert(headAccHandles, handle)
						end
					end
				end
			end

			-- 2. Buat Kepala & Rambut di Tangan Kanan (Metode CFrame Non-Fisika)
			local rHand = char:FindFirstChild("RightHand")
			local rArmR6 = char:FindFirstChild("Right Arm")
			local gripPart = rHand or rArmR6
			
			if head and gripPart then
				local fakeHead = head:Clone()
				-- Hapus SEMUA pengganggu fisika
				for _, c in ipairs(fakeHead:GetDescendants()) do
					if c:IsA("JointInstance") or c:IsA("Attachment") or c:IsA("Constraint") or c:IsA("BodyMover") or c:IsA("Script") then
						c:Destroy()
					end
				end
				fakeHead.Name = "CarriedHead"
				fakeHead.Transparency = 0
				fakeHead.CanCollide = false
				fakeHead.CanTouch = false
				fakeHead.CanQuery = false
				fakeHead.Massless = true
				fakeHead.Anchored = true -- WELD-FREE
				for _, d in ipairs(fakeHead:GetChildren()) do
					if d:IsA("Decal") then d.Transparency = 0 end
				end
				fakeHead.Parent = folder

				local fakeAccs = {}
				for _, origHandle in ipairs(headAccHandles) do
					local fakeAcc = origHandle:Clone()
					for _, c in ipairs(fakeAcc:GetDescendants()) do
						if c:IsA("JointInstance") or c:IsA("Attachment") or c:IsA("Constraint") or c:IsA("BodyMover") or c:IsA("Script") then
							c:Destroy()
						end
					end
					fakeAcc.Transparency = 0
					fakeAcc.CanCollide = false
					fakeAcc.CanTouch = false
					fakeAcc.CanQuery = false
					fakeAcc.Massless = true
					fakeAcc.Anchored = true -- WELD-FREE
					fakeAcc.Parent = folder
					table.insert(fakeAccs, {fake = fakeAcc, orig = origHandle})
				end

				-- RenderStepped Loop (Update posisi 60fps tanpa las)
				local rsConn
				rsConn = RunService.RenderStepped:Connect(function()
					if not carryHeadFolder or not carryHeadFolder.Parent then
						rsConn:Disconnect()
						return
					end
					local gripOffset = rHand
						and CFrame.new(0, -0.35, -0.25) * CFrame.Angles(math.rad(-20), math.rad(15), 0)
						or CFrame.new(0, -1.05, -0.25) * CFrame.Angles(math.rad(-20), math.rad(15), 0)

					local newHeadCF = gripPart.CFrame * gripOffset
					fakeHead.CFrame = newHeadCF

					for _, accPair in ipairs(fakeAccs) do
						local relCF = head.CFrame:ToObjectSpace(accPair.orig.CFrame)
						accPair.fake.CFrame = newHeadCF * relCF
					end
				end)
			end

			-- 3. Korblox Peg (Metode CFrame Non-Fisika)
			local rUpper = char:FindFirstChild("RightUpperLeg")
			local rLower = char:FindFirstChild("RightLowerLeg")
			local rFoot = char:FindFirstChild("RightFoot")
			local rLegR6 = char:FindFirstChild("Right Leg")

			for _, legPart in ipairs({ rLower, rFoot, rLegR6 }) do
				if legPart and legPart:IsA("BasePart") then
					if savedStyleData[legPart] == nil then savedStyleData[legPart] = legPart.Transparency end
					legPart.Transparency = 1
				end
			end

			local legAnchor = rUpper or rLegR6
			if legAnchor and legAnchor:IsA("BasePart") then
				local korbPart = Instance.new("Part")
				korbPart.Name = "ZF_KorbloxPeg"
				korbPart.Size = Vector3.new(0.8, 1.8, 0.8)
				korbPart.Transparency = 0
				korbPart.CanCollide = false
				korbPart.CanTouch = false
				korbPart.CanQuery = false
				korbPart.Massless = true
				korbPart.Anchored = true -- WELD-FREE
				korbPart.Parent = folder

				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.FileMesh
				m.MeshId = "rbxassetid://902942093"
				m.TextureId = "rbxassetid://902843398"
				m.Scale = Vector3.new(1, 1, 1)
				m.Parent = korbPart

				local kConn
				kConn = RunService.RenderStepped:Connect(function()
					if not carryHeadFolder or not carryHeadFolder.Parent then
						kConn:Disconnect()
						return
					end
					korbPart.CFrame = legAnchor.CFrame * (rUpper and CFrame.new(0, -0.35, 0) or CFrame.new(0, 0.1, 0))
				end)
			end
		else
			clearCarryHead()
			for obj, origTrans in pairs(savedStyleData) do
				if obj and obj.Parent then
					pcall(function() obj.Transparency = origTrans end)
				end
			end
			table.clear(savedStyleData)
		end
	end

	ext.fakeStyleT = addToggle(iB, "Headless & Korblox", function(on)
		fakeStyleOn = on
		local char = getChar()
		if char then applyFakeStyle(char, on) end
		toast(on and "Head in Hand + Korblox: AKTIF" or "Head in Hand + Korblox: MATI")
	end)

	track(player.CharacterAdded:Connect(function(char)
		table.clear(savedStyleData)
		carryHeadFolder = nil
		if fakeStyleOn then
			task.wait(0.35)
			applyFakeStyle(char, true)
		end
	end))
end

-- TAB 3 DI LAYAR KE-2: UNIVERSAL REAL-TIME OBJECT SCANNER (Blok Mandiri)
do
	local scA, scB = ext.addTab2("SCANNER")
	local scanQuery = ""
	local excludeQuery = ""
	local exactMatchOn = false
	local selectedTargetName = nil
	local scanResults = {}
	local liveScanOn = false
	local scanEspOn = false
	local autoCollectOn = false
	local espMap = {}

	local function removeEspFor(inst)
		local entry = espMap[inst]
		if entry then
			if entry.hl then pcall(function() entry.hl:Destroy() end) end
			if entry.bb then pcall(function() entry.bb:Destroy() end) end
			espMap[inst] = nil
		end
	end

	local function clearAllEsp()
		for inst in pairs(espMap) do
			removeEspFor(inst)
		end
	end

	local function getTargetPart(inst)
		if inst:IsA("BasePart") then return inst end
		if inst:IsA("Model") then
			if inst.PrimaryPart and inst.PrimaryPart.Transparency < 0.95 then
				return inst.PrimaryPart
			end
			for _, p in ipairs(inst:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 0.95 then
					return p
				end
			end
			return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
		end
		return nil
	end

	local function hasInteractiveOrFx(obj)
		return obj:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
			or obj:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
			or obj:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
			or obj:FindFirstChildWhichIsA("ParticleEmitter", true) ~= nil
			or obj:FindFirstChildWhichIsA("PointLight", true) ~= nil
	end

	local function isItemValid(inst, part)
		if not (inst and part) then return false end
		if not (inst:IsDescendantOf(workspace) and part:IsDescendantOf(workspace)) then return false end
		local voidY = workspace.FallenPartsDestroyHeight
		if part.Position.Y <= (voidY + 5) or part.Position.Y > 15000 then return false end
		if hasInteractiveOrFx(inst) then return true end
		if inst:IsA("BasePart") then
			return inst.Transparency < 0.95
		elseif inst:IsA("Model") then
			for _, p in ipairs(inst:GetDescendants()) do
				if p:IsA("BasePart") and p.Transparency < 0.95 then
					return true
				end
			end
		end
		return false
	end

	local function syncScanEsp()
		if not scanEspOn then
			clearAllEsp()
			return
		end
		local activeSet = {}
		for _, item in ipairs(scanResults) do
			if isItemValid(item.inst, item.part) then
				activeSet[item.inst] = true
				if not espMap[item.inst] then
					local hl = Instance.new("Highlight")
					hl.Adornee = item.inst
					hl.FillColor = Color3.fromRGB(255, 200, 45)
					hl.OutlineColor = Color3.fromRGB(255, 255, 255)
					hl.FillTransparency = 0.55
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = gui

					local bb = Instance.new("BillboardGui")
					bb.Adornee = item.part
					bb.AlwaysOnTop = true
					bb.Size = UDim2.fromOffset(110, 26)
					bb.StudsOffset = Vector3.new(0, 2.2, 0)
					bb.Parent = gui

					local lbl = Instance.new("TextLabel")
					lbl.Size = UDim2.fromScale(1, 1)
					lbl.BackgroundColor3 = Color3.fromRGB(16, 16, 24)
					lbl.BackgroundTransparency = 0.3
					lbl.Text = item.name
					lbl.Font = Enum.Font.GothamBold
					lbl.TextSize = 11
					lbl.TextColor3 = Color3.fromRGB(255, 225, 95)
					lbl.Parent = bb
					corner(lbl, 6)

					espMap[item.inst] = { hl = hl, bb = bb }
				end
			end
		end
		for inst in pairs(espMap) do
			if not activeSet[inst] or not inst:IsDescendantOf(workspace) then
				removeEspFor(inst)
			end
		end
	end

	local renderScanList
	local function performScan()
		table.clear(scanResults)
		local _, myRoot = getChar()
		local seen = {}
		local plrChars = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then table.insert(plrChars, plr.Character) end
		end

		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("BasePart") or d:IsA("Model") then
				local isPlr = false
				for _, ch in ipairs(plrChars) do
					if d == ch or d:IsDescendantOf(ch) then
						isPlr = true
						break
					end
				end
				if not isPlr then
					local nm = d.Name
					local lowNm = string.lower(nm)
					local match = false
					if scanQuery ~= "" then
						if exactMatchOn then
							match = (lowNm == scanQuery)
						else
							match = string.find(lowNm, scanQuery, 1, true) ~= nil
						end
					else
						match = d:FindFirstChildWhichIsA("TouchTransmitter", true) ~= nil
							or d:FindFirstChildWhichIsA("ProximityPrompt", true) ~= nil
							or d:FindFirstChildWhichIsA("ClickDetector", true) ~= nil
					end

					if match and excludeQuery ~= "" then
						if string.find(lowNm, excludeQuery, 1, true) ~= nil then
							match = false
						end
					end

					if match then
						local part = getTargetPart(d)
						if part and not seen[part] and part.Name ~= "AirwalkPlatform" and part.Name ~= "ZF_GhostScout" and isItemValid(d, part) then
							seen[part] = true
							local dist = myRoot and math.floor((part.Position - myRoot.Position).Magnitude + 0.5) or 0
							table.insert(scanResults, {
								inst = d,
								part = part,
								name = nm,
								dist = dist,
							})
						end
					end
				end
			end
		end

		table.sort(scanResults, function(a, b) return a.dist < b.dist end)
		while #scanResults > 15 do table.remove(scanResults) end

		if renderScanList then renderScanList() end
		syncScanEsp()
	end

	addHeader(scA, "SCANNER REAL-TIME")
	local queryBox = Instance.new("TextBox")
	queryBox.Size = UDim2.new(1, 0, 0, 32)
	queryBox.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	queryBox.Font = Enum.Font.GothamBold
	queryBox.TextSize = 12
	queryBox.TextColor3 = Color3.new(1, 1, 1)
	queryBox.PlaceholderText = "Cari nama item (misal: Coin)..."
	queryBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	queryBox.Text = ""
	queryBox.ClearTextOnFocus = false
	queryBox.LayoutOrder = nextOrder()
	queryBox.Parent = scA
	corner(queryBox, 10)
	addStroke(queryBox, 1.5, 0.25)
	registerPanel(queryBox)

	queryBox:GetPropertyChangedSignal("Text"):Connect(function()
		scanQuery = string.lower((queryBox.Text:gsub("^%s+", ""):gsub("%s+$", "")))
		if liveScanOn then performScan() end
	end)

	local excludeBox = Instance.new("TextBox")
	excludeBox.Size = UDim2.new(1, 0, 0, 32)
	excludeBox.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	excludeBox.Font = Enum.Font.GothamBold
	excludeBox.TextSize = 12
	excludeBox.TextColor3 = Color3.new(1, 1, 1)
	excludeBox.PlaceholderText = "Kecualikan kata (misal: Spawn)..."
	excludeBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	excludeBox.Text = ""
	excludeBox.ClearTextOnFocus = false
	excludeBox.LayoutOrder = nextOrder()
	excludeBox.Parent = scA
	corner(excludeBox, 10)
	addStroke(excludeBox, 1.5, 0.25)
	registerPanel(excludeBox)

	excludeBox:GetPropertyChangedSignal("Text"):Connect(function()
		excludeQuery = string.lower((excludeBox.Text:gsub("^%s+", ""):gsub("%s+$", "")))
		if liveScanOn then performScan() end
	end)

	ext.exactScanT = addToggle(scA, "Nama Persis (Exact)", function(on)
		exactMatchOn = on
		if liveScanOn then performScan() end
	end)

	ext.liveScanT = addToggle(scA, "Auto Scan Real-Time", function(on)
		liveScanOn = on
		if on then
			performScan()
			toast("Auto Scan Real-Time: AKTIF")
		else
			toast("Auto Scan Real-Time: MATI")
		end
	end)

	ext.scanEspT = addToggle(scA, "ESP Hasil Scan", function(on)
		scanEspOn = on
		if on and #scanResults == 0 then
			performScan()
		else
			syncScanEsp()
		end
	end)

	local selScanLbl = Instance.new("TextLabel")
	selScanLbl.Size = UDim2.new(1, 0, 0, 22)
	selScanLbl.BackgroundTransparency = 1
	selScanLbl.Text = "Target Auto: Semua Hasil"
	selScanLbl.Font = Enum.Font.GothamBold
	selScanLbl.TextSize = 11
	selScanLbl.TextColor3 = Color3.fromRGB(160, 215, 255)
	selScanLbl.TextXAlignment = Enum.TextXAlignment.Left
	selScanLbl.TextTruncate = Enum.TextTruncate.AtEnd
	selScanLbl.LayoutOrder = nextOrder()
	selScanLbl.Parent = scA

	ext.autoCollectT = addToggle(scA, "Auto TP Nama Terpilih", function(on)
		autoCollectOn = on
		if on and #scanResults == 0 then
			performScan()
		end
		local targetDesc = selectedTargetName or "Semua Hasil"
		toast(on and ("Auto TP (" .. targetDesc .. "): AKTIF") or "Auto TP: MATI")
	end)

	addButton(scA, "Reset Pilihan & Scan", function()
		if ext.liveScanT and ext.liveScanT.on then ext.liveScanT.set(false) end
		if ext.autoCollectT and ext.autoCollectT.on then ext.autoCollectT.set(false) end
		if ext.scanEspT and ext.scanEspT.on then ext.scanEspT.set(false) end
		selectedTargetName = nil
		selScanLbl.Text = "Target Auto: Semua Hasil"
		table.clear(scanResults)
		clearAllEsp()
		if renderScanList then renderScanList() end
		toast("Scanner & pilihan direset")
	end)

	-- Loop Real-Time Scan setiap 0.8 detik saat Auto Scan aktif
	task.spawn(function()
		while task.wait(0.8) do
			if liveScanOn then
				pcall(performScan)
			end
		end
	end)

	-- Loop Auto Collect khusus target terpilih (hanya objek valid & terlihat)
	task.spawn(function()
		while task.wait(0.25) do
			if autoCollectOn then
				local _, root = getChar()
				if root then
					for _, item in ipairs(scanResults) do
						if not autoCollectOn then break end
						local isTarget = (selectedTargetName == nil) or (item.name == selectedTargetName)
						local p = item.part
						if isTarget and isItemValid(item.inst, p) then
							if firetouchinterest and p:FindFirstChildOfClass("TouchTransmitter") then
								pcall(function()
									firetouchinterest(root, p, 0)
									task.wait(0.03)
									firetouchinterest(root, p, 1)
								end)
							else
								root.AssemblyLinearVelocity = Vector3.zero
								root.CFrame = p.CFrame + Vector3.new(0, 2.5, 0)
								task.wait(0.18)
							end
							if not isItemValid(item.inst, p) then
								removeEspFor(item.inst)
							end
						else
							removeEspFor(item.inst)
						end
					end
				end
			end
		end
	end)

	addHeader(scB, "HASIL LIVE (KETUK = PILIH & TP)")
	local scanListFrame = Instance.new("Frame")
	scanListFrame.Size = UDim2.new(1, 0, 0, 0)
	scanListFrame.AutomaticSize = Enum.AutomaticSize.Y
	scanListFrame.BackgroundTransparency = 1
	scanListFrame.LayoutOrder = nextOrder()
	scanListFrame.Parent = scB

	local scanListLayout = Instance.new("UIListLayout", scanListFrame)
	scanListLayout.Padding = UDim.new(0, 5)
	scanListLayout.SortOrder = Enum.SortOrder.LayoutOrder

	renderScanList = function()
		for _, c in ipairs(scanListFrame:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		if #scanResults == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 24)
			empty.BackgroundTransparency = 1
			empty.Text = "Nyalakan 'Auto Scan Real-Time'..."
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 11
			empty.TextColor3 = Color3.fromRGB(140, 145, 170)
			empty.TextXAlignment = Enum.TextXAlignment.Left
			empty.Parent = scanListFrame
			return
		end
		for idx, item in ipairs(scanResults) do
			local isChosen = (selectedTargetName == item.name)
			local b = Instance.new("TextButton")
			b.Size = UDim2.new(1, 0, 0, 28)
			b.LayoutOrder = idx
			b.BackgroundColor3 = isChosen and Color3.fromRGB(50, 90, 170) or Color3.fromRGB(26, 26, 36)
			b.Text = string.format("[%dm] %s", item.dist, item.name)
			b.Font = Enum.Font.GothamBold
			b.TextSize = 11.5
			b.TextColor3 = isChosen and Color3.fromRGB(130, 235, 255) or Color3.fromRGB(255, 225, 110)
			b.TextTruncate = Enum.TextTruncate.AtEnd
			b.Parent = scanListFrame
			corner(b, 8)
			registerPanel(b)

			b.MouseButton1Click:Connect(function()
				selectedTargetName = item.name
				selScanLbl.Text = "Target Auto: " .. item.name
				local _, root = getChar()
				if root and isItemValid(item.inst, item.part) then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = item.part.CFrame + Vector3.new(0, 3, 0)
					toast("TP & Pilih: " .. item.name)
				else
					removeEspFor(item.inst)
					toast("Objek kosong/hilang, dilewati!")
					if liveScanOn then performScan() return end
				end
				renderScanList()
			end)
		end
	end
	renderScanList()
end

-- TAB 4 DI LAYAR KE-2: WAYPOINT+ (Multi-Titik Permanen per-Map + Auto Loop TP)
do
	local wpA, wpB = ext.addTab2("WAYPOINT+")
	local HttpService = game:GetService("HttpService")
	local wpFile = "ZeFera_WP_" .. tostring(game.PlaceId) .. ".json"
	local waypoints = {}
	local loopWpOn = false
	local loopDelay = 0.2

	local function saveWaypointsToFile()
		if type(writefile) == "function" then
			pcall(function()
				local raw = {}
				for _, wp in ipairs(waypoints) do
					table.insert(raw, { name = wp.name, x = wp.x, y = wp.y, z = wp.z })
				end
				writefile(wpFile, HttpService:JSONEncode(raw))
			end)
		end
	end

	local function loadWaypointsFromFile()
		if type(isfile) == "function" and type(readfile) == "function" then
			pcall(function()
				if isfile(wpFile) then
					local decoded = HttpService:JSONDecode(readfile(wpFile))
					if type(decoded) == "table" then
						table.clear(waypoints)
						for _, wp in ipairs(decoded) do
							if type(wp) == "table" and wp.x and wp.y and wp.z then
								table.insert(waypoints, {
									name = tostring(wp.name or ("Titik " .. (#waypoints + 1))),
									x = tonumber(wp.x),
									y = tonumber(wp.y),
									z = tonumber(wp.z),
								})
							end
						end
					end
				end
			end)
		end
	end

	loadWaypointsFromFile()

	local renderWpList
	addHeader(wpA, "TAMBAH & LOOP WAYPOINT")

	local wpNameBox = Instance.new("TextBox")
	wpNameBox.Size = UDim2.new(1, 0, 0, 32)
	wpNameBox.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
	wpNameBox.Font = Enum.Font.GothamBold
	wpNameBox.TextSize = 12
	wpNameBox.TextColor3 = Color3.new(1, 1, 1)
	wpNameBox.PlaceholderText = "Nama lokasi (opsional)..."
	wpNameBox.PlaceholderColor3 = Color3.fromRGB(130, 130, 150)
	wpNameBox.Text = ""
	wpNameBox.ClearTextOnFocus = false
	wpNameBox.LayoutOrder = nextOrder()
	wpNameBox.Parent = wpA
	corner(wpNameBox, 10)
	addStroke(wpNameBox, 1.5, 0.25)
	registerPanel(wpNameBox)

	addButton(wpA, "+ Simpan Posisi Saat Ini", function()
		local _, root = getChar()
		if not root then
			toast("Karakter belum siap!")
			return
		end
		local label = wpNameBox.Text:gsub("^%s+", ""):gsub("%s+$", "")
		if label == "" then
			label = "Titik " .. tostring(#waypoints + 1)
		end
		local pos = root.Position
		table.insert(waypoints, {
			name = label,
			x = math.floor(pos.X * 100 + 0.5) / 100,
			y = math.floor(pos.Y * 100 + 0.5) / 100,
			z = math.floor(pos.Z * 100 + 0.5) / 100,
		})
		wpNameBox.Text = ""
		saveWaypointsToFile()
		if renderWpList then renderWpList() end
		toast("Disimpan: " .. label)
	end)

	ext.wpLoopT = addToggle(wpA, "Auto Loop TP (Berurutan)", function(on)
		loopWpOn = on
		if on and #waypoints == 0 then
			toast("Daftar titik masih kosong!")
		else
			toast(on and "Auto Loop TP: AKTIF" or "Auto Loop TP: MATI")
		end
	end)

	addSlider(wpA, wpA, "Jeda Loop TP", 0.05, 10, loopDelay, function(v)
		loopDelay = v
	end, "d", 100)

	addButton(wpA, "Hapus Semua Titik", function()
		if ext.wpLoopT and ext.wpLoopT.on then ext.wpLoopT.set(false) end
		table.clear(waypoints)
		saveWaypointsToFile()
		if renderWpList then renderWpList() end
		toast("Semua waypoint dihapus")
	end)

	-- Loop Otomatis Berpindah antar Titik (Kecepatan Tinggi)
	task.spawn(function()
		local idx = 1
		while true do
			if loopWpOn and #waypoints > 0 then
				if idx > #waypoints then idx = 1 end
				local wp = waypoints[idx]
				local _, root = getChar()
				if wp and root then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = CFrame.new(wp.x, wp.y, wp.z)
				end
				idx += 1
				task.wait(math.max(0.05, loopDelay))
			else
				idx = 1
				task.wait(0.15)
			end
		end
	end)

	addHeader(wpB, "DAFTAR LOKASI TERSIMPAN")
	local wpListFrame = Instance.new("Frame")
	wpListFrame.Size = UDim2.new(1, 0, 0, 0)
	wpListFrame.AutomaticSize = Enum.AutomaticSize.Y
	wpListFrame.BackgroundTransparency = 1
	wpListFrame.LayoutOrder = nextOrder()
	wpListFrame.Parent = wpB

	local wpListLayout = Instance.new("UIListLayout", wpListFrame)
	wpListLayout.Padding = UDim.new(0, 5)
	wpListLayout.SortOrder = Enum.SortOrder.LayoutOrder

	renderWpList = function()
		for _, c in ipairs(wpListFrame:GetChildren()) do
			if c:IsA("GuiObject") then c:Destroy() end
		end
		if #waypoints == 0 then
			local empty = Instance.new("TextLabel")
			empty.Size = UDim2.new(1, 0, 0, 24)
			empty.BackgroundTransparency = 1
			empty.Text = "Belum ada titik tersimpan di map ini."
			empty.Font = Enum.Font.GothamMedium
			empty.TextSize = 11
			empty.TextColor3 = Color3.fromRGB(140, 145, 170)
			empty.TextXAlignment = Enum.TextXAlignment.Left
			empty.Parent = wpListFrame
			return
		end
		for i, wp in ipairs(waypoints) do
			local row = Instance.new("Frame")
			row.Size = UDim2.new(1, 0, 0, 30)
			row.LayoutOrder = i
			row.BackgroundColor3 = Color3.fromRGB(26, 26, 36)
			row.Parent = wpListFrame
			corner(row, 8)
			registerPanel(row)

			local tpBtn = Instance.new("TextButton")
			tpBtn.Size = UDim2.new(1, -34, 1, 0)
			tpBtn.Position = UDim2.fromOffset(0, 0)
			tpBtn.BackgroundTransparency = 1
			tpBtn.Text = string.format("  %d. %s", i, wp.name)
			tpBtn.Font = Enum.Font.GothamBold
			tpBtn.TextSize = 11.5
			tpBtn.TextColor3 = Color3.fromRGB(130, 235, 255)
			tpBtn.TextXAlignment = Enum.TextXAlignment.Left
			tpBtn.TextTruncate = Enum.TextTruncate.AtEnd
			tpBtn.Parent = row

			tpBtn.MouseButton1Click:Connect(function()
				local _, root = getChar()
				if root then
					root.AssemblyLinearVelocity = Vector3.zero
					root.CFrame = CFrame.new(wp.x, wp.y, wp.z)
					toast("TP: " .. wp.name)
				end
			end)

			local delBtn = Instance.new("TextButton")
			delBtn.Size = UDim2.fromOffset(26, 24)
			delBtn.Position = UDim2.new(1, -29, 0.5, -12)
			delBtn.BackgroundColor3 = Color3.fromRGB(165, 45, 65)
			delBtn.Text = "X"
			delBtn.Font = Enum.Font.GothamBlack
			delBtn.TextSize = 11
			delBtn.TextColor3 = Color3.new(1, 1, 1)
			delBtn.Parent = row
			corner(delBtn, 6)

			delBtn.MouseButton1Click:Connect(function()
				table.remove(waypoints, i)
				saveWaypointsToFile()
				renderWpList()
				toast("Titik dihapus")
			end)
		end
	end
	renderWpList()
end

-- Respawn & Unload --

track(player.CharacterAdded:Connect(function()
	stopFly()
	if flyToggle and flyToggle.on then flyToggle.on = false flyToggle.set(false) end
	if comboToggle.on then comboToggle.on = false comboToggle.set(false) end
	if airToggle.on then airToggle.set(false) end
end))

do
	local UserInputService = game:GetService("UserInputService")
	local targetGui = gui
	local refSF, hostFrame = nil, nil
	if targetGui then
		for _, v in ipairs(targetGui:GetDescendants()) do
			if v:IsA("ScrollingFrame") and v.Size.X.Scale >= 0.9 and v.Size.Y.Scale >= 0.5 then
				v.Size = UDim2.new(v.Size.X.Scale, v.Size.X.Offset - 32, v.Size.Y.Scale, v.Size.Y.Offset)
				v.ScrollBarThickness = 0
				if not refSF then
					refSF = v
					hostFrame = v.Parent
				end
			end
		end
	end

	if refSF and hostFrame then
		local scrollTrack = Instance.new("Frame")
		scrollTrack.Name = "RightScrollTrack"
		scrollTrack.Size = UDim2.new(0, 26, refSF.Size.Y.Scale, refSF.Size.Y.Offset - 6)
		scrollTrack.Position = UDim2.new(1, -28, refSF.Position.Y.Scale, refSF.Position.Y.Offset + 3)
		scrollTrack.BackgroundColor3 = Color3.fromRGB(22, 22, 32)
		scrollTrack.BorderSizePixel = 0
		scrollTrack.ZIndex = 20
		scrollTrack.Parent = hostFrame
		corner(scrollTrack, 10)
		addStroke(scrollTrack, 1.4, 0.25)

		local thumb = Instance.new("TextButton")
		thumb.Name = "RightScrollThumb"
		thumb.Size = UDim2.new(1, -4, 0, 66)
		thumb.Position = UDim2.fromOffset(2, 0)
		thumb.BackgroundColor3 = Color3.fromRGB(64, 68, 104)
		thumb.Text = "▲\n≡\n▼"
		thumb.Font = Enum.Font.GothamBold
		thumb.TextSize = 11
		thumb.LineHeight = 0.95
		thumb.TextColor3 = Color3.fromRGB(240, 244, 255)
		thumb.AutoButtonColor = false
		thumb.ZIndex = 21
		thumb.Parent = scrollTrack
		corner(thumb, 8)
		addStroke(thumb, 1.4, 0.55)

		local draggingScroll = false

		local function getActiveSF()
			for _, v in ipairs(hostFrame:GetChildren()) do
				if v:IsA("ScrollingFrame") and v.Visible and v.Size.Y.Scale >= 0.5 then
					return v
				end
			end
			return nil
		end

		local function setScrollFromY(yPos)
			local sf = getActiveSF()
			if not sf then return end
			local maxTrack = math.max(1, scrollTrack.AbsoluteSize.Y - thumb.AbsoluteSize.Y)
			local relY = math.clamp(yPos - scrollTrack.AbsolutePosition.Y - (thumb.AbsoluteSize.Y * 0.5), 0, maxTrack)
			local ratio = relY / maxTrack
			local maxCanvas = math.max(0, sf.AbsoluteCanvasSize.Y - sf.AbsoluteWindowSize.Y)
			sf.CanvasPosition = Vector2.new(0, ratio * maxCanvas)
		end

		thumb.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				draggingScroll = true
				thumb.BackgroundColor3 = Color3.fromRGB(95, 102, 150)
			end
		end)

		scrollTrack.InputBegan:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				draggingScroll = true
				setScrollFromY(inp.Position.Y)
			end
		end)

		track(UserInputService.InputChanged:Connect(function(inp)
			if not draggingScroll then return end
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseMovement then
				setScrollFromY(inp.Position.Y)
			end
		end))

		track(UserInputService.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.Touch or inp.UserInputType == Enum.UserInputType.MouseButton1 then
				draggingScroll = false
				thumb.BackgroundColor3 = Color3.fromRGB(58, 62, 92)
			end
		end))

		RunService.RenderStepped:Connect(function()
			local sf = getActiveSF()
			if not sf then return end
			local maxCanvas = math.max(0, sf.AbsoluteCanvasSize.Y - sf.AbsoluteWindowSize.Y)
			scrollTrack.Visible = maxCanvas > 2
			if maxCanvas > 2 and not draggingScroll then
				local ratio = math.clamp(sf.CanvasPosition.Y / maxCanvas, 0, 1)
				local maxTrack = math.max(0, scrollTrack.AbsoluteSize.Y - thumb.AbsoluteSize.Y)
				thumb.Position = UDim2.fromOffset(2, math.floor(ratio * maxTrack))
			end
		end)
	end
end

unloadHub = function()
	for _, t in pairs(toggleReg) do
		if type(t) == "table" and type(t.set) == "function" and t.on then
			pcall(t.set, false)
		end
	end
	tintTarget = 1
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	pcall(function() tintGui:Destroy() end)
	pcall(function() skelFolder:Destroy() end)
	pcall(function() gui:Destroy() end)
	pcall(function() getgenv().ZeFeraUnload = nil end)
end
pcall(function() getgenv().ZeFeraUnload = unloadHub end)

setOpen(true)

end, function(e) return debug.traceback(tostring(e), 2) end)

if not __ok then
	warn("[ZeFera Hub] ERROR:\n" .. tostring(__err))
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", {
			Title = "ZeFera Hub error",
			Text = tostring(__err):sub(1, 150),
			Duration = 10,
		}) 
     end)
	end