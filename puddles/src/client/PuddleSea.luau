-- Life out at sea: dolphins that race your boat, a whale, things to fish out of the water, and your horn (H). Only on your own screen; the server counts the coins (PlayerSaves: drift, whale)
-- The core sets onFind(name, at) and onWhale(), fills info and calls update every frame
local S = {info = {}, met = false} -- met: you know the whale
local RS, UIS = game:GetService("ReplicatedStorage"), game:GetService("UserInputService")
local UI, Sound = require(script.Parent:WaitForChild("PuddleUI")), require(script.Parent:WaitForChild("PuddleSound"))
local Map, Goods = require(RS:WaitForChild("JungleMap")), require(RS:WaitForChild("PuddleGoods"))
local kit = RS:WaitForChild("LowPolyKit")
local V, C, A, rgb, V2, U, U2 = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Vector2.new, UDim2.fromOffset, UDim2.new
local sin, cos, abs, max, min, clamp, pi, rad = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi, math.rad
local FLAT, UP, AWAY = V(1, 0, 1), V(0, 1, 0), C(0, 5000, 0)
local EDGE = 1370 -- soon after that boats turn around
local rng = Random.new()
local isles, holes = {}, {}
local function ease(k) k = clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "SeaLife", workspace

---------------------------------------------------------------- drops and foam
local function bit(shape, color, clear, mat)
	local p = Instance.new("Part")
	p.Shape, p.Color, p.Transparency, p.Material = shape, color, clear, mat
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = true, false, false, false, false, AWAY
	p.Parent = folder
	return p
end
local drops, rings, nextDrop, nextRing = {}, {}, 0, 0
for i = 1, 90 do drops[i] = {p = bit(Enum.PartType.Block, rgb(222, 244, 252), 0.1, Enum.Material.Neon), life = 0} end
for i = 1, 10 do rings[i] = {p = bit(Enum.PartType.Cylinder, rgb(238, 249, 252), 1, Enum.Material.SmoothPlastic), life = 0} end
local function spray(at, n, up, wide, size, life)
	for _ = 1, n do
		nextDrop = nextDrop % #drops + 1
		local d, a = drops[nextDrop], rng:NextNumber(0, 2 * pi)
		local dir = V(cos(a), 0, sin(a))
		d.at, d.vel = at + dir * wide * 0.12, dir * wide * rng:NextNumber(0.25, 1) + UP * up * rng:NextNumber(0.55, 1)
		d.size, d.life = size * rng:NextNumber(0.6, 1.2), life * rng:NextNumber(0.8, 1.2)
		d.total = d.life
	end
end
local function foam(at, from, to, life)
	nextRing = nextRing % #rings + 1
	local r = rings[nextRing]
	r.at, r.from, r.to, r.life, r.total = V(at.X, 0.16 + nextRing * 0.004, at.Z), from, to, life, life
end
local function wash(dt)
	for _, d in drops do
		if d.life > 0 then
			d.life -= dt
			d.vel -= UP * 58 * dt
			d.at += d.vel * dt
			if d.life <= 0 or d.at.Y < -0.4 then
				d.life = 0
				d.p.CFrame = AWAY
			else
				local s = d.size * min(1, d.life / d.total * 2.2)
				d.p.Size, d.p.CFrame = V(s, s, s * 1.7), CFrame.lookAlong(d.at, d.vel)
			end
		end
	end
	for _, r in rings do
		if r.life > 0 then
			r.life -= dt
			local k = 1 - max(r.life, 0) / r.total
			local w = 2 * (r.from + (r.to - r.from) * (1 - (1 - k) ^ 2))
			r.p.Size, r.p.Transparency = V(0.06, w, w), 0.42 + 0.58 * k
			r.p.CFrame = r.life > 0 and C(r.at) * A(0, 0, pi / 2) or AWAY
		end
	end
end

---------------------------------------------------------------- bodies
local function make(name, size, mid) -- mid: the model doesn't stand around (0, 0, 0), take its middle
	local m = kit:WaitForChild(name):Clone()
	if size then m:ScaleTo(size) end
	local o, zero = {m = m, parts = {}}, mid and C(m:GetBoundingBox().Position) or C(0, 0, 0)
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			local h = p:GetAttribute("Hinge")
			h = h and h * (size or 1)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			table.insert(o.parts, {p = p, rel = zero:ToObjectSpace(p.CFrame), name = p.Name, hinge = h and C(h), back = h and C(-h)})
		end
	end
	return o
end
local function pose(o, cf, tail, fins) -- tail, fins: how far they're bent
	for _, q in o.parts do
		if q.hinge then
			q.p.CFrame = cf * q.hinge * (q.name == "Tail" and A(tail, 0, 0) or A(0, 0, q.name == "FinL" and fins or -fins)) * q.back * q.rel
		else
			q.p.CFrame = cf * q.rel
		end
	end
end

---------------------------------------------------------------- where there's room
local function open(p) -- how far it is to the next coast or blue hole. Negative: you're on it
	local d = -Map.coast(p.X - Map.AT.X, p.Z - Map.AT.Z)
	for _, l in {isles, holes} do for _, i in l do d = min(d, ((i.at - p) * FLAT).Magnitude - i.r) end end
	return d
end
local function spot(at, way, wide, from, to, room) -- somewhere in front of you
	for _ = 1, 12 do
		local p = (at + A(0, rng:NextNumber(-wide, wide), 0) * way * rng:NextNumber(from, to)) * FLAT
		if max(abs(p.X), abs(p.Z)) < EDGE and open(p) > room then return p end
	end
	return nil
end

---------------------------------------------------------------- dolphins. They swim next to the bow while you're fast, and around the boat while you're slow
local pod, podT, podEnd, podAt, podWay, podRun, nextPod = {}, 0, 0, V(0, 0, 0), V(0, 0, -1), 0, 0
local function call()
	local i = S.info
	podT, podEnd, podAt, podWay, podRun = 0, rng:NextNumber(24, 36), i.at, i.way, ease((i.speed - 7) / 14)
	for k = 1, rng:NextInteger(3, 5) do
		local side, row = k % 2 * 2 - 1, (k - 1) // 2
		pod[k] = {o = make("Dolphin", k == 4 and 0.6 or rng:NextNumber(0.92, 1.08)), side = side * (i.wide / 2 + 6 + row * 6 + rng:NextNumber(0, 2)), ahead = 3 - row * 8 + rng:NextNumber(-3, 3), beat = rng:NextNumber(2.3, 2.7), phase = k * 1.7 + rng:NextNumber(0, 0.6), v = V(0, 0, 0)}
		pod[k].o.m.Parent = folder
	end
	Sound.tune({26, 31, 28, 33, 30}, 0.06, 0.3)
end
local function swim(dt, now)
	local i = S.info
	if #pod == 0 then
		if i.riding and now > nextPod and i.speed > 17 and i.open > 80 then call() end
		return
	end
	podT += dt
	if not i.riding or i.open < 30 then podEnd = min(podEnd, podT) else podAt = i.at end -- too shallow for them, or you got out
	local gone = ease((podT - podEnd) / 2.6)
	if gone >= 1 then
		for _, d in pod do d.o.m:Destroy() end
		table.clear(pod)
		nextPod = now + rng:NextNumber(45, 80)
		return
	end
	podWay = (podWay + (i.way - podWay) * min(1, dt * 1.5) + V(1e-4, 0, 0)).Unit
	podRun += (ease((i.speed - 7) / 14) - podRun) * min(1, dt * 1.2)
	local right, come = podWay:Cross(UP), ease(podT / 3.2) * (1 - gone)
	for k, d in pod do
		local a, th, high = podT * 0.85 + k * 2 * pi / #pod, podT * d.beat + d.phase, 1.6 + 3.8 * podRun
		local around = podAt + V(cos(a), 0, sin(a)) * (i.long / 2 + 8 + k * 2)
		local along = podAt + podWay * (i.long * 0.3 + d.ahead + 4 * sin(podT * 0.5 + d.phase)) + right * d.side * (1 + 0.16 * sin(podT * 0.7 + d.phase * 2))
		local p = around:Lerp(along, podRun) - podWay * (1 - come) * 60 + right * d.side * (1 - come)
		local y, vy = (-1.6 + high * sin(th)) * come - 9 * (1 - come), high * cos(th) * d.beat * come
		d.v += ((p - (d.at or p)) * FLAT / max(dt, 0.004) - d.v) * min(1, dt * 8)
		d.at = p
		local fast = max(d.v.Magnitude, 9)
		local dir = d.v.Magnitude > 1 and d.v.Unit or podWay
		pose(d.o, CFrame.lookAlong(V(p.X, y, p.Z), dir * fast + UP * clamp(vy, -fast, fast)), sin(th * 3 + 1) * 0.32, 0.15 * sin(th * 2))
		local up = y > 0.3
		if up ~= d.up and come > 0.5 then
			spray(V(p.X, 0.2, p.Z), up and 5 or 8, 17, 8, 0.42, 0.7)
			foam(p, 0.5, up and 2 or 3, 0.9)
			if not up then Sound.play("splash", {volume = 0.14, pitch = 1.5}) end
		end
		d.up = up
	end
end

---------------------------------------------------------------- the whale. Mostly it comes up to breathe, sometimes it jumps
local whale, nextWhale = nil, 0
local JUMP, G = 38, 30.5 -- how fast it leaves the water, and what pulls it down again
local function rise(near)
	local i = S.info
	local p = spot(i.at, i.look, 0.9, near and 90 or 110, near and 130 or 210, 60)
	if not p then return false end
	local side = rng:NextInteger(0, 1) * 2 - 1
	for k = 1, 2 do -- past you, to one side or the other. It needs open water all the way
		local way = A(0, rng:NextNumber(-0.5, 0.5), 0) * ((p - i.at) * FLAT).Unit:Cross(UP) * (k == 1 and side or -side)
		if open(p + way * 80) > 45 and open(p + way * 170) > 45 then
			whale = {o = make("Whale"), at = p, way = way, t = 0, jump = not near and rng:NextNumber() < 0.4, step = 0}
			whale.o.m.Parent = folder
			return true
		end
	end
	return false
end
local function blow(cf)
	local at = (cf * C(0, 5, -8.6)).Position
	spray(at, 16, 42, 6, 0.75, 1.5)
end
local function roam(dt, now)
	local i, w = S.info, whale
	if not w then
		if now > nextWhale then nextWhale = now + (rise() and 0 or 6) end
		return
	end
	w.t += dt
	local t, far = w.t, ((w.at - i.at) * FLAT).Magnitude
	local near = clamp(1.25 - far / 300, 0, 1)
	local y, pitch, roll, tail, fins, over = 0, 0, 0, 0, 0, false
	local function at(step, time) if w.step < step and t > time then w.step = step return true end end
	if w.jump then
		local s = t - 1.6
		local k = clamp(s / 2.4, 0, 1)
		y = s < 0 and -13 + s * 13 or s < 2.5 and -13 + JUMP * s - G / 2 * s * s or -13 - (s - 2.5) * 11
		pitch, roll, tail, fins = rad(62 - 74 * ease(k)), rad(55) * ease(k), 0.3 * sin(t * 5), 0.5 * ease(k * 2) - 0.2
		w.at += w.way * 12 * dt
		if at(1, 1.75) then
			spray(V(w.at.X, 0.2, w.at.Z), 26, 40, 15, 0.9, 1.3)
			foam(w.at, 3, 11, 1.8)
			Sound.play("splash", {volume = 0.8 * near, pitch = 0.7})
		elseif at(2, 3.75) then -- and down it comes
			spray(V(w.at.X, 0.2, w.at.Z), 60, 52, 34, 1.5, 1.7)
			foam(w.at, 8, 34, 3)
			foam(w.at + w.way * 5, 5, 22, 2.4)
			Sound.play("splash", {volume = 2 * near, pitch = 0.45})
			Sound.play("thunder", {volume = 0.3 * near, pitch = 1.5})
		end
		over = t > 6.2
	else
		local dive = ease((t - 15) / 4.2)
		y = -18 + 17.3 * ease(t / 4.5) + 0.35 * sin(t * 0.9) + 2.4 * sin(pi * clamp((t - 15) / 3.4, 0, 1)) - 32 * ease((t - 16.4) / 6.5)
		pitch, tail, fins = rad(-60) * dive + 0.03 * sin(t * 0.7), 0.16 * sin(t * 1.1) - 0.35 * dive, 0.12 * sin(t * 0.8)
		w.at += w.way * 7 * dt
		if t > 15.4 and t < 20 and rng:NextNumber() < dt * 24 then spray(V(w.at.X, 0.2, w.at.Z) - w.way * 9 * (1 - dive), 2, 12, 8, 0.5, 0.7) end
		if at(1, 1) then Sound.play("bubbles", {volume = 1.5 * near, pitch = 0.5}) end
		over = t > 23.5
		if t > 4 and t < 15 and far < 66 and not S.met then
			S.met = true
			if S.onWhale then S.onWhale() end
		end
	end
	local cf = CFrame.lookAlong(V(w.at.X, y, w.at.Z), w.way) * A(pitch, 0, 0) * A(0, 0, roll)
	pose(w.o, cf, tail, fins)
	if not w.jump then
		for n, time in {4.6, 4.75, 4.9, 9.8, 9.95} do
			if at(n + 1, time) then
				blow(cf)
				if n == 1 or n == 4 then Sound.play("whoosh", {volume = 1.6 * near, pitch = 0.6}) end
				if n == 1 then foam(w.at, 5, 12, 3) end
			end
		end
	end
	if over then
		w.o.m:Destroy()
		whale, nextWhale = nil, now + rng:NextNumber(55, 100)
	end
end

---------------------------------------------------------------- things that float around. Sail over them
local SORTS = { -- often: how likely. y: how deep it lies. lean: how it lies
	{name = "Bottle", often = 6, y = 0.2, high = 2.4, lean = A(rad(34), 0, rad(8))},
	{name = "Crate", often = 5, y = -0.3, high = 2.6, lean = A(rad(9), 0, rad(7))},
	{name = "Barrel", often = 5, y = 0, high = 2.6, lean = A(0, 0, rad(80)), mid = true},
	{name = "Duck", often = 4, y = -0.3, high = 4.4, lean = C(0, 0, 0)},
	{name = "Chest", often = 2, y = 0.1, high = 7.4, lean = C(0, 0, 0)},
}
local finds, nextFind, chestAt = {}, 0, 0
local function mark(f) -- a coin above it, so you see it from far away
	local letter = f.sort.name == "Bottle"
	f.sign = UI.make("BillboardGui", {Name = "Mark", Adornee = f.o.parts[1].p, Size = U(0, 0), SizeOffset = V2(0, 0.5), LightInfluence = 0, Brightness = 1.5, MaxDistance = 360, ResetOnSpawn = false}, f.o.m)
	local d = UI.box(f.sign, {AnchorPoint = V2(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = U2(1, -6, 1, -6), BackgroundColor3 = letter and UI.MIST or UI.COIN})
	UI.round(d)
	UI.edge(d, UI.INK, 2.5)
	if letter then UI.ink(d, {Text = "?", FontFace = UI.SIGN, TextSize = 20}) else UI.drop(d, 9, U2(0.5, -5, 0.5, -7), rgb(214, 156, 52)) end
end
local function float(now)
	local sum = 0
	for _, s in SORTS do sum += s.often end
	local n, sort = rng:NextNumber(0, sum), SORTS[1]
	for _, s in SORTS do
		n -= s.often
		if n <= 0 then sort = s break end
	end
	if sort.name == "Chest" then
		if now < chestAt then sort = SORTS[2] else chestAt = now + 80 end -- the server doesn't pay for them more often either
	end
	local p = spot(S.info.at, S.info.way, 0.85, 130, 250, 24)
	for _, f in finds do if p and ((f.at - p) * FLAT).Magnitude < 70 then p = nil end end
	if not p then return false end
	local f = {sort = sort, at = p, age = 0, turn = rng:NextNumber(0, 6), o = make(sort.name == "Chest" and "Raft" or sort.name, nil, sort.mid)}
	if sort.name == "Chest" then
		local c = make("Chest", nil, true)
		for _, q in c.parts do
			q.rel = C(0, 2.2, -0.7) * q.rel
			table.insert(f.o.parts, q)
		end
		c.m.Parent = f.o.m
	end
	mark(f)
	f.o.m.Parent = folder
	table.insert(finds, f)
	return true
end
local function touched(p) -- you sail over it, or you swim to it
	local i = S.info
	if i.riding and i.hull then
		local q = i.hull.CFrame:PointToObjectSpace(p)
		return abs(q.X) < i.wide / 2 + 5 and abs(q.Z) < i.long / 2 + 5
	end
	return (p - i.me).Magnitude < 8
end
local function drift(dt, now)
	local i = S.info
	if i.riding and now > nextFind and #finds < 6 then nextFind = now + (float(now) and rng:NextNumber(8, 12) or 1.5) end
	for n = #finds, 1, -1 do
		local f = finds[n]
		f.age += dt
		if f.gone then -- it hops aboard
			f.gone += dt / 0.55
			pose(f.o, C(f.at:Lerp(i.me, min(f.gone, 1) ^ 2) + UP * 9 * sin(pi * min(f.gone, 1))) * A(0, f.turn + f.gone * 7, 0) * f.sort.lean, 0, 0)
			if f.gone >= 1 then
				f.o.m:Destroy()
				table.remove(finds, n)
			end
		else
			local up, far = ease(f.age / 1.1), ((f.at - i.at) * FLAT).Magnitude
			local cf = C(f.at.X, f.sort.y + 0.22 * sin(now * 1.2 + f.turn) - 5 * (1 - up), f.at.Z)
			pose(f.o, cf * A(0.07 * sin(now * 1.1 + f.turn), f.turn + now * 0.12, 0.07 * cos(now * 0.9 + f.turn)) * f.sort.lean, 0, 0)
			local s = 32 * up * ease((far - 14) / 16)
			f.sign.Size, f.sign.StudsOffsetWorldSpace = U(s, s), V(0, f.sort.high + 0.5 * sin(now * 3 + f.turn), 0)
			if f.age > 0.6 and not f.wet then f.wet = true spray(V(f.at.X, 0.2, f.at.Z), 7, 14, 7, 0.4, 0.6) foam(f.at, 1, 4, 1.2) end
			if f.age > 1 and touched(f.at) then
				f.gone = 0
				f.sign:Destroy()
				spray(V(f.at.X, 0.2, f.at.Z), 10, 20, 9, 0.45, 0.7)
				foam(f.at, 1, 5, 1.2)
				if S.onFind then S.onFind(f.sort.name, f.at) end
			elseif far > 430 or f.age > 300 then
				f.o.m:Destroy()
				table.remove(finds, n)
			end
		end
	end
end

---------------------------------------------------------------- what's in the bottles
local LETTERS = {
	"Puddles are deeper than they look. Trust me.",
	"Honk your horn when you're far out. Sometimes something answers.",
	"The round blue holes in the sea go down. Very far down.",
	"I saw a whale yesterday. It saw me first.",
	"If you fall into the open sea, don't panic. Open your umbrella!",
	"There's a jungle in the north-east. It isn't on my map. It's on yours!",
	"Old Trenchlight still has my umbrella. Tell it I want it back.",
	"Somebody in Port Mizzle always needs fish. Look at the job board.",
	"A ray with a crown swims under the Sunken Court. I am not making this up.",
	"Help! I'm stuck on an island with nine umbrellas and no rain.",
	"To whoever finds this: you're doing great.",
	"My boat was faster than yours. Then it sank.",
	"Ring the bell on Frostbell. The whole sea can hear it.",
	"The fish under Frostbell are made of glass. Nearly.",
	"I dropped my key into the Big Bath. If a duck gives it to you, that's mine.",
	"Dolphins never win a race on purpose. They're just polite.",
	"Dance in the town square. You'll see.",
	"This bottle has been around the world twice. It was raining both times.",
}
local page, letterId = rng:NextInteger(1, #LETTERS), 0
local card = UI.make("Frame", {Name = "Letter", AnchorPoint = V2(0.5, 0), Position = U2(0.5, 0, 0, -170), Size = U(440, 112), BackgroundColor3 = rgb(253, 242, 212), BorderSizePixel = 0, Rotation = -1.5, Visible = false, ZIndex = 5}, UI.root)
UI.round(card, 10)
UI.edge(card, UI.INK, 3)
local seal = UI.box(card, {AnchorPoint = V2(0.5, 0.5), Position = U2(1, -30, 1, -6), Size = U(30, 30), BackgroundColor3 = UI.RED, ZIndex = 6})
UI.round(seal)
UI.edge(seal, rgb(150, 44, 46), 2.5)
local words = UI.ink(card, {Name = "Words", Position = U(24, 10), Size = U2(1, -48, 1, -20), TextWrapped = true, TextSize = 22, ZIndex = 6})
function S.letter()
	page = page % #LETTERS + 1
	letterId += 1
	local id = letterId
	words.Text, card.Visible = LETTERS[page], true
	UI.tween(card, 0.45, {Position = U2(0.5, 0, 0, 64)}, Enum.EasingStyle.Back)
	task.delay(7.5, function()
		if letterId ~= id then return end
		UI.tween(card, 0.4, {Position = U2(0.5, 0, 0, -170)})
		task.wait(0.45)
		if letterId == id then card.Visible = false end
	end)
end

---------------------------------------------------------------- the horn
local audio = Instance.new("Folder")
audio.Name, audio.Parent = "SeaAudio", game:GetService("SoundService")
local function part(class, props)
	local p = Instance.new(class)
	for k, v in props do p[k] = v end
	p.Parent = audio
	return p
end
local horn = part("AudioPlayer", {Name = "Horn", Asset = "rbxassetid://9119077419", Volume = 0.4}) -- Roblox's own library, like the sounds in PuddleSound
part("Wire", {SourceInstance = horn, TargetInstance = part("AudioDeviceOutput", {})})
local bar = UI.MapButton.Parent
local button = UI.puddle(bar, "HornButton", 46, U(-112, 27), {Visible = false})
UI.box(button, {Position = U(8, 20), Size = U(16, 6), BackgroundColor3 = UI.COIN})
UI.round(UI.box(button, {Position = U(21, 13), Size = U(9, 20), BackgroundColor3 = UI.COIN}), 4)
for k = -1, 1 do UI.box(button, {AnchorPoint = V2(0.5, 0.5), Position = U(37, 23 + k * 8), Size = U(7, 3), Rotation = k * 24, BackgroundColor3 = UI.INK}) end
UI.badge(button, "H").Visible = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
local honked = -9
function S.honk()
	local now, i = os.clock(), S.info
	if not button.Visible or now - honked < 1.8 then return end
	honked = now
	horn:Stop()
	horn.PlaybackSpeed = clamp(2.1 - (i.long or 16) * 0.04, 1, 1.6) -- a big boat has a deep voice
	horn.TimePosition = 0
	horn:Play()
	button.Size, button.Position = U(54, 54), U(-116, 23)
	UI.tween(button, 0.3, {Size = U(46, 46), Position = U(-112, 27)}, Enum.EasingStyle.Back)
	if #pod == 0 and (i.open or 0) > 45 then nextPod = min(nextPod, now) task.delay(1.4, function() if #pod == 0 and S.info.riding and S.info.open > 45 then call() end end) end
	if not whale and (i.open or 0) > 90 and rng:NextNumber() < 0.35 then -- something answers
		task.delay(4.2, function()
			if whale or not S.info.riding or not rise(true) then return end
			horn:Stop()
			horn.PlaybackSpeed, horn.TimePosition = 0.5, 0
			horn:Play()
		end)
	end
end
button.Activated:Connect(S.honk)
local action = Instance.new("InputAction")
action.Name = "Horn"
for name, code in {Key = Enum.KeyCode.H, Pad = Enum.KeyCode.ButtonL2} do
	local b = Instance.new("InputBinding")
	b.Name, b.KeyCode, b.Parent = name, code, action
end
action.Parent = RS:WaitForChild("PuddleInput")
action.Pressed:Connect(S.honk)

---------------------------------------------------------------- every frame
function S.build(land, deep)
	isles, holes = land, deep
	local now = os.clock()
	nextFind, nextPod, nextWhale = now + 6, now + 25, now + 40
end
local awake = false
local function clear()
	awake = false
	for _, d in pod do d.o.m:Destroy() end
	for _, f in finds do f.o.m:Destroy() end
	if whale then whale.o.m:Destroy() end
	table.clear(pod)
	table.clear(finds)
	whale = nil
end
-- info: on = you're at home under the open sky, riding, hull, speed, wide and long of your boat, me = where your body is, look = where the camera looks
function S.update(dt, now)
	local i = S.info
	local sail = i.riding and i.on and i.hull ~= nil
	button.Visible = sail and UI.MapButton.Visible
	wash(dt)
	if not i.on then
		if awake then clear() end
		return
	end
	awake = true
	i.look = (i.look * FLAT + V(1e-4, 0, 0)).Unit
	i.way = sail and (i.hull.CFrame.LookVector * FLAT + V(1e-4, 0, 0)).Unit or i.look
	i.at = sail and i.hull.Position or i.me
	i.open = open(i.at)
	swim(dt, now)
	roam(dt, now)
	drift(dt, now)
end
function S.count() return {dolphins = #pod, finds = #finds, whale = whale and (whale.jump and "jumps" or "breathes")} end
return S
