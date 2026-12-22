-- Keeps the island alive: gusts through the leaves, loose leaves, chunky clouds, gulls, flickering lanterns.
local Wind = {}
local V, rgb, A = Vector3.new, Color3.fromRGB, CFrame.Angles
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Living", workspace
local function chunk(class, size, color)
	local p = Instance.new(class)
	p.Size, p.Color, p.Material = size, color, Enum.Material.SmoothPlastic
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end

---------------------------------------------------------------- foliage + lanterns
local sets = {street = {}, below = {}}
local lamps, trees = {}, {}
local function watch(side, root)
	local list, known = sets[side], {}
	local function add(p)
		if known[p] or not p:IsA("BasePart") then return end
		local h = p:GetAttribute("Hinge")
		if (p.Name == "Leaf" or p.Name == "Spin") and h then
			known[p] = true
			table.insert(list, {p = p, h = CFrame.new(h), rel = CFrame.new(-h) * p.CFrame, amp = p:GetAttribute("Sway") or 0.05, at = h.X * 0.055 + h.Z * 0.03, own = rng:NextNumber(0, 6), spin = p.Name == "Spin", fine = p.Parent:GetAttribute("Fine")})
			if side == "street" and p.Parent.Name:match("^Tree") then table.insert(trees, p) end
		elseif p.Name == "Lantern" then
			known[p] = true
			table.insert(lamps, {p = p, light = p:FindFirstChildOfClass("PointLight"), color = p.Color, own = rng:NextNumber(0, 50)})
		end
	end
	for _, d in root:GetDescendants() do add(d) end
	root.DescendantAdded:Connect(function(d) task.defer(add, d) end)
	root.DescendantRemoving:Connect(function(d)
		if not known[d] then return end
		known[d] = nil
		for i, e in list do if e.p == d then table.remove(list, i) break end end
		for i, e in lamps do if e.p == d then table.remove(lamps, i) break end end
		local i = table.find(trees, d)
		if i then table.remove(trees, i) end
	end)
end
function Wind.start(street, below)
	watch("street", street)
	watch("below", below)
end
-- the far islands: same gusts, but only while you're close enough to see them
local far = {}
function Wind.isle(top, under, at, r)
	local e = {at = at, r = r, up = {}, down = {}}
	for list, root in {[e.up] = top, [e.down] = under} do
		for _, p in root:GetDescendants() do
			local h = p:IsA("BasePart") and p:GetAttribute("Hinge")
			if p.Name == "Leaf" and h then
				table.insert(list, {p = p, h = CFrame.new(h), rel = CFrame.new(-h) * p.CFrame, amp = p:GetAttribute("Sway") or 0.05, at = h.X * 0.055 + h.Z * 0.03, own = rng:NextNumber(0, 6)})
			elseif p.Name == "Lantern" then
				table.insert(lamps, {p = p, light = p:FindFirstChildOfClass("PointLight"), color = p.Color, own = rng:NextNumber(0, 50)})
			end
		end
	end
	table.insert(far, e)
end
local parts, frames = {}, {}
local function sway(list, t, power, calm, skipFine)
	for _, e in list do
		if skipFine and e.fine or not e.p.Parent then continue end
		local m
		if e.spin then
			m = A(math.sin(t * 0.4) * 0.04, t * 0.1, math.cos(t * 0.3) * 0.04)
		else
			-- a gust rolls across the island, each clump flutters on top of it
			local w = t * (calm and 0.35 or 0.5) - e.at
			local gust = 0.5 + 0.5 * math.sin(w) + 0.35 * math.sin(w * 0.37 + 1)
			local f = t * (calm and 0.55 or 1.05) + e.own
			local k = e.amp * power * 0.7
			m = A(k * (0.45 * math.sin(f) + 0.3 * math.sin(f * 1.7)), k * 0.7 * math.sin(f * 0.6), -k * (gust + 0.35 * math.sin(f * 1.23)))
		end
		table.insert(parts, e.p)
		table.insert(frames, e.h * m * e.rel)
	end
end

---------------------------------------------------------------- loose leaves
local loose = {}
for i = 1, 16 do loose[i] = {p = chunk("Part", V(0.55, 0.06, 0.38), rgb(200, 90, 80)), life = 0} loose[i].p.CFrame = CFrame.new(0, 5000, 0) end

---------------------------------------------------------------- clouds
local clouds = {}
local SPAN = 1500 -- clouds live on a big tile that repeats around you, so there's always sky
for i = 1, 15 do
	local c = {x = (i % 4 + rng:NextNumber(0.1, 0.9)) * SPAN / 4, z = (i // 4 + rng:NextNumber(0.1, 0.9)) * SPAN / 4, turn = rng:NextNumber(-0.5, 0.5), y = rng:NextNumber(120, 195), bits = {}}
	for k = 1, rng:NextInteger(4, 6) do
		local p = chunk("Part", V(rng:NextNumber(26, 52), rng:NextNumber(9, 17), rng:NextNumber(20, 36)), rgb(248, 250, 253))
		c.bits[k] = {p = p, rel = CFrame.new((k - 3) * 17 + rng:NextNumber(-5, 5), rng:NextNumber(-4, 6), rng:NextNumber(-10, 10)) * A(0, rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.06, 0.06)), own = rng:NextNumber(0, 6)}
	end
	clouds[i] = c
end

---------------------------------------------------------------- gulls
local gulls = {}
for i = 1, 5 do
	local g = {r = rng:NextNumber(38, 85), y = rng:NextNumber(46, 74), own = rng:NextNumber(0, 6), v = rng:NextNumber(0.07, 0.12), cx = rng:NextNumber(-20, 20), cz = rng:NextNumber(-20, 20)}
	g.body, g.head = chunk("Part", V(0.7, 0.6, 2.2), rgb(246, 246, 246)), chunk("Part", V(0.3, 0.25, 0.6), rgb(240, 170, 70))
	g.l, g.rw = chunk("Part", V(2.6, 0.12, 0.9), rgb(228, 232, 238)), chunk("Part", V(2.6, 0.12, 0.9), rgb(228, 232, 238))
	gulls[i] = g
end

---------------------------------------------------------------- little schools that drift around the reef
local minnows = {}
function Wind.school(template)
	for s = 1, 3 do
		local tint = ({rgb(250, 206, 120), rgb(150, 220, 236), rgb(244, 150, 160)})[s]
		for _ = 1, 9 do
			local p = template:Clone()
			p.CastShadow, p.Parent = false, folder
			if p:IsA("PartOperation") then p.UsePartColor, p.Color = true, tint end
			table.insert(minnows, {p = p, s = s, off = V(rng:NextNumber(-4, 4), rng:NextNumber(-2, 2), rng:NextNumber(-4, 4)), own = rng:NextNumber(0, 6)})
		end
	end
end
local function schoolAt(s, t)
	local a = t * (0.05 + s * 0.012) + s * 2.1
	return V(math.cos(a) * (34 + s * 9) - 6, s * 5 + math.sin(t * 0.21 + s) * 5, math.sin(a * 1.3) * (28 + s * 6))
end
Wind.den, Wind.hub = V(0, -152, 0), V(0, 0, 0) -- where the little schools and the gulls hang around

local tick = 0
local drift = 0
function Wind.update(dt, now, wet, below, eye, pocket)
	tick += 1
	table.clear(parts)
	table.clear(frames)
	local power = 1 + wet * 0.35
	local atHome = V(eye.X, 0, eye.Z).Magnitude < 330
	for _, e in far do
		if (V(eye.X, 0, eye.Z) - e.at).Magnitude < e.r + 230 then
			if pocket then sway(e.down, now, 1.3, true)
			else
				sway(e.up, now, power, false)
				if tick % 2 == 0 and (V(eye.X, 0, eye.Z) - e.at).Magnitude < e.r then sway(e.down, now, power, false) end
			end
		end
	end
	if below then
		if pocket and atHome then sway(sets.below, now, 1.3, true) end
		for _, m in minnows do
			local wob = V(math.sin(now * 0.7 + m.own), math.sin(now * 0.9 + m.own * 2) * 0.5, math.cos(now * 0.6 + m.own))
			local at, ahead = schoolAt(m.s, now), schoolAt(m.s, now + 0.6)
			local d = ahead - at
			table.insert(parts, m.p)
			table.insert(frames, CFrame.lookAlong(Wind.den + at + m.off + wob, d.Magnitude > 0.01 and d.Unit or V(1, 0, 0)) * A(0, math.sin(now * 5 + m.own) * 0.18, 0))
		end
	elseif atHome then
		sway(sets.street, now, power, false)
		if tick % 2 == 0 and V(eye.X, 0, eye.Z).Magnitude < 90 then sway(sets.below, now, power, false, true) end -- only seen as reflections up here
	end
	for _, l in lamps do
		if (l.p.Position - eye).Magnitude > 300 then continue end
		local n = math.noise(now * 3.2, l.own) * 0.5 + math.noise(now * 9, l.own + 7) * 0.25
		l.p.Color = l.color:Lerp(rgb(255, 150, 70), math.clamp(0.25 - n, 0, 0.6))
		if l.light then l.light.Brightness = 0.9 + n * 0.8 end
	end
	if not below then
		for _, e in loose do
			if e.life <= 0 and #trees > 0 and atHome and rng:NextNumber() < dt * 0.2 * power then
				local from = trees[rng:NextInteger(1, #trees)]
				e.pos, e.life, e.own = from.Position - V(0, 2, 0), 14, rng:NextNumber(0, 6)
				e.p.Color = from.Color
			end
			if e.life > 0 then
				e.life -= dt
				e.pos += V((1.6 + math.sin(now * 0.8 + e.own)) * power, -1.3 + math.sin(now * 1.4 + e.own) * 0.7, math.cos(now * 0.7 + e.own) * 1.1) * dt
				table.insert(parts, e.p)
				table.insert(frames, e.life > 0 and e.pos.Y > 1 and CFrame.new(e.pos) * A(now * 0.9 + e.own, now * 0.7, math.sin(now * 1.2 + e.own)) or CFrame.new(0, 5000, 0))
				if e.pos.Y <= 1 then e.life = 0 end
			end
		end
		local grey = rgb(250, 252, 254):Lerp(rgb(150, 160, 178), wet)
		drift += dt * 2.2 * power
		for _, c in clouds do
			local x = (c.x + drift - eye.X + SPAN / 2) % SPAN - SPAN / 2 + eye.X
			local z = (c.z + drift * 0.3 - eye.Z + SPAN / 2) % SPAN - SPAN / 2 + eye.Z
			local at = CFrame.new(x, c.y, z) * A(0, c.turn, 0)
			for _, b in c.bits do
				table.insert(parts, b.p)
				table.insert(frames, at * b.rel * CFrame.new(0, math.sin(now * 0.4 + b.own) * 1.5, 0))
				if tick % 20 == 0 then b.p.Color = b.p.Color:Lerp(grey, 0.15) end
			end
		end
		for _, g in gulls do
			local a = now * g.v + g.own
			local at = CFrame.lookAlong(Wind.hub + V(g.cx + math.cos(a) * g.r, g.y + math.sin(now * 0.7 + g.own) * 3, g.cz + math.sin(a) * g.r), V(-math.sin(a), math.sin(now * 0.7 + g.own + 1.5) * 0.12, math.cos(a))) * A(0, 0, -0.3)
			-- flap for a while, then glide
			local f = math.sin(now * 4.6 + g.own) * 0.6 * math.clamp(math.sin(now * 0.5 + g.own) * 2 + 0.6, 0.08, 1) + 0.12
			for p, cf in {[g.body] = at, [g.head] = at * CFrame.new(0, 0.1, -1.35), [g.l] = at * CFrame.new(-0.3, 0.15, 0) * A(0, 0, -f) * CFrame.new(-1.3, 0, 0), [g.rw] = at * CFrame.new(0.3, 0.15, 0) * A(0, 0, f) * CFrame.new(1.3, 0, 0)} do
				table.insert(parts, p)
				table.insert(frames, cf)
			end
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Wind
