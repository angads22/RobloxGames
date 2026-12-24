# what lives and floats at sea (PuddleSea), and the horn
from bot import *
x('''
GOOD, BAD = 0, 0 HONKS = 0 METHODS({Play = function() HONKS = HONKS + 1 end, Stop = function() end})
S = PLAYER.PlayerScripts Sea = require(S.PuddleSea) Save = require(S.PuddleSave) V = Vector3.new FLAT = V(1, 0, 1)
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
SAILS, button = 0, UI.MapButton.Parent.HornButton local shout = UI.shout UI.shout = function(m, c) SHOUT = m return shout(m, c) end Save.listen(function(s) SERVERCOINS = s.coins end)
FOUND = {} local find = Sea.onFind Sea.onFind = function(n, at) FOUND[#FOUND + 1] = {n, at} return find(n, at) end
function things() local l = {} for _, m in ipairs(workspace.SeaLife:GetChildren()) do if m:IsA("Model") then l[#l + 1] = m end end return l end
function named(n) local l = {} for _, m in ipairs(things()) do if m.Name == n then l[#l + 1] = m end end return l end
function where(m) return (m:FindFirstChild("Core") or m:FindFirstChildWhichIsA("BasePart")).Position end
function off(p) local d = 1e9 for _, i in ipairs(World.isles) do d = math.min(d, ((i.at - p) * FLAT).Magnitude - i.r) end for _, h in ipairs(World.holes) do d = math.min(d, ((h.at - p) * FLAT).Magnitude - h.r) end return d end
function boatTo(p, dir) b.PrimaryPart.CFrame = CFrame.lookAt(p, p + dir) Boat.heading = math.atan(-dir.X, -dir.Z) end
function fine() for _, m in ipairs(things()) do for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then local q = p.CFrame.Position + p.CFrame.LookVector if q.Magnitude ~= q.Magnitude or q.Magnitude > 9000 then return false end end end end return true end
''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end')
t('in the tutorial','test("nothing to see yet", #things() == 0 and not button.Visible)')
x('UI.gui.Skip.Activated:Fire() STEP(6)')
t('on land','test("no horn without a boat", not button.Visible) test("nothing floats", Sea.count().finds == 0) Sea.honk() STEP(3) test("and nobody comes", Sea.count().dolphins == 0)')
t('in the boat','''
HRP.CFrame = CFrame.new(-78, 9, 20) STEP(1.5) b = workspace.Fleet:GetChildren()[1] b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.6) test("riding", Boat.riding) test("there's the horn", button.Visible)
boatTo(V(-250, 0.2, 330), V(1, 0, 0.12)) BOT.throttle = 1 STEP(1) local start, seen, n = os.clock(), {}, 0 for k = 1, 90 do STEP(0.5) for _, m in ipairs(things()) do if m:FindFirstChild("Mark") and not seen[m] then seen[m] = true n = n + 1 end end if n >= 3 then break end end test("things float ahead of you", n >= 3, ("%d after %.0f s"):format(n, os.clock() - start))
local near, high, signs = 1e9, -9, 0 for _, m in ipairs(things()) do if m.Name ~= "Dolphin" and m.Name ~= "Whale" then near = math.min(near, off(where(m))) high = math.max(high, math.abs(where(m).Y)) if m:FindFirstChild("Mark") then signs = signs + 1 end end end test("on open water", near > 20, ("%.0f studs off the coast"):format(near)) test("at the surface", high < 7, high) test("each has a mark above it", signs == Sea.count().finds, signs)
BOT.throttle = 0 STEP(1.5)''')
t('fishing them out','''
for k = 1, 3 do local m for _, q in ipairs(things()) do if q:FindFirstChild("Mark") then m = q end end if not m then for q = 1, 60 do BOT.throttle = 1 STEP(0.5) for _, w in ipairs(things()) do if w:FindFirstChild("Mark") then m = w end end if m then break end end BOT.throttle = 0 end
	STEP(1.2) local p, n, c = where(m) * FLAT, #FOUND, tonumber(UI.root.Corner.Coins.Text) test("not from far away", #FOUND == n) boatTo(p + V(3, 0.2, 6), V(0, 0, -1)) STEP(0.4) local got = FOUND[#FOUND] test("one more", #FOUND == n + 1, got and got[1]) STEP(2) test("it's aboard", m.Parent == nil) STEP(3) local worth = require(game:GetService("ReplicatedStorage").PuddleGoods).DRIFT[got[1]] test("worth " .. worth, tonumber(UI.root.Corner.Coins.Text) == c + worth, UI.root.Corner.Coins.Text) test("the server says so, too", SERVERCOINS == c + worth, SERVERCOINS)
	if got[1] == "Bottle" then test("a letter was in it", UI.root.Letter.Visible and #UI.root.Letter.Words.Text > 10, UI.root.Letter.Words.Text) STEP(6) test("read", not UI.root.Letter.Visible) else test("it tells you", SHOUT == "+" .. worth .. " coins!", SHOUT) end boatTo(p + V(60, 0.2, 60), V(1, 0, 0)) STEP(0.5) end
Sea.letter() STEP(0.6) local a = UI.root.Letter.Words.Text Sea.letter() STEP(7) test("the next letter is another one and stays its own time", UI.root.Letter.Visible and UI.root.Letter.Words.Text ~= a) STEP(2) test("then it's gone", not UI.root.Letter.Visible)''')
t('dolphins','''
boatTo(V(-250, 0.2, 330), V(1, 0, 0.12)) BOT.throttle = 1 for k = 1, 200 do if Sea.count().dolphins == 0 then break end STEP(0.5) end STEP(2) boatTo(V(-300, 0.2, 330), V(1, 0, 0.12)) press = function() button.Activated:Fire() end HONKS = 0 press() press() STEP(2.2) test("once, however often you press", HONKS == 1, HONKS) local n = Sea.count().dolphins test("they come when you honk", n >= 3 and n <= 5, n) test("each has a body", #named("Dolphin") == n)
STEP(4) local far, high, low, jump = 0, -9, 9, 0 for k = 1, 100 do STEP(0.05) for _, m in ipairs(named("Dolphin")) do local p = where(m) far = math.max(far, ((p - Boat.model.PrimaryPart.Position) * FLAT).Magnitude) high, low = math.max(high, p.Y), math.min(low, p.Y) end end test("next to the boat", far < 45, ("%.0f"):format(far)) test("they jump", high > 2 and high < 9, ("%.1f"):format(high)) test("and dive", low < -2, ("%.1f"):format(low)) test("all in one piece", fine())
BOT.throttle = 0 STEP(5) far = 0 for k = 1, 60 do STEP(0.05) for _, m in ipairs(named("Dolphin")) do far = math.max(far, ((where(m) - Boat.model.PrimaryPart.Position) * FLAT).Magnitude) end end test("around it when you wait", Sea.count().dolphins == n and far < 40, ("%.0f"):format(far))
boatTo(World.Maple.at * FLAT + V(-World.Maple.r - 12, 0.2, 0), V(0, 0, 1)) STEP(3.5) test("not into the shallows", Sea.count().dolphins == 0 and #named("Dolphin") == 0, Sea.count().dolphins)''')
t('the whale','''
boatTo(V(-250, 0.2, 330), V(1, 0, 0.12)) local w, kinds, met = nil, {}, nil for round = 1, 9 do for k = 1, 400 do STEP(0.5) w = Sea.count().whale if w then break end if k % 60 == 0 then boatTo(V(-250, 0.2, 330), V(1, 0, 0.12)) end end if not w then break end
	local m, low, high, way, first = named("Whale")[1], 99, -99, 0, nil STEP(0.1) if not kinds[w] then first = where(m) test("it " .. w, first ~= nil and off(first) > 40, ("%.0f studs away"):format(((first - Boat.model.PrimaryPart.Position) * FLAT).Magnitude)) end
	if w == "breathes" and not met then STEP(5) test("not known yet", not Sea.met) boatTo(where(m) * FLAT + V(40, 0.2, 0), V(0, 0, 1)) local c = SERVERCOINS STEP(0.5) met = Sea.met test("you met it", met and SHOUT == "You met the whale! +25 coins", SHOUT) STEP(1) test("25 coins", SERVERCOINS == c + 25, SERVERCOINS) end
	while m.Parent do STEP(0.05) if m.Parent then local y = where(m).Y low, high = math.min(low, y), math.max(high, y) if not fine() then test("in one piece", false) break end end end if not kinds[w] then test("   how high and how deep", w == "jumps" and high > 6 and high < 16 or w == "breathes" and high > -2.5 and high < 3 and low < -20, ("%.1f to %.1f"):format(low, high)) end kinds[w] = true if kinds.jumps and kinds.breathes then break end end
test("seen it both ways", kinds.jumps and kinds.breathes)''')
t('somewhere else','''
for k = 1, 80 do BOT.throttle = 1 STEP(0.5) if Sea.count().finds > 0 then break end end BOT.throttle = 0 boatTo(V(-88, 0.2, 26), V(0, 0, -1)) STEP(1) test("near the dock nothing is in the way", off(Boat.model.PrimaryPart.Position) < 0 or Sea.count().dolphins == 0) BOT.jump = true STEP(0.6) BOT.jump = false STEP(0.5) HRP.CFrame = CFrame.new(V(-34, 9, 36)) STEP(1) test("back on land: no horn", not button.Visible) local p for _, q in ipairs(World.puddles) do if q.isle.key == "Home" and q.n == 1 then p = q end end
for k = 1, 90 do if API.state() == "below" then break end HRP.CFrame = CFrame.new(p.up.Position + V(0, 3.4, 0)) STEP(0.1) end test("down in a puddle", API.state() == "below", API.state()) STEP(0.2) test("the sea is empty", #things() == 0, #things())''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
