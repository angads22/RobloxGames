-- The other worlds behind the water: where they are, how they look, which water leads where, and how you fly in the sky.
-- The places themselves are built by ServerStorage.WorldOther and WorldJungle. PuddleCore decides when you travel.
local O = {places = {}, ways = {}, chests = {}}
local V, A, rgb = Vector3.new, CFrame.Angles, Color3.fromRGB
local World = require(script.Parent:WaitForChild("PuddleWorld"))
local Portal = require(script.Parent:WaitForChild("PuddlePortal"))
local Jungle, Beasts = require(script.Parent:WaitForChild("PuddleJungle")), require(script.Parent:WaitForChild("PuddleBeasts"))
local Map = require(game:GetService("ReplicatedStorage"):WaitForChild("JungleMap"))
local root = workspace:WaitForChild("Worlds")
local flat = V(1, 0, 1)

---------------------------------------------------------------- how each world looks. clock = time of day, tint = colour over everything
-- more = anything else in Lighting or the terrain. PuddleCore puts it back when you leave
local WILD = {
	Lighting = {Brightness = 3.3, OutdoorAmbient = rgb(132, 134, 108), EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.7, ShadowSoftness = 0.35},
	Atmosphere = {Glare = 0.5, Offset = 0.05}, Sky = {SunAngularSize = 5}, SunRays = {Enabled = true, Intensity = 0.14, Spread = 0.85}, Bloom = {Enabled = true, Intensity = 0.55, Size = 30, Threshold = 1.5},
	Grade = {Contrast = 0.1, Saturation = 0.05}, Clouds = {Enabled = true, Cover = 0.6, Density = 0.2, Color = rgb(255, 255, 255)},
	Terrain = {WaterColor = rgb(48, 78, 68), WaterTransparency = 0.7, WaterReflectance = 0.45, WaterWaveSize = 0.05, WaterWaveSpeed = 7},
}
O.LOOK = {
	Sky = {air = {dens = 0.3, haze = 2.4, col = rgb(255, 214, 198), decay = rgb(238, 150, 160), expo = 0.08, amb = rgb(168, 140, 160), tint = rgb(255, 242, 236), clock = 17.1}},
	Bath = {air = {dens = 0.2, haze = 0.8, col = rgb(226, 244, 246), decay = rgb(170, 214, 218), expo = 0.1, amb = rgb(176, 186, 190), tint = rgb(255, 252, 246), clock = 11},
		under = {dens = 0.34, haze = 2, col = rgb(150, 222, 232), decay = rgb(86, 176, 200), expo = 0.14, amb = rgb(168, 200, 206), tint = rgb(226, 250, 252), clock = 11, wet = true}},
	Glow = {air = {dens = 0.32, haze = 1.6, col = rgb(56, 74, 138), decay = rgb(28, 34, 82), expo = 0.3, amb = rgb(84, 92, 146), tint = rgb(226, 236, 255), clock = 0.4},
		under = {dens = 0.42, haze = 2.4, col = rgb(30, 92, 142), decay = rgb(16, 40, 92), expo = 0.3, amb = rgb(84, 128, 168), tint = rgb(206, 236, 255), clock = 0.4, wet = true}},
	Jungle = {air = {dens = 0.31, haze = 2, col = rgb(222, 226, 210), decay = rgb(158, 168, 150), expo = 0.18, amb = rgb(96, 98, 80), tint = rgb(255, 248, 232), clock = 9.3, more = WILD},
		under = {dens = 0.5, haze = 2.6, col = rgb(92, 134, 112), decay = rgb(38, 72, 62), expo = 0.05, amb = rgb(104, 124, 108), tint = rgb(222, 242, 228), clock = 9.3, wet = true, more = WILD}},
}
-- the thin tone behind everything you hear there: {loop, how loud, pitch}
O.HUM = {Sky = {"sea", 0.4, 0.7}, Bath = {"rain", 0.1, 0.9}, Glow = {"rain", 0.62, 0.72}}

---------------------------------------------------------------- read the places
local DISC = {well = 3.2, pond = 6.9, barrel = 1.2, bucket = 1} -- how big the see-through water is. It's square, so its corners have to end under the edge
local function way(p) -- a piece of water you can go through
	local kind = p:GetAttribute("Kind")
	return {to = p:GetAttribute("To"), kind = kind, r = p:GetAttribute("R"), at = p.Position, cf = p.CFrame, half = p.Size / 2, part = p, disc = DISC[kind]}
end
local movers = {}
for _, f in root:GetChildren() do
	local p = {key = f.Name, title = f:GetAttribute("Title"), note = f:GetAttribute("Note"), center = f:GetAttribute("Center"), drop = f:GetAttribute("Drop"), bottom = f:GetAttribute("Bottom"),
		level = f:GetAttribute("Level"), air = f:GetAttribute("Air") == true, wild = f:GetAttribute("Wild") == true, reach = f:GetAttribute("Reach"), face = f:GetAttribute("Face"), look = O.LOOK[f.Name], folder = f, ways = {}, lifts = {}}
	p.den = f:GetAttribute("DenMin") and {key = f.Name, min = f:GetAttribute("DenMin"), max = f:GetAttribute("DenMax")} or nil -- where fish live, if there are any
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

-- how high the water stands where you are. nil: that world has none
function O.level(place, at) return place and (place.wild and Map.level(at) or place.level) end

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
function O.close(pos) -- not a good place to come back to: you'd fall in again
	for _, w in O.places.Jungle.ways do if ((pos - w.at) * flat).Magnitude < w.r + 6 and math.abs(pos.Y - w.at.Y) < 14 then return true end end
	for _, w in O.ways do if ((pos - w.at) * flat).Magnitude < w.r + 3 and math.abs(pos.Y - w.at.Y) < 14 then return true end end
	return false
end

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
-- In a barrel or a well floats the big bath, as small as a toy, with the duck in the middle. Hop in and you're the small one.
-- It goes straight into the window: Portal itself only copies what stands right under the water
local TOY, DEEP = 0.04, 1.75 -- how small, and how far under the water
local SHOWN = {Tub = true, Duck = true, Beak = true, Eye = true, Foam = true, Soap = true, Sponge = true}
local function toyBath(view, at)
	local mid = BATH.center + V(-42, 0, -6)
	for _, p in BATH.folder:GetChildren() do
		if SHOWN[p.Name] and p:IsA("BasePart") and (p.Name ~= "Foam" or p.Size.X > 12.5) then
			local c = p:Clone()
			c:ClearAllChildren()
			c.Size = p.Size * TOY
			c.CFrame = p.CFrame.Rotation + at + (p.Position - mid) * TOY
			c.Parent = view
		end
	end
	local water = Instance.new("Part") -- the real water is terrain, that can't be copied
	water.Name, water.Material, water.Color, water.Size = "Water", Enum.Material.SmoothPlastic, rgb(58, 146, 206), V(300, 2, 184) * TOY
	water.CFrame = CFrame.new(at + (BATH.center - V(0, 1, 0) - mid) * TOY)
	water.Parent = view
end
-- The jungle is different: it lies in the same sea as home, so you can sail there. Everything on it wakes up when you come near, whichever way you come
local ISLE, peek = O.places.Jungle, nil -- peek: until when the pictures of the forest are being unpacked
function O.coast(pos) return Map.coast(pos.X - Map.AT.X, pos.Z - Map.AT.Z) end -- how far inland you are there, negative = out at sea
-- how much of the jungle's light there is where you look from: 0 = out at sea, 1 = off the beach, 2 = inland. Only between 1 and 2 the sea takes the colour of its rivers
function O.near(eye)
	local d = O.coast(eye)
	return Map.smooth(-430, -60, d) + Map.smooth(-30, 120, d)
end
local function tend(d, from, now) -- d: see O.coast. from: the forest starts to grow around here
	local far = Jungle.Q.from
	if d > -far - 80 then -- the home island stays free of it, whatever you chose
		if ISLE.folder.Parent ~= root then ISLE.folder.Parent = root end
	elseif d < -far - 180 and ISLE.folder.Parent then ISLE.folder.Parent = nil end
	if not Jungle.awake() then
		if d > -far then
			Jungle.warm()
			Jungle.start(from)
			peek = now and now + 14 or nil
		end
	elseif d < -far - 110 then Jungle.stop() end
	if d > -420 then Beasts.start(ISLE) elseif d < -640 then Beasts.stop() end
end
local shown = "all"
function O.show(place) -- only the world you're in is really there. From the islands you'd see the others as pale boxes in the sky
	if place == shown then return end
	shown = place
	for _, p in O.places do if not p.wild then p.folder.Parent = p == place and root or nil end end
	if place and place.wild then tend(1, place.drop) end -- you're about to stand in the middle of it
end
function O.stands() return Jungle.stands() end
function O.update(dt, now, place, eye, char, extra)
	tick += 1
	O.show(place)
	if ISLE then
		local d = place and not place.wild and -1e9 or O.coast(eye)
		tend(d, eye, now)
		local pos = char and char.PrimaryPart and char.PrimaryPart.Position or eye
		Jungle.update(dt, now, eye, pos, O.behind and 0.025 or d < 0 and 0.003 or nil) -- at sea there's time, and the boat shouldn't stutter
		Beasts.update(dt, now, eye, pos)
		if peek and (O.behind or now > peek or not Jungle.awake()) then peek = nil Jungle.reveal()
		elseif peek then Jungle.prepare(workspace.CurrentCamera.CFrame, true) end -- coming by boat there's no curtain: the same trick, too small to see
	end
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
		if w.to == "Jungle" and tick % 30 == 0 and (w.at - eye).Magnitude < 45 then Jungle.warm() end -- not for everybody: it's a lot to fetch
		if w.disc then
			local d = (w.at - eye).Magnitude
			if d < 46 and not windows[w] then
				local see = w.to == "Bath" and BATH
				local at = w.at + V(0, 0.14, 0)
				windows[w] = Portal.new({part = {Position = at}, side = 1, content = {}, offset = V(0, -400, 0),
					water = see and rgb(120, 204, 226) or rgb(92, 176, 214), ambient = rgb(190, 200, 204), light = V(-0.5, -1, -0.35)})
				if see then
					toyBath(windows[w].view, at - V(0, 400 + DEEP, 0))
					windows[w].gui.PixelsPerStud = 50 -- it's small, so it needs to be finer than a puddle
				end
				if char then windows[w]:setMe(char, extra) end
			elseif d > 90 and windows[w] then windows[w]:destroy() windows[w] = nil end
			if windows[w] then
				local from = eye
				if w.to == "Bath" then -- from where you usually stand you'd only see the wall in there. So look in a bit more from above
					local off = (eye - w.at) * flat
					from = eye - off * (1 - math.min(1, math.max(eye.Y - w.at.Y, 0) * 1.1 / math.max(off.Magnitude, 0.01), 7 * w.disc / math.max(off.Magnitude, 0.01)))
				end
				windows[w]:update(dt, now, from, w.disc, 0.22, false, d < 24, nil)
			end
		end
	end
	for w, p in windows do if ((w.at - eye) * flat).Magnitude > 300 then p:destroy() windows[w] = nil end end
end
-- while the curtain is up in front of the jungle: prepare says when everything stands. behind = nobody sees it, so it may take longer per frame
O.behind, O.prepare, O.reveal = false, Jungle.prepare, Jungle.reveal
function O.dressed(char, extra) for _, p in windows do p:setMe(char, extra) end end -- your reflection has new clothes
function O.splash(w) if windows[w] then windows[w]:burst() end end
return O
