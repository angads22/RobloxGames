-- The names above the islands while you're at sea. Pick an island on the map and its name turns gold and shows you the way, also when it's behind you.
local N = {goal = nil} -- goal: the island you picked on the map
local UI = require(script.Parent:WaitForChild("PuddleUI"))
local U, U2, V2, V, FLAT = UDim2.fromOffset, UDim2.new, Vector2.new, Vector3.new, Vector3.new(1, 0, 1)
local STEEP = math.tan(math.rad(13)) -- a name never floats higher above the horizon than this, or you'd have to look up at a mountain to read it
local NEAR, GONE = 150, 70 -- studs off the coast: a name begins to fade / is gone. PuddleUI writes the big one when you get there
local ROW = 52
local layer = UI.make("Frame", {Name = "IslandNames", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 0, Visible = false}, UI.gui)
local list, show = {}, 0

function N.build(isles)
	for _, i in isles do
		local top = 0
		for _, p in i.top and i.top:GetDescendants() or {} do if p:IsA("BasePart") then top = math.max(top, p.Position.Y + p.Size.Y / 2) end end
		local f = UI.make("Frame", {Name = i.key, BackgroundTransparency = 1, AnchorPoint = V2(0.5, 1), Size = U(420, 50), Visible = false}, layer)
		local e = {isle = i, top = i.top and top + 12 or 400, f = f, wide = 24 + #i.title * 14, lift = 0, shade = -1}
		e.scale = UI.make("UIScale", {}, f)
		e.name = UI.text(f, {Name = "Title", Text = i.title, FontFace = UI.SIGN, TextSize = 28, Size = U2(1, 0, 0, 30)}, 2.5)
		e.note = UI.text(f, {Name = "Note", Position = U(0, 29), Size = U2(1, 0, 0, 20), TextSize = 16}, 2)
		table.insert(list, e)
	end
end
local function smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function free(x, y, w, h, placed) -- does it fit in here?
	for _, p in placed do if math.abs(x - p.x) < (w + p.w) / 2 and math.abs(y - p.y) < (h + p.h) / 2 then return false end end
	return true
end
function N.update(dt, on) -- on: you're at sea
	show = math.clamp(show + (on and dt or -dt) * 2.5, 0, 1)
	layer.Visible = show > 0
	if show == 0 then return end
	local cam = workspace.CurrentCamera
	local eye, view, big = cam.CFrame.Position, cam.ViewportSize, UI.root.UIScale.Scale
	for _, e in list do e.d = ((e.isle.at - eye) * FLAT).Magnitude end
	table.sort(list, function(a, b) return a.d < b.d end) -- the nearest one gets its place first
	local placed, low, high = {}, 70 * big, view.Y * 0.62
	for _, e in list do
		local i, off = e.isle, e.d - e.isle.r
		local want = N.goal == i
		local at = V(i.at.X, math.min(e.top, eye.Y + e.d * STEEP), i.at.Z)
		local p = cam:WorldToViewportPoint(at)
		local s = big * math.clamp(1.15 - e.d / 3400, 0.66, 1)
		local w, h = e.wide * s, ROW * s
		local x, seen = p.X, p.Z > 0 and p.X > -w / 2 and p.X < view.X + w / 2
		local side = 0
		if want and not (p.Z > 0 and p.X > w / 2 and p.X < view.X - w / 2) then -- the one you're looking for waits at the edge of the screen
			side = cam.CFrame:PointToObjectSpace(at).X < 0 and -1 or 1
			x, seen = side < 0 and w / 2 + 34 * s or view.X - w / 2 - 34 * s, true
		end
		local clear = show * (want and 1 or smooth((off - GONE) / (NEAR - GONE)))
		if want and off < 20 then N.goal = nil end
		if not seen or clear <= 0.01 then e.f.Visible = false e.lift = 0 continue end
		local wish = math.clamp(p.Z > 0 and p.Y or view.Y * 0.3, low + h, high)
		local y = wish
		for k = 1, 8 do -- names never cover each other: a row higher, a row lower, two rows higher ...
			if free(x, y, w, h, placed) then break end
			local try = wish + (k % 2 == 1 and -1 or 1) * math.ceil(k / 2) * h
			if try >= low + h and try <= high then y = try end
		end
		table.insert(placed, {x = x, y = y, w = w, h = h})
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
