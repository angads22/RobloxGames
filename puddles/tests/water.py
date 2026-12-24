# every kind of water: does it take you somewhere, and do you get back?
# all of it, or one part: water.py sky, water.py ways, water.py boats, water.py job
import subprocess,sys
if len(sys.argv)<2: # each part starts a new game, so they can't get in each other's way
    for q in [subprocess.Popen([sys.executable,__file__,p]) for p in ('sky','ways','boats','job')]: q.wait()
    sys.exit()
part=sys.argv[1]
from bot import *
if part=='boats': x('''BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end
HRP.CFrame = CFrame.new(-150, 2, 60) STEP(1.5) local p = HRP.Position EARLY = Guide.active and p.Y > 2 and p.Y < 100 and API.state() == "street" EARLYAT = tostring(p)''')
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end UI.gui.Skip.Activated:Fire() STEP(4)')
x('''
V = Vector3.new GOOD, BAD = 0, 0
Other = require(PLAYER.PlayerScripts.PuddleOther)
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more and "  (" .. tostring(more) .. ")" or "")) end
function where() local p = HRP.Position for k, w in pairs({Sky = V(0, 3000, -6000), Bath = V(3000, 3000, -6000), Glow = V(-3000, 3000, -6000)}) do if (w - p).Magnitude < 600 then return k end end return p.Y < -98 and "below" or p.Y < -30 and "hole" or "islands" end
function put(p) HRP.CFrame = CFrame.new(p) end
function coins() return tonumber(UI.root.Corner.Coins.Text) end
function card() return UI.root.Arrive:GetChildren()[1].Text .. " / " .. UI.root.Arrive:GetChildren()[2].Text end
function saved() return SHOW(STORE.data.User_1.done) end
DRY = V(-34, 8, 36) put(DRY) STEP(1.5)''')
def t(name,code,of):
    if part!=of: return
    print(name); 
    if not x(code): L.execute('BAD = BAD + 1')
t('the sea',r'''
test("from home you don't see the other worlds", #workspace.Worlds:GetChildren() == 0, #workspace.Worlds:GetChildren()) local c0 = coins() put(V(-150, 2, 60)) STEP(1.2) test("the sea takes you to the sky", where() == "Sky", card()) local k = workspace.Worlds:GetChildren() test("only the world you're in is there", #k == 1 and k[1].Name == "Sky", #k) STEP(2) test("20 coins for a new world", coins() >= c0 + 18, c0 .. " -> " .. coins())
local fastest, hung = 0, 0 for k = 1, 80 do STEP(0.25) local v = HRP.AssemblyLinearVelocity.Y if v > -16 and v < -10 then hung = hung + 0.25 end if PLAYER.Character.Humanoid.FloorMaterial ~= Enum.Material.Air then break end end
test("the umbrella holds you", hung > 1, hung .. " s of gliding") test("you land on an island", PLAYER.Character.Humanoid.FloorMaterial ~= Enum.Material.Air and where() == "Sky", tostring(HRP.Position))
local n = {} for _, f in ipairs(Fish.list) do n[f.kind.name] = (n[f.kind.name] or 0) + 1 end test("fish fly here", #Fish.list > 10, SHOW(n))
-- catch one
local pull = game:GetService("ReplicatedStorage").PuddleInput.Pull local f = Fish.list[1] f.pos = HRP.Position + V(12, 9, 0) BOT.aim = f.pos pull.Pressed:Fire() STEP(0.2) test("hooked in the air", API.hooked() ~= nil) f = API.hooked()
local share = 1 for k = 1, 400 do if not API.hooked() or API.tired() then break end local g = API.grip() if g < 34 then pull.Released:Fire() elseif g > 80 then pull.Pressed:Fire() end STEP(0.1) end pull.Released:Fire() BOT.aim = nil
test("tired out", API.tired() or UI.root.Big.Text:match("You caught") ~= nil, UI.root.Big.Text) local c1 = coins() for k = 1, 120 do STEP(0.25) if not API.hooked() then break end if where() ~= "Sky" then break end end STEP(2) test("caught when you land, or dropped if you fell off", not API.hooked(), where() .. ", " .. UI.root.Big.Text .. ", " .. c1 .. " -> " .. coins())''','sky')
t('falling out of the sky',r'''
if where() ~= "Sky" then put(V(-150, 2, 60)) STEP(3) end put(V(330, 2950, -6000)) for k = 1, 80 do STEP(0.25) if where() ~= "Sky" then break end end STEP(1) test("you fall back home", where() == "islands", tostring(HRP.Position)) test("onto dry land", HRP.Position.Y > 2 and API.state() == "street") STEP(4) test("and stay there", where() == "islands") test("gravity is normal again", workspace.Gravity == 196.2, workspace.Gravity)
put(V(-150, 2, 60)) STEP(1.2) local c = coins() STEP(3) test("second time: no more coins", coins() == c, card()) put(V(0, 3004.5, -6000)) STEP(2) test("the pond takes you home", where() == "islands", where())''','sky')
t('the sand around the puddles',r'''
-- a puddle's window is thrown out when you are far away. The ring of sand has to be as big as before when it comes back, or you see the window's corners
put(DRY) STEP(6) local full, n, bad = {}, 0, {} for _, p in ipairs(World.puddles) do if p.street and p.street.rim then full[p] = p.street.rimScale n = n + 1 end end test("puddles with a ring", n > 2, n)
for p in pairs(full) do p.size = 3 end STEP(0.03) put(V(-150, 2, 60)) STEP(3) local gone = true for p in pairs(full) do gone = gone and not p.street end test("off to the sky, their windows are gone", where() == "Sky" and gone)
put(V(330, 2880, -6000)) STEP(8) n = 0 for p, k in pairs(full) do if p.street then n = n + 1 if math.abs(p.street.rimScale - k) > 0.01 then table.insert(bad, string.format("%.2f of %.2f", p.street.rimScale, k)) end end end test("the rings are as big as before when you come back", n > 2 and #bad == 0, n .. " puddles " .. table.concat(bad, ", "))''','sky')
t('warm air',r'''put(V(-150, 2, 60)) STEP(1.5) local l = Other.places.Sky.lifts[1] put(l.at + V(0, 2, 0)) local top = -1e9 for k = 1, 40 do STEP(0.1) top = math.max(top, HRP.Position.Y) end test("warm air carries you above the island", top > l.top - 8, top - l.at.Y) put(V(0, 3004.5, -6000)) STEP(2)''','sky')
for kind,to in (('barrel','Bath'),('bucket','Bath'),('well','Bath'),('fall','Glow'),('tank','Bath')):
    t(kind,r'''local w for _, q in ipairs(Other.ways) do if q.kind == "%s" and q.to == "%s" and q.isle.key == "Home" then w = q end end if not w then test("there is one at home", false) return end
    local side = w.kind == "fall" and w.cf.LookVector * 9 or w.kind == "tank" and V(0, 0, 9) or V(w.r + 4, 0, 0) put(w.at + side + V(0, 3, 0)) STEP(1.5) local stood = HRP.Position
    if w.kind == "fall" then BOT.look = -w.cf.LookVector BOT.move = BOT.look STEP(1.5) BOT.move = V(0, 0, 0) else put(w.at + V(0, w.kind == "well" and 2.5 or 5, 0)) STEP(1) end STEP(0.4) test("%s", where() == "%s", where() .. ", " .. card()) STEP(3) test("you're swimming", API.inSea(), tostring(HRP.Position - Other.places.%s.center))
    test("creatures", #Fish.list > 8, #Fish.list) local e for _, q in ipairs(Other.places.%s.ways) do if q.to == "Home" then e = q end end put(e.at + V(0, 1, 0)) STEP(1) test("back home, next to where you left", where() == "islands" and (HRP.Position - stood).Magnitude < 9, (HRP.Position - stood).Magnitude) STEP(3) test("not back in by accident", where() == "islands")'''%(kind,to,kind+' takes you to '+to,to,to,to),'ways')
t('a catch in the bath',r'''local pull = game:GetService("ReplicatedStorage").PuddleInput.Pull PLAYER.Character.HumanoidRootPart.CFrame = CFrame.new(DRY) STEP(1) local w for _, q in ipairs(Other.ways) do if q.kind == "well" and q.isle.key == "Home" then w = q end end put(w.at + V(0, 4, 0)) STEP(4)
BOT.look = V(0.3, -1, 0).Unit BOT.move = V(1, 0, 0) STEP(1.5) BOT.move = V(0, 0, 0) test("under water", API.under(), tostring(HRP.Position)) local f = Fish.list[1] f.pos = HRP.Position + V(10, 0, 0) BOT.aim = f.pos pull.Pressed:Fire() STEP(0.1)
for k = 1, 500 do if not API.hooked() or API.tired() then break end local g = API.grip() if g < 34 then pull.Released:Fire() elseif g > 80 then pull.Pressed:Fire() end STEP(0.1) end pull.Released:Fire() BOT.aim = nil test("tired", API.tired(), UI.root.Big.Text) BOT.look = V(0.05, 1, 0).Unit BOT.move = V(1, 0, 0) for k = 1, 60 do STEP(0.1) if not API.hooked() then break end end BOT.move = V(0, 0, 0) STEP(0.3) test("landed at the surface", UI.root.Big.Text:match("You caught") ~= nil, UI.root.Big.Text) 
STEP(1) BOT.look = V(0.3, -1, 0).Unit BOT.move = V(1, 0, 0) STEP(1) BOT.move = V(0, 0, 0) for k = 1, 200 do STEP(0.5) if where() ~= "Bath" then break end end test("out of breath: home", where() == "islands", UI.root.Big.Text)''','ways')
t('looking into the water',r'''function window(at) for _, g in ipairs(PLAYER.PlayerGui:GetChildren()) do if g.Name == "PuddleWindow" and g.Adornee and (g.Adornee.Position - at).Magnitude < 1 then return g end end end
for _, kind in ipairs({"barrel", "bucket", "well"}) do local w for _, q in ipairs(Other.ways) do if q.kind == kind and q.isle.key == "Home" then w = q end end
    put(w.at + V(15, 6, 0)) STEP(0.4) local g, view = window(w.at) for _, c in ipairs(g:GetDescendants()) do if c.ClassName == "ViewportFrame" then view = c end end
    local under, duck, far, top, n = g.Adornee.Position - V(0, 400, 0), 0, 0, -1e9, 0 local eye = workspace.CurrentCamera.CFrame.Position
    test("you see into the " .. kind .. " from " .. math.floor(((eye - w.at) * V(1, 0, 1)).Magnitude) .. " studs away", view.Visible and view.CurrentCamera.CFrame.Position.Y < -300, tostring(view.Size))
    for _, p in ipairs(view:GetDescendants()) do if p:IsA("BasePart") and (p.Name == "Duck" or p.Name == "Tub" or p.Name == "Foam" or p.Name == "Water") then n = n + 1 top = math.max(top, p.Position.Y + p.Size.Y / 2 - under.Y) if p.Name == "Duck" then duck = duck + 1 far = math.max(far, ((p.Position - under) * V(1, 0, 1)).Magnitude) end end end
    test("in the " .. kind .. " floats a duck", duck == 5 and far < 1.6, duck .. " pieces, at most " .. string.format("%.1f", far) .. " from the middle, " .. n .. " parts") test("all of it is under the water", top < 0 and top > -2, string.format("%.2f", top))
    local corner, out = g.Adornee.Size.X / 2 * 2 ^ 0.5, 0 for _, p in ipairs(w.part.Parent:GetChildren()) do if p.Name == "Edge" or p.Name == "Stone" and p.Position.Y > w.at.Y - 0.3 then out = math.max(out, ((p.Position - w.at) * V(1, 0, 1)).Magnitude + p.Size.Z / 2) end end
    test("the corners of the water end under the edge", corner < out, string.format("%.2f of %.2f", corner, out)) end
test("and the bath itself isn't there", #workspace.Worlds:GetChildren() == 0)
put(V(-150, 2, 60)) STEP(4) local w for _, q in ipairs(Other.places.Sky.ways) do if q.kind == "pond" then w = q end end put(w.at + V(16, 5, 16)) STEP(0.4)
local g, out, low, n = window(w.at), 1e9, 1e9, 0 for _, p in ipairs(w.part.Parent:GetChildren()) do if p.Name == "Edge" then n = n + 1 out = math.min(out, ((p.Position - w.at) * V(1, 0, 1)).Magnitude + p.Size.Z / 2) low = math.min(low, p.Position.Y + p.Size.Y / 2) end end
local corner = g and g.Adornee.Size.X / 2 * 2 ^ 0.5 or 99 test("the corners of the pond in the sky end under its edge", n == 16 and corner < out and g.Adornee.Position.Y < low, string.format("%d pieces, %.2f of %.2f, water at %.2f under %.2f", n, corner, out, g and g.Adornee.Position.Y or 0, low))''','ways')
t('grass where a well goes',r'''local kit, was, tufts = game:GetService("ReplicatedStorage").LowPolyKit, {}, {} for _, w in ipairs(Other.ways) do if w.isle.key == "Home" and (w.kind == "well" or w.kind == "barrel" or w.kind == "bucket") then was[w.kind] = w.at
    local m = kit.Tuft1:Clone() for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.CFrame = CFrame.new(w.at.X + 0.5, w.at.Y - 1, w.at.Z) p.CanQuery = false end end m.Parent = w.isle.top tufts[w.kind] = m:FindFirstChildWhichIsA("BasePart") end end
local done task.spawn(function() require(game:GetService("ServerStorage").WorldOther).ways() done = true end) for k = 1, 100 do STEP(0.1) if done then break end end
for kind, at in pairs(was) do local new = World.Home.top.Props["Way_" .. kind].Way.Position test("built again, the " .. kind .. " stands where it stood", (new - at).Magnitude < 0.01, tostring(new)) local d = ((tufts[kind].Position - at) * V(1, 0, 1)).Magnitude test("and the grass moved over", d > (kind == "well" and 5.8 or 2.8) and d < 9, d) end''','ways')
t('boats',r'''if EARLY ~= nil then test("in the tutorial the sea puts you back on land", EARLY, EARLYAT) end put(V(-78, 9, 20)) STEP(1) local b = workspace.Fleet:GetChildren()[1] if not b then test("a boat", false) return end b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) test("riding", Boat.riding)
BOT.jump = true STEP(0.5) BOT.jump = false test("hop out at the dock: you stand on the dock", (HRP.Position - World.Home.dock:GetAttribute("Stand")).Magnitude < 6 and where() == "islands", tostring(HRP.Position)) STEP(2)
b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.4) local h = World.holes[3] b.PrimaryPart.CFrame = CFrame.new(h.at + V(10, 0.2, 4)) STEP(0.5) BOT.jump = true STEP(0.6) BOT.jump = false STEP(1) test("a blue hole pulls you down", where() == "hole", tostring(HRP.Position) .. ", " .. card()) STEP(2) test("deep creatures", #Fish.list > 4 and Fish.zone().key == "Hole", #Fish.list)
BOT.look = V(0.05, 1, 0).Unit BOT.move = V(1, 0, 0) for k = 1, 60 do STEP(0.2) if API.state() == "street" then break end end BOT.move = V(0, 0, 0) STEP(1.5) test("back in your boat", Boat.riding and API.state() == "street", tostring(HRP.Position))
b.PrimaryPart.CFrame = CFrame.new(-150, 0.2, 300) STEP(0.5) BOT.jump = true STEP(0.6) BOT.jump = false STEP(1) test("open sea: the sky", where() == "Sky") put(V(330, 2880, -6000)) STEP(3) test("and back in your boat", Boat.riding, tostring(HRP.Position)) BOT.jump = true STEP(0.5) BOT.jump = false STEP(2)''','boats')
t('the canal in town',r'''local f = workspace.World.Town:GetAttribute("Frame") put(CFrame.new(World.shore(World.Town)).p) STEP(4) put(f * V(70, 1, 51)) STEP(1.5) test("the town under the water", where() == "below", tostring(HRP.Position))''','sky')
t('the job board',r'''local top = World.Town.top local pr = top:FindFirstChild("JobPrompt", true) test("it stands in town", pr ~= nil) put(pr.Parent.Position + V(0, 3, 0)) STEP(3) local S = require(PLAYER.PlayerScripts.PuddleSave) local J = require(PLAYER.PlayerScripts.PuddleJobs)
game:GetService("ProximityPromptService").PromptTriggered:Fire(pr) STEP(0.6) test("you get a job", J.job ~= nil and UI.root.Big.Text:match("^Wanted") ~= nil, UI.root.Big.Text) test("the board shows it", J.job and pr.ObjectText:match("0 of") ~= nil, pr.ObjectText)
local j = J.job local k = Fish.KINDS[j.fish] for _ = 1, j.n do S.tell("catch", j.fish, k.kg[1]) STEP(6) end S.tell("load") STEP(1) test("done", J.job == nil and pr.ObjectText == "Job board", pr.ObjectText)''','job')
t('saving',r'''STEP(130) print("  " .. saved()) test("worlds are remembered", saved():match("world_Hole=true") ~= nil and saved():match("world_Sky=true") ~= nil)''','boats')
print('GOOD',L.eval('GOOD'),'WRONG',L.eval('BAD'))
