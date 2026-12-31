# selling, the fish of the day, the upgrades and Plop's coins: first the server on its own, then the stalls and the window on your screen
import sys
if sys.argv[1:]==['server']:
    import io,contextlib
    with contextlib.redirect_stdout(io.StringIO()): import saves
    t,L=saves.t,saves.L
    L.execute('PASS, FAILS = 0, 0')
    t('selling','''
local s = SERVER() local p = s.join(1) STEP(0.5) local W = GOODSLIST.wanted(os.time())
local a = s.say(p, "sell") check("nothing to sell", a.coins, 0) check("not sold yet", a.done.sold, nil)
s.say(p, "catch", "Stormray", 46) STEP(9) p.root.Position = V(5000, 5, 5000) a = s.say(p, "sell") check("not out at sea", a.coins, 0) check("still have it", #a.bag, 1)
p.root.Position = V(300, 5, -400) a = s.say(p, "sell") check("sold in town", a.coins, W == "Stormray" and 156 or 78) check("gone", #a.bag, 0) check("knows how", a.done.sold, true) check("not twice", s.say(p, "sell").coins, a.coins)
local c = a.coins local k = GOODSLIST.FISH[W] STEP(9) s.say(p, "catch", W, k.kg[1]) check("the fish of the day pays double", s.say(p, "sell").coins, c + 2 * GOODSLIST.worth(k, k.kg[1]))
local seen = {} for d = 0, 60 do local n = GOODSLIST.wanted(d * 86400) assert(GOODSLIST.FISH[n], n) seen[n] = true end local n = 0 for _ in pairs(seen) do n = n + 1 end check("every job fish gets its day", n, #GOODSLIST.JOBS)''')
    t('a full bag','''
local s = SERVER() local p = s.join(2) STEP(0.5) s.say(p, "catch", "Stormray", 46) for k = 1, 6 do STEP(9) s.say(p, "catch", "Puddle Perch", 1) end
local a = s.say(p, "load") check("seven", #a.bag, 7) check("no coins", a.coins, 0) STEP(9) a = s.say(p, "catch", "Lanternfish", 2) check("still seven", #a.bag, 7) check("a perch went for half", a.coins, GOODSLIST.worth(GOODSLIST.FISH["Puddle Perch"], 1) // 2) check("not the big one", a.bag[7].name, "Stormray")
STEP(9) local c = a.coins a = s.say(p, "catch", "Puddle Perch", 0.4) check("the new one can be the cheapest", a.bag[1].name, "Lanternfish")
s.leave(p) STEP(1) local s2 = SERVER() local q = s2.join(2) STEP(0.5) check("the bag is saved", #s2.say(q, "load").bag, 7)''')
    t('upgrades','''
STORE.data.User_3 = {coins = 9000, umbrellas = {Old = true}, umbrella = "Old", boats = {}, isles = {}, done = {tutorial = true}, bag = {{name = "Duskfin", kg = 6}}, up = {Lungs = 99, Fins = -3, Bag = "x", Wings = 2, Boots = 1.5}}
local s = SERVER() local p = s.join(3) STEP(0.5) local a = s.say(p, "load") check("nonsense repaired", SHOW(a.up), "{Boots=1 Fins=0 Lungs=5}") check("old fish were paid already", #a.bag, 0) check("but known", a.book.Duskfin.n, 1)
check("no more than all", s.say(p, "upgrade", "Lungs").coins, 9000)
local left = 9000 for i, cost in ipairs(GOODSLIST.upgrade("Bag").costs) do left = left - cost a = s.say(p, "upgrade", "Bag") check("bag " .. i, a.coins, left) check("   one step", a.up.Bag, i) end
for k = 1, 26 do STEP(9) s.say(p, "catch", "Puddle Perch", 1) end check("room for 24", #s.say(p, "load").bag, 24)
local c = s.say(p, "load").coins for _, w in ipairs({"Wings", 5, {}, 0 / 0, "steps"}) do s.say(p, "upgrade", w) end s.say(p, "upgrade") check("odd words", s.say(p, "load").coins, c)
local q = s.join(4) STEP(0.5) a = s.say(q, "upgrade", "Lungs") check("no money", a.up.Lungs, nil) check("no debt", a.coins, 0)
for _, u in ipairs(GOODSLIST.UPGRADES) do check(u.key .. " has a price for each step", #u.steps, #u.costs + 1) for i = 1, #u.costs do assert(i == 1 or u.costs[i] > u.costs[i - 1]) assert(type(u.says(u.steps[i + 1])) == "string") end end''')
    t("Plop's coins",'''
local s = SERVER() local p, q = s.join(5), s.join(6) STEP(0.5) local G = GOODSLIST.GIFT
check("halfway", s.say(p, "purse").coins, G) check("once", s.say(p, "purse").coins, G) check("finished", s.say(p, "tutorial").coins, G) check("and never again", s.say(p, "purse").coins, G) check("skipped at once", s.say(q, "tutorial").coins, G) check("only once", s.say(q, "purse").coins, G)
STORE.data.User_7 = {coins = 3, umbrellas = {Old = true}, umbrella = "Old", boats = {}, isles = {}, done = {tutorial = true}, bag = {}} local r = s.join(7) STEP(0.5) check("not for old players", s.say(r, "purse").coins, 3)
local cheap = 1e9 for _, u in ipairs(GOODSLIST.UMBRELLAS) do if u.price > 0 then cheap = math.min(cheap, u.price) end end check("enough for an umbrella and lungs", G >= cheap + GOODSLIST.upgrade("Lungs").costs[1], true)''')
    print('PASSED',L.eval('PASS'),'WRONG',L.eval('FAILS')); sys.exit()
from bot import *
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end')
x('''GOOD, BAD = 0, 0
function test(w, ok, got) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 print("WRONG " .. w .. ": " .. tostring(got)) end end
V = Vector3.new Goods = require(game:GetService("ReplicatedStorage").PuddleGoods) Save = require(PLAYER.PlayerScripts.PuddleSave)
PPS, ACT = game:GetService("ProximityPromptService"), game:GetService("ReplicatedStorage").PuddleInput
function coins() STEP(1.5) return tonumber((UI.root.Corner.Coins.Text:gsub("%D", ""))) end
test("shut during the tutorial", not Market.isles.Home.sell.Enabled) ACT.Upgrades.Pressed:Fire() test("no upgrades yet", UI.anyOpen() == nil, UI.anyOpen())
UI.gui.Skip.Activated:Fire() STEP(4) test("open after it", Market.isles.Home.sell.Enabled and Market.isles.Home.shop.Enabled) test("the gift", coins() == Goods.GIFT, coins())''')
x('''for _, i in ipairs(World.isles) do -- every island gets its stall, on flat dry ground and out of the way
	HRP.CFrame = CFrame.new(World.shore(i) + V(0, 4, 0)) STEP(1) for _ = 1, 20 do if Market.isles[i.key] then break end STEP(0.5) end
	local s = Market.isles[i.key] test("stall on " .. i.key, s ~= nil and s.model.Parent ~= nil)
	if s then
		local y, far = s.cf.Position.Y, flat(s.cf.Position, World.shore(i))
		test(i.key .. " is dry", y > 1, y) test(i.key .. " is near the dock", far > 8 and far < 44, far)
		test(i.key .. " you can stand there", math.abs(require(PLAYER.PlayerScripts.PuddlePuppet).ground(s.stand, 6) - y) < 1.6, y)
		for _, p in ipairs(World.puddles) do if p.isle == i then test(i.key .. " not in a puddle", flat(p.up.Position, s.cf.Position) > p.up:GetAttribute("Radius") + 4) end end
		print("  " .. i.key, math.floor(far), "from the dock,", #s.model:GetDescendants(), "things")
	end
end
local n = 0 for _, m in ipairs(workspace.Stalls:GetChildren()) do n = n + 1 end test("far ones are put away", n < #World.isles, n)
HRP.CFrame = CFrame.new(-34, 9, 36) STEP(1.5) test("the board says it", Market.isles.Home.words.Text:find(Market.wanted(), 1, true) ~= nil)''')
x('''local s = Market.isles.Home local c = coins() PPS.PromptTriggered:Fire(s.sell) STEP(0.3) test("empty bag", coins() == c, coins())
ACT.Upgrades.Pressed:Fire() STEP(0.3) test("the window opens", UI.anyOpen() == "Upgrades", UI.anyOpen())
local b = UI.root.Upgrades.Board for _, u in ipairs(Goods.UPGRADES) do test("card " .. u.key, b[u.key].Buy.Text == tostring(u.costs[1]), b[u.key].Buy.Text) end
b.Lungs.Buy.Activated:Fire() STEP(0.5) test("bigger lungs", Market.stat("Lungs") == 8, Market.stat("Lungs")) test("paid", coins() == c - 30, coins()) test("the next one", b.Lungs.Buy.Text == "80", b.Lungs.Buy.Text)
b.Lungs.Buy.Activated:Fire() STEP(0.5) test("the second step", Market.stat("Lungs") == 16 and coins() == c - 110, coins())
local hum = PLAYER.Character.Humanoid local was = hum.WalkSpeed b.Boots.Buy.Activated:Fire() STEP(0.3) test("faster at once", hum.WalkSpeed > was, hum.WalkSpeed)
ACT.Upgrades.Pressed:Fire() STEP(0.3) b.Bait.Buy.Activated:Fire() b.Fins.Buy.Activated:Fire() c = coins() for _ = 1, 9 do b.Lungs.Buy.Activated:Fire() b.Bait.Buy.Activated:Fire() end test("never into debt", coins() >= 0 and coins() <= c, coins()) test("and shuts", UI.anyOpen() == nil, UI.anyOpen())
left, ups = coins(), table.clone(Market.up) Save.tell("load") STEP(3) test("the server agrees", coins() == left and Market.up.Lungs == ups.Lungs and Market.up.Boots == 1, coins())
PPS.PromptTriggered:Fire(s.shop) STEP(0.3) test("umbrellas at home", UI.anyOpen() == "Shop", UI.anyOpen()) UI.closeAll()''')
x('print("PASSED", GOOD, "WRONG", BAD)')
