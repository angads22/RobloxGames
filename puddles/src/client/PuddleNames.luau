-- The names above the islands while you're at sea. Pick an island on the map and its name turns gold and shows you the way, also when it's behind you.
local N = {goal = nil} -- goal: the title of the island you picked on the map
local UI = require(script.Parent:WaitForChild("PuddleUI"))
local U, U2, V2, V, FLAT = UDim2.fromOffset, UDim2.new, Vector2.new, Vector3.new, Vector3.new(1, 0, 1)
local STEEP = math.tan(math.rad(13)) -- a name never floats higher above the horizon than this, or you'd have to look up at a mountain to read it
local NEAR, GONE = 150, 70 -- studs off the coast: a name begins to fade / is gone. PuddleUI writes the big one when you get there
local ROW = 52
local layer = UI.make("Frame", {Name = "IslandNames", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Visible = false}, UI.gui)
local list = {}

function N.build(isles)
	for _, i in isles do
		local top = 0
		for _, p in i.top and i.top:GetDescendants() or {} do if p:IsA("BasePart") then top = math.max(top, p.Position.Y + p.Size.Y / 2) end end
		local f = UI.make("Frame", {Name = i.key, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Size = U(420, 50), Visible = false}, layer)
		local e = {isle = i, top = i.top and top + 12 or 400, f = f, wide = math.max(#i.title * 10.6, 104) + 10, lift = 0, shade = -1, on = 0}
		e.scale = UI.make("UIScale", {}, f)
		e.name = UI.text(f, {Name = "Title", Text = i.title, FontFace = UI.SIGN, TextSize = 28, Size = U2(1, 0, 0, 30)}, 2.5)
		e.note = UI.text(f, {Name = "Note", Position = U(0, 29), Size = U2(1, 0, 0, 20), TextSize = 16}, 2)
		table.insert(list, e)
	end
end
local function smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function place(x, wish, w, h, low, high, placed) -- names never cover each other. What lies behind goes on top
	local function hit(y, land)
		for _, p in placed do
			if (land or not p.land) and x - w / 2 < p.x2 and x + w / 2 > p.x1 and y - h < p.y2 - 0.5 and y > p.y1 + 0.5 then return p end
		end
	end
	for _, land in {true, false} do -- best is above everything nearer, also above the islands themselves. If there's no room for that: at least not on another name
		local y, p = wish, hit(wish, land)
		while p and p.y1 - h >= low do
			y = p.y1
			p = hit(y, land)
		end
		if not p then return y end
	end
	local y, p = wish, hit(wish)
	while p and p.y2 + h <= high do
		y = p.y2 + h
		p = hit(y)
	end
	return p and wish or y
end
local under = 0
function N.update(dt, sea, out) -- sea: you're out there, so you see them all. out: under the open sky, there you only see the one you're looking for
	local card = UI.root.Arrive
	local told = card.Visible and card:FindFirstChildWhichIsA("TextLabel").TextTransparency < 0.95 -- it stays "visible" after it has faded
	local goal = told and 1 or 0
	if under ~= goal then -- what the game shouts goes under an island's title card, not across it
		under = math.abs(goal - under) < 0.01 and goal or under + (goal - under) * math.min(1, dt * 14)
		UI.root.Big.Position = U2(0.5, 0, 0.17 - 0.07 * under, 100 * under)
	end
	local any = false
	for _, e in list do
		e.on = math.clamp(e.on + ((sea or out and N.goal == e.isle.title) and dt or -dt) * 2.5, 0, 1)
		any = any or e.on > 0
	end
	layer.Visible = any
	if not any then return end
	local cam = workspace.CurrentCamera
	local eye, view, big = cam.CFrame.Position, cam.ViewportSize, UI.root.UIScale.Scale
	for _, e in list do e.d = ((e.isle.at - eye) * FLAT).Magnitude end
	table.sort(list, function(a, b) return a.d < b.d end) -- the nearest one gets its place first
	local placed, high, stud = {}, view.Y * 0.62, view.Y / 2 / math.tan(math.rad(cam.FieldOfView / 2)) -- stud: how many pixels it has from one stud away
	local function keep(top, tall, wide) table.insert(placed, {x1 = (view.X - wide * big) / 2, x2 = (view.X + wide * big) / 2, y1 = top, y2 = top + tall * big}) end -- what the game tells you in big letters comes first
	local letter = UI.root:FindFirstChild("Letter")
	if UI.root.Big.Text ~= "" then keep(view.Y * (0.17 - 0.07 * under) + 100 * under * big, 46, #UI.root.Big.Text * 16 + 20) end
	if told then keep(view.Y * 0.1, 92, 420) end
	if letter and letter.Visible then keep(math.max(letter.Position.Y.Offset * big, 0), 122, 460) end
	for _, e in list do
		local i, off = e.isle, e.d - e.isle.r
		local want = N.goal == i.title
		local at = V(i.at.X, math.min(e.top, eye.Y + e.d * STEEP), i.at.Z)
		local p = cam:WorldToViewportPoint(at)
		local s = big * (want and 1.1 or math.clamp(1.15 - e.d / 3400, 0.66, 1))
		local w, h = e.wide * s, ROW * s
		local x, seen = p.X, p.Z > 0 and p.X > -w / 2 and p.X < view.X + w / 2
		local side = 0
		if want and not (p.Z > 0 and p.X > w / 2 and p.X < view.X - w / 2) then -- the one you're looking for waits at the edge of the screen
			side = cam.CFrame:PointToObjectSpace(at).X < 0 and -1 or 1
			x, seen = side < 0 and w / 2 + 34 * s or view.X - w / 2 - 34 * s, true
		end
		local clear = e.on * (want and 1 or smooth((off - GONE) / (NEAR - GONE)))
		if want and off < 20 then N.goal = nil end
		local land = p.Z > 0 and off > 0 and {x1 = p.X - i.r * 0.8 * stud / e.d, x2 = p.X + i.r * 0.8 * stud / e.d, y1 = p.Y, y2 = cam:WorldToViewportPoint(V(i.at.X, 0, i.at.Z)).Y, land = true}
		if not seen or clear <= 0.01 then
			e.f.Visible, e.lift = false, 0
			if land then table.insert(placed, land) end
			continue
		end
		local low = (x - w / 2 < 190 * big and 62 or 6) * big -- Roblox' own buttons are in the left corner
		local wish = math.clamp(p.Z > 0 and p.Y or view.Y * 0.3, low + h, high)
		local y = place(x, wish, w, h, low, high, placed)
		table.insert(placed, {x1 = x - w / 2, x2 = x + w / 2, y1 = y - h, y2 = y})
		if land then table.insert(placed, land) end
		e.lift = e.f.Visible and e.lift + (y - wish - e.lift) * math.min(1, dt * 8) or y - wish
		e.f.Position, e.scale.Scale, e.f.Visible = UDim2.fromScale(x / view.X, (wish + e.lift) / view.Y), s, true
		local far = ("%d m"):format(math.max(0, off) // 10 * 10)
		local note = i.seen and far or "New island, " .. far
		if e.note.Text ~= note then e.note.Text = note end
		local title = side < 0 and "<  " .. i.title or side > 0 and i.title .. "  >" or i.title
		if e.name.Text ~= title then e.name.Text = title end
		local color = want and UI.COIN or Color3.new(1, 1, 1)
		e.name.TextColor3, e.note.TextColor3 = color, not i.seen and UI.COIN or color
		clear = math.floor(clear * (want and 1 or math.clamp(1.25 - e.d / 4000, 0.6, 1)) * 40 + 0.5) / 40
		if e.shade ~= clear then
			e.shade = clear
			for _, t in {e.name, e.note} do t.TextTransparency, t.UIStroke.Transparency = 1 - clear, 1 - 0.9 * clear end
		end
	end
end
return N
