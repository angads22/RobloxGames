-- Moves: a wheel full of them (B, or the little figure next to the graphics button), small ones when you just stand there,
-- a good shake when you come out of the water, and the fish you've caught held up high.
-- PuddleRig moves the body. This adds its part right after it, so PuddleRig doesn't have to know. Angles as in there: degrees, pitch + = a limb swings forward,
-- roll + = the right arm swings outward, Root pitch + = leaning back. A joint that a move doesn't mention keeps doing what it did.
local M = {name = nil} -- name: the move from the wheel you're doing right now
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, abs, max, min, clamp, floor, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.floor, math.pi
local D, TAU = PI / 180, PI * 2
local UIS, Pads, RunService, RS = game:GetService("UserInputService"), game:GetService("GuiService"), game:GetService("RunService"), game:GetService("ReplicatedStorage")
local function get(n) return require(script.Parent:WaitForChild(n)) end
local UI, Sound, Weather, Fish = get("PuddleUI"), get("PuddleSound"), get("PuddleWeather"), get("PuddleFish")
local rng = Random.new()

local function ease(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function hill(k) return sin(clamp(k, 0, 1) * PI) end -- up and down again
local function plateau(k) return ease(min(k, 1 - k) * 5) end -- up, stay there, down again
local function beat(t, was, gap) return floor(t / gap) ~= floor(was / gap) end
local JOINTS = {"Root", "Head", "RArm", "LArm", "RLeg", "LLeg"}
local function blank()
	local b = {on = {}}
	for _, j in JOINTS do b[j] = {0, 0, 0, 0, 0, 0} end
	return b
end
local function wipe(b)
	table.clear(b.on)
	for _, j in JOINTS do for i = 1, 6 do b[j][i] = 0 end end
end
local scale = 1 -- how much of a pose counts, while one slides into the next
local function put(b, j, p, y, r, px, py, pz)
	local c = b[j]
	c[1] += p * scale
	c[2] += (y or 0) * scale
	c[3] += (r or 0) * scale
	c[4] += (px or 0) * scale
	c[5] += (py or 0) * scale
	c[6] += (pz or 0) * scale
	b.on[j] = true
end
local function dip(b, d) -- bend your knees: the body goes down, the feet stay where they are
	put(b, "Root", 0, 0, 0, 0, -d)
	put(b, "RLeg", 0, 0, 0, 0, d)
	put(b, "LLeg", 0, 0, 0, 0, d)
end

---------------------------------------------------------------- the moves
-- time: it's over after that many seconds. Without it, it goes on until you walk away. free: needs both hands, the umbrella goes on your back meanwhile
-- walks: you can walk while you do it. afloat: also in a boat or in the water. lies: down on the ground, so it follows the slope
-- play(b, t, k, info): t = seconds, k = how much of it is over (0 to 1). fx(t, was, at): what else happens, was = t one frame ago, at = where you are
local STEPS = { -- the dance: eight beats of each. s swings from side to side
	function(b, s) -- step, step
		put(b, "Root", 0, 12 * s, 5 * s, 0.4 * s)
		put(b, "Head", 0, -14 * s, 4 * s)
		put(b, "RArm", 34 + 42 * s, 0, 22)
		put(b, "LArm", 34 - 42 * s, 0, -22)
		put(b, "RLeg", 0, 0, 14 * max(0, s), 0, 0.4 * max(0, -s))
		put(b, "LLeg", 0, 0, 14 * min(0, s), 0, 0.4 * max(0, s))
	end,
	function(b, s) -- point at the sky
		put(b, "Root", 0, -10 * s, 6 * s, 0.2 * s)
		put(b, "Head", 8 + 8 * s, -16 * s)
		put(b, "RArm", 20 - 20 * s, 0, 62 + 88 * s)
		put(b, "LArm", -14, 0, -38)
		put(b, "RLeg", 0, 0, 7)
		put(b, "LLeg", 12 * max(0, s), 0, -7, 0, 0.3 * max(0, s))
	end,
	function(b, s) -- the swimmer
		put(b, "Root", -10, 14 * s, 0)
		put(b, "Head", 10, -12 * s)
		put(b, "RArm", 95 + 78 * s, 0, 6)
		put(b, "LArm", 95 - 78 * s, 0, -6)
		put(b, "RLeg", 14 - 14 * s, 0, 3)
		put(b, "LLeg", 14 + 14 * s, 0, -3)
	end,
	function(b, s) -- hands in the air
		put(b, "Root", 3, 0, 8 * s, 0.3 * s)
		put(b, "Head", 10, 0, 9 * s)
		put(b, "RArm", 0, 0, 156 + 18 * s)
		put(b, "LArm", 0, 0, -156 + 18 * s)
		put(b, "RLeg", 0, 0, 5 - 8 * s)
		put(b, "LLeg", 0, 0, -5 - 8 * s)
	end,
}
local TUNE = {{0, 7, 4, 7}, {9, 7, 4, 2}, {5, 12, 9, 12}, {14, 12, 9, 7}, {-3, 4, 0, 4}, {7, 4, 0, 2}, {2, 9, 7, 11}, {14, 11, 7, 4}} -- a second each
local ROBOT = { -- right arm pitch and roll, left arm pitch and roll, head, body turn, body lean
	{90, 0, 0, 0, 0, 0, 0}, {90, 0, 90, 0, 38, 0, 0}, {90, 0, 165, 0, 38, 24, 0}, {0, 92, 165, 0, -38, 24, 0}, {0, 92, 0, -92, -38, -24, 0}, {0, 150, 0, -30, 0, -24, -14}, {0, 30, 0, -150, 0, 0, -14}, {90, 0, 90, 0, 0, 0, 0},
}
local MOVES = {
	Wave = {time = 2.6, walks = true, afloat = true, play = function(b, t)
		put(b, "LArm", 6, 0, -152 - 20 * sin(t * 11))
		put(b, "Head", 3, 8, -6 * sin(t * 5.5))
	end},
	Cheer = {time = 2.5, play = function(b, t)
		local j = abs(sin(t * 6.2))
		put(b, "Root", 5 * j, 0, 0, 0, 1.1 * j)
		put(b, "Head", 12)
		put(b, "RArm", 0, 0, 158 + 14 * sin(t * 12.4))
		put(b, "LArm", 0, 0, -158 - 14 * sin(t * 12.4 + 1))
		put(b, "RLeg", 18 * j, 0, 3 + 7 * j)
		put(b, "LLeg", -12 * j, 0, -3 - 7 * j)
	end, fx = function(t, was) if was == 0 then Sound.tune({0, 4, 7, 12}, 0.09, 0.7) end end},
	Dance = {free = true, play = function(b, t)
		local q = t / 0.5
		local n, w = q // 8, ease((q % 8 - 7.4) / 0.6) -- the last bit of each already slides into the next
		local s = sin(q * PI)
		scale = 1 - w
		STEPS[n % 4 + 1](b, s)
		scale = w
		STEPS[(n + 1) % 4 + 1](b, s)
		scale = 1
		dip(b, 0.22 * abs(cos(q * PI)))
	end, fx = function(t, was) if t > 0.5 and beat(t, was, 1) then Sound.tune(TUNE[floor(t) % 8 + 1], 0.25, 0.38) end end},
	Robot = {free = true, play = function(b, t)
		local n = floor(t / 0.42)
		local f, from, to = ease((t - n * 0.42) / 0.1), ROBOT[(n - 1) % 8 + 1], ROBOT[n % 8 + 1]
		local v = {}
		for i = 1, 7 do v[i] = from[i] + (to[i] - from[i]) * f end
		put(b, "RArm", v[1], 0, v[2])
		put(b, "LArm", v[3], 0, v[4])
		put(b, "Head", 0, v[5])
		put(b, "Root", v[7], v[6])
		put(b, "RLeg", -v[7], 0, 2)
		put(b, "LLeg", -v[7], 0, -2)
	end, fx = function(t, was) if beat(t, was, 0.42) then Sound.play("click", {pitch = 0.6 + 0.12 * (floor(t / 0.42) % 4), volume = 0.6}) end end},
	Flip = {time = 1.15, play = function(b, _, k)
		local x = clamp((k - 0.2) / 0.6, 0, 1)
		local low, tuck = k < 0.2 and hill(k / 0.2) or k > 0.8 and hill((k - 0.8) / 0.2) or 0, hill(x)
		put(b, "Root", x < 1 and 360 * (0.35 * x + 0.65 * ease(x)) or 0, 0, 0, 0, 21 * x * (1 - x))
		put(b, "Head", -22 * tuck)
		put(b, "RArm", 60 * tuck - 34 * low, 0, 10)
		put(b, "LArm", 60 * tuck - 34 * low, 0, -10)
		put(b, "RLeg", 76 * tuck, 0, 2, 0, 0.3 * tuck, -0.2 * tuck)
		put(b, "LLeg", 76 * tuck, 0, -2, 0, 0.3 * tuck, -0.2 * tuck)
		dip(b, 0.6 * low)
	end, fx = function(t, was, at)
		if was < 0.2 and t >= 0.2 then Sound.play("whoosh", {pitch = 1.25, volume = 0.8}) end
		if was < 0.92 and t >= 0.92 then Sound.play("step", {pitch = 0.7, volume = 1.4}) end
	end},
	Twirl = {walks = true, open = true, play = function(b, t, _, info)
		if info.going then return end
		local s = sin(t * 2.4)
		put(b, "Root", 0, 5 * s, 4 * s, 0.12 * s)
		put(b, "Head", 5, -8 * s, 8 * s)
		put(b, "LArm", -12, 0, -36)
		put(b, "RLeg", 0, 0, 2 - 3 * s)
		put(b, "LLeg", 9 * max(0, s), 0, -2 - 3 * s, 0, 0.2 * max(0, s))
	end},
	Sit = {lies = true, play = function(b, t)
		put(b, "Root", 8, 0, 0, 0, -1.55)
		put(b, "Head", 2 * sin(t * 0.9), 14 * sin(t * 0.43))
		put(b, "RArm", -40, 0, 12)
		put(b, "LArm", -40, 0, -12)
		put(b, "RLeg", 82 + 5 * sin(t * 2.1), 0, 6)
		put(b, "LLeg", 82 + 5 * sin(t * 2.1 + 2), 0, -6)
	end},
	Nap = {free = true, lies = true, play = function(b, t)
		local br = sin(t * 1.9)
		put(b, "Root", 90, 0, 0, 0, -2.5 + 0.05 * br)
		put(b, "Head", -6, 10, 0)
		put(b, "RArm", 172, 0, -16)
		put(b, "LArm", 24 + 2 * br, 0, 30)
		put(b, "RLeg", 16, 0, -7)
		put(b, "LLeg", 2, 0, -4)
	end},
	Flop = {free = true, lies = true, play = function(b, t)
		local f = t % 0.62 / 0.62
		local s, fin = sin(f * TAU), 44 + 30 * sin(f * TAU * 2)
		put(b, "Root", -90 + 12 * s, 0, 24 * sin(t * 1.7), 0, -2.45 + 1.2 * hill(f))
		put(b, "Head", 14 + 26 * cos(f * TAU))
		put(b, "RArm", 10, 0, fin)
		put(b, "LArm", 10, 0, -fin)
		put(b, "RLeg", -12 - 34 * s, 0, 3)
		put(b, "LLeg", -12 - 34 * s, 0, -3)
	end, fx = function(t, was, at)
		if beat(t, was, 0.62) then
			Sound.play("flap", {pitch = rng:NextNumber(1.1, 1.5), volume = 0.7})
			if floor(t / 0.62) % 2 == 0 then Weather.crown(at - V(0, 2.7, 0), 0.2, 1.4) end
		end
	end},
}
local ORDER = {"Wave", "Cheer", "Dance", "Robot", "Flip", "Twirl", "Sit", "Nap", "Flop"}
local LITTLE = { -- what you do when nothing happens. They leave the right arm alone, that's where the umbrella is
	{time = 3.4, play = function(b, _, k) -- who's there?
		put(b, "Head", 2 * hill(k), 50 * sin(k * TAU))
		put(b, "Root", 0, 7 * sin(k * TAU))
	end},
	{time = 3, play = function(b, t, k) -- is it raining?
		local h = plateau(k)
		put(b, "Head", 24 * h, 6 * h)
		put(b, "LArm", 80 * h, 0, -8 * h)
		put(b, "Root", 3 * h)
	end},
	{time = 1.6, play = function(b, _, k) -- kick a stone
		local back, forth = hill(k / 0.4), hill((k - 0.35) / 0.5)
		put(b, "RLeg", 52 * forth - 26 * back)
		put(b, "LArm", 22 * forth - 12 * back, 0, -8)
		put(b, "Root", 4 * forth)
		put(b, "Head", -12 * plateau(k))
	end},
	{time = 2.8, play = function(b, t, k) -- stretch
		local h = plateau(k)
		put(b, "LArm", 0, 0, -168 * h)
		put(b, "Root", 2 * h, 0, 9 * h)
		put(b, "Head", 12 * h, 0, 6 * h)
		put(b, "RLeg", 0, 0, -9 * h)
		put(b, "LLeg", 0, 0, -9 * h)
	end},
	{time = 3, play = function(b, t, k) -- well, are we going somewhere?
		local h = plateau(k)
		put(b, "LArm", -14 * h, 0, -38 * h)
		put(b, "RLeg", 13 * h * abs(sin(t * 7)))
		put(b, "Head", -4 * h, 12 * h, 7 * h)
	end},
}
local SHAKE = {time = 0.95, play = function(b, t, k) -- like a dog
	local h = hill(k)
	local q = sin(t * 44) * h
	put(b, "Root", -6 * h, 20 * q, 5 * q)
	put(b, "Head", -8 * h, -34 * q, 14 * q)
	put(b, "RArm", 0, 0, 40 * h + 18 * q)
	put(b, "LArm", 0, 0, 18 * q - 40 * h)
	put(b, "RLeg", 0, -20 * q, 3)
	put(b, "LLeg", 0, -20 * q, -3)
end, fx = function(t, was, at)
	if was == 0 then Sound.play("flap", {pitch = 1.7, volume = 0.6}) end
	for _, s in {0.15, 0.4, 0.62} do if was < s and t >= s then Weather.crown(at + V(0, 0.6, 0), 0.35, 1.6) end end
end}
local TROPHY = {time = 2.5, walks = true, afloat = true, play = function(b, t, _, info)
	put(b, "LArm", 8, 0, -166 + 5 * sin(t * 9))
	put(b, "Head", 18, 18)
	if info.land and not info.going and t < 1.1 then
		local j = abs(sin(t * 5.7))
		put(b, "Root", 4 * j, 0, 0, 0, 0.8 * j)
		put(b, "RLeg", 14 * j, 0, 4 * j)
		put(b, "LLeg", -10 * j, 0, -4 * j)
	end
end}

---------------------------------------------------------------- putting them on the body
local body, want, own = nil, false, nil -- the rig / should the umbrella be open? / how PuddleRig opens it
local now, t, after = nil, 0, nil -- the move / for how long / what to do with the umbrella afterwards: true = back in your hand, false = back on your back
local buf, val, from, W, warm = blank(), blank(), blank(), {}, {} -- what the move says / what you see / what you saw when it began / how much of it, for each joint
local info = {land = false, going = false, air = 0, tilt = 0, low = 0}
local still, bored, wet, drip = 0, 9, false, 0
local spin = 0
local prize

local function finish(mine) -- mine: you've reached for the umbrella yourself, so leave it alone
	local m = now
	now, M.name, still, bored = nil, nil, 0, rng:NextNumber(7, 14)
	if m.open then body:shelter(want) end
	if after ~= nil and not mine then
		if body.inWater then body.before = after else body:hold(after) end
	end
	after = nil
end
local function start(m, name)
	if now then if now.free and m.free then now = nil else finish() end end
	for _, j in JOINTS do
		warm[j] = (W[j] or 0) > 0.05
		for i = 1, 6 do from[j][i] = val[j][i] end
	end
	now, t, M.name = m, 0, name
	if m.free and body.held then
		after = true
		body:hold(false)
	elseif m.open then
		if not body.held then after = false end
		body:shelter(want)
		body:hold(true)
	end
end
local function can(m) return info.land and info.air < 0.2 or m.afloat end
function M.play(name) -- once more to stop
	local m = MOVES[name]
	if not body or not m then return end
	if now == m then finish() elseif can(m) then start(m, name) else Sound.play("bonk", {volume = 0.3, pitch = 1.4}) end
end
function M.caught(kind) -- hold it up
	if prize then prize.m:Destroy() end
	prize = {m = Fish.body(kind, 2.6), ray = kind.model == "Stormray"}
	for _, l in prize.m:GetDescendants() do if l:IsA("Light") then l:Destroy() end end
	prize.m.Parent = workspace
	if body then start(TROPHY) end
end
local function drop()
	if not prize then return end
	prize.m:Destroy()
	prize = nil
	Sound.play("pop", {pitch = 0.8, volume = 0.7}) -- into the bag
end

local function write(rig, j, w)
	local a, b, p = rig.out[j], val[j], rig.joints[j]
	local q = {}
	for i = 1, 6 do q[i] = a[i] + (b[i] - a[i]) * w end
	p.motor.Transform = p.into * C(q[4], q[5], q[6]) * A(q[1] * D, q[2] * D, q[3] * D) * p.out
end
local function adopt(rig) -- a new body
	body, now, M.name, after, spin, wet, drip = rig, nil, nil, nil, 0, false, 0
	own = rig.shelter
	rig.shelter = function(self, on) -- to twirl it, it has to be open
		want = on
		own(self, on or now ~= nil and now.open == true)
	end
	for _, j in JOINTS do W[j] = 0 end
	drop()
end
-- every frame, right after rig:update. quiet: you're busy with something else, so no fooling around
function M.update(dt, rig, act, hum, hrp, quiet)
	if rig ~= body then adopt(rig) end
	local flat = V(act.vel.X, 0, act.vel.Z).Magnitude
	info.land, info.going = act.mode == "land" and not act.fly, hum.MoveDirection.Magnitude > 0.05 or flat > 4
	info.air = act.grounded and 0 or info.air + dt
	if info.land then
		if wet then wet, drip = false, 3 end
		drip = max(0, drip - dt)
	else
		wet = act.mode ~= "sit"
	end
	if now then
		local m = now
		if m.free and rig.held or m.open and not rig.held then finish(true) -- you've taken it out or put it away
		elseif not can(m) or info.going and not m.walks or m.time and t >= m.time then finish() end
	end
	if not now then
		if info.land and info.air == 0 and not info.going then
			still += dt
			if drip > 0 and drip < 2.65 then
				drip = 0
				start(SHAKE)
			elseif still > bored and not quiet then
				start(LITTLE[rng:NextInteger(1, #LITTLE)])
			end
		else
			still = 0
		end
	end

	wipe(buf)
	if now then
		local was = t
		t += dt
		if now.fx then now.fx(t, was, hrp.Position) end
		now.play(buf, t, now.time and min(t / now.time, 1) or 0, info)
		if now.lies then -- flat on the ground, also on a slope
			local hit = workspace:Raycast(hrp.Position, V(0, -7, 0), Fish.query)
			local k = min(1, dt * 8)
			info.tilt += ((hit and math.asin(clamp(hit.Normal:Dot(hrp.CFrame.LookVector), -0.7, 0.7)) / D or 0) - info.tilt) * k
			info.low += ((hit and clamp(hit.Distance - 3, -1, 1) or 0) - info.low) * k
			put(buf, "Root", -info.tilt, 0, 0, 0, -info.low)
		else
			info.tilt, info.low = 0, 0
		end
	end
	local q, slide = 1 - math.exp(-dt * 13), ease(t / 0.24)
	for _, j in JOINTS do
		local goal = buf.on[j] and 1 or 0
		if j == "RArm" then goal *= (1 - clamp(rig.G.a, 0, 1)) * (1 - clamp(rig.wet.x, 0, 1)) end -- it belongs to the umbrella
		W[j] += (goal - W[j]) * q
		if buf.on[j] then
			local a, b, c = from[j], buf[j], val[j]
			for i = 1, 6 do c[i] = warm[j] and a[i] + (b[i] - a[i]) * slide or b[i] end
		elseif W[j] < 0.004 then
			W[j] = 0
		end
		if W[j] > 0 then write(rig, j, W[j]) end
	end

	-- the twirl
	if now and now.open then spin += dt * TAU * 0.8 * ease(t / 1.5)
	elseif spin ~= 0 then -- on to where it started
		local stop = math.ceil(spin / TAU - 0.02) * TAU
		spin += (stop - spin) * min(1, dt * 7)
		if stop - spin < 0.02 then spin = 0 end
	end
	if spin ~= 0 and rig.shownOpen then rig.openHold.Transform *= A(0, spin, 0) end
	if prize and now ~= TROPHY then drop() end
end

---------------------------------------------------------------- the fish in your hand, and the z z z
local zzz = Instance.new("BillboardGui")
zzz.Name, zzz.Size, zzz.StudsOffsetWorldSpace, zzz.LightInfluence, zzz.Enabled, zzz.ResetOnSpawn, zzz.MaxDistance = "Zzz", UDim2.fromOffset(120, 120), V(0, 2.6, 0), 0, false, false, 120
zzz.Parent = UI.gui.Parent
local letters = {}
for i = 1, 3 do letters[i] = UI.text(zzz, {Text = "z", AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(40, 40), FontFace = UI.SIGN, TextSize = 24}, 2) end
RunService.PreRender:Connect(function()
	if prize and body and body.torso.Parent then
		local arm = body.char:FindFirstChild("Left Arm")
		if arm then
			local k = ease((t - TROPHY.time + 0.25) / 0.25) -- at the end it goes into the bag
			local at = (arm.CFrame * C(0, -1.2, 0)).Position + V(0, 0.75, 0)
			at = at:Lerp(body.torso.Position, k)
			Fish.pose(prize.m, CFrame.lookAlong(at, -body.hrp.CFrame.RightVector) * A(0, 0, 0.12 * sin(t * 13)), t * 2.2, prize.ray)
		end
	end
	local on = now == MOVES.Nap and body ~= nil and t > 0.8
	if zzz.Enabled ~= on then zzz.Enabled, zzz.Adornee = on, on and body.char:FindFirstChild("Head") or nil end
	if on then
		for i, l in letters do
			local u = (t * 0.32 + i / 3) % 1
			l.Position, l.TextSize = UDim2.fromScale(0.4 + 0.35 * u + 0.05 * sin(t * 2 + i), 1 - 0.85 * u), 14 + 20 * u
			local gone = max(ease((u - 0.65) / 0.35), 1 - ease(u / 0.15))
			l.TextTransparency = gone
			local line = l:FindFirstChildOfClass("UIStroke")
			if line then line.Transparency = gone end
		end
	end
end)

---------------------------------------------------------------- the wheel: a little figure shows each move
local U, V2, rgb = UDim2.fromOffset, Vector2.new, Color3.fromRGB
local SPOT = {Head = {C(0, 1, 0), C(0, 0.5, 0)}, RArm = {C(1, 0.5, 0), C(0.5, -0.5, 0)}, LArm = {C(-1, 0.5, 0), C(-0.5, -0.5, 0)}, RLeg = {C(1, -1, 0), C(-0.5, -1, 0)}, LLeg = {C(-1, -1, 0), C(0.5, -1, 0)}} -- where the limbs of a Roblox body hang
local PAINT = {Head = rgb(245, 205, 48), RArm = rgb(245, 205, 48), LArm = rgb(245, 205, 48), Root = rgb(13, 105, 172), RLeg = rgb(75, 151, 75), LLeg = rgb(75, 151, 75)}
local function figure(parent, name)
	local m = MOVES[name]
	local v = Instance.new("ViewportFrame")
	v.Name, v.BackgroundTransparency, v.Size, v.Position, v.ZIndex = "Figure", 1, UDim2.new(1, -8, 1, -8), U(4, 4), 2
	v.Ambient, v.LightColor, v.LightDirection = rgb(176, 180, 192), rgb(255, 255, 255), V(-0.6, -1.4, 1)
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	local look = m.lies and V(0, -1.7, 0) or V(0, m.open and 1 or name == "Flip" and 0.9 or name == "Cheer" and 0.6 or 0.2, 0)
	cam.CFrame = CFrame.lookAt(look + (m.lies and V(-11, 6, -9) or V(-4, 2.5, -16)).Unit * (m.open and 23 or name == "Flip" and 24 or name == "Cheer" and 19 or 16), look)
	cam.Parent, v.CurrentCamera = v, cam
	local parts, world = {}, Instance.new("WorldModel")
	for _, j in JOINTS do
		local p = Instance.new("Part")
		p.Size, p.Color, p.Material, p.Anchored, p.TopSurface, p.BottomSurface = j == "Root" and V(2, 2, 1) or j == "Head" and V(2, 1, 1) or V(1, 2, 1), PAINT[j], Enum.Material.SmoothPlastic, true, Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if j == "Head" then
			local mesh, face = Instance.new("SpecialMesh"), Instance.new("Decal")
			mesh.MeshType, mesh.Scale, mesh.Parent = Enum.MeshType.Head, V(1.25, 1.25, 1.25), p
			face.Texture, face.Face, face.Parent = "rbxasset://textures/face.png", Enum.NormalId.Front, p
		end
		p.Parent, parts[j] = world, p
	end
	local brolly
	if m.open then
		brolly = RS:WaitForChild("LowPolyKit"):WaitForChild("Open1").Core:Clone()
		brolly.Anchored, brolly.Parent = true, world
	end
	world.Parent, v.Parent = v, parent
	local b = blank()
	return function(time)
		wipe(b)
		local s = m.time and time % (m.time + 0.5) or time
		if not m.time or s < m.time then m.play(b, s, m.time and s / m.time or 0, {}) end
		if m.open then put(b, "RArm", 72, 0, 6) end
		local function at(j) local c = b[j] return C(c[4], c[5], c[6]) * A(c[1] * D, c[2] * D, c[3] * D) end
		local torso = at("Root")
		parts.Root.CFrame = torso
		for j, e in SPOT do parts[j].CFrame = torso * e[1] * at(j) * e[2] end
		if brolly then brolly.CFrame = C((parts.RArm.CFrame * C(0, -1, 0)).Position + V(0, 2.1, 0)) * A(0, time * TAU * 0.8, 0.1) end
	end
end
local WIDE, RING, SIZE = 470, 182, 92
local wheel = UI.make("Frame", {Name = "Moves", AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, workspace.CurrentCamera.ViewportSize.Y < 500 and 0.5 or 0.46), Size = U(WIDE, WIDE), BackgroundTransparency = 1, Visible = false}, UI.root)
wheel:SetAttribute("Window", true) -- so PuddleUI keeps it in the middle
local buttons, figures = {}, nil
for i, name in ORDER do
	local a = (i - 1) / #ORDER * TAU - PI / 2
	local spot = U(WIDE / 2 + cos(a) * RING - SIZE / 2, WIDE / 2 + sin(a) * RING - SIZE / 2)
	local b = UI.puddle(wheel, name, SIZE, spot)
	UI.text(b, {Name = "Word", Text = name, AnchorPoint = V2(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -2), Size = U(110, 24), FontFace = UI.SIGN, TextSize = 21, ZIndex = 5}, 3)
	buttons[i] = {b = b, spot = spot, name = name}
	b.MouseEnter:Connect(function() b.BackgroundColor3 = Color3.new(1, 1, 1) end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = UI.MIST end)
end
local anyOpen, closeAll = UI.anyOpen, UI.closeAll -- the other windows don't know this one
local function show(yes)
	if wheel.Visible == yes then return end
	if yes then
		closeAll()
		if not figures then
			figures = {}
			for i, e in buttons do figures[i] = figure(e.b, e.name) end
		end
		for _, e in buttons do -- they fly out of the middle
			e.b.Position = U(WIDE / 2 - SIZE / 2, WIDE / 2 - SIZE / 2)
			UI.tween(e.b, 0.3, {Position = e.spot}, Enum.EasingStyle.Back)
		end
	end
	wheel.Visible = yes
	UI.root.Hint.Visible = not yes and anyOpen() == nil
	UI.sound(yes and "open" or "close")
	if UIS.PreferredInput == Enum.PreferredInput.Gamepad then Pads.SelectedObject = yes and buttons[1].b or nil end
end
for _, e in buttons do
	e.b.Activated:Connect(function()
		show(false)
		M.play(e.name)
	end)
end
function UI.anyOpen() return wheel.Visible and "Moves" or anyOpen() end
function UI.closeAll() show(false) closeAll() end
for _, w in UI.root:GetChildren() do
	if w:GetAttribute("Window") and w ~= wheel then w:GetPropertyChangedSignal("Visible"):Connect(function() if w.Visible then show(false) end end) end
end
local clock, drawn = 0, 0
RunService.RenderStepped:Connect(function(dt)
	if not wheel.Visible then return end
	clock += dt
	if clock - drawn < 1 / 40 then return end
	drawn = clock
	for _, f in figures do f(clock) end
end)

local button = UI.puddle(UI.MapButton.Parent, "MovesButton", 46, UI.MapButton.Position + U(108, 0))
figure(button, "Wave")(0.4)
UI.badge(button, "B").Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
button.Visible = UI.MapButton.Visible
UI.MapButton:GetPropertyChangedSignal("Visible"):Connect(function() button.Visible = UI.MapButton.Visible end) -- the tutorial hides them
local function toggle() if wheel.Visible or button.Visible then show(not wheel.Visible) end end
button.Activated:Connect(toggle)
local action = Instance.new("InputAction")
action.Name = "Moves"
for name, code in {Key = Enum.KeyCode.B, Pad = Enum.KeyCode.DPadLeft} do
	local b = Instance.new("InputBinding")
	b.Name, b.KeyCode, b.Parent = name, code, action
end
action.Parent = RS:WaitForChild("PuddleInput")
action.Pressed:Connect(toggle)
return M
