-- Keeps the island alive: gusts through the leaves, loose leaves, chunky clouds, gulls, flickering lanterns, little schools of fish, and now and then one that jumps.
local Wind = {}
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, exp, abs, clamp, ceil = math.sin, math.cos, math.exp, math.abs, math.clamp, math.ceil
local rng = Random.new()
local AWAY = C(0, 5000, 0) -- where things wait until they're needed
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Living", workspace
local function chunk(class, size, color)
	local p = Instance.new(class)
	p.Size, p.Color, p.Material, p.CFrame = size, color, Enum.Material.SmoothPlastic, AWAY
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Parent = folder
	return p
end
-- everything that moves this frame goes on one list, and the list is moved in one go
local parts, frames, n = {}, {}, 0
local function put(p, cf)
	n += 1
	parts[n], frames[n] = p, cf
end

---------------------------------------------------------------- big gusts: 12 to 25 seconds apart, always at the same times on the clock
local gustAt, gustFrom = -99, 0 -- when the last one set off, and from where
local function gustDue(now)
	local k = now // 18.5
	return k * 18.5 + (sin(k * 12.9898) * 43758.5453) % 1 * 6.5
end
local function push(t) return t > 0 and t < 2 and sin(t * 1.5708) ^ 2 or 0 end -- how hard it blows, t seconds after it got to you

---------------------------------------------------------------- foliage + lanterns
local sets = {street = {}, below = {}}
local lamps, trees = {}, {}
local function leaf(p, h) return {p = p, h = h, rel = C(-h) * p.CFrame, amp = p:GetAttribute("Sway") or 0.05, at = h.X * 0.055 + h.Z * 0.03, own = rng:NextNumber(0, 6)} end
local function lamp(p) table.insert(lamps, {p = p, at = p.Position, light = p:FindFirstChildOfClass("PointLight"), color = p.Color, own = rng:NextNumber(0, 50), shown = 0}) end
local sea = RaycastParams.new() -- for the fish that jump: water, and everything that can be on top of it
sea.FilterType, sea.IgnoreWater = Enum.RaycastFilterType.Include, false
local function watch(side, root)
	local list, known = sets[side], {}
	local function add(p)
		if known[p] or not p.Parent or not p:IsA("BasePart") then return end
		local h = p:GetAttribute("Hinge")
		if (p.Name == "Leaf" or p.Name == "Spin") and h then
			known[p] = true
			local e = leaf(p, h)
			e.spin, e.fine = p.Name == "Spin", p.Parent:GetAttribute("Fine")
			table.insert(list, e)
			if side == "street" and p.Parent.Name:match("^Tree") then table.insert(trees, p) end
		elseif p.Name == "Lantern" then
			known[p] = true
			lamp(p)
		end
	end
	for _, d in root:GetDescendants() do add(d) end
	root.DescendantAdded:Connect(function(d) task.defer(add, d) end)
	root.DescendantRemoving:Connect(function(d)
		if not known[d] then return end
		known[d] = nil
		for i, e in list do if e.p == d then table.remove(list, i) break end end
		for i, e in lamps do if e.p == d then table.remove(lamps, i) break end end
		local i = table.find(trees, d)
		if i then table.remove(trees, i) end
	end)
end
function Wind.start(street, below)
	watch("street", street)
	watch("below", below)
	sea.FilterDescendantsInstances = {workspace.Terrain, street, workspace:FindFirstChild("World")}
end
-- the far islands: same gusts, but only while you're close enough to see them
local far = {}
function Wind.isle(top, under, at, r)
	local e = {at = at, r = r, up = {}, down = {}}
	for list, root in {[e.up] = top, [e.down] = under} do
		for _, p in root:GetDescendants() do
			local h = p:IsA("BasePart") and p:GetAttribute("Hinge")
			if p.Name == "Leaf" and h then table.insert(list, leaf(p, h))
			elseif p.Name == "Lantern" and p:IsA("BasePart") then lamp(p) end
		end
	end
	table.insert(far, e)
end
local function sway(list, t, power, calm, skipFine)
	local slow, quick = calm and 0.35 or 0.5, calm and 0.55 or 1.05
	local since = not calm and t - gustAt < 7 and t - gustAt -- a big gust is on its way across
	local round = A(sin(t * 0.4) * 0.04, t * 0.1, cos(t * 0.3) * 0.04)
	for _, e in list do
		if skipFine and e.fine or not e.p.Parent then continue end
		local m = round
		if not e.spin then
			-- a gust rolls across the island, each clump flutters on top of it
			local w, f, k, stir = t * slow - e.at, t * quick + e.own, e.amp * power * 0.7, 0
			local lean = 0.5 + 0.5 * sin(w) + 0.35 * sin(w * 0.37 + 1)
			if since then
				local b = push(since - clamp((e.at - gustFrom) * 0.3 + 1.5, 0, 4))
				if b > 0 then k, lean, stir = k * (1 + 0.6 * b), lean + (1.35 - lean) * b, 0.25 * b * sin(t * 6 + e.own * 7) end
			end
			m = A(k * (0.45 * sin(f) + 0.3 * sin(f * 1.7) + stir), k * 0.7 * sin(f * 0.6), -k * (lean + 0.35 * sin(f * 1.23) + stir))
		end
		put(e.p, (m + e.h) * e.rel)
	end
end

---------------------------------------------------------------- loose leaves: some come down in a spiral, some slip from side to side
local loose = {}
for i = 1, 16 do loose[i] = {p = chunk("Part", V(0.55, 0.06, 0.38), rgb(200, 90, 80)), life = 0, spiral = i % 2 == 0, late = i > 10} end -- the late ones only let go in a big gust
local function shed(e)
	local from = trees[rng:NextInteger(1, #trees)]
	local tree = from.Parent
	e.pos, e.life, e.turn, e.yaw = from.Position - V(0, 2, 0), 14, rng:NextNumber(0, 6), rng:NextNumber(0, 6)
	e.low = tree and tree:IsA("Model") and tree:GetPivot().Position.Y or e.pos.Y - 8
	e.p.Color = from.Color
end
local function fall(e, dt, power, blow)
	e.life -= dt
	local free = clamp((e.pos.Y - e.low) / 6, 0.15, 1) -- they calm down close to the ground
	e.turn += dt * (e.spiral and 2.8 or 2.1) * free
	local s, c, wind = sin(e.turn), cos(e.turn), 1.6 * power + 6 * blow
	local cf
	if e.spiral then
		e.pos += V(wind + c * 2.6 * free, -1.5, s * 2.6 * free + 0.3) * dt
		cf = CFrame.fromEulerAnglesYXZ(0.55 * free, -e.turn, 0.15)
	else
		e.pos += V(wind + cos(e.yaw) * c * 3.4 * free, -0.6 - 1.7 * c * c, 0.3 - sin(e.yaw) * c * 3.4 * free) * dt
		cf = A(0, e.yaw, s * 0.95 * free)
	end
	if e.pos.Y < -0.5 then e.life = 0 end -- through the grass, or under water
	put(e.p, e.life > 0 and cf + e.pos or AWAY)
end

---------------------------------------------------------------- clouds
local SPAN = 1500 -- clouds live on a big tile that repeats around you, so there's always sky
local SINK, SWELL = 25, 0.25 -- in a storm they hang this much lower and grow this much bigger
local FAIR, GREY, FLASH = rgb(250, 252, 254), rgb(150, 160, 178), rgb(238, 244, 255)
local clouds, cloudTurn = {}, 0
local function puff(c, size, at, tilt, shade)
	local dim = 1 - (1 - shade) * 1.6
	table.insert(c.bits, {p = chunk("Part", size, FAIR), size = size, at = at, tilt = tilt, own = rng:NextNumber(0, 6), fair = Color3.new(FAIR.R * shade, FAIR.G * shade, FAIR.B * shade), grey = Color3.new(GREY.R * dim, GREY.G * dim, GREY.B * dim)})
end
for i = 1, 15 do
	local c = {x = (i % 4 + rng:NextNumber(0.1, 0.9)) * SPAN / 4, z = (i // 4 + rng:NextNumber(0.1, 0.9)) * SPAN / 4, turn = A(0, rng:NextNumber(-0.5, 0.5), 0), y = rng:NextNumber(120, 195), bits = {}, big = 0, tone = -1, lit = 0, glow = 1}
	local bits = rng:NextInteger(4, 6)
	for k = 1, bits do
		local y = rng:NextNumber(-4, 6)
		puff(c, V(rng:NextNumber(26, 52), rng:NextNumber(9, 17), rng:NextNumber(20, 36)), V((k - 3) * 17 + rng:NextNumber(-5, 5), y, rng:NextNumber(-10, 10)), A(0, rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.06, 0.06)), 0.965 + y * 0.003 + rng:NextNumber(-0.015, 0.015))
	end
	puff(c, V(bits * 17 + rng:NextNumber(0, 14), 5, rng:NextNumber(22, 30)), V((bits - 5) * 8.5, -10, 0), A(0, rng:NextNumber(-0.12, 0.12), 0), 0.9) -- the flat, shady belly
	clouds[i] = c
end
local function grow(c, big)
	c.big = big
	for _, b in c.bits do b.p.Size, b.rel = b.size * big, b.tilt + b.at * big end
end
local function paint(c, tone, lit)
	c.tone, c.lit = tone, lit
	for _, b in c.bits do
		local col = b.fair:Lerp(b.grey, tone)
		b.p.Color = lit > 0 and col:Lerp(FLASH, lit) or col
	end
end

---------------------------------------------------------------- gulls
local gulls = {}
local TIPS = {[-1] = CFrame.fromMatrix(Vector3.zero, V(0, -1, 0), V(0, 0, -1), V(1, 0, 0)), [1] = CFrame.fromMatrix(Vector3.zero, V(0, 1, 0), V(0, 0, -1), V(-1, 0, 0))} -- lays a wedge flat as the pointed end of a wing
for i = 1, 5 do
	local g = {r = rng:NextNumber(38, 85), y = rng:NextNumber(46, 74), own = rng:NextNumber(0, 6), v = rng:NextNumber(0.07, 0.12), cx = rng:NextNumber(-20, 20), cz = rng:NextNumber(-20, 20), beat = 0, arm = {}, tip = {}}
	g.body, g.head = chunk("Part", V(0.7, 0.6, 2.2), rgb(246, 246, 246)), chunk("Part", V(0.3, 0.25, 0.6), rgb(240, 170, 70))
	for s = -1, 1, 2 do g.arm[s], g.tip[s] = chunk("Part", V(1.4, 0.12, 1), rgb(228, 232, 238)), chunk("WedgePart", V(0.1, 0.96, 1.7), rgb(150, 158, 172)) end
	gulls[i] = g
end
local function fly(g, dt, now, gale, climb)
	-- round and round, but never a perfect circle: they lean in, let go, and lean in again
	local a, w = now * g.v + g.own, now * 0.31 + g.own * 2
	local lean, r = 0.5 + 0.5 * cos(w), g.r * (1 - 0.34 * gale)
	local dr = -r * 0.031 * sin(w)
	r *= 0.9 + 0.2 * lean
	-- flap for a while and climb, then glide and sink. Now and then a long glide
	local e = now * 0.5 + g.own
	local rest = clamp(sin(now * 0.13 + g.own * 2.1) * 3 - 1.2, 0, 1) * (1 - 0.7 * gale)
	local flap = clamp(sin(e) * 2 + 0.6 + gale, 0, 1) * (1 - rest) * 0.62
	g.beat += dt * (4.6 + 1.6 * gale)
	local y = g.y + 18 * gale + 4 * sin(now * 0.17 + g.own * 3) - 3 * cos(e) - 0.35 * flap * sin(g.beat - 0.35)
	local up = climb + 0.68 * cos(now * 0.17 + g.own * 3) + 1.5 * sin(e)
	local sa, ca = sin(a), cos(a)
	local at = CFrame.lookAlong(Wind.hub + V(g.cx + ca * r, y, g.cz + sa * r), V(ca * dr - sa * r * g.v, up * 0.5, sa * dr + ca * r * g.v)) * A(0, 0, -0.1 - 0.4 * lean - 0.1 * gale)
	put(g.body, at)
	put(g.head, at * C(0, 0.1, -1.35))
	-- the outer half of the wing follows a moment later: it folds on the way up and whips on the way down
	local q, o = 0.16 + flap * sin(g.beat), 0.22 + flap * (1.25 * sin(g.beat - 0.9) - 0.15)
	local back = 0.2 + 0.5 * math.max(q - o, 0)
	local qc, qs, oc, os = cos(q), sin(q), cos(o), sin(o)
	for s = -1, 1, 2 do
		put(g.arm[s], at * (A(0, 0, q * s) + V((0.3 + qc * 0.65) * s, 0.15 + qs * 0.65, 0)))
		put(g.tip[s], at * (A(0, -back * s, o * s) + V((0.3 + qc * 1.3 + cos(back) * oc * 0.8) * s, 0.15 + qs * 1.3 + os * 0.8, sin(back) * oc * 0.8)) * TIPS[s])
	end
end

---------------------------------------------------------------- little schools that drift around the reef
local minnows, schools, model = {}, {}, nil
local TINTS = {rgb(250, 206, 120), rgb(150, 220, 236), rgb(244, 150, 160)}
local function fish(tint, k)
	local p = model:Clone()
	p.Size, p.CFrame, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = p.Size * k, AWAY, true, false, false, false, false
	if p:IsA("PartOperation") then p.UsePartColor = true end
	p.Color, p.Parent = tint, folder
	return p
end
function Wind.school(template)
	model = template
	for s, tint in TINTS do
		schools[s] = {beat = 0, bank = 0}
		for _ = 1, 9 do
			table.insert(minnows, {p = fish(tint, 1), s = s, off = V(rng:NextNumber(-4, 4), rng:NextNumber(-2, 2), rng:NextNumber(-4, 4)), own = rng:NextNumber(0, 6), dir = V(1, 0, 0)})
		end
	end
end
local function schoolAt(s, t)
	local a = t * (0.05 + s * 0.012) + s * 2.1
	return V(cos(a) * (34 + s * 9) - 6, s * 5 + sin(t * 0.21 + s) * 5, sin(a * 1.3) * (28 + s * 6))
end
Wind.den, Wind.hub = V(0, -152, 0), V(0, 0, 0) -- where the little schools and the gulls hang around
local function swim(dt, now)
	for s, q in schools do
		-- they hurry and dawdle along their way, and lean into the turns together
		local w = now * 0.4 + s * 2
		local t, hurry = now + 1.4 * sin(w), 1 + 0.56 * cos(w)
		q.at = schoolAt(s, t)
		local ahead = schoolAt(s, t + 0.6)
		local d, e = ahead - q.at, schoolAt(s, t + 1.2) - ahead
		local len = d.Magnitude * e.Magnitude
		q.vel = d / 0.6 * hurry
		q.bank += ((len > 0.01 and clamp(d:Cross(e).Y / len * 5, -0.6, 0.6) or 0) - q.bank) * (1 - exp(-dt * 3))
		q.beat += dt * (3 + q.vel.Magnitude * 0.9)
		-- every so often something startles them: they burst apart and find each other again
		local u = (now + s * 7) % 17 - (sin(((now + s * 7) // 17) * 12.9898 + s) * 43758.5453) % 1 * 6
		local rush, ease = exp(-u * 7), exp(-u * 0.85)
		q.wide = u > 0 and 1 + 1.7 * (1 - rush) * ease or 1
		q.burst = u > 0 and 1.7 * ease * (7 * rush - 0.85 * (1 - rush)) * 0.5 or 0
		q.wag = 0.12 + math.min(q.vel.Magnitude + abs(q.burst) * 3, 10) * 0.014
	end
	local quick = 1 - exp(-dt * 9)
	for _, m in minnows do
		local q = schools[m.s]
		local to = q.vel + m.off * q.burst
		if to.Magnitude > 0.3 then
			m.dir = m.dir:Lerp(to.Unit, quick)
			if m.dir.Magnitude < 0.05 then m.dir = to.Unit end
		end
		local wob = V(sin(now * 0.7 + m.own), sin(now * 0.9 + m.own * 2) * 0.5, cos(now * 0.6 + m.own))
		put(m.p, CFrame.lookAlong(Wind.den + q.at + m.off * q.wide + wob, m.dir) * A(0, sin(q.beat + m.own) * q.wag, q.bank))
	end
end

---------------------------------------------------------------- now and then a fish jumps out of the sea
local jumpers, leave, scoutAt, crown = {}, nil, nil, nil
local function splash(at, up, r)
	if crown == nil then
		local m = script.Parent:FindFirstChild("PuddleWeather")
		local ok, W = pcall(require, m)
		crown = m and ok and type(W) == "table" and type(W.crown) == "function" and W.crown or false
	end
	if crown then pcall(crown, at, up, r) end
end
local function leap(k, from, to, wait)
	if not jumpers[k] then jumpers[k] = {p = fish(k == 1 and rgb(168, 208, 228) or rgb(250, 206, 120), 2)} end
	local j = jumpers[k]
	j.from, j.to, j.high, j.roll, j.t = from, to, rng:NextNumber(3.5, 5), rng:NextNumber(-0.5, 0.5), -wait
end
-- one look a second: first at where it could come out, then at where it would land. Both have to be open water
local function scout(now, wet, eye)
	scoutAt = now + 1
	local cam = workspace.CurrentCamera
	if not cam then return end
	local look, x, z = cam.CFrame.LookVector, nil, nil
	if leave and (leave.at - eye).Magnitude < 130 then
		x, z = leave.at.X + leave.go.X, leave.at.Z + leave.go.Z
	else
		leave = nil
		local a, d = math.atan2(look.Z, look.X) + rng:NextNumber(-0.85, 0.85), rng:NextNumber(35, 110)
		x, z = eye.X + cos(a) * d, eye.Z + sin(a) * d
	end
	local hit = workspace:Raycast(V(x, 160, z), V(0, -190, 0), sea)
	if not hit or hit.Material ~= Enum.Material.Water then leave = nil return end
	if not leave then
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(6, 9)
		leave = {at = hit.Position, go = V(cos(a) * d, 0, sin(a) * d)}
		return
	end
	leap(1, leave.at, hit.Position, 0)
	if rng:NextNumber() < 0.3 then -- sometimes a second one right behind it
		local side = V(leave.go.Z, 0, -leave.go.X).Unit * 2
		leap(2, leave.at + side, hit.Position + side, rng:NextNumber(0.25, 0.5))
	end
	leave, scoutAt = nil, now + (wet > 0 and rng:NextNumber(7, 11) or rng:NextNumber(9, 16))
end
local function jump(dt, open)
	for _, j in jumpers do
		if j.t then
			local was = j.t
			j.t += dt
			local u, go = j.t / 1.1, j.to - j.from
			if u >= 1 or not open then
				j.t = nil
				put(j.p, AWAY)
				if open then splash(j.to, 0.5, 1.6) end
			elseif u > 0 then
				if was <= 0 then splash(j.from, 0.35, 1.2) end
				put(j.p, CFrame.lookAlong(j.from + go * u + V(0, 4 * j.high * u * (1 - u) - 0.5, 0), go + V(0, 4 * j.high * (1 - 2 * u), 0)) * A(0, sin(j.t * 21) * 0.14, j.roll * (2 * u - 1)))
			end
		end
	end
end

---------------------------------------------------------------- PuddleLooks: more light and weather, in a script of its own. The game goes on without it
local looks, asked
local function findLooks()
	local m = script.Parent:WaitForChild("PuddleLooks", 10)
	if not m then return end
	local ok, L = pcall(require, m)
	if ok and type(L) == "table" and type(L.update) == "function" then looks = L end
end

local tick, drift = 0, 0
local soon, heavy, gale = nil, 0, 0 -- how stormy it looks, always a few seconds behind the rain
local lampTurn, lastEye, struck = 0, V(1e6, 0, 0), false
function Wind.update(dt, now, wet, below, eye, pocket)
	tick += 1
	n = 0
	table.clear(parts)
	table.clear(frames)
	local power = 1 + wet * 0.35
	local flat = V(eye.X, 0, eye.Z)
	local atHome = flat.Magnitude < 330
	local open = not below and eye.Y < 1200
	local flash = looks and type(looks.flash) == "number" and clamp(looks.flash, 0, 1) or 0 -- lightning
	local lit = flash > 0.02
	if not soon then soon, heavy = wet, wet end
	local k = 1 - exp(-dt * 0.9)
	soon += (wet - soon) * k
	heavy += (soon - heavy) * k

	-- a big gust: when the clock says so, or when lightning strikes
	if now - gustAt > 7 then
		local due = gustDue(now)
		if now >= due and now - due < 0.5 then gustAt = due elseif flash > 0.3 and not struck then gustAt = now end
		if now - gustAt < 1 then gustFrom = eye.X * 0.055 + eye.Z * 0.03 end
	end
	if flash > 0.3 and not struck then for _, c in clouds do c.glow = rng:NextNumber(0.55, 1) end end
	struck = flash > 0.3 or struck and flash > 0.1

	for _, e in far do
		local d = (flat - e.at).Magnitude
		if d < e.r + 230 then
			if pocket then sway(e.down, now, 1.3, true)
			else
				sway(e.up, now, power, false)
				if tick % 2 == 0 and d < e.r then sway(e.down, now, power, false) end
			end
		end
	end
	if below then
		if pocket and atHome then sway(sets.below, now, 1.3, true) end
		swim(dt, now)
	elseif atHome then
		sway(sets.street, now, power, false)
		if tick % 2 == 0 and flat.Magnitude < 90 then sway(sets.below, now, power, false, true) end -- only seen as reflections up here
	end

	-- lanterns: a few each frame, so that every one flickers about 20 times a second. They burn brighter and warmer in the gloom
	for _ = 1, math.min(#lamps, ceil(#lamps * dt * 20)) do
		lampTurn = lampTurn % #lamps + 1
		local l = lamps[lampTurn]
		if (l.at - eye).Magnitude < 300 then
			local f = math.noise(now * 3.2, l.own) * 0.5 + math.noise(now * 9, l.own + 7) * 0.25
			local bright = (0.9 + f * 0.8) * (1 + 0.5 * heavy)
			if abs(bright - l.shown) > 0.03 then
				l.shown = bright
				l.p.Color = l.color:Lerp(rgb(255, 150, 70), clamp(0.25 + 0.15 * heavy - f, 0, 0.65))
				if l.light then l.light.Brightness = bright end
			end
		end
	end

	if open then
		local blow = push(now - gustAt - 1.5)
		for _, e in loose do
			local odds = (e.late and 0 or 0.2 * power) + 2.5 * blow
			if e.life <= 0 and odds > 0 and #trees > 0 and atHome and rng:NextNumber() < dt * odds then shed(e) end
			if e.life > 0 then fall(e, dt, power, blow) end
		end

		-- clouds: also a few each frame, every one moves 30 times a second
		drift += dt * 2.2 * power
		for _ = 1, (eye - lastEye).Magnitude > 50 and #clouds or math.min(#clouds, ceil(#clouds * dt * 30)) do
			cloudTurn = cloudTurn % #clouds + 1
			local c = clouds[cloudTurn]
			local x, z = (c.x + drift - eye.X) % SPAN - SPAN / 2, (c.z + drift * 0.3 - eye.Z) % SPAN - SPAN / 2
			local big = (1 + SWELL * heavy) * clamp((SPAN / 2 - math.max(abs(x), abs(z))) / 70, 0.1, 1) -- they form and dissolve at the edge of the tile
			if abs(big - c.big) > 0.008 then grow(c, big) end
			if not lit and (c.lit > 0 or abs(heavy - c.tone) > 0.02) then paint(c, heavy, 0) end
			local at = c.turn + V(eye.X + x, c.y - SINK * heavy, eye.Z + z)
			for _, b in c.bits do put(b.p, at * (b.rel + V(0, sin(now * 0.4 + b.own) * 1.5, 0))) end
		end
		lastEye = eye
		if lit then
			for _, c in clouds do if abs(flash * c.glow - c.lit) > 0.02 then paint(c, heavy, flash * c.glow) end end
		end

		local rough = clamp((heavy - 0.6) / 0.35, 0, 1) -- in heavy rain the gulls go higher and stay closer together
		local step = (rough - gale) * (1 - exp(-dt * 0.25))
		gale += step
		for _, g in gulls do fly(g, dt, now, gale, (rough - gale) * 4.5) end

		if model then
			if not scoutAt then scoutAt = now + rng:NextNumber(7, 16) end
			if now > scoutAt and wet <= 0.8 then scout(now, wet, eye) end
		end
	end
	jump(dt, open)
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)

	if not asked then
		asked = true
		task.spawn(findLooks)
	end
	if looks then
		local ok, err = pcall(looks.update, dt, now, wet, below, eye, pocket)
		if not ok then
			warn("PuddleLooks stopped: " .. tostring(err))
			if type(looks.off) == "function" then pcall(looks.off) end
			looks = nil
		end
	end
end

return Wind
