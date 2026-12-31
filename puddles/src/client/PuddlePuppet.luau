-- Little low-poly characters (Plop and the townsfolk). Every body piece turns around its own joint, so no animation files are needed.
-- They hop or walk by themselves: set .goal and they go there. Set .gesture to idle, wave, cheer or point.
-- :act("tip") lifts the hat; also "shake", "look", "dance", "stretch". Left alone they blink and do one of those now and then.
local P = {}
P.__index = P
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, abs, min, max, PI = math.rad, math.sin, math.cos, math.abs, math.min, math.max, math.pi
local RS = game:GetService("ReplicatedStorage")
local kit, boats = RS:WaitForChild("LowPolyKit"), RS:WaitForChild("Boats")
local player = game:GetService("Players").LocalPlayer
local ray = RaycastParams.new()
ray.FilterType, ray.IgnoreWater, ray.RespectCanCollide = Enum.RaycastFilterType.Include, true, true
ray.FilterDescendantsInstances = {workspace:WaitForChild("PuddleTest"), workspace:WaitForChild("World")}

function P.ground(at, up)
	local hit = workspace:Raycast(at + V(0, up or 7, 0), V(0, -40, 0), ray)
	return hit and hit.Position.Y or at.Y
end
function P.facing(d) return math.atan2(-d.X, -d.Z) end

local EYES = {Plop = {0.74, 4.02, -0.76, 0.62}} -- where the eyelids go: x, y, z, size. The townspeople share one face.
local MOVES = {tip = 1.5, shake = 0.9, look = 2.4, dance = 1.8, stretch = 1.7} -- how long each little move takes
local BORED = {"tip", "look", "look", "shake", "stretch", "dance"}
-- stage: leave empty for the world, or give a ViewportFrame to have them act on your screen
function P.new(name, at, yaw, style, size, stage)
	local m = kit[name]:Clone()
	size = size or 1
	if size ~= 1 then m:ScaleTo(size) end
	local self = setmetatable({model = m, size = size, parts = {}, pos = at, yaw = yaw or 0, face = yaw or 0, t = math.random() * 9, style = style or "hop", gesture = "idle", vel = Vector3.zero, speed = 7, stride = 0, sq = 0, sv = 0, rest = 0, talk = 0, w = {wave = 0, cheer = 0, point = 0, swim = 0, walk = 0, hold = 0}}, P)
	for _, p in m:GetChildren() do
		local at0 = p:GetAttribute("Pivot")
		if at0 then at0 *= size self.parts[p.Name] = {p = p, piv = C(at0), back = C(-at0), rel = p.CFrame} end
	end
	self.root, self.rootRel = m.PrimaryPart, m.PrimaryPart.CFrame
	self.stage, self.home, self.lids = stage, stage or workspace, {}
	self.blink, self.fun = 2 + math.random() * 3, 3 + math.random() * 5
	local e = EYES[name] or {0.44, 3.62, -1.14, 0.32}
	for s = -1, 1, 2 do
		local l = Instance.new("Part")
		l.Name, l.Size, l.Color, l.Material, l.Transparency = "Lid", V(e[4], e[4] * 1.15, 0.1) * size, self.root.Color, Enum.Material.SmoothPlastic, 1
		l.Anchored, l.CanCollide, l.CanQuery, l.CanTouch, l.CastShadow = true, false, false, false, false
		l.Parent = m
		table.insert(self.lids, {p = l, rel = C(V(s * e[1], e[2], e[3]) * size)})
	end
	m.Parent = self.home
	return self
end
function P:show(on) self.model.Parent = on and self.home or nil end
function P:act(name) if MOVES[name] then self.move, self.moveT = name, 0 end end
function P:destroy() self.model:Destroy() end
function P:turn(to) -- look towards a point
	local d = (to - self.pos) * V(1, 0, 1)
	if d.Magnitude > 0.2 then self.face = P.facing(d) end
end
function P:jump(high) -- a hop on the spot
	if not self.hop and not self.swims then self.hop = {from = self.pos, to = self.pos, t = 0, dur = 0.42, high = high or 2.4} end
end

local lists, frames = {}, {}
function P:update(dt)
	self.t += dt
	local t, w = self.t, self.w
	local moving, rise = 0, 0
	if self.swims then
		local to = (self.goal or self.pos) - self.pos
		local want = to.Magnitude > 0.5 and to.Unit * min(to.Magnitude * 3, self.speed) or Vector3.zero
		self.vel = self.vel:Lerp(want, min(1, dt * 4))
		self.pos += self.vel * dt
		moving = min(self.vel.Magnitude / 12, 1)
		if moving > 0.25 and (self.vel * V(1, 0, 1)).Magnitude > 1 then self.face = P.facing(self.vel) end
		rise = moving > 0.2 and math.asin(math.clamp(self.vel.Unit.Y, -1, 1)) or 0
	elseif self.hop then
		local h = self.hop
		h.t += dt / h.dur
		local k = min(h.t, 1)
		self.pos = h.from:Lerp(h.to, k) + V(0, 4 * h.high * k * (1 - k), 0)
		if h.t >= 1 then
			self.pos, self.hop, self.rest = h.to, nil, 0.05
			self.sv -= 6
			if self.onLand then self.onLand(self.pos) end
		end
	elseif self.goal then
		self.rest -= dt
		local d = (self.goal - self.pos) * V(1, 0, 1)
		if self.style == "hop" then
			if d.Magnitude > 1.4 and self.rest <= 0 then
				local step = min(d.Magnitude, 6.5)
				local to = self.pos + d.Unit * step
				self.hop = {from = self.pos, to = V(to.X, P.ground(to), to.Z), t = 0, dur = 0.3 + step * 0.02, high = 1.3 + step * 0.17}
				self.face = P.facing(d)
			end
		elseif d.Magnitude > 0.6 then
			local go = min(self.speed * dt, d.Magnitude)
			self.pos += d.Unit * go
			self.stride += go * 1.5
			self.face, moving = P.facing(d), 1
			self.look0 = (self.look0 or 0) + 1
			if self.look0 % 4 == 0 then self.floorY = P.ground(self.pos, 4) end
			if self.floorY then self.pos = V(self.pos.X, self.pos.Y + (self.floorY - self.pos.Y) * min(1, dt * 14), self.pos.Z) end
		else
			self.arrived = true
		end
	end
	for _, g in {"wave", "cheer", "point"} do w[g] += ((self.gesture == g and 1 or 0) - w[g]) * min(1, dt * 10) end
	w.swim += ((self.swims and 1 or 0) - w.swim) * min(1, dt * 12)
	w.walk += ((self.style ~= "hop" and moving or 0) - w.walk) * min(1, dt * 9)
	w.hold += ((self.holding and 1 or 0) - w.hold) * min(1, dt * 7)
	self.yaw += ((self.face - self.yaw + PI) % (2 * PI) - PI) * min(1, dt * 9)
	self.sv += (-190 * self.sq - 15 * self.sv) * dt
	self.sq = math.clamp(self.sq + self.sv * dt, -0.5, 0.3)
	self.talk = max(0, self.talk - dt)

	local hop = self.hop and sin(min(self.hop.t, 1) * PI) or 0
	local falling = self.hop and self.hop.t > 0.5
	local s, kick = sin(self.stride), t * (3 + 5 * moving)
	local chat = self.talk > 0 and sin(t * 17) * 5 or 0

	-- angles, in degrees: arm x = forward/up, arm out = away from the body
	local rx, rout = -14 * hop - 26 * s * w.walk, 7 + 2 * sin(t * 2.1) + 62 * hop
	local lx, lout = -14 * hop + 26 * s * w.walk, 7 + 2 * sin(t * 2.1) + 62 * hop
	local legR, legL = (falling and 24 or -38) * hop + 32 * s * w.walk, (falling and 24 or -38) * hop - 32 * s * w.walk
	local pitch, roll, up = (falling and -8 or 7) * hop, 0, 0.05 * sin(t * 2.2) + self.sq + abs(cos(self.stride)) * 0.16 * w.walk
	local headX, headY = 2.5 * sin(t * 1.1) + chat, 5 * sin(t * 0.5)
	rout += (146 + 22 * sin(t * 11) - rout) * w.wave
	roll -= 4 * w.wave
	local c = w.cheer
	rout += (152 + 13 * sin(t * 13) - rout) * c
	lout += (152 + 13 * sin(t * 13 + 1) - lout) * c
	up += abs(sin(t * 7.5)) * 0.55 * c * (1 - w.swim)
	headX += 9 * c
	rx += (94 + 5 * sin(t * 6) - rx) * w.point
	rout += (3 - rout) * w.point
	pitch -= 5 * w.point
	rx += (72 + 2 * sin(t * 2) - rx) * w.hold
	rout += (8 - rout) * w.hold
	local sw = w.swim
	if sw > 0.01 then
		local k = 0.5 + 0.5 * sin(kick)
		local legs = moving > 0.15 and 12 + 58 * k or 14 * sin(t * 2.4)
		legR += (legs - legR) * sw
		legL += ((moving > 0.15 and legs or -legs) - legL) * sw
		local free = (1 - w.wave) * (1 - c)
		rout += (28 + 52 * (1 - k) * moving + 8 * sin(t * 2) - rout) * sw * free * (1 - w.point)
		lout += (28 + 52 * (1 - k) * moving + 8 * sin(t * 2) - lout) * sw * (1 - c)
		up += 0.25 * sin(t * 1.6) * sw
	end
	-- little moves of their own
	local busy = self.goal or self.hop or self.swims or self.gesture ~= "idle" or self.holding or self.talk > 0
	self.fun = busy and max(self.fun, 1.5) or self.fun - dt
	if self.fun <= 0 then
		self.fun = 4 + math.random() * 7
		if not self.move then self:act(BORED[math.random(#BORED)]) end
	end
	local lift, tip = 0, 0
	if self.move then
		self.moveT += dt
		local k = self.moveT / MOVES[self.move]
		local bump, beat = sin(min(k, 1) * PI), sin(k * PI * 4)
		if k >= 1 or self.goal or self.swims then self.move = nil
		elseif self.move == "tip" then
			rx += (152 - rx) * min(bump * 1.5, 1)
			rout += (12 - rout) * bump
			lift = 0.62 * max(0, sin(math.clamp((k - 0.22) / 0.56, 0, 1) * PI))
			tip = lift * 24
			headX += 8 * bump
		elseif self.move == "shake" then
			local q = sin(t * 44) * bump
			roll += 8 * q
			headY += 24 * q
			rout += 30 * bump
			lout += 30 * bump
		elseif self.move == "look" then
			headY += 44 * sin(k * 2 * PI)
			headX -= 6 * bump
		elseif self.move == "dance" then
			up += abs(beat) * 0.4
			roll += 9 * beat
			rout += (78 + 46 * beat - rout) * bump
			lout += (78 - 46 * beat - lout) * bump
		elseif self.move == "stretch" then
			rout += (164 - rout) * bump
			lout += (164 - lout) * bump
			headX += 16 * bump
			up += 0.18 * bump
		end
	end
	if self.watch then -- eyes on someone
		local d = self.watch - (self.pos + V(0, 3 * self.size, 0))
		local y = (P.facing(d) - self.yaw + PI) % (2 * PI) - PI
		headY += (math.clamp(math.deg(y), -55, 55) - headY) * 0.85
		headX += math.clamp(math.deg(math.atan2(d.Y, (d * V(1, 0, 1)).Magnitude)), -25, 25) * 0.6
	end

	local flat = -rad(66) * sw * moving + rise * sw * moving
	local mid = 2.2 * self.size
	local R = C(self.pos) * A(0, self.yaw, 0) * C(0, mid, 0) * A(flat, 0, 0) * C(0, -mid, 0)
	local parts = self.parts
	local body = parts.Body
	local B = R * C(0, up * self.size, 0) * body.piv * A(rad(pitch), 0, rad(roll)) * body.back
	local head = parts.Head
	local H = B * head.piv * A(rad(headX), rad(headY), 0) * head.back
	local stage = self.stage
	local function put(e, cf)
		if stage then e.p.CFrame = cf * e.rel return end
		table.insert(lists, e.p)
		table.insert(frames, cf * e.rel)
	end
	put(body, B)
	put(head, H)
	if parts.Hat then put(parts.Hat, H * C(0, (max(0, hop * 0.35) + lift) * self.size, 0) * A(0, 0, -rad(tip))) end
	self.blink -= dt
	local shut = self.blink < 0.13 or w.cheer > 0.6 and self.blink % 1.4 < 0.5 -- happy eyes while cheering
	if self.blink <= 0 then self.blink = math.random() < 0.2 and 0.34 or 1.8 + math.random() * 3.4 end
	for _, l in self.lids do
		if shut then put(l, H) end
		if shut ~= self.shut then l.p.Transparency = shut and 0 or 1 end
	end
	self.shut = shut
	if parts.Tail then put(parts.Tail, B * parts.Tail.piv * A(0, rad(14 * sin(t * 3.1)), 0) * parts.Tail.back) end
	local ar, al = parts.ArmR, parts.ArmL
	local AR = B * ar.piv * A(rad(rx), 0, 0) * A(0, 0, rad(rout)) * ar.back
	put(ar, AR)
	put(al, B * al.piv * A(rad(lx), 0, 0) * A(0, 0, -rad(lout)) * al.back)
	put(parts.LegR, R * parts.LegR.piv * A(rad(legR), 0, 0) * parts.LegR.back)
	put(parts.LegL, R * parts.LegL.piv * A(rad(legL), 0, 0) * parts.LegL.back)
	if self.extra then table.insert(lists, self.extra) table.insert(frames, AR * self.extraAt) end
	if not stage then
		table.insert(lists, self.root)
		table.insert(frames, R * self.rootRel)
	end
end
function P.flush()
	if #lists > 0 then workspace:BulkMoveTo(lists, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	table.clear(lists)
	table.clear(frames)
end

---------------------------------------------------------------- pictures: tiny 3D scenes
local rgb = Color3.fromRGB
local function bit(m, shape, size, cf, color)
	local p = Instance.new("Part")
	p.Shape, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = shape, size, cf, color, Enum.Material.SmoothPlastic, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = m
	return p
end
local Block, Ball, Cyl = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local function pool(m)
	for k, e in {{5, rgb(236, 214, 160)}, {4.2, rgb(56, 150, 210)}, {2.6, rgb(120, 206, 240)}, {2, rgb(56, 150, 210)}} do bit(m, Cyl, V(0.3 + k * 0.06, e[1], e[1]), A(0, 0, PI / 2), e[2]) end
end
local function arrow(m, dir, color)
	local turn = dir > 0 and C() or A(0, 0, PI)
	bit(m, Block, V(1.3, 2.4, 1), turn * C(0, -1.2, 0), color)
	for s = -1, 1, 2 do -- two wedges make the point
		local w = Instance.new("WedgePart")
		w.Size, w.CFrame, w.Color, w.Material, w.Anchored = V(1, 2.1, 1.9), turn * C(s * 0.95, 1.05, 0) * A(0, -s * PI / 2, 0), color, Enum.Material.SmoothPlastic, true
		w.Parent = m
	end
end
local DRAW = {
	umbrella = {kit = "Open1", turn = A(rad(-8), 0, rad(-22))}, fish = {kit = "Puddle Perch", turn = A(0, rad(-62), 0)}, chest = {kit = "Chest", turn = A(0, rad(24), 0)},
	frog = {kit = "Plop", turn = A(0, rad(18), 0)}, pull = {kit = "Closed1", turn = A(0, 0, rad(-130))}, boat = {boat = "Driftwood", turn = A(0, rad(64), 0)},
	puddle = {make = pool, from = V(0, 0.75, 1)},
	splash = {make = function(m) pool(m) for k = 1, 6 do local a = k * 1.05 bit(m, Ball, V(0.8, 0.8, 0.8), C(cos(a) * 1.6, 1.5 + (k % 2) * 0.9, sin(a) * 1.6), rgb(150, 220, 246)) end end, from = V(0, 0.5, 1)},
	up = {make = function(m) arrow(m, 1, rgb(255, 232, 130)) end}, down = {make = function(m) arrow(m, -1, rgb(140, 220, 250)) end},
	air = {make = function(m) for _, e in {{0, 0, 2.4}, {1.5, 1.5, 1.4}, {-1.2, 1.9, 1}} do bit(m, Ball, V(e[3], e[3], e[3]), C(e[1], e[2], 0), rgb(176, 230, 250)) end end},
	reef = {kit = "Open2", turn = A(rad(-8), 0, rad(-22))},
	coin = {make = function(m) for _, e in {{0, 0, 0}, {1.3, 1.5, 0.5}} do bit(m, Cyl, V(0.5, 2.6, 2.6), C(e[1], e[2], e[3]) * A(0, PI / 2, 0), rgb(250, 202, 84)) bit(m, Cyl, V(0.6, 1.7, 1.7), C(e[1], e[2], e[3]) * A(0, PI / 2, 0), rgb(226, 166, 58)) end end},
	fins = {make = function(m) for s = -1, 1, 2 do
		bit(m, Block, V(1.1, 2.4, 0.4), C(s * 1, -0.6, 0) * A(0, 0, s * -0.14), rgb(66, 176, 170))
		bit(m, Block, V(0.9, 1.2, 1.3), C(s * 0.84, 1, -0.3) * A(0, 0, s * -0.14), rgb(40, 116, 128))
		for k = -1, 1 do bit(m, Block, V(0.36, 1.1, 0.34), C(s * 1.16 + k * 0.42, -2, 0) * A(0, 0, s * -0.14 + k * 0.16), rgb(110, 214, 200)) end
	end end},
	bag = {make = function(m)
		bit(m, Block, V(2.8, 2.6, 1.6), C(0, 0, 0), rgb(196, 132, 80))
		bit(m, Block, V(3, 1.2, 1.8), C(0, 0.9, 0), rgb(150, 92, 58))
		bit(m, Block, V(0.6, 0.7, 0.3), C(0, 0.4, 1), rgb(250, 202, 84)) bit(m, Block, V(0.6, 0.7, 0.3), C(0, 0.4, -1), rgb(250, 202, 84))
		for s = -1, 1, 2 do bit(m, Block, V(0.3, 1.5, 0.4), C(s * 0.8, 2.1, 0) * A(0, 0, s * 0.3), rgb(150, 92, 58)) end
		bit(m, Block, V(1.4, 0.3, 0.4), C(0, 2.8, 0), rgb(150, 92, 58))
	end},
	boots = {make = function(m) for s = -1, 1, 2 do
		bit(m, Block, V(1, 2.4, 1.1), C(s * 0.8, 0.5, 0.4), rgb(250, 202, 84))
		bit(m, Block, V(1, 1, 2.1), C(s * 0.8, -0.8, -0.1), rgb(250, 202, 84))
		bit(m, Block, V(1.1, 0.3, 2.3), C(s * 0.8, -1.4, -0.1), rgb(90, 74, 66)) bit(m, Block, V(1.1, 0.4, 1.2), C(s * 0.8, 1.6, 0.4), rgb(232, 166, 60))
	end end, from = V(0.8, 0.4, 1)},
	bait = {make = function(m)
		bit(m, Cyl, V(1.8, 2.2, 2.2), A(0, 0, PI / 2), rgb(150, 176, 190)) bit(m, Cyl, V(0.3, 2.4, 2.4), C(0, 0.9, 0) * A(0, 0, PI / 2), rgb(108, 134, 150))
		for k = -1, 1 do bit(m, Ball, V(0.7, 0.7, 0.7), C(k * 0.6, 1.2 + (k == 0 and 0.4 or 0), 0), rgb(240, 130, 140)) bit(m, Ball, V(0.6, 0.6, 0.6), C(k * 0.6 + 0.2, 1.7 + (k == 0 and 0.4 or 0), 0), rgb(250, 160, 160)) end
	end},
	town = {make = function(m)
		for _, e in {{-1.7, 2.6, rgb(240, 150, 120)}, {0.3, 3.6, rgb(250, 224, 170)}, {2.2, 2.3, rgb(130, 190, 200)}} do
			bit(m, Block, V(1.8, e[2], 1.8), C(e[1], e[2] / 2, 0), e[3])
			bit(m, Block, V(1.5, 1.5, 1.95), C(e[1], e[2], 0) * A(0, 0, PI / 4), rgb(150, 72, 70))
		end
	end},
}
function P.picture(parent, kind, size, at)
	local d = DRAW[kind]
	local v = Instance.new("ViewportFrame")
	v.Name, v.BackgroundTransparency, v.Size, v.Position = "Pic", 1, size, at or UDim2.new()
	v.Ambient, v.LightColor, v.LightDirection = rgb(170, 176, 190), rgb(255, 255, 255), V(-1, -2, -1.4)
	local m
	if d.make then
		m = Instance.new("Model")
		d.make(m)
	else
		m = (d.boat and boats[d.boat] or kit[d.kit]):Clone()
		for _, p in m:GetDescendants() do if p:IsA("BasePart") then if p.Transparency == 1 then p:Destroy() else p.Anchored = true end end end
	end
	m.Parent = v
	if d.turn then m:PivotTo(d.turn * m:GetPivot().Rotation) end
	local cf, box = m:GetBoundingBox()
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local from = (d.from or V(0, 0.28, 1)).Unit * V(1, 1, -1)
	cam.CFrame = CFrame.lookAt(cf.Position + from * max(box.X, box.Y, box.Z) * 2.15, cf.Position)
	cam.Parent, v.CurrentCamera, v.Parent = v, cam, parent
	return v
end

---------------------------------------------------------------- speech bubbles: a few words with a picture next to them
function P.bubbleFrame(parent, UI, width)
	local tail = UI.box(parent, {Name = "Tail", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -15), Size = UDim2.fromOffset(22, 22), Rotation = 45, BackgroundColor3 = UI.INK, ZIndex = 1})
	local f = UI.box(parent, {Name = "Bubble", AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16), Size = UDim2.fromOffset(width, 62), ZIndex = 2})
	UI.round(f, 22)
	UI.edge(f, UI.INK, 3)
	local inner = UI.box(f, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 1, -3), Size = UDim2.fromOffset(16, 16), Rotation = 45, ZIndex = 2})
	local grow = UI.make("UIScale", {}, f)
	local words = UI.ink(f, {FontFace = UI.SIGN, TextSize = 26, TextWrapped = true, ZIndex = 3})
	local pic, typing
	local b = {frame = f, tail = tail}
	function b.left(x) -- grow to the right, with the little tail x from the left
		f.AnchorPoint, f.Position = Vector2.new(0, 1), UDim2.new(0, 0, 1, -16)
		tail.Position, inner.Position = UDim2.new(0, x, 1, -15), UDim2.new(0, x, 1, -3)
	end
	local Tween = game:GetService("TweenService")
	function b.set(text, kind)
		if pic then pic:Destroy() pic = nil end
		local left = kind and 62 or 12
		if kind then
			pic = P.picture(f, kind, UDim2.fromOffset(54, 54), UDim2.fromOffset(8, 4))
			pic.ZIndex, pic.Rotation = 3, -14
			Tween:Create(pic, TweenInfo.new(0.5, Enum.EasingStyle.Elastic, Enum.EasingDirection.Out), {Rotation = 0}):Play()
		end
		words.Text, words.Position, words.Size = text, UDim2.fromOffset(left, 0), UDim2.new(1, -left - 14, 1, 0)
		f.Size = UDim2.fromOffset(math.clamp(#text * 13 + left + 34, 120, width + 60), 62)
		if typing then typing:Cancel() end
		words.MaxVisibleGraphemes = 1 -- the words pop up as they're said
		typing = Tween:Create(words, TweenInfo.new(#text / 34, Enum.EasingStyle.Linear), {MaxVisibleGraphemes = #text})
		typing:Play()
		grow.Scale = 0.5
		Tween:Create(grow, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
	end
	return b
end
function P.bubble(who, UI, height)
	local g = Instance.new("BillboardGui")
	g.Name, g.Adornee, g.Size, g.AlwaysOnTop, g.LightInfluence, g.ResetOnSpawn = "Says", who.root, UDim2.fromOffset(380, 100), true, 0, false
	g.StudsOffsetWorldSpace, g.SizeOffset, g.MaxDistance, g.ZIndexBehavior = V(0, height or 3.5, 0), Vector2.new(0, 0.5), 260, Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	local b = P.bubbleFrame(g, UI, 280)
	b.gui = g
	return b
end
return P
