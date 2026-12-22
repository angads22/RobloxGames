-- The animals of the jungle: where they live, how they walk, what they do when you come close, and everything you hear there.
-- Only while you're there, and only on your own screen: PuddleOther starts and stops it.
-- The models are in ReplicatedStorage.JungleKit. They were made for this game in Blender (puddles/models/animals.py), and each one has bones.
local B = {}
local RS = game:GetService("ReplicatedStorage")
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI, sin, cos, abs, min, max, clamp, sqrt, atan2, noise = math.pi, math.sin, math.cos, math.abs, math.min, math.max, math.clamp, math.sqrt, math.atan2, math.noise
local Map = require(RS:WaitForChild("JungleMap"))
local Plants = require(script.Parent:WaitForChild("PuddleJungle"))
local AT, FLAT = Map.AT, V(1, 0, 1)
local rng = Random.new()

---------------------------------------------------------------- who they are
-- hip = how high the legs start, swing = how far a leg goes (radians), lift = how much it bends, half = from the middle to the feet in front, wide = how much room it needs,
-- walk / run = studs per second, turn = radians per second, near = close enough to where it was going, dry = this far from the water, float = how deep it lies in the water, down = how low it gets to rest
local KIND = {
	capybara = {hip = 1.1, swing = 0.42, lift = 0.8, half = 0.95, wide = 1.3, walk = 2.4, run = 9, turn = 1.9, near = 1.2, dry = 0.4, float = 1.5, down = 0.62, look = 20, head = 1.9},
	jaguar = {hip = 1.6, swing = 0.5, lift = 0.9, half = 1.05, wide = 1.3, walk = 4, run = 25, turn = 2.6, near = 1.6, dry = 2, float = 1.9, down = 1.12, look = 70, head = 2.3, cat = true},
	elephant = {hip = 5.2, swing = 0.3, lift = 0.5, half = 2.4, wide = 5, walk = 4.4, run = 9, turn = 0.55, near = 4, dry = 1, float = 5.5, down = 0, look = 75, head = 7},
	crocodile = {hip = 0.7, swing = 0.55, lift = 0.35, half = 1.6, wide = 2.6, walk = 2.6, run = 13, turn = 1.3, near = 2.5, dry = 0, float = 1.05, down = 0.3, look = 34, head = 0.8, low = true},
}
-- where they live: x and z from the middle of the island, r = how far they wander, s = size
local HOMES = {
	{"elephant", x = 326, z = -58, r = 44, s = 1}, {"elephant", x = 338, z = -44, r = 44, s = 0.88}, {"elephant", x = 331, z = -52, r = 38, s = 0.5},
	{"capybara", x = 2, z = 276, r = 15, s = 1.1}, {"capybara", x = -8, z = 280, r = 15, s = 1}, {"capybara", x = 8, z = 272, r = 12, s = 1.05}, {"capybara", x = 0, z = 279, r = 11, s = 0.6},
	{"capybara", x = 304, z = 34, r = 13, s = 1.1}, {"capybara", x = 312, z = 36, r = 13, s = 0.95}, {"capybara", x = -58, z = 289, r = 12, s = 1.05}, {"capybara", x = -66, z = 291, r = 12, s = 0.65},
	{"jaguar", x = 28, z = 4, s = 1.25, turn = -0.5, rock = true}, {"jaguar", x = -104, z = -63, s = 1.2, turn = -2.2, rock = true},
	{"crocodile", x = -188, z = 247, s = 1, turn = -2.4, bank = true}, {"crocodile", x = -155, z = 180, s = 0.85, turn = 2.2, bank = true},
	{"crocodile", x = -196, z = 206, s = 1.1, pool = "Swamp"}, {"crocodile", x = -180, z = 200, s = 0.8, pool = "Swamp"}, {"crocodile", x = -120, z = 226, s = 1.05, pool = "Mirror"},
}
-- parrots flying rounds: x, y, z = the middle, r = how wide, n = how many
local FLOCKS = {{x = -40, y = 76, z = -92, r = 50, n = 4, own = 0}, {x = 26, y = 58, z = 246, r = 76, n = 3, own = 2.6}, {x = 250, y = 72, z = -10, r = 84, n = 3, own = 4.4}}
local FLIES = 26 -- butterflies around you

---------------------------------------------------------------- what you hear. All from the Pro Sound Effects library on Roblox (free to use inside Roblox)
local VOICE = { -- {sound, how loud}, far = how far away you can hear it
	trumpet = {{9114300947, 0.6}, {9114300941, 0.6}, far = 420}, growl = {{9120038597, 0.9}, far = 170}, hiss = {{9120044133, 0.6}, far = 110},
	squawk = {{9116332677, 0.7}, {9116333071, 0.7}, {9116333217, 0.7}, {9116332674, 0.7}, {9116332483, 0.7}, far = 260},
}
local LOOP = {birds = {9112803021, 0.5}, frogs = {9113048424, 0.5}, stream = {9119646356, 0.5}, sea = {9112829678, 2}} -- all around you. How loud depends on where you are
local ROAR, FIRE = {{9120550276, 1}, {9120550467, 1}}, {150367086, 0.5} -- the falls (big, small) and the campfire
local group, loops, heardAt = nil, {}, 0
local function sound(id, parent, volume, far)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume, s.SoundGroup, s.Parent = "rbxassetid://" .. id, volume, group, parent
	if far then s.RollOffMode, s.RollOffMinDistance, s.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, far * 0.07, far end
	return s
end
local function say(p, what, pitch)
	local v = VOICE[what]
	local take = v[rng:NextInteger(1, #v)]
	local s = p:FindFirstChild(what .. take[1]) or sound(take[1], p, take[2], v.far)
	s.Name, s.PlaybackSpeed = what .. take[1], (pitch or 1) * rng:NextNumber(0.94, 1.06)
	s:Play()
end

---------------------------------------------------------------- making them
local folder, solid, touch
local beasts, birds, flies, todo = {}, {}, {}, {}
local function make(name, s) -- only a model can change the size of the bones too
	local m, p = Instance.new("Model"), RS.JungleKit[name]:Clone()
	p.Parent, m.PrimaryPart = m, p
	if s ~= 1 then m:ScaleTo(s) end
	local b = {}
	for _, d in p:GetDescendants() do if d:IsA("Bone") then b[d.Name] = d end end
	p.Parent = folder
	m:Destroy()
	return p, b, p.PivotOffset:Inverse()
end
local function floor(x, z, from) -- how high the ground is there, or a rock on it
	local hit = workspace:Raycast(V(AT.X + x, from and from + 7 or AT.Y + 400, AT.Z + z), V(0, from and -24 or -420, 0), solid)
	return hit and hit.Position.Y
end
local function born(h)
	local k = KIND[h[1]]
	local p, b, off = make(h[1], h.s)
	local y = floor(h.x, h.z) or AT.Y + 12
	local a = {p = p, b = b, off = off, k = k, h = h, s = h.s, x = h.x, z = h.z, tx = h.x, tz = h.z, y = y, yaw = h.turn or rng:NextNumber(-PI, PI), pitch = 0, v = 0, goal = 0, step = rng:NextNumber(), own = rng:NextNumber() * 9, mode = "stand", till = 0,
		lie = 0, eat = 0, ears = 0, jaw = 0, trunk = {0, 0, 0, 0}, hx = 0, hy = 0, castAt = 0, gy = y, gp = 0, seen = -99}
	if h.rock or h.bank then a.mode, a.lie = "lie", 1 elseif h.pool then a.mode = "swim" end
	p.CanCollide = not h.pool and h[1] ~= "jaguar" -- you can stand on a capybara. It doesn't mind
	table.insert(beasts, a)
end
local function hatch(f, i)
	local p, b, off = make((i + #birds) % 2 == 0 and "macaw" or "macaw2", rng:NextNumber(0.95, 1.15))
	table.insert(birds, {p = p, b = b, off = off, f = f, lag = i * 0.15 + rng:NextNumber() * 0.05, side = (i % 2 * 2 - 1) * (2 + i * 1.5), up = rng:NextNumber(-2, 2.5), own = rng:NextNumber() * 9, beat = 0})
end
local function flutter(i)
	local p, b, off = make(i % 2 == 0 and "morpho" or "monarch", rng:NextNumber(0.6, 0.95))
	table.insert(flies, {p = p, b = b, off = off, own = rng:NextNumber() * 9, vel = Vector3.zero, till = 0})
end

---------------------------------------------------------------- moving about
local function bend(b, x, y, z) if b then b.Transform = A(x, y or 0, z or 0) end end -- x = up in front, y = lean, z = to the left
local function ease(v, goal, k) return v + (goal - v) * min(1, k) end
local function turnTo(a, x, z, dt, much)
	local off = (atan2(a.x - x, a.z - z) - a.yaw + PI) % (2 * PI) - PI
	local most = a.k.turn * (much or 1) * dt
	a.yaw += clamp(off, -most, most)
	return off
end
local function go(a, dt, speed) -- towards (tx, tz). true: it's there
	local dx, dz = a.tx - a.x, a.tz - a.z
	if dx * dx + dz * dz < (a.k.near * max(a.s, 0.7)) ^ 2 then return true end
	if a.mode == "walk" or a.mode == "swim" then -- somebody's in the way: far enough
		for _, o in beasts do
			local ox, oz, room = o.x - a.x, o.z - a.z, (a.k.wide * a.s + o.k.wide * o.s) * 0.95
			if o ~= a and ox * ox + oz * oz < room * room and ox * dx + oz * dz > 0 then return true end
		end
	end
	local off = turnTo(a, a.tx, a.tz, dt, speed > a.k.walk * 1.5 and 2 or 1)
	a.goal = speed * clamp(1.15 - abs(off) * 0.85, 0.1, 1)
end
local function fits(a, x, z) -- can it walk there in a straight line?
	local k = a.k
	local ux, uz = x - a.x, z - a.z
	local long = ux * ux + uz * uz + 0.01
	for _, o in beasts do -- not through the others, and not to where one of them is going
		if o ~= a then
			local room = (k.wide * a.s + o.k.wide * o.s) * 1.3
			local t = clamp(((o.x - a.x) * ux + (o.z - a.z) * uz) / long, 0, 1)
			if t > 0 and (o.x - a.x - ux * t) ^ 2 + (o.z - a.z - uz * t) ^ 2 < room * room or (o.tx - x) ^ 2 + (o.tz - z) ^ 2 < room * room then return false end
		end
	end
	local h, near, water, _, coast = Map.ground(x, z)
	if a.h.pool then return water ~= nil and water.name == a.h.pool and near < -9 end
	if near < k.dry or coast < 50 then return false end
	local from, to = V(a.x, 0, a.z), V(x, 0, z)
	if not Plants.clear(AT + from, AT + to, k.wide * a.s) then return false end
	local last
	for i = 0, 4 do
		local p = from:Lerp(to, i / 4)
		local g, wet = Map.ground(p.X, p.Z)
		if wet < min(k.dry, 1) or last and abs(g - last) > (to - from).Magnitude * 0.2 then return false end
		last = g
		if i > 0 and #workspace:GetPartBoundsInRadius(AT + V(p.X, g + k.hip * a.s + 0.6, p.Z), k.wide * a.s * 0.8, touch) > 0 then return false end
	end
	return true
end
local function pick(a, x, z, r0, r1, tries)
	for _ = 1, tries or 5 do
		local t, r = rng:NextNumber() * 2 * PI, rng:NextNumber(r0, r1)
		local tx, tz = x + cos(t) * r, z + sin(t) * r
		if fits(a, tx, tz) then a.tx, a.tz = tx, tz return true end
	end
	return false
end
local function set(a, mode, now, from, to) a.mode, a.till = mode, now + rng:NextNumber(from, to or from) end

---------------------------------------------------------------- what they do. d = how far away you are, x and z = where you are
local function herd(a, now, dt, d, x, z) -- elephants and capybaras: wander, eat, rest
	local big = a.h[1] == "elephant"
	if big and d < 30 and a.mode ~= "walk" then -- somebody's coming: turn round, ears out
		a.ears = ease(a.ears, 1, dt * 3)
		if abs(turnTo(a, x, z, dt, 0.6)) > 0.25 then a.shuffle = a.k.turn * 0.6 end
		if now - a.seen > 45 and a.s > 0.8 then
			a.seen = now
			set(a, "call", now, 2.8)
			say(a.p, "trumpet", 1.05 / a.s)
		end
	else a.ears = ease(a.ears, 0, dt) end
	if a.mode == "walk" then
		if go(a, dt, a.k.walk * (a.s < 0.8 and 0.85 or 1)) or now > a.till then set(a, rng:NextNumber() < 0.65 and "eat" or "stand", now, 5, 12) end
	elseif now > a.till then
		local roll = rng:NextNumber()
		if roll < 0.55 and pick(a, a.h.x, a.h.z, 0, a.h.r) then set(a, "walk", now, 18)
		elseif not big and roll < 0.75 then set(a, "lie", now, 14, 30)
		else set(a, roll < 0.9 and "eat" or "stand", now, 5, 12) end
	end
end
local function cat(a, now, dt, d, x, z) -- the jaguar lies on its rock. Come too close and it's gone
	if a.mode == "lie" then
		if d < 40 then
			set(a, "stand", now, 3.5)
			say(a.p, "growl")
		end
	elseif a.mode == "stand" then
		if d < 60 then turnTo(a, x, z, dt, 0.5) end
		if d < 22 or now > a.till then
			local ax, az = a.x - x, a.z - z
			local far = max(sqrt(ax * ax + az * az), 1)
			a.away = true
			if pick(a, a.x + ax / far * 50, a.z + az / far * 50, 0, 34, 14) then set(a, "run", now, 9) else set(a, "stand", now, 1.5) end
		end
	elseif a.mode == "run" then
		if go(a, dt, a.k.run) or now > a.till then set(a, "hide", now, 14) end
	elseif a.mode == "hide" then
		if d < 26 then set(a, "stand", now, 0.1)
		elseif now > a.till and d > 70 then
			a.tx, a.tz = a.h.x, a.h.z
			set(a, "back", now, 60)
		end
	elseif go(a, dt, a.k.walk) then
		if abs(turnTo(a, a.x - sin(a.h.turn), a.z - cos(a.h.turn), dt)) < 0.05 then set(a, "lie", now, 0) end
	elseif d < 30 then set(a, "stand", now, 1)
	elseif now > a.till then a.x, a.z = a.h.x, a.h.z end
end
local function croc(a, now, dt, d) -- on the bank with its mouth open, until you come. Others wait in the water
	if a.h.pool then
		if a.mode == "swim" and (go(a, dt, d < 16 and 7 or 2.8) or now > a.till) then
			if not pick(a, a.h.x, a.h.z, 0, 46, 8) then a.tx, a.tz = a.h.x, a.h.z end
			set(a, rng:NextNumber() < 0.35 and "float" or "swim", now, 8, 16)
		elseif a.mode == "float" and (now > a.till or d < 14) then
			if not pick(a, a.h.x, a.h.z, 8, 46, 8) then a.tx, a.tz = a.h.x, a.h.z end
			set(a, "swim", now, 20)
		end
	elseif a.mode == "lie" then
		a.jaw = ease(a.jaw, d < 24 and 0 or 0.5 + 0.06 * sin(now * 0.4 + a.own), dt * (d < 24 and 14 or 0.8))
		if d < 24 and now - a.seen > 20 then a.seen = now say(a.p, "hiss") end
		if d < 14 then
			for r = 6, 40, 2 do -- the shortest way into the water
				for t = 0, 11 do
					local tx, tz = a.x + cos(t * PI / 6) * r, a.z + sin(t * PI / 6) * r
					local _, near, w = Map.ground(tx, tz)
					if w and near < -7 then a.tx, a.tz = tx, tz set(a, "slide", now, 8) return end
				end
			end
		end
	elseif a.mode == "slide" then
		if go(a, dt, a.k.run) or now > a.till then set(a, "float", now, 22) end
	elseif a.mode == "float" then
		if now > a.till and d > 45 then a.tx, a.tz = a.h.x, a.h.z set(a, "back", now, 60) end
	elseif go(a, dt, a.k.walk) then
		if abs(turnTo(a, a.x - sin(a.h.turn), a.z - cos(a.h.turn), dt)) < 0.05 then set(a, "lie", now, 0) end
	elseif now > a.till then a.x, a.z = a.h.x, a.h.z end
end

---------------------------------------------------------------- how it looks
local WALK, RUN = {LegA = 0, ArmA = 0.25}, {LegA = 0, ArmA = 0.45} -- which leg comes when. The right side is half a step later, and nearly together when running
local TRUNK = {hang = {0.04, -0.06, -0.12, -0.16}, reach = {0.26, 0.1, -0.05, 0.3}, mouth = {0.42, -0.95, -1.2, -0.9}, call = {1.3, 0.75, 0.5, 0.25}}
local function legs(a, now, turning)
	local k, b, s = a.k, a.b, a.s
	local fast = clamp((a.v - k.walk * 1.4) / (k.run - k.walk * 1.4), 0, 1)
	local reach = k.swing * (1 + fast * 0.7)
	local much = clamp((a.v + turning * k.half * s) / (k.walk * 0.45), 0, 1)
	local down, order = 0.6 - 0.22 * fast, fast > 0.35 and RUN or WALK
	for name, at in order do
		for side = 0, 1 do
			local ph = (a.step + at + side * (fast > 0.35 and 0.1 or 0.5)) % 1
			local up, fold
			if ph < down then up, fold = reach * (1 - 2 * ph / down), 0 -- on the ground, going back
			else -- through the air to the front
				local q = (ph - down) / (1 - down)
				up, fold = -reach * cos(PI * q), -k.lift * (1 + fast * 0.8) * sin(PI * q)
			end
			local which = side == 0 and "L" or "R"
			local upper, lower = b[name .. which], b[(name == "LegA" and "LegB" or "ArmB") .. which]
			if k.low then -- a crocodile's legs stick out to the sides
				local m, w = side == 0 and -1 or 1, a.wet
				bend(upper, 0, m * fold * (1 - w) * much, m * (up * much * (1 - w) - 1.15 * w))
				bend(lower, 0, 0, -m * 0.5 * w)
			else
				bend(upper, up * much * (1 - a.lie))
				bend(lower, fold * much * (1 - a.lie) + 1.5 * a.lie)
			end
		end
	end
	return much, fast, 2 * k.hip * s * sin(reach) / down
end
local function pose(a, now, dt, d, x, y, z)
	local k, b, s, own = a.k, a.b, a.s, a.own
	-- the ground under it, a few times a second, and the water if there is some
	if now > a.castAt then
		a.castAt = now + (a.v > k.walk * 1.5 and 0.05 or 0.12)
		local fx, fz = -sin(a.yaw) * k.half * s, -cos(a.yaw) * k.half * s
		local f, r = floor(a.x + fx, a.z + fz, a.y) or a.gy, floor(a.x - fx, a.z - fz, a.y) or a.gy
		local swim = Map.level(V(AT.X + a.x, a.y + 1, AT.Z + a.z)) - k.float * s
		a.deep = (f + r) / 2 < swim
		a.gy, a.gp = a.deep and swim or (f + r) / 2, a.deep and 0 or clamp(atan2(f - r, 2 * k.half * s), -0.7, 0.7)
	end
	a.y, a.pitch = ease(a.y, a.gy, dt * 9), ease(a.pitch, a.gp, dt * 7)
	a.wet = ease(a.wet or 0, a.deep and 1 or 0, dt * 3)
	a.v = ease(a.v, a.goal, dt * (a.goal > a.v and 3 or 5))
	a.x -= sin(a.yaw) * a.v * dt
	a.z -= cos(a.yaw) * a.v * dt
	local rests = a.mode == "lie"
	if rests and a.h.turn then a.x, a.z = ease(a.x, a.h.x, dt), ease(a.z, a.h.z, dt) end -- right on its place
	a.lie = ease(a.lie, rests and 1 or 0, dt * 2.6)
	a.eat = ease(a.eat, a.mode == "eat" and 1 or 0, dt * 2)
	local much, fast, stride = legs(a, now, a.shuffle or 0)
	a.step = (a.step + (a.v + (a.shuffle or 0) * k.half * s) * dt / stride) % 1
	a.shuffle = nil
	local q = a.step * 2 * PI
	-- where you are, seen from its head: it looks at you, or around
	local hx, hy = noise(now * 0.21, own) * 0.9, noise(now * 0.17, own + 50) * 0.3
	if d < k.look and not (rests and k.low) and a.eat < 0.5 then
		local o = CFrame.Angles(0, a.yaw, 0):VectorToObjectSpace(V(AT.X + a.x, a.y + k.head * s, AT.Z + a.z) - V(x, y, z))
		local to = atan2(o.X, o.Z)
		if abs(to) < 1.9 then hx, hy = clamp(to, -1.15, 1.15), clamp(atan2(-o.Y, sqrt(o.X * o.X + o.Z * o.Z)), -0.7, 0.6) end
	end
	a.hx, a.hy = ease(a.hx, hx, dt * 2.6), ease(a.hy, hy, dt * 2.6)
	local breath = sin(now * (k.low and 1.1 or 1.7) + own) * 0.006 * k.hip * s
	local low = -k.down * s * a.lie
	if k.low then -- it winds from side to side, in the water with the whole tail
		local w = (0.1 * much + 0.05 * a.wet) * (1 + a.wet * 0.6)
		local wave = a.wet > 0.5 and now * (1.2 + a.v * 0.5) + own or q
		b.Body.Transform = C(0, 0, low + breath) * A(0, 0, sin(wave) * w)
		bend(b.Neck, 0, 0, a.hx * 0.3 - sin(wave - 0.4) * w)
		bend(b.Head, a.jaw * 0.85, 0, a.hx * 0.3) -- it lifts its head, the lower jaw stays on the ground
		bend(b.Jaw, -a.jaw)
		for i, n in {"TailA", "TailB", "TailC", "TailD"} do bend(b[n], 0, 0, sin(wave - i * 0.85) * (w * (0.8 + i * 0.45)) + noise(now * 0.1, own, i) * 0.12) end
	else
		b.Body.Transform = C(0, 0, low + breath + abs(sin(q * 2)) * 0.03 * k.hip * s * much) * A(sin(q) * 0.1 * fast - a.eat * (k.head < 3 and 0.1 or 0), sin(q) * 0.025 * much, 0)
		bend(b.Hips, -sin(q + 0.6) * 0.16 * fast)
		local munch = sin(now * 5 + own) * 0.03 * a.eat
		if b.TrunkA then -- elephant
			bend(b.Neck, a.hy * 0.3 + sin(q * 2) * 0.02 * much, 0, a.hx * 0.35)
			bend(b.Head, a.hy * 0.35 + (a.mode == "call" and 0.28 or 0), 0, a.hx * 0.35)
			local flap = 0.12 + 0.14 * sin(now * 1.5 + own) + a.ears * (0.75 + 0.1 * sin(now * 3))
			bend(b.EarL, 0, 0, -flap) bend(b.EarR, 0, 0, flap)
			local eat = (now * 0.16 + own) % 1
			local goal = a.mode == "call" and TRUNK.call or a.mode == "eat" and (eat < 0.45 and TRUNK.reach or eat < 0.8 and TRUNK.mouth) or TRUNK.hang
			for i, n in {"TrunkA", "TrunkB", "TrunkC", "TrunkD"} do
				a.trunk[i] = ease(a.trunk[i], goal[i], dt * 2.4)
				bend(b[n], a.trunk[i] + sin(now * 0.8 + own - i * 0.6) * 0.035, 0, sin(now * 0.57 + own - i * 0.5) * (a.mode == "eat" and eat < 0.45 and 0.13 or 0.05))
			end
			bend(b.Tail, 0, 0, sin(now * 1.9 + own) * 0.3)
		else
			bend(b.Neck, a.hy * 0.4 - a.eat * 0.62 + sin(q * 2) * 0.03 * much, 0, a.hx * 0.5)
			bend(b.Head, a.hy * 0.5 - a.eat * 0.5 + munch - fast * 0.1, 0, a.hx * 0.5)
			for i, n in {"TailA", "TailB", "TailC"} do bend(b[n], ({-0.55, -0.35, 0.25})[i] * max(a.lie, fast) + (i == 3 and -0.25 or 0), 0, sin(now * 1.2 + own - i * 0.8) * (0.12 + 0.13 * i)) end
		end
	end
	return C(AT.X + a.x, a.y, AT.Z + a.z) * A(0, a.yaw, 0) * A(a.pitch * (1 - a.lie * 0.4), 0, 0) * a.off
end

---------------------------------------------------------------- parrots and butterflies
local function route(f, t) return V(AT.X + f.x + cos(t) * f.r, AT.Y + f.y + sin(t * 1.7 + f.own) * 6, AT.Z + f.z + sin(t) * f.r * 0.75 + sin(t * 2 + f.own) * f.r * 0.22) end
local function soar(q, now, dt)
	local t = now * 23 / q.f.r + q.f.own - q.lag
	local here, there = route(q.f, t), route(q.f, t + 0.06)
	local look = (there - here).Unit
	local right = look:Cross(Vector3.yAxis).Unit
	local glide = clamp(noise(now * 0.23, q.own) * 3 + 0.75, 0, 1) -- now and then it stops flapping
	q.beat += dt * (11 + 5 * glide)
	local w = sin(q.beat) * 0.72 * glide
	local cf = CFrame.lookAlong(here + right * q.side + V(0, q.up + sin(now * 0.7 + q.own) * 0.8 - w * 0.35, 0), look) * A(0, 0, -0.3)
	bend(q.b.WingAL, 0, w + 0.14) bend(q.b.WingAR, 0, -w - 0.14)
	local tip = sin(q.beat - 0.9) * 0.5 * glide
	bend(q.b.WingBL, 0, tip - 0.06) bend(q.b.WingBR, 0, -tip + 0.06)
	bend(q.b.Head, 0.05, 0, noise(now * 0.4, q.own) * 0.8)
	bend(q.b.Tail, sin(q.beat - 1.6) * 0.06 * glide)
	return cf * q.off
end
local function dance(q, now, dt, pos)
	if not q.at or (q.at - pos).Magnitude > 78 then -- a new place, somewhere around you
		local t, r = rng:NextNumber() * 2 * PI, rng:NextNumber(12, 58)
		local x, z = pos.X - AT.X + cos(t) * r, pos.Z - AT.Z + sin(t) * r
		local h, near, _, _, coast = Map.ground(x, z)
		if h > 150 or near < -6 or coast < 30 then return nil end -- not here. Next time
		q.at = V(AT.X + x, AT.Y + max(h, 0) + rng:NextNumber(2, 5), AT.Z + z)
		q.till = 0
	end
	local close = (q.at - pos).Magnitude < 7
	if now > q.till or close and now > q.till - 1 then
		q.till = now + (close and 2 or rng:NextNumber(1, 3.2))
		local g = q.at + (close and (q.at - pos).Unit * 14 or V(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9)))
		local y = floor(g.X - AT.X, g.Z - AT.Z, q.at.Y) or q.at.Y - 3
		q.goal = V(g.X, max(y, Map.level(g)) + (close and rng:NextNumber(5, 9) or rng:NextNumber(1.4, 5.5)), g.Z)
	end
	local to = q.goal - q.at
	if to.Magnitude > 0.5 then q.vel = q.vel:Lerp(to.Unit * (close and 9 or 4.2), min(1, dt * 2.4)) end
	local flap = sin(now * 17 + q.own)
	q.at += (q.vel + V(sin(now * 3.1 + q.own) * 1.3, flap * 1.6 + sin(now * 2.3 + q.own), cos(now * 2.7 + q.own) * 1.3)) * dt
	local w = 0.35 + 0.95 * max(flap, -0.4)
	bend(q.b.WingL, 0, w) bend(q.b.WingR, 0, -w)
	local flat = q.vel * FLAT
	return CFrame.lookAlong(q.at, flat.Magnitude > 0.1 and flat or V(0, 0, 1)) * A(0.25, 0, 0) * q.off
end

---------------------------------------------------------------- starting, every frame, stopping
local parts, frames, squawkAt, tick = {}, {}, 0, 0
function B.start(place)
	if folder then return end
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "JungleBeasts", workspace
	solid, touch = RaycastParams.new(), OverlapParams.new()
	solid.FilterType, solid.IgnoreWater, solid.FilterDescendantsInstances = Enum.RaycastFilterType.Include, true, {workspace.Terrain, place.folder:FindFirstChild("Rocks")}
	touch.FilterType, touch.FilterDescendantsInstances, touch.MaxParts = Enum.RaycastFilterType.Include, {place.folder}, 1
	group = Instance.new("SoundGroup")
	group.Name = "Jungle"
	local muffle = Instance.new("EqualizerSoundEffect") -- under water
	muffle.HighGain, muffle.MidGain, muffle.LowGain, muffle.Enabled, muffle.Parent = -48, -20, 2, false, group
	group.Parent = game:GetService("SoundService")
	for name, l in LOOP do
		local s = sound(l[1], group, 0)
		s.Looped = true
		loops[name] = {s = s, v = 0, goal = 0, most = l[2]}
	end
	for _, d in place.folder:GetDescendants() do
		if d.Name == "Fall" then
			local loud = d:GetAttribute("Loud") or 0.2
			local r = ROAR[loud > 0.4 and 1 or 2]
			local s = sound(r[1], d, r[2] * (0.35 + 0.65 * loud), 90 + 330 * loud)
			s.Looped, s.TimePosition = true, rng:NextNumber(0, 20)
			s:Play()
			table.insert(loops, {s = s})
		elseif d.Name == "Flames" then
			local s = sound(FIRE[1], d, FIRE[2], 60)
			s.Looped = true
			s:Play()
			table.insert(loops, {s = s})
		end
	end
	for _, h in HOMES do table.insert(todo, function() born(h) end) end
	for _, f in FLOCKS do for i = 1, f.n do table.insert(todo, function() hatch(f, i) end) end end
	for i = 1, FLIES do table.insert(todo, function() flutter(i) end) end
end
function B.stop()
	if not folder then return end
	for _, l in loops do l.s:Destroy() end
	folder:Destroy()
	group:Destroy()
	folder, group = nil, nil
	for _, t in {beasts, birds, flies, todo, loops} do table.clear(t) end
end
local function listen(now, eye, pos) -- which of the sounds around you belong here
	local x, z = pos.X - AT.X, pos.Z - AT.Z
	local h, near, water, _, coast = Map.ground(x, z)
	local swamp = clamp(1 - (sqrt((x + 188) ^ 2 + (z - 206) ^ 2) - 40) / 90, 0, 1)
	loops.birds.goal = (1 - Map.smooth(130, 230, h) * 0.8) * clamp(coast / 80, 0.25, 1)
	loops.frogs.goal = 0.12 + 0.88 * swamp
	loops.stream.goal = water and not water.mud and clamp(1 - near / 40, 0, 1) * (water.line and 1 or 0.45) or 0
	loops.sea.goal = clamp(1 - coast / 130, 0, 1)
	group.EqualizerSoundEffect.Enabled = eye.Y < Map.level(eye) - 0.3
end
-- eye = where you look from, pos = where you stand
function B.update(dt, now, eye, pos)
	if not folder then return end
	tick += 1
	for _ = 1, 2 do local f = table.remove(todo, 1) if f then f() end end -- two at a time, so nothing stutters
	table.clear(parts) table.clear(frames)
	local function move(p, cf) if cf then table.insert(parts, p) table.insert(frames, cf) end end
	local x, z = pos.X - AT.X, pos.Z - AT.Z
	for i, a in beasts do
		local d = sqrt((a.x - x) ^ 2 + (a.z - z) ^ 2 + (a.y - pos.Y) ^ 2 * 0.3)
		local seen = (V(AT.X + a.x, a.y, AT.Z + a.z) - eye).Magnitude
		if seen < 170 or seen < 420 and (i + tick) % 3 == 0 then -- far away every third frame is enough
			local step = seen < 170 and dt or dt * 3
			a.goal = 0
			if a.k.cat then cat(a, now, step, d, x, z) elseif a.k.low then croc(a, now, step, d) else herd(a, now, step, d, x, z) end
			move(a.p, pose(a, now, step, d, pos.X, pos.Y + 1.5, pos.Z))
		end
	end
	for i, q in birds do
		if (V(AT.X + q.f.x, AT.Y, AT.Z + q.f.z) - eye).Magnitude < 620 then
			move(q.p, soar(q, now, dt))
			if now > squawkAt and (q.p.Position - eye).Magnitude < 130 then
				squawkAt = now + rng:NextNumber(7, 18)
				say(q.p, "squawk")
			end
		end
	end
	for _, q in flies do move(q.p, dance(q, now, dt, pos)) end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	if now > heardAt then
		heardAt = now + 0.3
		listen(now, eye, pos)
	end
	for _, l in loops do
		if l.goal then
			l.v = ease(l.v, l.goal, dt * 1.5)
			l.s.Volume = l.v * l.most
			if l.v > 0.01 and not l.s.IsPlaying then l.s:Play() elseif l.v < 0.005 and l.s.IsPlaying then l.s:Stop() end
		end
	end
end
function B.count() return {beasts = #beasts, birds = #birds, flies = #flies, waiting = #todo} end
B.list = beasts -- for the tests
return B
