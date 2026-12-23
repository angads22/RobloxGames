# the jungle: the gate on the beach, the curtain, the chests and the way home. And the graphics menu
# all of it, or one part: jungle.py visit, jungle.py sail (there by boat), jungle.py menu, jungle.py low, jungle.py mix (someone comes back who chose low or an own mix last time)
import subprocess,sys
if len(sys.argv)<2:
    for q in [subprocess.Popen([sys.executable,__file__,p]) for p in ('visit','sail','menu','low','mix')]: q.wait()
    sys.exit()
part=sys.argv[1]
KEPT={'low':'{level = 1, far = 3, plants = 3, shade = true, glow = true, sway = true, dust = true, speed = false}','mix':'{level = 5, far = 1, plants = 4, shade = false, glow = false, sway = true, dust = false, speed = true}'}
if part in KEPT:
    import uitest
    old=uitest.client
    def client():
        L=old(); L.execute('STORE.data = {User_1 = {coins = 5, umbrella = "Old", umbrellas = {Old = true}, boats = {Driftwood = true}, isles = {}, bag = {}, done = {gift = true, tutorial = true}, look = {pc = %s}}}'%KEPT[part]); return L
    uitest.client=client
from bot import *
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end if UI.gui:FindFirstChild("Skip") then UI.gui.Skip.Activated:Fire() end STEP(4)')
x('''
V = Vector3.new GOOD, BAD = 0, 0
Other = require(PLAYER.PlayerScripts.PuddleOther) Graphics = require(PLAYER.PlayerScripts.PuddleGraphics) AT = require(game:GetService("ReplicatedStorage").JungleMap).AT
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
function hum() return PLAYER.Character.Humanoid end
function wild() return (HRP.Position - AT).Magnitude < 1000 end
function home() return HRP.Position.Y > 2 and HRP.Position.Y < 100 and API.state() == "street" end
function put(p) HRP.CFrame = CFrame.new(p) end
function coins() return tonumber(UI.root.Corner.Coins.Text) end
function card() return UI.root.Arrive:GetChildren()[1].Text .. " / " .. UI.root.Arrive:GetChildren()[2].Text end
function curtain() local c = UI.gui:FindFirstChild("Curtain") return c and c:FindFirstChild("Frame") and c.Frame.Word.Text or nil end
for _, w in ipairs(Other.ways) do if w.to == "Jungle" then GATE = w end end
function go() put(GATE.at + V(9, 3, -9)) STEP(0.6) put(GATE.at) STEP(0.4) end -- from the beach next to it
DRY = V(-34, 8, 36) put(DRY) STEP(1.5)''')
def t(name,code,of):
    if part!=of: return
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
t('the way in',r'''
test("there is a gate on the beach", GATE ~= nil and GATE.isle.key == "Home") test("nothing of the jungle at home, even on ultra", #workspace.Worlds:GetChildren() == 0 and Graphics.now() ~= nil) local c0 = coins() JUNGLE.ready = false go()
test("it takes you to the jungle", wild(), tostring(HRP.Position)) local k = workspace.Worlds:GetChildren() test("only the jungle is there", #k == 1 and k[1].Name == "Jungle", #k)
test("a curtain hides the growing forest", curtain() == "Growing the forest...", curtain()) test("you stand still behind it", hum().WalkSpeed > 0 and hum().WalkSpeed < 1 and hum().JumpHeight == 0, hum().WalkSpeed)
STEP(3) test("20 coins", coins() == c0 + 20, c0 .. " -> " .. coins()) test("it waits for the forest", curtain() ~= nil and Other.behind) test("no title yet", not UI.root.Arrive.Visible or not card():match("The Jungle"), card()) JUNGLE.ready = true STEP(1.2) test("then it opens", curtain() == nil and not Other.behind) test("the samples are put away", JUNGLE.calls.reveal == 1, JUNGLE.calls.reveal)
test("you can walk", hum().WalkSpeed > 15 and hum().JumpHeight > 5, hum().WalkSpeed) test("and look at the camp", HRP.CFrame.LookVector:Dot(V(-0.5, 0, -0.87)) > 0.95, tostring(HRP.CFrame.LookVector)) test("the title", card() == "The Jungle / New world!  +20 coins", card())
STEP(1.5) test("the server has it", STORE.data.User_1.done.world_Jungle ~= nil or coins() == c0 + 20) test("you stand on the ground", hum().FloorMaterial ~= Enum.Material.Air and wild(), tostring(HRP.Position - AT)) test("gravity is normal", workspace.Gravity == 196.2, workspace.Gravity)''','visit')
t('the chests',r'''
local n = 0
for _, c in ipairs(World.chests) do if (c.at - AT).Magnitude < 1000 then n = n + 1 put(c.at + V(3, 4, 0)) STEP(1.5) local pr for _, d in ipairs(workspace:GetDescendants()) do if d.Name == "OpenChest" and d.Enabled and (d.Parent.Position - c.at).Magnitude < 6 then pr = d end end
	local a = coins() if pr then pr.Triggered:Fire(PLAYER) end STEP(3) test("chest " .. n .. ": " .. c.worth, pr ~= nil and pr.ObjectText == "Old chest" and coins() == a + c.worth, a .. " -> " .. coins()) if pr then pr.Triggered:Fire(PLAYER) STEP(1) test("only once", coins() == a + c.worth, coins()) end end end
test("five chests", n == 5, n)''','visit')
t('and home again',r'''
put(Other.places.Jungle.ways[1].at) STEP(1) test("the water takes you home", home(), tostring(HRP.Position)) test("next to the gate", (HRP.Position - GATE.at).Magnitude < 30, (HRP.Position - GATE.at).Magnitude) test("and you look away from it", HRP.CFrame.LookVector:Dot(((HRP.Position - GATE.at) * V(1, 0, 1)).Unit) > 0.5) test("the jungle is gone", #workspace.Worlds:GetChildren() == 0) test("no curtain at home", curtain() == nil)
STEP(4) test("you stay there", home(), tostring(HRP.Position)) local c = coins() go() STEP(1.5) test("second time: no coins", wild() and coins() == c and card() == "The Jungle / ", card()) test("and no waiting", curtain() == nil)
put(AT + V(96, 24, 296)) STEP(1.5) local spot = HRP.Position put(AT + V(300, -94, 300)) STEP(1) test("falling out of the world: back where you stood", wild() and (HRP.Position - spot).Magnitude < 8, tostring(HRP.Position - spot)) STEP(3)
put(Other.places.Jungle.ways[1].at) STEP(2) test("home again", home())''','visit')
t('when it goes wrong',r'''
JUNGLE.ready = false go() STEP(10) test("a very slow one: still waiting after 10 seconds", curtain() ~= nil) STEP(4) test("but never longer than 12", curtain() == nil and hum().WalkSpeed > 15, hum().WalkSpeed) put(Other.places.Jungle.ways[1].at) STEP(5) test("home", home())
go() STEP(2) test("behind the curtain", curtain() ~= nil and wild()) hum().Health = 0 hum().Died:Fire() STEP(2) PLAYER.Character:Destroy() local b = BODY(DRY) PLAYER.Character = b HRP = b.HumanoidRootPart PLAYER.CharacterAdded:Fire(b) STEP(2)
test("a new body: the curtain is gone", curtain() == nil and not Other.behind) test("and you can walk", home() and hum().WalkSpeed > 10 and hum().JumpHeight > 5, hum().WalkSpeed) JUNGLE.ready = true STEP(3) go() STEP(1.5) test("the gate still works", wild() and curtain() == nil and hum().WalkSpeed > 15, hum().WalkSpeed)''','visit')
t('there by boat',r'''
local AIR = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere") local dens, sea = AIR.Density, workspace.Terrain.WaterColor
local far = workspace.World:FindFirstChild("FarSea") if not far then far = Instance.new("Folder") far.Name = "FarSea" far.Parent = workspace.World end
BOTON = false put(V(-78, 9, 20)) STEP(1) b = workspace.Fleet:GetChildren()[1] test("a boat at home", b ~= nil) b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) test("riding", Boat.riding)
PIER = Other.places.Jungle.folder:FindFirstChild("BoatSpot", true) local starts = JUNGLE.calls.start or 0
function boatTo(p, look) local d = look or (PIER.Position - p) Boat.heading = math.atan(-d.X, -d.Z) b.PrimaryPart.CFrame = CFrame.new(p) * CFrame.Angles(0, Boat.heading, 0) end
boatTo(V(470, 0.2, -500)) STEP(1) local d = Other.coast(HRP.Position) test("out at sea", d < -300 and API.state() == "street", d) test("the forest grows while you're still out there", (JUNGLE.calls.start or 0) == starts + 1 and #workspace.Worlds:GetChildren() == 1) test("no curtain", curtain() == nil) test("the samples are tiny", (JUNGLE.calls.tiny or 0) > 0) STEP(2) C0 = coins()
BOT.throttle = 1 local mid, stops, last for k = 1, 240 do local p = Boat.model.PrimaryPart.Position local d = (PIER.Position - p) * V(1, 0, 1) if d.Magnitude < 30 then break end
	local want = math.atan(-d.X, -d.Z) local e = (want - Boat.heading + math.pi) % (2 * math.pi) - math.pi BOT.steer = math.clamp(-e * 2, -1, 1) BOT.look = V(-math.sin(Boat.heading), -0.2, -math.cos(Boat.heading)).Unit STEP(0.25)
	local q = Other.coast(HRP.Position) if q > -250 and not mid then mid = AIR.Density end if q > -119 and not last then last = API.state() CARD = card() end end
BOT.throttle, BOT.steer = 0, 0 test("the light changes on the way", mid and mid > dens + 0.005 and mid < 0.309, mid) test("near the coast you're in the jungle", last == "other", last) test("still in your boat", Boat.riding) test("the title", CARD == "The Jungle / New world!  +20 coins", CARD) test("never a curtain", curtain() == nil)
STEP(3) test("20 coins", coins() == C0 + 20, C0 .. " -> " .. coins()) test("you got to the pier", ((Boat.model.PrimaryPart.Position - PIER.Position) * V(1, 0, 1)).Magnitude < 44, tostring(Boat.model.PrimaryPart.Position - PIER.Position)) test("the light of the jungle", AIR.Density > 0.3, AIR.Density) test("the sea is still blue off the beach", workspace.Terrain.WaterColor == sea or workspace.Terrain.WaterColor.B > 0.25, tostring(workspace.Terrain.WaterColor))
BOT.jump = true STEP(0.5) BOT.jump = false STEP(1) test("hop out: you stand on the pier", (HRP.Position - PIER:GetAttribute("Stand")).Magnitude < 6 and not Boat.riding and hum().WalkSpeed > 15, tostring(HRP.Position - PIER:GetAttribute("Stand")))''','sail')
t('the pier',r'''
b = workspace.Fleet:GetChildren()[1] local pr = PIER:FindFirstChild("DockPrompt") pr = pr and pr:FindFirstChild("DockPrompt") test("you can call a boat there", pr ~= nil)
if pr then b.PrimaryPart.CFrame = CFrame.new(900, 0.2, -500) STEP(0.5) game:GetService("ProximityPromptService").PromptTriggered:Fire(pr) STEP(0.4) test("the board opens", UI.anyOpen() == "Boats", UI.anyOpen()) UI.root.Boats.Board.Buy.Activated:Fire() STEP(2) b = workspace.Fleet:GetChildren()[1] local off = b and b.PrimaryPart and (b.PrimaryPart.Position - PIER.Position) * V(1, 0, 1) test("it comes to the pier", off and off.Magnitude < 6, tostring(off)) UI.closeAll() STEP(0.4) end
b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) test("hop in", Boat.riding) boatTo(V(1300, 0.2, -500), V(-1, 0, 0.3)) STEP(1) test("out at sea it's the home sea again", API.state() == "street", API.state()) boatTo(PIER.Position + V(0, 0, 8)) STEP(1) test("back at the pier: no second title", API.state() == "other" and coins() == C0 + 20, API.state() .. " " .. coins()) BOT.jump = true STEP(0.5) BOT.jump = false STEP(5)''','sail')
t('swimming',r'''
local stand = PIER:GetAttribute("Stand") put(stand + V(0, 1, 0)) STEP(2) local shore = HRP.Position put(AT + V(-20, 1, 690)) STEP(2) local d = Other.coast(HRP.Position) test("near the coast you can swim", API.state() == "other" and d < 0 and d > -120 and HRP.Position.Y < 3, string.format("%s %.0f", API.state(), d))
put(AT + V(-20, 1, 830)) STEP(2.5) test("far out the sea pulls you down as ever", HRP.Position.Y > 2500 and card():match("Skyfall") ~= nil, tostring(HRP.Position)) JUNGLE.ready = false STEP(2) put(V(330, 2880, -6000)) STEP(3) test("it brings you back to the jungle's shore", wild() and (HRP.Position - shore).Magnitude < 8, tostring(HRP.Position - shore)) test("behind a curtain, the forest was asleep", curtain() == "Growing the forest...", curtain()) JUNGLE.ready = true STEP(1.5) test("then it opens", curtain() == nil and hum().WalkSpeed > 15) STEP(3) test("and you're still there", wild(), tostring(HRP.Position - shore))''','sail')
t('and the way back',r'''
local n = JUNGLE.calls.stop or 0 put(Other.places.Jungle.ways[1].at) STEP(1.5) test("the gate in the camp leads to the beach at home", home() and (HRP.Position - GATE.at).Magnitude < 30, tostring(HRP.Position)) STEP(1) test("the forest sleeps", (JUNGLE.calls.stop or 0) == n + 1) test("and nothing of it is left", #workspace.Worlds:GetChildren() == 0) local A = game:GetService("Lighting"):FindFirstChildOfClass("Atmosphere") test("the light of home", math.abs(A.Density - 0.27) < 0.001, A.Density) test("the sea of home", math.abs(workspace.Terrain.WaterTransparency - 0.2) < 0.001, workspace.Terrain.WaterTransparency)
UI.openMap(true) STEP(1) local names = {} for _, d in ipairs(UI.gui:GetDescendants()) do if d:IsA("TextLabel") and d.Text == "The Jungle" and d.Visible then table.insert(names, d) end end test("the jungle is on the map", UI.mapOpen() and #names > 0, #names) UI.closeAll() STEP(0.5)
local b2 = workspace.Fleet:GetChildren()[1] if b2 then b2.PrimaryPart.CFrame = CFrame.new(-92, 0.2, 20) put(V(-78, 9, 20)) STEP(1) b2.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) b = b2 boatTo(V(700, 0.2, -1436), V(0.2, 0, -1)) BOT.throttle, BOT.steer = 1, 0 STEP(3) test("the edge of the map still turns you around", math.abs(Boat.model.PrimaryPart.Position.Z) < 1500, tostring(Boat.model.PrimaryPart.Position)) BOT.throttle = 0 end''','sail')
t('the menu',r'''
local b, Q = UI.root.Graphics.Board, JUNGLE.Q local function lv() return select(3, Graphics.now()) end local function press(n) b[n].Activated:Fire() STEP(0.1) end
local button = UI.MapButton.Parent:FindFirstChild("GraphicsButton") button.Activated:Fire() STEP(0.4) test("the button opens it", UI.root.Graphics.Visible) test("automatic, from the top on a computer", select(2, Graphics.now()) == 0 and lv() == 4 and Q.shade == 2, lv())
press("Low") test("low: near, no shadows", Q.full < 60 and Q.shade == 0 and not Q.sway and not Q.dust, Q.full) test("no shadows from the sun either", game:GetService("Lighting").GlobalShadows == false) press("Ultra") test("ultra: far, all shadows", Q.full > 150 and Q.shade == 2 and Q.dust, Q.full) press("Medium") local f = Q.full press("shade") test("one thing differently: your own mix", select(2, Graphics.now()) == 5 and Q.shade == 0 and Q.full == f, Q.full)
STEP(3) local s = STORE.data.User_1 game:GetService("Players").PlayerRemoving:Fire(PLAYER) STEP(1) s = STORE.data.User_1.look test("saved for this kind of device", s.pc ~= nil and s.pc.level == 5 and s.pc.shade == false and s.pc.far == 2, SHOW(s))
game:GetService("ReplicatedStorage").PuddleInput.Map.Pressed:Fire() STEP(0.4) test("the map closes it", not UI.root.Graphics.Visible) UI.closeAll() STEP(0.4)''','menu')
t('it picks for you',r'''
local b, Q = UI.root.Graphics.Board, JUNGLE.Q local function lv() return select(3, Graphics.now()) end local shut = UI.MapButton.Parent.GraphicsButton
shut.Activated:Fire() STEP(0.4) b.Auto.Activated:Fire() STEP(0.4) UI.closeAll() put(DRY) STEP(25) test("smooth: it stays at the top", lv() == 4, lv()) STEP(7, 1 / 30) test("30 frames a second for a while: one down", lv() == 3, lv()) STEP(5, 1 / 30) test("then it waits before the next step", lv() == 3, lv()) STEP(12, 1 / 30) test("still slow: another one down", lv() == 2, lv())
STEP(2) go() STEP(2) test("the jungle counts for itself", wild() and lv() == 4, lv()) STEP(6, 1 / 20) test("no hurry while it's still loading", lv() == 4, lv()) STEP(9, 1 / 20) test("slow there: one down", lv() == 3, lv()) STEP(60, 1 / 10) test("it ends at low", lv() == 1 and Q.shade == 0, lv())
put(Other.places.Jungle.ways[1].at) STEP(2) test("home keeps its own", home() and lv() == 2, lv()) shut.Activated:Fire() STEP(0.4) b.High.Activated:Fire() STEP(0.4) UI.closeAll() STEP(40, 1 / 20) test("your own choice stays, however slow", select(2, Graphics.now()) == 3 and Q.full == 120, Q.full)''','menu')
t('low from last time',r'''
local Q, L = JUNGLE.Q, game:GetService("Lighting") test("your choice from last time", select(2, Graphics.now()) == 1, select(2, Graphics.now())) test("it counts", Q.full == 45 and Q.shade == 0 and not Q.sway and not Q.dust, Q.full) test("no shadows", L.GlobalShadows == false) test("no glow", not (L:FindFirstChildOfClass("BloomEffect") or {}).Enabled)
go() STEP(2) test("in the jungle too", wild() and Q.full == 45 and L.GlobalShadows == false, Q.full) UI.root.Graphics.Board.Auto.Activated:Fire() STEP(0.3) test("and you can still change it", select(2, Graphics.now()) == 0 and Q.full == 170, Q.full)''','low')
t('the mix from last time',r'''
local Q = JUNGLE.Q test("your own mix", select(2, Graphics.now()) == 5, select(2, Graphics.now())) test("every part of it", Q.full == 45 and Q.shrub == 215 and Q.shade == 0 and Q.sway and not Q.dust, SHOW(Q)) test("no shadows", game:GetService("Lighting").GlobalShadows == false)
UI.root.Graphics.Board.shade.Activated:Fire() STEP(3) test("change one thing, the rest stays", Q.shade > 0 and Q.full == 45 and Q.shrub == 215 and select(2, Graphics.now()) == 5, SHOW(Q))''','mix')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
