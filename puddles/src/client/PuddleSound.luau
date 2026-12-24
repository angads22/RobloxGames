-- Every sound in the game. All from the Pro Sound Effects library on Roblox (free to use inside Roblox).
-- Each entry: takes = {{id, start, stop, volume}, ...}, gap = seconds before it may play again, copies = how many at once, vary = random pitch
local S = {}
local SoundService = game:GetService("SoundService")
local BANK = {
	dive = {takes = {{9120585530, 0.2, 2.7, 3.2}, {9120585252, 0.14, 3.6, 0.8}, {9120585562, 0.3, 3.6, 2.6}, {9120585539, 0.4, 4.4, 4}}, gap = 0.2, copies = 1, vary = 0.05},
	splash = {takes = {{9117823374, 0.1, 1.1, 1.1}, {9117940443, 0.04, 0.9, 1.9}}, gap = 0.12, copies = 2, vary = 0.09},
	stroke = {takes = {{9120609652, 0.42, 1.1, 0.55}, {9117940443, 0.06, 0.66, 0.8}, {9117823374, 0.62, 1.2, 0.4}}, gap = 0.25, copies = 1, vary = 0.12},
	bubbles = {takes = {{9120310416, 0.05, 0.57, 0.7}, {9120310477, 0.04, 0.6, 1}, {9125409791, 0.06, 0.7, 1}, {9125409840, 0.02, 1.45, 3}}, gap = 0.1, copies = 2, vary = 0.15},
	pop = {takes = {{9117848644, 0.145, 0.36, 0.55}}, gap = 0.02, copies = 6, vary = 0.02},
	click = {takes = {{9117848644, 0.145, 0.3, 0.32}}, gap = 0.03, copies = 2, vary = 0.04, speed = 1.7, dry = true},
	whoosh = {takes = {{9114159981, 0.12, 0.8, 0.42}}, gap = 0.1, copies = 2, vary = 0.08, speed = 1.35},
	flap = {takes = {{9114159981, 0.34, 0.8, 0.6}}, gap = 0.1, copies = 1, vary = 0.06, speed = 1.9},
	reel = {takes = {{9114452629, 0.33, 0.75, 0.5}, {9114452629, 0.55, 1.2, 0.5}}, gap = 0.1, copies = 1, vary = 0.07},
	creak = {takes = {{9125405388, 0.56, 1.15, 0.6}, {9125405388, 1.3, 1.9, 0.7}}, gap = 0.4, copies = 1, vary = 0.1},
	coins = {takes = {{9113849162, 0.36, 0.8, 6}, {9113849162, 1.18, 1.49, 6}}, gap = 0.05, copies = 3, vary = 0.08, speed = 1.15, dry = true},
	sparkle = {takes = {{9116163465, 0.02, 1.9, 9}}, gap = 0.2, copies = 1, vary = 0.03, speed = 1.2, dry = true},
	bell = {takes = {{9119642861, 0.02, 3.2, 10}}, gap = 0.3, copies = 1, vary = 0, dry = true},
	step = {takes = {{9118685591, 0, 0.26, 5}, {9118685591, 0.28, 0.58, 5}}, gap = 0.12, copies = 2, vary = 0.12},
	plank = {takes = {{9120856985, 0.02, 0.3, 0.9}}, gap = 0.12, copies = 2, vary = 0.12, speed = 0.85},
	bonk = {takes = {{9120856985, 0.02, 0.5, 2.6}}, gap = 0.3, copies = 1, vary = 0.06, speed = 0.6},
	frog = {takes = {{9113857965, 0.24, 0.8, 0.5}, {9113857727, 0.3, 0.66, 0.5}, {9113858402, 0.48, 1, 0.32}, {9113859532, 0.36, 1.05, 0.6}, {9113859538, 0.7, 1.25, 1}}, gap = 0.35, copies = 1, vary = 0.1, speed = 1.35, dry = true},
	thunder = {takes = {{9113169432, 0.3, 6.7, 1.5}}, gap = 6, copies = 1, vary = 0.1, speed = 0.7},
}
-- things that keep playing; you set how loud from the game
local LOOPS = {
	sea = {9112829678, 5}, rain = {9112852671, 8}, gulls = {9112870863, 2.6}, deep = {9116389698, 0.16},
	wash = {9112871350, 0.6}, engine = {9112750624, 1.3},
}

local home = Instance.new("Folder")
home.Name, home.Parent = "PuddleAudio", SoundService
local function make(class, props)
	local i = Instance.new(class)
	for k, v in props or {} do i[k] = v end
	i.Parent = home
	return i
end
local function wire(a, b) make("Wire", {SourceInstance = a, TargetInstance = b}) end
local out = make("AudioDeviceOutput")
local muffle = make("AudioFilter", {FilterType = Enum.AudioFilterType.Lowpass12dB, Frequency = 20000, Q = 0.707})
local wet, dry = make("AudioFader", {Volume = 1}), make("AudioFader", {Volume = 0.9})
wire(wet, muffle) wire(muffle, out) wire(dry, out)

local function player(id, bus)
	local p = make("AudioPlayer", {Asset = "rbxassetid://" .. id})
	wire(p, bus)
	return p
end
for _, e in BANK do
	e.last, e.at = 0, 0
	for _, t in e.takes do
		t.pool, t.n = {}, 0
		for c = 1, e.copies do t.pool[c] = player(t[1], e.dry and dry or wet) end
	end
end
local rng = Random.new()
-- f(name, how) hears of every sound just before it starts. If it answers with a number, the sound waits that many seconds (2 at most): lightning first, then thunder
local ears, start = {}
function S.listen(f) table.insert(ears, f) end
-- how: {pitch = 1, volume = 1, note = semitones}
function S.play(name, how)
	local e, now = BANK[name], os.clock()
	if not e or now - e.at < e.gap then return end
	e.at = now
	local hold = 0
	for _, f in ears do
		local ok, s = pcall(f, name, how)
		if ok and type(s) == "number" and s > hold then hold = math.min(s, 2) end
	end
	if hold > 0 then task.delay(hold, start, e, how) else start(e, how) end
end
function start(e, how)
	local i = rng:NextInteger(1, #e.takes)
	if i == e.last and #e.takes > 1 then i = i % #e.takes + 1 end -- never the same take twice in a row
	e.last = i
	local t = e.takes[i]
	t.n = t.n % #t.pool + 1
	local p = t.pool[t.n]
	how = how or {}
	p.PlaybackSpeed = (e.speed or 1) * (how.pitch or 1) * 2 ^ ((how.note or 0) / 12) * (how.note and 1 or rng:NextNumber(1 - e.vary, 1 + e.vary))
	p.Volume = math.clamp(t[4] * (how.volume or 1), 0, 10)
	p.PlaybackRegion = NumberRange.new(t[2], t[3])
	p.TimePosition = t[2]
	p:Play()
end
-- a little run of notes: S.tune({0, 4, 7, 12}, 0.08)
function S.tune(notes, pace, volume)
	for k, n in notes do task.delay((k - 1) * (pace or 0.08), S.play, "pop", {note = n, volume = (volume or 1) * (0.8 + 0.06 * k)}) end
end
-- step k of a scale that always sounds good going up
local SCALE = {0, 2, 4, 7, 9}
function S.scale(k) k -= 1 return SCALE[k % 5 + 1] + 12 * (k // 5) end

local loops = {}
function S.loop(name, level, pitch)
	local l = loops[name]
	if not l then
		if level <= 0 then return end
		l = {p = player(LOOPS[name][1], (name == "deep") and dry or wet), v = 0, goal = 0, pitch = 1}
		l.p.Looping, l.p.Volume = true, 0
		loops[name] = l
	end
	l.goal = level * LOOPS[name][2]
	if pitch then l.p.PlaybackSpeed = pitch end
end
local clear, goal = 20000, 20000
function S.underwater(on) goal = on and 900 or 20000 end
function S.update(dt)
	for _, l in loops do
		l.v += (l.goal - l.v) * math.min(1, dt * 2.5)
		l.p.Volume = math.clamp(l.v, 0, 10)
		if l.v > 0.004 and not l.p.IsPlaying then l.p:Play() elseif l.v <= 0.004 and l.goal == 0 and l.p.IsPlaying then l.p:Stop() end
	end
	if math.abs(clear - goal) > 5 then
		clear *= (goal / clear) ^ math.min(1, dt * 7)
		muffle.Frequency = clear
	end
end
return S
