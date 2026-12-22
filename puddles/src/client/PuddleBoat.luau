-- Driving a boat: smooth speed, leaning into turns, waves, wake and spray. The server keeps the boat, you steer it.
local B = {have = {}, speed = 0, steer = 0, riding = false}
local V, A, rad, sin = Vector3.new, CFrame.Angles, math.rad, math.sin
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

local foam = {}
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Wake", workspace
local AWAY = CFrame.new(0, 5000, 0)
for i = 1, 54 do
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Material, p.Color, p.CFrame = true, false, false, false, false, Enum.Material.SmoothPlastic, Color3.fromRGB(236, 248, 252), AWAY
	p.Parent = folder
	foam[i] = {p = p, life = 0}
end
local smoke = {}
for i = 1, 12 do
	local p = foam[1].p:Clone()
	p.Color, p.Parent = Color3.fromRGB(206, 210, 220), folder
	smoke[i] = {p = p, life = 0}
end
local nextFoam, nextSmoke, trail, puff = 0, 0, 0, 0
local function splat(at, drift, size, life)
	nextFoam = nextFoam % #foam + 1
	local f = foam[nextFoam]
	f.at, f.drift, f.size, f.life, f.total, f.turn = V(at.X, 0.12 + nextFoam * 0.0015, at.Z), drift, size, life, life, rng:NextNumber(0, 6)
end

-- put a boat in the water. Returns it, or nil if the server said no
local busy = false
function B.launch(key, cf)
	if busy then return nil end
	busy = true
	local ok, m = pcall(remote.InvokeServer, remote, key, cf)
	if ok and m then
		for _ = 1, 40 do if m.Parent and m.PrimaryPart and m.PrimaryPart:FindFirstChild("Turn") and m:FindFirstChild("Seat") then break end task.wait(0.05) end
		if m.PrimaryPart then
			local _, yaw = cf:ToOrientation()
			B.model, B.heading, B.speed, B.steer = m, yaw, 0, 0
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
function B.update(dt, now, hum)
	for _, f in foam do
		if f.life > 0 then
			f.life -= dt
			local k = 1 - math.max(f.life, 0) / f.total
			f.at += f.drift * dt * (1 - k)
			local z = f.size * (0.35 + 1.1 * (1 - (1 - k) ^ 2))
			f.p.Size, f.p.Transparency = V(z, 0.06, z * 0.8), 0.25 + 0.75 * k
			f.p.CFrame = f.life > 0 and CFrame.new(f.at) * A(0, f.turn + k * 0.4, 0) or AWAY
		end
	end
	for _, f in smoke do
		if f.life > 0 then
			f.life -= dt
			local k = 1 - math.max(f.life, 0) / f.total
			f.at += V(0.8, 4.4 - 2 * k, 0.4) * dt
			local z = 0.7 + 1.9 * k
			f.p.Size, f.p.Transparency = V(z, z, z), 0.2 + 0.8 * k
			f.p.CFrame = f.life > 0 and CFrame.new(f.at) * A(k * 2 + f.turn, k + f.turn, 0) or AWAY
		end
	end
	if not B.alive() then
		B.riding = false
		Sound.loop("wash", 0)
		Sound.loop("engine", 0)
		return false
	end
	local hull, seat, kind = B.model.PrimaryPart, B.model:FindFirstChild("Seat"), B.kind
	local push, turn = hull:FindFirstChild("Push"), hull:FindFirstChild("Turn")
	if not (seat and push and turn) then return false end
	B.riding = seat.Occupant ~= nil and seat.Occupant == hum
	local throttle, steer = B.riding and seat.ThrottleFloat or 0, B.riding and seat.SteerFloat or 0
	local goal = throttle * kind.speed * (throttle < 0 and 0.35 or 1)
	B.speed += (goal - B.speed) * math.min(1, dt * (math.abs(goal) > math.abs(B.speed) and 0.85 or 1.3))
	B.steer += (steer - B.steer) * math.min(1, dt * 4)
	local ratio = math.clamp(B.speed / kind.speed, -1, 1)
	B.heading -= B.steer * kind.turn * dt * (math.abs(ratio) < 0.03 and 0.25 or 0.35 + 0.65 * math.abs(ratio)) * (ratio < -0.05 and -1 or 1)
	local dir = V(-sin(B.heading), 0, -math.cos(B.heading))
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

	local swell = 1 + math.abs(ratio) * 0.8
	local wave = sin(now * 1.05 + at.X * 0.05) * 0.16 + sin(now * 1.7 + at.Z * 0.07) * 0.09
	push.VectorVelocity = dir * B.speed + V(0, (0.1 + wave * swell + math.max(ratio, 0) * 0.35 - at.Y) * 7, 0)
	turn.CFrame = A(0, B.heading, 0) * A(rad(4.5) * math.max(ratio, 0) + sin(now * 1.3 + at.Z * 0.06) * 0.022 * swell, 0, -B.steer * rad(10) * math.abs(ratio) + sin(now * 0.95 + at.X * 0.05) * 0.028 * swell)

	-- wake, spray, smoke
	local fast = math.abs(B.speed)
	trail += fast * dt
	if trail > 2.6 and fast > 3 then
		trail = 0
		for _, n in {"SternL", "SternR"} do
			local a = hull:FindFirstChild(n)
			if a then
				local side = hull.CFrame.RightVector * (n == "SternL" and -1 or 1)
				splat(a.WorldPosition, side * (2 + fast * 0.09) - dir * 1, 1.5 + fast * 0.045, 1.1 + fast * 0.02)
			end
		end
	end
	if fast > 16 and now > sprayAt then
		sprayAt = now + 0.045
		local bow = hull:FindFirstChild("Bow")
		if bow then
			local s = rng:NextInteger(0, 1) * 2 - 1
			Weather.fling(bow.WorldPosition + hull.CFrame.RightVector * s * 0.9, hull.CFrame.RightVector * s * rng:NextNumber(5, 12) + dir * B.speed * 0.55 + V(0, rng:NextNumber(5, 11) * (0.5 + ratio * 0.6), 0), rng:NextNumber(0.2, 0.45), rng:NextNumber(0.3, 0.55))
		end
	end
	if kind.engine then
		puff -= dt * (B.riding and 1 + math.abs(ratio) * 2.4 or 0)
		if puff <= 0 and B.riding then
			puff = 0.55
			nextSmoke = nextSmoke % #smoke + 1
			local f, s = smoke[nextSmoke], hull:FindFirstChild("Smoke")
			if s then f.at, f.life, f.total, f.turn = s.WorldPosition, 1.7, 1.7, rng:NextNumber(0, 3) end
		end
	elseif B.riding and now > creakAt then
		creakAt = now + rng:NextNumber(3.5, 8)
		Sound.play("creak", {volume = 0.35, pitch = 0.7})
	end
	Sound.loop("wash", math.abs(ratio) * 0.75, 0.85 + math.abs(ratio) * 0.25)
	Sound.loop("engine", kind.engine and B.riding and 0.45 + 0.55 * math.abs(ratio) or 0, 0.75 + 0.55 * math.abs(ratio))
	return B.riding
end
return B
