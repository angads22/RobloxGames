-- Driving a boat: smooth speed, leaning into turns, waves, wake and spray. The server keeps the boat, you steer it.
local B = {have = {}, speed = 0, steer = 0, riding = false}
local V, A, rad, sin, cos, exp = Vector3.new, CFrame.Angles, math.rad, math.sin, math.cos, math.exp
local RS = game:GetService("ReplicatedStorage")
local Sound = require(script.Parent:WaitForChild("PuddleSound"))
local Weather = require(script.Parent:WaitForChild("PuddleWeather"))
local models = RS:WaitForChild("Boats")
local remote = RS:WaitForChild("BoatRemote")
local player = game:GetService("Players").LocalPlayer
local rng = Random.new()

B.LIST = {
	{key = "Driftwood", drops = {2, 3}, paint = {Color3.fromRGB(226, 128, 92), Color3.fromRGB(250, 236, 208)}, about = "Patched sail, honest heart. Leaks only a little."},
	{key = "Upbrella", drops = {3, 5}, paint = {Color3.fromRGB(38, 146, 156), Color3.fromRGB(250, 234, 198)}, about = "A giant umbrella, upside down. Turns on a coin."},
	{key = "Stormchaser", drops = {5, 2}, paint = {Color3.fromRGB(46, 72, 120), Color3.fromRGB(206, 86, 78)}, about = "Goes looking for bad weather. Very fast."},
}
for _, b in B.LIST do
	local m = models:WaitForChild(b.key)
	b.name, b.price, b.speed, b.turn, b.length = m:GetAttribute("Title"), m:GetAttribute("Price"), m:GetAttribute("Speed"), m:GetAttribute("Turn"), m:GetAttribute("Length")
	b.rows = {{"Speed", b.drops[1], tostring(b.speed)}, {"Turning", b.drops[2], tostring(math.round(b.turn * 40))}}
	b.engine = m:GetAttribute("Engine")
end

local block = RaycastParams.new()
block.FilterType, block.IgnoreWater, block.RespectCanCollide = Enum.RaycastFilterType.Include, true, true
function B.solid(list) block.FilterDescendantsInstances = list end

---------------------------------------------------------------- foam and smoke
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Wake", workspace
local AWAY = CFrame.new(0, 5000, 0)
local FOAM, PALE, SOOT = Color3.fromRGB(236, 248, 252), Color3.fromRGB(206, 210, 220), Color3.fromRGB(142, 146, 158)
local WIND = V(0.8, 2.6, 0.4)
local function bit(color)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color, p.CFrame = true, false, false, false, false, Enum.Material.SmoothPlastic, color, AWAY
	p.Parent = folder
	return p
end
local foam, smoke, crest = {}, {}, {}
for i = 1, 62 do foam[i] = {p = bit(FOAM), life = 0} end
for i = 1, 12 do smoke[i] = {p = bit(PALE), life = 0} end
for i = 1, 2 do crest[i] = {p = bit(FOAM), side = i * 2 - 3, on = false} end
-- everything that moves this frame goes to the engine in one go
local moved, frames, count, last = {}, {}, 0, 0
local function move(p, cf) count += 1 moved[count], frames[count] = p, cf end
local function flush()
	for i = count + 1, last do moved[i], frames[i] = nil, nil end
	if count > 0 then workspace:BulkMoveTo(moved, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	count, last = 0, count
end

local nextFoam, nextSmoke, trail, puff, rest = 0, 0, 0, 0, 0
-- a flat piece of foam: how fast it drifts, how long and wide it is, how long it lasts, which way it points, how solid it looks
local function splat(at, drift, long, wide, life, yaw, solid)
	nextFoam = nextFoam % #foam + 1
	local f = foam[nextFoam]
	f.at, f.drift, f.long, f.wide, f.life, f.total, f.turn, f.solid = V(at.X, 0.12 + nextFoam * 0.0015, at.Z), V(drift.X, 0, drift.Z), long, wide, life, life, A(0, yaw, 0), solid
	f.w, f.clear, f.p.Transparency = 0, 1, 1
end
local function settle(dt)
	for _, f in foam do
		if f.life > 0 then
			f.life -= dt
			local age, k = f.total - f.life, 1 - math.max(f.life, 0) / f.total
			f.at += f.drift * dt * (1 - 0.6 * k)
			local w, clear = f.wide * (0.45 + 1.25 * k * (2 - k)), 1 - f.solid * math.min(age / 0.12, 1) * (1 - k) ^ 1.15
			if w - f.w > f.wide * 0.05 then f.w, f.p.Size = w, V(w, 0.06, f.long * (0.85 + 0.35 * k)) end
			if math.abs(clear - f.clear) > 0.015 then f.clear, f.p.Transparency = clear, clear end
			move(f.p, f.life > 0 and f.turn + f.at or AWAY)
		end
	end
	for _, f in smoke do
		if f.life > 0 then
			f.life -= dt
			local k = 1 - math.max(f.life, 0) / f.total
			f.vel = WIND + (f.vel - WIND) * exp(-1.7 * dt) -- it leaves with the boat's speed and the air slows it down
			f.at += f.vel * dt
			local z, clear = 0.7 + 2.3 * k ^ 0.7, 0.2 + 0.8 * k
			if z - f.z > 0.06 then f.z, f.p.Size = z, V(z, z, z) end
			if math.abs(clear - f.clear) > 0.015 then f.clear, f.p.Transparency = clear, clear end
			move(f.p, f.life > 0 and CFrame.new(f.at) * A(k * 2 + f.turn, k + f.turn, 0) or AWAY)
		end
	end
end

-- put a boat in the water. Returns it, or nil if the server said no
local busy = false
local surge, tilt, tiltV = 0, 0, 0
function B.launch(key, cf)
	if busy then return nil end
	busy = true
	local ok, m = pcall(remote.InvokeServer, remote, key, cf)
	if ok and m then
		for _ = 1, 40 do if m.Parent and m.PrimaryPart and m.PrimaryPart:FindFirstChild("Turn") and m:FindFirstChild("Seat") then break end task.wait(0.05) end
		if m.PrimaryPart then
			local _, yaw = cf:ToOrientation()
			B.model, B.heading, B.speed, B.steer = m, yaw, 0, 0
			trail, rest, surge, tilt, tiltV = 0, 0.6, 0, 0, 0
			for _, b in B.LIST do if b.key == key then B.kind = b end end
			Sound.play("splash", {pitch = 0.8})
			Weather.crown(V(cf.Position.X, 0.3, cf.Position.Z), 0.8, 7)
		end
	else
		m = nil
	end
	busy = false
	return m
end
function B.aboard() -- asks the server to put you back in your seat
	local ok, m = pcall(remote.InvokeServer, remote, "aboard")
	return ok and m ~= nil
end
function B.alive() return B.model and B.model.Parent and B.model.PrimaryPart ~= nil end
function B.far(pos) return not B.alive() or (B.model.PrimaryPart.Position - pos).Magnitude end

local hitAt, sprayAt, creakAt = 0, 0, 0
local STERN = {"SternL", "SternR"}
local SWING, DAMP = 4.6, 2.3 -- how quick the hull answers a change of speed, and how soon it stops bobbing
local WOBBLE = math.sqrt(SWING ^ 2 - DAMP ^ 2)

-- the wave the bow pushes up: two pieces that ride along
local function bowWave(bow, dir, right, now, lead)
	for _, c in crest do
		if bow and surge > 0.04 then
			local s, L = c.side, (1.6 + 3.2 * surge) * (0.55 + B.kind.length / 36)
			local at = bow.WorldPosition + lead + right * s * (0.75 + 0.2 * L) - dir * (0.42 * L)
			local w, clear = 0.5 + 0.7 * surge, 0.88 - 0.6 * surge
			if not c.on or math.abs(L - c.long) > 0.06 then c.long, c.p.Size = L, V(w, 0.12, L) end
			if not c.on or math.abs(clear - c.clear) > 0.015 then c.clear, c.p.Transparency = clear, clear end
			c.on = true
			move(c.p, CFrame.new(at.X, 0.2 + 0.05 * sin(now * 7 + s), at.Z) * A(0, B.heading + s * rad(24), 0) * A(0, 0, -s * rad(22)))
		elseif c.on then
			c.on = false
			move(c.p, AWAY)
		end
	end
end

local function sail(dt, now, hum)
	if not B.alive() then
		B.riding, surge = false, 0
		bowWave()
		Sound.loop("wash", 0)
		Sound.loop("engine", 0)
		return false
	end
	local hull, seat, kind = B.model.PrimaryPart, B.model:FindFirstChild("Seat"), B.kind
	local push, turn = hull:FindFirstChild("Push"), hull:FindFirstChild("Turn")
	if not (seat and push and turn) then surge = 0 bowWave() return false end
	B.riding = seat.Occupant ~= nil and seat.Occupant == hum
	local throttle, steer = B.riding and seat.ThrottleFloat or 0, B.riding and seat.SteerFloat or 0
	local goal, was = throttle * kind.speed * (throttle < 0 and 0.35 or 1), B.speed
	B.speed += (goal - B.speed) * math.min(1, dt * (math.abs(goal) > math.abs(B.speed) and 0.85 or 1.3))
	local pull = dt > 0 and math.clamp((B.speed - was) / (dt * kind.speed), -1.5, 1.2) or 0
	B.steer += (steer - B.steer) * math.min(1, dt * 4)
	local ratio = math.clamp(B.speed / kind.speed, -1, 1)
	B.heading -= B.steer * kind.turn * dt * (math.abs(ratio) < 0.03 and 0.25 or 0.35 + 0.65 * math.abs(ratio)) * (ratio < -0.05 and -1 or 1)
	local dir = V(-sin(B.heading), 0, -cos(B.heading))
	local at = hull.Position

	-- don't drive up beaches or through rocks
	local way = B.speed >= 0 and 1 or -1
	local nose = at + V(0, 1.4, 0)
	local reach = kind.length / 2 + 1.5 + math.abs(B.speed) * 0.09
	if math.abs(B.speed) > 2 then
		local hit = workspace:Spherecast(nose, 1.6, dir * way * reach, block)
		if hit then
			if now > hitAt and math.abs(B.speed) > 9 then
				hitAt = now + 0.8
				tiltV -= way * 0.7 -- the hull nods
				Sound.play("bonk", {volume = math.clamp(math.abs(B.speed) / 40, 0.3, 1)})
				if B.onBump then B.onBump() end
			end
			B.speed = -way * math.min(math.abs(B.speed) * 0.3, 9)
		end
	end
	local edge = math.max(math.abs(at.X), math.abs(at.Z))
	if edge > 1440 then -- the edge of the map turns you around
		local back = math.atan2(at.X, at.Z)
		B.heading += ((back - B.heading + math.pi) % (2 * math.pi) - math.pi) * math.min(1, dt * 1.6)
		if B.onEdge then B.onEdge() end
	end

	-- the stern squats when you speed up and the nose dips when you slow down, with one small bob after it
	local lean = pull * rad(4)
	local y, e, c, s = tilt - lean, exp(-DAMP * dt), cos(WOBBLE * dt), sin(WOBBLE * dt)
	tilt, tiltV = lean + e * (y * c + (tiltV + DAMP * y) / WOBBLE * s), e * (tiltV * c - (DAMP * tiltV + SWING ^ 2 * y) / WOBBLE * s)
	local swell = 1 + math.abs(ratio) * 0.8
	local wave = sin(now * 1.05 + at.X * 0.05) * 0.16 + sin(now * 1.7 + at.Z * 0.07) * 0.09
	push.VectorVelocity = dir * B.speed + V(0, (0.1 + wave * swell + math.max(ratio, 0) * 0.35 - at.Y) * 7, 0)
	turn.CFrame = A(0, B.heading, 0) * A(rad(4.5) * math.max(ratio, 0) + math.clamp(tilt, -0.14, 0.14) + sin(now * 1.3 + at.Z * 0.06) * 0.022 * swell, 0, -B.steer * rad(10) * math.abs(ratio) + sin(now * 0.95 + at.X * 0.05) * 0.028 * swell)

	-- the wake: two lines of foam that spread from the stern, loose bits between them
	local fast, right, bow = math.abs(B.speed), V(-dir.Z, 0, dir.X), hull:FindFirstChild("Bow")
	local gap = 2.4 + fast * 0.06
	trail = fast > 3 and math.min(trail + fast * dt, gap * 3) or 0
	while trail > gap do
		trail -= gap
		local back, spread = dir * way * trail, 1.5 + fast * 0.13 -- back: where it should have been laid, so the gaps stay even at any frame rate
		for i, n in STERN do
			local a = hull:FindFirstChild(n)
			if a then
				local side = right * (i * 2 - 3)
				local along = dir * B.speed - side * spread
				splat((way < 0 and bow and bow.WorldPosition + side or a.WorldPosition) - back, side * spread, gap * 1.1, 0.6 + fast * 0.014, 1.2 + fast * 0.012, math.atan2(-along.X, -along.Z) + rng:NextNumber(-0.07, 0.07), 0.75)
			end
		end
		if fast > 12 then
			local half = hull.Size.X * 0.45
			splat(at - dir * way * (kind.length * 0.42 + rng:NextNumber(0, gap)) + right * rng:NextNumber(-half, half) - back, right * rng:NextNumber(-1.5, 1.5), rng:NextNumber(0.9, 1.8), rng:NextNumber(0.5, 0.9), rng:NextNumber(0.55, 0.9), B.heading + rng:NextNumber(-0.6, 0.6), 0.6)
		end
	end
	surge += (math.clamp((B.speed - 6) / (kind.speed * 0.75), 0, 1) - surge) * (1 - exp(-5 * dt))
	bowWave(bow, dir, right, now, dir * B.speed * dt)

	-- lying still with you aboard: slow rings around the hull
	if B.riding and fast < 1.5 then
		rest -= dt
		if rest <= 0 then
			rest = 2.4
			local w, l, a0 = hull.Size.X / 2 + 1.8, hull.Size.Z / 2 + 2.6, rng:NextNumber(0, 0.6)
			for i = 1, 10 do
				local a = a0 + i * math.pi / 5
				local ca, sa = cos(a), sin(a)
				local out, along = right * (l * ca) + dir * (w * sa), dir * (l * ca) - right * (w * sa)
				splat(at + right * (w * ca) + dir * (l * sa), out.Unit * 1.1, along.Magnitude * 0.44, 0.26, 2.7, math.atan2(-along.X, -along.Z), 0.42)
			end
		end
	else
		rest = 0.6
	end

	-- spray and smoke
	if fast > 16 and now > sprayAt then
		sprayAt = now + 0.045
		if bow then
			local q = rng:NextInteger(0, 1) * 2 - 1
			Weather.fling(bow.WorldPosition + hull.CFrame.RightVector * q * 0.9, hull.CFrame.RightVector * q * rng:NextNumber(5, 12) + dir * B.speed * 0.55 + V(0, rng:NextNumber(5, 11) * (0.5 + ratio * 0.6), 0), rng:NextNumber(0.2, 0.45), rng:NextNumber(0.3, 0.55))
		end
	end
	if kind.engine then
		puff -= dt * (B.riding and 1 + math.abs(ratio) * 2.4 or 0)
		if puff <= 0 and B.riding then
			puff = 0.55
			nextSmoke = nextSmoke % #smoke + 1
			local f, from = smoke[nextSmoke], hull:FindFirstChild("Smoke")
			if from then
				f.at, f.vel, f.life, f.total, f.turn, f.z, f.clear = from.WorldPosition, dir * B.speed * 0.62 + V(0, 5, 0), 1.7, 1.7, rng:NextNumber(0, 3), 0, 1
				f.p.Color = PALE:Lerp(SOOT, math.min(math.abs(throttle), 1)) -- darker when the engine works hard
			end
		end
	elseif B.riding and now > creakAt then
		creakAt = now + rng:NextNumber(3.5, 8)
		Sound.play("creak", {volume = 0.35, pitch = 0.7})
	end
	Sound.loop("wash", math.abs(ratio) * 0.75, 0.85 + math.abs(ratio) * 0.25)
	Sound.loop("engine", kind.engine and B.riding and 0.45 + 0.55 * math.abs(ratio) or 0, 0.75 + 0.55 * math.abs(ratio))
	return B.riding
end

function B.update(dt, now, hum)
	local riding = sail(dt, now, hum)
	settle(dt)
	flush()
	return riding
end
return B
