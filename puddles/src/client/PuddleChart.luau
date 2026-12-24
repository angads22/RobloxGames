-- The map (M) in 3D: the small world from ReplicatedStorage.MapKit (built by ServerStorage.WorldChart) where PuddleUI has its flat one. Drag to turn it, scroll to
-- come closer, click an island and let it show you the way. Islands you haven't found yet are under clouds. Without the kit the flat map stays.
local M = {}
local RS, UIS = game:GetService("ReplicatedStorage"), game:GetService("UserInputService")
local UI, Names = require(script.Parent:WaitForChild("PuddleUI")), require(script.Parent:WaitForChild("PuddleNames"))
local kit = RS:WaitForChild("MapKit", 5)
if not kit then return M end
local U, U2, V2, V, C, A, rgb = UDim2.fromOffset, UDim2.new, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, clamp, sin, cos, min, max = math.rad, math.clamp, math.sin, math.cos, math.min, math.max
local FLAT, LEFT, WHITE = V(1, 0, 1), Enum.TextXAlignment.Left, Color3.new(1, 1, 1)
local MID, SMALL = V(-50, 0, -80), 0.756 -- PuddleCore hands everything over this much smaller and around this point (onMap)
local SEA, ISLE, ROOM = 1 / 16, 1 / 10, 2.6 -- as in WorldChart: the sea is 16 times smaller, the islands only 10 times. Up to 2.6 times their size the sea makes room for them
local WIDE, HIGH = 600, 394 -- the picture fills the whole window
local FOV, ALL = 30, {x = 0, z = 14, far = 364, pitch = rad(57)} -- the view of the whole map

local window = UI.root:WaitForChild("Map")
local board = window.Board
local chart = board.Chart
for _, p in {board, chart} do for _, c in p:GetChildren() do if c:IsA("GuiObject") and c ~= chart then c.Visible = false end end end -- the flat map's waves, you, the boat, and the line beside it
chart.Position, chart.Size = U(20, 58), U(WIDE, HIGH)
chart.BackgroundColor3 = rgb(222, 236, 240)
local list, holes, picked, known = {}, {}, nil, false -- known: you've turned it before
-- The 3D picture is two pictures: when one thing in it moves, Roblox makes all of it anew, and that takes 50 ms for so many islands. So whatever moves is in
-- a second one on top. Made in the background, or when you open the map before that
local view, over, cam, cam2, parts, ready
local now, want = table.clone(ALL), table.clone(ALL)
now.yaw, want.yaw = 0, 0

---------------------------------------------------------------- the words around it
local found = UI.ink(chart, {Name = "Found", BackgroundColor3 = WHITE, BackgroundTransparency = 0, Position = U(12, 12), Size = U(134, 32), FontFace = UI.SIGN, TextSize = 21, ZIndex = 5})
UI.round(found, 12)
UI.edge(found, UI.INK, 2)
local layer = UI.make("Frame", {Name = "Names", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 3, ClipsDescendants = true}, chart)
local touch = UI.box(chart, {Name = "Touch", Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 4, AutoButtonColor = false, Selectable = false})
local tip = UI.text(chart, {Name = "Tip", Text = UIS.TouchEnabled and not UIS.MouseEnabled and "Drag to turn, pinch to zoom" or "Drag to turn, scroll to zoom", Position = U2(0, 0, 1, -30), Size = U2(1, 0, 0, 22), TextSize = 15, ZIndex = 5}, 2)
local sign = UI.make("TextLabel", {Name = "You", Text = "You", FontFace = UI.BODY, TextSize = 15, TextColor3 = WHITE, BackgroundColor3 = UI.RED, BorderSizePixel = 0, AnchorPoint = V2(0.5, 1), Size = U(40, 20), ZIndex = 4, Visible = false}, layer)
UI.round(sign, 8)
UI.edge(sign, WHITE, 2)
local info = UI.box(chart, {Name = "Info", BackgroundColor3 = WHITE, AnchorPoint = V2(0.5, 1), Position = U2(0.5, 0, 1, -12), Size = U(400, 58), ZIndex = 6, Visible = false})
UI.round(info, 14)
UI.edge(info, UI.INK, 2)
local infoName = UI.ink(info, {Name = "Title", Position = U(16, 6), Size = U(220, 26), FontFace = UI.SIGN, TextSize = 23, TextXAlignment = LEFT, ZIndex = 6})
local infoNote = UI.ink(info, {Name = "Note", Position = U(16, 32), Size = U(220, 18), TextSize = 14, TextTransparency = 0.25, TextXAlignment = LEFT, ZIndex = 6})
local go = UI.box(info, {Name = "Go", Text = "Show me the way", FontFace = UI.BODY, TextSize = 16, TextColor3 = WHITE, BackgroundColor3 = UI.GREEN, AnchorPoint = V2(1, 0.5), Position = U2(1, -10, 0.5, 0), Size = U(142, 38), ZIndex = 7})
UI.round(go, 12)
UI.edge(go, UI.INK, 2)

local function pick(b)
	if picked ~= b then UI.sound("click") end
	picked, known = b, known or b ~= nil
	if b then want.x, want.z, want.far, want.pitch = b.at.X, b.at.Z + (b.wild and 6 or 3), b.wild and 236 or 112, rad(47)
	else want.x, want.z, want.far, want.pitch = ALL.x, ALL.z, ALL.far, ALL.pitch end
end
M.pick = function(title) for _, b in list do if b.isle.title == title then pick(b) end end end
go.Activated:Connect(function()
	if not picked then return end
	UI.sound("click")
	if Names.goal == picked.isle.title then Names.goal = nil return end
	Names.goal = picked.isle.title
	UI.openMap(false)
	UI.shout("Follow the golden name!", UI.COIN)
end)

---------------------------------------------------------------- where things are
local function where(p) return (p - MID) * (SEA / SMALL) end
local function spot(p) -- the same for you and your boat: next to an island the sea is bigger than usual
	local at, best, k = where(p), nil, ROOM
	for _, b in list do
		if not b.wild then
			local q = ((at - b.at) * FLAT).Magnitude / (b.r * SEA)
			if q < k then best, k = b, q end
		end
	end
	local high = at.Y
	if best then
		local way = (at - best.at) * FLAT
		if way.Magnitude > 0.01 then at = best.at + way.Unit * best.r * (k < 1 and k * ISLE or ISLE + (k - 1) * (ROOM * SEA - ISLE) / (ROOM - 1)) end
		high *= ISLE / SEA
	end
	return at * FLAT + V(0, high, 0)
end
local TAN = math.tan(rad(FOV / 2))
local function onScreen(p) -- 0 to 1 across the picture, and is it in front of you
	local q = cam.CFrame:PointToObjectSpace(p)
	return 0.5 - q.X / q.Z / TAN / 2 * HIGH / WIDE, 0.5 + q.Y / q.Z / TAN / 2, q.Z < 0
end
local function under(pos) -- which spot of the sea is under the mouse
	local a, s = chart.AbsolutePosition, chart.AbsoluteSize
	local x, y = (pos.X - a.X) / s.X, (pos.Y - a.Y) / s.Y
	local way = cam.CFrame:VectorToWorldSpace(V((x - 0.5) * 2 * TAN * WIDE / HIGH, (0.5 - y) * 2 * TAN, -1))
	if way.Y > -0.01 then return nil, x, y end
	local o = cam.CFrame.Position
	return o + way * ((2 - o.Y) / way.Y), x, y
end

---------------------------------------------------------------- the small world
local function put(name, at, size, copy, into)
	local c = kit[name]
	if copy then c = c:Clone() end
	if size then c:ScaleTo(size) end
	c:PivotTo(typeof(at) == "CFrame" and at or C(at))
	c.Parent = into or view
	return c
end
local function picture(name, z)
	local v = UI.make("ViewportFrame", {Name = name, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Ambient = rgb(168, 178, 196), LightColor = rgb(255, 246, 226), LightDirection = V(-0.7, -1, -0.55), ZIndex = z}, chart)
	UI.round(v, 18)
	v.CurrentCamera = UI.make("Camera", {FieldOfView = FOV}, v)
	return v, v.CurrentCamera
end
local function build(slow) -- slow: with pauses, while you're playing
	if parts then return end
	parts = {clouds = {}, dots = {}}
	view, cam = picture("World", 1)
	over, cam2 = picture("Moving", 2)
	put("Sea", V(0, 0, 0))
	for _, h in holes do put("Hole", h.at, h.r * SEA * 1.7 / 5, true) end
	put("Rose", V(75, 0, 34))
	for _, b in list do
		put(b.kit, b.at)
		b.clouds = {}
		local n = b.wild and 5 or 4
		for k = 1, n do -- small enough to see what's under them, the peak of the jungle looks out above
			local a, far, size = k * 2 * math.pi / n + b.at.X, (b.wild and 0.6 or 0.58) * b.wide, b.wild and 1.1 + k % 3 * 0.2 or (0.56 + k % 3 * 0.12) * b.wide / 16
			local c = {at = V(cos(a) * far, (b.wild and 9 or 5) + k % 3 * (b.wild and 3 or 1.3), sin(a) * far * 0.9), turn = k * 0.4, clear = -1}
			c.m = put("Cloud", C(b.at + c.at) * A(0, c.turn, 0), size, true)
			table.insert(b.clouds, c)
		end
		if slow then task.wait() end
	end
	parts.you, parts.arrow, parts.boat = put("You", V(0, 5, 0), nil, false, over), put("Arrow", V(0, 1, 0), nil, false, over), put("Boat", V(0, 0, 0), nil, false, over)
	for k = 1, 26 do -- the way to where you want to go
		parts.dots[k] = UI.make("Part", {Name = "Dot", Size = V(1.5, 0.5, 1.5), Color = UI.COIN, Material = Enum.Material.Neon, Anchored = true, CFrame = C(0, -40, 0)}, over)
	end
	ready = true
end

---------------------------------------------------------------- turning it around
local hold -- what you're dragging
touch.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then hold = {at = i.Position, from = i.Position, input = i, moved = 0} end
end)
UIS.InputChanged:Connect(function(i)
	if not hold or not (i.UserInputType == Enum.UserInputType.MouseMovement or i == hold.input) then return end
	local d = i.Position - hold.at
	hold.at, hold.moved = i.Position, max(hold.moved, (i.Position - hold.from).Magnitude)
	if hold.moved < 6 then return end
	want.yaw -= d.X * 0.008
	want.pitch = clamp(want.pitch + d.Y * 0.006, rad(16), rad(88))
	known = true
end)
local function click(pos)
	if not ready then return end
	local p, x, y = under(pos)
	local best, near = nil, 3
	for _, b in list do
		if b.label.Visible and math.abs(x - b.label.Position.X.Scale) * WIDE < b.label.Size.X.Offset / 2 and y < b.label.Position.Y.Scale and y > b.label.Position.Y.Scale - 24 / HIGH then best = b break end
		local d = p and ((p - b.at) * FLAT).Magnitude - b.wide or 99
		if d < near then best, near = b, d end
	end
	if best or picked then pick(best) end
end
UIS.InputEnded:Connect(function(i)
	if not hold or not (i == hold.input or i.UserInputType == Enum.UserInputType.MouseButton1) then return end
	local h = hold
	hold = nil
	if h.moved < 6 and window.Visible then click(h.at) end
end)
local function zoom(k, pos)
	local old = want.far
	want.far = clamp(old * k, 66, ALL.far)
	local p = pos and ready and under(pos)
	if p and k < 1 then want.x, want.z = want.x + (p.X - want.x) * (1 - want.far / old), want.z + (p.Z - want.z) * (1 - want.far / old) end
	local free = 96 * clamp(1 - (want.far - 110) / (ALL.far - 110), 0, 1)
	want.x, want.z = clamp(want.x, ALL.x - free, ALL.x + free), clamp(want.z, ALL.z - free, ALL.z + free)
	known = true
end
touch.InputChanged:Connect(function(i) if i.UserInputType == Enum.UserInputType.MouseWheel then zoom(0.82 ^ i.Position.Z, i.Position) end end)
local pinch = 1
touch.TouchPinch:Connect(function(_, scale, _, state)
	if state == Enum.UserInputState.Begin then pinch = 1 end
	hold = nil
	zoom(clamp(pinch / scale, 0.5, 2))
	pinch = scale
end)

---------------------------------------------------------------- PuddleUI's two functions
function UI.buildMap(isles, blue)
	holes = {}
	for _, h in blue or {} do table.insert(holes, {at = where(h.at), r = h.r / SMALL}) end
	for _, i in isles do
		local wild = i.title == "The Jungle"
		local b = {isle = i, kit = wild and "Jungle" or i.key, wild = wild, at = where(i.at) * FLAT, r = i.r / SMALL}
		b.wide = b.r * (wild and SEA or ISLE)
		b.label = UI.text(layer, {Name = b.kit, Text = i.title, AnchorPoint = V2(0.5, 1), Size = U(#i.title * 8.6 + 14, 20), FontFace = UI.SIGN, TextSize = 17, ZIndex = 3, Visible = false}, 2)
		b.top = 3
		for _, p in kit[b.kit]:GetDescendants() do if p:IsA("BasePart") then b.top = max(b.top, p.Position.Y + p.Size.Magnitude * 0.3) end end
		table.insert(list, b)
	end
	task.delay(6, function() build(true) end)
end

local open, before, t, me, drawn = false, 0, 0, nil, 0
function UI.drawMap(at, look, boatAt)
	if not window.Visible then open = false return end
	local clock = os.clock()
	if not open then -- it swings into place
		open, before = true, clock
		if not parts then build() end
		pick(nil)
		want.yaw = want.yaw % (2 * math.pi)
		if want.yaw > math.pi then want.yaw -= 2 * math.pi end
		now.x, now.z, now.far, now.pitch, now.yaw, me, drawn = ALL.x, ALL.z, ALL.far * 1.35, rad(86), want.yaw - 0.7, nil, 0
	end
	-- while nothing much is going on, 30 pictures a second are enough
	local calm = not hold and math.abs(want.far - now.far) < 0.5 and math.abs(want.yaw - now.yaw) + math.abs(want.pitch - now.pitch) < 0.004 and math.abs(want.x - now.x) + math.abs(want.z - now.z) < 0.2
	if calm and clock - drawn < 1 / 33 then return end
	drawn = clock
	local seen, dt = 0, min(clock - before, 0.1)
	before = clock
	t += dt
	local here = spot(at)
	for _, b in list do if b.isle.seen then seen += 1 end end
	found.Text = seen .. " of " .. #list .. " found"
	if not ready then return end -- still being built in the background

	local k = 1 - math.exp(-dt * 7)
	for n, v in want do now[n] += (v - now[n]) * k end
	cam.CFrame = C(now.x, 2, now.z) * A(0, now.yaw + sin(t * 0.35) * 0.05, 0) * A(-now.pitch, 0, 0) * C(0, 0, now.far)
	cam2.CFrame = cam.CFrame

	-- you, where you look, and your boat
	me = me and me:Lerp(here, 1 - math.exp(-dt * 10)) or here
	local size = clamp(now.far / 280, 0.45, 1.3) -- not huge when you come closer
	if math.abs(parts.you:GetScale() - size) > 0.01 then parts.you:ScaleTo(size) parts.arrow:ScaleTo(size * 0.9) end
	parts.you:PivotTo(C(me + V(0, 5.2 * size + 1 + sin(t * 2.4) * 0.5 * size, 0)) * A(0, t * 0.8, 0) * A(0.12, 0, 0))
	parts.arrow:PivotTo(C(me + V(0, 1.3, 0)) * A(0, math.atan2(-look.X, -look.Z), 0))
	parts.boat:PivotTo(boatAt and C(spot(boatAt) * FLAT + V(0, 0.5 + sin(t * 1.7) * 0.12, 0)) * A(sin(t * 1.3) * 0.05, 0.6, 0) or C(0, -60, 0))

	-- islands you haven't found hide under clouds
	for _, b in list do
		for _, c in b.clouds do
			if c.clear < 0 then
				c.clear = b.isle.seen and 1 or 0
				if b.isle.seen then c.m.Parent = nil end
			elseif b.isle.seen and c.clear < 1 then -- found since the last time you looked: they fly away
				c.clear = min(1, c.clear + dt * 0.8)
				local away = 1 + c.clear * c.clear * 1.6
				c.m:PivotTo(C(b.at + c.at * V(away, 1 + c.clear, away)) * A(0, c.turn, 0))
				for _, p in c.m:GetChildren() do p.Transparency = c.clear end
				c.m.Parent = c.clear < 1 and over or nil
			end
		end
	end

	-- the way there
	local goal
	for _, b in list do if Names.goal == b.isle.title then goal = b end end
	local way = goal and (goal.at - me) * FLAT
	local long = way and way.Magnitude - goal.wide * 0.9 or 0
	for n, d in parts.dots do
		local far = ((n + t * 0.9) % #parts.dots) * 4.2
		d.CFrame = far < long and C(me * FLAT + way.Unit * far + V(0, 1.2, 0)) * A(0, math.atan2(way.X, way.Z), 0) or C(0, -40, 0)
	end

	-- names: the picked one first, then from the front to the back
	for _, b in list do b.deep = -cam.CFrame:PointToObjectSpace(b.at).Z end
	table.sort(list, function(a, b) if (a == picked) ~= (b == picked) then return a == picked end return a.deep < b.deep end)
	local taken = {}
	local sx, sy, ahead = onScreen(me + V(0, 9.4 * size, 0))
	sign.Visible = ahead and sx > 0 and sx < 1 and sy > 0.05 and sy < 1
	if sign.Visible then
		sign.Position = UDim2.fromScale(clamp(sx, 0.06, 0.94), sy)
		table.insert(taken, {sx, sy, 44 / WIDE})
	end
	for _, b in list do
		local x, y, front = onScreen(b.at + V(0, max(b.top, b.isle.seen and 0 or 8), 0))
		local w, h = b.label.Size.X.Offset / WIDE, 20 / HIGH
		local ok = front and x > 0 and x < 1 and y > 0.03 and y < 1.02
		if ok then
			x, y = clamp(x, w / 2, 1 - w / 2), max(y, h + 0.01)
			for _, p in taken do if math.abs(x - p[1]) < (w + p[3]) / 2 and math.abs(y - p[2]) < h then y = p[2] - h end end
			ok = y > h * 0.9
			table.insert(taken, {x, y, w})
		end
		b.label.Visible = ok
		if ok then
			b.label.Position = UDim2.fromScale(x, y)
			b.label.TextColor3 = (b == picked or b == goal) and UI.COIN or WHITE
			b.label.TextTransparency = b.isle.seen and 0 or 0.25
		end
	end
	info.Visible, tip.Visible = picked ~= nil, not known
	if picked then
		local far = max(0, ((where(at) - picked.at) * FLAT).Magnitude / SEA - picked.r) // 10 * 10
		infoName.Text = picked.isle.title
		infoNote.Text = (picked.isle.seen and "" or "Not found yet. ") .. (far == 0 and "You are here" or ("%d m away"):format(far))
		local on = Names.goal == picked.isle.title
		go.Visible = far > 0
		go.Text, go.BackgroundColor3, go.TextColor3 = on and "Stop showing" or "Show me the way", on and UI.PALE or UI.GREEN, on and UI.INK or WHITE
	end
end
return M
