# the wheel of moves, what you do when you just stand there, the shake after a swim, the fish held up high, and what the town says to it. Uses the real PuddleRig
import os
os.environ['BODY']='real'
from bot import *
x('''
GOOD, BAD = 0, 0
S = PLAYER.PlayerScripts Moves = require(S.PuddleMoves) Save = require(S.PuddleSave) V = Vector3.new
do local old = Moves.update Moves.update = function(dt, rig, ...) RIG = rig QUIET = select(4, ...) return old(dt, rig, ...) end end
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
wheel, button = UI.root.Moves, UI.MapButton.Parent.MovesButton
function press(what) game:GetService("ReplicatedStorage").PuddleInput[what].Pressed:Fire() STEP(0.05) end
function pick(name) press("Moves") wheel[name].Activated:Fire() STEP(0.1) end
function joint(j) return RIG.joints[j].motor.Transform end
function rigs(j) local c, p = RIG.out[j], RIG.joints[j] return p.into * CFrame.new(c[4], c[5], c[6]) * CFrame.Angles(math.rad(c[1]), math.rad(c[2]), math.rad(c[3])) * p.out end -- where PuddleRig wants it
function apart(a, b) return (a.Position - b.Position).Magnitude + (a.LookVector - b.LookVector).Magnitude + (a.UpVector - b.UpVector).Magnitude end
function extra(j) return apart(joint(j), rigs(j)) end
function fine() for _, j in pairs(RIG.joints) do local q = j.motor.Transform local n = q.Position.Magnitude + q.LookVector.Magnitude + q.UpVector.Magnitude if n ~= n or n > 40 then return false end end return true end
function walk(s) -- back and forth, or you'd end up in the sea
	local way = 1 while s > 0 do BOT.move = V(0, 0, way) STEP(math.min(s, 0.4)) s, way = s - 0.4, -way end BOT.move = V(0, 0, 0) STEP(0.1)
end
-- a dry spot: no puddle near it, or you'd fall in while you dance
do local P = require(S.PuddlePuppet) local best = 0 for x = -110, 30, 7 do for z = -40, 90, 7 do local y = P.ground(V(x, 12, z), 6) local d = 99 for _, p in ipairs(World.puddles) do d = math.min(d, ((p.up.Position - V(x, p.up.Position.Y, z)).Magnitude)) end
	local flat = 0 for _, o in ipairs({V(5, 0, 0), V(-5, 0, 0), V(0, 0, 5), V(0, 0, 9), V(0, 0, -5)}) do flat = math.max(flat, math.abs(P.ground(V(x, 12, z) + o, 6) - y)) end if y > 2.5 and y < 9 and flat < 1 and d > best then best, DRY = d, V(x, y + 3.2, z) end end end print("standing at", DRY, "next puddle", best) end
function stand() HRP.CFrame = CFrame.new(DRY) BOT.move = V(0, 0, 0) STEP(1) if API.state() ~= "street" then test("still on the island", false, API.state()) end end
''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
t('in the tutorial','''for k = 1, 60 do if Guide.active and UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end test("no button yet", not button.Visible) press("Moves") test("B does nothing", not wheel.Visible) test("no fooling around", QUIET == true or RIG == nil)''')
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end UI.gui.Skip.Activated:Fire() STEP(6) stand()')
t('the wheel','''
test("the button is there", button.Visible) press("Moves") test("B opens it", wheel.Visible and UI.anyOpen() == "Moves", UI.anyOpen()) STEP(0.6)
local all, odd = {}, nil for _, b in ipairs(wheel:GetChildren()) do if b:IsA("TextButton") then all[#all + 1] = b end end test("nine moves", #all == 9, #all)
for i, a in ipairs(all) do local p = a.Position local X, Y, s = p.X.Offset, p.Y.Offset, a.Size.X.Offset if X < 0 or Y < 0 or X + s > wheel.Size.X.Offset or Y + s > wheel.Size.Y.Offset then odd = a.Name .. " outside" end
	for j = i + 1, #all do local q = all[j].Position if (Vector2.new(q.X.Offset - X, q.Y.Offset - Y)).Magnitude < s + 4 then odd = a.Name .. " touches " .. all[j].Name end end end test("in a circle, none on another", odd == nil, odd)
local v = wheel.Dance:FindFirstChildOfClass("ViewportFrame") test("each has a little figure", v and #v:FindFirstChildOfClass("WorldModel"):GetChildren() == 6)
press("Moves") test("B closes it", not wheel.Visible) press("Map") test("the map", UI.anyOpen() == "Map") press("Moves") test("only one window at a time", UI.anyOpen() == "Moves" and not UI.root.Map.Visible) press("Graphics") test("the other way around, too", UI.anyOpen() == "Graphics" and not wheel.Visible) UI.closeAll() STEP(0.2)''')
t('each move','''
for name, time in pairs({Wave = 2.6, Cheer = 2.5, Flip = 1.15, Dance = 0, Robot = 0, Twirl = 0, Sit = 0, Nap = 0, Flop = 0}) do
	stand() pick(name) local first, most, ok = Moves.name, 0, true for k = 1, 30 do STEP(0.05) most = math.max(most, extra("LArm") + extra("Head") + extra("Root")) ok = ok and fine() end
	test(name .. " moves you", first == name and not wheel.Visible and most > 0.5 and ok, ("%.1f"):format(most)) STEP(4)
	if time > 0 then test("   and is over after a while", Moves.name == nil) else test("   and goes on", Moves.name == name and fine()) end
	walk(0.4) if name == "Twirl" then test("   also when you walk", Moves.name == name) pick(name) test("   until you press it again", Moves.name == nil) else test("   and stops when you walk", Moves.name == nil) end
	BOT.move = V(0, 0, 0) STEP(1.2) if extra("LArm") > 0.01 or extra("Root") > 0.01 then test("   the body is yours again", false, name) end
end''')
t('smooth','''
for _, name in ipairs({"Dance", "Sit", "Nap", "Twirl"}) do stand() pick(name) local most, where, was = 0, 0, {} for k = 1, 60 * (name == "Dance" and 17 or 4) do STEP(1 / 60)
	for _, j in ipairs({"Root", "Head", "LArm", "RLeg", "LLeg"}) do local q = joint(j) if was[j] and apart(q, was[j]) > most then most, where = apart(q, was[j]), ("%s after %.1f s"):format(j, k / 60) end was[j] = q end end
	test(name .. " never jumps", most < 0.6, ("%.2f %s"):format(most, where)) if name == "Twirl" then pick(name) end walk(0.4) end''')
t('lying down','''
stand() pick("Nap") STEP(2) local r = joint("Root") test("on your back", r.UpVector.Z > 0.9 or r.UpVector.Z < -0.9, r.UpVector) test("on the ground", math.abs(r.Position.Y + 2.5) < 0.3, ("%.2f"):format(r.Position.Y)) local z = PLAYER.PlayerGui.Zzz test("z z z", z.Enabled and z.Adornee.Name == "Head") walk(0.5) test("awake", not z.Enabled)
stand() pick("Flop") STEP(1) local up = joint("Root").UpVector test("a fish lies on its belly", up.Z * r.UpVector.Z < 0, up) local low, high = 9, -9 for k = 1, 30 do STEP(0.04) local y = joint("Root").Position.Y low, high = math.min(low, y), math.max(high, y) end test("and hops", high - low > 0.8 and low > -2.7, ("%.2f to %.2f"):format(low, high)) walk(0.5)''')
t('the umbrella','''
stand() if not RIG.held then press("Umbrella") end STEP(1.5) test("in your hand", RIG.held and RIG.G.h > 0.9) pick("Dance") STEP(1.6) test("on your back while you dance", not RIG.held and RIG.G.h < 0.05 and RIG.G.a < 0.05) test("both arms dance", extra("RArm") > 0.05) walk(0.3) STEP(1.5) test("back in your hand", RIG.held and RIG.G.h > 0.9)
pick("Dance") STEP(1.5) pick("Robot") STEP(1.5) test("from one to the next", Moves.name == "Robot" and not RIG.held) walk(0.3) STEP(1.5) test("still back in your hand", RIG.held)
pick("Dance") STEP(1.5) press("Umbrella") STEP(0.2) test("reach for it and the dance is over", Moves.name == nil and RIG.held) STEP(1.5) test("it stays there", RIG.held)
pick("Cheer") STEP(0.8) test("cheering with it", RIG.held and extra("RArm") < 0.01 and extra("LArm") > 0.3) STEP(3)
press("Umbrella") STEP(1.5) test("on your back", not RIG.held) pick("Twirl") STEP(2.2) test("twirling takes it out and opens it", RIG.held and RIG.shownOpen == true) local a = RIG.openHold.Transform.LookVector STEP(0.2) test("it turns", (RIG.openHold.Transform.LookVector - a).Magnitude > 0.2) pick("Twirl") STEP(2.5) test("and back it goes", not RIG.held and RIG.G.h < 0.05)
pick("Twirl") STEP(2) press("Umbrella") STEP(2) test("put away while twirling", Moves.name == nil and not RIG.held)''')
t('left alone','''
stand() local seen = 0 for k = 1, 400 do STEP(0.05) if extra("Head") + extra("LArm") + extra("RLeg") > 0.1 then seen = seen + 1 end end test("you do something now and then", seen > 20 and seen < 300, seen) test("it's nothing from the wheel", Moves.name == nil)
press("Map") STEP(5) seen = 0 for k = 1, 300 do STEP(0.05) if extra("Head") > 0.1 then seen = seen + 1 end end test("not while you read the map", seen == 0, seen) UI.closeAll()''')
t('out of the water','''
stand() local hum = PLAYER.Character.Humanoid local function swim() for k = 1, 5 do Moves.update(0.02, RIG, {mode = "swim", vel = V(0, 0, 0), grounded = false}, hum, HRP, false) end end
local function shook(s) local n, on = 0, false for k = 1, s * 20 do STEP(0.05) local q = extra("RLeg") > 0.12 and extra("Head") > 0.2 if q and not on then n = n + 1 end on = q or on and extra("Head") > 0.02 end return n end
swim() test("not right away", shook(0.3) == 0) local n = shook(1.2) test("a good shake", n == 1, n) n = shook(2) test("just one", n == 0, n) swim() walk(4) n = shook(1) test("too late for that", n == 0, n)''')
t('the fish you caught','''
stand() local function up() for _, m in ipairs(workspace:GetChildren()) do if m.Name == "Stormray" then return m end end end Moves.caught(Fish.KINDS.Stormray) STEP(0.8) test("held up", up() ~= nil) local arm = joint("LArm") test("with your left arm", extra("LArm") > 0.5) walk(0.5) test("also when you walk on", up() ~= nil) STEP(2) test("then it's in the bag", up() == nil) test("not one of the wheel", Moves.name == nil)''')
t('in town','''
local T = World.Town.folder:GetAttribute("Frame") HRP.CFrame = CFrame.new((T * CFrame.new(64, 9, -34)).Position) STEP(5)
local says = PLAYER.PlayerGui:FindFirstChild("TownSays") test("they're there", says ~= nil) local function text() for _, d in ipairs(says:GetDescendants()) do if d:IsA("TextLabel") and #d.Text > 2 then return d.Text end end end
pick("Wave") STEP(0.3) local w = says and says.Enabled and text() test("they wave back", w == "Hello, hello!" or w == "Hi there!" or w == "Lovely to see you!", w) STEP(3) pick("Flop") STEP(0.3) w = text() test("that looks odd", w == "Is that a FISH?" or w == "Quick! Get some water!", w) walk(0.4) pick("Dance") STEP(3) test("and they dance", fine() and Moves.name == "Dance") walk(0.3)''')
t('in the boat','''
local b HRP.CFrame = CFrame.new(-78, 9, 20) STEP(1.5) b = workspace.Fleet:GetChildren()[1] if b then b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(1) end test("sitting in it", b ~= nil and Boat.riding)
COUNT.bonk = 0 pick("Dance") test("no dancing in the boat", Moves.name == nil and COUNT.bonk == 1) pick("Wave") test("but waving", Moves.name == "Wave") STEP(0.6) test("with your free hand", extra("LArm") > 0.5) STEP(3) test("over", Moves.name == nil)''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
