-- The fish book (key J): every kind of fish there is, how many you caught and the heaviest one. What you haven't caught yet is a shadow, and it says where it lives.
-- The server keeps count (PlayerSaves), this only shows it: B.learn gets every answer. The rewards for a fuller book are in PuddleGoods (BOOK).
local B = {}
local UIS, Pads, RunService, RS = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService"), game:GetService("ReplicatedStorage")
local function get(n) return require(script.Parent:WaitForChild(n)) end
local UI, Sound, Fish, Goods = get("PuddleUI"), get("PuddleSound"), get("PuddleFish"), require(RS:WaitForChild("PuddleGoods"))
local U, U2, V2, V, rgb = UDim2.fromOffset, UDim2.new, Vector2.new, Vector3.new, Color3.fromRGB
local WHITE, SHADOW, LEFT, RIGHT = Color3.new(1, 1, 1), rgb(22, 50, 76), Enum.TextXAlignment.Left, Enum.TextXAlignment.Right
local ZONES = { -- in this order in the book. The words are for places that aren't an island
	{"Home"}, {"Town"}, {"Pinewatch"}, {"Maple"}, {"Bonesand"}, {"Cinder"}, {"Mire"}, {"Frostbell"}, {"Court"}, {"Wreck"}, {"Keys"},
	{"Hole", "In the blue holes out at sea"}, {"Sky", "In the Skyfall. It flies!"}, {"Bath", "In the Big Bath"}, {"Glow", "In the Upfall"},
}
local COLS, CELL, STEP = 7, 64, 70
local known, done, fresh = {}, nil, {} -- known: what the server wrote down. fresh: caught, but not looked at yet
local list, where, cells, picked = {}, {}, {}, nil

---------------------------------------------------------------- the window: a board under an umbrella, like the shops and the map
local W, H, TOP = 800, 560, 0.262
local wide = W + 36
local f = UI.make("Frame", {Name = "Book", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, workspace.CurrentCamera.ViewportSize.Y < 500 and 0.5 or 0.46), Size = U(W, H), BackgroundTransparency = 1, Visible = false, Active = true}, UI.root)
f:SetAttribute("Window", true) -- so PuddleUI keeps it in the middle
local hook = UI.make("Frame", {AnchorPoint = V2(0.5, 0), Position = U2(0.5, 9, 1, -8), Size = U(46, 24), BackgroundTransparency = 1, ClipsDescendants = true}, f) -- the end of the handle
local loop = UI.make("Frame", {Position = U(8, -16), Size = U(28, 28), BackgroundTransparency = 1}, hook)
UI.round(loop)
UI.edge(loop, rgb(150, 100, 66), 8)
UI.round(UI.box(f, {Name = "Lip", Position = U(30, 92), Size = U2(1, -60, 1, -92), BackgroundColor3 = rgb(166, 190, 202), ZIndex = 2}), 26)
local board = UI.box(f, {Name = "Board", Position = U(30, 92), Size = U2(1, -60, 1, -100), ClipsDescendants = true, ZIndex = 3, Active = true})
UI.round(board, 26)
local _, paint = UI.canopy(f, wide, U2(0.5, 0, 0, 146 - wide * TOP), 5)
paint(rgb(236, 128, 62), WHITE)
local close = UI.puddle(f, "Close", 40, U2(1, -84, 0, 138), {BackgroundColor3 = UI.INK, ZIndex = 6})
close.UIStroke.Color = UI.MIST
UI.ink(close, {Text = "x", TextColor3 = WHITE, FontFace = UI.SIGN, TextSize = 26, Position = U(0, -2), ZIndex = 7})
UI.ink(board, {Text = "Fish book", FontFace = UI.SIGN, TextSize = 31, Position = U(26, 58), Size = U(240, 36), TextXAlignment = LEFT})
local total = UI.ink(board, {Name = "Total", Position = U(260, 66), Size = U(246, 26), TextSize = 19, TextXAlignment = RIGHT})

-- the row at the bottom: how full the book is, and what you get for it
local track = UI.box(board, {Name = "Track", Position = U(26, 420), Size = U(462, 12), BackgroundColor3 = UI.PALE})
UI.round(track)
UI.edge(track, UI.INK, 2)
local fill = UI.box(track, {Name = "Fill", Size = UDim2.fromScale(0, 1), BackgroundColor3 = UI.WATER})
UI.round(fill)
local marks = {}

-- on the right: the one you picked
local side = UI.box(board, {Name = "Side", Position = U(522, 62), Size = U(196, 378), BackgroundColor3 = rgb(214, 232, 238)})
UI.round(side, 18)
UI.edge(side, UI.INK, 2.5)
local function line(name, y, h, props)
	props.Name, props.Position, props.Size = name, U(12, y), U2(1, -24, 0, h)
	return UI.ink(side, props)
end
local title = line("Title", 158, 32, {FontFace = UI.SIGN, TextSize = 25})
local count = line("Caught", 196, 24, {TextSize = 19})
local best = line("Best", 222, 24, {TextSize = 19})
local worth = line("Worth", 248, 24, {TextSize = 19})
local home = line("Home", 290, 72, {TextSize = 17, TextWrapped = true, TextTransparency = 0.2, TextYAlignment = Enum.TextYAlignment.Top})

local function view(parent, name, size, props) -- a fish in a little window of its own
	local kind = Fish.KINDS[name]
	local ray = kind.model == "Stormray"
	local v = UI.make("ViewportFrame", {Name = "Fish", BackgroundTransparency = 1, Ambient = rgb(176, 184, 198), LightColor = WHITE, LightDirection = V(0.6, -1.6, 1), ZIndex = 2}, parent)
	for k, x in props do v[k] = x end
	local m = Fish.body(kind, 3)
	Fish.pose(m, CFrame.new(), 0, ray)
	m.Parent = v
	v.CurrentCamera = UI.make("Camera", {FieldOfView = 24, CFrame = CFrame.lookAt((ray and V(-4, 5.4, -4) or V(-6, 1.8, -3.4)).Unit * size * (ray and 1.4 or kind.model == "Lanternfish" and 1.18 or 1), V(0, 0, 0))}, v)
	return {v = v, m = m, ray = ray}
end

---------------------------------------------------------------- what's in it
local button, news
local star -- the big one on the right
local function draw()
	local n = 0
	for _, name in list do
		local c, k = cells[name], known[name]
		if k then n += 1 end
		c.count.Text = k and "x" .. k.n or ""
		c.f.BackgroundColor3 = name == picked and UI.COIN or k and rgb(140, 204, 230) or UI.PALE
		c.dot.Visible = fresh[name] == true
		if c.pic then c.pic.v.ImageColor3 = k and WHITE or SHADOW end
	end
	total.Text = n == #list and "All of them!" or n .. " of " .. #list .. " kinds"
	fill.Size = UDim2.fromScale(n / #list, 1)
	fill.Visible = n > 0
	for _, m in marks do m.dot.BackgroundColor3, m.word.TextTransparency = n >= m.n and UI.COIN or WHITE, n >= m.n and 0 or 0.35 end
	button.Dot.Visible = next(fresh) ~= nil
	if not picked then return end
	local k, kind = known[picked], Fish.KINDS[picked]
	title.Text = k and picked or "???"
	count.Text = not k and "Not caught yet" or k.n == 1 and "Caught once" or "Caught " .. k.n .. " times"
	best.Text = k and k.kg > 0 and ("Heaviest: %.1f kg"):format(k.kg) or ""
	worth.Text = k and ("%d to %d coins"):format(Goods.worth(kind, kind.kg[1]), Goods.worth(kind, kind.kg[2])) or ""
	home.Text = where[picked]
	if star then star.v.ImageColor3 = k and WHITE or SHADOW end
end
local function pick(name)
	fresh[name] = nil
	if picked ~= name or not star then
		if star then star.v:Destroy() end
		star = view(side, name, 10.4, {Position = U(4, 6), Size = U2(1, -8, 0, 150)})
	end
	picked = name
	draw()
end
function B.build(isles)
	local called, homes = {}, {}
	for _, i in isles do called[i.key] = (i.title:gsub("^The ", "the ")) end
	for _, z in ZONES do for name in Fish.HOMES[z[1]] or {} do homes[name] = (homes[name] or 0) + 1 end end
	for _, z in ZONES do
		local here = {}
		for name in Fish.HOMES[z[1]] or {} do
			if where[name] then continue end
			where[name] = homes[name] > 1 and (Fish.KINDS[name].value >= 60 and "Under many islands, but there are only a few" or "Under many islands") or z[2] or "Under " .. (called[z[1]] or z[1])
			table.insert(here, name)
		end
		table.sort(here, function(a, b) return Fish.KINDS[a].value < Fish.KINDS[b].value end)
		table.move(here, 1, #here, #list + 1, list)
	end
	for n, name in list do
		local c = UI.box(board, {Name = name, Text = "", AutoButtonColor = false, Position = U(22 + (n - 1) % COLS * STEP, 104 + (n - 1) // COLS * STEP), Size = U(CELL, CELL)})
		UI.round(c, 14)
		UI.edge(c, UI.INK, 2.5)
		local dot = UI.box(c, {Name = "New", AnchorPoint = V2(0.5, 0.5), Position = U2(1, -5, 0, 5), Size = U(14, 14), BackgroundColor3 = UI.RED, Visible = false, ZIndex = 4})
		UI.round(dot)
		UI.edge(dot, UI.INK, 2)
		cells[name] = {f = c, dot = dot, count = UI.ink(c, {Name = "Count", Position = U2(0, 0, 1, -21), Size = U2(1, -7, 0, 18), TextXAlignment = RIGHT, TextSize = 14, ZIndex = 3})}
		c.Activated:Connect(function()
			UI.sound("click")
			pick(name)
		end)
	end
	for _, g in Goods.BOOK do
		local x = g[1] / #list
		local dot = UI.box(track, {Name = "Goal" .. g[1], AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(x, 0.5), Size = U(26, 26), BackgroundColor3 = WHITE, ZIndex = 2})
		UI.round(dot)
		UI.edge(dot, UI.INK, 2)
		UI.ink(dot, {Text = tostring(g[1]), TextSize = 14, ZIndex = 3})
		marks[#marks + 1] = {n = g[1], dot = dot, word = UI.ink(track, {Text = "+" .. g[2], AnchorPoint = V2(0.5, 1), Position = U2(x, 0, 0, -9), Size = U(80, 18), TextSize = 16})}
	end
	draw()
end

---------------------------------------------------------------- open and close
local anyOpen, closeAll = UI.anyOpen, UI.closeAll -- the other windows don't know this one
local filled = false
local function show(yes)
	if f.Visible == yes or #list == 0 then return end
	if yes then
		closeAll()
		pick(next(fresh) or picked or list[1])
		if not filled then -- the little pictures are only made when somebody looks
			filled = true
			task.spawn(function()
				for n, name in list do
					cells[name].pic = view(cells[name].f, name, 9, {Position = U(3, 1), Size = U2(1, -6, 1, -8)})
					cells[name].pic.v.ImageColor3 = known[name] and WHITE or SHADOW
					if n % 4 == 0 then task.wait() end
				end
			end)
		end
	else -- you've seen them now
		table.clear(fresh)
		draw()
	end
	f.Visible = yes
	UI.root.Hint.Visible = not yes and anyOpen() == nil
	UI.sound(yes and "open" or "close")
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then Pads.SelectedObject = yes and cells[picked].f or nil end
end
close.Activated:Connect(function() show(false) end)
function UI.anyOpen() return f.Visible and "Book" or anyOpen() end
function UI.closeAll() show(false) closeAll() end
for _, w in UI.root:GetChildren() do
	if w:GetAttribute("Window") and w ~= f then w:GetPropertyChangedSignal("Visible"):Connect(function() if w.Visible then show(false) end end) end
end
local clock = 0
RunService.RenderStepped:Connect(function(dt)
	if not f.Visible or not star then return end
	clock += dt
	Fish.pose(star.m, CFrame.Angles(0, 0.55 * math.sin(clock * 0.5), 0), clock, star.ray)
end)

button = UI.puddle(UI.MapButton.Parent, "BookButton", 46, U(-56, 27))
for k = -1, 1, 2 do -- an open book
	UI.round(UI.box(button, {AnchorPoint = V2(0.5, 0.5), Position = U(23 + k * 8, 24), Size = U(17, 23), Rotation = k * 7, BackgroundColor3 = rgb(236, 128, 62)}), 3)
	local page = UI.box(button, {AnchorPoint = V2(0.5, 0.5), Position = U(23 + k * 7, 22), Size = U(13, 19), Rotation = k * 7, BackgroundColor3 = rgb(255, 250, 236), ZIndex = 2})
	for i = 1, 3 do UI.box(page, {Position = U(3, 1 + i * 4), Size = U(7, 2), BackgroundColor3 = UI.PALE, ZIndex = 3}) end
end
UI.badge(button, "J").Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
local dot = UI.box(button, {Name = "Dot", AnchorPoint = V2(0.5, 0.5), Position = U2(1, -4, 0, 6), Size = U(14, 14), BackgroundColor3 = UI.RED, Visible = false, ZIndex = 5})
UI.round(dot)
UI.edge(dot, UI.INK, 2)
news = UI.text(button, {Name = "News", AnchorPoint = V2(1, 1), Position = U2(1, 0, 0, -8), Size = U(150, 28), TextXAlignment = Enum.TextXAlignment.Right, FontFace = UI.SIGN, TextSize = 24, TextColor3 = UI.COIN, Visible = false, ZIndex = 6}, 2.5)
button.Visible = UI.MapButton.Visible
UI.MapButton:GetPropertyChangedSignal("Visible"):Connect(function() button.Visible = UI.MapButton.Visible end) -- the tutorial hides them
local function toggle() if f.Visible or button.Visible then show(not f.Visible) end end
button.Activated:Connect(toggle)
local action = Instance.new("InputAction")
action.Name = "Book"
for name, code in {Key = Enum.KeyCode.J, Pad = Enum.KeyCode.DPadDown} do
	local b = Instance.new("InputBinding")
	b.Name, b.KeyCode, b.Parent = name, code, action
end
action.Parent = RS:WaitForChild("PuddleInput")
action.Pressed:Connect(toggle)

---------------------------------------------------------------- news from the server
local told = 0
local function tell() -- a new kind: it jumps up over the button
	told += 1
	local mine = told
	news.Text, news.Visible, news.Position = "New fish!", true, U2(0.5, 0, 0, 20)
	UI.tween(news, 0.4, {Position = U2(0.5, 0, 0, -8)}, Enum.EasingStyle.Back)
	task.delay(3.5, function() if told == mine then news.Visible = false end end)
end
function B.learn(s)
	local book, new = s.book or {}, false
	if done then -- the first answer is no news
		for name in book do
			if not known[name] and where[name] then fresh[name], new = true, true end
		end
		for _, g in Goods.BOOK do
			if s.done["book" .. g[1]] and not done["book" .. g[1]] then
				task.delay(2.8, function() -- after the fish itself was in big letters
					UI.shout((g[1] >= #list and "Your fish book is full! +%d coins" or g[1] .. " kinds in your fish book! +%d coins"):format(g[2]), UI.COIN)
					Sound.tune({0, 4, 7, 12, 16, 19, 24}, 0.09)
				end)
			end
		end
	end
	known, done = book, s.done
	draw()
	if new then tell() end
end
return B
