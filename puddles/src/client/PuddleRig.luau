-- R6 animator. Every pose is a layer; layers cross-fade with smooth weights, so nothing ever snaps.
-- The umbrella is jointed to the body, so it can't lag behind the hand.
-- All angles are in degrees: pitch + = limb swings forward, roll + = right arm swings outward.
local Rig = {}
Rig.__index = Rig
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, exp, abs, max, min, clamp, PI = math.sin, math.cos, math.exp, math.abs, math.max, math.min, math.clamp, math.pi
local D = PI / 180

local JOINTS = {Root = "RootJoint", Head = "Neck", RArm = "Right Shoulder", LArm = "Left Shoulder", RLeg = "Right Hip", LLeg = "Left Hip"}
local LAYERS = {"idle", "run", "rise", "fall", "sit", "float", "swim", "drag", "heave", "tow"}

local function ease(x)
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function mix(a, b, t) return a + (b - a) * t end
-- critically damped follow: smooth start, smooth stop, same result at any frame rate
local function chase(s, goal, w, dt)
	local d, e = s.x - goal, exp(-w * dt)
	local k = (s.v + w * d) * dt
	s.x, s.v = goal + (d + k) * e, (s.v - w * k) * e
	return s.x
end

---------------------------------------------------------------- keyframed curves (eased, no overshoot between keys)
local function curve(T, X, loop)
	local n, M = #T, {}
	for i = 1, n do
		local a, b = i - 1, i + 1
		local ta, xa, tb, xb = T[a], X[a], T[b], X[b]
		if loop and i == 1 then ta, xa = T[n - 1] - 1, X[n - 1] elseif loop and i == n then tb, xb = T[2] + 1, X[2] end
		if not ta or not tb then
			M[i] = 0
		else
			local h0, h1 = T[i] - ta, tb - T[i]
			local s0, s1 = (X[i] - xa) / h0, (xb - X[i]) / h1
			if s0 * s1 <= 0 then
				M[i] = 0
			else
				local m, cap = (s0 * h1 + s1 * h0) / (h0 + h1), 3 * min(abs(s0), abs(s1))
				M[i] = clamp(m, -cap, cap)
			end
		end
	end
	return {T = T, X = X, M = M, n = n}
end
local function sample(c, t)
	local T, X, M, n = c.T, c.X, c.M, c.n
	if t >= T[n] then return X[n] end
	if t <= T[1] then return X[1] end
	local i = 1
	while T[i + 1] < t do i += 1 end
	local h = T[i + 1] - T[i]
	local u = (t - T[i]) / h
	local u2, u3 = u * u, u * u * u
	return (2 * u3 - 3 * u2 + 1) * X[i] + (u3 - 2 * u2 + u) * h * M[i] + (3 * u2 - 2 * u3) * X[i + 1] + (u3 - u2) * h * M[i + 1]
end

---------------------------------------------------------------- umbrella moves, timed from Fisch
-- p y r = right arm, px py pz = shoulder shift, ux uz = umbrella angle, h = on back (0) / in hand (1),
-- o = how open it is, a = how much the right arm belongs to the umbrella, ty = body twist
local CLIPS = {
	-- reach over the shoulder, pause, whip it over the top, dip too low, drift back up
	equip = {
		p = {{0.09, 92}, {0.18, 196}, {0.28, 208}, {0.36, 165}, {0.44, 64}, {0.51, 12}, {0.88, 24}},
		r = {{0.09, 64}, {0.18, 16}, {0.28, 8}, {0.44, 14}, {0.51, 20}, {0.88, 15}},
		px = {{0.18, -0.1}, {0.28, -0.15}, {0.46, 0}}, py = {{0.18, 0.16}, {0.28, 0.18}, {0.46, 0}}, pz = {{0.28, 0.12}, {0.46, -0.1}, {0.88, 0}},
		ux = {{0.21, 0}, {0.31, 180}, {0.38, 182}, {0.44, 140}, {0.50, 66}, {0.56, 40}, {0.94, 58}},
		uz = {{0.16, -48}, {0.23, -84}, {0.29, -89}, {0.34, -74}, {0.40, -30}, {0.46, 8}, {0.52, 23}, {0.94, 19}},
		h = {{0.15, 0}, {0.22, 1}}, ty = {{0.18, 7}, {0.28, 9}, {0.50, -7}, {0.88, 0}},
	},
	-- same thing in the rain, then it swings up and pops open
	equipOpen = {
		p = {{0.09, 92}, {0.18, 196}, {0.28, 208}, {0.36, 165}, {0.44, 64}, {0.52, 14}, {0.62, 20}, {0.82, 82}, {1.02, 72}},
		r = {{0.09, 64}, {0.18, 16}, {0.28, 8}, {0.44, 14}, {0.52, 20}, {0.82, 8}, {1.02, 6}},
		px = {{0.18, -0.1}, {0.28, -0.15}, {0.46, 0}}, py = {{0.18, 0.16}, {0.28, 0.18}, {0.46, 0}}, pz = {{0.28, 0.12}, {0.46, -0.1}, {0.88, 0}},
		ux = {{0.21, 0}, {0.31, 180}, {0.38, 182}, {0.44, 140}, {0.50, 66}, {0.57, 42}, {0.65, 56}, {0.82, 172}, {0.93, 201}, {1.12, 192}},
		uz = {{0.16, -48}, {0.23, -84}, {0.29, -89}, {0.34, -74}, {0.40, -30}, {0.46, 8}, {0.52, 23}, {0.65, 18}, {0.82, -4}, {1.05, -12}},
		h = {{0.15, 0}, {0.22, 1}}, o = {{0.70, 0}, {0.86, 1.1}, {1, 1}}, ty = {{0.18, 7}, {0.28, 9}, {0.50, -7}, {0.88, 0}},
	},
	raise = {
		p = {{0.13, 13}, {0.34, 82}, {0.54, 72}}, r = {{0.34, 8}, {0.54, 6}}, px = {{0.2, 0}}, py = {{0.2, 0}}, pz = {{0.2, 0}},
		ux = {{0.13, 44}, {0.34, 176}, {0.45, 201}, {0.64, 192}}, uz = {{0.34, -4}, {0.6, -12}}, h = {{0.1, 1}}, o = {{0.22, 0}, {0.38, 1.1}, {0.52, 1}}, ty = {{0.2, 0}},
	},
	lower = {
		p = {{0.12, 78}, {0.38, 18}, {0.66, 24}}, r = {{0.4, 17}, {0.66, 15}}, px = {{0.2, 0}}, py = {{0.2, 0}}, pz = {{0.2, 0}},
		ux = {{0.12, 186}, {0.40, 46}, {0.70, 58}}, uz = {{0.40, 20}, {0.7, 19}}, h = {{0.1, 1}}, o = {{0.05, 1}, {0.2, 0}}, ty = {{0.2, 0}},
	},
	stow = {
		p = {{0.15, 110}, {0.27, 196}, {0.37, 205}, {0.51, 108}, {0.68, 10}}, r = {{0.27, 12}, {0.37, 12}, {0.51, 60}, {0.68, 8}},
		px = {{0.27, -0.1}, {0.5, 0}}, py = {{0.27, 0.16}, {0.5, 0}}, pz = {{0.37, 0.1}, {0.5, 0}},
		ux = {{0.15, 140}, {0.23, 180}, {0.29, 180}, {0.37, 0}}, uz = {{0.15, 2}, {0.23, -58}, {0.29, -89}, {0.37, -89}, {0.46, -48}},
		h = {{0.35, 1}, {0.46, 0}}, o = {{0.14, 0}}, a = {{0.54, 1}, {0.78, 0}}, ty = {{0.27, 7}, {0.55, 0}},
	},
	release = {
		p = {{0.12, 90}, {0.3, 10}}, r = {{0.12, 55}, {0.3, 8}}, px = {{0.2, 0}}, py = {{0.2, 0}}, pz = {{0.2, 0}},
		ux = {{0.1, 0}}, uz = {{0.1, -48}}, h = {{0.1, 0}}, o = {{0.1, 0}}, a = {{0.15, 1}, {0.4, 0}}, ty = {{0.2, 0}},
	},
}
local CLOSED = {p = 24, y = 0, r = 15, px = 0, py = 0, pz = 0, ux = 58, uz = 19, h = 1, o = 0, a = 1, ty = 0}

---------------------------------------------------------------- the poses
local function put(b, j, p, y, r, px, py, pz)
	local c = b[j]
	c[1], c[2], c[3], c[4], c[5], c[6] = p, y or 0, r or 0, px or 0, py or 0, pz or 0
end
local POSE = {}
function POSE.idle(b, _, t)
	local br = sin(t * 1.7)
	put(b, "Root", -0.5, 0, 0.5 * sin(t * 0.7), 0, 0.03 * br)
	put(b, "Head", 1.5 * br, 3 * sin(t * 0.33))
	put(b, "RArm", 2 * sin(t * 1.7 - 0.7), 0, 3.5 + 1.3 * br, 0, 0.02 * br)
	put(b, "LArm", 2 * sin(t * 1.7 - 0.7), 0, -3.5 - 1.3 * br, 0, 0.02 * br)
	put(b, "RLeg", 0.5, 0, 1.5, 0, -0.03 * br)
	put(b, "LLeg", 0.5, 0, -1.5, 0, -0.03 * br)
end
function POSE.run(b, g)
	local f = g.stride
	local s, c, lag = sin(f), cos(f), sin(f - 0.22)
	put(b, "Root", -9, -5 * s, 1.4 * c, 0, 0.05 - 0.07 * cos(2 * f))
	put(b, "Head", 6, 4 * s)
	put(b, "RLeg", 9 + 42 * s, 0, 1, 0, 0.24 * max(0, c), -0.2 * max(0, c))
	put(b, "LLeg", 9 - 42 * s, 0, -1, 0, 0.24 * max(0, -c), -0.2 * max(0, -c))
	put(b, "RArm", 8 - 40 * lag, 0, 6)
	put(b, "LArm", 8 + 40 * lag, 0, -6)
end
function POSE.rise(b)
	put(b, "Root", -5)
	put(b, "Head", 7)
	put(b, "RArm", -28, 0, 20)
	put(b, "LArm", -20, 0, -22)
	put(b, "RLeg", 34, 0, 1, 0, 0.4, -0.35)
	put(b, "LLeg", -14, 0, -2)
end
function POSE.fall(b, _, t)
	put(b, "Root", -7)
	put(b, "Head", -5)
	put(b, "RArm", 12, 0, 70 + 7 * sin(t * 5))
	put(b, "LArm", 12, 0, -70 - 7 * sin(t * 5 + 0.8))
	put(b, "RLeg", 15, 0, 5, 0, 0.12, -0.1)
	put(b, "LLeg", -12, 0, -5)
end
function POSE.sit(b, g, t) -- in a boat: legs out, one hand steering
	local lean = g.steer * 7
	put(b, "Root", -2 + 1.2 * sin(t * 1.3), 0, -lean * 0.5)
	put(b, "Head", 3, -g.steer * 16, lean * 0.4)
	put(b, "RArm", 44 + 3 * sin(t * 1.3), 0, 6 + g.steer * 20)
	put(b, "LArm", 30 + 2 * sin(t * 1.3 - 0.4), 0, -7)
	put(b, "RLeg", 88, 0, 4)
	put(b, "LLeg", 88, 0, -4)
end
function POSE.float(b, _, t)
	local e = sin(t * 2.5)
	put(b, "Root", -10 + 3 * sin(t * 1.1), 3 * sin(t * 0.6), 2.5 * sin(t * 0.9), 0, 0.14 * sin(t * 1.3))
	put(b, "Head", 7 + 2 * sin(t * 1.1 - 0.6))
	put(b, "RArm", 62 + 4 * sin(t * 1.3 - 0.5), 0, 8)
	put(b, "LArm", 20 + 14 * sin(t * 1.9 - 1), 0, -50 - 14 * sin(t * 1.9))
	put(b, "RLeg", 14 + 17 * e, 0, 4, 0, 0.1 + 0.1 * e, -0.08 - 0.08 * e)
	put(b, "LLeg", 14 - 17 * e, 0, -4, 0, 0.1 - 0.1 * e, -0.08 + 0.08 * e)
end
-- the classic Roblox swim: the engine points your body where you're going, arms and legs swing in turn
local function classic(b, g)
	local s, lag = sin(g.kick), sin(g.kick - 0.35)
	put(b, "Root", 0, 5 * s, 0)
	put(b, "Head", 14, -5 * s)
	put(b, "LArm", 8 + 54 * lag, 0, -7)
	put(b, "RLeg", 4 + 40 * lag, 0, 1)
	put(b, "LLeg", 4 - 40 * lag, 0, -1)
	return lag
end
function POSE.swim(b, g)
	local lag = classic(b, g)
	put(b, "RArm", 146 - 16 * lag, 0, 4) -- umbrella out in front
end
function POSE.tow(b, g, t)
	classic(b, g)
	put(b, "RArm", -14 + 4 * sin(t * 2.6), 0, 14)
end
function POSE.drag(b, _, t)
	-- hauled along: arms locked out, body rippling behind
	put(b, "Root", -80 + 4 * sin(t * 4), 5 * sin(t * 2.9), 0)
	put(b, "Head", 46, -4 * sin(t * 2.9))
	put(b, "RArm", 172 + 3 * sin(t * 4 - 0.4), 0, -8)
	put(b, "LArm", 168 + 3 * sin(t * 4 - 0.6), 0, 30)
	put(b, "RLeg", -4 + 11 * sin(t * 4 - 1.2), 0, 4)
	put(b, "LLeg", -4 + 11 * sin(t * 4 - 2.3), 0, -4)
end
function POSE.heave(b, _, t)
	-- feet braced, leaning back, long slow yanks
	local y = 0.5 + 0.5 * sin(t * 5.6)
	put(b, "Root", 3 + 17 * y, 0, 0, 0, 0, 0.35 * y)
	put(b, "Head", -3 - 12 * y)
	put(b, "RArm", 90 - 14 * y, 0, -7, 0, 0, 0.3 * y)
	put(b, "LArm", 88 - 14 * y, 0, 26, 0, 0, 0.3 * y)
	put(b, "RLeg", 52 - 6 * y, 0, 5, 0, 0.4, -0.35)
	put(b, "LLeg", 24 - 6 * y, 0, -5, 0, 0.12, -0.12)
end

---------------------------------------------------------------- setup
local function blank()
	local b = {}
	for j in JOINTS do b[j] = {0, 0, 0, 0, 0, 0} end
	return b
end
function Rig.new(char)
	local self = setmetatable({char = char, joints = {}, W = {}, t = 0, stride = 0, kick = 0, yaw = 0, steer = 0, buf = blank(), out = blank(), goal = {}}, Rig)
	self.torso, self.hrp = char:WaitForChild("Torso", 10), char:WaitForChild("HumanoidRootPart", 10)
	if not (self.torso and self.hrp) then return nil end
	for key, name in JOINTS do
		local m = (key == "Root" and self.hrp or self.torso):WaitForChild(name, 10)
		if not m then return nil end
		local turn, at = m.C0.Rotation, m.C0.Position
		self.joints[key] = {motor = m, into = turn:Inverse(), out = turn, at = C(at), rest = C(-at) * m.C0 * m.C1:Inverse()}
	end
	local old = char:FindFirstChild("Animate")
	if old then old:Destroy() end
	for _, n in LAYERS do self.W[n] = {x = n == "idle" and 1 or 0, v = 0} end
	self.sp, self.bank, self.wet = {x = 0, v = 0}, {x = 0, v = 0}, {x = 0, v = 0}
	self.sx, self.sy, self.sz = {x = 0, v = 0}, {x = 0, v = 0}, {x = 0, v = 0}
	self.sq = {x = 0, v = 0}
	self.G = {p = 0, y = 0, r = 4, px = 0, py = 0, pz = 0, ux = 0, uz = -48, h = 0, o = 0, a = 0, ty = 0}
	self.pose, self.held, self.open, self.air, self.fallV = "stowed", false, false, 0, 0
	return self
end

-- open and closed umbrella parts; both hang off the torso and are posed every frame
function Rig:setGear(openU, stick, openOff, stickOff)
	self.openU, self.stick = openU, stick
	self.openSize, self.gripUp = openU.Size, 2.3 + openOff.Y
	self.stickOff = stickOff
	for _, p in {openU, stick} do
		for _, c in p:GetChildren() do if c:IsA("JointInstance") then c:Destroy() end end
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Massless = true, false, false, false, true
		p.CFrame = self.torso.CFrame
		local m = Instance.new("Motor6D")
		m.Name, m.Part0, m.Part1, m.Parent = "Hold", self.torso, p, p
		p.Anchored = false
	end
	self.openHold, self.stickHold = openU.Hold, stick.Hold
	self.shownOpen = nil
end

---------------------------------------------------------------- umbrella state
function Rig:play(name)
	local G = self.G
	if self.onMove then self.onMove(name) end
	if G.a < 0.999 then -- start from wherever the arm really is
		local c = self.out.RArm
		G.p, G.y, G.r, G.px, G.py, G.pz, G.a = c[1], c[2], c[3], c[4], c[5], c[6], 1
	end
	local clip, len = {}, 0
	for ch, keys in CLIPS[name] do
		local T, X = {0}, {G[ch]}
		for _, k in keys do
			table.insert(T, k[1])
			table.insert(X, k[2])
		end
		clip[ch], len = curve(T, X), max(len, T[#T])
	end
	self.clip, self.clipT, self.clipLen, self.clipName = clip, 0, len, name
end
function Rig:sort()
	if self.inWater then return end
	local want = self.held and (self.open and "open" or "closed") or "stowed"
	if want == self.pose then return end
	self.pose = want
	local inHand = self.G.h > 0.5
	if want == "stowed" then self:play(inHand and "stow" or "release")
	elseif want == "open" then self:play(inHand and "raise" or "equipOpen")
	else self:play(inHand and "lower" or "equip") end
end
function Rig:hold(on) self.held = on self:sort() end
-- swimming in or out of the sea: the umbrella folds and points ahead, then goes back to how you had it
function Rig:swim(on)
	if self.inWater == on then return end
	if on then
		self.before, self.inWater, self.held, self.settle, self.clip = self.held, true, true, true, nil
	else
		self.inWater, self.settle = false, false
		for k, v in CLOSED do self.G[k] = v end
		self.pose, self.held = "closed", self.before == true
		self:sort()
	end
end
function Rig:shelter(on) if self.open ~= on then self.open = on self:sort() end end
-- swap umbrellas: put the new one on the back and pull it out
function Rig:redraw()
	self.G.h, self.G.o, self.G.ux, self.G.uz, self.pose = 0, 0, 0, -48, "stowed"
	self.held = true
	self:sort()
end
-- jump cut used when you pass through a puddle
function Rig:cut(inWater)
	self.inWater, self.held, self.fresh, self.clip, self.settle, self.before = inWater, true, true, nil, false, true
	self.wet.x, self.wet.v = inWater and 1 or 0, 0
	for k, v in CLOSED do self.G[k] = v end
	self.pose = "closed"
	self:sort()
end
function Rig:bump() self.bumpT = self.t end

---------------------------------------------------------------- every frame
-- s: mode land/sit/swim/drag/tow, vel, speed 0-1 (water), grounded, pulling, steer (boat), aim (world direction)
function Rig:update(dt, s)
	self.t += dt
	local t, cf, vel, W, goal = self.t, self.hrp.CFrame, s.vel, self.W, self.goal
	local flat = V(vel.X, 0, vel.Z).Magnitude

	-- how fast you are turning
	local look, rate = cf.LookVector, 0
	if V(look.X, 0, look.Z).Magnitude > 0.25 then
		local yaw = math.atan2(-look.X, -look.Z)
		rate = clamp(((yaw - self.yaw + PI) % (2 * PI) - PI) / dt, -10, 10)
		self.yaw = yaw
	end

	-- which poses should be showing
	for _, n in LAYERS do goal[n] = 0 end
	local speed = chase(self.sp, flat, 20, dt)
	local power = clamp(s.speed or 0, 0, 1)
	self.steer += ((s.steer or 0) - self.steer) * min(1, dt * 6)
	if s.mode == "sit" then
		goal.sit, self.air, self.fallV = 1, 0, 0
	elseif s.mode == "land" then
		self.air = s.grounded and 0 or self.air + dt
		if self.air < 0.07 then
			local k = clamp((speed - 0.4) / 12, 0, 1)
			goal.run, goal.idle = k, 1 - k
			if self.fallV < -9 and not self.fresh then self.sq.v += clamp((-self.fallV - 9) / 45, 0, 1) * 9.5 end
			self.fallV = 0
		else
			local f = ease(0.5 - vel.Y / 44)
			goal.rise, goal.fall, self.fallV = 1 - f, f, vel.Y
		end
	elseif s.mode == "swim" then
		local k = ease((power - 0.1) / 0.6)
		goal.swim, goal.float = k, 1 - k
	elseif s.mode == "tow" then
		local k = ease((power - 0.08) / 0.5)
		goal.tow, goal.float = k, 1 - k
	else
		goal.heave = s.pulling and 1 or 0
		goal.drag = 1 - goal.heave
	end
	if self.fresh then
		self.fresh, self.fallV = false, 0
		for n, w in W do w.x, w.v = goal[n], 0 end
		self.sx.x, self.sy.x, self.sz.x = 0, 0, 0
	end

	-- cycles: the run is driven by distance covered, so feet don't skate
	if s.mode ~= "sit" then self.stride += flat * dt / 7.2 * 2 * PI end
	self.kick += dt * (3 + 5.5 * power)

	-- blend: snappier for jumps, gentler for the tug of war
	local quick = s.mode == "land" and (self.air >= 0.07 and 22 or 14) or s.mode == "drag" and 9 or 11
	local b, out = self.buf, self.out
	for _, c in out do for i = 1, 6 do c[i] = 0 end end
	for _, n in LAYERS do
		local w = chase(W[n], goal[n], quick, dt)
		if abs(w) > 0.0005 then
			POSE[n](b, self, t)
			for j, c in out do
				local d = b[j]
				for i = 1, 6 do c[i] += d[i] * w end
			end
		end
	end
	local Root, Head, R, L, RL, LL = out.Root, out.Head, out.RArm, out.LArm, out.RLeg, out.LLeg

	-- landing squash: the body dips, the feet stay put
	local q = self.sq
	for _ = 1, 2 do
		q.v += (-270 * q.x - 19 * q.v) * dt / 2
		q.x += q.v * dt / 2
	end
	local dip = clamp(q.x, -0.08, 0.75)
	Root[5] -= dip
	Root[1] -= dip * 12
	RL[5] += dip
	LL[5] += dip
	RL[3] += dip * 7
	LL[3] -= dip * 7
	RL[1] += dip * 12
	LL[1] += dip * 12
	R[3] += dip * 26
	L[3] -= dip * 26

	-- umbrella move
	local G = self.G
	if self.clip then
		self.clipT += dt
		for ch, c in self.clip do G[ch] = sample(c, self.clipT) end
		if self.clipT >= self.clipLen then self.clip = nil end
	end
	local wet = chase(self.wet, self.inWater and 1 or 0, self.settle and 11 or 20, dt)
	if self.settle and wet > 0.96 then -- hidden by the water pose now, so line up the dry one underneath
		self.settle, self.pose = false, "closed"
		for k, v in CLOSED do G[k] = v end
	end

	-- drag from moving: things in your hand trail behind, then catch up
	local lv = cf:VectorToObjectSpace(vel)
	local ix = clamp(chase(self.sx, lv.X, 6, dt) - lv.X, -20, 20)
	local iy = clamp(chase(self.sy, lv.Y, 8, dt) - lv.Y, -45, 45)
	local iz = clamp(chase(self.sz, lv.Z, 6, dt) - lv.Z, -20, 20)
	local o = clamp(G.o, 0, 1)
	local bob = W.run.x

	local own = clamp(G.a, 0, 1) * (1 - wet)
	if own > 0 then
		local lag = sin(self.stride - 0.4)
		local p = G.p + bob * mix(-9 * lag, 2.5 * cos(2 * self.stride), o) + sin(t * 1.7 - 0.5) * 1.2 + clamp(iy * 0.4, -10, 18) * o
		R[1], R[2], R[3] = mix(R[1], p, own), mix(R[2], G.y, own), mix(R[3], G.r, own)
		R[4], R[5], R[6] = mix(R[4], G.px, own), mix(R[5], G.py, own), mix(R[6], G.pz, own)
	end
	Root[2] += G.ty * (1 - wet)
	Head[2] -= G.ty * 0.8 * (1 - wet)

	-- lean into turns
	local bank = chase(self.bank, s.mode == "drag" and clamp(rate * 11, -32, 32) or s.mode == "land" and clamp(rate * flat * 0.11, -11, 11) or 0, 7, dt)
	local tumble = 0
	if self.bumpT then
		local x = (t - self.bumpT) / 0.85
		if x >= 1 then self.bumpT = nil else tumble = 360 * (1 - (1 - x) ^ 3) end
	end

	-- write the joints
	local rootCF = C(Root[4], Root[5], Root[6]) * A(0, 0, (bank + tumble) * D) * A(Root[1] * D, 0, 0) * A(0, Root[2] * D, 0) * A(0, 0, Root[3] * D)
	local armCF
	for key, j in self.joints do
		local c = out[key]
		local m = key == "Root" and rootCF or C(c[4], c[5], c[6]) * A(c[1] * D, c[2] * D, c[3] * D)
		j.motor.Transform = j.into * m * j.out
		if key == "RArm" then armCF = j.at * m * j.rest end
	end

	-- place the umbrella, in the torso's space
	if not self.stick or not self.stick.Parent then return end
	local hand = armCF * V(0, -1, 0)
	local turn = A((G.ux + iz * mix(-0.9, 1, o) + iy * mix(0.4, 0, o)) * D, 0, (G.uz + ix * 0.8 + clamp(rate, -4, 4) * -1.5) * D)
	local back = C(0, 0.1, 0.86) * A(iz * 0.25 * D, 0, (-48 + ix * 0.3) * D)
	local held = C(hand) * turn * C(0, -1.9, 0)
	local at = back:Lerp(held, ease(G.h))
	if wet > 0.001 then
		local dir = armCF:VectorToWorldSpace(V(0, -1, 0))
		local hookW = clamp(W.drag.x + W.heave.x + W.tow.x, 0, 1)
		if s.aim and hookW > 0.001 then dir = dir:Lerp((cf * rootCF):VectorToObjectSpace(s.aim), hookW) end
		if dir.Magnitude > 0.05 then self.dir = (self.dir or dir.Unit):Lerp(dir.Unit, 1 - exp(-22 * dt)) end
		local d = self.dir.Magnitude > 0.05 and self.dir.Unit or V(0, 1, 0)
		local ref = abs(d.Z) > 0.97 and V(0, 1, 0) or V(0, 0, 1)
		at = at:Lerp(C(hand) * CFrame.lookAlong(Vector3.zero, d, ref) * A(-PI / 2, 0, 0) * C(0, 1.2, 0), wet)
	end
	self.stickHold.Transform = at * self.stickOff
	local isOpen = G.o > 0.02 and wet < 0.5
	if isOpen then
		local wide, tall = mix(0.17, 1, G.o), mix(1.1, 1, G.o)
		local z = self.openSize
		local size = V(z.X * wide, z.Y * tall, z.Z * wide)
		if (self.openU.Size - size).Magnitude > 0.004 then self.openU.Size = size end
		self.openHold.Transform = C(hand) * turn * A(PI, 0, 0) * C(0, self.gripUp * tall, 0)
	end
	if isOpen ~= self.shownOpen then
		self.shownOpen = isOpen
		self.openU.Transparency, self.stick.Transparency = isOpen and 0 or 1, isOpen and 1 or 0
	end
end

return Rig
