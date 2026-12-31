# tests the save module on its own: several servers, one store, slow and failing requests, cheaters
import run
from transpile import convert
from lupa import lua54
L=lua54.LuaRuntime(unpack_returned_tuples=True)
for f in ('roblox','uimock','store'): L.execute(run.here(f+'.lua'))
L.globals().SAVES=convert(run.read('PlayerSaves')); L.globals().GOODS=convert(run.read('PuddleGoods'))
L.execute(r'''
local V = Vector3.new
GOODSLIST = assert(load(GOODS, "=PuddleGoods"))()
WORLD = Instance.new("Folder")
for k, a in pairs({Home = {0, 0, 62}, Maple = {600, 0, 90}, Frostbell = {-700, 300, 150}, Town = {300, -500, 160}}) do
	local f = Instance.new("Folder") f.Name = k f:SetAttribute("Center", V(a[1], 0, a[2])) f:SetAttribute("Radius", a[3]) f.Parent = WORLD
end
local id = 0
function SERVER(o) -- one Roblox server
	o = o or {}
	local s = {warned = {}, closers = {}}
	local players = {PlayerAdded = SIGNAL(), PlayerRemoving = SIGNAL(), list = {}}
	function players.GetPlayers() return s.early or {} end
	local rs = Instance.new("Folder")
	local g = Instance.new("ModuleScript") g.Name = "PuddleGoods" g.Parent = rs
	local b = Instance.new("Folder") b.Name = "Boats" b.Parent = rs
	for n, p in pairs({Driftwood = 0, Upbrella = 120, Stormchaser = 400}) do local m = Instance.new("Model") m.Name = n m:SetAttribute("Price", p) m.Parent = b end
	id = id + 1
	local name, guid = "server" .. id, 0
	local svc = {Players = players, ReplicatedStorage = rs, RunService = {IsStudio = function() return o.studio == true end}, HttpService = {GenerateGUID = function() guid = guid + 1 return name .. "-" .. guid end},
		DataStoreService = {GetDataStore = function(_, n, scope) s.scope = scope if o.unpublished then error("You must publish this place to the web to access DataStore.", 0) end return {UpdateAsync = function(_, ...) if s.dead then coroutine.yield() end return STORE.UpdateAsync(STORE, ...) end} end}}
	local env = setmetatable({game = {GetService = function(_, n) return svc[n] end, BindToClose = function(_, f) s.closers[#s.closers + 1] = f end},
		require = function() return GOODSLIST end, workspace = {World = setmetatable({FindFirstChild = function(_, n) return WORLD:FindFirstChild(n) end, GetChildren = function() return WORLD:GetChildren() end}, {__index = function(_, n) return WORLD:FindFirstChild(n) end})},
		warn = function(...) s.warned[#s.warned + 1] = table.concat({...}, " ") end}, {__index = _G})
	s.api = assert(load(SAVES, "=PlayerSaves", "t", env))()
	s.players, s.remote = players, rs.SaveRemote
	function s.join(uid, at)
		local p = {Name = "P" .. uid, UserId = uid, Parent = players}
		local root = {Position = at or V(0, 5, 0)}
		p.Character = {FindFirstChild = function(_, n) return n == "HumanoidRootPart" and root or nil end}
		p.root = root
		players.PlayerAdded:Fire(p)
		return p
	end
	function s.leave(p) p.Parent = nil players.PlayerRemoving:Fire(p) end
	function s.ask(p, ...) -- like InvokeServer: a copy comes back
		local a, r, done = {...}, nil, false
		task.spawn(function() r = s.remote.OnServerInvoke(p, table.unpack(a)) r = PLAIN(r, "answer") done = true end)
		return function() return done and r or nil, done end
	end
	function s.say(p, ...) local f = s.ask(p, ...) for _ = 1, 100 do if select(2, f()) then break end STEP(0.03) end assert(select(2, f()), "no answer") return (f()) end
	function s.sold(p, ...) -- catch it and take it straight to the stall at home
		s.say(p, ...)
		local r = p.root local was = r.Position r.Position = V(0, 5, 0)
		local a = s.say(p, "sell") r.Position = was
		return a
	end
	function s.close() for _, f in ipairs(s.closers) do task.spawn(f) end end
	return s
end
PASS, FAILS = 0, 0
function check(what, a, b) if a == b then PASS = PASS + 1 else FAILS = FAILS + 1 print("  WRONG  " .. what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b)) end end
function errs() for _, e in ipairs(ERRORS) do FAILS = FAILS + 1 print("  ERROR " .. e:sub(1, 700)) end ERRORS = {} end
''')
def t(name,code):
    L.execute('STORE.data, STORE.fail, STORE.wait, STORE.writes = {}, 0, 0.2, 0')
    r=L.eval('function(c) local f, e = load(c) if not f then return e end local ok, e = xpcall(function() local co = coroutine.wrap(f) co() end, debug.traceback) return not ok and e or nil end')("local V = Vector3.new "+code)
    if r: print('BROKEN',name,r[:900]); L.execute('FAILS = FAILS + 1')
    L.execute('errs()')
    print('%-52s ok so far: %d, wrong: %d'%(name,L.eval('PASS'),L.eval('FAILS')))
t('a normal visit, then coming back','''
local s = SERVER() local p = s.join(42) STEP(0.5)
check("scope", s.scope, "global")
local a = s.say(p, "load") check("new player", SHOW(a), "{bag={} boats={} book={} coins=0 done={} failed=false isles={} look={} umbrella=Old umbrellas={Old=true} up={}}")
check("lock is on", STORE.data.User_42.lock.id ~= nil, true)
a = s.say(p, "catch", "Puddle Perch", 1.6) check("not paid yet", a.coins, 0) check("in the bag", SHOW(a.bag), "{{kg=1.6 name=Puddle Perch worth=6}}") a = s.say(p, "sell") check("heavy perch", a.coins, 6) check("bag empty", #a.bag, 0)
STEP(3) a = s.sold(p, "catch", "Lanternfish", 1.2) check("light lanternfish", a.coins, 13)
s.say(p, "gift") a = s.say(p, "tutorial") check("gift", a.coins, 113) check("boat", a.boats.Driftwood, true) check("may launch it", s.api.hasBoat(p, "Driftwood"), true) check("may not launch", s.api.hasBoat(p, "Upbrella"), false)
p.root.Position = V(620, 5, 60) a = s.say(p, "isle", "Maple") check("island", a.coins, 123) check("on the map", a.isles.Maple, true)
p.root.Position = V(-690, 64, 270) a = s.say(p, "bell") check("bell", a.coins, 148)
a = s.say(p, "umbrella", "Reef") check("umbrella bought", a.coins, 88) check("in hand", a.umbrella, "Reef")
a = s.say(p, "umbrella", "Old") check("free to swap", a.coins, 88) check("old one", a.umbrella, "Old") a = s.say(p, "umbrella", "Reef")
s.say(p, "dive")
local before = SHOW(s.say(p, "load"))
s.leave(p) STEP(1) check("lock is off", STORE.data.User_42.lock, nil)
local s2 = SERVER() local q = s2.join(42) STEP(0.5)
check("everything came back", SHOW(s2.say(q, "load")), before) print("   " .. before)''')
t('cheating','''
local s = SERVER() local p = s.join(7) STEP(0.5)
local function c(w, ...) return (w == "catch" and s.sold or s.say)(p, w, ...).coins end
check("unknown fish", c("catch", "Whale", 5), 0) check("too heavy", c("catch", "Puddle Perch", 999), 0) check("not a number", c("catch", "Puddle Perch", 0 / 0), 0) check("word as weight", c("catch", "Puddle Perch", "1"), 0) check("no name", c("catch", nil, 1), 0) check("table name", c("catch", {}, 1), 0)
c("catch", "Old Trenchlight", 160) local n = c("catch", "Old Trenchlight", 160) check("two at once count once", n, 234)
for k = 1, 50 do c("catch", "Old Trenchlight", 160) end check("spam", c("load"), 234) STEP(6) check("a real one later", c("catch", "Old Trenchlight", 60), 234 + 126)
local m = c("load")
check("no money", s.say(p, "boat", "Stormchaser").boats.Stormchaser, nil) check("coins stay", c("load"), m) check("odd boat", c("boat", "Titanic"), m) check("odd umbrella", c("umbrella", "Gold"), m) check("odd word", c("give me", 1e9), m) check("nothing", c(), m)
check("far island", c("isle", "Maple"), m) check("home", c("isle", "Home"), m) check("no such island", c("isle", "Atlantis"), m) check("bell from afar", c("bell"), m)
check("chest: too rich", c("chest", V(0, -20, 0), 1e6), m) check("chest: on land", c("chest", V(0, 5, 0), 50), m) check("chest: far away", c("chest", V(500, -20, 0), 50), m) check("chest: nonsense", c("chest", "here", 50), m) check("chest: nowhere", c("chest", V(0 / 0, -20, 0), 50), m)
check("chest: fine", c("chest", V(3, -20, 3), 14), m + 14) STEP(5) check("same chest again", c("chest", V(3, -20, 3), 14), m + 14) STEP(170) check("refilled", c("chest", V(3, -20, 3), 14), m + 28)
c("gift") c("gift") c("tutorial") check("gift once", c("tutorial"), m + 128)
p.root.Position = V(620, 5, 60) c("isle", "Maple") check("island once", c("isle", "Maple"), m + 138)
p.root.Position = V(-690, 64, 270) c("bell") check("bell once", c("bell"), m + 163)
for k = 1, 9 do STEP(3) s.say(p, "catch", "Puddle Perch", 0.4 + k * 0.1) end local bag = s.say(p, "load").bag check("bag holds 7", #bag, 7) check("newest first", bag[1].kg, 1.3)''')
t('your body arrives after the message','''
local s = SERVER() local p = s.join(8) STEP(0.5) local f = s.ask(p, "isle", "Maple") local g = s.ask(p, "catch", "Stormray", 46) STEP(0.4) check("still looking", select(2, f()), false) p.root.Position = V(620, 5, 60) STEP(0.5)
check("found it", f().coins, 10) check("then the fish", #g().bag, 1) local h = s.ask(p, "isle", "Town") local k = s.ask(p, "isle", "Town") STEP(0.2) p.root.Position = V(300, 5, -500) STEP(1) check("only once", k().coins, 20)
local fs = {} for i = 1, 60 do fs[i] = s.ask(p, "isle", "Frostbell") end local no = 0 for i = 1, 60 do local a, done = fs[i]() if done and not a then no = no + 1 end end check("a flood is cut off", no, 39) STEP(60) check("and it calms down", s.say(p, "load").coins, 20)''')
t('switching servers while the old one still writes','''
local a, b = SERVER(), SERVER() local p = a.join(5) STEP(0.5) a.sold(p, "catch", "Stormray", 46)
STORE.wait = 3 a.leave(p) STEP(0.1) STORE.wait = 0.2 local q = b.join(5) local got = b.ask(q, "load")
STEP(1.5) check("still waiting", select(2, got()), false) STEP(4) check("got the newest", got() and got().coins, 78)
b.leave(q) STEP(1) check("closed", STORE.data.User_5.lock, nil)''')
t('leaving and coming straight back to the same server','''
local s = SERVER() local p = s.join(5) STEP(0.5) s.sold(p, "catch", "Stormray", 46)
STORE.wait = 3 s.leave(p) STEP(0.1) STORE.wait = 0.2 local q = s.join(5) STEP(6) check("got the newest", s.say(q, "load").coins, 78)
STEP(3) s.sold(q, "catch", "Stormray", 18) s.leave(q) STEP(1) check("second visit saved", STORE.data.User_5.coins, 78 + 42) check("closed", STORE.data.User_5.lock, nil)''')
t('asking while leaving before it opened','''
local s = SERVER() STORE.wait = 1 local p = s.join(3) STEP(0.2) local f = s.ask(p, "load") STEP(0.1) s.leave(p) STEP(3) local a, done = f() check("answered", done, true) check("with nothing", a, nil)''')
t('the job board','''
local s = SERVER() local p = s.join(3) STEP(0.5) check("not from afar", s.say(p, "job").job, nil)
p.root.Position = V(300, 5, -500) local j = s.say(p, "job").job check("a job", j ~= nil, true) check("only one at a time", SHOW(s.say(p, "job").job), SHOW(j))
local k, c0, spent = GOODSLIST.FISH[j.fish], s.say(p, "load").coins, 0 s.sold(p, "catch", "Voidray", 40) STEP(9) check("another fish doesn't count", s.say(p, "load").job.got, 0) c0 = s.say(p, "load").coins
if j.n > 1 then s.sold(p, "catch", j.fish, k.kg[1]) spent = 1 check("counted", s.say(p, "load").job.got, 1) end
s.leave(p) STEP(1) local s2 = SERVER() p = s2.join(3) STEP(1) check("still there next time", s2.say(p, "load").job.got, spent)
for _ = 1, j.n - spent do STEP(9) s2.sold(p, "catch", j.fish, k.kg[1]) end local a = s2.say(p, "load") check("done", a.job, nil) check("paid", a.coins, c0 + j.n * GOODSLIST.worth(k, k.kg[1]) + j.pay)
for _ = 1, 12 do p.root.Position = V(300, 5, -500) local n = s2.say(p, "job").job check("not the same one twice", n.fish ~= j.fish, true) break end''')
t('odd saved jobs','''
STORE.data.User_1 = {coins = 5, job = {fish = "Whale", n = 1, got = 0, pay = 9}} STORE.data.User_2 = {job = "x"} local s = SERVER() local p, q = s.join(1), s.join(2) STEP(0.5) check("thrown away", s.say(p, "load").job, nil) check("word", s.say(q, "load").job, nil)''')
t('a cheater who never stops','''
local s = SERVER() local p = s.join(3) STEP(0.5) for k = 1, 90 do s.sold(p, "catch", "Old Trenchlight", 160) STEP(6) end check("stops at the most", s.say(p, "load").coins, 4000)
STEP(601) s.sold(p, "catch", "Old Trenchlight", 160) check("later it pays again", s.say(p, "load").coins, 4234)''')
t('the old server crashed','''
local a, b = SERVER(), SERVER() local p = a.join(5) STEP(0.5) a.sold(p, "catch", "Stormray", 46) STEP(125) check("saved by itself", STORE.data.User_5.coins, 78)
a.dead = true a.sold(p, "catch", "Stormray", 46) -- lost: the server dies here without saving
p.Parent = nil local q = b.join(5) local got = b.ask(q, "load") local n = 0 while not got() and n < 30 do STEP(0.5) n = n + 0.5 end
print("   opened after " .. n .. " s") check("old save", got().coins, 78) check("not failed", got().failed, false) STEP(3) b.sold(q, "catch", "Stormray", 18) 
a.dead = false a.players.PlayerRemoving:Fire(p) STEP(2) b.leave(q) STEP(1) check("the dead one can't overwrite", STORE.data.User_5.coins, 78 + 42)''')
t('a crash long ago','''
local a, b = SERVER(), SERVER() local p = a.join(5) STEP(1) p.Parent = nil a.dead = true STEP(400) STORE.data.User_5.lock.at = os.time() - 301 local q = b.join(5) STEP(0.5) check("no waiting", b.say(q, "load").coins, 0)''')
t('the old server comes back after the new one closed','''
local a, b = SERVER(), SERVER() local p = a.join(5) STEP(0.5) a.sold(p, "catch", "Stormray", 46) p.Parent = nil a.dead = true
local q = b.join(5) STEP(14) b.sold(q, "catch", "Stormray", 18) b.leave(q) STEP(1) check("new save", STORE.data.User_5.coins, 42)
a.dead = false a.players.PlayerRemoving:Fire(p) STEP(2) check("late save refused", STORE.data.User_5.coins, 42)''')
t('all the umbrellas','''
STORE.data.User_6 = {coins = 9000, umbrellas = {Old = true}, umbrella = "Old", boats = {}, isles = {}, done = {tutorial = true}, bag = {}}
local s = SERVER() local p = s.join(6) STEP(0.5) local left, a = 9000, nil for _, u in ipairs(GOODSLIST.UMBRELLAS) do left = left - u.price a = s.say(p, "umbrella", u.key) if a.coins ~= left or a.umbrella ~= u.key then check(u.key, a.coins .. " " .. a.umbrella, left .. " " .. u.key) end end check("bought each of them", a.coins, 9000 - 4670)
s.leave(p) STEP(1) local s2 = SERVER() local q = s2.join(6) STEP(0.5) a = s2.say(q, "load") local n = 0 for _ in pairs(a.umbrellas) do n = n + 1 end check("all still there", n, 12) check("the last one in hand", a.umbrella, "Golden")''')
t('the fish book','''
STORE.data.User_14 = {coins = 0, umbrellas = {Old = true}, umbrella = "Old", boats = {}, isles = {}, done = {tutorial = true}, bag = {{name = "Duskfin", kg = 6}, {name = "Duskfin", kg = 9.5}, {name = "Lanternfish", kg = 2}, {name = "Nofish", kg = 2}}}
local s = SERVER() local p = s.join(14) STEP(0.5) local a = s.say(p, "load") check("an older save starts with its bag", SHOW(a.book), "{Duskfin={kg=9.5 n=2} Lanternfish={kg=2 n=1}}")
a = s.sold(p, "catch", "Puddle Perch", 1.6) check("a new kind", SHOW(a.book["Puddle Perch"]), "{kg=1.6 n=1}") STEP(6) a = s.sold(p, "catch", "Puddle Perch", 0.5) check("counted, the heaviest stays", SHOW(a.book["Puddle Perch"]), "{kg=1.6 n=2}")
STEP(6) a = s.sold(p, "catch", "Puddle Perch", 77) check("not that heavy", a.book["Puddle Perch"].n, 2) a = s.sold(p, "catch", "Nofish", 1) check("no such fish", a.book.Nofish, nil)
STEP(6) a = s.sold(p, "catch", "Stormray", 20) check("four kinds: nothing yet", a.done.book5, nil) STEP(6) local c = a.coins a = s.sold(p, "catch", "Sunscale", 0.3) check("five kinds", a.done.book5, true) check("and coins for it", a.coins - c, 40 + GOODSLIST.worth(GOODSLIST.FISH.Sunscale, 0.3))
STEP(6) c = a.coins a = s.sold(p, "catch", "Sunscale", 0.3) check("only once", a.coins - c, GOODSLIST.worth(GOODSLIST.FISH.Sunscale, 0.3)) for name, k in pairs(GOODSLIST.FISH) do STEP(8) a = s.sold(p, "catch", name, k.kg[1]) end local n = 0 for _ in pairs(a.book) do n = n + 1 end check("the whole book", n, GOODSLIST.BOOK[#GOODSLIST.BOOK][1]) check("the big one", a.done["book" .. n], true)
local all = SHOW(a.book) s.leave(p) STEP(1) local s2 = SERVER() local q = s2.join(14) STEP(0.5) check("still there next time", SHOW(s2.say(q, "load").book), all)''')
t('things from the sea','''
local s = SERVER() local p = s.join(12) STEP(0.5) local at = V(300, 0, 200) p.root.Position = V(330, 6, 210) local G, coins = GOODSLIST.DRIFT, 0
for _, w in ipairs({"Bottle", "Crate", "Barrel", "Duck", "Chest", "Bottle"}) do coins = coins + G[w] check(w, s.say(p, "drift", at, w).coins, coins) end
check("that was plenty for now", s.say(p, "drift", at, "Barrel").coins, coins) STEP(10) coins = coins + G.Barrel check("ten seconds later", s.say(p, "drift", at, "Barrel").coins, coins) STEP(20) check("one chest a minute", s.say(p, "drift", at, "Chest").coins, coins) STEP(45) coins = coins + G.Chest check("the next chest", s.say(p, "drift", at, "Chest").coins, coins)
STEP(30) for i, w in ipairs({{V(900, 0, 200), "Duck"}, {V(300, 60, 200), "Duck"}, {at, "Whale"}, {at, 5}, {"here", "Duck"}, {at}, {}}) do check("not for number " .. i, s.say(p, "drift", w[1], w[2]).coins, coins) end check("still fine after that", s.say(p, "drift", at, "Duck").coins, coins + G.Duck)
coins = coins + G.Duck + GOODSLIST.WHALE check("met the whale", s.say(p, "whale").coins, coins) check("only the first time counts", s.say(p, "whale").coins, coins)''')
t('it cannot be opened','''
STORE.data.User_9 = {coins = 500, umbrellas = {Old = true}, umbrella = "Old", boats = {}, isles = {}, done = {tutorial = true}, bag = {}}
local s = SERVER() STORE.fail = 99 local p = s.join(9) local got = s.ask(p, "load") local n = 0 while not got() and n < 60 do STEP(0.5) n = n + 0.5 end
print("   gave up after " .. n .. " s: " .. tostring(s.warned[1])) check("says so", got().failed, true) check("empty", got().coins, 0) STORE.fail = 0 s.sold(p, "catch", "Stormray", 46) STEP(300) s.leave(p) STEP(2)
check("the real save is untouched", STORE.data.User_9.coins, 500)
STORE.fail = 2 local q = s.join(9) got = s.ask(q, "load") n = 0 while not got() and n < 60 do STEP(0.5) n = n + 0.5 end check("third try works", got().coins, 500) check("fine", got().failed, false)
s.sold(q, "catch", "Stormray", 46) STORE.fail = 3 s.leave(q) STEP(12) check("saved on the fourth try", STORE.data.User_9.coins, 578) check("closed", STORE.data.User_9.lock, nil)''')
t('the server shuts down','''
local s = SERVER() local ps = {} for i = 1, 5 do ps[i] = s.join(100 + i) end STEP(1) for i, p in ipairs(ps) do s.sold(p, "catch", "Stormray", 46) end
s.close() for _, p in ipairs(ps) do s.leave(p) end STEP(1) for i = 1, 5 do check("player " .. i, STORE.data["User_" .. 100 + i].coins, 78) check("closed " .. i, STORE.data["User_" .. 100 + i].lock, nil) end''')
t('leaving while it is still opening','''
local s = SERVER() STORE.wait = 1 local p = s.join(3) STEP(0.3) s.leave(p) STEP(3) check("not left open", STORE.data.User_3.lock, nil)''')
t('Studio, never saved to Roblox','''
local s = SERVER({unpublished = true, studio = true}) local p = s.join(3) STEP(0.1) local a = s.say(p, "load") check("plays anyway", a.coins, 0) check("no scare", a.failed, false) check("coins count", s.sold(p, "catch", "Stormray", 46).coins, 78) s.leave(p) s.close() STEP(1) check("nothing written", next(STORE.data), nil) print("   " .. s.warned[1])''')
t('Studio without permission to save','''
local s = SERVER({studio = true}) STORE.fail, STORE.err = 99, "403: Cannot write to DataStore from studio if API access is not enabled." local p = s.join(3) STEP(0.5) local a = s.say(p, "load") check("plays anyway", a.coins, 0) check("no scare", a.failed, false) check("own scope", s.scope, "studio") print("   " .. s.warned[1])''')
t('someone was there before the script','''
local s0 = SERVER() local p = {Name = "Early", UserId = 77, Parent = true} local s = SERVER() s.players.PlayerAdded:Fire(p) s.players.PlayerAdded:Fire(p) STEP(1) check("one save", STORE.writes, 1)''')
t('saving by itself every two minutes','''
local s = SERVER() local ps = {} for i = 1, 20 do ps[i] = s.join(200 + i) end STEP(1) local w = STORE.writes STEP(600) local n = (STORE.writes - w) / 20 check("about 5 times in 10 minutes", n >= 4 and n <= 6, true) print("   " .. n .. " saves each")''')
t('the graphics menu','''
local s = SERVER() local p = s.join(9) STEP(0.5) local good = {level = 5, far = 2, plants = 3, shade = true, glow = false, sway = true, dust = false, speed = true}
local kept = "{pc={dust=false far=2 glow=false level=5 plants=3 shade=true speed=true sway=true}}" s.say(p, "look", "pc", good) check("your choice is kept", SHOW(s.say(p, "load").look), kept)
local function phone(l, f, n) return {"phone", {level = l, far = f, plants = n}} end
for _, b in ipairs({{"tv", good}, {"pc", "all"}, {"pc"}, {7, good}, phone(0 / 0, 1, 1), phone(9, 1, 1), phone(-1, 1, 1), phone(1, "1", 1), phone(1, nil, 1), phone(1, 1e9, 1), phone(1, 1, {})}) do s.say(p, "look", b[1], b[2]) end
check("nonsense stays out", SHOW(s.say(p, "load").look), kept)
s.say(p, "look", "pad", {level = 1.7, far = 1, plants = 4, shade = "yes", virus = ("x"):rep(9999)}) check("only what we know", SHOW(s.say(p, "load").look.pad), "{dust=false far=1 glow=false level=1 plants=4 shade=false speed=false sway=false}")
s.leave(p) STEP(1) check("saved", STORE.data.User_9.look.pc.level, 5) local s2 = SERVER() local q = s2.join(9) STEP(0.5) check("still there next time", s2.say(q, "load").look.pc.far, 2)''')
t('an odd old save','''
STORE.data.User_1 = {coins = 12.7, umbrella = "Gone", boats = {Driftwood = true}} local s = SERVER() local p = s.join(1) STEP(0.5) check("repaired", SHOW(s.say(p, "load")), "{bag={} boats={Driftwood=true} book={} coins=12 done={} failed=false isles={} look={} umbrella=Old umbrellas={Old=true} up={}}")''')
print('PASSED',L.eval('PASS'),'WRONG',L.eval('FAILS'))
