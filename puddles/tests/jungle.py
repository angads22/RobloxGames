# the jungle: the gate on the beach, the curtain, the chests and the way home. And the graphics menu
# all of it, or one part: jungle.py visit, jungle.py menu, jungle.py low, jungle.py mix (someone comes back who chose low or an own mix last time)
import subprocess,sys
if len(sys.argv)<2:
    for q in [subprocess.Popen([sys.executable,__file__,p]) for p in ('visit','menu','low','mix')]: q.wait()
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
test("there is a gate on the beach", GATE ~= nil and GATE.isle.key == "Home") test("nothing of the jungle at home", #workspace.Worlds:GetChildren() == 0) local c0 = coins() JUNGLE.ready = false go()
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
put(AT + V(960, 10, 0)) STEP(2) test("too far out: the sea takes you home", home(), tostring(HRP.Position)) STEP(3)
go() STEP(1.5) put(AT + V(300, 4, 300)) for k = 1, 40 do STEP(0.25) if not wild() then break end end STEP(1) test("falling out of the world takes you home", home(), tostring(HRP.Position)) STEP(3)''','visit')
t('when it goes wrong',r'''
JUNGLE.ready = false go() STEP(10) test("a very slow one: still waiting after 10 seconds", curtain() ~= nil) STEP(4) test("but never longer than 12", curtain() == nil and hum().WalkSpeed > 15, hum().WalkSpeed) put(Other.places.Jungle.ways[1].at) STEP(5) test("home", home())
go() STEP(2) test("behind the curtain", curtain() ~= nil and wild()) hum().Health = 0 hum().Died:Fire() STEP(2) PLAYER.Character:Destroy() local b = BODY(DRY) PLAYER.Character = b HRP = b.HumanoidRootPart PLAYER.CharacterAdded:Fire(b) STEP(2)
test("a new body: the curtain is gone", curtain() == nil and not Other.behind) test("and you can walk", home() and hum().WalkSpeed > 10 and hum().JumpHeight > 5, hum().WalkSpeed) JUNGLE.ready = true STEP(3) go() STEP(1.5) test("the gate still works", wild() and curtain() == nil and hum().WalkSpeed > 15, hum().WalkSpeed)''','visit')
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
