# the other players on your screen. The second player here is a shadow: it stands where you stand, and the server hears from it exactly what your own screen says. So its body has to do what yours does. Uses the real PuddleRig
import os
os.environ['BODY']='real'
from bot import *
x('''
GOOD, BAD, TAU = 0, 0, math.pi * 2
V, RS = Vector3.new, game:GetService("ReplicatedStorage")
S = PLAYER.PlayerScripts Moves = require(S.PuddleMoves) KIT = RS.LowPolyKit LIST = require(RS.PuddleGoods).UMBRELLAS
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
do local old = Moves.body Moves.body = function(rig, where) local b = old(rig, where) if rig.char.Name == "Mate" then MATE, COUNTED = b, 0 local go = rig.update rig.update = function(...) COUNTED = COUNTED + 1 return go(...) end else ME = b end return b end end
MATEPLAYER = Instance.new("Player", game:GetService("Players")) MATEPLAYER.Name, MATEPLAYER.UserId = "Mate", 2
function body() -- the shadow gets a new one
	local c = BODY(HRP.Position) c.Name = "Mate" if MATEPLAYER.Character then MATEPLAYER.Character:Destroy() end MATEPLAYER.Character = c MATEPLAYER.CharacterAdded:Fire(c) return c
end
OFF = V(0, 0, 0)
RUN.PostSimulation:Connect(function() local c = MATEPLAYER.Character if c then c.HumanoidRootPart.CFrame = PLAYER.Character.HumanoidRootPart.CFrame + OFF end end)
RS.PoseRemote.OnServerEvent:Connect(function(who, ...) if who == PLAYER then SAIDN = (SAIDN or 0) + 1 end if who == PLAYER and not MUTE then RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, ...) end end)
function tell(...) RS.SaveRemote.OnServerInvoke(MATEPLAYER, ...) end -- what its own screen would tell the save server
function things() return workspace.OtherPlayers end
wheel = UI.root.Moves
function press(what) RS.PuddleInput[what].Pressed:Fire() STEP(0.05) end
function pick(name) press("Moves") wheel[name].Activated:Fire() STEP(0.3) end
function apart() -- how different are the two? Layers of the body, umbrella, and how much of a move
	local a, b, most, where = ME.rig, MATE.rig, 0, "nothing"
	local function look(n, p, q) if math.abs(p - q) > most then most, where = math.abs(p - q), n end end
	for n, w in pairs(a.W) do look(n, w.x, b.W[n].x) end
	for _, n in ipairs({"h", "o", "a"}) do look("umbrella " .. n, a.G[n], b.G[n]) end
	look("water", a.wet.x, b.wet.x) for _, j in ipairs({"Head", "LArm", "RLeg", "LLeg"}) do if (ME.now or MATE.now or {}).name then look("move " .. j, ME.W[j], MATE.W[j]) end end
	return most, where
end
function same(what, limit) local most, where = apart() test(what, most < (limit or 0.12), ("%.2f %s"):format(most, where)) end
do local P = require(S.PuddlePuppet) local best = 0 for x = -110, 30, 7 do for z = -40, 90, 7 do local y = P.ground(V(x, 12, z), 6) local d = 99 for _, p in ipairs(World.puddles) do d = math.min(d, ((p.up.Position - V(x, p.up.Position.Y, z)).Magnitude)) end
	local flat = 0 for _, o in ipairs({V(5, 0, 0), V(-5, 0, 0), V(0, 0, 5), V(0, 0, 9), V(0, 0, -5)}) do flat = math.max(flat, math.abs(P.ground(V(x, 12, z) + o, 6) - y)) end if y > 2.5 and y < 9 and flat < 1 and d > best then best, DRY = d, V(x, y + 3.2, z) end end end end
function stand() HRP.CFrame = CFrame.new(DRY) BOT.move = V(0, 0, 0) STEP(1.2) end
''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end UI.gui.Skip.Activated:Fire() STEP(6) PLAYER.Character:Destroy() local b = BODY(DRY) PLAYER.Character = b HRP = b.HumanoidRootPart PLAYER.CharacterAdded:Fire(b) STEP(2) API.calm(true) stand()') # a new body for yourself, so that the test sees it come. And it never stops raining, so the puddles stay open
t('somebody joins','''
test("nobody else here", #things():GetChildren() == 0 and MATE == nil) game:GetService("Players").PlayerAdded:Fire(MATEPLAYER) body() STEP(0.5) test("your screen moves them", MATE ~= nil and COUNTED > 10) same("standing like you")
local open, stick = MATE.rig.openU, MATE.rig.stick test("with an umbrella of their own", #things():GetChildren() == 2 and stick ~= ME.rig.stick and open.Hold.Part0 == MATE.rig.torso) test("on their back", stick.Transparency == 0 and open.Transparency == 1 and MATE.rig.G.h < 0.05)''')
t('on land','''
press("Umbrella") STEP(1.5) test("the umbrella is out", ME.rig.held and MATE.rig.held and MATE.rig.G.h > 0.95) test("and open in the rain", ME.rig.shownOpen == true and MATE.rig.shownOpen == true and MATE.rig.openU.Transparency == 0) same("like yours")
local was = MATE.rig.stride BOT.move = V(0, 0, 1) STEP(0.5) test("walking", MATE.rig.W.run.x > 0.8, ("%.2f"):format(MATE.rig.W.run.x)) same("like you") BOT.move = V(0, 0, -1) STEP(0.5) test("one step after the other", math.abs(MATE.rig.stride - was - 16 / 7.2 * TAU) < 2.5, ("%.1f steps"):format((MATE.rig.stride - was) / math.pi)) BOT.move = V(0, 0, 0) STEP(1) same("standing again")
local up, down, squash = 0, 0, 0 BOT.jump = true STEP(0.05) BOT.jump = false for k = 1, 90 do STEP(1 / 60) up, down, squash = math.max(up, MATE.rig.W.rise.x), math.max(down, MATE.rig.W.fall.x), math.max(squash, MATE.rig.sq.x) end test("jumping", up > 0.5 and down > 0.3, ("%.2f up, %.2f down"):format(up, down)) test("landing on their feet", squash > 0.03, ("%.2f"):format(squash)) STEP(0.5) same("and all is quiet")
press("Umbrella") STEP(1.5) test("put away", not MATE.rig.held and MATE.rig.G.h < 0.05) same("like yours")
local steps, run = MATE.rig.stride, 0 OFF = V(60, 45, 0) for k = 1, 15 do STEP(1 / 60) run = math.max(run, MATE.rig.W.run.x) end test("somewhere else at once, without running there", run < 0.05 and math.abs(MATE.rig.stride - steps) < 0.1, ("%.2f"):format(run)) STEP(1.5) test("standing on something this screen doesn't know", MATE.rig.W.idle.x > 0.95, ("%.2f"):format(MATE.rig.W.idle.x)) OFF = V(0, 0, 0) STEP(1)''')
t('the moves','''
for _, name in ipairs({"Wave", "Cheer", "Flip", "Dance", "Robot", "Twirl", "Sit", "Nap", "Flop"}) do
	stand() pick(name) STEP(0.5) test(name, ME.now and ME.now.name == name and MATE.now == ME.now, MATE.now and MATE.now.name) test("   at the same time", MATE.now and math.abs(ME.t - MATE.t) < 0.12, MATE.now and ("%.3f s"):format(ME.t - MATE.t)) if name == "Twirl" then STEP(1) end same("   like you") -- (the umbrella needs a moment to open)
	if name == "Twirl" then test("   with the umbrella open", MATE.rig.shownOpen == true and MATE.spin > 0.1) pick(name) elseif not ME.now.time then BOT.move = V(0, 0, 1) STEP(0.3) BOT.move = V(0, 0, -1) STEP(0.3) BOT.move = V(0, 0, 0) else STEP(ME.now.time) end
	STEP(1) test("   and over with yours", not (ME.now and ME.now.name) and not (MATE.now and MATE.now.name))
end
press("Umbrella") STEP(1.5) stand() pick("Dance") STEP(1.6) test("the umbrella on their back for a dance", MATE.rig.G.h < 0.05 and not MATE.rig.held) BOT.move = V(0, 0, 1) STEP(0.3) BOT.move = V(0, 0, 0) STEP(1.6) test("and back in their hand", MATE.rig.held and MATE.rig.G.h > 0.95)
local z = 0 stand() pick("Nap") STEP(1.5) for _, g in ipairs(PLAYER.PlayerGui:GetChildren()) do if g.Name == "Zzz" and g.Enabled then z = z + 1 end end test("both snore", z == 2, z) BOT.move = V(0, 0, 1) STEP(0.5) BOT.move = V(0, 0, 0) STEP(0.5) z = 0 for _, g in ipairs(PLAYER.PlayerGui:GetChildren()) do if g.Name == "Zzz" and g.Enabled then z = z + 1 end end test("both are awake", z == 0, z)
COUNT = {} MUTE = true RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, "land", false, false, true, "Robot", 99) STEP(4) test("they're a robot without a sound", MATE.now and MATE.now.name == "Robot" and COUNT.click == nil) MUTE = false pick("Robot") STEP(1) test("you with one", (COUNT.click or 0) > 0, COUNT.click) pick("Robot")''')
t('coming late','''
stand() MUTE = true RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, "land", false, false, false, "Nap", 100) STEP(5) body() STEP(0.4) test("a new body, still asleep", MATE.now and MATE.now.name == "Nap" and MATE.t > 5, MATE.t) test("lying down at once", MATE.W.Root > 0.95)
RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, "land", false, false, false, "Wave", 101) STEP(6) body() STEP(0.4) test("a wave from long ago is over", not (MATE.now and MATE.now.name)) MUTE = false press("Umbrella") STEP(1) press("Umbrella") STEP(1.5) same("in step again")''')
t('in the water','''
local p for _, q in ipairs(World.puddles) do if q.isle == World.Home then p = q break end end HRP.CFrame = CFrame.new(p.up.Position + V(0, 3, 0)) STEP(1.2) test("under the island", API.state() == "below", API.state()) test("they swim", MATE.rig.inWater == true and MATE.rig.W.swim.x + MATE.rig.W.float.x > 0.95) test("umbrella ahead", MATE.rig.wet.x > 0.95 and MATE.rig.shownOpen == false) same("like you")
aimAt(HRP.Position + V(0, 0, 40), true) BOT.move = V(0, 0, 1) STEP(0.8) BOT.move = V(0, 0, -1) STEP(0.5) same("swimming", 0.25) BOT.move = V(0, 0, 0) STEP(0.8) same("floating", 0.2)
HRP.CFrame = CFrame.new(p.down.Position - V(0, 4, 0)) STEP(0.3) test("still below", API.state() == "below") BOT.move = V(1, 0, 0) for k = 1, 30 do STEP(1 / 60) if API.state() == "street" then break end end BOT.move = V(0, 0, 0) test("up through the puddle", API.state() == "street", API.state()) STEP(1.5) test("dry", MATE.rig.inWater ~= true and MATE.rig.wet.x < 0.05, MATE.rig.wet.x) stand() STEP(1) same("like you")''')
t('gliding','''
stand() HRP.CFrame = CFrame.new(-150, 2, 60) STEP(1.2) test("in the sky", HRP.Position.Y > 2000, HRP.Position.Y) local function glide(T) local s = 0 for k = 1, 150 do STEP(0.1) local v = HRP.AssemblyLinearVelocity.Y s = v > -16 and v < -10 and s + 0.1 or 0 if s >= T then return true end end end
test("you glide", glide(0.7)) test("they hang on their umbrella", MATE.rig.shownOpen == true and MATE.rig.G.h > 0.95 and MATE.rig.W.idle.x + MATE.rig.W.run.x < 0.05, ("%.2f"):format(MATE.rig.W.idle.x)) same("like you") BOT.move = V(1, 0, 0) STEP(0.6) same("flying along") BOT.move = V(0, 0, 0)
HRP.CFrame = CFrame.new(0, 3004.5, -6000) STEP(2) test("home again", HRP.Position.Y < 100, HRP.Position) stand() STEP(1) same("like you")''')
t('hooked','''
stand() MUTE = true local function say(mode, wet) RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, mode, wet, true, false, "", 200) STEP(0.6) end
for _, m in ipairs({"drag", "heave", "tow"}) do say(m, true) local w = MATE.rig.W test(m, (m == "tow" and w.tow.x + w.float.x or w[m].x) > 0.9 and MATE.rig.inWater == true, ("%.2f"):format(w[m].x)) end say("land", false) test("back on land", MATE.rig.W.idle.x > 0.9 and MATE.rig.inWater == false and MATE.rig.held) MUTE = false press("Umbrella") STEP(1) press("Umbrella") STEP(1.5)''')
t('in the boat','''
HRP.CFrame = CFrame.new(-78, 9, 20) STEP(1.5) local b = workspace.Fleet:GetChildren()[1] if b then b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(1) end test("you sit in it", b ~= nil and Boat.riding) test("so do they", MATE.rig.W.sit.x > 0.95, MATE.rig.W.sit.x) same("like you")
BOT.throttle = 1 STEP(1.5) BOT.steer = 1 STEP(1.2) test("leaning the same way", ME.rig.steer > 0.5 and MATE.rig.steer > 0.3, ("%.2f, %.2f"):format(ME.rig.steer, MATE.rig.steer)) BOT.steer = -1 STEP(1.5) test("and the other way", ME.rig.steer < -0.5 and MATE.rig.steer < -0.3, ("%.2f, %.2f"):format(ME.rig.steer, MATE.rig.steer))
BOT.throttle, BOT.steer = 0, 0 pick("Wave") STEP(0.4) test("waving from the boat", MATE.now and MATE.now.name == "Wave" and MATE.W.LArm > 0.9) STEP(3) local h = PLAYER.Character.Humanoid h.SeatPart.Occupant = nil h.Sit = false stand() STEP(1) test("out again", not Boat.riding and MATE.rig.W.sit.x < 0.05 and MATE.rig.W.idle.x > 0.9) same("like you")''')
t('umbrellas','''
stand() local function mine() return ME.rig.stick end local before = mine() tell("catch", "Old Trenchlight", 160) tell("sell") STEP(3) for i = 1, 12 do if LIST[i].price <= 100 and i > 1 then tell("umbrella", LIST[i].key) STEP(1.5) test(LIST[i].name, MATE.rig.openU.Size.X > 0 and #things():GetChildren() == 2 and MATE.rig.held == ME.rig.held) break end end test("yours is still the same", mine() == before)
for i, u in ipairs(LIST) do u.price = 0 KIT["Open" .. i].Core:SetAttribute("Which", i) KIT["Closed" .. i].Core:SetAttribute("Which", i) end local seen, lights = 0, 0 press("Umbrella") STEP(1) if not ME.rig.held then press("Umbrella") STEP(1) end
for i, u in ipairs(LIST) do tell("umbrella", u.key) STEP(0.1) local a = MATE.rig.openU if a:GetAttribute("Which") == i and MATE.rig.stick:GetAttribute("Which") == i then seen = seen + 1 end for _, g in ipairs({a, MATE.rig.stick}) do local l = g:FindFirstChildOfClass("PointLight") if u.fx and l and l.Range == 8 then lights = lights + 0.5 end end end test("all twelve", seen == 12, seen) local fx = 0 for _, u in ipairs(LIST) do if u.fx then fx = fx + 1 end end test("some of them glow, but not far", fx > 0 and lights == fx, lights)
STEP(1.5) test("the last one in their hand", MATE.rig.held and MATE.rig.G.h > 0.95) test("no old ones left", #things():GetChildren() == 2, #things():GetChildren())''')
t('a fish','''
stand() STEP(3) tell("catch", "Stormray", 40) STEP(0.4) local f = things():FindFirstChild("Stormray") test("held up", f ~= nil and MATE.prize ~= nil and MATE.W.LArm > 0.9) test("not your fish", workspace:FindFirstChild("Stormray") == nil and ME.prize == nil) test("no light in it", f and f:FindFirstChildOfClass("PointLight", true) == nil) STEP(3) test("then it's in the bag", things():FindFirstChild("Stormray") == nil and MATE.prize == nil) COUNT = {} STEP(1) test("without a sound", COUNT.pop == nil)''')
t('far away','''
stand() COUNTED = 0 STEP(1) local near = COUNTED OFF = V(100, 0, 0) STEP(0.5) COUNTED = 0 STEP(1) local mid = COUNTED OFF = V(145, 0, 0) STEP(0.5) COUNTED = 0 STEP(1) local far = COUNTED OFF = V(300, 0, 0) STEP(0.5) COUNTED = 0 STEP(1) test("less and less often", near >= 59 and mid < 45 and mid > 20 and far < 30 and far > 14 and COUNTED == 0, near .. ", " .. mid .. ", " .. far .. ", " .. COUNTED)
MUTE = true RS.PoseRemote.OnServerEvent:Fire(MATEPLAYER, "sit", false, false, false, "", 300) STEP(2) test("not from here", MATE.rig.W.sit.x < 0.05) OFF = V(0, 0, 0) STEP(0.1) test("back in sight, sitting at once", MATE.rig.W.sit.x > 0.95 and MATE.rig.G.h < 0.05, MATE.rig.W.sit.x) MUTE = false press("Umbrella") STEP(1) press("Umbrella") STEP(1.5) same("in step again")''')
t('dying and leaving','''
local first, c = MATE, MATEPLAYER.Character c.Humanoid.Health = 0 STEP(0.1) COUNTED = 0 STEP(0.5) test("nobody moves the dead", COUNTED == 0, COUNTED) body() STEP(1) test("a new body, a new umbrella", MATE ~= first and #things():GetChildren() == 2 and MATE.rig.stick.Parent ~= nil) press("Umbrella") STEP(1) press("Umbrella") STEP(1.5) same("like you")
pick("Nap") STEP(1.5) local last = MATEPLAYER.Character MATEPLAYER.Character = nil game:GetService("Players").PlayerRemoving:Fire(MATEPLAYER) last:Destroy() STEP(0.2) test("nothing stays behind", #things():GetChildren() == 0) local z = 0 for _, g in ipairs(PLAYER.PlayerGui:GetChildren()) do if g.Name == "Zzz" then z = z + 1 end end test("only you snore", z == 1, z) COUNTED = 0 STEP(1) test("all quiet", COUNTED == 0)''')
t('not too talkative','''
stand() STEP(1) SAIDN = 0 STEP(5) test("nothing new, nothing said", SAIDN == 0, SAIDN) for k = 1, 100 do press("Umbrella") end test("ten times a second at most", SAIDN <= 55 and SAIDN > 20, SAIDN) STEP(0.3) local c = PLAYER.Character test("the server knows the last one", c:GetAttribute("Held") == (ME.rig.held == true) and c:GetAttribute("Open") == (ME.rig.open == true))''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
