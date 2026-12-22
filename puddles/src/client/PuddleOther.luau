-- The other worlds behind the water: where they are, how they look, which water leads where, and how you fly in the sky.
-- The places themselves are built by ServerStorage.WorldOther. PuddleCore decides when you travel.
local O = {places = {}, ways = {}, chests = {}}
local V, A, rgb = Vector3.new, CFrame.Angles, Color3.fromRGB
local World = require(script.Parent:WaitForChild("PuddleWorld"))
local Portal = require(script.Parent:WaitForChild("PuddlePortal"))
local root = workspace:WaitForChild("Worlds")
local flat = V(1, 0, 1)

---------------------------------------------------------------- how each world looks. clock = time of day, tint = colour over everything
O.LOOK = {
	Sky = {air = {dens = 0.3, haze = 2.4, col = rgb(255, 214, 198), decay = rgb(238, 150, 160), expo = 0.08, amb = rgb(168, 140, 160), tint = rgb(255, 242, 236), clock = 17.1}},
	Bath = {air = {dens = 0.2, haze = 0.8, col = rgb(226, 244, 246), decay = rgb(170, 214, 218), expo = 0.1, amb = rgb(176, 186, 190), tint = rgb(255, 252, 246), clock = 11},
		under = {dens = 0.34, haze = 2, col = rgb(150, 222, 232), decay = rgb(86, 176, 200), expo = 0.14, amb = rgb(168, 200, 206), tint = rgb(226, 250, 252), clock = 11, wet = true}},
	Glow = {air = {dens = 0.32, haze = 1.6, col = rgb(56, 74, 138), decay = rgb(28, 34, 82), expo = 0.3, amb = rgb(84, 92, 146), tint = rgb(226, 236, 255), clock = 0.4},
		under = {dens = 0.42, haze = 2.4, col = rgb(30, 92, 142), decay = rgb(16, 40, 92), expo = 0.3, amb = rgb(84, 128, 168), tint = rgb(206, 236, 255), clock = 0.4, wet = true}},
}
-- the thin tone behind everything you hear there: {loop, how loud, pitch}
O.HUM = {Sky = {"sea", 0.4, 0.7}, Bath = {"rain", 0.1, 0.9}, Glow = {"rain", 0.62, 0.72}}

---------------------------------------------------------------- read the places
local function way(p) -- a piece of water you can go through
	local kind = p:GetAttribute("Kind")
	return {to = p:GetAttribute("To"), kind = kind, r = p:GetAttribute("R"), at = p.Position, cf = p.CFrame, half = p.Size / 2, part = p, disc = kind == "well" and 3.4 or kind == "pond" and 7.8 or (kind == "barrel" or kind == "bucket") and 1.38 or nil}
end
local movers = {}
for _, f in root:GetChildren() do
	local p = {key = f.Name, title = f:GetAttribute("Title"), note = f:GetAttribute("Note"), center = f:GetAttribute("Center"), drop = f:GetAttribute("Drop"), bottom = f:GetAttribute("Bottom"),
		level = f:GetAttribute("Level"), air = f:GetAttribute("Air") == true, look = O.LOOK[f.Name], folder = f, ways = {}, lifts = {}}
	p.den = {key = f.Name, min = f:GetAttribute("DenMin"), max = f:GetAttribute("DenMax")}
	movers[p.key] = {}
	for _, d in f:GetDescendants() do
		local n = d.Name
		if n == "Way" then table.insert(p.ways, way(d))
		elseif n == "Lift" then table.insert(p.lifts, {at = d.Position, r = d:GetAttribute("R"), top = d:GetAttribute("Top")})
		elseif n == "ChestSpot" then World.hide(d.Position, Vector3.yAxis, d:GetAttribute("Worth"))
		elseif n == "LiftRing" or n == "Rise" then table.insert(movers[p.key], {p = d, kind = n, cf = d.CFrame, y = d.Position.Y, low = d:GetAttribute("Low"), top = d:GetAttribute("Top"), v = n == "Rise" and 30 + #movers[p.key] % 5 * 5 or 13})
		elseif n == "Bubble" or n == "Fly" or n == "Swirl" or n == "Curtain" then table.insert(movers[p.key], {p = d, kind = n, cf = d.CFrame, own = #movers[p.key] * 1.7}) end
	end
	O.places[p.key] = p
end
local curtains = {} -- the falls out on the islands
for _, i in World.isles do
	for _, d in i.top:GetDescendants() do
		if d.Name == "Way" then
			local w = way(d)
			w.isle = i
			table.insert(O.ways, w)
		elseif d.Name == "Curtain" and d.Parent:GetAttribute("IsWay") then table.insert(curtains, {p = d, cf = d.CFrame, at = d.Position, own = #curtains}) end
	end
end
-- a blue hole is a world of its own: the shaft under it
function O.hole(h)
	if not h.place then
		local rim = -300
		for k = 0, 7 do
			local at = World.floor(h.at.X + math.cos(k * 0.785) * (h.r + 44), h.at.Z + math.sin(k * 0.785) * (h.r + 44))
			if at then rim = math.max(rim, at.Y) end
		end
		h.place = {key = "Hole", title = "The Deep Blue", note = "Dark and deep. Swim back up when you've seen enough", center = h.at, drop = V(h.at.X, rim - 16, h.at.Z), level = 0, den = h.den, ways = {}, lifts = {}, deep = true, rim = rim + 10, r = h.r + 40}
	end
	return h.place
end

-- are you in this water?
function O.inside(w, pos)
	if w.kind == "fall" or w.kind == "tank" then
		local q = w.cf:PointToObjectSpace(pos)
		if w.kind == "tank" then return math.abs(q.X) < w.half.X and math.abs(q.Z) < w.half.Z and q.Y > -1 and q.Y < 4.4 end
		return math.abs(q.X) < w.half.X and math.abs(q.Y) < w.half.Y and math.abs(q.Z) < w.half.Z + 0.6
	end
	local h = pos.Y - w.at.Y
	if ((pos - w.at) * flat).Magnitude > w.r then return false end
	if w.kind == "drain" then return math.abs(h) < 9 end
	return h > -2 and h < 4.3
end
function O.close(pos) for _, w in O.ways do if ((pos - w.at) * flat).Magnitude < w.r + 3 and math.abs(pos.Y - w.at.Y) < 14 then return true end end return false end

---------------------------------------------------------------- flying: your umbrella holds you, warm air lifts you
O.FALL, O.SPEED, O.LIFT = 13, 36, 44
local free = 0 -- how long you've been in the air
-- ground = how far down the ground is. Returns "glide", "lift" or nil
function O.fly(dt, p, hrp, hum, dir, grounded, ground)
	free = grounded and 0 or free + dt
	local pos, v = hrp.Position, hrp.AssemblyLinearVelocity
	local hold = workspace.Gravity * dt -- what gravity takes off again before the next frame. Without it you sink more than twice as fast as FALL
	for _, l in p.lifts do
		if ((pos - l.at) * flat).Magnitude < l.r and pos.Y > l.at.Y - 26 and pos.Y < l.top then
			local up = math.min(O.LIFT, (l.top - pos.Y) * 2 + 8)
			hrp.AssemblyLinearVelocity = V(v.X, v.Y + (up - v.Y) * math.min(1, dt * 5) + hold, v.Z)
			return "lift"
		end
	end
	if grounded or free < 0.12 or v.Y > -4 then return nil end
	if ground > 95 and v.Y > -90 and pos.Y > p.center.Y + 60 then return "drop" end -- the first long fall out of the sea
	local goal = dir.Magnitude > 0.05 and dir.Unit * O.SPEED or Vector3.zero
	local side = (v * flat):Lerp(goal, math.min(1, dt * 2.6))
	hrp.AssemblyLinearVelocity = V(side.X, v.Y + (-O.FALL - v.Y) * math.min(1, dt * 6) + hold, side.Z)
	return "glide"
end

---------------------------------------------------------------- everything that moves, and the see-through water in barrels and wells
local windows, tick = {}, 0
local BATH = O.places.Bath
local shown = "all"
function O.show(place) -- only the world you're in is really there. From the islands you'd see the others as pale boxes in the sky
	if place == shown then return end
	shown = place
	for _, p in O.places do p.folder.Parent = p == place and root or nil end
end
function O.update(dt, now, place, eye, char, extra)
	tick += 1
	O.show(place)
	if place and movers[place.key] then
		for _, m in movers[place.key] do
			local p = m.p
			if m.kind == "Rise" or m.kind == "LiftRing" then
				m.y += m.v * dt
				if m.y > m.top then m.y = m.low end
				local k = (m.y - m.low) / (m.top - m.low)
				p.CFrame = m.cf.Rotation + V(m.cf.X, m.y, m.cf.Z)
				if m.kind == "LiftRing" then p.CFrame *= A(0, now * 0.8, 0) p.Transparency = 1 - 0.32 * math.sin(k * math.pi) end
			elseif m.kind == "Bubble" then
				local y = (m.cf.Y - place.center.Y + 68 + now * (3 + m.own % 4)) % 150 - 68
				p.CFrame = CFrame.new(m.cf.X + math.sin(now * 0.7 + m.own) * 3, place.center.Y + y, m.cf.Z + math.cos(now * 0.5 + m.own) * 3)
			elseif m.kind == "Fly" then
				local t = now * 0.35 + m.own
				p.CFrame = m.cf * CFrame.new(math.sin(t) * 9, math.sin(t * 1.7) * 4, math.cos(t * 0.8) * 9)
				p.Transparency = 0.25 + 0.5 * math.sin(now * 2 + m.own) ^ 2
			elseif m.kind == "Swirl" then p.CFrame = m.cf * A(0, now * (1 + m.own % 2), 0)
			else p.CFrame = m.cf * CFrame.new(0, 0, math.sin(now * 2.2 + m.own) * 0.18) end
		end
	elseif not place and tick % 2 == 0 then
		for _, c in curtains do if (c.at - eye).Magnitude < 160 then c.p.CFrame = c.cf * CFrame.new(math.sin(now * 3 + c.own) * 0.07, 0, math.sin(now * 2.3 + c.own * 2) * 0.14) end end
	end
	for _, w in place and place.ways or O.ways do
		if w.disc then
			local d = (w.at - eye).Magnitude
			if d < 46 and not windows[w] then
				local see = w.to == "Bath" and BATH
				local at = w.at + V(0, 0.14, 0)
				windows[w] = Portal.new({part = {Position = at}, side = 1, content = see and {see.folder} or {}, offset = see and see.center + V(-36, 46, 4) - at or V(0, -400, 0),
					water = see and rgb(84, 190, 214) or rgb(92, 176, 214), ambient = rgb(190, 200, 204), light = V(-0.5, -1, -0.35)})
				if char then windows[w]:setMe(char, extra) end
			elseif d > 90 and windows[w] then windows[w]:destroy() windows[w] = nil end
			if windows[w] then windows[w]:update(dt, now, eye, w.disc, 0.22, false, d < 24, nil) end
		end
	end
	for w, p in windows do if ((w.at - eye) * flat).Magnitude > 300 then p:destroy() windows[w] = nil end end
end
function O.dressed(char, extra) for _, p in windows do p:setMe(char, extra) end end -- your reflection has new clothes
function O.splash(w) if windows[w] then windows[w]:burst() end end
return O
