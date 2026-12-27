-- R6 animator. Every pose is a layer; layers cross-fade with smooth weights, so nothing ever snaps.
-- On top of that comes what reacts: springs for setting off, stopping, turning and landing, feet that stay on the ground, and a body that hangs from its umbrella.
-- The umbrella is jointed to the body, so it can't lag behind the hand.
-- All angles are in degrees: pitch + = limb swings forward, roll + = right arm swings outward. The whole body (Root): pitch + = leans back, yaw + = turns left, roll + = tips to the left.
-- One of these runs for every player you can see, so all it remembers is in the rig itself.
local Players = game:GetService("Players")
local Rig = {}
Rig.__index = Rig
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, asin, exp, abs, max, min, clamp, sqrt, PI = math.sin, math.cos, math.asin, math.exp, math.abs, math.max, math.min, math.clamp, math.sqrt, math.pi
local D, TAU = PI / 180, PI * 2

local FEEL = { -- the numbers to play with
	lean = 10, twist = 9, arms = 44, bounce = 0.1, tuck = 0.46, -- running at full speed: how far the body leans, turns with each step, swings its arms, goes up and down (studs), pulls up its legs (studs)
	push = 1.1, -- how much you lean when you set off and stop
	sag = 9.5, -- how deep you go down when you land
	look = 0.55, -- how much your head follows the camera, 0 = not at all
	swing = 0.5, trail = 1.5, -- hanging from the umbrella: degrees you swing back for each stud a second, and how much further your legs do
}

local JOINTS = {Root = "RootJoint", Head = "Neck", RArm = "Right Shoulder", LArm = "Left Shoulder", RLeg = "Right Hip", LLeg = "Left Hip"}
local LAYERS = {"idle", "run", "rise", "fall", "glide", "lift", "drop", "sit", "float", "swim", "drag", "heave", "tow"}
local SPRINGS = {"sp", "pace", "vy", "sx", "sy", "sz", "sq", "nod", "lean", "tip", "arms", "turn", "bank", "back", "away", "far", "legR", "legL", "legX", "tailX", "tailY", "feetX", "feetY", "seeX", "seeY", "swap"}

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
-- the same, but it goes too far and swings back. z: how soon that's over, 1 = at once, 0.2 = after a while
local function spring(s, goal, w, z, dt)
	local d, q, zw = s.x - goal, w * sqrt(1 - z * z), z * w
	local e, c, n = exp(-zw * dt), cos(q * dt), sin(q * dt)
	local k = (s.v + zw * d) / q
	s.x, s.v = goal + (d * c + k * n) * e, ((k * q - zw * d) * c - (d * q + zw * k) * n) * e
	return s.x
end
-- a direction, turned part of the way (k) to another one. Exactly backward it goes over the top
local function toward(a, b, k)
	local axis = a:Cross(b)
	local far = math.atan2(axis.Magnitude, a:Dot(b))
	if axis.Magnitude < 0.001 then axis = abs(a.X) < 0.9 and a:Cross(V(1, 0, 0)):Cross(a) or V(0, 1, 0) end
	return CFrame.fromAxisAngle(axis.Unit, far * k) * a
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
		ux = {{0.12, 186}, {0.40, 46}, {0.70, 58}}, uz = {{0.40, 20}, {0.7, 19}}, h = {{0.1, 1}}, o = {{0.2, 0}}, ty = {{0.2, 0}},
	},
	-- only the arm, back to where it carries the closed umbrella. No sound belongs to this one
	back = {p = {{0.3, 24}}, r = {{0.3, 15}}, px = {{0.2, 0}}, py = {{0.2, 0}}, pz = {{0.2, 0}}, ty = {{0.2, 0}}},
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
local function stepOf(speed) return 3.6 + 0.225 * min(speed, 22) end -- studs for one round of two steps
-- one foot in such a round. u: at 0 it comes down, until d it stands, then it swings ahead again. half: how far ahead it comes down, in studs
-- Gives back how far behind you it is, how high it's lifted (0-1) and if it carries you (0-1). While it stands it goes back exactly as fast as you go ahead, so it doesn't slide
local function foot(u, d, half)
	local carry = clamp(max((d + 0.08 - u) / 0.16, (u - 0.94) / 0.06), 0, 1)
	if u < d then return half * (2 * u / d - 1), 0, carry end
	local x = (u - d) / (1 - d)
	local y = 1 - x
	return half * (1 - 2 * x * x * (3 - 2 * x)) + 2 * half * (1 - d) / d * x * y * (y - x), sin(PI * x) ^ 2, carry
end
local POSE = {}
function POSE.idle(b, g, t)
	local br = sin(t * 1.7)
	local s = sin(t * 0.47)
	s *= 1.5 - 0.5 * s * s -- your weight: 1 = on the right leg, -1 = on the left one. It stays a while on each
	local r, l = max(0, s), max(0, -s)
	put(b, "Root", -0.8, 3 * s, -1.7 * s, 0.11 * s, 0.022 * br - 0.02)
	put(b, "Head", 1.4 * br - 1, 3 * sin(t * 0.33) - 2 * s, 1.4 * s)
	put(b, "RArm", 1 + 2 * sin(t * 1.7 - 0.7) - 2 * l, 0, 4.5 + 1.5 * br - s, 0, 0.03 * br)
	put(b, "LArm", 1 + 2 * sin(t * 1.7 - 0.9) - 2 * r, 0, -4.5 - 1.5 * br - s, 0, 0.03 * br)
	put(b, "RLeg", 1 + 7 * l, -5 - 5 * l, 2.2 - 1.5 * s + 2.5 * l, 0, 0, -0.03 * l)
	put(b, "LLeg", 1 + 7 * r, 5 + 5 * r, -2.2 - 1.5 * s - 2.5 * r, 0, 0, -0.03 * r)
	g.right, g.left = 1, 1
end
-- strolling and running. gait: 0 = strolling, 1 = running. ahead and side: which way you go, seen from yourself
function POSE.run(b, g)
	local f, k, ahead, side = g.stride, g.gait, g.ahead, g.side
	local d = min(mix(0.58, 0.36, k), 0.936 - 0.08 * g.step) -- how much of a round a foot stands. Faster than 16 it's less, the legs can't reach any further
	local half = g.step * d / 2
	local mid = PI * d -- here the right leg stands straight
	local high, over = cos(2 * (f - mid)), cos(f - mid) -- 1 = one leg stands straight, -1 = both are apart / 1 = you're on your right foot, -1 = on your left one
	local legs, arms = cos(f + 0.45), -cos(f + 0.3) -- how far ahead the right leg and the right arm are
	local lean, yaw = mix(2.5, FEEL.lean, k) * ahead, -mix(5, FEEL.twist, k) * legs * ahead
	put(b, "Root", -lean, yaw, -mix(2.6, 2.2, k) * over, mix(0.09, 0.045, k) * over, mix(-0.055, -0.17, k) + mix(0.05, -FEEL.bounce, k) * high)
	put(b, "Head", lean * 0.75 + 1.6 * k * cos(2 * (f - mid) - 0.9), -0.9 * yaw, mix(2, 1.6, k) * over)
	for i = 1, 2 do
		local s = 3 - 2 * i -- 1 = right, -1 = left
		local z, up, carry = foot((f / TAU + i * 0.5 + 0.5) % 1, d, half)
		local reach, tuck = -(z * ahead + s * 0.5 * sin(yaw * D)) / 2, mix(0.2, FEEL.tuck, k) * up -- the hips turn with the body, the feet don't. Sideways each leg keeps to its own half, so they open and close and never cross
		put(b, i == 1 and "RLeg" or "LLeg", asin(clamp(reach, -0.9, 0.9)) / D + lean, 0, s * asin(clamp((half * abs(side) - z * side * s) * 0.45 / 2, 0, 0.7)) / D + 1.2 * s + reach * yaw, 0, tuck, -0.5 * tuck * ahead)
		if i == 1 then g.right = carry else g.left = carry end
	end
	local wide, out, fore = mix(17, FEEL.arms, k), mix(5, 9, k) + mix(3, 8, k) * side * side * (1 - 0.6 * cos(2 * (f - mid) - 0.6)), k * abs(ahead) -- sideways the arms open and close with the legs
	put(b, "RArm", 3 + wide * arms * ahead, 0, out - 13 * fore * max(0, arms), 0, 0.05 * k * arms * arms, -0.1 * fore * arms)
	put(b, "LArm", 3 - wide * arms * ahead, 0, -out + 13 * fore * max(0, -arms), 0, 0.05 * k * arms * arms, 0.1 * fore * arms)
end
-- jumping: you stretch when you push off and pull a knee up on the way. The leg that was ahead goes up
function POSE.rise(b, g)
	local k = ease(1 - g.vy.x / 48) -- 0 = pushing off, 1 = at the top
	local knee, back = "RLeg", "LLeg"
	if g.lead < 0 then knee, back = back, knee end
	local s = g.lead
	put(b, "Root", mix(1, -7, k), -5 * s * k, 0, 0, mix(0.06, 0, k))
	put(b, "Head", mix(9, 4, k), 5 * s * k)
	put(b, "RArm", mix(-34, 6, k), 0, mix(12, 52, k), 0, 0.12)
	put(b, "LArm", mix(-26, 2, k), 0, mix(-14, -56, k), 0, 0.12)
	put(b, knee, mix(2, 48, k), 0, 2 * s, 0, 0.55 * k, -0.42 * k)
	put(b, back, mix(-14, -9, k), 0, -3 * s, 0, 0.1 * k)
end
-- falling: arms and legs stay behind, the longer the more
function POSE.fall(b, g, t)
	local k, long = clamp(-g.vy.x / 55, 0, 1), g.long
	local knee, back = "RLeg", "LLeg"
	if g.lead < 0 then knee, back = back, knee end
	local s, wild = g.lead, 3 + 8 * long
	put(b, "Root", -6 - 9 * long, 4 * long * sin(t * 2.1), 5 * long * sin(t * 1.7))
	put(b, "Head", -4 - 5 * k + 8 * long, 0, -3 * long * sin(t * 1.7))
	put(b, "RArm", 8 + 5 * long * sin(t * 6.1), 0, mix(56, 92, k) + 30 * long + wild * sin(t * 8.3), 0.4 * long, 0.12)
	put(b, "LArm", 4 + 5 * long * sin(t * 6.7 + 1), 0, -mix(60, 88, k) - 34 * long - wild * sin(t * 8.9 + 0.8), -0.4 * long, 0.12)
	put(b, knee, mix(34, 16, k) - 14 * long + wild * sin(t * 7.1), 0, (4 + 5 * long) * s, 0, mix(0.4, 0.1, k), mix(-0.3, -0.06, k))
	put(b, back, mix(-6, -14, k) - 12 * long + wild * sin(t * 7.7 + 2), 0, (-5 - 5 * long) * s, 0, 0.05)
end
-- under the open umbrella: one hand holds on, everything else hangs down. How the body swings below that hand comes later
function POSE.glide(b, _, t)
	local s, q = sin(t * 1.15), sin(t * 0.83 + 1)
	put(b, "Root", 0, 8 + 6 * q, 13 + 2 * s)
	put(b, "Head", 5 + 2 * s, -7 - 5 * q, -9 - s)
	put(b, "RArm", 175, 0, -13, 0, 0.1)
	put(b, "LArm", 12 + 7 * sin(t * 1.9), 0, -46 - 9 * sin(t * 1.15 - 0.9), 0, 0.05)
	put(b, "RLeg", 21 + 7 * sin(t * 1.4 - 0.6), 0, 2, 0, 0.18, -0.16)
	put(b, "LLeg", -8 + 7 * sin(t * 1.4 + 1.9), 0, -4)
end
function POSE.lift(b, _, t) -- warm air pulls you up: long and thin, and you look where you're going
	local s = sin(t * 0.8)
	put(b, "Root", 4, 13 * s, 8)
	put(b, "Head", 17, -9 * s, -6)
	put(b, "RArm", 179, 0, -9, 0, 0.24)
	put(b, "LArm", -6 + 4 * sin(t * 2.1), 0, -17 - 5 * sin(t * 1.6))
	put(b, "RLeg", -4 + 4 * sin(t * 2.3), 0, 1, 0, -0.02)
	put(b, "LLeg", -10 - 4 * sin(t * 2.3 - 0.9), 0, -2, 0, -0.02)
end
function POSE.drop(b, _, t) -- the long fall: the wind pulls everything up
	put(b, "Root", -20 + 2 * sin(t * 5.3), 3 * sin(t * 3.1), 10 + 2.5 * sin(t * 4.3))
	put(b, "Head", 12 + 2 * sin(t * 6.1), 0, -7)
	put(b, "RArm", 176, 0, -13, 0, 0.2)
	put(b, "LArm", 12 + 8 * sin(t * 7.3), 0, -116 + 10 * sin(t * 9.1 + 1), -0.4, 0.12)
	put(b, "RLeg", -20 + 9 * sin(t * 8.1), 0, 9 + 3 * sin(t * 6.3), 0, 0.05)
	put(b, "LLeg", -40 + 9 * sin(t * 8.7 + 1.7), 0, -9 - 3 * sin(t * 5.9))
end
function POSE.sit(b, g, t) -- in a boat: legs out, one hand steering
	local lean = g.steer * 7
	put(b, "Root", -2 + 1.2 * sin(t * 1.3), -g.steer * 4, -lean * 0.5)
	put(b, "Head", 3, -g.steer * 16, lean * 0.4)
	put(b, "RArm", 44 + 3 * sin(t * 1.3), 0, 6 + g.steer * 20)
	put(b, "LArm", 30 + 2 * sin(t * 1.3 - 0.4), 0, -7)
	put(b, "RLeg", 88, 0, 4)
	put(b, "LLeg", 88, 0, -4)
end
function POSE.float(b, _, t) -- treading water: the legs go round, the free hand pushes the water down
	local e, h = t * 2.5, t * 1.9
	put(b, "Root", -9 + 3 * sin(t * 1.1), 4 * sin(t * 0.6), 3 * sin(t * 0.9), 0, 0.17 * sin(t * 1.3))
	put(b, "Head", 7 + 2.5 * sin(t * 1.1 - 0.7), -3 * sin(t * 0.6 - 0.5), -2 * sin(t * 0.9 - 0.4))
	put(b, "RArm", 62 + 5 * sin(t * 1.3 - 0.6), 0, 8 + 2 * sin(t * 0.9))
	put(b, "LArm", 24 + 17 * sin(h - 1), 0, -52 - 17 * sin(h), 0, 0.05 * sin(h))
	put(b, "RLeg", 15 + 18 * sin(e), 0, 7 + 6 * cos(e), 0, 0.12 + 0.12 * sin(e), -0.1 - 0.1 * sin(e))
	put(b, "LLeg", 15 - 18 * sin(e), 0, -7 + 6 * cos(e), 0, 0.12 - 0.12 * sin(e), -0.1 + 0.1 * sin(e))
end
-- swimming: the engine points your body where you're going. The free arm pulls and comes back at the side, the legs kick twice as often, and a wave runs through you from the shoulders to the feet
local function crawl(b, g)
	local f = g.kick
	local s, back = sin(f), max(0, -cos(f)) ^ 2
	local wave, kick = sin(f - 1.2), sin(2 * f - 0.4)
	put(b, "Root", 4 * sin(f + 0.2), 13 * s, 0)
	put(b, "Head", 24 - 3 * sin(f + 0.2), -10 * s)
	put(b, "LArm", 78 - 88 * s, 0, -8 - 60 * back, 0, 0.14 * max(0, -s))
	put(b, "RLeg", 2 + 6 * wave + 21 * kick, -5 * s, 2)
	put(b, "LLeg", 2 + 6 * wave - 21 * kick, -5 * s, -2)
	return s
end
function POSE.swim(b, g)
	local s = crawl(b, g)
	put(b, "RArm", 163 - 6 * s, 0, -4 - 4 * s, 0, 0.14) -- umbrella out in front
end
function POSE.tow(b, g, t)
	crawl(b, g)
	put(b, "RArm", -14 + 5 * sin(t * 2.6), 0, 15)
end
-- hauled along by the fish: arms locked, and the body whips after it. tail: how far it's behind, sideways and up. The feet are even later
function POSE.drag(b, g, t)
	local x, y = g.tailX.x, g.tailY.x
	local fx, fy = g.feetX.x, g.feetY.x
	put(b, "Root", -80 + 3 * sin(t * 4) - y, 4 * sin(t * 2.9), -x)
	put(b, "Head", 46 + y * 0.6, -4 * sin(t * 2.9), x * 0.5)
	put(b, "RArm", 158 + 3 * sin(t * 4 - 0.4) + y * 0.8, 0, -22 + x * 0.8, 0, 0.15)
	put(b, "LArm", 146 + 3 * sin(t * 4 - 0.6) + min(y, 6) * 0.8, 0, 46 + x * 0.8, 0.2, 0.3, -0.3)
	put(b, "RLeg", -4 + 12 * sin(t * 4 - 1.3) - fy, 0, 4 - fx)
	put(b, "LLeg", -4 + 12 * sin(t * 4 - 2.4) - fy, 0, -4 - fx)
end
-- pulling back: you give a little, throw yourself back, hold it, and come forward again
local YANK = curve({0, 0.18, 0.46, 0.68, 1}, {0, -0.16, 1, 0.9, 0}, true)
function POSE.heave(b, g, t)
	local y = sample(YANK, g.pull * 0.82 % 1)
	local shake = max(0, y - 0.55) * 2.2 * sin(t * 41)
	put(b, "Root", 4 + 21 * y + shake * 0.5, 0, 2 * y, 0, -0.06 * y, 0.38 * y)
	put(b, "Head", -5 - 13 * y + shake, 0, -2 * y)
	put(b, "RArm", 91 - 17 * y + shake, 0, -34, 0, 0, 0.05)
	put(b, "LArm", 89 - 17 * y - shake, 0, 50, 0.2, 0, -0.2)
	put(b, "RLeg", 54 - 9 * y, 0, 6, 0, 0.42, -0.36)
	put(b, "LLeg", 25 - 11 * y, 0, -6, 0, 0.12, -0.12)
end

---------------------------------------------------------------- setup
local function blank()
	local b = {}
	for j in JOINTS do b[j] = {0, 0, 0, 0, 0, 0} end
	return b
end
function Rig.new(char)
	local self = setmetatable({char = char, joints = {}, W = {}, t = math.random() * 99, stride = 0, kick = 0, yaw = 0, climb = 0, steer = 0, buf = blank(), out = blank(), goal = {}}, Rig)
	self.torso, self.hrp = char:WaitForChild("Torso", 10), char:WaitForChild("HumanoidRootPart", 10)
	if not (self.torso and self.hrp) then return nil end
	for key, name in JOINTS do
		local m = (key == "Root" and self.hrp or self.torso):WaitForChild(name, 10)
		if not m then return nil end
		local turn, at = m.C0.Rotation, m.C0.Position
		self.joints[key] = {motor = m, into = turn:Inverse(), out = turn, at = C(at), rest = C(-at) * m.C0 * m.C1:Inverse()}
	end
	self.mine = char == Players.LocalPlayer.Character -- your own body, not somebody else's
	local old = char:FindFirstChild("Animate")
	if old then old:Destroy() end
	for _, n in LAYERS do self.W[n] = {x = n == "idle" and 1 or 0, v = 0} end
	self.springs = {}
	for _, n in SPRINGS do
		local s = {x = 0, v = 0}
		self[n] = s
		table.insert(self.springs, s)
	end
	self.wet = {x = 0, v = 0}
	self.G = {p = 0, y = 0, r = 4, px = 0, py = 0, pz = 0, ux = 0, uz = -48, h = 0, o = 0, a = 0, ty = 0}
	self.pose, self.held, self.open, self.air, self.fallV = "stowed", false, false, 0, 0
	self.gait, self.step, self.ahead, self.side, self.lead, self.long, self.firm, self.right, self.left, self.pull, self.posed = 0, 5, 1, 0, 1, 0, 1, 1, 1, 0, 0
	self.fresh = true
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
		local early = self.settle -- out again before the umbrella was where it belongs: the arm goes on from where it is
		self.inWater, self.settle = false, false
		for k, v in CLOSED do
			if not (early and (CLIPS.back[k] or k == "a")) then self.G[k] = v end
		end
		self.pose, self.held = "closed", self.before == true
		self:sort()
		if early and not self.clip then self:play("back") end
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

---------------------------------------------------------------- every frame, part by part. hang, ground: how much you hang from your umbrella and stand on your feet, 0-1
-- which poses should be showing. Gives back hang
local function choose(self, s, dt, speed, canopy)
	local W, goal, mode, up, power, hang = self.W, self.goal, s.mode, s.vel.Y, clamp(s.speed or 0, 0, 1), 0
	for _, n in LAYERS do goal[n] = 0 end
	if mode == "sit" then
		goal.sit, self.air, self.fallV = 1, 0, 0
	elseif mode == "swim" then
		local k = ease((power - 0.1) / 0.6)
		goal.swim, goal.float, self.air, self.fallV = k, 1 - k, 0, 0 -- the water ends a fall
	elseif mode == "tow" then
		local k = ease((power - 0.08) / 0.5)
		goal.tow, goal.float = k, 1 - k
	elseif mode == "drag" then
		goal.heave = s.pulling and 1 or 0
		goal.drag, self.fallV = 1 - goal.heave, 0
	else
		self.air = s.grounded and 0 or self.air + dt
		if self.air < 0.07 then
			local k = clamp((speed - 0.3) / 3, 0, 1)
			goal.run, goal.idle = k, 1 - k
			if self.fallV < -9 and not self.fresh then
				local hard = clamp((-self.fallV - 9) / 45, 0, 1.6)
				self.sq.v += hard * FEEL.sag
				self.nod.v -= hard * 150
			end
			self.fallV = 0
		else
			-- the jumping poses still fade out after you land, so what they look at is only changed in the air
			local vy = self.vy
			if W.rise.x + W.fall.x < 0.03 then self.lead, vy.x, vy.v, self.long = cos(self.stride + 0.45) < 0 and -1 or 1, up, 0, 0 end
			chase(vy, up, 24, dt)
			self.long = max(ease((self.air - 0.5) / 1.1), self.long - dt * 4)
			local fall, lift, drop = ease(0.5 - up / 44), ease((up - 8) / 16), ease((-up - 24) / 30)
			hang = (s.fly or self.air > 0.62) and canopy or 0
			goal.glide, goal.lift, goal.drop = hang * (1 - lift - drop), hang * lift, hang * drop
			goal.rise, goal.fall, self.fallV = (1 - hang) * (1 - fall), (1 - hang) * fall, up
		end
	end
	return hang
end
-- setting off, stopping, landing and turning: whatever hangs on you trails behind, then catches up
local function react(self, dt, lv, ground, hang)
	local out, sit = self.out, self.W.sit.x
	local Root, Head, R, L, RL, LL = out.Root, out.Head, out.RArm, out.LArm, out.RLeg, out.LLeg
	-- how much faster you were a moment ago
	local ix = clamp(chase(self.sx, lv.X, 6, dt) - lv.X, -20, 20)
	local iy = clamp(chase(self.sy, lv.Y, 8, dt) - lv.Y, -45, 45)
	local iz = clamp(chase(self.sz, lv.Z, 6, dt) - lv.Z, -20, 20)
	self.ix, self.iy, self.iz = clamp(self.sx.v / -3, -20, 20), clamp(self.sy.v / -4, -45, 45), clamp(self.sz.v / -3, -20, 20) -- the same, but softly, for what isn't on a spring: a landing is over in one frame

	-- you lean into it, the arms come later and swing on. In a boat it pushes you back instead
	local lean = spring(self.lean, iz * (0.9 * sit - FEEL.push * ground), 13 - 6 * sit, 0.6 - 0.25 * sit, dt)
	local tip = spring(self.tip, ix * 0.45 * ground, 13, 0.6, dt)
	local arms = spring(self.arms, clamp(-iz * 1.1 - iy * 0.35, -15, 28) * (1 - self.wet.x) * (1 - sit), 9, 0.32, dt)
	Root[1] += lean
	Root[3] += tip
	Head[1] -= lean * 0.6
	RL[1] -= lean
	LL[1] -= lean
	RL[3] -= tip
	LL[3] -= tip
	R[1] += arms
	L[1] += arms * 0.7

	-- landing: the body goes down over the feet, bends forward and comes back up a little too far, the head nods after it
	local dip = clamp(spring(self.sq, 0, 15.5, 0.55, dt), -0.1, 0.85) * ground
	local nod = spring(self.nod, 0, 12, 0.4, dt)
	Root[5] -= dip
	Root[6] += dip * 0.45
	Root[1] -= dip * 34
	Head[1] += dip * 20 + nod
	RL[1] += dip * 34
	LL[1] += dip * 34
	RL[3] += dip * 11
	LL[3] -= dip * 11
	R[3] += dip * 40
	L[3] -= dip * 40

	-- turning: the head goes first
	local turn = chase(self.turn, clamp(self.rate, -7, 7) * (ground + 0.6 * hang), 14, dt)
	Root[2] += turn * 1.2
	Head[2] += turn * 3.2
end
-- the umbrella moves, and the arm that belongs to them
local function handle(self, dt, hang)
	local G, R = self.G, self.out.RArm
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
	local own = clamp(G.a, 0, 1) * (1 - wet) * (1 - hang)
	if own > 0 then
		local o, bob = clamp(G.o, 0, 1), self.W.run.x * self.gait
		local p = G.p + bob * mix(-9 * sin(self.stride - 0.4), 2.5 * cos(2 * self.stride), o) + sin(self.t * 1.7 - 0.5) * 1.2 + clamp(self.iy * 0.4, -10, 18) * o
		R[1], R[2], R[3] = mix(R[1], p, own), mix(R[2], G.y, own), mix(R[3], G.r, own)
		R[4], R[5], R[6] = mix(R[4], G.px, own), mix(R[5], G.py, own), mix(R[6], G.pz, own)
	end
	self.out.Root[2] += G.ty * (1 - wet)
	self.out.Head[2] -= G.ty * 0.8 * (1 - wet)
end
-- under the umbrella the body is a pendulum: it stays behind when you fly off, swings on when you stop, and out in a turn. The legs do it later and further
local function swing(self, dt, lv, flat, hang)
	local out, t = self.out, self.t
	local back = spring(self.back, clamp(lv.Z * FEEL.swing, -20, 20) * hang, 3.5, 0.22, dt)
	local away = spring(self.away, clamp(self.rate * flat * 0.16 - lv.X * FEEL.swing * 0.6, -24, 24) * hang, 3.2, 0.25, dt)
	local far = spring(self.far, clamp(-self.iy, -10, 45) * 0.012 * hang, 9, 0.35, dt) -- the canopy catches the wind and you're pulled long
	if hang > 0.001 then
		local x, z = (back + 3.5 * sin(t * 1.15)) * hang, (away + 2.5 * sin(t * 0.9 + 1)) * hang
		out.Root[1] += x
		out.Root[3] += z
		out.Head[1] -= x * 0.7
		out.Head[3] -= z * 0.6
		out.LArm[1] += x * 0.8
		out.LArm[3] += z * 0.4 - 8 * far * hang
	end
	local free = 1 - clamp(self.W.idle.x + self.W.run.x, 0, 1) -- a leg you stand on doesn't dangle
	local side = spring(self.legX, away * 0.5 * hang, 5, 0.3, dt) * free
	out.RLeg[1] += spring(self.legR, (back * (FEEL.trail - 1) - far * 40) * hang, 5.6, 0.3, dt) * free
	out.LLeg[1] += spring(self.legL, (back * (FEEL.trail - 0.8) - far * 40) * hang, 4.6, 0.26, dt) * free
	out.RLeg[3] += side
	out.LLeg[3] += side
end
-- your head follows the camera
local function watch(self, s, dt, cf)
	local see, neck, x, y = s.look, self.joints.Head, 0, 0
	local now = neck.motor.Transform
	self.posed = now ~= self.wrote and now ~= C() and 0.3 or max(0, self.posed - dt) -- a move has the head: it was changed since the last frame
	if not see and self.mine then see = workspace.CurrentCamera.CFrame.LookVector end
	if see and self.posed == 0 then
		local W, l = self.W, cf:VectorToObjectSpace(see)
		local yaw, pitch = math.atan2(-l.X, -l.Z) / D, asin(clamp(l.Y, -1, 1)) / D
		local w = ease((130 - abs(yaw)) / 40) * FEEL.look * clamp(W.idle.x + W.run.x * (1 - 0.6 * self.gait) + W.sit.x + 0.7 * (W.glide.x + W.lift.x), 0, 1)
		x, y = clamp(yaw, -70, 70) * w, clamp(pitch + 10, -26, 34) * w
	end
	-- it's in the joint itself, so a pose PuddleMoves puts over the head starts and ends softly
	neck.into = neck.out:Inverse() * CFrame.fromOrientation(chase(self.seeY, y, 8, dt) * D, chase(self.seeX, x, 8, dt) * D, 0)
end
-- a foot that stands on the ground stays exactly on it, and none goes into it. firm: how much that counts, it comes and goes softly
local function stand(self, dt, body, ground, on)
	self.firm = on and min(1, self.firm + dt * 14) or self.firm * exp(-14 * dt)
	if self.firm < 0.01 then return end
	for i = 1, 2 do
		local key = i == 1 and "RLeg" or "LLeg"
		local c, j = self.out[key], self.joints[key]
		local m = body * j.at * C(c[4], c[5], c[6]) * A(c[1] * D, c[2] * D, c[3] * D) * j.rest
		local need = abs(m.RightVector.Y) * 0.5 + abs(m.UpVector.Y) + abs(m.LookVector.Y) * 0.5 - 3 - m.Y -- how far its lowest corner is in the ground
		if need < 0 then need *= (i == 1 and self.right or self.left) * ground end
		c[5] = max(c[5] + need * self.firm, -0.1)
	end
end
-- the umbrella: on your back, in your hand or over you, in the torso's space. body: where the torso is, seen from the root part. arm: where the right arm is, seen from the torso
local function carry(self, s, dt, cf, lv, body, tilt, arm, hang)
	local G, W, rate, ix, iy, iz = self.G, self.W, self.rate, self.ix, self.iy, self.iz
	local o, hand = clamp(G.o, 0, 1), arm * V(0, -1, 0)
	local lift = ((8 + FEEL.lean) * W.run.x * self.gait + (1.4 + FEEL.push) * max(iz, 0)) * (1 - o) * clamp(1.5 - G.p / 60, 0, 1) -- leaning ahead with it closed: the tip stays out of the ground
	local grip = A((G.ux + lift + iz * mix(-0.9, 1, o) + iy * mix(0.4, 0, o)) * D, 0, (G.uz + ix * 0.8 + clamp(rate, -4, 4) * -1.5) * D)
	if hang > 0.001 then -- straight up over you, a little into the way you fly. In a long fall the wind shakes it
		local wild, t = W.drop.x, self.t
		local x, z = clamp(lv.Z * 0.3, -13, 13) + wild * 2.4 * sin(t * 23), self.away.x * 0.5 + wild * 2 * sin(t * 29 + 1)
		grip = grip:Lerp(tilt:Inverse() * A(x * D, 0, z * D) * A(-PI, 0, 0), hang)
	end
	local at = C(0, 0.1, 0.86) * A(iz * 0.25 * D, 0, (-48 + ix * 0.3) * D) -- on your back
	at = at:Lerp(C(hand) * grip * C(0, -1.9, 0), ease(G.h))
	if self.inWater then -- it makes your arm longer, and with a fish on the line it points there
		local dir, hook = arm:VectorToWorldSpace(V(0, -1, 0)), clamp(W.drag.x + W.heave.x + W.tow.x, 0, 1)
		if s.aim and hook > 0.001 then dir = dir:Lerp((cf * body):VectorToObjectSpace(s.aim), hook) end
		local up = self.poleUp
		if dir.Magnitude > 0.05 then up = up and toward(up, dir.Unit, 1 - exp(-22 * dt)) or dir.Unit end
		local side = (self.poleSide or V(1, 0, 0)):Lerp(V(1, 0, 0), 1 - exp(-6 * dt)) -- the hook stays on the same side of you
		side -= up * side:Dot(up)
		if side.Magnitude < 0.05 then side = up:Cross(abs(up.Z) < 0.9 and V(0, 0, 1) or V(0, 1, 0)) end
		self.poleUp, self.poleSide = up, side.Unit
		at = CFrame.fromMatrix(hand + up * 1.2, self.poleSide, up)
	else
		self.poleUp, self.poleSide = nil, nil
	end
	-- in or out of the water: it starts where it was, turns round in your hand and always goes the same way
	local swap = self.swap
	if self.wasWet ~= self.inWater then
		self.wasWet = self.inWater
		if self.shown then
			swap.x, swap.v = 1, 0
			self.fromP, self.fromR = self.shown:PointToObjectSpace(hand), at.Rotation:Inverse() * self.shown.Rotation
		end
	end
	if chase(swap, 0, self.settle and 11 or 20, dt) > 0.001 then
		at = C(hand) * at.Rotation * C():Lerp(self.fromR, swap.x) * C(-at:PointToObjectSpace(hand):Lerp(self.fromP, swap.x))
	end
	self.shown = at
	self.stickHold.Transform = at * self.stickOff
	local isOpen = G.o > 0.02 and self.wet.x < 0.5
	if isOpen then
		local wide, tall, z = mix(0.17, 1, G.o), mix(1.1, 1, G.o), self.openSize
		local size = V(z.X * wide, z.Y * tall, z.Z * wide)
		if (self.openU.Size - size).Magnitude > 0.004 then self.openU.Size = size end
		self.openHold.Transform = C(hand) * grip * A(PI, 0, 0) * C(0, self.gripUp * tall + 0.6 * hang, 0) -- hanging, you hold on to the end of the hook
	end
	if isOpen ~= self.shownOpen then
		self.shownOpen = isOpen
		self.openU.Transparency, self.stick.Transparency = isOpen and 0 or 1, isOpen and 1 or 0
	end
end

-- s: mode land/sit/swim/drag/tow, vel, speed 0-1 (water), grounded, pulling, steer (boat), aim (world direction)
-- fly: glide/lift/drop, that you're hanging from your umbrella. Without it the rig finds out itself after a moment in the air. look (world direction): where to look, without it yours follows the camera
function Rig:update(dt, s)
	if not (dt > 0) then return end
	self.t += dt
	local cf, vel, W, G, mode, fresh = self.hrp.CFrame, s.vel, self.W, self.G, s.mode, self.fresh
	local flat, lv = V(vel.X, 0, vel.Z).Magnitude, cf:VectorToObjectSpace(vel)
	if fresh then -- a jump cut: nothing swings on from before
		for _, q in self.springs do q.x, q.v = 0, 0 end
		self.sp.x, self.pace.x, self.sx.x, self.sy.x, self.sz.x = flat, flat, lv.X, lv.Y, lv.Z
		self.firm, self.shown, self.air = 1, nil, s.grounded and 0 or 1
	end

	-- how fast you are turning, sideways and up
	local look, rate = cf.LookVector, 0
	if V(look.X, 0, look.Z).Magnitude > 0.25 then
		local yaw = math.atan2(-look.X, -look.Z)
		if not fresh then rate = clamp(((yaw - self.yaw + PI) % TAU - PI) / dt, -10, 10) end
		self.yaw = yaw
	end
	local climb = asin(clamp(look.Y, -1, 1))
	local rise = fresh and 0 or clamp((climb - self.climb) / dt, -8, 8)
	self.rate, self.climb = rate, climb
	self.steer += ((s.steer or 0) - self.steer) * min(1, dt * 6)

	local canopy = ease(G.h) * clamp(G.o, 0, 1) * (1 - self.wet.x) -- 1 = an open umbrella in your hand
	local hang = choose(self, s, dt, chase(self.sp, flat, 20, dt), canopy)
	if fresh then
		self.fresh, self.fallV = false, 0
		for n, w in W do w.x, w.v = self.goal[n], 0 end
	end
	self.pull = W.heave.x > 0.02 and self.pull + dt or 0

	-- cycles: the run is driven by distance covered, so feet don't skate. Slow steps are short ones
	local pace = chase(self.pace, flat, 10, dt)
	self.gait, self.step = ease((pace - 3) / 9), stepOf(pace)
	if mode ~= "sit" then self.stride += flat * dt / stepOf(flat) * TAU end
	self.kick += dt * (3 + 5.5 * clamp(s.speed or 0, 0, 1))
	if flat > 0.5 then -- which way you go, seen from yourself
		local k = 1 - exp(-min(flat * 1.5, 14) * dt)
		self.ahead += (-lv.Z / flat - self.ahead) * k
		self.side += (lv.X / flat - self.side) * k
	end

	-- the fish pulls you around a corner: the body comes later, the feet even later
	local hauled = mode == "drag"
	spring(self.tailX, hauled and clamp(rate * 9, -42, 42) or 0, 7, 0.4, dt)
	spring(self.tailY, hauled and clamp(rise * 8, -34, 34) or 0, 7, 0.4, dt)
	spring(self.feetX, self.tailX.x * 0.8, 6, 0.35, dt)
	spring(self.feetY, self.tailY.x * 0.8, 6, 0.35, dt)

	-- blend: snappier for jumps, gentler for the tug of war and under the umbrella
	local quick = 9
	if mode == "land" and max(hang, W.glide.x + W.lift.x + W.drop.x, W.swim.x + W.tow.x + W.drag.x) < 0.3 then quick = self.air < 0.07 and 14 or 22 end
	local b, out = self.buf, self.out
	for _, c in out do for i = 1, 6 do c[i] = 0 end end
	for _, n in LAYERS do
		local w = chase(W[n], self.goal[n], quick, dt)
		if abs(w) > 0.0005 then
			POSE[n](b, self, self.t)
			for j, c in out do
				local d = b[j]
				for i = 1, 6 do c[i] += d[i] * w end
			end
		end
	end

	-- what comes on top
	local ground = clamp(W.idle.x + W.run.x, 0, 1)
	hang = clamp(W.glide.x + W.lift.x + W.drop.x, 0, 1) * canopy
	react(self, dt, lv, ground, hang)
	handle(self, dt, hang)
	swing(self, dt, lv, flat, hang)
	watch(self, s, dt, cf)

	-- where the body is. It leans into turns and bends at the hips, so they stay over the feet, or on the seat of a boat
	local tumble = 0
	if self.bumpT then
		local x = (self.t - self.bumpT) / 0.85
		if x >= 1 then self.bumpT = nil else tumble = 360 * (1 - (1 - x) ^ 3) end
	end
	local bank = chase(self.bank, hauled and clamp(rate * 8, -24, 24) or mode == "land" and clamp(rate * flat * 0.11, -11, 11) * (1 - hang) or 0, 7, dt)
	local Root, R, J = out.Root, out.RArm, self.joints
	local tilt = A(0, 0, bank * D) * A(Root[1] * D, 0, 0) * A(0, Root[2] * D, 0) * A(0, 0, Root[3] * D)
	local up = tilt.UpVector
	local hips = min(ground + W.sit.x, 1)
	local pos = V(Root[4] + up.X * hips, Root[5] + (up.Y - 1) * hips, Root[6] + up.Z * hips)
	if hang > 0.001 then pos = pos:Lerp(V(0.3, 2.2 - self.far.x, -0.2) - tilt * V(1.15, 2.17, -0.14), hang) end -- the raised hand stays below the umbrella, the body hangs from it
	Root[4], Root[5], Root[6] = pos.X, pos.Y, pos.Z
	stand(self, dt, C(pos) * tilt, ground, mode == "land" and self.air < 0.07 and tumble == 0)

	-- write the joints
	local body = C(pos) * A(0, 0, tumble * D) * tilt
	for key, j in J do
		local c = out[key]
		local m = key == "Root" and body or C(c[4], c[5], c[6]) * A(c[1] * D, c[2] * D, c[3] * D)
		j.motor.Transform = j.into * m * j.out
	end
	self.wrote = J.Head.motor.Transform
	if self.stick and self.stick.Parent then carry(self, s, dt, cf, lv, body, tilt, J.RArm.at * C(R[4], R[5], R[6]) * A(R[1] * D, R[2] * D, R[3] * D) * J.RArm.rest, hang) end
end

return Rig
