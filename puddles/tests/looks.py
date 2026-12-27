# tests PuddleLooks (storm light, lightning, rainbow, glitter, rings, motes) and the listening part of PuddleSound, with the weather run like PuddleCore runs it. About 20 seconds
import run
from transpile import convert
from lupa import lua54

WORLD=r'''
-- a sun, one round island in an endless sea, and pickier versions of what the stand-in takes too lightly
local V = Vector3.new
SUN, SEA, ISLE, CASTS = V(0.45, 0.72, 0.53).Unit, true, 70, {sea = 0, foot = 0}
local flat = V(0, 1, 0)
METHODS({
	GetSunDirection = function() return SUN end,
	Play = function(s) NOTE(s, "Play", os.clock()) end, Stop = function() end,
	Raycast = function(_, o, d, params)
		assert(typeof(o) == "Vector3" and typeof(d) == "Vector3" and params, "odd raycast")
		local mine = params.FilterType == Enum.RaycastFilterType.Exclude
		CASTS[mine and "foot" or "sea"] = CASTS[mine and "foot" or "sea"] + 1
		if not mine then assert(#params.FilterDescendantsInstances == 1 and params.FilterDescendantsInstances[1] == workspace.Terrain and params.IgnoreWater == false, "this ray should only look for water") end
		local land = mine and o.X * o.X + o.Z * o.Z < ISLE * ISLE
		local y = land and 5 or SEA and 0 or -40
		if o.Y > y and o.Y + d.Y < y then return {Position = V(o.X, y, o.Z), Normal = SLOPE or flat, Material = (land or not SEA) and Enum.Material.Sand or Enum.Material.Water, Instance = workspace.Terrain, Distance = o.Y - y} end
	end,
	BulkMoveTo = function(_, list, frames, mode)
		if BREAK then error("made to break") end
		assert(#list == #frames, "BulkMoveTo: lists of different length") assert(mode == Enum.BulkMoveMode.FireCFrameChanged)
		local seen = {}
		for i, p in ipairs(list) do
			assert(p:IsA("BasePart") and p.Parent, "BulkMoveTo: not a part in the world") assert(not seen[p], "moved twice: " .. p.Name) seen[p] = true
			SOUND_CF(frames[i], p.Name)
			p._p.CFrame = frames[i]
			MOVES = MOVES + 1
		end
	end,
})
function SOUND_CF(cf, name) for _, v in ipairs({cf:GetComponents()}) do if v ~= v or math.abs(v) > 1e5 then error("bad CFrame for " .. name .. ": " .. tostring(cf.p)) end end end
NumberSequenceKeypoint = {new = function(t, v) assert(t == t and v == v and v >= 0 and v <= 1, "odd keypoint " .. tostring(t) .. " " .. tostring(v)) return {Time = t, Value = v} end}
NumberSequence = {new = function(k)
	if type(k) == "number" then return {Keypoints = {{Time = 0, Value = k}, {Time = 1, Value = k}}} end
	assert(#k >= 2 and #k <= 20 and k[1].Time == 0 and k[#k].Time == 1, "odd sequence") for i = 2, #k do assert(k[i].Time >= k[i - 1].Time, "sequence out of order") end
	return {Keypoints = k}
end}
-- every write is counted, checked, and must go to something that belongs to PuddleLooks or PuddleSound
WRITES, MOVES, LOG, STRANGER, RANGE = 0, 0, {}, {}, {Transparency = {0, 1}, Brightness = {-1, 1}, Contrast = {-1, 1}, Saturation = {-1, 1}, Intensity = {0, 1}, Radius = {0, 9}, InnerRadius = {0, 9}}
function NOTE(s, k, v) LOG[#LOG + 1] = {s, k, v} end
local IM = getmetatable(Instance.new("Folder"))
local set, busy = IM.__newindex, false
local function ours(i) while i do if i.Name == "PuddleLooks" or i.Name == "PuddleAudio" or i.Name:match("^Puddle%a+$") and i.Parent == game:GetService("Lighting") then return true end i = i.Parent end end
IM.__newindex = function(s, k, v)
	if WATCH and k:sub(1, 1) ~= "_" then
		WRITES = WRITES + 1
		local r = RANGE[k]
		if type(v) == "number" and (v ~= v or math.abs(v) == math.huge or r and (v < r[1] or v > r[2])) then error("bad value for " .. k .. " of " .. s.Name .. ": " .. tostring(v), 2) end
		if k == "CFrame" then SOUND_CF(v, s.Name) end
		if k ~= "Parent" and k ~= "Name" and s.Parent and not ours(s) then STRANGER[#STRANGER + 1] = s.Name .. "." .. k end
		if s._c == "AudioPlayer" then NOTE(s, k, v) end
	end
	set(s, k, v)
end
-- what the place has in Lighting already
local Lighting = game:GetService("Lighting")
for _, e in ipairs({{"Atmosphere", "Atmosphere"}, {"Sky", "Sky"}, {"ColorCorrectionEffect", "Grade"}, {"DepthOfFieldEffect", "DepthOfField"}}) do Instance.new(e[1], Lighting).Name = e[2] end

-- loading a script the way the game does, as often as you like
local scripts = PLAYER.PlayerScripts
STUB = setmetatable({}, {__index = function(t, k) local f = function() end rawset(t, k, f) return f end})
function PUT(name) local m = scripts:FindFirstChild(name) if not m then m = Instance.new("ModuleScript") m.Name = name m.Parent = scripts end return m end
local cache = {}
function LOAD(name) -- a fresh one
	local m = PUT(name)
	WATCH = true
	local r = assert(load(SRC[name], "=" .. name, "t", setmetatable({script = m}, {__index = _G})))()
	cache[m] = r
	return r
end
function USE(name, r) cache[PUT(name)] = r end
function USE_AT(m, name) cache[m] = assert(load(SRC[name], "=" .. name))() end -- a module that lives somewhere else
function require(m) local r = cache[m] if r == "broken" then error("this one doesn't load") end if r then return r end return LOAD(m.Name) end
WARNED = {}
warn = function(s) WARNED[#WARNED + 1] = tostring(s) end

-- PuddleWind's side: a small copy of how it calls us
function HOOK(L)
	local w = {on = L}
	function w.update(...)
		if not w.on then return end
		local ok, err = pcall(w.on.update, ...)
		if not ok then warn("PuddleLooks stopped: " .. tostring(err)) if type(w.on.off) == "function" then pcall(w.on.off) end w.on = nil end
	end
	return w
end
-- PuddleCore's side: rain, dry break, thunder and the call every render frame, word for word where it matters
EYE, SUNK, POCKET, LOOK = V(-34, 12, 48), false, false, V(0, -0.2, -1).Unit
function GAME(L, Sound, rain0)
	local g = {rain = rain0 or 90, dry = 0, thunder = 0, wind = HOOK(L)}
	local rng, thunderAt = Random.new(3), os.clock() + 20
	function g.wet() return g.rain > 0 and math.clamp(g.rain / 40, 0.25, 1) or 0 end
	g.a = RUN.PreSimulation:Connect(function(dt)
		if g.off then return end
		local now = os.clock()
		dt = math.min(dt, 0.05)
		if g.stop then return end
		if g.rain > 0 then
			g.rain = math.max(0, g.rain - dt)
			if now > thunderAt then thunderAt = now + rng:NextNumber(26, 60) g.thunder = g.thunder + 1 Sound.play("thunder", {volume = rng:NextNumber(0.4, 1)}) end
			if g.rain == 0 then g.dry = 8 end
		else
			g.dry = g.dry - dt
			if g.dry <= 0 then g.rain = 90 thunderAt = now + 0.4 end
		end
	end)
	g.b = RUN.RenderStepped:Connect(function(dt)
		if g.off then return end
		workspace.CurrentCamera._p.CFrame = CFrame.lookAlong(EYE, LOOK)
		WRITES, MOVES = 0, 0
		g.wind.update(math.min(dt, 0.05), os.clock(), g.wet(), SUNK, EYE, POCKET)
		g.writes, g.moves = WRITES, MOVES
		if g.each then g.each(os.clock(), g) end
	end)
	function g.quit() g.off = true g.a:Disconnect() g.b:Disconnect() if g.wind.on then g.wind.on.off() end end
	return g
end

-- what you'd see right now, by kind
function SEEN()
	local s = {n = 0}
	local f = workspace:FindFirstChild("PuddleLooks")
	for _, i in ipairs(f and f:GetDescendants() or {}) do
		local on = i:IsA("BasePart") and i.Transparency < 0.995 and i.CFrame.p.Y < 4000 or i._c == "Beam" and i.Enabled or i._c == "CylinderHandleAdornment" and i.Visible
		if on then local k = i.Name:gsub("%d+$", "") s[k] = (s[k] or 0) + 1 s.n = s.n + 1 end
	end
	return s
end
function ALL(name) local o = {} for _, i in ipairs(workspace.PuddleLooks:GetDescendants()) do if i.Name:gsub("%d+$", "") == name then o[#o + 1] = i end end return o end
function TONE() return Lighting.PuddleTone end
function BOW() local b, C = ALL("Line")[1], Looks.CFG.rainbow return b.Enabled and (1 - b.Transparency.Keypoints[5].Value ^ C.deep) / (1 - C.clear) or 0 end -- 0 to 1
function BODYGUY(at) local c = Instance.new("Model") c.Name = "Tester" local r = Instance.new("Part") r.Name = "HumanoidRootPart" r.CFrame = CFrame.new(at) r.Parent = c c.Parent = workspace PLAYER._p.Character = c return c end
PASS, FAILS = 0, 0
function check(what, a, b) if a == b then PASS = PASS + 1 else FAILS = FAILS + 1 print("  WRONG  " .. what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b)) end end
function near(what, a, b, by) if type(a) == "number" and math.abs(a - b) <= by then PASS = PASS + 1 else FAILS = FAILS + 1 print("  WRONG  " .. what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b) .. " give or take " .. by) end end
function within(what, a, lo, hi) if type(a) == "number" and a >= lo and a <= hi then PASS = PASS + 1 else FAILS = FAILS + 1 print("  WRONG  " .. what .. ": got " .. tostring(a) .. ", wanted " .. lo .. " to " .. hi) end end
'''
def start():
    L=lua54.LuaRuntime(unpack_returned_tuples=True)
    for f in ('roblox','uimock'): L.execute(run.here(f+'.lua'))
    L.globals().SRC=L.table_from({n:convert(run.read(n)) for n in ('PuddleLooks','PuddleSound','JungleMap')})
    L.execute(WORLD)
    return L

P=W=0
def t(title,code,**given):
    global P,W
    print('*',title)
    L=start()
    for k,v in given.items(): L.globals()[k]=v
    try: L.execute(HELP+code+'\nif G then G.off = true end check("errors", table.concat(ERRORS, " | "), "") check("things touched that are not ours", table.concat(STRANGER, " "), "")')
    except Exception as e: W+=1; print('  BROKEN',str(e)[:600])
    P+=L.eval('PASS'); W+=L.eval('FAILS')
    return L
HELP=r'''
local V, sin, cos, abs, max, min, sqrt = Vector3.new, math.sin, math.cos, math.abs, math.max, math.min, math.sqrt
local Lighting = game:GetService("Lighting")
local function fresh(rain) Sound = LOAD("PuddleSound") Looks = LOAD("PuddleLooks") G = GAME(Looks, Sound, rain or 90) end
local function hold(rain) fresh(rain) G.stop = true end -- the weather stands still
local function eased(what, b, c, s, red, green, blue, by)
	local e = TONE()
	near(what .. ", brightness", e.Brightness, b, 0.0015 + (by or 0)) near(what .. ", contrast", e.Contrast, c, 0.003 + (by or 0)) near(what .. ", colour", e.Saturation, s, 0.005 + (by or 0))
	near(what .. ", red", e.TintColor.R * 255, red, 1.1 + 255 * (by or 0)) near(what .. ", green", e.TintColor.G * 255, green, 1.1 + 255 * (by or 0)) near(what .. ", blue", e.TintColor.B * 255, blue, 1.1 + 255 * (by or 0))
end
local function lights() local n = 0 for _, e in ipairs(Lighting:GetChildren()) do if e.Name:match("^Puddle") then n = n + 1 end end return n end
'''

# the weather goes round twice, like in the game. The same picture at any frame rate
CYCLE=r'''
fresh(90)
SERIES = {}
local C, nextAt, dry, bowDry, bowEnd, bowWet, downpour, most = Looks.CFG, 1, 0, 0, 1, 0, 0, 0
G.each = function(now, g)
	local e, wet, s = TONE(), g.wet(), SEEN()
	most = max(most, s.n)
	if Looks.flash < 0 or Looks.flash > 1 or e.Brightness > C.tone.bright[1] + C.lightning.glare * Looks.flash + 0.001 then error("too bright") end
	if s.Mote or s.Ring then error("shouldn't be here") end
	downpour = wet == 1 and downpour + DT or 0
	dry = wet == 0 and dry + DT or 0
	if downpour > 4 then bowWet = max(bowWet, BOW()) if s.Line or s.Glint then error("sun in the downpour") end end
	if dry > 4 then bowDry = max(bowDry, 1 - BOW()) end
	if g.rain > 0 and g.rain < 1 then bowEnd = min(bowEnd, BOW()) end
	if now >= nextAt - 1e-6 then nextAt = nextAt + 1 for _, v in ipairs({e.Brightness - C.lightning.glare * Looks.flash, e.Contrast, e.Saturation, e.TintColor.R, e.TintColor.G, e.TintColor.B, Lighting.PuddleRays.Intensity, BOW()}) do SERIES[#SERIES + 1] = v end end
end
STEP(196, DT)
check("still going", G.wind.on, Looks) check("nothing to complain about", #WARNED, 0)
near("rainbow in the downpour", bowWet, 0, 0) near("rainbow in the dry, away from full", bowDry, 0, 0.03) within("rainbow just before it stops raining", bowEnd, 0.3, 0.6)
within("thunder", G.thunder, 3, 12)
check("effects in Lighting", lights(), 3) check("bolt", #ALL("Bolt"), 9) check("bow", #ALL("Bow"), 1) check("lines", #ALL("Line"), 24) check("glints", #ALL("Glint"), 26) check("rings", #ALL("Ring"), 8) check("motes", #ALL("Mote"), 28)
within("things you see at once", most, 20, 60)
'''
runs={}
for fps in (60,20,144):
    L=t('two storms and the sun in between, %d frames a second'%fps,CYCLE,DT=1/fps)
    runs[fps]=list(L.eval('SERIES').values())
for fps in (20,144):
    a,b=runs[60],runs[fps]
    for i,(what,by) in enumerate((('brightness',.004),('contrast',.006),('colour',.02),('red',.012),('green',.012),('blue',.012),('rays',.006),('rainbow',.08))):
        d=max(abs(x-y) for x,y in zip(a[i::8],b[i::8]))
        if len(a)==len(b) and d<=by: P+=1
        else: W+=1; print('  WRONG  %s at %d frames a second: %.4f away from 60, and %d against %d looks'%(what,fps,d,len(b),len(a)))

t('grey in the rain, warm when it clears, itself again under water',r'''
hold(60) STEP(6) eased("downpour", -0.035, 0.08, -0.14, 214, 226, 242)
within("no rays", Lighting.PuddleRays.Intensity, 0, 0.001)
SUNK = true STEP(0.4) near("quickly neutral", TONE().Saturation, 0, 0.012)
local lo, hi, warm, cold = 9, -9, 9, 9
G.each = function() local e = TONE() lo, hi = min(lo, e.Brightness), max(hi, e.Brightness) warm, cold = min(warm, e.TintColor.R), min(cold, e.TintColor.B) end
EYE = V(-34, -6, 48) STEP(6) eased("under water", 0, 0, 0, 255, 255, 255, 0.02)
within("light through the water, down", lo, -0.01, -0.002) within("light through the water, up", hi, 0.002, 0.01) within("tint", min(warm, cold), 0.98, 0.999)
EYE = V(-34, -90, 48) lo, hi = 9, -9 STEP(4) near("still in the deep", hi - lo, 0, 0.0001)
EYE, SUNK, G.each = V(-34, 12, 48), false, nil STEP(0.7) eased("and up again", -0.035, 0.08, -0.14, 214, 226, 242)
G.rain = 0 STEP(6) eased("dry", 0, 0.03, 0.06, 255, 247, 236) near("rays", Lighting.PuddleRays.Intensity, 0.06, 0.001) near("half way", BOW(), 1, 0.001)
G.rain = 16 STEP(6) within("easing off", TONE().Saturation, -0.06, 0.02)''')

t('another world has its own weather',r'''
BODYGUY(V(0, 8, 0))
for _, rain in ipairs({60, 0}) do
	if G then G.quit() end
	SUNK, EYE = false, V(-34, 12, 48)
	hold(rain) STEP(6)
	local b, c, r = TONE().Brightness, TONE().Contrast, Lighting.PuddleRays.Intensity
	local here = SEEN().n
	SUNK, EYE = true, V(-1500, 3004, -6000) STEP(1 / 60)
	check("nothing there, from the first frame", SEEN().n, 0)
	G.each = function() if SEEN().n > 0 or Looks.flash > 0 then error("something shows in another world") end end
	STEP(0.6) eased("neutral", 0, 0, 0, 255, 255, 255) near("no rays", Lighting.PuddleRays.Intensity, 0, 0)
	check("thunder isn't held back", Looks.sound("thunder", {volume = 1}), nil) check("nor steps", Looks.sound("step", {volume = 1}), nil)
	STEP(8) eased("still neutral", 0, 0, 0, 255, 255, 255)
	POCKET = true STEP(1) POCKET = false
	G.each = nil SUNK, EYE = false, V(-34, 12, 48) STEP(1.5)
	near("back home, brightness", TONE().Brightness, b, 0.001) near("contrast", TONE().Contrast, c, 0.002) near("rays", Lighting.PuddleRays.Intensity, r, 0.001)
	if rain == 0 then check("the rainbow is back", SEEN().Line, 24) within("and the glitter", SEEN().Glint, 3, 26) else check("a storm again", SEEN().n, here) within("and lightning", Looks.sound("thunder"), 0.6, 1.2) end
end''')

t('on the jungle: no storm, no sun effects, but no water either',r'''
BODYGUY(V(0, 8, 0))
hold(60) STEP(6) SUNK, EYE = true, V(900, 14, 300) STEP(3)
local lo, hi = 9, -9
G.each = function() local e = TONE() lo, hi = min(lo, e.Brightness), max(hi, e.Brightness) if SEEN().n > 0 then error("something shows on the jungle") end end
STEP(6) eased("neutral", 0, 0, 0, 255, 255, 255) near("the light doesn't wobble", hi - lo, 0, 0) near("no rays", Lighting.PuddleRays.Intensity, 0, 0)
G.each = nil EYE = V(900, -3, 300) STEP(1) within("dust in the water at its beach", SEEN().Mote, 4, 28) EYE = V(900, 14, 300) STEP(1 / 60) check("none in the air", SEEN().Mote, nil)
G.quit() SUNK, EYE = true, V(1312, 20, -1323) -- over a lake up there. Its water is 12 studs above the sea
local m = Instance.new("ModuleScript") m.Name = "JungleMap" m.Parent = game:GetService("ReplicatedStorage") USE_AT(m, "JungleMap")
hold(60) STEP(2) check("none over a lake", SEEN().Mote, nil) EYE = V(1312, 6, -1323) STEP(1) within("dust in the lake", SEEN().Mote, 4, 28) EYE = V(1312, 13, -1323) STEP(1 / 60) check("none when you come up", SEEN().Mote, nil)''')

t('lightning, then thunder',r'''
hold(60) STEP(5)
local C, calm, arms = Looks.CFG.lightning, TONE().Brightness, 0
for v = 1, 40 do
	local vol = 0.4 + 0.6 * (v % 7) / 6
	LOOK = V(sin(v), (v % 5 - 2) * 0.4, cos(v)).Unit EYE = V(v * 40 - 800, 6 + v, 300) STEP(1.2)
	local t0, wait = os.clock(), Looks.sound("thunder", {volume = vol})
	within("seconds between them", wait, 450 / 700, 800 / 700)
	local top, tone, flash, shown, line = 0, 0, {}, {}, {}
	for f = 1, 66 do
		STEP(1 / 60)
		flash[f], shown[f] = Looks.flash, SEEN().Bolt or 0
		top, tone = max(top, Looks.flash), max(tone, TONE().Brightness - calm)
		if f == 2 then for i, p in ipairs(ALL("Bolt")) do if p.CFrame.p.Y < 4000 then
			local half = p.CFrame.LookVector * (p.Size.Z - p.Size.X * 0.7) / 2
			line[i] = {a = p.CFrame.p - half, b = p.CFrame.p + half, thick = p.Size.X, clear = p.Transparency}
		end end end
		if f == 12 then for i, p in ipairs(ALL("Bolt")) do if line[i] and p.Transparency <= line[i].clear then check("fainter the second time", p.Transparency, "more than " .. line[i].clear) end end end
	end
	within("how bright", top, vol * 0.6, vol) within("and on the screen", tone, 0.22 * vol * 0.6, 0.22 * vol + 0.001)
	local beats, last = 0, 0 for f = 2, 65 do if flash[f] > flash[f - 1] and flash[f] >= flash[f + 1] and flash[f] > 0.1 * vol then beats = beats + 1 end if flash[f] > 0.01 then last = f end end
	check("pulses", beats, 2) within("over after, frames", last, 10, 30) check("dark again", flash[61], 0) near("tone as before", TONE().Brightness, calm, 0.0011)
	local on = "" for f = 1, 30 do on = on .. (shown[f] > 0 and "x" or ".") end check("there, gone, there, gone", on, "xxxxxxx...xxxxx...............")
	-- the shape: one chain from the clouds to the sea
	local n = #line within("pieces", n, 7, 9)
	local chain = 1 while line[chain + 1] and (line[chain + 1].a - line[chain].b).Magnitude < 0.01 do chain = chain + 1 end
	if chain < n then arms = arms + 1 check("the chain before the arm", chain, 7) near("the arm starts on it", (line[8].a - line[3].b).Magnitude, 0, 0.01) near("and goes on", (line[9].a - line[8].b).Magnitude, 0, 0.01) else within("the chain", chain, 8, 9) end
	near("from the clouds", line[1].a.Y, 230, 0.01) near("to the sea", line[chain].b.Y, 0, 0.01)
	local way = V(line[chain].b.X - EYE.X, 0, line[chain].b.Z - EYE.Z)
	near("as far as the thunder says", way.Magnitude, wait * 700, 0.1) within("where you look", way.Unit:Dot(V(LOOK.X, 0, LOOK.Z).Unit), cos(math.rad(70.01)), 1)
	for i = 1, chain do within("thickness", line[i].thick, 3, 5) within("goes down", line[i].a.Y - line[i].b.Y, 5, 60) end
	if chain == 9 or v % 13 == 0 then for i = 3, chain do check("solid", line[i].clear, 0) end end
end
within("some have an arm", arms, 10, 38)
-- looking straight up is fine too
LOOK = V(0, 1, 0) STEP(1.2) within("straight up", Looks.sound("thunder"), 0.64, 1.15) STEP(1.2)
-- under water: a third of it, no bolt, no waiting
SUNK = true EYE = V(0, -10, 0) STEP(1.2) check("thunder at once", Looks.sound("thunder", {volume = 0.9}), 0)
local top = 0 for _ = 1, 40 do STEP(1 / 60) top = max(top, Looks.flash) check("no bolt", SEEN().Bolt, nil) end within("a third as bright", top, 0.2, 0.3)''')

t('never more than a calm flicker, whatever the game asks for',r'''
hold(60) STEP(5)
local calm, at, was, before, top = TONE().Brightness, {}, 0, 0, 0
for f = 1, 600 do
	Looks.sound("thunder", {volume = f % 3 == 0 and 50 or 1}) STEP(1 / 60)
	top = max(top, TONE().Brightness - calm)
	if was > before and was >= Looks.flash and was > 0.05 then at[#at + 1] = os.clock() end
	before, was = was, Looks.flash
end
within("pulses in ten seconds", #at, 15, 21) within("brightest", top, 0.15, 0.221)
for i = 4, #at do within("three pulses take", at[i] - at[i - 1] + at[i - 1] - at[i - 3], 1, 9) end''')

t('a splashing whale is no thunder',r'''
hold(0) STEP(5) check("it doesn't wait", Looks.sound("thunder", {volume = 0.3, pitch = 1.5}), nil) for _ = 1, 30 do STEP(1 / 60) check("no light", Looks.flash, 0) check("no bolt", SEEN().Bolt, nil) end
within("the next thunder has one", Looks.sound("thunder", {volume = 1}), 0.6, 1.2)''')

t('the thunder you hear waits for the light',r'''
hold(60) STEP(7) LOG = {}
local t0 = os.clock() Sound.play("thunder", {volume = 1}) check("nothing yet", #LOG, 0) STEP(1 / 60) within("light first", Looks.flash, 0.2, 1) check("nothing yet", #LOG, 0) STEP(1.3)
check("then thunder", #LOG, 5) check("it plays", LOG[5][2], "Play") within("after", LOG[5][3] - t0, 0.64, 1.17)
SUNK = true STEP(7) LOG = {} t0 = os.clock() Sound.play("thunder", {volume = 1}) check("at once under water", #LOG, 5)
SUNK, EYE = true, V(100, 3000, -6000) STEP(7) LOG = {} Sound.play("thunder", {volume = 1}) check("at once in another world", #LOG, 5) STEP(1 / 60) check("and no light", Looks.flash, 0)''')

t('the rainbow',r'''
SUN = V(0.45, 0.72, 0.53).Unit
hold(0) STEP(5)
local flat = V(SUN.X, 0, SUN.Z).Unit
local worst, last = 0, 1e9
local function look(what)
	local hub, eyes = ALL("Bow")[1], V(EYE.X, 0, EYE.Z)
	near(what .. ": centre", (hub.CFrame.p - (eyes - flat * 620 + V(0, -54, 0))).Magnitude, 0, 0.1)
	near(what .. ": upright", hub.CFrame.UpVector.Y, 1, 1e-6) near(what .. ": away from the sun", hub.CFrame.LookVector:Dot(flat), -1, 1e-6)
end
look("here")
local lines, C = ALL("Line"), Looks.CFG.rainbow
check("lines", #lines, 24) check("invisible part", ALL("Bow")[1].Transparency, 1)
local step = 300 * C.width / (#lines + C.deep - 1)
for i, b in ipairs(lines) do
	local hub, a0, a1 = b.Parent.CFrame, b.Attachment0, b.Attachment1
	check("handles on the same part", a0.Parent == b.Parent and a1.Parent == b.Parent, true)
	local w0, w1 = hub * a0.CFrame, hub * a1.CFrame
	local r = (w1.p - w0.p).Magnitude / 2
	local p1, p2 = w0.p + w0.RightVector * b.CurveSize0, w1.p - w1.RightVector * b.CurveSize1
	local top = -1e9
	for k = 0, 400 do
		local u = k / 400 local q = w0.p * (1 - u) ^ 3 + p1 * (3 * u * (1 - u) ^ 2) + p2 * (3 * u * u * (1 - u)) + w1.p * u ^ 3
		worst = max(worst, abs((q - hub.p).Magnitude / r - 1)) top = max(top, q.Y - hub.p.Y)
		if q.Y < hub.p.Y - 1e-6 or abs((q - hub.p):Dot(hub.LookVector)) > 1e-6 then error("the arch is crooked") end
	end
	near("as high as it is wide", top / r, 1, 0.001) near("width", b.Width0, step * C.deep, 0.001) check("same width", b.Width1, b.Width0)
	if i > 1 then near("one step further in", last - r, step, 0.001) check("the outer one lies in front", b.ZOffset < lines[i - 1].ZOffset, true) end last = r
	check("faces you", b.FaceCamera, true) check("own light", b.LightInfluence, 0) check("covers the sky, adds no light to it", b.LightEmission, 0) check("no picture on it", b.Texture, nil)
	local keys, best = b.Transparency.Keypoints, 1 for k, q in ipairs(keys) do best = min(best, q.Value) near("the same both ways", q.Value, keys[#keys + 1 - k].Value, 1e-9) end
	check("clear at one foot", keys[1].Value, 1) check("and the other", keys[#keys].Value, 1) near("strongest on top", keys[(#keys + 1) / 2].Value, best, 1e-9) near("all together", best ^ C.deep, C.clear, 1e-6)
end
near("the outside edge", (lines[1].Attachment1.CFrame.p.X + lines[1].Width0 / 2), 300, 0.001) near("the inside edge", (last - lines[#lines].Width0 / 2), 300 * (1 - C.width), 0.001)
print(("   at most %.2f percent away from a half circle"):format(worst * 100)) within("a half circle", worst, 0, 0.03)
within("its top, degrees up", math.deg(math.atan((300 - 54 - EYE.Y) / 620)), 15, 30)
-- what you really see, straight up through all the lines at the top of the arch, in front of different skies. Blended like the graphics card does it, in linear light
local function lin(v) return v <= 0.04045 and v / 12.92 or ((v + 0.055) / 1.055) ^ 2.4 end
local function gam(v) return v <= 0.0031308 and v * 12.92 or 1.055 * v ^ (1 / 2.4) - 0.055 end
local function seen(d, sky) -- d: studs in from the outside edge. The colour there, and how many lines lie on top of each other
	local o, n = {sky[1], sky[2], sky[3]}, 0
	for i = #lines, 1, -1 do -- the last one is furthest back
		local b = lines[i] local mid = 300 - b.Attachment1.CFrame.p.X
		if abs(d - mid) < b.Width0 / 2 then
			local a, c = 1 - b.Transparency.Keypoints[5].Value, b.Color[1] n = n + 1
			for k, v in ipairs({c.R, c.G, c.B}) do o[k] = gam(lin(v) * a + lin(o[k]) * (1 - a * (1 - b.LightEmission))) end
		end
	end
	return o, n
end
local function hue(o) local r, g, b = o[1], o[2], o[3] local hi, lo = max(r, g, b), min(r, g, b) local d = hi - lo local h = hi == r and ((g - b) / d) % 6 or hi == g and (b - r) / d + 2 or (r - g) / d + 4 return h * 60, d / hi end
for what, sky in pairs({["high up"] = {120 / 255, 176 / 255, 226 / 255}, ["low"] = {176 / 255, 206 / 255, 232 / 255}, ["haze"] = {204 / 255, 224 / 255, 238 / 255}, ["a storm"] = {150 / 255, 160 / 255, 172 / 255}}) do
	local full, was, jump = 300 * C.width, nil, 0
	for d = step * (C.deep - 1) + 0.01, full - step * (C.deep - 1), 0.1 do
		local o, n = seen(d, sky)
		if n ~= C.deep then error("a gap: only " .. n .. " lines at " .. d) end
		if was then for k = 1, 3 do jump = max(jump, abs(o[k] - was[k])) end end was = o
	end
	within("one colour melts into the next, " .. what, jump * 255, 0, 25)
	local red = seen(step * (C.deep - 1) + 0.1, sky) local h, s = hue(red) if h > 180 then h = h - 360 end within("red is red, " .. what, h, -12, 14) within("and strong enough, " .. what, s, 0.33, 0.8)
	local got = {} for d = step * (C.deep - 1), full - step * (C.deep - 1), 0.1 do local h, s = hue(seen(d, sky)) for name, r in pairs({orange = {18, 36}, yellow = {40, 62}, green = {90, 150}, blue = {195, 225}, violet = {250, 285}}) do if h >= r[1] and h <= r[2] and s > 0.18 then got[name] = true end end end
	for _, name in ipairs({"orange", "yellow", "green", "blue", "violet"}) do check(name .. " in it, " .. what, got[name], true) end
	local edge = 0 was = sky for d = 0.01, step * C.deep, 0.1 do local o = seen(d, sky) for k = 1, 3 do edge = max(edge, abs(o[k] - was[k])) end was = o end within("a soft edge, " .. what, edge * 255, 0, 40)
end
EYE = V(200, 40, -350) STEP(1 / 60) look("over there")
SUNK, EYE = true, V(200, -6, -350) STEP(0.5) check("not under water", SEEN().Line, nil) SUNK, EYE = false, V(200, 40, -350) STEP(1) check("there again", SEEN().Line, 24)
POCKET = true STEP(1 / 60) check("never in the world below", SEEN().Line, nil) POCKET = false STEP(1)
-- the jungle: PuddleCore says "under water" there while you stand in the open air. It fades, it doesn't vanish
local before, jump = BOW(), 0 SUNK = true local t0 = os.clock() while BOW() > 0 and os.clock() - t0 < 9 do STEP(1 / 60) jump = max(jump, before - BOW()) before = BOW() end within("fades on the jungle, seconds", os.clock() - t0, 1, 4) within("never in one go", jump, 0, 0.09) SUNK = false STEP(4) near("full again at sea", BOW(), 1, 0.03)
SUN, flat = V(0.05, 0.99, 0.08), V(0, 0, 1) STEP(8) look("sun overhead") SUN = V(0, 1, 0) STEP(8) look("sun right above")
SUN, flat = V(-0.6, -0.5, 0.2), V(-0.6, 0, 0.2).Unit local was, turn = ALL("Bow")[1].CFrame.LookVector, 0 for _ = 1, 480 do STEP(1 / 60) local now = ALL("Bow")[1].CFrame.LookVector turn = max(turn, math.acos(math.clamp(now:Dot(was), -1, 1))) was = now end look("sun below the sea") within("it glides there, degrees a frame", math.deg(turn), 0.05, 4)
G.rain = 60 t0 = os.clock() while BOW() > 0.02 and os.clock() - t0 < 9 do STEP(1 / 60) end within("fades in seconds", os.clock() - t0, 0.8, 3)''')

t('glitter on the sea',r'''
hold(0) STEP(3) CASTS.sea = 0
local flat, born, lives, seen, frames, early = V(SUN.X, 0, SUN.Z).Unit, {}, {}, 0, 0, {}
for i, p in ipairs(ALL("Glint")) do early[i] = p.CFrame.p.Y < 4000 end -- up already: nobody saw when they began
G.each = function(now)
	frames = frames + 1
	for i, p in ipairs(ALL("Glint")) do
		local at = p.CFrame.p
		if at.Y < 4000 then
			seen = seen + 1
			if not born[i] then
				born[i] = now
				local way = V(at.X - EYE.X, 0, at.Z - EYE.Z)
				if abs(at.Y - 0.35) > 0.001 then error("not on the water") end
				if way.Magnitude < 39.9 or way.Magnitude > 300.1 then error("too near or too far") end if way.Unit:Dot(flat) < cos(math.rad(35.01)) then error("not towards the sun") end
				if p.Size.Z < 0.05 or p.Size.X > 2.6 or p.Size.X / way.Magnitude < 0.0035 or p.Size.X / way.Magnitude > 0.0095 then error("odd size " .. p.Size.X .. " at " .. way.Magnitude) end
			end
		elseif born[i] then if not early[i] then lives[#lives + 1] = now - born[i] end born[i], early[i] = nil, nil end
	end
end
STEP(30)
within("looks for water in a second", CASTS.sea / 30, 10, 40.1) within("glints at once", seen / frames, 6, 26)
local lo, hi = 9, 0 for _, s in ipairs(lives) do lo, hi = min(lo, s), max(hi, s) end within("shortest", lo, 0.24, 0.35) within("longest", hi, 0.5, 0.63)
print(("   about %.0f at once, %.0f looks a second"):format(seen / frames, CASTS.sea / 30))
G.each = nil EYE = V(-34, 130, 48) STEP(1) check("not from high up", SEEN().Glint, nil) EYE = V(-34, 12, 48) STEP(1) within("back", SEEN().Glint, 4, 26)
SUNK = true STEP(1 / 60) check("not under water", SEEN().Glint, nil) SUNK = false STEP(1)
G.rain = 60 STEP(3) CASTS.sea = 0 STEP(2) check("not in a storm", SEEN().Glint, nil) check("and it doesn't look for any", CASTS.sea, 0)
G.rain = 0 SEA = false STEP(3) check("no sea, no glitter", SEEN().Glint, nil)''')

t('rings where you step in the wet',r'''
hold(60) STEP(1) check("no body, no ring", Looks.sound("step", {volume = 0.7}), nil) STEP(1 / 60) check("really none", SEEN().Ring, nil)
local c = BODYGUY(V(10, 8, 10)) STEP(1)
check("it doesn't hold the sound", Looks.sound("step", {pitch = 1, volume = 0.7}), nil) STEP(1 / 60) check("one ring", SEEN().Ring, 1)
local function ring() for _, r in ipairs(ALL("Ring")) do if r.Visible then return r end end end
local r = ring() local first, clear = r.Radius, r.Transparency
check("on Terrain", r.Adornee, workspace.Terrain) check("not through walls", r.AlwaysOnTop, false) near("on the ground", r.CFrame.p.Y, 5.06, 0.001) near("flat", abs(r.CFrame.LookVector.Y), 1, 1e-6) within("under a foot", (V(r.CFrame.p.X, 0, r.CFrame.p.Z) - V(10, 0, 10)).Magnitude, 0, 1)
within("starts small", first, 0.5, 0.8) within("and visible", clear, 0.4, 0.5) within("a thin ring", r.Radius - r.InnerRadius, 0.03, 0.2) near("thin", r.Height, 0.05, 0.001)
local wide = 0 for _ = 1, 28 do STEP(1 / 60) if ring() then if r.Radius < first or r.Transparency < clear then error("it should grow and fade") end first, clear, wide = r.Radius, r.Transparency, r.Radius end end
within("ends wide", wide, 2, 2.2) within("nearly gone", clear, 0.9, 1) STEP(0.5) check("gone", SEEN().Ring, nil)
Looks.sound("step", {volume = 1.5, pitch = 0.8}) local big = 0 for _ = 1, 29 do STEP(1 / 60) if ring() then big = max(big, ring().Radius) end end within("bigger when you land", big, 3, 3.4) STEP(0.5)
for _ = 1, 40 do Looks.sound("step") STEP(0.04) end within("never more than the pool", SEEN().Ring, 5, 8) STEP(0.6) check("all gone", SEEN().Ring, nil)
for _, n in ipairs({"plank", "splash", "click", "nonsense"}) do Looks.sound(n, {volume = 1}) end STEP(1 / 60) check("only steps", SEEN().Ring, nil)
LOG = {} CASTS.foot = 0 Sound.play("step", {pitch = 1.02, volume = 0.7}) check("the sound comes at once", #LOG, 5) STEP(1 / 60) check("and the ring", SEEN().Ring, 1) check("one look down", CASTS.foot, 1) STEP(1)
SLOPE = V(0.3, 0.9, 0.1).Unit Looks.sound("step") STEP(1 / 60) near("lies along a slope", abs(ring().CFrame.LookVector:Dot(SLOPE)), 1, 1e-6) STEP(1)
SLOPE = V(0.9, 0.3, 0).Unit Looks.sound("step") STEP(1 / 60) check("not on a wall", SEEN().Ring, nil) SLOPE = nil
c.HumanoidRootPart._p.CFrame = CFrame.new(10, 30, 10) Looks.sound("step") STEP(1 / 60) check("not in the air", SEEN().Ring, nil) c.HumanoidRootPart._p.CFrame = CFrame.new(10, 8, 10)
Looks.sound("step") STEP(1 / 60) check("one more", SEEN().Ring, 1) SUNK = true STEP(1 / 60) check("gone under water", SEEN().Ring, nil) Looks.sound("step") STEP(1 / 60) check("and none there", SEEN().Ring, nil) SUNK = false STEP(1)
G.rain = 0 STEP(1 / 60) Looks.sound("step", {volume = 0.7}) STEP(1 / 60) check("none in the dry", SEEN().Ring, nil) G.rain = 60 STEP(1 / 60)
c:Destroy() local d = BODYGUY(V(-20, 8, 5)) Looks.sound("step") STEP(1 / 60) near("a new body works too", ring().CFrame.p.X, -20, 1) d.HumanoidRootPart:Destroy() Looks.sound("step") STEP(1)''')

t('motes in the water',r'''
hold(60) STEP(1) check("none in the air", SEEN().Mote, nil)
SUNK, EYE = true, V(100, -12, 60)
local n, sum, frames, low, was, up, moved = 0, 0, 0, 9, {}, 0, 0
G.each = function()
	frames = frames + 1
	for i, p in ipairs(ALL("Mote")) do
		local at = p.CFrame.p
		if p.Transparency < 0.95 then sum = sum + 1 if (at - EYE).Magnitude > 40 or (at - EYE).Magnitude < 4 then error("too far or in your face: " .. (at - EYE).Magnitude) end end
		low = min(low, p.Transparency)
		if was[i] and (at - was[i]).Magnitude < 5 then up, moved = up + at.Y - was[i].Y, moved + 1 if (at - was[i]).Magnitude > 0.05 then error("it jumps") end end
		was[i] = at
	end
end
STEP(20) print(("   about %.0f at once"):format(sum / frames)) within("a few at once", sum / frames, 6, 24) within("never glaring", low, 0.33, 0.45) within("rising, studs per second", up / moved * 60, 0.3, 0.9)
-- turning your head doesn't carry them along
local old = {} for i, p in ipairs(ALL("Mote")) do old[i] = p.CFrame.p end LOOK = V(0.9, 0.3, 0.2).Unit was = {} STEP(1 / 60)
for i, p in ipairs(ALL("Mote")) do local d = p.CFrame.p - old[i] for _, k in ipairs({d.X, d.Y, d.Z}) do near("stays, or comes in at the other side", abs(k - 32 * math.floor(k / 32 + 0.5)), 0, 0.05) end end
local far = 0 for f = 1, 300 do EYE = EYE + V(0.5, 0, 0.1) was = {} STEP(1 / 60) far = far + (SEEN().Mote or 0) end within("they keep up with you", far / 300, 5, 28)
POCKET = true STEP(1) within("in the world below too", SEEN().Mote, 5, 28) POCKET = false
G.each = nil SUNK = false STEP(1 / 60) check("gone when you come up", SEEN().Mote, nil) for _, p in ipairs(ALL("Mote")) do check("parked", p.CFrame.p.Y, 5000) end''')

t('any effect can be switched off',r'''
local kinds = {tone = "PuddleTone", bloom = "PuddleBloom", rays = "PuddleRays", lightning = "Bolt", rainbow = "Bow", glitter = "Glint", rings = "Ring", motes = "Mote"}
local function there(n) return Lighting:FindFirstChild(n) ~= nil or workspace:FindFirstChild("PuddleLooks") ~= nil and #ALL(n) > 0 end
BODYGUY(V(0, 8, 0))
for off, name in pairs(kinds) do
	Looks = LOAD("PuddleLooks") Looks.CFG[off].on = false
	G = GAME(Looks, {play = function(n, how) Looks.sound(n, how) end}, 4)
	STEP(3) Looks.sound("thunder", {volume = 1}) Looks.sound("step") STEP(6) SUNK = true STEP(1) SUNK = false STEP(1)
	check("no " .. off, there(name), false) for k, n in pairs(kinds) do if k ~= off then check(k .. " without " .. off, there(n), true) end end
	check("fine without " .. off, #WARNED, 0) if off == "lightning" then check("no flash", Looks.flash, 0) check("no waiting", Looks.sound("thunder"), nil) end
	G.quit() check("gone", lights(), 0)
end
Looks = LOAD("PuddleLooks") for k in pairs(kinds) do Looks.CFG[k].on = false end G = GAME(Looks, {play = function() end}, 4) CASTS.sea = 0 STEP(12) check("all off: nothing made", workspace:FindFirstChild("PuddleLooks"), nil) check("nothing in Lighting", lights(), 0) check("no looking for water", CASTS.sea, 0)''')

t('off means off, and it can start again',r'''
BODYGUY(V(0, 8, 0))
local function count() return lights() .. " " .. (workspace:FindFirstChild("PuddleLooks") and #workspace.PuddleLooks:GetDescendants() or 0) end
fresh(2) check("nothing before the first frame", count(), "0 0") Looks.off() check("off before it began", count(), "0 0")
STEP(5) local full = count() check("all of it", full, "3 144") Looks.sound("thunder") Looks.sound("step") STEP(1 / 60)
G.off = true Looks.off() check("all gone", count(), "0 0") Looks.off() check("twice is fine", count(), "0 0") check("no flash", Looks.flash, 0) check("no sound held", Looks.sound("thunder"), nil) check("no ring", Looks.sound("step"), nil)
G.off = false STEP(3) check("it comes back", count(), full) G.off = true
-- a second copy of the script takes over what is there
Looks = LOAD("PuddleLooks") G = GAME(Looks, Sound, 60) STEP(1) check("loaded twice, there once", count(), full) local n = 0 for _, c in ipairs(workspace:GetChildren()) do if c.Name == "PuddleLooks" then n = n + 1 end end check("one folder", n, 1)
check("the same script again", require(PUT("PuddleLooks")), Looks) STEP(200) check("nothing piles up", count(), full)
for _, k in ipairs({"update", "sound", "off"}) do check(k, type(Looks[k]), "function") end check("CFG", type(Looks.CFG), "table") check("flash", type(Looks.flash), "number")''')

t('if it breaks, the game goes on without it',r'''
local function dead(what) check(what .. ": said so once", #WARNED, 1) check(what .. ": not called any more", G.wind.on, nil) check(what .. ": nothing left behind", lights() .. " " .. tostring((workspace:FindFirstChild("PuddleLooks"))), "0 nil") check(what .. ": no flash", Looks.flash, 0) check(what .. ": the thunder isn't held back", Looks.sound("thunder"), nil) end
fresh(0) G.stop = true STEP(5) BREAK = true STEP(3) dead("moving") G.stop = false STEP(100) dead("a storm later") within("the weather goes on", G.thunder, 1, 9) G.off = true
BREAK = false WARNED = {} fresh(30) STEP(2) Looks.update = function() error("made to break") end STEP(5) dead("update itself") G.off = true
-- whichever thing can't be made
local make, made, stopAt = Instance.new, 0, 0 Instance.new = function(...) made = made + 1 if made == stopAt then error("made to break") end return make(...) end
WARNED = {} hold(60) made = 0 STEP(1) local all = made within("things it makes", all, 130, 150) G.quit()
for i = 1, all do stopAt = 0 WARNED = {} Looks = LOAD("PuddleLooks") G = GAME(Looks, Sound, 60) made, stopAt = 0, i STEP(0.1) dead("thing " .. i) G.off = true end
stopAt = 0 WARNED = {}
-- the sun can't be asked, the ray goes wrong
METHODS({GetSunDirection = function() error("made to break") end}) hold(0) STEP(4) check("no sun to ask", #WARNED, 0) near("south, then", ALL("Bow")[1].CFrame.LookVector.Z, -1, 1e-6) G.quit()''')

t('it writes and moves only what it must',r'''
BODYGUY(V(0, 8, 0))
local w, m, f, top = 0, 0, 0, 0
local function count(seconds) w, m, f, top = 0, 0, 0, 0 G.each = function(_, g) w, m, f, top = w + g.writes, m + g.moves, f + 1, max(top, g.writes) end STEP(seconds) G.each = nil return w / f, m / f end
hold(60) STEP(8) local a, b = count(10) print(("   storm: %.2f writes and %.1f moves a frame"):format(a, b)) near("storm", a + b, 0, 0)
G.rain = 0 STEP(8) a, b = count(10) print(("   sun: %.2f writes and %.1f moves"):format(a, b)) within("sun, writes", a, 0, 0.5) within("sun, moves", b, 5, 26)
SUNK, EYE = true, V(-34, -12, 48) STEP(3) a, b = count(10) print(("   under water: %.2f writes and %.1f moves"):format(a, b)) within("under water, writes", a, 0, 8) check("under water, moves", b, 28) within("at most", top, 0, 16)
SUNK, EYE = true, V(0, 3000, -6000) STEP(3) a, b = count(10) near("another world", a + b, 0, 0)
SUNK, EYE, G.stop = false, V(-34, 12, 48), false STEP(3) a, b = count(196) print(("   the weather going round twice: %.2f writes and %.1f moves, at most %d writes in one frame"):format(a, b, top)) within("round twice, writes", a, 0, 1) within("round twice, moves", b, 0, 10) within("the busiest frame", top, 0, 50)''')

t('if the place has its own glow, that one stays',r'''
for _, e in ipairs({{"BloomEffect", "Mine"}, {"SunRaysEffect", "Also mine"}}) do local i = Instance.new(e[1], Lighting) i.Name = e[2] i._p.Intensity = 0.123 end
fresh(4) STEP(8) check("no second bloom", Lighting:FindFirstChild("PuddleBloom"), nil) check("no second rays", Lighting:FindFirstChild("PuddleRays"), nil) check("tone all the same", TONE()._c, "ColorCorrectionEffect") eased("dry", 0, 0.03, 0.06, 255, 247, 236)
G.quit() check("bloom still there", Lighting.Mine.Intensity, 0.123) check("rays still there", Lighting["Also mine"].Intensity, 0.123) check("PuddleCore's too", Lighting.Grade ~= nil and Lighting.Atmosphere ~= nil and Lighting.DepthOfField ~= nil and Lighting.Sky ~= nil, true)''')

# PuddleSound: who listens hears of every sound that really plays, and can make it wait
t('PuddleSound with nobody listening',r'''
Sound = LOAD("PuddleSound") LOG = {} STEP(1)
local function order() local o = {} for i, e in ipairs(LOG) do o[i] = e[2] end return table.concat(o, " ") end
Sound.play("bell") check("at once, in the same order as ever", order(), "PlaybackSpeed Volume PlaybackRegion TimePosition Play") check("pitch", LOG[1][3], 1) check("volume", LOG[2][3], 10) check("from", LOG[3][3].Min .. " to " .. LOG[3][3].Max, "0.02 to 3.2") check("starts at", LOG[4][3], 0.02)
Sound.play("bell") check("too soon", #LOG, 5) Sound.play("nonsense") check("no such sound", #LOG, 5) STEP(0.31) Sound.play("bell", {pitch = 2, volume = 0.5}) check("again", #LOG, 10) check("twice as high", LOG[6][3], 2) check("half as loud", LOG[7][3], 5)
LOG = {} local who, again = {}, 0 for i = 1, 12 do Sound.play("pop", {note = 12}) STEP(0.03) local p = LOG[#LOG][1] if who[p] and i - who[p] ~= 6 then again = again + 1 end who[p] = i check("a note is exact", LOG[#LOG - 4][3], 2) end check("six take turns", again, 0) local n = 0 for _ in pairs(who) do n = n + 1 end check("all six", n, 6)
LOG = {} local last, twice = nil, 0 for _ = 1, 60 do STEP(0.25) Sound.play("dive") local from = LOG[#LOG - 1][3] .. LOG[#LOG][1].Asset if from == last then twice = twice + 1 end last = from within("a little different", LOG[#LOG - 4][3], 0.95, 1.05) end check("never the same take twice", twice, 0) check("all played", #LOG, 300)
LOG = {} Sound.tune({0, 4, 7, 12}, 0.08, 1) STEP(0.5) check("a tune", #LOG, 20) check("scale", Sound.scale(1) .. " " .. Sound.scale(6) .. " " .. Sound.scale(8), "0 12 16")
Sound.loop("rain", 1) LOG = {} Sound.update(1 / 60) Sound.underwater(true) Sound.update(1 / 60) check("loops play", LOG[2][2], "Play") for _, k in ipairs({"play", "tune", "scale", "loop", "underwater", "update", "listen"}) do check(k, type(Sound[k]), "function") end''')
t('PuddleSound with ears',r'''
Sound = LOAD("PuddleSound") LOG = {} STEP(1)
local heard, answer = {}, nil
Sound.listen(function(name, how) heard[#heard + 1] = {name, how} return answer end)
local how = {volume = 0.5} Sound.play("bell", how) check("hears it", heard[1][1], "bell") check("and how", heard[1][2], how) check("it plays at once", #LOG, 5) Sound.play("bell") Sound.play("nonsense") check("only what really plays", #heard, 1)
STEP(1) Sound.play("click") check("without how", heard[2][2], nil) check("plays", #LOG, 10)
for _, odd in ipairs({0, -3, "0.5", {}, true, 0 / 0}) do STEP(1) LOG = {} answer = odd Sound.play("bell") check("an odd answer changes nothing", #LOG, 5) end
STEP(1) LOG = {} answer = 0.5 local t0 = os.clock() Sound.play("bell", {volume = 0.7}) check("waits", #LOG, 0) STEP(0.45) check("still", #LOG, 0) Sound.play("bell") check("one that comes while the first waits is its own", #heard, 10) STEP(0.1) check("now", #LOG, 5) near("half a second", LOG[5][3] - t0, 0.5, 0.02) near("as loud as asked", LOG[2][3], 7, 0.001) STEP(3) check("only once", LOG[6] and LOG[6][2] or "nothing", "PlaybackSpeed")
answer = nil STEP(1) Sound.listen(function() return 0.9 end) Sound.listen(function() error("made to break") end) Sound.listen(function() return 0.3 end) answer = 0.6
STEP(1) LOG = {} t0 = os.clock() Sound.play("coins") STEP(1.5) check("a broken ear is no trouble", #LOG, 5) near("the longest wait counts", LOG[5][3] - t0, 0.9, 0.02)
answer = 60 STEP(1) LOG = {} t0 = os.clock() Sound.play("frog") STEP(2.5) check("it does come", #LOG, 5) near("two seconds at most", LOG[5][3] - t0, 2, 0.02) answer = math.huge STEP(1) LOG = {} Sound.play("frog") STEP(2.1) check("even then", #LOG, 5)''')

t('it can live without PuddleSound',r'''
local kinds = {["a stand-in"] = STUB, ["an old one that can't listen"] = {play = function() end}, ["one that doesn't load"] = "broken", ["something odd"] = 5}
for what, s in pairs(kinds) do USE("PuddleSound", s) Looks = LOAD("PuddleLooks") G = GAME(Looks, {play = function() end}, 3) STEP(8) check(what, #WARNED, 0) check(what .. ", but light", SEEN().Line, 24) G.quit() end
PUT("PuddleSound"):Destroy() Looks = LOAD("PuddleLooks") G = GAME(Looks, {play = function() end}, 3) STEP(8) check("none at all", #WARNED, 0) check("light all the same", SEEN().Line, 24)''')

t('anything goes',r'''
fresh(90) local r, c = Random.new(11), BODYGUY(V(0, 8, 0))
for k = 1, 4000 do
	if r:NextNumber() < 0.03 then SUNK = not SUNK end if r:NextNumber() < 0.02 then POCKET = not POCKET end if r:NextNumber() < 0.02 then G.rain, G.dry = r:NextNumber() * 90, 8 end
	if r:NextNumber() < 0.03 then EYE = V(r:NextNumber(-3000, 3000), r:NextNumber() < 0.2 and 3000 or r:NextNumber(-120, 300), r:NextNumber(-3000, 3000)) end
	if r:NextNumber() < 0.05 then LOOK = V(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1)).Unit end if r:NextNumber() < 0.02 then LOOK = V(0, r:NextNumber() < 0.5 and 1 or -1, 0) end
	if r:NextNumber() < 0.05 then SUN = V(r:NextNumber(-1, 1), r:NextNumber(-1, 1), r:NextNumber(-1, 1)).Unit end
	if r:NextNumber() < 0.2 then Sound.play(({"thunder", "step", "plank", "splash"})[r:NextInteger(1, 4)], r:NextNumber() < 0.8 and {volume = r:NextNumber(0, 3)} or nil) end
	if k % 500 == 0 then Looks.off() end
	if r:NextNumber() < 0.05 then G.wind.update(0, os.clock(), G.wet(), SUNK, EYE, POCKET) end if r:NextNumber() < 0.01 then G.wind.update(3, os.clock(), 7, SUNK, EYE, nil) end
	STEP(1 / 60, r:NextNumber() < 0.1 and 0.05 or 1 / 60)
end
check("still going", G.wind.on, Looks) check("nothing to complain about", table.concat(WARNED, " | "), "")''')
print('looks: PASSED %d WRONG %d'%(P,W))
