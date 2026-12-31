-- The look of the screen. One idea: everything hangs under an umbrella.
-- Shops and the map open like an umbrella and take its colours, buttons are little round puddles, stats are raindrops.
-- Change the colours and fonts right here and the whole game follows.
local UI = {}
local Tween, RS, RunService, UIS = game:GetService("TweenService"), game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("UserInputService")
local player = game:GetService("Players").LocalPlayer
local rgb, V2, U2, U, S2 = Color3.fromRGB, Vector2.new, UDim2.new, UDim2.fromOffset, UDim2.fromScale
local INK = rgb(31, 51, 71)      -- words and edges
local MIST = rgb(240, 247, 249)  -- boards and buttons
local PALE = rgb(203, 222, 230)  -- quiet parts of a board
local PUDDLE = rgb(168, 213, 228)
local WATER = rgb(58, 152, 188)  -- raindrops, breath
local COIN = rgb(250, 202, 84)
local RED = rgb(226, 86, 78)
local GREEN = rgb(92, 178, 122)
local WOOD = rgb(150, 100, 66)
local WHITE = Color3.new(1, 1, 1)
local SIGN = Font.new("rbxasset://fonts/families/DenkOne.json") -- names, numbers, buttons
local BODY = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.ExtraBold)
UI.INK, UI.MIST, UI.PALE, UI.WATER, UI.COIN, UI.RED, UI.GREEN, UI.SIGN, UI.BODY = INK, MIST, PALE, WATER, COIN, RED, GREEN, SIGN, BODY

---------------------------------------------------------------- small helpers
local function make(class, props, parent)
	local i = Instance.new(class)
	for k, v in props do i[k] = v end
	i.Parent = parent
	return i
end
local function box(parent, props)
	local base = {BorderSizePixel = 0, BackgroundColor3 = MIST}
	for k, v in props do base[k] = v end
	return make(props.Text and "TextButton" or "Frame", base, parent)
end
local function round(f, r) return make("UICorner", {CornerRadius = r and UDim.new(0, r) or UDim.new(0.5, 0)}, f) end
local function edge(f, color, thick, clear) return make("UIStroke", {Color = color, Thickness = thick, Transparency = clear or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border}, f) end
local function ink(parent, props) -- dark words on a board
	local base = {BackgroundTransparency = 1, TextColor3 = INK, FontFace = BODY, TextSize = 18, Text = "", Size = S2(1, 1)}
	for k, v in props do base[k] = v end
	return make("TextLabel", base, parent)
end
local function text(parent, props, thick) -- white words with a dark edge, for on top of the world
	local base = {TextColor3 = WHITE}
	for k, v in props do base[k] = v end
	local t = ink(parent, base)
	make("UIStroke", {Color = INK, Thickness = thick or 2, Transparency = 0.1, LineJoinMode = Enum.LineJoinMode.Round}, t)
	return t
end
local function tween(i, time, goal, style) local t = Tween:Create(i, TweenInfo.new(time, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal) t:Play() return t end
-- a raindrop, w wide
local function drop(parent, w, pos, color)
	local f = make("Frame", {Size = U(w, w * 1.21), Position = pos, BackgroundTransparency = 1}, parent)
	local a = box(f, {Size = U(w, w), Position = U(0, w * 0.21), BackgroundColor3 = color})
	round(a)
	local b = box(f, {AnchorPoint = V2(0.5, 0.5), Size = U(w / 2, w / 2), Position = U(w / 2, w * 0.357), Rotation = 45, BackgroundColor3 = color})
	return {frame = f, paint = function(c) a.BackgroundColor3, b.BackgroundColor3 = c, c end}
end

local gui = make("ScreenGui", {Name = "PuddleUI", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling}, player and player:WaitForChild("PlayerGui") or game:GetService("StarterGui"))
local root = make("Frame", {Name = "Root", BackgroundTransparency = 1, Size = S2(1, 1), AnchorPoint = V2(0.5, 0.5), Position = S2(0.5, 0.5)}, gui)
local scale = make("UIScale", {}, root)
local function fit()
	local v = workspace.CurrentCamera.ViewportSize
	local s = math.clamp(math.min(v.Y / 720, v.X / 900), 0.6, 1.4)
	scale.Scale = s
	root.Size = S2(1 / s, 1 / s)
	for _, f in root:GetChildren() do if f:GetAttribute("Window") then f.Position = S2(0.5, v.Y < 500 and 0.5 or 0.46) end end
end
fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fit)
UI.sound = function() end -- the game plugs its sounds in here

-- a tiny 3D picture
local function picture(parent, model, props, fov, cam)
	local base = {BackgroundTransparency = 1, Ambient = rgb(178, 186, 200), LightColor = WHITE, LightDirection = Vector3.new(-1, -2, -1.2)}
	for k, v in props do base[k] = v end
	local v = make("ViewportFrame", base, parent)
	v.CurrentCamera = make("Camera", {FieldOfView = fov, CFrame = cam}, v)
	if model then model.Parent = v end
	return v
end
local LEAN = CFrame.Angles(0, 0, 0.36) * CFrame.Angles(0.24, 0, 0)
local function brolly(i) local m = RS.LowPolyKit["Open" .. i]:Clone() m:PivotTo(LEAN) return m end
local BROLLY_CAM = CFrame.lookAt(Vector3.new(0, 0.4, 10.4), Vector3.new(0, 0, 0))

---------------------------------------------------------------- corner: coins, and how long it keeps raining
local keys = {} -- the little key labels: none on a phone, other letters on a controller
local corner = make("Frame", {Name = "Corner", AnchorPoint = V2(1, 1), Position = U2(1, -20, 1, -18), Size = U(280, 84), BackgroundTransparency = 1}, root)
local coinDot = box(corner, {Position = U2(1, -32, 1, -34), Size = U(32, 32), BackgroundColor3 = COIN})
round(coinDot)
edge(coinDot, INK, 2.5)
drop(coinDot, 12, U(10, 7), rgb(214, 156, 52))
local coins = text(corner, {Name = "Coins", Position = U2(0, 0, 1, -38), Size = U2(1, -42, 0, 38), TextXAlignment = Enum.TextXAlignment.Right, FontFace = SIGN, TextSize = 36}, 2.5)
local rainDrop = drop(corner, 20, U2(1, -26, 0, 6), WATER)
local tube = box(corner, {AnchorPoint = V2(1, 0), Position = U2(1, -42, 0, 12), Size = U(130, 14), BackgroundColor3 = INK, BackgroundTransparency = 0.45})
round(tube)
edge(tube, MIST, 2, 0.15)
local tubeFill = box(tube, {AnchorPoint = V2(1, 0), Position = S2(1, 0), Size = S2(1, 1), BackgroundColor3 = rgb(120, 200, 232)})
round(tubeFill)
local clock = text(corner, {Name = "Rain", Position = U(0, 4), Size = U2(1, -182, 0, 30), TextXAlignment = Enum.TextXAlignment.Right, TextSize = 19})

local function place() -- on a phone the jump button lives in the bottom corner, so this moves up
	local touch = UIS.PreferredInput == Enum.PreferredInput.Touch
	corner.AnchorPoint, corner.Position = V2(1, touch and 0 or 1), touch and U2(1, -20, 0, 8) or U2(1, -20, 1, -18)
	for _, k in keys do
		local pad = UIS.PreferredInput == Enum.PreferredInput.Gamepad
		k.frame.Visible, k.word.Text = not touch and (not pad or k.pad ~= nil), pad and k.pad or k.key
	end
end
UIS:GetPropertyChangedSignal("PreferredInput"):Connect(place)

local hint = text(root, {Name = "Hint", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -146), Size = U(700, 26), TextSize = 21})
local big = text(root, {Name = "Big", AnchorPoint = V2(0.5, 0), Position = S2(0.5, 0.17), Size = U(900, 46), FontFace = SIGN, TextSize = 40}, 3)

---------------------------------------------------------------- the row at the bottom: your umbrella, what you caught, the map
local bar = make("Frame", {Name = "Hotbar", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -14), Size = U(536, 80), BackgroundTransparency = 1}, root)
local function badge(parent, key, pad) -- which key to press
	local b = box(parent, {Name = "Key", Position = U(-4, -4), Size = U(22, 22), BackgroundColor3 = INK, ZIndex = 6})
	round(b, 7)
	table.insert(keys, {frame = b, key = key, pad = pad, word = ink(b, {Text = key, TextColor3 = WHITE, FontFace = SIGN, TextSize = 15, ZIndex = 7})})
	return b
end
local function puddle(parent, name, size, pos, props) -- a round button
	local base = {Name = name, Size = U(size, size), Position = pos, Text = "", AutoButtonColor = false, BackgroundColor3 = MIST}
	for k, v in props or {} do base[k] = v end
	local b = box(parent, base)
	round(b)
	edge(b, INK, 3)
	return b
end
UI.puddle, UI.badge = puddle, badge
local mine = puddle(bar, "Umbrella", 74, U(0, 6))
UI.Slot1 = mine
badge(mine, "1", "Y")
local minePic
function UI.umbrella(i)
	if minePic then minePic:Destroy() end
	minePic = picture(mine, brolly(i), {Size = U(66, 66), Position = U(4, 3)}, 40, BROLLY_CAM)
end
local catches = {}
for i = 2, 8 do
	local f = box(bar, {Name = "Catch" .. i, Position = U(90 + (i - 2) * 54, 27), Size = U(46, 46), BackgroundColor3 = INK, BackgroundTransparency = 0.72})
	round(f)
	catches[i] = {frame = f, line = edge(f, MIST, 1.5, 0.5), kg = text(f, {Name = "Weight", AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, 7), Size = U(60, 16), TextSize = 14, FontFace = SIGN, ZIndex = 4})}
end
UI.fish = nil -- the game sets this: name -> a model of that fish
function UI.slot(i, name, info)
	local c = catches[i]
	if not c then return end
	c.kg.Text = info or ""
	if c.name == name then return end
	c.name = name
	if c.pic then c.pic:Destroy() c.pic = nil end
	local full = name ~= ""
	c.frame.BackgroundColor3, c.frame.BackgroundTransparency = full and MIST or INK, full and 0 or 0.72
	c.line.Color, c.line.Transparency, c.line.Thickness = full and INK or MIST, full and 0 or 0.5, full and 2.5 or 1.5
	local m = full and UI.fish and UI.fish(name)
	if m then
		m:PivotTo(CFrame.Angles(0, math.rad(118), 0))
		local at, size = m:GetBoundingBox()
		c.pic = picture(c.frame, m, {Size = U(44, 44), Position = U(1, 0), ZIndex = 2}, 26, CFrame.lookAt(at.Position + Vector3.new(0, 0.25, 1).Unit * math.max(size.X, size.Y, size.Z) * 2.3, at.Position))
		c.frame.Size = U(20, 20)
		c.frame.Position = U(103 + (i - 2) * 54, 40)
		tween(c.frame, 0.35, {Size = U(46, 46), Position = U(90 + (i - 2) * 54, 27)}, Enum.EasingStyle.Back)
	end
end
function UI.select(on) -- your umbrella lifts up while you hold it
	tween(mine, 0.22, {Position = U(0, on and -3 or 6)}, Enum.EasingStyle.Back)
	local line = mine:FindFirstChildOfClass("UIStroke")
	line.Color, line.Thickness = on and WATER or INK, on and 4 or 3
end
local pulsing
function UI.pulse(on) -- "press this"
	local line = mine:FindFirstChildOfClass("UIStroke")
	if pulsing then pulsing:Cancel() pulsing = nil line.Color, line.Thickness = INK, 3 end
	if on then
		line.Color, line.Thickness = COIN, 4
		pulsing = Tween:Create(line, TweenInfo.new(0.45, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {Thickness = 11})
		pulsing:Play()
	end
end
UI.MapButton = puddle(bar, "MapButton", 46, U(90 + 7 * 54 + 12, 27))
badge(UI.MapButton, "M")
place()
do -- a little folded map
	for k = 0, 2 do box(UI.MapButton, {Position = U(10 + k * 9, k == 1 and 14 or 12), Size = U(9, 21), BackgroundColor3 = k == 1 and rgb(120, 200, 180) or rgb(150, 218, 196)}) end
	local x = box(UI.MapButton, {AnchorPoint = V2(0.5, 0.5), Position = U(27, 21), Size = U(6, 6), BackgroundColor3 = RED})
	round(x)
end

---------------------------------------------------------------- bars: breath, the fish, your grip
local function pill(name, y, w, color)
	local f = box(root, {Name = name, AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, y), Size = U(w, 16), BackgroundColor3 = INK, BackgroundTransparency = 0.4, Visible = false})
	round(f)
	edge(f, MIST, 2.5)
	local fill = box(f, {Size = S2(1, 1), BackgroundColor3 = color})
	round(fill)
	return {frame = f, fill = fill, label = text(f, {AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 0, -3), Size = U2(1, 0, 0, 20), TextSize = 17}), set = function(a) fill.Size = U2(math.clamp(a, 0, 1), 0, 1, 0) end}
end
local breath = pill("Breath", -104, 380, rgb(130, 214, 240))
breath.label.Position, breath.label.TextXAlignment = U2(0.5, 0, 0, -3), Enum.TextXAlignment.Left
local energy, grip = pill("Energy", -236, 300, COIN), pill("Grip", -190, 300, MIST)
grip.label.Text = "Your grip"
local danger = {}
for i, d in {{S2(1, 0.22), S2(0, 0), 90}, {S2(1, 0.22), S2(0, 0.78), 270}} do
	danger[i] = make("Frame", {Size = d[1], Position = d[2], BackgroundColor3 = rgb(170, 30, 50), BorderSizePixel = 0, BackgroundTransparency = 1, ZIndex = 0}, gui)
	make("UIGradient", {Rotation = d[3], Transparency = NumberSequence.new(0, 1)}, danger[i])
end
local flash = make("Frame", {Size = S2(1, 1), BackgroundColor3 = rgb(205, 240, 250), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 20}, gui)
UI.Touch = puddle(root, "Touch", 112, U2(1, -30, 1, -190), {AnchorPoint = V2(1, 1), Visible = false})
ink(UI.Touch, {Text = "Pull", FontFace = SIGN, TextSize = 30})

---------------------------------------------------------------- windows: a board hanging under an umbrella
local windows = {}
local TOP = 0.262 -- how high the umbrella is compared to how wide
local function canopy(parent, wide, pos, z)
	local high = wide * TOP
	local v = make("ViewportFrame", {Name = "Canopy", BackgroundTransparency = 1, AnchorPoint = V2(0.5, 0), Position = pos, Size = U(wide, high), ZIndex = z or 5, Ambient = rgb(196, 200, 210), LightColor = rgb(120, 118, 112), LightDirection = Vector3.new(-0.5, -1, -0.7)}, parent)
	local tall = high / (wide * 0.95 / 20) -- how many studs fit from top to bottom
	local look = Vector3.new(0, 0.33, 0)
	v.CurrentCamera = make("Camera", {FieldOfView = 2, CFrame = CFrame.lookAt(look + Vector3.new(0, 0.12, 1).Unit * (tall / 2 / math.tan(math.rad(1))), look)}, v) -- seen from very far away, so nothing bulges
	local bits = {}
	task.spawn(function()
		for i, n in {"CanopyA", "CanopyB"} do
			local p = RS:WaitForChild("LowPolyKit"):WaitForChild(n):Clone()
			p.CFrame = CFrame.new(p:GetAttribute("Mid"))
			if bits[i] then p.Color = bits[i] end
			p.Parent = v
			bits[i] = p
		end
	end)
	return v, function(a, b, slow)
		for i, c in {a, b} do
			local p = bits[i]
			if typeof(p) == "Instance" then if slow then tween(p, 0.25, {Color = c}) else p.Color = c end else bits[i] = c end
		end
	end
end
local function window(name, w, h, a, b)
	local f = make("Frame", {Name = name, AnchorPoint = V2(0.5, 0.5), Position = S2(0.5, workspace.CurrentCamera.ViewportSize.Y < 500 and 0.5 or 0.46), Size = U(w, h), BackgroundTransparency = 1, Visible = false, Active = true}, root)
	f:SetAttribute("Window", true)
	local hook = make("Frame", {AnchorPoint = V2(0.5, 0), Position = U2(0.5, 9, 1, -8), Size = U(46, 24), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 1}, f) -- the handle peeks out below
	local loop = make("Frame", {Position = U(8, -16), Size = U(28, 28), BackgroundTransparency = 1}, hook)
	round(loop)
	edge(loop, WOOD, 8)
	box(f, {Name = "Lip", Position = U(30, 92), Size = U2(1, -60, 1, -92), BackgroundColor3 = rgb(166, 190, 202), ZIndex = 2}):SetAttribute("Lip", true)
	round(f.Lip, 26)
	local board = box(f, {Name = "Board", Position = U(30, 92), Size = U2(1, -60, 1, -100), ClipsDescendants = true, ZIndex = 3, Active = true})
	round(board, 26)
	local wide = w + 36
	local top, paint = canopy(f, wide, U2(0.5, 0, 0, 146 - wide * TOP), 5)
	paint(a, b)
	local close = puddle(f, "Close", 40, U2(1, -84, 0, 138), {BackgroundColor3 = INK, ZIndex = 6})
	close.UIStroke.Color = MIST
	ink(close, {Text = "x", TextColor3 = WHITE, FontFace = SIGN, TextSize = 26, Position = U(0, -2), ZIndex = 7})
	local me = {frame = f, board = board, paint = paint}
	function me.show(on)
		if f.Visible == on then return end
		if on then for _, o in windows do if o ~= me then o.frame.Visible = false end end end
		f.Visible, hint.Visible = on, not on
		UI.sound(on and "open" or "close")
		if on then -- it opens like an umbrella: the top flips out, the board drops down
			top.Size = U(wide * 0.4, wide * TOP)
			tween(top, 0.32, {Size = U(wide, wide * TOP)}, Enum.EasingStyle.Back)
			for _, p in {board, f.Lip} do
				local full = U2(1, -60, 1, p == board and -100 or -92)
				p.Size = U2(1, -60, 0, 90)
				tween(p, 0.26, {Size = full}, Enum.EasingStyle.Quint)
			end
		end
	end
	close.Activated:Connect(function() me.show(false) end)
	table.insert(windows, me)
	return me
end
function UI.anyOpen() for _, w in windows do if w.frame.Visible then return w.frame.Name end end end
function UI.closeAll() for _, w in windows do w.show(false) end end

-- a shop: the thing itself standing in a puddle, what it does in raindrops, the others in a row below
local function shop(name, a, b)
	local me = window(name, 660, 500, a, b)
	local board = me.board
	local pool = box(board, {Position = U(38, 262), Size = U(232, 46), BackgroundColor3 = PUDDLE})
	round(pool)
	local shine = box(pool, {Position = U(26, 9), Size = U(120, 16), BackgroundColor3 = rgb(206, 235, 244)})
	round(shine)
	local view = make("ViewportFrame", {Position = U(22, 58), Size = U(264, 250), BackgroundTransparency = 1, Ambient = rgb(180, 188, 200), LightColor = WHITE, LightDirection = Vector3.new(-1, -2, -1.2), ZIndex = 2}, board)
	local cam = make("Camera", {FieldOfView = 34}, view)
	view.CurrentCamera = cam
	local title = ink(board, {Position = U(312, 60), Size = U(216, 40), FontFace = SIGN, TextSize = 33, TextXAlignment = Enum.TextXAlignment.Left})
	local about = ink(board, {Position = U(312, 100), Size = U(262, 44), TextSize = 17, TextWrapped = true, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top})
	local rows = {}
	for r = 1, 3 do
		local y = 154 + (r - 1) * 32
		local row = {label = ink(board, {Position = U(312, y), Size = U(80, 24), TextSize = 18, TextXAlignment = Enum.TextXAlignment.Left}), value = ink(board, {Position = U(500, y), Size = U(74, 24), TextSize = 17, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Right}), drops = {}}
		for k = 1, 5 do row.drops[k] = drop(board, 15, U(388 + (k - 1) * 22, y + 2), PALE) end
		rows[r] = row
	end
	local under = box(board, {Position = U(312, 264), Size = U(262, 50)})
	round(under, 16)
	local buy = box(board, {Name = "Buy", Text = "", AutoButtonColor = false, Position = U(312, 259), Size = U(262, 50), FontFace = SIGN, TextSize = 24, TextColor3 = WHITE})
	round(buy, 16)
	local list, state, at, thumbs = {}, {}, 1, {}
	local turn, spin = 0, nil
	local function draw(slow)
		local it, st = list[at], state[at] or {}
		title.Text, about.Text = it.name, it.about
		for r, row in rows do
			local d = it.rows[r]
			row.label.Text, row.value.Text = d and d[1] or "", d and d[3] or ""
			for k, q in row.drops do q.frame.Visible = d ~= nil q.paint(d and k <= d[2] and WATER or PALE) end
		end
		me.paint(it.paint[1], it.paint[2], slow)
		buy.Text = st.text or ""
		local col = st.quiet and PALE or it.paint[1]
		buy.BackgroundColor3, buy.TextColor3, under.BackgroundColor3 = col, st.quiet and INK or WHITE, col:Lerp(INK, st.quiet and 0.12 or 0.3)
		for i, t in thumbs do
			t.b.UIStroke.Color, t.b.UIStroke.Thickness = i == at and INK or PALE, i == at and 4 or 2.5
			local s = state[i] or {}
			t.tag.Visible, t.tag.BackgroundColor3 = s.tag ~= nil, s.tag == "✓" and WATER or COIN
			t.word.Text, t.word.TextColor3 = s.tag or "", s.tag == "✓" and WHITE or INK
			t.tag.Size = U(s.tag == "✓" and 22 or 20 + #(s.tag or "") * 8, 20)
			if it.model and list[i].model then list[i].model.Parent = i == at and view or nil end
		end
	end
	function me.build(items, onPick)
		list = items
		for i, it in items do
			local b = puddle(board, "Thumb" .. i, 60, U(300 + (i - (#items + 1) / 2) * 92 - 30, 326))
			local v = picture(b, it.small(), {Size = U(54, 54), Position = U(3, 2)}, it.fov, it.cam)
			v.ZIndex = 2
			local tag = box(b, {AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, 6), Size = U(40, 20), BackgroundColor3 = COIN, ZIndex = 3})
			round(tag)
			thumbs[i] = {b = b, tag = tag, word = ink(tag, {FontFace = SIGN, TextSize = 15, ZIndex = 4})}
			b.Activated:Connect(function() if at ~= i then at = i UI.sound("click") draw(true) end end)
		end
		buy.Activated:Connect(function()
			buy.Position = U(312, 263)
			tween(buy, 0.16, {Position = U(312, 259)})
			onPick(at)
		end)
		draw()
	end
	function me.refresh(st, pick)
		state = st
		if pick and not me.frame.Visible then at = pick end
		draw()
	end
	me.frame:GetPropertyChangedSignal("Visible"):Connect(function() -- only turns while you're looking at it
		if spin then spin:Disconnect() spin = nil end
		if me.frame.Visible then
			spin = RunService.RenderStepped:Connect(function(dt)
				turn += dt
				local it = list[at]
				if it and it.pose then cam.CFrame = it.pose(it.model, turn) end
			end)
		end
	end)
	return me
end
local umbrellas = shop("Shop", RED, WHITE)
function UI.buildShop(list, kit, onPick)
	local items = {}
	for i, u in list do
		items[i] = {name = u.name, about = u.about, rows = u.rows, paint = u.paint, model = kit["Open" .. i]:Clone(), small = function() return brolly(i) end, fov = 40, cam = BROLLY_CAM,
			pose = function(m, t) m:PivotTo(CFrame.new(0, 0.12 * math.sin(t * 1.3), 0) * LEAN * CFrame.Angles(0, t * 0.5, 0)) return CFrame.lookAt(Vector3.new(0, 0.9, 11), Vector3.new(0, -0.1, 0)) end}
	end
	umbrellas.build(items, onPick)
end
function UI.refreshShop(list, have, equipped, money)
	local st = {}
	for i, u in list do
		if equipped == i then st[i] = {text = "In your hand", quiet = true, tag = "✓"}
		elseif have[i] then st[i] = {text = "Use this one"}
		elseif money >= u.price then st[i] = {text = "Buy for " .. u.price, tag = tostring(u.price)}
		else st[i] = {text = u.price - money .. " coins short", quiet = true, tag = tostring(u.price)} end
	end
	umbrellas.refresh(st, equipped)
end
function UI.openShop(on) umbrellas.show(on) end
function UI.shopOpen() return umbrellas.frame.Visible end

local boats = shop("Boats", WATER, WHITE)
function UI.buildBoats(list, models, onPick)
	local items = {}
	local function clean(key)
		local m = models[key]:Clone()
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true if p.Transparency == 1 then p:Destroy() end end end
		return m
	end
	for i, b in list do
		local far = b.length * 1.75 + 17
		items[i] = {name = b.name, about = b.about, rows = b.rows, paint = b.paint, model = clean(b.key), small = function() return clean(b.key) end, fov = 30,
			cam = CFrame.lookAt(Vector3.new(-1, 0.4, -0.9).Unit * far + Vector3.new(0, 4.4, 0), Vector3.new(0, 4.4, 0)),
			pose = function(_, t) local a = 0.8 + t * 0.35 return CFrame.lookAt(Vector3.new(math.cos(a), 0.34, math.sin(a)).Unit * far + Vector3.new(0, 5.9 + 0.2 * math.sin(t * 1.4), 0), Vector3.new(0, 5.9 + 0.2 * math.sin(t * 1.4), 0)) end}
	end
	boats.build(items, onPick)
end
function UI.refreshBoats(list, have, money)
	local st = {}
	for i, b in list do
		if have[b.key] then st[i] = {text = "Launch it"}
		elseif b.price == 0 then st[i] = {text = "Take it, it's free"}
		elseif money >= b.price then st[i] = {text = "Buy for " .. b.price, tag = tostring(b.price)}
		else st[i] = {text = b.price - money .. " coins short", quiet = true, tag = tostring(b.price)} end
	end
	boats.refresh(st)
end
function UI.openBoats(on) boats.show(on) end

---------------------------------------------------------------- map
local map = window("Map", 700, 572, COIN, WHITE)
local chart = box(map.board, {Name = "Chart", Position = U(24, 62), Size = U(388, 388), BackgroundColor3 = rgb(118, 194, 216), ClipsDescendants = true})
round(chart, 18)
for i = 1, 4 do -- soft waves
	local w = box(chart, {AnchorPoint = V2(0.5, 0.5), Position = S2(0.5, 0.5), Size = S2(i * 0.34, i * 0.34), BackgroundTransparency = 1})
	round(w)
	edge(w, WHITE, 2, 0.82)
end
local MID, REACH, blobs = Vector3.new(-50, 0, -80), 1210, {}
local TINT = {Home = rgb(236, 212, 158), Town = rgb(240, 146, 110), Pinewatch = rgb(84, 144, 96), Maple = rgb(222, 112, 64), Bonesand = rgb(246, 226, 176), Cinder = rgb(98, 88, 108), Mire = rgb(158, 110, 200), Frostbell = rgb(232, 244, 250), Court = rgb(176, 188, 158), Wreck = rgb(176, 132, 96), Keys = rgb(112, 206, 170)}
-- islands with a shape of their own: rounds {x, z, size}, 1 = the island's own radius
local SHAPE = {Home = {{-0.42, 0.06, 0.44}, {0.3, -0.04, 0.6}, {0.44, -0.34, 0.38}, {0.36, 0.36, 0.36}}, Town = {{-0.1, 0, 0.86}, {0.3, 0.24, 0.6}, {0.26, -0.34, 0.56}, {-0.36, 0.3, 0.6}},
	Keys = {{0, 0, 0.3}, {0.51, -0.18, 0.2}, {0.8, 0.25, 0.17}, {0.38, 0.51, 0.22}, {-0.32, 0.48, 0.23}, {-0.65, 0.03, 0.21}, {-0.34, -0.48, 0.23}, {0.23, -0.65, 0.18}}}
local function spot(at) return S2(math.clamp(0.5 + (at.X - MID.X) / REACH / 2, 0.02, 0.98), math.clamp(0.5 + (at.Z - MID.Z) / REACH / 2, 0.02, 0.98)) end
local found = ink(map.board, {Position = U(434, 66), Size = U(150, 34), FontFace = SIGN, TextSize = 27, TextXAlignment = Enum.TextXAlignment.Left})
function UI.buildMap(isles, holes)
	for _, h in holes or {} do -- blue holes: dark spots in the sea
		local d = h.r / REACH * 388 * 1.7
		local f = box(chart, {Name = "Hole", AnchorPoint = V2(0.5, 0.5), Position = spot(h.at), Size = U(d, d), BackgroundColor3 = rgb(40, 96, 140)})
		round(f)
		edge(f, rgb(84, 156, 190), 2)
	end
	local sorted = table.clone(isles)
	table.sort(sorted, function(a, b) return (a.key == "Home" and -1 or a.at.Magnitude) < (b.key == "Home" and -1 or b.at.Magnitude) end)
	for n, i in sorted do
		local rounds = SHAPE[i.key] or {{0, 0, 0.8}, {0.42, 0.2, 0.5}, {-0.36, 0.34, 0.52}, {-0.24, -0.42, 0.5}, {0.34, -0.36, 0.48}}
		local spin, px = (i.at.X * 0.7 + i.at.Z) % 6.28, i.r / REACH * 194 * 1.12
		if SHAPE[i.key] then spin = 0 end
		local b = {isle = i, sand = {}, land = {}}
		for layer, list in {b.sand, b.land} do
			for _, e in rounds do
				local x, z = e[1] * math.cos(spin) - e[2] * math.sin(spin), e[1] * math.sin(spin) + e[2] * math.cos(spin)
				local d = e[3] * 2 * px + (layer == 1 and 7 or 0)
				local f = box(chart, {Name = i.key, AnchorPoint = V2(0.5, 0.5), Position = spot(i.at) + U(x * px, z * px), Size = U(d, d), ZIndex = layer + 1})
				round(f)
				table.insert(list, f)
			end
		end
		b.dot = box(map.board, {Position = U(436, 110 + (n - 1) * 30.5), Size = U(16, 16)})
		round(b.dot)
		edge(b.dot, INK, 2)
		b.name = ink(map.board, {Position = U(462, 105 + (n - 1) * 30.5), Size = U(170, 26), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left})
		table.insert(blobs, b)
	end
end
local me = box(chart, {Name = "You", AnchorPoint = V2(0.5, 0.5), Size = U(16, 16), BackgroundColor3 = RED, ZIndex = 9})
round(me)
edge(me, WHITE, 3)
local nose = box(chart, {Name = "Nose", AnchorPoint = V2(0.5, 0.5), Size = U(8, 8), BackgroundColor3 = WHITE, ZIndex = 8})
local ship = box(chart, {Name = "Boat", AnchorPoint = V2(0.5, 0.5), Size = U(46, 20), BackgroundColor3 = INK, ZIndex = 7, Visible = false})
round(ship)
ink(ship, {Text = "boat", TextColor3 = WHITE, TextSize = 14, ZIndex = 7})
function UI.openMap(on) if on == nil then on = not map.frame.Visible end map.show(on) end
function UI.mapOpen() return map.frame.Visible end
function UI.drawMap(at, look, boatAt)
	if not map.frame.Visible then return end
	local seen = 0
	for _, b in blobs do
		local yes = b.isle.seen
		if yes then seen += 1 end
		local col = yes and TINT[b.isle.key] or rgb(158, 214, 230)
		if b.yes ~= yes then
			b.yes = yes
			for _, f in b.sand do f.BackgroundColor3 = yes and rgb(250, 236, 200) or rgb(142, 206, 224) end
			for _, f in b.land do f.BackgroundColor3 = col end
		end
		b.dot.BackgroundColor3 = yes and col or PALE
		b.name.Text, b.name.TextTransparency = yes and b.isle.title or "Not found yet", yes and 0 or 0.6
	end
	found.Text = seen .. " of " .. #blobs .. " found"
	me.Position = spot(at)
	local a = math.atan2(look.X, -look.Z)
	nose.Position, nose.Rotation = spot(at) + U(math.sin(a) * 13, -math.cos(a) * 13), math.deg(a) + 45
	ship.Visible = boatAt ~= nil and (boatAt - at).Magnitude > 90
	if boatAt then ship.Position = spot(boatAt) end
end

---------------------------------------------------------------- island names
local card = make("Frame", {Name = "Arrive", AnchorPoint = V2(0.5, 0), Position = S2(0.5, 0.1), Size = U(700, 110), BackgroundTransparency = 1, Visible = false}, root)
local cardName = text(card, {Size = U2(1, 0, 0, 62), FontFace = SIGN, TextSize = 60}, 4)
local cardNote = text(card, {Position = U(0, 66), Size = U2(1, 0, 0, 26), TextSize = 22})
local cardId = 0
function UI.arrive(name, note)
	cardId += 1
	local id = cardId
	cardName.Text, cardNote.Text, card.Visible = name, note or "", true
	card.Position = S2(0.5, 0.06)
	tween(card, 0.5, {Position = S2(0.5, 0.1)}, Enum.EasingStyle.Back)
	for _, t in {cardName, cardNote} do
		t.TextTransparency, t.UIStroke.Transparency = 1, 1
		tween(t, 0.35, {TextTransparency = 0})
		tween(t.UIStroke, 0.35, {Transparency = 0.1})
	end
	task.delay(3.4, function()
		if cardId ~= id then return end
		for _, t in {cardName, cardNote} do tween(t, 0.5, {TextTransparency = 1}) tween(t.UIStroke, 0.5, {Transparency = 1}) end
	end)
end

---------------------------------------------------------------- "press E" labels, in the same style
local shownPrompts = {}
local PAD = {ButtonX = "X", ButtonY = "Y", ButtonB = "B", ButtonA = "A"}
local function showPrompt(prompt, kind)
	if shownPrompts[prompt] then return end
	local g = make("BillboardGui", {Name = "Prompt", AlwaysOnTop = true, LightInfluence = 0, Size = U(260, 60), Active = true, ResetOnSpawn = false, Adornee = prompt.Parent, SizeOffset = V2(prompt.UIOffset.X / 260, prompt.UIOffset.Y / 60)}, player.PlayerGui)
	local wide = 58 + #prompt.ActionText * 11.5
	local b = box(g, {Name = "Tap", Text = "", AutoButtonColor = false, AnchorPoint = V2(0.5, 0.5), Position = S2(0.5, 0.5), Size = U(wide, 40), ClipsDescendants = true})
	round(b)
	edge(b, INK, 3)
	local fill = box(b, {Size = S2(0, 1), BackgroundColor3 = PUDDLE})
	round(fill)
	local touch = kind == Enum.ProximityPromptInputType.Touch
	local key = box(b, {Position = U(6, 6), Size = U(28, 28), BackgroundColor3 = touch and WATER or INK, ZIndex = 2})
	round(key, touch and 14 or 9)
	ink(key, {Text = touch and "" or kind == Enum.ProximityPromptInputType.Gamepad and (PAD[prompt.GamepadKeyCode.Name] or "?") or UIS:GetStringForKeyCode(prompt.KeyboardKeyCode), FontFace = SIGN, TextSize = 19, TextColor3 = WHITE, ZIndex = 3})
	ink(b, {Text = prompt.ActionText, Position = U(40, 0), Size = U2(1, -50, 1, 0), FontFace = SIGN, TextSize = 21, ZIndex = 2})
	local grow = make("UIScale", {Scale = 0.6}, b)
	tween(grow, 0.2, {Scale = 1}, Enum.EasingStyle.Back)
	local conns = {}
	if prompt.HoldDuration > 0 then
		table.insert(conns, prompt.PromptButtonHoldBegan:Connect(function() tween(fill, prompt.HoldDuration, {Size = S2(1, 1)}, Enum.EasingStyle.Linear) end))
		table.insert(conns, prompt.PromptButtonHoldEnded:Connect(function() tween(fill, 0.12, {Size = S2(0, 1)}) end))
	end
	local down = false
	b.InputBegan:Connect(function(i)
		if (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) and i.UserInputState ~= Enum.UserInputState.Change then prompt:InputHoldBegin() down = true end
	end)
	b.InputEnded:Connect(function(i)
		if down and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1) then down = false prompt:InputHoldEnd() end
	end)
	shownPrompts[prompt] = g
	prompt.PromptHidden:Once(function()
		for _, c in conns do c:Disconnect() end
		shownPrompts[prompt] = nil
		tween(grow, 0.1, {Scale = 0.5})
		task.delay(0.1, function() g:Destroy() end)
	end)
end
if player then
	local function restyle(d) if d:IsA("ProximityPrompt") then d.Style = Enum.ProximityPromptStyle.Custom end end
	workspace.DescendantAdded:Connect(restyle)
	task.spawn(function() for _, d in workspace:GetDescendants() do restyle(d) end end)
	game:GetService("ProximityPromptService").PromptShown:Connect(function(p, kind) if p.Style == Enum.ProximityPromptStyle.Custom then showPrompt(p, kind) end end)
end

---------------------------------------------------------------- tutorial and loading
function UI.focus(on) -- show only what matters right now
	for _, c in catches do c.frame.Visible = not on end
	corner.Visible, UI.MapButton.Visible = not on, not on
	mine.Position = U(mine.Position.X.Offset, mine.Position.Y.Offset)
end
local curtain
function UI.loading(on)
	if on and not curtain then
		curtain = box(gui, {Name = "Curtain", Size = S2(1, 1), BackgroundColor3 = rgb(44, 112, 142), ZIndex = 50})
		local mid = make("Frame", {Size = S2(1, 1), BackgroundTransparency = 1, ZIndex = 51}, curtain)
		for k = 1, 14 do -- rain
			local d = drop(mid, 9 + k % 3 * 3, U2(0.5, (k - 7.5) * 34, 0.5, -300), rgb(120, 190, 214))
			d.frame.ZIndex = 51
			Tween:Create(d.frame, TweenInfo.new(1.1 + k % 4 * 0.16, Enum.EasingStyle.Linear, Enum.EasingDirection.In, -1, false, (k * 0.37) % 1.1), {Position = U2(0.5, (k - 7.5) * 34, 0.5, math.abs(k - 7.5) < 5 and -92 or 60)}):Play()
		end
		box(mid, {AnchorPoint = V2(0.5, 0), Position = S2(0.5, 0.5) + U(0, -30), Size = U(8, 92), BackgroundColor3 = WOOD, ZIndex = 51})
		local hook = make("Frame", {Position = S2(0.5, 0.5) + U(-28, 60), Size = U(32, 24), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 51}, mid)
		local loop = make("Frame", {Position = U(8, -10), Size = U(16, 18), BackgroundTransparency = 1, ZIndex = 51}, hook)
		round(loop)
		edge(loop, WOOD, 8)
		-- a flat umbrella out of circles that all touch at the tip, so it's there at once: nothing to download
		local half, high, y = 166, 96, -118
		local dome = make("Frame", {Position = S2(0.5, 0.5) + U(-half, y), Size = U(half * 2, high), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 52}, mid)
		for i, c in {1, 0.84, 0.58} do
			local d = ((half * c) ^ 2 + high * high) / high
			round(box(dome, {AnchorPoint = V2(0.5, 0), Position = S2(0.5, 0), Size = U(d, d), BackgroundColor3 = i % 2 == 0 and MIST or RED, ZIndex = 52 + i}))
		end
		local cuts = {-1, -0.84, -0.58, 0.58, 0.84, 1}
		for i = 1, 5 do -- the wavy edge
			local w = (cuts[i + 1] - cuts[i]) * half
			local sag = math.min(13, w * 0.3)
			local d = (w * w / 4 + sag * sag) / sag
			local clip = make("Frame", {Position = S2(0.5, 0.5) + U(cuts[i] * half, y + high), Size = U(w, sag), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 52}, mid)
			round(box(clip, {AnchorPoint = V2(0.5, 1), Position = S2(0.5, 1), Size = U(d, d), BackgroundColor3 = i % 2 == 0 and MIST or RED, ZIndex = 53}))
		end
		round(box(mid, {AnchorPoint = V2(0.5, 1), Position = S2(0.5, 0.5) + U(0, y + 3), Size = U(9, 17), BackgroundColor3 = WOOD, ZIndex = 51}))
		ink(mid, {Name = "Word", Position = U2(0, 0, 0.5, 100), Size = U2(1, 0, 0, 44), Text = "Filling the sea...", TextColor3 = WHITE, FontFace = SIGN, TextSize = 36, ZIndex = 52})
	elseif not on and curtain then
		local c = curtain
		curtain = nil
		c.Frame:Destroy()
		tween(c, 0.7, {BackgroundTransparency = 1})
		task.delay(0.8, function() c:Destroy() end)
	end
end
UI.window = window -- for windows that live in other scripts
UI.root, UI.gui, UI.make, UI.text, UI.ink, UI.box, UI.round, UI.edge, UI.canopy, UI.tween, UI.drop = root, gui, make, text, ink, box, round, edge, canopy, tween, drop

---------------------------------------------------------------- setters
local bigId = 0
function UI.shout(msg, color)
	bigId += 1
	local id = bigId
	big.Text, big.TextColor3 = msg, color or WHITE
	big.TextSize = 30
	tween(big, 0.25, {TextSize = 40}, Enum.EasingStyle.Back)
	task.delay(2.6, function() if bigId == id then big.Text = "" end end)
end
function UI.hint(msg) hint.Text = msg end
function UI.storm(left, total, dry)
	local wet = left > 0
	clock.Text = wet and ("%d:%02d"):format(left // 60, left % 60) or ("Rain in %d"):format(math.ceil(dry))
	local late = wet and left < 20
	clock.TextColor3 = late and rgb(255, 176, 168) or WHITE
	rainDrop.paint(wet and (late and RED or WATER) or COIN)
	tubeFill.BackgroundColor3 = late and RED or rgb(120, 200, 232)
	tubeFill.Size = U2(math.max(left / total, 0), 0, 1, 0)
end
local shownCoins, wantCoins, tickAt = 0, 0, 0
function UI.coins(n, now) -- now: show it at once instead of counting up
	wantCoins = n
	if now then shownCoins, coins.Text = n, tostring(n) end
end
function UI.count(now) -- coins tick up one by one
	if shownCoins == wantCoins then if coins.Text == "" then coins.Text = "0" end return end
	if now < tickAt then return end
	local gap = math.abs(wantCoins - shownCoins)
	tickAt = now + math.clamp(0.5 / gap, 0.02, 0.07)
	local step = math.max(1, math.floor(gap / 14))
	if wantCoins > shownCoins then UI.sound("coin") end
	shownCoins += wantCoins > shownCoins and step or -step
	coins.Text = tostring(shownCoins)
	coins.TextSize = 42
	tween(coins, 0.18, {TextSize = 36})
end
function UI.breath(show, a, now, note)
	breath.frame.Visible = show
	breath.label.Text = note or "Breath"
	breath.set(a)
	local low = show and math.clamp((0.3 - a) / 0.3, 0, 1) or 0
	breath.fill.BackgroundColor3 = low > 0 and RED or rgb(130, 214, 240)
	for _, f in danger do f.BackgroundTransparency = 1 - low * (0.5 + 0.2 * math.sin(now * 7)) end
	return low
end
function UI.fight(show, name, e, g, color)
	energy.frame.Visible, grip.frame.Visible = show, show
	if not show then return end
	energy.label.Text, energy.fill.BackgroundColor3 = name, color
	energy.set(e)
	grip.set(g)
	grip.fill.BackgroundColor3 = g < 0.35 and RED or MIST
end
function UI.flash()
	flash.BackgroundTransparency = 0.1
	tween(flash, 0.6, {BackgroundTransparency = 1})
end
return UI
