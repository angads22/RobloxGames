# the body itself (the real PuddleRig on the real R6 joints): it stands, walks, runs, jumps, falls, hangs from the umbrella, swims, fishes, sits and rolls. No joint may jump from one frame to the next,
# feet stay where they stand and come down when you hear the step, the hand stays on the umbrella, no arm goes through the head and no leg through the other. Then: does it lean, look and swing the right way, does every pose come up, everything the game asks of the rig, other frame rates, hitches, and random things at random moments.
# Changed a pose or a number in FEEL? Run this. The lines with ok tell you how it moves now. The limits are about one and a half times what looked right when they were made
import run
from transpile import convert
from lupa import lua54
L=lua54.LuaRuntime(unpack_returned_tuples=True)
for f in ('roblox','uimock'): L.execute(run.here(f+'.lua'))
L.globals().SRC=convert(run.read('PuddleRig'))
L.execute(r'''
GOOD, BAD = 0, 0
math.clamp = function(x, a, b) return x < a and a or x > b and b or x end -- lets NaN through, like the real one
local V, C, A, PI, D, UP, clamp, exp, sin, cos, abs, max, min = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi / 180, Vector3.new(0, 1, 0), math.clamp, math.exp, math.sin, math.cos, math.abs, math.max, math.min
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
local function flat(v) return V(v.X, 0, v.Z) end
local function between(a, b) -- the turn from one CFrame to another: axis and angle
	local r = (a:Inverse() * b).r
	local x, y, z = r[8] - r[6], r[3] - r[7], r[4] - r[2]
	local s = math.sqrt(x * x + y * y + z * z)
	if s < 1e-6 then
		if r[1] + r[5] + r[9] > 0 then return UP, 0 end
		local i = r[1] > max(r[5], r[9]) and 1 or r[5] > r[9] and 2 or 3 -- half a turn: the axis is in the biggest column
		return (V(r[i], r[3 + i], r[6 + i]) + V(i == 1 and 1 or 0, i == 2 and 1 or 0, i == 3 and 1 or 0)).Unit, PI
	end
	return V(x / s, y / s, z / s), math.atan(s, r[1] + r[5] + r[9] - 1)
end
getmetatable(C()).Lerp = function(a, b, t) local axis, w = between(a, b) return C(a.Position:Lerp(b.Position, t)) * a.Rotation * CFrame.fromAxisAngle(axis, w * t) end -- the everyday stand-in doesn't really turn

---------------------------------------------------------------- a body with the joints Roblox gives it, and an umbrella like the ones in the kit
local BACK, RIGHT, LEFT = {-1, 0, 0, 0, 0, 1, 0, 1, 0}, {0, 0, 1, 0, 1, 0, -1, 0, 0}, {0, 0, -1, 0, 1, 0, 1, 0, 0}
local R6 = {{"RootJoint", "HumanoidRootPart", "Torso", {0, 0, 0}, {0, 0, 0}, BACK}, {"Neck", "Torso", "Head", {0, 1, 0}, {0, -0.5, 0}, BACK}, {"Right Shoulder", "Torso", "Right Arm", {1, 0.5, 0}, {-0.5, 0.5, 0}, RIGHT},
	{"Left Shoulder", "Torso", "Left Arm", {-1, 0.5, 0}, {0.5, 0.5, 0}, LEFT}, {"Right Hip", "Torso", "Right Leg", {1, -1, 0}, {0.5, 1, 0}, RIGHT}, {"Left Hip", "Torso", "Left Leg", {-1, -1, 0}, {-0.5, 1, 0}, LEFT}}
local SIZE = {HumanoidRootPart = V(2, 2, 1), Torso = V(2, 2, 1), Head = V(2, 1, 1), ["Left Arm"] = V(1, 2, 1), ["Right Arm"] = V(1, 2, 1), ["Left Leg"] = V(1, 2, 1), ["Right Leg"] = V(1, 2, 1)}
local function part(n, size, at, parent) local p = Instance.new("Part") p.Name, p.Size, p.CFrame, p.Parent = n, size, at, parent return p end
local function body(without) -- without: a part or a joint that didn't load
	local m = Instance.new("Model") m.Name, m.Parent = "Tester", workspace
	for n, size in pairs(SIZE) do if n ~= without then part(n, size, C(0, 3, 0), m) end end
	for _, e in ipairs(R6) do
		local a, b = m:FindFirstChild(e[2]), m:FindFirstChild(e[3])
		if a and b and e[1] ~= without then
			local j, p, q = Instance.new("Motor6D"), e[4], e[5]
			j.Name, j.Part0, j.Part1, j.C0, j.C1, j.Transform, j.Parent = e[1], a, b, C(p[1], p[2], p[3], table.unpack(e[6])), C(q[1], q[2], q[3], table.unpack(e[6])), C(), a
		end
	end
	Instance.new("LocalScript", m).Name = "Animate"
	return m
end
local OPEN, CLOSED, TIP = C(0, 1.6, 0), C(0, 0.6, 0), V(0, -2.5, 0) -- the middle of each umbrella part, and the tip of a closed one, seen from the middle of the umbrella
local function load_() return assert(load(SRC, "=PuddleRig"))() end

---------------------------------------------------------------- you: flat ground at height 0, water, a boat, a fish, the sky. Speeds like in PuddleCore, PuddleBoat and PuddleOther
local P = {} P.__index = P
function P:gear() -- an umbrella from the shop
	if self.open then self.open:Destroy() self.stick:Destroy() end
	self.open, self.stick = part("Core", V(5.6, 3.82, 5.6), OPEN, workspace), part("Core", V(0.8, 4, 0.8), CLOSED, workspace)
	self.rig:setGear(self.open, self.stick, OPEN, CLOSED)
end
local function new(Rig, step)
	math.randomseed(7)
	local p = setmetatable({Rig = Rig or load_(), step = step or 1 / 60, t = 0, pos = V(0, 3, 0), vel = V(), yaw = 0, turn = C(), kind = "land", wish = V(), ground = 0, on = true, rng = Random.new(11), heard = {}}, P)
	p.char = body() PLAYER.Character = p.char
	p.rig = p.Rig.new(p.char)
	p:gear()
	p.rig.onMove = function(n) table.insert(p.heard, n) end
	return p
end
function P:face(goal, k, h) self.yaw = self.yaw + clamp(((goal - self.yaw + PI) % (2 * PI) - PI) * (1 - exp(-k * h)), -14 * h, 14 * h) end
function P:ahead() return V(-sin(self.yaw), 0, -cos(self.yaw)) end
local KIND = {}
function KIND.land(p, h) -- wish: where you want to go and how fast. fixed: you keep looking ahead, like with Shift Lock
	local side, y = flat(p.vel):Lerp(p.wish, 1 - exp(-(p.on and 11 or 4) * h)), p.on and 0 or p.vel.Y - 196.2 * h
	if p.on and p.jump then p.on, p.jump, y = false, nil, 53.2 end
	if p.wish.Magnitude > 0.1 and not p.fixed then p:face(math.atan(-p.wish.X, -p.wish.Z), 14, h) elseif side.Magnitude < 0.05 then side = V() end
	p.vel, p.turn = V(side.X, y, side.Z), p.turn:Lerp(A(0, p.yaw, 0), 1 - exp(-20 * h))
end
function KIND.swim(p, h) -- wish: the same, up and down too
	local w = p.wish
	p.vel = p.vel:Lerp(w, 1 - exp(-5 * h))
	if flat(w).Magnitude > 0.2 then p:face(math.atan(-w.X, -w.Z), 6, h) end
	local tilt = w.Magnitude > 0.1 and math.asin(w.Unit.Y) or PI / 2
	p.turn = p.turn:Lerp(CFrame.fromMatrix(V(), V(cos(p.yaw), 0, -sin(p.yaw)), p:ahead() * cos(tilt) + UP * sin(tilt)), 1 - exp(-7 * h))
end
function KIND.fish(p, h) -- it pulls you along and changes its mind all the time
	local f = p.fish
	if p.t > f.next then local r = p.rng:NextUnitVector() f.next, f.want = p.t + p.rng:NextNumber(0.5, 1.2), (f.dir + V(r.X, r.Y * 0.6, r.Z) * 1.6).Unit end
	f.dir = f.dir:Lerp(f.want, min(1, h * 4)).Unit
	f.pos = f.pos + f.dir * (p.pulling and 21 or 28) * h
	local to = f.pos - p.pos
	p.vel = p.vel:Lerp(to.Magnitude > 12 and to.Unit * min((to.Magnitude - 12) * 7, 75) or V(), min(1, h * 7))
	if abs(to.Unit.Y) < 0.98 then p.turn, p.yaw = p.turn:Lerp(CFrame.lookAlong(V(), to.Unit), 1 - exp(-18 * h)), math.atan(-to.X, -to.Z) end
end
function KIND.boat(p, h) -- gas, wheel: -1 to 1
	p.going, p.steer = p.going + ((p.gas or 0) * 54 - p.going) * min(1, h), p.steer + ((p.wheel or 0) - p.steer) * min(1, h * 4)
	p.yaw = p.yaw - p.steer * 1.75 * h * (0.35 + 0.65 * abs(p.going / 54))
	p.vel, p.turn = p:ahead() * p.going, p.turn:Lerp(A(0, p.yaw, 0) * A(4.5 * D * p.going / 54, 0, -10 * D * p.steer * abs(p.going / 54)), 1 - exp(-12 * h))
end
function KIND.fly(p, h) -- fly: glide, lift or drop
	local v = flat(p.vel):Lerp(p.wish * (p.fly == "glide" and 1 or 0.55), min(1, h * 2.6))
	if p.wish.Magnitude > 0.1 then p:face(math.atan(-p.wish.X, -p.wish.Z), 8, h) end
	p.vel, p.turn = V(v.X, p.fly == "drop" and max(p.vel.Y - 117.7 * h, -90) or p.vel.Y + ((p.fly == "lift" and 44 or -13) - p.vel.Y) * min(1, h * 6), v.Z), p.turn:Lerp(A(0, p.yaw, 0), 1 - exp(-20 * h))
end
local MODE = {land = "land", fly = "land", swim = "swim", fish = "drag", boat = "sit"}
function P:frame(dt)
	STEP(dt, dt)
	local n = dt > 0 and math.ceil(dt * 240 - 1e-6) or 0 -- small steps, so the way is the same at any frame rate
	for _ = 1, n do
		local h = dt / n
		self.t = self.t + h KIND[self.kind](self, h) self.pos = self.pos + self.vel * h
		if self.ground and not self.on and self.vel.Y <= 0 and self.pos.Y <= self.ground + 3 then self.pos, self.vel, self.on, self.kind, self.fly = V(self.pos.X, self.ground + 3, self.pos.Z), flat(self.vel), true, "land", nil end
	end
	local h, k = self.char.HumanoidRootPart, self.kind
	h._p.CFrame, h.AssemblyLinearVelocity = C(self.pos) * self.turn, self.vel
	workspace.CurrentCamera._p.CFrame = CFrame.lookAt(self.pos + (self.cam or V(0, 3, 12)), self.pos)
	local mode = self.mode or self.tow and "tow" or MODE[k]
	self.rig:update(dt, {mode = mode, vel = self.vel, speed = clamp(self.vel.Magnitude / 19, 0, 1), grounded = k ~= "fly" and self.on, pulling = self.pulling or false, steer = self.steer or 0, aim = (k == "fish" or self.tow) and (self.fish.pos - self.pos).Unit or nil, fly = self.fly})
	for _, e in ipairs(ERRORS) do error(e) end
	if self.over then self.over(dt) end
	for _, e in ipairs(R6) do local j = self.char[e[2]][e[1]] j.Part1._p.CFrame = j.Part0._p.CFrame * j.C0 * j.Transform * j.C1:Inverse() end -- what Roblox does with the joints
	for _, u in ipairs({self.open, self.stick}) do if u:FindFirstChild("Hold") then u._p.CFrame = self.char.Torso._p.CFrame * (u.Hold.Transform or C()) end end
	self:look(dt)
end
-- what a scene may do. Everything counts as if a frame took 1/60 s. turn: degrees a joint turns, jolt: how much that changes at once, shift: studs it moves, brolly: the umbrella
local LIMIT = {turn = {Torso = 10, Head = 10}, jolt = {Torso = 5, Head = 5}, turns = 21, jolts = 12, shift = 0.27, brolly = 0.45}
local WILD = {turn = {Torso = 32, Head = 10, ["Right Arm"] = 40, ["Left Arm"] = 20}, jolt = {Torso = 30, Head = 5, ["Right Arm"] = 38, ["Left Arm"] = 12}, turns = 21, jolts = 12, shift = 0.27, brolly = 1.7} -- while the umbrella moves, or you roll
local EDGE = {{0, 0}, {-0.5, -0.5}, {-0.5, 0.5}, {0.5, -0.5}, {0.5, 0.5}, {0, -0.5}, {0, 0.5}, {-0.5, 0}, {0.5, 0}}
local function into(c, arm) -- how many studs an arm is in the head
	local at, most = c.Head._p.CFrame:Inverse() * arm._p.CFrame, 0
	for _, e in ipairs(EDGE) do for y = -1, 1, 0.2 do local q = at * V(e[1], y, e[2]) most = max(most, 0.6 - max(abs(q.X), abs(q.Y), abs(q.Z))) end end
	return most
end
local function lowest(p) local r, z = p._p.CFrame.r, p.Size return p._p.CFrame.Y - (abs(r[4]) * z.X + abs(r[5]) * z.Y + abs(r[6]) * z.Z) / 2 end
function P:start() self.m, self.was = {turn = {0}, jolt = {0}, shift = {0}, low = 9, high = -9, slip = 0, way = 0, late = 0, off = 0, head = 0, legs = 0, tip = 0, bad = nil}, nil end -- start counting
function P:look(dt)
	local m, c, r, now = self.m, self.char, self.rig, {}
	if not m then return end
	local function most(what, v, limit, who) local k = v / limit if k > m[what][1] then m[what] = {k, ("%s %.2f at %.2f s"):format(who, v, self.t - m.t0)} end end
	m.t0 = m.t0 or self.t
	local usual, W = dt > 0 and dt < 0.034, self.wild and WILD or LIMIT
	for _, e in ipairs(R6) do
		local a, b, n = c[e[2]]._p.CFrame, c[e[3]]._p.CFrame, e[3]
		local rel = a:Inverse() * b
		local s = rel.X + rel.Y + rel.Z + rel.r[1] + rel.r[5] + rel.r[9]
		if s ~= s or abs(s) > 99 then m.bad = m.bad or ("%s is gone at %.2f s"):format(n, self.t - m.t0) return end
		local q = {rel = rel, at = rel * V(table.unpack(e[5]))} -- at: where it turns
		local was = self.was and self.was[n]
		if was and usual then
			local axis, w = between(was.rel, rel)
			q.w = axis * (w / D / 60 / dt)
			most("turn", q.w.Magnitude, W.turn[n] or W.turns, n) most("shift", (q.at - was.at).Magnitude / 60 / dt, W.shift, n)
			if was.w then most("jolt", (q.w - was.w).Magnitude, min(W.jolt[n] or W.jolts, self.soft or 99), n) end
		end
		now[n] = q
	end
	-- the umbrella itself, and the right hand on it
	now.u = self.open.Transparency < 0.5 and self.open or self.stick
	now.mid = c.HumanoidRootPart._p.CFrame:Inverse() * now.u._p.CFrame.Position
	if self.was and usual and self.was.u == now.u then most("shift", (now.mid - self.was.mid).Magnitude / 60 / dt, W.brolly, "the umbrella") end
	if r.held and (self.grip or (self.quiet or 0) > 1.6) then -- grip: it was in your hand before
		local open = self.open.Transparency < 0.5
		local u = open and self.open or self.stick
		local mid = u._p.CFrame * V(0, -(open and OPEN or CLOSED).Y * u.Size.Y / (open and 3.82 or 4), 0)
		local d = c["Right Arm"]._p.CFrame * V(0, -1, 0) - mid
		local along = d:Dot(u._p.CFrame.UpVector)
		m.off = max(m.off, (d - u._p.CFrame.UpVector * along).Magnitude + max(0, abs(along) - 3.4))
	end
	-- arms in the head, legs in each other
	if not self.wild then
		m.head = max(m.head, into(c, c["Right Arm"]), into(c, c["Left Arm"]))
		local a, b = c.Torso._p.CFrame:Inverse() * c["Right Leg"]._p.CFrame * V(0, -1, 0), c.Torso._p.CFrame:Inverse() * c["Left Leg"]._p.CFrame * V(0, -1, 0)
		if abs(a.Z - b.Z) < 0.8 then m.legs = max(m.legs, 1 - (a.X - b.X)) end
	end
	self.quiet = (self.quiet or 0) + dt
	-- the feet, while you're on the ground for a while. In a roll they fly
	self.stood = self.kind == "land" and self.on and not self.wild and (self.stood or 0) + dt or 0
	self.here = self.kind == "land" and self.on and (self.here or 0) + dt or 0 -- how long you've been on the ground
	if self.here > 0.5 and r.held and self.quiet > 1.6 and self.stick.Transparency < 0.5 then m.tip = max(m.tip, self.ground - (self.stick._p.CFrame * CLOSED:Inverse() * TIP).Y) end
	self.straight = self.stood > 0 and (self.vel - self.wish).Magnitude < 0.5 and (self.straight or 0) + dt or 0
	now.feet = {}
	if self.stood > 0.7 then
		local v = flat(self.vel).Magnitude
		for _, n in ipairs({"Right Leg", "Left Leg"}) do now.feet[n] = {lowest(c[n]) - self.ground, c[n]._p.CFrame * V(0, -1, 0)} end
		local a, b = now.feet["Right Leg"][1], now.feet["Left Leg"][1]
		m.low, m.high = min(m.low, a, b), max(m.high, min(a, b))
		for n, f in pairs(now.feet) do
			local was = self.was and self.was.feet[n]
			if was and v > 3 then
				local way = flat(f[2] - was[2]).Magnitude
				if f[1] < 0.05 and f[1] == min(a, b) and was[1] < 0.05 then m.slip, m.way = m.slip + way, m.way + v * dt end
				f.down = f[1] < 0.08 and way < v * dt / 2 -- it stands
				if f.down and was.down == false and v > 7.5 and self.straight > 0.8 then local s = r.stride / PI % 1 m.late = max(m.late, min(s, 1 - s)) end -- PuddleCore plays a step each time the stride passes another PI
			end
		end
	end
	self.was = now
end
function P:go(sec, each) local t0 = self.t for _ = 1, math.floor(sec / self.step + 0.5) do if each then each(self.t - t0) end self:frame(self.step) end end
function P:ask(what, ...) self.quiet = 0 self.rig[what](self.rig, ...) end
function P:sea(on) if on then self.kind, self.ground = "swim", nil else self.kind, self.ground, self.wish, self.on = "land", self.pos.Y - 3, V(), true end self:ask("swim", on) end
function P:hook() self.kind, self.fish = "fish", {pos = self.pos + self:ahead() * 14, dir = self:ahead(), want = self:ahead(), next = self.t + 0.6} end
function P:sail() self.kind, self.on, self.ground, self.going, self.steer = "boat", true, nil, 0, 0 end
function P:ashore() self.kind, self.ground, self.vel, self.on = "land", self.pos.Y - 3, V(), true end
local function scene(what, f, wild) -- wild: with rolls or umbrella moves. p.soft: how much a turn may change at once, where it should be calmer than usual. p.slips: how much the feet may slide
	local p = new()
	p.wild = wild
	p:go(0.2) p:start()
	local ok, e = xpcall(f, debug.traceback, p)
	if not ok then test(what, false, e) return end
	local m, why = p.m, nil
	for _, k in ipairs({"turn", "jolt", "shift"}) do if m[k][1] > 1 then why = (why and why .. ", " or "") .. ({turn = "turns too fast: ", jolt = "jerks: ", shift = "jumps aside: "})[k] .. m[k][2] end end
	local feet = m.high > -9 and ("feet %.2f to %.2f over the ground"):format(m.low, m.high) or ""
	if m.low < -0.1 or m.high > 0.62 then why = (why and why .. ", " or "") .. feet end
	if m.way > 0 then
		feet = feet .. (", slipping %.0f %%, %.2f of a step beside the sound"):format(m.slip / m.way * 100, m.late)
		if m.slip / m.way > (p.slips or 0.35) or m.late > 0.2 then why = (why and why .. ", " or "") .. feet end
	end
	if m.off > 0.3 then why = (why and why .. ", " or "") .. ("the umbrella is %.2f studs from the hand"):format(m.off) end
	for k, w in pairs({head = {0.3, "an arm is %.2f studs in the head"}, legs = {0.3, "the legs go %.2f studs through each other"}, tip = {0.55, "the umbrella is %.2f studs in the ground"}}) do if m[k] > w[1] then why = (why and why .. ", " or "") .. w[2]:format(m[k]) end end
	test(what, not (m.bad or why), m.bad or why or m.turn[2]:gsub(" at", " degrees a frame at") .. (feet ~= "" and ", " .. feet or ""))
end

---------------------------------------------------------------- the scenes
local F, S = V(0, 0, -1), V(1, 0, 0)
function SCENES()
	print("on land")
	scene("standing", function(p) p:go(7) end)
	scene("walking", function(p) p.wish = F * 8 p:go(4) end)
	scene("running", function(p) p.wish = F * 16 p:go(4) end)
	scene("faster, like in the sky and in the jungle", function(p) p.wish = F * 20 p:go(2) p.wish = F * 21 p:go(3) end)
	scene("sideways and backwards, always looking ahead", function(p) p.fixed, p.slips = true, 0.65 for i = 0, 7 do p.wish = V(sin(i * PI / 4), 0, -cos(i * PI / 4)) * 16 p:go(0.8) end end)
	scene("setting off, stopping and tapping the key", function(p) p.wish = F * 16 p:go(1.2) p.wish = V() p:go(1) for i = 1, 8 do p.wish = F * (i % 2 * 16) p:go(0.05 * i) end p.wish = V() p:go(0.6) end)
	scene("the same with the closed umbrella in your hand", function(p) p.wild, p.slips = true, 0.5 p:ask("hold", true) p:go(2) p.wild, p.wish = false, F * -16 p:go(1) for _, v in ipairs({16, 21}) do p.wish = F * v p:go(1.2) p.wish = V() p:go(1) for i = 1, 8 do p.wish = F * (i % 2 * v) p:go(0.05 * i) end end end)
	scene("turning around, circles and zigzag", function(p) p.slips = 0.5 p.wish = F * 16 p:go(1) p.wish = F * -16 p:go(1) p:go(2, function(t) p.wish = V(sin(t * 5), 0, cos(t * 5)) * 16 end) p:go(2, function(t) p.wish = (F + S * (t % 0.6 < 0.3 and 1 or -1)).Unit * 16 end) end)
	scene("jumping, standing and running", function(p) p.jump = true p:go(1.3) p.wish = F * 16 p:go(1) for _ = 1, 4 do p.jump = true p:go(0.56) end p:go(1) p.ground, p.on = p.ground - 1.5, false p:go(0.8) end)
	scene("thrown high up, and landing", function(p) p.vel, p.on, p.wish = V(0, 128, -46), false, F * 46 p:go(1.3) p.wish = V() p:go(1.4) end)
	scene("a long fall, and up again at once", function(p) for _, wait in ipairs({1, 3, 6}) do p.vel, p.on = V(0, 160, 0), false p:go(0.5) while not p.on do p:frame(p.step) end p:go(wait / 60) p.jump = true p:go(1.2) end end)
	scene("the head, when a move has a pose for it", function(p) -- like PuddleMoves does it, and the camera is beside you
		p.cam = V(12, 3, 7)
		local on, w, j, c = false, 0, p.rig.joints.Head, p.rig.out.Head
		p.over = function(dt) w = w + ((on and 1 or 0) - w) * (1 - exp(-dt * 13)) if w > 0.004 then j.motor.Transform = j.into * C(c[4] * (1 - w), c[5] * (1 - w), c[6] * (1 - w)) * A((c[1] + (10 - c[1]) * w) * D, c[2] * (1 - w) * D, c[3] * (1 - w) * D) * j.out end end
		local function yaw() local l = (p.char.Torso._p.CFrame:Inverse() * p.char.Head._p.CFrame).LookVector return math.atan(-l.X, -l.Z) / D end
		p:go(2) local before = yaw() on = true p:go(2) local during = yaw() on = false p:go(2)
		test("   you look where the camera looks, but not during the move", before > 20 and abs(during) < 3 and abs(yaw() - before) < 8, ("%.0f, %.0f, %.0f degrees"):format(before, during, yaw()))
	end)
	print("under the umbrella")
	scene("the long drop, gliding, turning, warm air, landing", function(p)
		p.wild, p.kind, p.fly, p.ground, p.on, p.vel = true, "fly", "drop", nil, false, V(0, -30, 0) p:ask("shelter", true) p:ask("cut", false) p.was = nil p:go(2.2)
		p.wild, p.fly = false, "glide" p:go(1.5) p.wish = F * 36 p:go(2) p.wish = S * 36 p:go(1.2) p.fly = "lift" p:go(1.5) p.fly, p.ground, p.wish = "glide", p.pos.Y - 9, F * 8 p:go(2)
		local W = p.rig.W test("   on your feet again", p.kind == "land" and W.idle.x + W.run.x > 0.95, ("%.2f"):format(W.idle.x + W.run.x))
	end)
	scene("out, open, closed and away, standing", function(p) for _, on in ipairs({true, false}) do p:ask("hold", true) p:go(1.2) p:ask("shelter", on) p:go(2.5) p:ask("hold", false) p:go(1.4) end p:gear() p:ask("redraw") p:go(2.5) end, true)
	scene("the same while running", function(p) p.wish = F * 16 for _, on in ipairs({true, false}) do p:ask("hold", true) p:go(1.2) p:ask("shelter", on) p:go(2.5) p.jump = true p:go(1) p:ask("hold", false) p:go(1.4) end p:ask("hold", true) p:go(0.12) p:ask("hold", false) p:go(1) end, true)
	scene("running and jumping in the rain", function(p) p.wild = true p:ask("shelter", true) p:ask("hold", true) p:go(2.5) p.wild = false p.wish = F * 16 p:go(1) for i = 1, 4 do p.jump = true p:go(0.45 + 0.1 * i) end p.wish = V() p:go(1) p.jump = true p:go(1.3) end)
	print("in the water")
	scene("falling in, floating, swimming, up, down, circles", function(p) p.wild = true p:sea(true) p:go(1) p.wild, p.soft = false, 6 p:go(2) p.wish = F * 21 p:go(2) p.wish = UP * 21 p:go(1.5) p.wish = V(0, -0.94, -0.34) * 21 p:go(1.5) p:go(3, function(t) p.wish = V(sin(t * 3), 0, cos(t * 3)) * 21 end) p.wish = V() p:go(1.5) end)
	scene("in and out with the umbrella", function(p) p:ask("shelter", true) p:ask("hold", true) p:go(1.5) for _ = 1, 2 do p:sea(true) p.wish = F * 21 p:go(1.4) p:sea(false) p:go(1.4) p:ask("hold", false) p:go(1) end p:sea(true) p:go(0.25) p:sea(false) p:go(1) p:sea(true) p.wish = F * 21 p:go(1.2) p:sea(false) p.vel, p.on = V(0, 45, -16), false p:go(1.4) end, true)
	scene("a fish pulls you, you pull back, it gives up", function(p) p.wild = true p:sea(true) p:go(1) p.wild = false p:hook() p:go(5) p.pulling = true p:go(3) p.pulling = false p:go(1) for i = 1, 12 do p.pulling = i % 2 == 1 p:go(0.05 + 0.02 * i) end p.kind, p.tow, p.wish = "swim", true, F * 17 p:go(3) end)
	scene("only just in the water, with the closed umbrella", function(p)
		p:ask("hold", true) p:go(1.5) p.heard, p.grip = {}, true
		local open, loud = 0, 0
		for _, s in ipairs({0.03, 0.07, 0.12, 0.2, 0.3, 0.5}) do p:sea(true) p:go(s) p:sea(false) p:go(0.9, function() open = max(open, p.rig.G.o, p.rig.shownOpen and 1 or 0) end) end
		for _, n in ipairs(p.heard) do if n ~= "back" then loud = loud + 1 end end -- back is only the arm, PuddleCore has no sound for it
		test("   it stays closed, and silent", open < 0.1 and loud == 0, ("%.2f open, %d sounds"):format(open, loud))
	end, true)
	scene("a long fall that ends in the water, or on the hook", function(p)
		local low = 0 local function watch() low = max(low, abs(p.rig.sq.x)) end
		p.wild, p.vel, p.on = true, V(0, 120, 0), false p:go(1.1) p:sea(true) p:go(1.5) p:sea(false) p:go(1.5, watch)
		p.kind, p.fly, p.ground, p.on, p.vel = "fly", "drop", nil, false, V(0, -80, 0) p:ask("shelter", true) p:ask("cut", false) p.was = nil p:go(1) p:hook() p:go(2) p.kind, p.on = "land", true p:frame(p.step) p.kind, p.fly, p.on = "fly", "glide", false p:go(1, watch) -- for one frame the game thinks you stand
		test("   then it's over, you don't land once more", low < 0.05, ("%.2f"):format(low))
	end)
	print("all the rest")
	scene("in a boat", function(p)
		local a, b = V(9, 9, 9), V(-9, -9, -9)
		local function seat() local at = p.char.HumanoidRootPart._p.CFrame:Inverse() * p.char.Torso._p.CFrame * V(0, -1, 0) a, b = V(min(a.X, at.X), min(a.Y, at.Y), min(a.Z, at.Z)), V(max(b.X, at.X), max(b.Y, at.Y), max(b.Z, at.Z)) end
		p:sail() p:go(1) p.gas = 1 p:go(3, seat) p.wheel = -1 p:go(1.5, seat) p.wheel = 1 p:go(1.5, seat) p:go(1.5, function(t) p.wheel = t % 0.5 < 0.25 and 1 or -1 seat() end) p.gas, p.wheel = -1, 0 p:go(2, seat)
		test("   you stay on the bench", (b - a).Magnitude < 0.12, ("%.2f studs"):format((b - a).Magnitude))
		p:ashore() p:go(0.8)
	end)
	scene("rolling", function(p)
		local low = 9 local function watch() low = min(low, p.char.Torso._p.CFrame.UpVector.Y) end
		p.wish = F * 16 p:go(0.5) p:ask("bump") p:go(1.2, watch) p:sea(true) p.wish = F * 21 p:go(1) p:ask("bump") p:go(1)
		test("   head over heels", low < -0.9, ("%.2f"):format(low))
	end, true)
	scene("through a puddle and back", function(p)
		p:ask("shelter", true) p:ask("hold", true) p.wish = F * 16 p:go(1.5)
		p.kind, p.ground, p.vel, p.was = "swim", nil, V(0, -40, 0), nil p:ask("shelter", false) p:ask("cut", true) p.wish = F * 21 p:go(2)
		p:ashore() p.pos, p.was, p.wish = p.pos + UP * 0.4, nil, V() p.ground, p.on = p.ground - 0.4, false p:ask("shelter", true) p:ask("cut", false) p:go(1.4)
	end, true)
end

---------------------------------------------------------------- the right way round, and nothing forgotten. A wrong sign moves just as smoothly, the scenes can't see it
function WAYS()
	print("which way")
	local p, X
	local function of(n, v) return p.char[n]._p.CFrame:VectorToWorldSpace(v) end
	local function at(n, y) return p.char[n]._p.CFrame * V(0, y or 0, 0) end
	local function feet() return (at("Right Leg", -1) + at("Left Leg", -1)) / 2 end
	local function way(what, sec, least, f, each) -- f: how far it goes the right way. least < 0: the average counts, else the most
		local most, sum, n = -9, 0, 0
		p:go(sec, function(t) if each then each(t) end if t > 0 then local v = f() most, sum, n = max(most, v), sum + v, n + 1 end end)
		local v = least < 0 and sum / n or most test(what, v > abs(least), ("%.2f"):format(v))
	end
	local function fresh(f) p, X = new(), V(1, 0, 0) p.over = function() p.cam = p.eye or p:ahead() * -12 + UP * 3 end if f then f() end end -- the camera stays behind you
	fresh() p:go(0.5) p.wish = F * 16 way("setting off you lean ahead", 0.3, 0.1, function() return of("Torso", UP):Dot(F) end) p:go(1)
	way("each arm swings against the leg on its side", 0.8, -0.1, function() return -(at("Right Arm", -1) - at("Torso")):Dot(F) * (at("Right Leg", -1) - at("Torso")):Dot(F) end)
	p.wish = V() way("stopping you lean back", 0.4, 0.02, function() return -of("Torso", UP):Dot(F) end)
	for _, s in ipairs({1, -1}) do
		fresh() p.wish = F * 16 p:go(1)
		local function curve(t) p.wish = V(-sin(t * 4) * s, 0, -cos(t * 4)) * 16 end
		way(s > 0 and "in a curve to the left you lean into it" or "to the right, too", 1.2, -0.02, function() return of("Torso", UP):Dot(of("HumanoidRootPart", X)) * -s end, curve)
		way("   and your head looks there", 1.2, -0.03, function() return of("Head", F):Dot(of("Torso", X)) * -s end, function(t) curve(t + 1.2) end)
	end
	fresh() p.jump = true p:go(0.3) while not p.on do p:frame(p.step) end way("landing you go down", 0.3, 0.04, function() return p.pos.Y - at("Torso").Y end)
	fresh(function() p:ask("shelter", true) p:ask("hold", true) p:go(2.5) end) local up = p.open._p.CFrame.Y - at("Torso").Y p.jump = true p:go(0.38) way("falling, the open umbrella pulls your arm up", 0.1, -0.05, function() return p.open._p.CFrame.Y - at("Torso").Y - up end)
	fresh() p.eye = V(12, 8, 7) p:go(1) way("you look where the camera looks", 1, -0.1, function() local c = workspace.CurrentCamera._p.CFrame.LookVector return of("Head", F):Dot(c) - of("Torso", F):Dot(c) end) way("   down, too", 0.5, -0.03, function() return -of("Head", F).Y end)
	fresh(function() p.kind, p.fly, p.ground, p.on, p.vel = "fly", "glide", nil, false, V(0, -13, 0) p:ask("shelter", true) p:ask("cut", false) p:go(1.5) end)
	way("in the sky you hang below the umbrella", 0.5, -3, function() return p.open._p.CFrame.Y - at("Head").Y end) way("   by your hand", 0.5, -0.5, function() return at("Right Arm", -1).Y - at("Head").Y end) way("   and it stays upright", 0.5, -0.8, function() return p.open._p.CFrame.UpVector.Y end)
	p.wish = F * 36 way("flying off, your feet stay behind", 1.2, 0.2, function() return (at("Head") - feet()):Dot(F) end) p:go(1.5) p.wish = V() way("   and when you stop they swing on", 1.2, 0.3, function() return (feet() - at("Head")):Dot(F) end)
	fresh() p:sail() p.gas = 1 p:go(3) p.wheel = 1 way("in a boat you look where you steer", 1.5, -0.08, function() return of("Head", F):Dot(of("Torso", X)) end) way("   and lean there", 1, -0.01, function() return of("Torso", UP):Dot(of("HumanoidRootPart", X)) end)
	p.wheel = 0 p:go(1) p.gas = -1 way("   and braking throws you ahead", 0.6, 0.05, function() return of("Torso", UP):Dot(of("HumanoidRootPart", F)) end)
	fresh() p:sea(true) p.wish = F * 21 p:go(1.5) way("swimming, the umbrella points ahead", 0.5, -0.7, function() return p.stick._p.CFrame.UpVector:Dot(F) end)
	p:hook() p.fish.next, p.fish.want = 99, F p:go(1) way("on the hook it points at the fish", 0.5, -0.9, function() return p.stick._p.CFrame.UpVector:Dot((p.fish.pos - p.pos).Unit) end)
	p.fish.want = -X way("   and in a curve your feet come later", 0.6, 0.2, function() return (feet() - at("Torso")):Dot(of("HumanoidRootPart", -X)) end)
end
function SHOWN()
	print("every pose comes up")
	local p
	local function shows(n, sec) local most = 0 p:go(sec or 1, function() most = max(most, (p.rig.W[n] or {x = 0}).x) end) test(n, most > 0.7, ("%.2f"):format(most)) end
	p = new() shows("idle") p.wish = F * 16 shows("run") p.jump = true shows("rise", 0.4) p:go(1) p.vel, p.on = V(0, 110, 0), false p:go(0.8) shows("fall", 0.8)
	p = new() p.kind, p.fly, p.ground, p.on, p.vel = "fly", "drop", nil, false, V(0, -60, 0) p:ask("shelter", true) p:ask("cut", false) shows("drop") p.fly = "glide" shows("glide", 1.5) p.fly = "lift" shows("lift", 1.5)
	p = new() p:sail() shows("sit") p = new() p:sea(true) shows("float") p.wish = F * 21 shows("swim") p:hook() shows("drag") p.pulling = true shows("heave") p.kind, p.tow, p.pulling, p.wish = "swim", true, false, F * 17 shows("tow", 1.5)
end

---------------------------------------------------------------- what the game asks for
function ASKS()
	print("what the others count on (PuddleCore, PuddleMoves, PuddlePlayers)")
	local p = new() local r = p.rig p:go(0.2)
	local missing = {} for _, n in ipairs({"update", "setGear", "play", "hold", "swim", "shelter", "redraw", "cut", "bump"}) do if type(r[n]) ~= "function" then table.insert(missing, n) end end
	for _, n in ipairs({"joints", "out", "G", "W", "wet", "openHold", "stride", "kick", "steer", "sq", "torso", "hrp", "char"}) do if r[n] == nil then table.insert(missing, n) end end test("everything is there", #missing == 0, missing[1] and table.concat(missing, " "))
	test("Roblox's own animations are off", p.char:FindFirstChild("Animate") == nil)
	local function hears(want, f) p.heard = {} f() p:go(1.5) test(want, #p.heard == 1 and p.heard[1] == want, table.concat(p.heard, " ")) end
	hears("equip", function() r:hold(true) end) test("   in the hand", r.held == true and r.G.h > 0.95) hears("raise", function() r:shelter(true) end) test("   open", r.shownOpen == true and p.open.Transparency == 0 and p.stick.Transparency == 1)
	hears("lower", function() r:shelter(false) end) hears("stow", function() r:hold(false) end) test("   on the back", r.held == false and r.G.h < 0.05 and p.stick.Transparency == 0) r:shelter(true) hears("equipOpen", function() r:hold(true) end) hears("stow", function() r:hold(false) end)
	p:sea(true) p:go(0.5) test("held in the water", r.held and r.inWater) p:sea(false) p:go(1) test("and on the back again after it", not r.held)
	r:cut(true) p:go(0.1) test("a jump cut: at once in the water", r.wet.x > 0.95 and r.held) r:cut(false) p:go(1.5)
	local odd = {} for _, n in ipairs({"HumanoidRootPart", "Torso", "RootJoint", "Neck", "Left Hip"}) do local ok, got = pcall(p.Rig.new, body(n)) if not ok or got then table.insert(odd, n) end end test("a body that didn't load right gets no rig, and no error", #odd == 0, odd[1] and table.concat(odd, " "))
	local q = p.Rig.new(body()) local still = {mode = "land", vel = V(), speed = 0, grounded = true} test("before it has an umbrella", pcall(q.update, q, 1 / 60, still)) p.open:Destroy() p.stick:Destroy() test("after the umbrella is gone", pcall(r.update, r, 1 / 60, still))
end
-- a bit of everything, to compare
local function story(step, two)
	local p = new(nil, step) local q = two and new(p.Rig, step) if q then q:sea(true) q.wish = S * 21 end
	local seen = {}
	local function go(s) for _ = 1, s * 6 do p:go(1 / 6) if q then q:go(1 / 6) end local o = {} for _, e in ipairs(R6) do o[e[3]] = p.char[e[2]]._p.CFrame:Inverse() * p.char[e[3]]._p.CFrame end o.umbrella = p.char.Torso._p.CFrame:Inverse() * (p.open.Transparency < 0.5 and p.open or p.stick)._p.CFrame table.insert(seen, o) end end
	go(1) p.wish = F * 16 go(1.5) p.jump = true go(1) p.wish = S * 16 go(1) p.rig:hold(true) go(0.5) p.wish = V() p.rig:shelter(true) go(1.5) p:sea(true) go(1) p.wish = F * 21 go(1.5) p:hook() p.pulling = true go(1) p.pulling = false go(1) p:sea(false) go(1) p.kind, p.fly, p.ground, p.on = "fly", "glide", nil, false p.rig:shelter(true) p.rig:cut(false) p.wish = F * 36 go(1.5) p.wish = V() go(1.5) p:ashore() go(1) p:sail() p.gas, p.wheel = 1, 1 go(1.5)
	return seen
end
local function apart(a, b) local most, who = 0, "" for i, o in ipairs(a) do for n, x in pairs(o) do local _, w = between(x, b[i][n]) if w / D > most then most, who = w / D, n end end end return most, ("%.1f degrees %s"):format(most, who) end
function RATES()
	print("other frame rates")
	local base = story(1 / 60)
	for fps, most in pairs({[30] = 7, [144] = 5}) do local d, more = apart(base, story(1 / fps)) test(("%d frames a second look like 60"):format(fps), d < most, more) end
	local d, more = apart(base, story(1 / 60, true)) test("two players don't disturb each other", d < 0.01, more)
	for _, dt in ipairs({0, 1e-5, 0.1, 0.25, 2}) do
		local p, ok = new(), true
		for _, f in ipairs({function() p.wish = F * 16 end, function() p.jump = true end, function() p.wish = V() p.rig:hold(true) end, function() p:sea(true) p.wish = F * 21 end, function() p:hook() p.pulling = true end, function() p:sea(false) p.pulling = nil p:sail() p.gas = 1 end, function() p:ashore() end}) do
			f() p:go(0.2) p:start() p:frame(dt) p:frame(dt) p:go(0.3) ok = ok and not p.m.bad
		end
		p.wish, p.m = V(), nil p:go(2) local a, b = lowest(p.char["Right Leg"]) - p.ground, lowest(p.char["Left Leg"]) - p.ground
		test(("frames of %g s in between"):format(dt), ok and abs(a) < 0.12 and abs(b) < 0.12, ("feet %.2f, %.2f"):format(a, b))
	end
end
function CHANCE(seed) -- anything at any moment
	local p, rng = new(), Random.new(seed)
	local function pick(t) return t[rng:NextInteger(1, #t)] end
	local function some(k) return V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)).Unit * k end
	local function dry() if p.rig.inWater then p:sea(false) end p:ashore() p.fly, p.tow, p.mode = nil, nil, nil end
	local DO = {function() p.wish = p.kind == "swim" and some(21) or flat(some(16)) end, function() p.wish = V() end, function() p.jump = p.kind == "land" or nil end, function() if p.kind == "land" then p.vel, p.on = V(20, 110, -30), false end end, function() dry() p:sea(true) end,
		function() if p.kind == "swim" then p:hook() end end, function() p.pulling = not p.pulling end, function() if p.kind == "fish" then p.kind, p.tow = "swim", true end end, function() dry() p:sail() p.gas, p.wheel = 1, pick({-1, 0, 1}) end, dry,
		function() dry() p.kind, p.fly, p.ground, p.on = "fly", pick({"glide", "lift", "drop"}), nil, false p.rig:shelter(true) end, function() p.rig:hold(not p.rig.held) end, function() p.rig:shelter(not p.rig.open) end, function() p:gear() p.rig:redraw() end, function() p.rig:bump() end, function() p.rig:cut(pick({true, false})) end,
		function() p.rig:play(pick({"equip", "equipOpen", "raise", "lower", "stow", "release"})) end, function() dry() p.mode = pick({"sit", "swim", "drag", "tow", "picnic"}) end}
	p:start()
	local ok, e = xpcall(function() for _ = 1, 160 do pick(DO)() for _ = 1, rng:NextInteger(1, 24) do p:frame(rng:NextNumber() < 0.03 and pick({0, 0.1, 0.25}) or 1 / 60) end end end, debug.traceback)
	test("random things " .. seed, ok and not p.m.bad, not ok and e or p.m.bad)
	dry() p.wish, p.pulling, p.m = V(), nil, nil p.rig:hold(false) p:go(3)
	local a, b, left = lowest(p.char["Right Leg"]) - p.ground, lowest(p.char["Left Leg"]) - p.ground, p.rig.W.idle.x < 0.99 and "not quite standing" or nil
	for n, w in pairs(p.rig.W) do if n ~= "idle" and w.x > 0.01 then left = "still a bit of " .. n end end
	test("   and it stands there as if nothing had happened", not left and abs(a) < 0.12 and abs(b) < 0.12 and p.rig.G.h < 0.05, left or ("feet %.2f, %.2f"):format(a, b))
end
''')
for f in ('SCENES()','WAYS()','SHOWN()','ASKS()','RATES()','print("anything at any moment") for i = 1, 3 do CHANCE(i) end'): L.execute(f)
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
