-- Weather you can see in the light: the grey of a storm, lightning, a rainbow when it clears, glitter on the sea, rings where you step, motes under water.
-- It only touches what it made itself: PuddleTone, PuddleBloom and PuddleRays in Lighting, the folder PuddleLooks in the world. The mood of air and water belongs to PuddleCore.
-- PuddleWind calls update every frame, PuddleSound tells it about every sound.
local Looks = {flash = 0} -- flash: how bright the lightning is right now, 0 to 1
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, exp, abs, max, min, clamp, round, rad, PI = math.sin, math.cos, math.exp, math.abs, math.max, math.min, math.clamp, math.round, math.rad, math.pi
local Lighting, Players = game:GetService("Lighting"), game:GetService("Players")
local AWAY, WHITE = C(0, 5000, 0), Color3.new(1, 1, 1)
local rng = Random.new()

-- Every number worth turning. on = false: that effect is never made and costs nothing. Pairs in tone are {in the dry break, in the downpour}
Looks.CFG = {
	sky = 1200, -- eyes higher than this are in another world, and nothing here belongs there
	tone = {on = true, bright = {0, -0.035}, contrast = {0.03, 0.08}, color = {0.06, -0.14}, tint = {rgb(255, 247, 236), rgb(214, 226, 242)},
		ease = 1.5, dive = 0.3, -- seconds until a storm has settled in / until it's neutral under water
		shimmer = 0.007, sway = 0.016}, -- light wobbling through the water: brightness, tint
	bloom = {on = true, intensity = 0.25, size = 28, threshold = 1.6},
	rays = {on = true, intensity = 0.06, spread = 0.6},
	lightning = {on = true, glare = 0.22, under = 1 / 3, -- brightness at full volume, and the share of it that reaches you under water
		rise = 0.03, fall = 0.05, second = 0.12, echo = 0.65, -- the two pulses: seconds up, how fast they die, when the second one comes and how strong it is
		near = 450, far = 800, wide = 70, top = 230, pace = 700, -- studs away, degrees left and right of where you look, cloud height, studs per second the thunder travels
		thick = {5, 3}, color = rgb(235, 245, 255)},
	rainbow = {on = true, radius = 300, dist = 620, sink = 0.18, width = 0.2, clear = 0.3, segments = 30, -- sink, width = share of the radius, clear = how much sky you see through the top of it
		lines = 24, deep = 6, -- thin lines, so many on top of each other everywhere: the colours melt into each other and both edges are soft
		wet = 0.45, ease = 2, -- it starts to show when the rain gets weaker than this / seconds
		colors = {rgb(255, 78, 44), rgb(255, 158, 54), rgb(255, 228, 84), rgb(142, 210, 104), rgb(98, 179, 226), rgb(106, 126, 222), rgb(196, 84, 196)}}, -- stronger than you see them: the blue sky behind softens them
	glitter = {on = true, count = 26, tries = 40, near = 40, far = 300, wide = 35, height = 120, size = 0.006, clear = 0.1, color = rgb(255, 250, 232)}, -- tries = looks for water per second, size = studs per stud of distance
	rings = {on = true, count = 8, from = 0.5, to = 2.2, life = 0.5, clear = 0.45},
	motes = {on = true, count = 28, box = 16, ahead = 15, size = {0.1, 0.22}, colors = {rgb(190, 238, 246), rgb(250, 242, 200)}}, -- they fill a box: half its width / how far in front of your eyes its middle is
}

local function mix(a, b, t) return a + (b - a) * t end
local function smooth(x) x = clamp(x, 0, 1) return x * x * (3 - 2 * x) end
-- critically damped follow: there after about `s` seconds, no jerk, the same at any frame rate
local function chase(e, goal, s, dt)
	local w = 4.7 / max(s, 0.05)
	local d, f = e.x - goal, exp(-w * dt)
	local k = (e.v + w * d) * dt
	e.x, e.v = goal + (d + k) * f, (e.v - w * k) * f
	if abs(e.x - goal) < 1e-4 and abs(e.v) < 1e-4 then e.x, e.v = goal, 0 end
	return e.x
end
-- writes a property only when it moved a step you could see
local function tell(i, was, key, v, step)
	v = round(v / step) * step
	if was[key] ~= v then
		was[key] = v
		i[key] = v
	end
end

-- what PuddleWind said last, and the same eased: how stormy it looks, how far you are out of the water
local wet, sunk, away, pocket, dry, eye = 0, false, false, false, false, Vector3.zero
local damp, air = {x = 0, v = 0}, {x = 1, v = 0}

---------------------------------------------------------------- making things
local made, folder = {}, nil
local function effect(class, name)
	local e = Lighting:FindFirstChild(name) or Instance.new(class)
	e.Name, e.Enabled = name, true
	table.insert(made, e)
	return e
end
local function put(i) -- into our own folder, which comes with the first thing that goes in
	if not folder then
		local old = workspace:FindFirstChild("PuddleLooks")
		if old then old:Destroy() end
		folder = Instance.new("Folder")
		folder.Name, folder.Parent = "PuddleLooks", workspace
		table.insert(made, folder)
	end
	i.Parent = folder
	return i
end
local function piece(name, size, color, clear)
	local p = Instance.new("Part")
	p.Name, p.Size, p.Color, p.Transparency, p.Material = name, size, color, clear, Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = true, false, false, false, false, AWAY
	return put(p)
end
local parts, frames = {}, {} -- everything that moves this frame
local function move(p, cf)
	table.insert(parts, p)
	table.insert(frames, cf)
end
local sunAt, sunward = 0, V(0, 0, 1)
local function sun(now) -- the flat way to the sun. Straight above you it has none, so south it is
	if now >= sunAt then
		sunAt = now + 1
		local ok, d = pcall(Lighting.GetSunDirection, Lighting)
		d = ok and V(d.X, 0, d.Z) or Vector3.zero
		sunward = d.Magnitude > 0.2 and d.Unit or V(0, 0, 1)
	end
	return sunward
end

local MAKE, acts, heard = {}, {}, {} -- how to make each effect, what it does every frame, which sound it listens for

---------------------------------------------------------------- lightning, just before the thunder
function MAKE.lightning(L)
	local links, spots, n, showing = {}, {}, 0, 0
	local struck, power = -9, 0
	for i = 1, 9 do links[i] = piece("Bolt" .. i, V(4, 4, 4), L.color, 0) end
	local function link(a, b, thick)
		n += 1
		links[n].Size = V(thick, thick, (b - a).Magnitude + thick * 0.7)
		spots[n] = CFrame.lookAlong((a + b) / 2, b - a, Vector3.xAxis)
	end
	local function throw() -- a new one, somewhere you're looking. Says how far away
		local look = workspace.CurrentCamera.CFrame.LookVector
		local a, d = math.atan2(look.X, look.Z) + rad(rng:NextNumber(-L.wide, L.wide)), rng:NextNumber(L.near, L.far)
		local out, side = V(sin(a), 0, cos(a)), V(cos(a), 0, -sin(a))
		local foot, lean = V(eye.X, 0, eye.Z) + out * d, rng:NextNumber(-70, 70)
		local count, turn = rng:NextNumber() < 0.6 and 7 or rng:NextInteger(8, 9), rng:NextNumber() < 0.5 and 1 or -1
		local from, fork, arm = foot + side * lean + V(0, L.top, 0), nil, 1
		for i = 1, count do
			local k, bend = i / count, i < count and 1 or 0 -- the last one ends exactly at the foot
			local to = foot + side * (lean * (1 - k) + bend * turn * rng:NextNumber(6, 24)) + out * bend * rng:NextNumber(-8, 8) + V(0, L.top * (1 - k) + bend * rng:NextNumber(-7, 7), 0)
			link(from, to, mix(L.thick[1], L.thick[2], k))
			if i == 3 then fork, arm = to, turn end
			from = to
			if rng:NextNumber() < 0.8 then turn = -turn end
		end
		if count == 7 then -- two pieces left over: a short arm
			local elbow = fork + side * arm * 26 - V(0, 24, 0)
			link(fork, elbow, L.thick[2] * 0.75)
			link(elbow, elbow + side * arm * 12 - V(0, 30, 0), L.thick[2] * 0.5)
		end
		return d
	end
	function heard.thunder(how)
		local now = os.clock()
		if how and how.pitch or now - struck < 1 then return end -- with a pitch it's no thunder but the whale's splash. And calm: never more than two blinks in a second
		struck, power, n, showing = now, clamp(how and how.volume or 1, 0, 1) * (sunk and L.under or 1), 0, nil
		return sunk and 0 or throw() / L.pace
	end
	local function pulse(t) return t <= 0 and 0 or t < L.rise and t / L.rise or exp((L.rise - t) / L.fall) end
	return function(_, now)
		local t = now - struck
		Looks.flash = t < 1 and not away and power * min(1, pulse(t) + L.echo * pulse(t - L.second)) or 0
		local show = (sunk or away) and 0 or t < 0.12 and 1 or t >= 0.18 and t < 0.26 and 2 or 0 -- there, gone, there again but fainter
		if show == showing then return end
		showing = show
		for i, p in links do
			local on = show > 0 and i <= n
			p.Transparency = 1 - (on and (i == 1 and 0.4 or i == 2 and 0.75 or 1) * (show == 1 and 1 or 0.5) or 0) -- it comes out of the clouds, so the top is faint
			move(p, on and spots[i] or AWAY)
		end
	end
end

---------------------------------------------------------------- the colour over everything, and the glow around bright things
function MAKE.tone(T)
	local e, was, dryTint, wetTint, glare = effect("ColorCorrectionEffect", "PuddleTone"), {}, T.tint[1], T.tint[2], Looks.CFG.lightning.glare
	local r, g, b
	e.Parent = Lighting
	return function(_, now)
		local k, m = smooth(damp.x), air.x
		local soak = sunk and not dry and not away and (1 - m) * (pocket and 1 or clamp(1 + eye.Y / 70, 0, 1)) or 0 -- in the deep the light stops wobbling
		local wave = soak * (0.6 * sin(now * 2.7) + 0.4 * sin(now * 4.3 + 1))
		tell(e, was, "Brightness", m * mix(T.bright[1], T.bright[2], k) + T.shimmer * wave + glare * Looks.flash, 0.001)
		tell(e, was, "Contrast", m * mix(T.contrast[1], T.contrast[2], k), 0.002)
		tell(e, was, "Saturation", m * mix(T.color[1], T.color[2], k), 0.004)
		local red = round(255 * (mix(1, mix(dryTint.R, wetTint.R, k), m) + T.sway / 2 * (wave - soak)))
		local green = round(255 * mix(1, mix(dryTint.G, wetTint.G, k), m))
		local blue = round(255 * (mix(1, mix(dryTint.B, wetTint.B, k), m) - T.sway / 3 * (wave + soak)))
		if red ~= r or green ~= g or blue ~= b then
			r, g, b = red, green, blue
			e.TintColor = rgb(r, g, b)
		end
	end
end
function MAKE.bloom(B) -- only if the place has none of its own
	local other = Lighting:FindFirstChildOfClass("BloomEffect")
	if other and other.Name ~= "PuddleBloom" then return end
	local e = effect("BloomEffect", "PuddleBloom")
	e.Intensity, e.Size, e.Threshold = B.intensity, B.size, B.threshold
	e.Parent = Lighting
end
function MAKE.rays(R) -- same here
	local other = Lighting:FindFirstChildOfClass("SunRaysEffect")
	if other and other.Name ~= "PuddleRays" then return end
	local e, was = effect("SunRaysEffect", "PuddleRays"), {}
	e.Intensity, e.Spread = 0, R.spread
	e.Parent = Lighting
	return function() tell(e, was, "Intensity", (sunk or away) and 0 or R.intensity * (1 - clamp(damp.x, 0, 1)), 0.002) end
end

---------------------------------------------------------------- the rainbow: thin curved beams on one invisible part, always opposite the sun
-- They cover the sky, they don't add light to it (LightEmission 0). Light on top of a blue sky gets blue itself: red turns lilac, and white where two lines meet
local ARCH = {{0, 0}, {0.06, 0}, {0.17, 0.42}, {0.32, 0.85}, {0.5, 1}, {0.68, 0.85}, {0.83, 0.42}, {0.94, 0}, {1, 0}} -- how much of it you see from foot to foot
function MAKE.rainbow(B)
	local hub, beams, veils = piece("Bow", V(1, 1, 1), WHITE, 1), {}, {}
	local glow, out, level, was, way = {x = 0, v = 0}, {x = 1, v = 0}, 0, AWAY.Position, nil
	local step, half = B.radius * B.width / (B.lines + B.deep - 1), (B.deep - 1) / 2
	for i = 1, B.lines do
		local r = B.radius - step * (i - 1 + B.deep / 2)
		local t = clamp((i - 1 - half) / (B.lines - B.deep), 0, 1) * (#B.colors - 1) -- the lines at both edges, where fewer lie on top of each other, keep the first and the last colour
		local k = min(math.floor(t), #B.colors - 2)
		local a, b, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.CFrame, b.CFrame = C(-r, 0, 0) * A(0, 0, PI / 2), C(r, 0, 0) * A(0, 0, -PI / 2) -- both handles pull straight up
		a.Parent, b.Parent = hub, hub
		beam.Name, beam.Attachment0, beam.Attachment1 = "Line" .. i, a, b
		beam.CurveSize0, beam.CurveSize1, beam.Segments = r * 4 / 3, r * 4 / 3, B.segments -- 4 / 3: as close to a half circle as one curve gets
		beam.Width0, beam.Width1, beam.FaceCamera, beam.ZOffset = step * B.deep, step * B.deep, true, (B.lines / 2 - i) * 0.25
		beam.Color = ColorSequence.new(B.colors[k + 1]:Lerp(B.colors[k + 2], t - k))
		beam.LightEmission, beam.LightInfluence, beam.Enabled = 0, 0, false
		beam.Parent = hub
		beams[i] = beam
	end
	local function veil(k) -- 0 to 50
		if not veils[k] then
			local keys = {}
			for i, s in ARCH do keys[i] = NumberSequenceKeypoint.new(s[1], (1 - s[2] * (1 - B.clear) * k / 50) ^ (1 / B.deep)) end -- the root: only all lines together are this strong
			veils[k] = NumberSequence.new(keys)
		end
		return veils[k]
	end
	return function(dt, now)
		chase(glow, clamp(1 - wet / B.wet, 0, 1), B.ease, dt)
		chase(out, sunk and 0 or 1, dry and B.ease or Looks.CFG.tone.dive, dt) -- gone at once when you dive, slowly on the jungle
		local k = (pocket or away) and 0 or round(clamp(glow.x * out.x, 0, 1) * 50)
		if k ~= level then
			local look = k > 0 and veil(k)
			for _, beam in beams do
				if look then beam.Transparency = look end
				if (k > 0) ~= (level > 0) then beam.Enabled = k > 0 end
			end
			if level == 0 then way = nil end
			level = k
		end
		if k == 0 then return end
		local goal = -sun(now)
		way = way and way:Lerp(goal, 1 - exp(-dt * 1.5)) or goal -- on the way to the jungle the sun moves
		local dir = way.Magnitude > 0.1 and way.Unit or goal
		local at = V(eye.X, -B.sink * B.radius, eye.Z) + dir * B.dist
		if (at - was).Magnitude > 0.05 then
			was = at
			hub.CFrame = CFrame.lookAlong(at, dir)
		end
	end
end

---------------------------------------------------------------- the sun on the sea: little flakes that turn over and catch the light
function MAKE.glitter(G)
	local list, last, purse = {}, 0, 0
	for i = 1, G.count do -- each keeps to its own distance, so its size never has to change
		local d = G.near * (G.far / G.near) ^ rng:NextNumber()
		local z = d * G.size * rng:NextNumber(0.7, 1.3)
		list[i] = {p = piece("Glint" .. i, V(z, z * 0.4, 0.05), G.color, G.clear), far = d, at = 0, life = 0}
	end
	local sea = RaycastParams.new()
	sea.FilterType, sea.IgnoreWater, sea.FilterDescendantsInstances = Enum.RaycastFilterType.Include, false, {workspace.Terrain}
	return function(dt, now)
		local bright = (sunk or away or eye.Y > G.height) and 0 or (1 - clamp(damp.x, 0, 1)) ^ 2
		purse = min(purse + bright * G.tries * dt, 3)
		while purse >= 1 do
			purse -= 1
			last = last % #list + 1
			local s = list[last]
			if s.life > 0 then continue end
			local d, a, f = clamp(s.far * rng:NextNumber(0.9, 1.1), G.near, G.far), rad(G.wide) * (rng:NextNumber() - rng:NextNumber()), sun(now)
			local to = V(f.X * cos(a) - f.Z * sin(a), 0, f.X * sin(a) + f.Z * cos(a))
			local hit = workspace:Raycast(V(eye.X, 40, eye.Z) + to * d, V(0, -45, 0), sea)
			if hit and hit.Material == Enum.Material.Water then
				s.cf, s.at, s.life = CFrame.lookAlong(hit.Position + V(0, 0.35, 0), -to), now, rng:NextNumber(0.25, 0.6)
			end
		end
		for _, s in list do
			if s.life > 0 then
				local k = (now - s.at) / s.life
				if k >= 1 or bright == 0 then
					s.life = 0
					move(s.p, AWAY)
				else
					move(s.p, s.cf * A(PI / 2 * (1 - sin(PI * k)), 0, 0)) -- lies flat, stands up, lies flat again
				end
			end
		end
	end
end

---------------------------------------------------------------- a ring in the wet where you put your foot
function MAKE.rings(R)
	local list, last, foot, who = {}, 0, 1, nil
	for i = 1, R.count do
		local h = Instance.new("CylinderHandleAdornment")
		h.Name, h.Height, h.Color3, h.AlwaysOnTop, h.Visible = "Ring" .. i, 0.05, WHITE, false, false
		h.Adornee = workspace.Terrain -- sits at the origin, so the ring's CFrame is its place in the world
		list[i] = {h = put(h), at = 0, size = 1, on = false}
	end
	local down = RaycastParams.new()
	down.FilterType, down.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
	local function draw(q, k)
		local r = mix(R.from, R.to, 1 - (1 - k) ^ 2) * q.size
		q.h.Radius = r
		q.h.InnerRadius = r - mix(0.16, 0.05, k) * q.size
		q.h.Transparency = mix(R.clear, 1, k)
	end
	function heard.step(how)
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root or sunk or wet <= 0 then return end
		if who ~= char then
			who = char
			down.FilterDescendantsInstances = {char}
		end
		foot = -foot
		local hit = workspace:Raycast(root.Position + root.CFrame.RightVector * 0.5 * foot, V(0, -6, 0), down)
		if not hit or hit.Normal.Y < 0.6 then return end
		last = last % #list + 1
		local q = list[last]
		q.at, q.on, q.size = os.clock(), true, clamp((how and how.volume or 0.7) / 0.7, 1, 1.5) -- landing from a jump makes a bigger one
		q.h.InnerRadius = 0
		draw(q, 0)
		q.h.CFrame = CFrame.lookAlong(hit.Position + hit.Normal * 0.06, hit.Normal, Vector3.xAxis) -- a cylinder's axis is its Z, so this one lies on the ground
		q.h.Visible = true
	end
	return function(_, now)
		for _, q in list do
			if q.on then
				local k = (now - q.at) / R.life
				if k >= 1 or sunk or away then q.on, q.h.Visible = false, false else draw(q, max(k, 0)) end
			end
		end
	end
end

---------------------------------------------------------------- motes drifting in the water around you
function MAKE.motes(M)
	local list, H, out = {}, M.box, false
	for i = 1, M.count do
		local z = rng:NextNumber(M.size[1], M.size[2])
		list[i] = {p = piece("Mote" .. i, V(z, z, z), M.colors[i % 3 == 0 and 2 or 1], 1), turn = A(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), own = rng:NextNumber(0, 6.28), beat = rng:NextNumber(0.8, 1.7),
			x = rng:NextNumber(0, 2 * H), y = rng:NextNumber(0, 2 * H), z = rng:NextNumber(0, 2 * H), vx = rng:NextNumber(-0.4, 0.4), vy = rng:NextNumber(0.25, 0.9), vz = rng:NextNumber(-0.4, 0.4)}
	end
	return function(_, now)
		if not sunk or dry or away then
			if out then for _, m in list do move(m.p, AWAY) end end
			out = false
			return
		end
		out = true
		local corner = eye + workspace.CurrentCamera.CFrame.LookVector * M.ahead - V(H, H, H)
		for _, m in list do
			local wob = sin(now * 0.5 + m.own) * 0.8
			local x, y, z = (m.x + now * m.vx + wob - corner.X) % (2 * H), (m.y + now * m.vy - corner.Y) % (2 * H), (m.z + now * m.vz - wob - corner.Z) % (2 * H)
			local at = corner + V(x, y, z)
			-- clear at the walls of the box, where they jump to the other side, and right in front of your eyes
			local seen = (1 - air.x) * clamp((H - max(abs(x - H), abs(y - H), abs(z - H))) / 4, 0, 1) * clamp(((at - eye).Magnitude - 4) / 7, 0, 1)
			tell(m.p, m, "Transparency", 1 - seen * (0.38 + 0.27 * sin(now * m.beat + m.own)), 0.04)
			move(m.p, m.turn + at)
		end
	end
end

---------------------------------------------------------------- what the others call
local live = false
local function build()
	live = true
	for _, name in {"lightning", "tone", "bloom", "rays", "rainbow", "glitter", "rings", "motes"} do -- lightning first, the tone shows its flash
		local act = Looks.CFG[name].on and MAKE[name](Looks.CFG[name])
		if act then table.insert(acts, act) end
	end
end
local lakes -- the jungle's map: it knows how high its lakes lie
local function inLake(at)
	if lakes == nil then
		local map = game:GetService("ReplicatedStorage"):FindFirstChild("JungleMap")
		lakes = map and require(map) or false
	end
	return lakes and at.Y < lakes.level(at) - 0.3
end
-- rain = 0 to 1, under = your eyes are under water, below = in the world under the puddles
function Looks.update(dt, now, rain, under, at, below)
	away = at.Y > Looks.CFG.sky
	wet, sunk, pocket, eye = clamp(rain, 0, 1), under, below, at
	dry = under and not below and not away and at.Y > 0 and not inLake(at) -- on the jungle: the game says "under water" everywhere there, so that the storm keeps away
	if away then sunAt = 0 end -- other worlds have their own sun
	if not live then build() end
	chase(damp, wet, Looks.CFG.tone.ease, dt)
	chase(air, (sunk or away) and 0 or 1, Looks.CFG.tone.dive, dt)
	table.clear(parts)
	table.clear(frames)
	for _, act in acts do act(dt, now) end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
-- the game is about to play this sound. The answer is how many seconds it should wait
function Looks.sound(name, how)
	local f = live and not away and heard[name]
	return f and f(how) or nil
end
-- takes everything away again
function Looks.off()
	live, folder, Looks.flash = false, nil, 0
	for _, i in made do i:Destroy() end
	for _, t in {made, acts, heard, parts, frames} do table.clear(t) end
end

local ok, Sound = pcall(require, script.Parent:FindFirstChild("PuddleSound"))
if ok and type(Sound) == "table" and type(Sound.listen) == "function" then Sound.listen(Looks.sound) end
return Looks
