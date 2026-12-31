# what the server lets through so that players see each other (PoseServer, together with the real PlayerSaves): only what exists, only what's really yours, not too often, and the newest always gets there
import run
from transpile import convert
from lupa import lua54
L=lua54.LuaRuntime(unpack_returned_tuples=True)
for f in ('roblox','uimock','store'): L.execute(run.here(f+'.lua'))
L.globals().SRC=L.table_from({n:convert(run.read(n)) for n in ('PlayerSaves','PuddleGoods','PoseServer')})
L.execute(r'''
GOODS = assert(load(SRC.PuddleGoods, "=PuddleGoods"))()
do local w, i = Instance.new("Folder"), Instance.new("Folder") w.Name, w.Parent, i.Parent = "World", workspace, w i:SetAttribute("Center", Vector3.new(0, 0, 0)) i:SetAttribute("Radius", 999) end -- an island, to sell fish on
do local set = Instance.new("Folder").SetAttribute METHODS({SetAttribute = function(s, k, v) WRITES, SPOKEN = (WRITES or 0) + 1, (SPOKEN or "") .. k .. " " set(s, k, v) end}) end -- counts them
local function thing(class, name, parent) local i = Instance.new(class) i.Name, i.Parent = name, parent return i end
function SERVER(early) -- one Roblox server
	local s, here = {}, Instance.new("Players")
	local rs, sss = Instance.new("Folder"), Instance.new("Folder")
	thing("ModuleScript", "PuddleGoods", rs) thing("Folder", "Boats", rs) thing("ModuleScript", "PlayerSaves", sss)
	local id = 0
	local svc = {Players = here, ReplicatedStorage = rs, RunService = {IsStudio = function() return false end}, HttpService = {GenerateGUID = function() id = id + 1 return "visit" .. id end},
		DataStoreService = {GetDataStore = function() return {UpdateAsync = function(_, ...) return STORE.UpdateAsync(STORE, ...) end} end}}
	METHODS({GetPlayers = function() return early and {early} or {} end})
	local function run(n)
		return assert(load(SRC[n], "=" .. n, "t", setmetatable({game = {GetService = function(_, k) return svc[k] end, BindToClose = function() end}, script = thing("Script", n, sss),
			require = function(m) return m.Name == "PuddleGoods" and GOODS or s.saves end, warn = function() end}, {__index = _G})))()
	end
	s.saves = run("PlayerSaves")
	run("PoseServer")
	function s.body(p) -- a new one, like SpawnR6 makes them
		local c = thing("Model", p.Name, workspace)
		thing("Part", "HumanoidRootPart", c).Position = Vector3.new(0, 5, 0)
		if p.Character then p.Character:Destroy() end
		p.Character = c
		p.CharacterAdded:Fire(c)
		return c
	end
	function s.join(uid)
		local p = PERSON(uid)
		p.Parent = here
		here.PlayerAdded:Fire(p)
		s.body(p)
		return p
	end
	function s.leave(p) p.Parent = nil here.PlayerRemoving:Fire(p) if p.Character then p.Character:Destroy() end end
	function s.say(p, ...) rs.PoseRemote.OnServerEvent:Fire(p, ...) end -- like FireServer
	function s.ask(p, ...) local a, done = {...} task.spawn(function() rs.SaveRemote.OnServerInvoke(p, table.unpack(a)) done = true end) for _ = 1, 100 do if done then return end STEP(0.03) end error("no answer") end
	return s
end
function PERSON(uid) local p = Instance.new("Player") p.Name, p.UserId = "P" .. uid, uid return p end
function look(p) -- everything the others see, in one line
	local a, o = p.Character._a, {} for _, k in ipairs({"Umbrella", "Mode", "Wet", "Held", "Open", "Move", "Fish"}) do o[#o + 1] = tostring(a[k]) end return table.concat(o, " ")
end
PASS, FAILS = 0, 0
function check(what, a, b) if a == b then PASS = PASS + 1 else FAILS = FAILS + 1 print("  WRONG  " .. what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b)) end end
function errs() for _, e in ipairs(ERRORS) do FAILS = FAILS + 1 print("  ERROR " .. e:sub(1, 700)) end ERRORS = {} end
FRESH = "Old land false false false  nil"
''')
def t(name,code):
    L.execute('STORE.data, STORE.fail, STORE.wait = {}, 0, 0.2')
    r=L.eval('function(c) local f, e = load(c) if not f then return e end local ok, e = xpcall(function() local co = coroutine.wrap(f) co() end, debug.traceback) return not ok and e or nil end')(code)
    if r: print('BROKEN',name,r[:900]); L.execute('FAILS = FAILS + 1')
    L.execute('errs()')
    print('%-52s ok so far: %d, wrong: %d'%(name,L.eval('PASS'),L.eval('FAILS')))
t('joining, and what they do','''
local s = SERVER() local p = s.join(1) check("a newcomer", look(p), FRESH) check("the others find the body", p.Character:HasTag("PuddleBody"), true) STEP(0.5) check("with the save open", look(p), FRESH)
s.say(p, "land", false, true, true, "", 0) check("umbrella out and open", look(p), "Old land false true true  nil") STEP(0.2)
for _, m in ipairs({"swim", "tow", "drag", "heave", "sit", "land"}) do s.say(p, m, m ~= "sit" and m ~= "land", true, false, "", 0) check(m, p.Character:GetAttribute("Mode"), m) STEP(0.2) end
for i, m in ipairs(GOODS.MOVES) do s.say(p, "land", false, false, false, m, i) check(m, p.Character:GetAttribute("Move"), m) check("   since now", p.Character:GetAttribute("MoveAt"), workspace:GetServerTimeNow()) STEP(0.2) end check("all nine", #GOODS.MOVES, 9)
SPOKEN = "" s.say(p, "sit", false, true, true, "Wave", 99) check("the time comes last", SPOKEN, "Mode Held Open Move MoveAt ") SPOKEN = "" s.ask(p, "catch", "Old Trenchlight", 160) check("also with a fish", SPOKEN, "Fish FishAt ")
local q = s.join(2) check("somebody else is not touched", look(q), FRESH)''')
t('nonsense','''
local s = SERVER() local p = s.join(1) STEP(0.5) local before = WRITES
local function bad(what, ...) s.say(p, ...) STEP(0.2) check(what, look(p), FRESH) end
bad("an unknown state", "fly", false, true, true, "", 0) bad("nothing at all") bad("no state", nil, false, true, true, "", 0) bad("a table", {}, false, true, true, "", 0) bad("a number", 0 / 0, false, true, true, "", 0)
bad("held is a word", "land", false, "yes", true, "", 0) bad("wet is a number", "land", 1, true, true, "", 0) bad("open is missing", "land", false, true, nil, "", 0)
bad("an unknown move", "land", false, true, true, "Fly", 0) bad("a long word", "land", false, true, true, ("x"):rep(1e5), 0) bad("no move", "land", false, true, true, nil, 0)
bad("not a number", "land", false, true, true, "", 0 / 0) bad("a word as number", "land", false, true, true, "", "1") check("nothing was written", WRITES, before)
s.say(p, "land", false, false, false, "", 0, "Golden", "Stormray", 1e9) STEP(0.2) check("nobody asked for more", look(p), FRESH)
s.say(PERSON(99), "land", false, true, true, "", 0) check("a stranger", look(p), FRESH)''')
t("only what's yours",'''
local s = SERVER() local p = s.join(1) STEP(0.5) local c = p.Character
s.ask(p, "umbrella", "Golden") check("can't pay for it", c:GetAttribute("Umbrella"), "Old") s.ask(p, "umbrella", "Diamond") check("doesn't exist", c:GetAttribute("Umbrella"), "Old")
s.ask(p, "catch", "Stormray", 1e6) check("too heavy to be true", c:GetAttribute("Fish"), nil) s.ask(p, "catch", "Whale", 5) check("not a fish", c:GetAttribute("Fish"), nil)
s.ask(p, "catch", "Old Trenchlight", 160) check("a real one", c:GetAttribute("Fish"), "Old Trenchlight") local at = c:GetAttribute("FishAt") check("caught just now", workspace:GetServerTimeNow() - at < 0.1, true)
s.ask(p, "catch", "Puddle Perch", 1) check("nobody is that quick", c:GetAttribute("Fish") .. (c:GetAttribute("FishAt") - at), "Old Trenchlight0.0")
STEP(3) s.ask(p, "catch", "Puddle Perch", 1) check("the next one", c:GetAttribute("Fish"), "Puddle Perch") check("   is a new one", c:GetAttribute("FishAt") > at, true)
s.ask(p, "sell") s.ask(p, "umbrella", "Reef") check("bought", c:GetAttribute("Umbrella"), "Reef") s.ask(p, "umbrella", "Old") check("the old one again", c:GetAttribute("Umbrella"), "Old")''')
t('too often','''
local s = SERVER() local p = s.join(1) STEP(0.5) local c, changes, last = p.Character, 0, nil
local function count() local m = c:GetAttribute("MoveAt") if m ~= last then changes, last = changes + 1, m end end count() changes = 0
for k = 1, 500 do s.say(p, "land", false, false, false, "Wave", k) count() end check("500 at once", changes, 1)
s.say(p, "swim", true, true, false, "", 501) check("the next one waits", c:GetAttribute("Mode"), "land") STEP(0.11) check("and then it's there", look(p), "Old swim true true false  nil") STEP(0.5)
changes = 0 local from = os.clock() for k = 1, 300 do s.say(p, "land", false, false, k % 2 == 0, "Wave", 1000 + k) STEP(0.01) count() end from = os.clock() - from
print(("   %d changes in %.1f seconds without a break"):format(changes, from)) check("not more than ten a second", changes <= from * 10 + 1, true) check("but not less either", changes >= from * 8, true)
s.say(p, "sit", false, false, true, "", 2000) STEP(0.2) check("the last word counts", look(p), "Old sit false false true  nil")
local w = WRITES for k = 1, 50 do s.say(p, "sit", false, false, true, "", 2000) STEP(0.02) end check("nothing new, nothing written", WRITES, w)''')
t('a move once more','''
local s = SERVER() local p = s.join(1) STEP(0.5) local function at() return p.Character:GetAttribute("MoveAt") end
s.say(p, "land", false, false, false, "Wave", 1) local first = at() STEP(1) s.say(p, "land", false, true, false, "Wave", 1) check("still the same", at(), first)
STEP(1) s.say(p, "land", false, true, false, "Wave", 2) local again = at() check("again", again > first, true) STEP(1) s.say(p, "land", false, true, false, "", 2) check("over", at() > again, true)''')
t('a new body','''
local s = SERVER() local p = s.join(1) STEP(0.5) s.ask(p, "catch", "Old Trenchlight", 160) s.ask(p, "sell") s.ask(p, "umbrella", "Frog") s.say(p, "land", false, true, true, "Dance", 3)
local was, old, at = look(p), p.Character, p.Character:GetAttribute("MoveAt") STEP(2) local c = s.body(p) check("a different one", c ~= old and old:HasTag("PuddleBody") == false, true) check("the same person", look(p), was) check("dancing since then", c:GetAttribute("MoveAt"), at) check("the others find it", c:HasTag("PuddleBody"), true)
p.Character = nil s.say(p, "swim", true, true, false, "", 3) check("between two bodies", #ERRORS, 0) s.body(p) check("nothing gets lost", look(p), "Frog swim true true false  Old Trenchlight")''')
t('slow saves, coming back','''
local s = SERVER() local p = s.join(7) STEP(0.5) s.ask(p, "catch", "Old Trenchlight", 160) s.ask(p, "sell") s.ask(p, "umbrella", "Melon") s.leave(p) STEP(1)
STORE.wait = 3 local s2 = SERVER() local q = s2.join(7) STEP(1) check("still opening", look(q), FRESH) s2.say(q, "land", false, true, true, "", 0) STEP(4) check("there it is", look(q), "Melon land false true true  nil")
STORE.wait = 0.2 s2.leave(q) STEP(1) local early = PERSON(7) early.Parent = workspace local s3 = SERVER(early) s3.body(early) STEP(0.5) check("here before the script", look(early), "Melon land false false false  nil")''')
t('leaving','''
local s = SERVER() local p, q = s.join(1), s.join(2) STEP(0.5) s.say(p, "land", false, true, true, "", 0) s.say(p, "swim", true, true, false, "", 0) local c = p.Character s.leave(p) STEP(0.5) check("what was still in line", c:GetAttribute("Mode"), "land")
s.say(p, "sit", false, true, true, "", 0) STEP(0.2) check("too late", c:GetAttribute("Mode"), "land") s.saves.shown(p, "Fish", "Stormray") check("no fish either", c:GetAttribute("Fish"), nil) s.say(q, "sit", false, true, true, "", 0) check("the other one goes on", look(q), "Old sit false true true  nil")''')
print('PASSED',L.eval('PASS'),'WRONG',L.eval('FAILS'))
