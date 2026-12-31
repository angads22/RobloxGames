-- The fish stall on every island, and the upgrades (key U): bigger lungs, fins, strong hands, a bigger bag, quick boots, better bait.
-- The stalls aren't in the place: your own screen puts one on a free, flat spot near each dock when you come close. The numbers are in PuddleGoods, the server keeps count (PlayerSaves).
local M = {up = {}, isles = {}}
local UIS, RS = game:GetService("UserInputService"), game:GetService("ReplicatedStorage")
local function get(n) return require(script.Parent:WaitForChild(n)) end
local UI, Sound, World, Fish, Puppet, Goods = get("PuddleUI"), get("PuddleSound"), get("PuddleWorld"), get("PuddleFish"), get("PuddlePuppet"), require(RS:WaitForChild("PuddleGoods"))
local kit = RS:WaitForChild("LowPolyKit")
local V, C, A, U, U2, rgb = Vector3.new, CFrame.new, CFrame.Angles, UDim2.fromOffset, UDim2.new, Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local SEE, GONE = 260, 420 -- how close an island has to be for its stall to appear, and how far for it to go again

function M.stat(key) return Goods.stat(M.up, key) end
function M.wanted() return Goods.wanted(os.time()) end
function M.total(bag) -- what the bag is worth right now
	local sum, w = 0, M.wanted()
	for _, f in bag do sum += Goods.price(f, w) end
	return sum
end

---------------------------------------------------------------- the stall
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Stalls", workspace
local Block, Ball, Cyl = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local OAK, DARK, CREAM, ICE, ROPE = rgb(176, 124, 82), rgb(126, 84, 56), rgb(250, 240, 214), rgb(214, 238, 246), rgb(214, 186, 134)
local function bit(m, shape, size, cf, color, solid)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material = shape, size, cf, color, Enum.Material.SmoothPlastic
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Anchored, p.CanCollide, p.CanTouch, p.CastShadow = true, solid == true, false, size.Magnitude > 1.5
	p.Parent = m
	return p
end
local function put(m, name, cf, wide) -- something from the kit, `wide` studs across
	local c = kit[name]:Clone()
	local _, box = c:GetBoundingBox()
	c:ScaleTo(c:GetScale() * wide / math.max(box.X, box.Y, box.Z))
	c:PivotTo(cf)
	for _, p in c:GetDescendants() do if p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false end end
	c.Parent = m
	return c
end
local function sign(m, size, cf, words) -- a board with words on the side that looks at you
	local b = bit(m, Block, size, cf, CREAM)
	bit(m, Block, size + V(0.24, 0.24, -0.08), cf * C(0, 0, 0.06), DARK)
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.Parent = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1, b
	return UI.ink(g, {Text = words, FontFace = UI.SIGN, TextScaled = true, Position = UDim2.fromScale(0.05, 0.08), Size = UDim2.fromScale(0.9, 0.84)})
end
local function prompt(m, name, words, at, reach)
	local a = Instance.new("Attachment")
	a.Name, a.Parent = name, m.PrimaryPart
	a.WorldPosition = at
	local p = Instance.new("ProximityPrompt")
	p.Name, p.ActionText, p.ObjectText, p.MaxActivationDistance, p.RequiresLineOfSight, p.Style = name, words, "Fish stall", reach, false, Enum.ProximityPromptStyle.Custom
	p.KeyboardKeyCode, p.GamepadKeyCode, p.Enabled = Enum.KeyCode.E, Enum.KeyCode.ButtonX, M.open
	p.Parent = a
	return p
end
local function stall(cf, home) -- cf: on the ground in the middle, looking at the customers (-Z)
	local m = Instance.new("Model")
	m.Name = "FishStall"
	m.PrimaryPart = bit(m, Block, V(7.4, 0.3, 2.6), cf * C(0, 3.05, 0), OAK, true) -- the counter
	bit(m, Block, V(6.8, 2.9, 2), cf * C(0, 1.45, 0.1), rgb(70, 150, 170), true)
	for k = -3, 3 do bit(m, Block, V(0.14, 2.7, 0.1), cf * C(k * 0.95, 1.5, -0.93), rgb(96, 176, 192)) end -- planks
	bit(m, Block, V(7, 0.24, 0.14), cf * C(0, 0.34, -0.95), DARK)
	for s = -1, 1, 2 do
		bit(m, Block, V(0.34, 3.2, 0.34), cf * C(s * 3.4, 1.6, -0.9), DARK)
		bit(m, Ball, V(0.5, 0.5, 0.5), cf * C(s * 3.4, 3.3, -0.9), ROPE)
	end
	local tray = cf * C(-1.5, 3.36, -0.05) * A(math.rad(-12), 0, 0) -- today's catch on ice
	bit(m, Block, V(3.4, 0.36, 2), tray, DARK)
	bit(m, Block, V(3.1, 0.3, 1.7), tray * C(0, 0.12, 0), ICE)
	local rng = Random.new(7)
	for _ = 1, 12 do bit(m, Block, V(0.34, 0.3, 0.3), tray * C(rng:NextNumber(-1.4, 1.4), 0.3, rng:NextNumber(-0.7, 0.7)) * A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), rgb(236, 248, 252)) end
	for k, name in {"Puddle Perch", "Duskfin", "Lanternfish"} do
		local f = Fish.body(Fish.KINDS[name], 1.5)
		for _, p in f:GetDescendants() do if p:IsA("Light") then p:Destroy() elseif p:IsA("BasePart") then p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false end end
		f:PivotTo(tray * C((k - 2) * 1, 0.55, 0) * A(0, math.rad(12 * (k - 2)), math.rad(80)))
		f.Parent = m
	end
	-- the scales, with a coin next to them
	bit(m, Cyl, V(0.2, 1.1, 1.1), cf * C(1.5, 3.3, 0.1) * A(0, 0, math.pi / 2), DARK)
	bit(m, Block, V(0.18, 0.9, 0.18), cf * C(1.5, 3.75, 0.1), DARK)
	bit(m, Cyl, V(0.14, 1.5, 1.5), cf * C(1.5, 4.25, 0.1) * A(0, 0, math.pi / 2), rgb(230, 178, 80))
	for k = 0, 2 do bit(m, Cyl, V(0.12, 0.6, 0.6), cf * C(2.7, 3.28 + k * 0.13, -0.4 + k * 0.05) * A(0, 0, math.pi / 2), UI.COIN) end
	-- the roof is a big umbrella, of course
	bit(m, Cyl, V(8.6, 0.3, 0.3), cf * C(0, 4.3, 1.5) * A(0, 0, math.pi / 2), DARK, true)
	put(m, "Open2", cf * C(0, 8.2, 1.2) * A(math.rad(-10), 0, 0), 10)
	-- a barrel and a coil of rope at the side
	bit(m, Cyl, V(2.2, 1.7, 1.7), cf * C(4.7, 1.1, 0.4) * A(0, 0, math.pi / 2), OAK, true)
	for _, y in {0.5, 1.7} do bit(m, Cyl, V(0.18, 1.8, 1.8), cf * C(4.7, y, 0.4) * A(0, 0, math.pi / 2), DARK) end
	for k = 0, 2 do bit(m, Cyl, V(0.24, 1.3 - k * 0.12, 1.3 - k * 0.12), cf * C(4.7, 2.32 + k * 0.22, 0.4) * A(0, 0, math.pi / 2), ROPE) end
	sign(m, V(4.2, 0.95, 0.14), cf * C(0, 1.75, -1.08), "Fish stall")
	local s = {model = m, stand = (cf * C(0, 0, -4)).Position, cf = cf}
	-- the fish of the day, on a board next to it
	local board = cf * C(-5.2, 0, -0.3) * A(0, math.rad(-14), 0)
	for k = -1, 1, 2 do bit(m, Block, V(0.24, 3.4, 0.24), board * C(k * 1.1, 1.7, 0.2) * A(math.rad(-6), 0, 0), DARK) end
	s.words = sign(m, V(2.5, 1.9, 0.14), board * C(0, 2.3, 0) * A(math.rad(-6), 0, 0), "")
	s.sell = prompt(m, "SellPrompt", "Sell fish", (cf * C(0, 3.6, -1.4)).Position, home and 7.5 or 9)
	if home then -- a few umbrellas from the shop in town, so you don't have to sail there for your first one
		local rack = cf * C(10.5, 0, 0)
		bit(m, Block, V(4.6, 1.2, 1.7), rack * C(0, 0.6, 0), OAK, true)
		for k = -1, 1, 2 do bit(m, Block, V(0.26, 4.4, 0.26), rack * C(k * 2.1, 2.2, 0.6), DARK, true) end
		bit(m, Block, V(4.6, 0.26, 0.26), rack * C(0, 3.4, 0.6), DARK)
		for k, n in {2, 5, 4} do put(m, "Closed" .. n, rack * C((k - 2) * 1.25, 2.75, 0) * A(math.rad(8), 0, math.rad(6 * (k - 2))), 3.8) end
		sign(m, V(4.2, 0.9, 0.14), rack * C(0, 4.5, 0.5), "Umbrellas")
		s.rack = (rack * C(0, 0, -4)).Position
		s.shop = prompt(m, "ShopPrompt", "Umbrellas", (rack * C(0, 3.2, -1)).Position, 6.5)
	end
	-- its name in the air, so you find it
	local g = Instance.new("BillboardGui")
	g.Name, g.Adornee, g.Size, g.StudsOffsetWorldSpace, g.AlwaysOnTop, g.LightInfluence, g.MaxDistance, g.ResetOnSpawn = "StallName", m.PrimaryPart, U(220, 40), V(0, 10.5, 0), true, 0, 170, false
	UI.text(g, {Text = "Sell fish", FontFace = UI.SIGN, TextSize = 24, TextColor3 = UI.COIN}, 2.5)
	g.Parent = m
	return s
end

---------------------------------------------------------------- where it stands: dry, flat, nothing in the way, near the dock
local look = OverlapParams.new()
look.FilterType, look.RespectCanCollide, look.FilterDescendantsInstances = Enum.RaycastFilterType.Include, true, {workspace:WaitForChild("PuddleTest"):WaitForChild("Street"), workspace:WaitForChild("World")}
local function flat(a, b) return ((a - b) * V(1, 0, 1)).Magnitude end
local function free(cf, size) -- the land itself counts as a huge box, so big pieces don't matter. The slope was measured already
	for _, p in workspace:GetPartBoundsInBox(cf, size, look) do if p.Size.Magnitude < 45 then return false end end
	return true
end
local function level(cf, wide) -- the height of the ground, if it's flat
	local lo, hi = math.huge, -math.huge
	for _, x in {-wide / 2, 0, wide / 2} do
		for _, z in {-4, 0, 1.8} do
			local p = (cf * C(x, 0, z)).Position
			local y = Puppet.ground(p, 6)
			lo, hi = math.min(lo, y), math.max(hi, y)
		end
	end
	return hi - lo < 0.9 and lo > 1.2 and lo or nil
end
local function spot(isle)
	local shore = World.shore(isle)
	local wide = isle.key == "Home" and 26 or 11 -- at home there's room for the umbrellas, too
	local mid = isle.key == "Home" and 5 or 0
	for strict = 1, 2 do
		for r = 11, 41, 3 do
			for k = 0, 15 do
				local a = k * math.pi / 8 + 0.2
				local at = shore + V(math.cos(a), 0, math.sin(a)) * r
				at = V(at.X, Puppet.ground(at, 6), at.Z)
				local cf = CFrame.lookAt(at, V(shore.X, at.Y, shore.Z))
				local y = level(cf * C(mid, 0, 0), wide)
				if not y or math.abs(y - shore.Y) > 9 then continue end
				local ok = true
				for _, p in World.puddles do if p.isle == isle and flat(p.up.Position, (cf * C(mid, 0, 0)).Position) < p.up:GetAttribute("Radius") + wide / 2 + 2 then ok = false end end
				local dock = isle.dock and isle.dock:GetAttribute("Stand")
				if dock and flat(dock, at) < 11 then ok = false end
				cf = C(at.X, y, at.Z) * cf.Rotation
				if ok and (strict == 2 or free(cf * C(mid, 4.6, -1.2), V(wide, 6.5, 7))) then return cf end
			end
		end
	end
	return C(shore.X, Puppet.ground(shore, 2), shore.Z) * C(9, 0, 0)
end

---------------------------------------------------------------- coming and going
M.open = true -- the tutorial keeps them shut until it's their turn
local bag, checkAt, day = {}, 0, nil
local function label()
	local n = #bag
	for _, s in M.isles do
		s.sell.ActionText = n > 0 and ("Sell %d fish: %d"):format(n, M.total(bag)) or "Sell fish"
	end
end
function M.shut(on)
	M.open = not on
	for _, s in M.isles do
		s.sell.Enabled = M.open
		if s.shop then s.shop.Enabled = M.open end
	end
end
function M.at(isle) return M.isles[isle.key] end
function M.update(now, pos)
	if now < checkAt then return end
	checkAt = now + 0.5
	for _, i in World.isles do
		local d, s = flat(pos, i.at) - i.r, M.isles[i.key]
		if d < SEE and not s and not World.loading() then
			s = stall(spot(i), i.key == "Home")
			M.isles[i.key], day = s, nil
			label()
		end
		if s then
			local here = d < GONE
			if here ~= (s.model.Parent ~= nil) then s.model.Parent = here and folder or nil end
		end
	end
	if day ~= M.wanted() then -- a new one at midnight
		day = M.wanted()
		for _, s in M.isles do s.words.Text = "Today\n" .. day .. "\npays double" end
		label()
	end
end

---------------------------------------------------------------- what's in the bag, over the little pictures
local note = UI.text(UI.MapButton.Parent, {Name = "Bag", Position = U(88, 1), Size = U(376, 20), TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left, Visible = false}, 2)
local function notes() note.Visible = #bag > 0 and UI.MapButton.Visible end
UI.MapButton:GetPropertyChangedSignal("Visible"):Connect(notes)
function M.bag(b) -- the newest first
	bag = b
	local room = M.stat("Bag")
	note.Text = ("Bag %d/%d, worth %d"):format(#b, room, M.total(b))
	note.TextColor3 = #b >= room and rgb(255, 196, 130) or WHITE
	notes()
	label()
end
function M.full() return #bag >= M.stat("Bag") end

---------------------------------------------------------------- the upgrades: six cards under an umbrella
local win = UI.window("Upgrades", 760, 520, rgb(74, 158, 132), WHITE)
local board = win.board
UI.ink(board, {Text = "Upgrades", FontFace = UI.SIGN, TextSize = 31, Position = U(28, 58), Size = U(240, 36), TextXAlignment = Enum.TextXAlignment.Left})
local purse = UI.ink(board, {Name = "Purse", Position = U(400, 64), Size = U(220, 26), TextSize = 19, TextXAlignment = Enum.TextXAlignment.Right})
local cards, money, button = {}, 0, nil
local CELL, HIGH = 214, 146
local function cost(u) return u.costs[(M.up[u.key] or 0) + 1] end
local function draw()
	purse.Text = money .. " coins"
	local news = false
	for _, u in Goods.UPGRADES do
		local c, n, price = cards[u.key], M.up[u.key] or 0, cost(u)
		for k, d in c.drops do d.paint(k <= n and UI.WATER or UI.PALE) end
		c.now.Text = u.says(u.steps[n + (price and 2 or 1)]) -- what you get for your coins
		local can = price ~= nil and money >= price
		news = news or can
		c.buy.Text = price and tostring(price) or "Done!"
		c.buy.BackgroundColor3, c.buy.TextColor3 = can and UI.GREEN or UI.PALE, can and WHITE or UI.INK
		c.coin.Visible = price ~= nil
	end
	button.Dot.Visible = news
end
for i, u in Goods.UPGRADES do
	local f = UI.box(board, {Name = u.key, Position = U(18 + (i - 1) % 3 * (CELL + 11), 104 + (i - 1) // 3 * (HIGH + 10)), Size = U(CELL, HIGH), BackgroundColor3 = rgb(214, 232, 238)})
	UI.round(f, 18)
	UI.edge(f, UI.INK, 2.5)
	Puppet.picture(f, u.pic, U(58, 58), U(8, 6)).ZIndex = 2
	UI.ink(f, {Text = u.name, FontFace = UI.SIGN, TextSize = 21, Position = U(70, 10), Size = U(140, 26), TextXAlignment = Enum.TextXAlignment.Left})
	local c = {f = f, drops = {}}
	for k = 1, #u.costs do c.drops[k] = UI.drop(f, 14, U(70 + (k - 1) * 21, 38), UI.PALE) end
	c.now = UI.ink(f, {Name = "Now", TextSize = 16, Position = U(8, 68), Size = U(CELL - 16, 24)})
	c.buy = UI.box(f, {Name = "Buy", Text = "", AutoButtonColor = false, Position = U(12, 98), Size = U(CELL - 24, 38), FontFace = UI.SIGN, TextSize = 22})
	UI.round(c.buy, 14)
	c.coin = UI.box(c.buy, {Position = U(48, 9), Size = U(20, 20), BackgroundColor3 = UI.COIN, ZIndex = 2})
	UI.round(c.coin)
	UI.edge(c.coin, UI.INK, 2)
	cards[u.key] = c
	c.buy.Activated:Connect(function()
		c.buy.Position = U(12, 102)
		UI.tween(c.buy, 0.16, {Position = U(12, 98)})
		if M.onBuy then M.onBuy(u, cost(u)) end
	end)
end
function M.learn(up, coins) -- the newest numbers
	M.up, money = up, coins
	draw()
end
function M.show(on)
	if on then UI.closeAll() end
	win.show(on)
end
function M.shown() return win.frame.Visible end

---------------------------------------------------------------- the button
button = UI.puddle(UI.MapButton.Parent, "UpgradeButton", 46, UI.MapButton.Position + U(162, 0))
do -- an arrow up
	for k = -1, 1, 2 do UI.round(UI.box(button, {AnchorPoint = Vector2.new(0.5, 0.5), Position = U(23 + k * 5.4, 18), Size = U(17, 7), Rotation = k * 45, BackgroundColor3 = UI.GREEN, ZIndex = 2}), 3) end
	UI.round(UI.box(button, {AnchorPoint = Vector2.new(0.5, 0), Position = U(23, 15), Size = U(7, 20), BackgroundColor3 = UI.GREEN, ZIndex = 2}), 3)
end
UI.badge(button, "U").Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
local dot = UI.box(button, {Name = "Dot", AnchorPoint = Vector2.new(0.5, 0.5), Position = U2(1, -4, 0, 6), Size = U(14, 14), BackgroundColor3 = UI.RED, Visible = false, ZIndex = 5})
UI.round(dot)
UI.edge(dot, UI.INK, 2)
button.Visible = UI.MapButton.Visible
UI.MapButton:GetPropertyChangedSignal("Visible"):Connect(function() button.Visible = UI.MapButton.Visible end) -- the tutorial hides them
local function toggle() if M.shown() or button.Visible then M.show(not M.shown()) end end
button.Activated:Connect(toggle)
local action = Instance.new("InputAction")
action.Name = "Upgrades"
for name, code in {Key = Enum.KeyCode.U, Pad = Enum.KeyCode.DPadUp} do
	local b = Instance.new("InputBinding")
	b.Name, b.KeyCode, b.Parent = name, code, action
end
action.Parent = RS:WaitForChild("PuddleInput")
action.Pressed:Connect(toggle)
function M.pulse(on) -- "press this"
	local line = button.UIStroke
	line.Color, line.Thickness = on and UI.COIN or UI.INK, on and 7 or 3
end
draw()
return M
