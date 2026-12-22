-- The graphics menu: how much your computer or phone should draw. Open it with the little round button next to the map, or G.
-- Auto starts with what this kind of device can usually do and goes one step down whenever it doesn't run smoothly. It keeps the islands and the jungle
-- apart, because the jungle is a lot more work.
-- PuddleJungle, PuddleCore and the waterfalls take their numbers from here. What you chose is saved, once for each kind of device.
local G = {Q = {puddles = 200}, onChange = nil} -- onChange: PuddleCore sets the light again
local UIS, Pads, Lighting, RS = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("Lighting"), game:GetService("ReplicatedStorage")
local function get(name) return require(script.Parent:WaitForChild(name)) end
local UI, Jungle, Save = get("PuddleUI"), get("PuddleJungle"), get("PuddleSave")
local U, U2, V2, LEFT, WHITE = UDim2.fromOffset, UDim2.new, Vector2.new, Enum.TextXAlignment.Left, Color3.new(1, 1, 1)

---------------------------------------------------------------- what there is to choose
local FAR = {{45, 260, 90, 280}, {80, 330, 140, 450}, {120, 430, 200, 750}, {170, 540, 200, 1050}} -- studs: trees with every leaf, simpler trees (after that only pictures of trees), puddles you can look into, how far off its coast the jungle's forest shows up
local PLANTS = {{60, 34, 0.5}, {100, 56, 0.75}, {170, 85, 1}, {215, 115, 1}} -- studs: bushes, ferns and flowers. And the share of them that grows
local LEVELS = {
	{name = "Low", note = "For old phones and slow computers", far = 1, plants = 1, shade = false, glow = false, sway = false, dust = false},
	{name = "Medium", note = "Runs well on most phones", far = 2, plants = 2, shade = true, glow = true, sway = true, dust = false},
	{name = "High", note = "For most computers", far = 3, plants = 3, shade = true, glow = true, sway = true, dust = true},
	{name = "Ultra", note = "Everything, as far as you can see. For fast computers", far = 4, plants = 4, shade = true, glow = true, sway = true, dust = true},
}
local SMOOTH = 44 -- frames per second. Below this you notice it
local KIND = UIS.PreferredInput == Enum.PreferredInput.Touch and "phone" or UIS.PreferredInput == Enum.PreferredInput.Gamepad and "pad" or "pc"
local START = KIND == "phone" and 2 or KIND == "pad" and 3 or 4
local auto, where, pick = {home = START, wild = START}, "home", 0 -- pick: 0 = auto, 1 to 4 = one of the levels, 5 = your own mix
local own = {far = 3, plants = 3, shade = true, glow = true, sway = true, dust = true}
local on = LEVELS[START] -- what counts right now
local speed, touched = false, false -- speed: frames per second stay on the screen. touched: you've changed something since you joined
local falls = {} -- spray, mist and foam of the waterfalls -> how much of it there usually is

---------------------------------------------------------------- making it happen
local draw
local function apply()
	on = pick == 0 and LEVELS[auto[where]] or LEVELS[pick] or own
	local f, p, Q = FAR[on.far], PLANTS[on.plants], Jungle.Q
	Q.from = f[4]
	Q.full, Q.low, Q.shrub, Q.cover, Q.thick, Q.shade, Q.sway, Q.dust = f[1], f[2], p[1], p[2], p[3], on.shade and (on.plants == 4 and 2 or 1) or 0, on.sway, on.dust
	G.Q.puddles = f[3]
	for e, rate in falls do e.Rate = on.dust and rate or rate * 0.3 end
	Jungle.again()
	if G.onChange then G.onChange() end
	draw()
end
function G.light() -- PuddleCore has just set the light: what you switched off stays off
	Lighting.GlobalShadows = on.shade
	if on.glow then return end
	for _, e in Lighting:GetChildren() do
		if e:IsA("BloomEffect") or e:IsA("SunRaysEffect") or e:IsA("DepthOfFieldEffect") then e.Enabled = false end
	end
end
function G.watch(folder) -- there are waterfalls in here
	for _, e in folder:GetDescendants() do
		local rate = e:IsA("ParticleEmitter") and (e.Name == "Spray" or e.Name == "Mist" or e.Name == "Foam") and e:GetAttribute("Rate")
		if rate then falls[e] = rate e.Rate = on.dust and rate or rate * 0.3 end
	end
end
local saveId = 0
local function keep() -- a moment after the last click
	touched = true
	saveId += 1
	local id = saveId
	task.delay(1.5, function()
		if id ~= saveId then return end
		local s = table.clone(own)
		s.level, s.speed = pick, speed
		Save.tell("look", KIND, s)
	end)
end
function G.load(all) -- what you chose last time on this kind of device
	local s = all and all[KIND]
	if touched or not s then return end
	pick, speed = s.level, s.speed
	for k in own do own[k] = s[k] end
	apply()
end
local function choose(n)
	pick = n
	if n == 0 then auto.home, auto.wild = START, START end -- it tries again from the top
	UI.sound("click")
	apply()
	keep()
end
local function change(k, v) -- one thing differently: that makes it your own mix
	if pick ~= 5 then for i in own do own[i] = on[i] end end
	pick, own[k] = 5, v
	UI.sound("click")
	apply()
	keep()
end

---------------------------------------------------------------- the window: a board under an umbrella, like the shops and the map
local W, H, TOP = 600, 540, 0.262
local wide = W + 36
local f = UI.make("Frame", {Name = "Graphics", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, workspace.CurrentCamera.ViewportSize.Y < 500 and 0.5 or 0.46), Size = U(W, H), BackgroundTransparency = 1, Visible = false, Active = true}, UI.root)
f:SetAttribute("Window", true) -- so PuddleUI keeps it in the middle
local hook = UI.make("Frame", {AnchorPoint = V2(0.5, 0), Position = U2(0.5, 9, 1, -8), Size = U(46, 24), BackgroundTransparency = 1, ClipsDescendants = true}, f) -- the end of the handle
local loop = UI.make("Frame", {Position = U(8, -16), Size = U(28, 28), BackgroundTransparency = 1}, hook)
UI.round(loop)
UI.edge(loop, Color3.fromRGB(150, 100, 66), 8)
local lip = UI.box(f, {Name = "Lip", Position = U(30, 92), Size = U2(1, -60, 1, -92), BackgroundColor3 = Color3.fromRGB(166, 190, 202), ZIndex = 2})
UI.round(lip, 26)
local board = UI.box(f, {Name = "Board", Position = U(30, 92), Size = U2(1, -60, 1, -100), ClipsDescendants = true, ZIndex = 3, Active = true})
UI.round(board, 26)
local top, paint = UI.canopy(f, wide, U2(0.5, 0, 0, 146 - wide * TOP), 5)
paint(UI.GREEN, WHITE)
local close = UI.puddle(f, "Close", 40, U2(1, -84, 0, 138), {BackgroundColor3 = UI.INK, ZIndex = 6})
close.UIStroke.Color = UI.MIST
UI.ink(close, {Text = "x", TextColor3 = WHITE, FontFace = UI.SIGN, TextSize = 26, Position = U(0, -2), ZIndex = 7})

local function word(x, y, w, h, props) -- on the board
	props.Position, props.Size, props.TextXAlignment = U(x, y), U(w, h), props.TextXAlignment or LEFT
	return UI.ink(board, props)
end
word(26, 58, 200, 36, {Text = "Graphics", FontFace = UI.SIGN, TextSize = 31})
local rate = word(230, 64, 240, 26, {Name = "Rate", TextSize = 17, TextTransparency = 0.25, TextXAlignment = Enum.TextXAlignment.Right})
local picks = {}
for n = 0, 4 do
	local name = n == 0 and "Auto" or LEVELS[n].name
	local b = UI.box(board, {Name = name, Text = name, AutoButtonColor = false, Position = U(20 + n * 101, 104), Size = U(95, 42), FontFace = UI.SIGN, TextSize = 21})
	UI.round(b, 14)
	UI.edge(b, UI.INK, 2.5)
	b.Activated:Connect(function() choose(n) end)
	picks[n] = b
end
local note = word(26, 152, 490, 24, {Name = "Note", TextSize = 17, TextTransparency = 0.25})
local rows = {} -- one to four raindrops of something
for i, r in {{"far", "Trees in the distance"}, {"plants", "Plants on the ground"}} do
	local y = 188 + (i - 1) * 38
	word(26, y, 280, 34, {Text = r[2], TextSize = 19})
	rows[i] = {key = r[1]}
	for k = 1, 4 do
		local b = UI.box(board, {Name = r[1] .. k, Text = "", BackgroundTransparency = 1, Position = U(334 + (k - 1) * 46, y), Size = U(46, 36)})
		rows[i][k] = UI.drop(b, 22, U(12, 4), UI.PALE)
		b.Activated:Connect(function() change(r[1], k) end)
	end
end
local switches = {}
for i, s in {{"shade", "Shadows"}, {"glow", "Glow and sun rays"}, {"sway", "Wind in the leaves"}, {"dust", "Mist and dust"}, {"speed", "Show the speed"}} do
	local b = UI.box(board, {Name = s[1], Text = "", BackgroundTransparency = 1, Position = U(i % 2 == 1 and 20 or 278, 272 + (i - 1) // 2 * 40), Size = U(242, 36)})
	UI.ink(b, {Text = s[2], TextSize = 19, Position = U(6, 0), Size = U2(1, -60, 1, 0), TextXAlignment = LEFT})
	local track = UI.box(b, {AnchorPoint = V2(1, 0.5), Position = U2(1, -4, 0.5, 0), Size = U(46, 24)})
	UI.round(track)
	UI.edge(track, UI.INK, 2)
	local knob = UI.box(track, {AnchorPoint = V2(0.5, 0.5), Position = U2(0, 12, 0.5, 0), Size = U(14, 14), BackgroundColor3 = WHITE})
	UI.round(knob)
	UI.edge(knob, UI.INK, 2)
	switches[s[1]] = {track = track, knob = knob}
	b.Activated:Connect(function()
		if s[1] ~= "speed" then change(s[1], not on[s[1]]) return end
		speed = not speed
		UI.sound("click")
		draw()
		keep()
	end)
end
local tip = word(26, 394, 490, 40, {Name = "Tip", TextSize = 15, TextWrapped = true, TextTransparency = 0.35, TextYAlignment = Enum.TextYAlignment.Top})
local counter = UI.text(UI.gui, {Name = "Speed", Position = U(18, 62), Size = U(200, 24), TextSize = 18, TextXAlignment = LEFT, Visible = false}) -- not in UI.root: Roblox's own buttons above it don't get smaller either
function draw()
	for n, b in picks do
		b.BackgroundColor3, b.TextColor3 = n == pick and UI.GREEN or UI.MIST, n == pick and WHITE or UI.INK
	end
	note.Text = pick == 0 and "Picks what runs smoothly here. Right now: " .. LEVELS[auto[where]].name or pick == 5 and "Your own mix" or LEVELS[pick].note
	for _, r in rows do for k = 1, 4 do r[k].paint(k <= on[r.key] and UI.WATER or UI.PALE) end end
	for k, s in switches do
		local yes = on[k]
		if k == "speed" then yes = speed end
		s.track.BackgroundColor3 = yes and UI.GREEN or UI.PALE
		UI.tween(s.knob, 0.12, {Position = U2(yes and 1 or 0, yes and -12 or 12, 0.5, 0)})
	end
	counter.Visible = speed
end
local function advice() -- Roblox has a slider of its own, and this menu can't go past it
	local ok, q = pcall(function() return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value end)
	if not ok or q <= 0 then return "Roblox has a slider of its own: open its menu, Settings, Graphics Mode. For the best picture put it on Manual and all the way up." end
	return q < 8 and ("Roblox itself is only on %d of 10. Open its menu, Settings, Graphics Quality, and turn it up for a better picture."):format(q) or ("Roblox's own slider is on %d of 10. Good!"):format(q)
end

local anyOpen, closeAll = UI.anyOpen, UI.closeAll -- the shops and the map don't know this window
local function show(yes)
	if f.Visible == yes then return end
	if yes then closeAll() tip.Text = advice() end
	f.Visible = yes
	UI.root.Hint.Visible = not yes and anyOpen() == nil
	UI.sound(yes and "open" or "close")
	if yes then
		top.Size = U(wide * 0.4, wide * TOP)
		UI.tween(top, 0.32, {Size = U(wide, wide * TOP)}, Enum.EasingStyle.Back)
		for p, less in {[board] = 100, [lip] = 92} do
			p.Size = U2(1, -60, 0, 90)
			UI.tween(p, 0.26, {Size = U2(1, -60, 1, -less)}, Enum.EasingStyle.Quint)
		end
	end
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then Pads.SelectedObject = yes and picks[math.min(pick, 4)] or nil end
end
function UI.anyOpen() return f.Visible and "Graphics" or anyOpen() end
function UI.closeAll() show(false) closeAll() end
for _, w in UI.root:GetChildren() do
	if w:GetAttribute("Window") and w ~= f then w:GetPropertyChangedSignal("Visible"):Connect(function() if w.Visible then show(false) end end) end
end
close.Activated:Connect(function() show(false) end)

---------------------------------------------------------------- the button next to the map, and G
local button = UI.puddle(UI.MapButton.Parent, "GraphicsButton", 46, UI.MapButton.Position + U(54, 0))
for i, x in {23, 13, 19} do -- three little sliders
	UI.round(UI.box(button, {Position = U(11, 6 + i * 8), Size = U(24, 3), BackgroundColor3 = UI.INK}))
	local k = UI.box(button, {Position = U(x, 3 + i * 8), Size = U(9, 9), BackgroundColor3 = ({UI.COIN, UI.GREEN, UI.WATER})[i]})
	UI.round(k)
	UI.edge(k, UI.INK, 2)
end
UI.badge(button, "G").Visible = KIND == "pc"
button.Visible = UI.MapButton.Visible
UI.MapButton:GetPropertyChangedSignal("Visible"):Connect(function() button.Visible = UI.MapButton.Visible end) -- the tutorial hides them
local function toggle() if f.Visible or button.Visible then show(not f.Visible) end end
button.Activated:Connect(toggle)
local action = Instance.new("InputAction")
action.Name = "Graphics"
for name, code in {Key = Enum.KeyCode.G, Pad = Enum.KeyCode.DPadRight} do
	local b = Instance.new("InputBinding")
	b.Name, b.KeyCode, b.Parent = name, code, action
end
action.Parent = RS:WaitForChild("PuddleInput")
action.Pressed:Connect(toggle)

---------------------------------------------------------------- does it run smoothly?
local frames, since, slow, quiet, away = 0, os.clock(), 0, os.clock() + 20, false
function G.settle(spot) -- you've just arrived somewhere, things are still loading. spot: "home" or "wild"
	quiet, slow = os.clock() + 8, 0
	if spot and spot ~= where then
		where = spot
		if pick == 0 then apply() end
	end
end
UIS.WindowFocusReleased:Connect(function() away = true end)
UIS.WindowFocused:Connect(function() away = false G.settle() end)
game:GetService("RunService").RenderStepped:Connect(function()
	frames += 1
	local now = os.clock()
	if now - since < 1 then return end
	local fps = frames / (now - since)
	frames, since, G.fps = 0, now, fps
	if f.Visible then rate.Text = ("%d frames a second"):format(fps + 0.5) end
	if speed then counter.Text = ("%d FPS"):format(fps + 0.5) end
	if pick ~= 0 or auto[where] == 1 or away or now < quiet then slow = 0 return end
	slow = math.max(0, slow + (fps < SMOOTH and 1 or -1))
	if slow >= 5 then -- five slow seconds more than good ones
		auto[where] -= 1
		G.settle()
		apply()
	end
end)
function G.now() return on, pick, auto[where] end
apply()
return G
