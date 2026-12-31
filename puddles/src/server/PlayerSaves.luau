-- Remembers every player's coins, umbrellas, boats, catches and islands. The real numbers live here: a screen can only ask, and say what happened.
-- Saving works as soon as the game is on Roblox. To try it in Studio too: File > Experience Settings > Security > Enable Studio Access to API Services.
-- Prices and rewards are in ReplicatedStorage.PuddleGoods.
local FRESH = false -- true: in Studio you start as a brand-new player every time, and nothing is kept
local MOST = 4000 -- coins from fish and chests in ten minutes. Fish count when they're caught, not when they're sold
local EVERY = 120 -- seconds between saves. It also saves when someone leaves
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local Goods = require(RS:WaitForChild("PuddleGoods"))
local boats, studio = RS:WaitForChild("Boats"), game:GetService("RunService"):IsStudio()
local Http = game:GetService("HttpService")
local Saves, live, leaving = {}, {}, 0

local store, why = nil, "FRESH is on"
if not (studio and FRESH) then
	local ok, r = pcall(function() return game:GetService("DataStoreService"):GetDataStore("PlayerSaves", studio and "studio" or "global") end) -- playtests have their own saves
	if ok then store = r else why = tostring(r) end
end
if not store then warn("Nothing is saved this time: " .. why) end

---------------------------------------------------------------- opening, writing and closing a save
local function note(book, name, kg) -- one more of these for the fish book
	if type(name) ~= "string" or not Goods.FISH[name] then return end
	local b = book[name] or {n = 0, kg = 0}
	b.n, b.kg = b.n + 1, math.max(b.kg, type(kg) == "number" and kg or 0)
	book[name] = b
end
local function tidy(d) -- a brand-new player, or an older save with whatever is missing filled in
	d = type(d) == "table" and d or {}
	d.coins = type(d.coins) == "number" and math.max(0, math.floor(d.coins)) or 0
	for _, k in {"umbrellas", "boats", "isles", "done", "bag", "look", "up"} do if type(d[k]) ~= "table" then d[k] = {} end end
	if type(d.book) ~= "table" then -- from before there was a fish book: at least what's in the bag is known
		d.book = {}
		for _, f in d.bag do if type(f) == "table" then note(d.book, f.name, f.kg) end end
	end
	for name, b in d.book do if type(b) ~= "table" or type(b.n) ~= "number" or type(b.kg) ~= "number" then d.book[name] = nil end end
	for i = #d.bag, 1, -1 do -- no price on it: from before there was a fish stall, those were paid for when they were caught
		local f = d.bag[i]
		if type(f) ~= "table" or not Goods.FISH[f.name or ""] or type(f.kg) ~= "number" or type(f.worth) ~= "number" then table.remove(d.bag, i) end
	end
	for k, n in d.up do
		local u = Goods.upgrade(k)
		if not u or type(n) ~= "number" or n ~= n then d.up[k] = nil else d.up[k] = math.clamp(math.floor(n), 0, #u.costs) end
	end
	local first = Goods.UMBRELLAS[1].key
	d.umbrellas[first] = true
	if not d.umbrellas[d.umbrella or ""] then d.umbrella = first end
	local j = d.job
	if j ~= nil and not (type(j) == "table" and Goods.FISH[j.fish or ""] and type(j.n) == "number" and type(j.got) == "number" and type(j.pay) == "number") then d.job = nil end
	return d
end
local function nap(try) task.wait(2 ^ (try - 1) * (0.7 + 0.6 * math.random())) end -- longer each time, and not everybody at once
local function barred(err) return studio and (err:find("403") or err:find("API access") or err:find("publish")) ~= nil end -- Studio isn't allowed to save, no use trying again
local function fetch(p)
	local try, waited = 0, 0
	while p.player.Parent do
		local got, busy
		local ok, err = pcall(function()
			store:UpdateAsync(p.key, function(old)
				local lock = type(old) == "table" and old.lock
				got, busy = nil, lock and lock.id ~= p.me and os.time() - lock.at < 300 and waited < 12 -- the server you just left is still writing
				if busy then return nil end
				got = tidy(old)
				got.lock = {id = p.me, at = os.time()}
				return got, {p.id}
			end)
		end)
		if ok and got then return got end
		if ok then
			waited += 2
			task.wait(2)
		else
			try += 1
			if try == 4 or barred(tostring(err)) then return nil, tostring(err) end
			nap(try)
		end
	end
	return nil
end
local function save(p, bye) -- bye: they left, so our name comes off
	while p.busy do task.wait(0.1) end
	p.busy = true
	for try = 1, 5 do
		local lost
		local ok, err = pcall(function()
			store:UpdateAsync(p.key, function(old)
				lost = type(old) ~= "table" or not old.lock or old.lock.id ~= p.me -- another server opened it after us, so that one is newer
				if lost then return nil end
				p.data.lock = not bye and {id = p.me, at = os.time()} or nil
				return p.data, {p.id}
			end)
		end)
		if ok then
			if lost then p.kept = false end
			break
		end
		warn(("Couldn't save %s, try %d: %s"):format(p.player.Name, try, tostring(err)))
		if try < 5 then nap(try) end
	end
	p.busy = false
end

---------------------------------------------------------------- what can happen to you
local function near(p, at, far, tries) -- are you really there? Generous, and it looks more than once: the message can be faster than your body
	for _ = 1, tries or 5 do
		local c = p.player.Character
		local root = c and c:FindFirstChild("HumanoidRootPart")
		if root and ((root.Position - at) * Vector3.new(1, 0, 1)).Magnitude < far then return true end
		if not tries then task.wait(0.3) end
	end
	return false
end
local function once(p, what)
	if p.data.done[what] then return false end
	p.data.done[what] = true
	return true
end
local function rested(p, what, gap) -- at least `gap` seconds since the last time
	local now = os.clock()
	if now - (p.last[what] or -999) < gap then return false end
	p.last[what] = now
	return true
end
local function allow(p, n) -- for what the screen says you found: there's a most you can earn in ten minutes, more than anybody makes by playing
	local now, sum = os.clock(), 0
	for i = #p.earned, 1, -1 do
		if now - p.earned[i][1] > 600 then table.remove(p.earned, i) else sum += p.earned[i][2] end
	end
	n = math.clamp(MOST - sum, 0, n)
	if n > 0 then table.insert(p.earned, {now, n}) end
	return n
end
local function pay(p, n) p.data.coins += allow(p, n) end
local function between(n, a, b) return type(n) == "number" and n >= a and n <= b end
local function show(p, what, v) -- the others get to see it, if somebody listens (PoseServer does)
	if Saves.shown then task.spawn(Saves.shown, p.player, what, v) end
end
local RULES = {}
function RULES.catch(p, name, kg)
	local k = type(name) == "string" and Goods.FISH[name]
	if not k or not between(kg, k.kg[1], k.kg[2]) or not rested(p, "catch", k.energy / 45) then return end -- nobody tires a fish out faster than that
	local f = {name = name, kg = math.round(kg * 10) / 10, worth = allow(p, Goods.worth(k, kg))}
	local _, half = Goods.stow(p.data.bag, f, Goods.stat(p.data.up, "Bag"))
	p.data.coins += half
	show(p, "Fish", name)
	note(p.data.book, name, f.kg)
	local kinds = 0
	for known in p.data.book do if Goods.FISH[known] then kinds += 1 end end
	for _, g in Goods.BOOK do if kinds >= g[1] and once(p, "book" .. g[1]) then p.data.coins += g[2] end end
	local job = p.data.job
	if job and job.fish == name then
		job.got += 1
		if job.got >= job.n then
			pay(p, job.pay)
			p.data.job, p.data.lastJob = nil, name
		end
	end
end
function RULES.sell(p) -- everything in the bag, at a stall. There's one on every island
	if #p.data.bag == 0 then return end
	local there = false
	for try = 1, 5 do
		for _, f in workspace.World:GetChildren() do
			local at = f:GetAttribute("Center")
			if at and near(p, at, (f:GetAttribute("Radius") or 0) + 60, 1) then there = true break end
		end
		if there or try == 5 then break end
		task.wait(0.3)
	end
	if not there then return end
	local wanted = Goods.wanted(os.time())
	for _, f in p.data.bag do p.data.coins += Goods.price(f, wanted) end
	table.clear(p.data.bag)
	once(p, "sold")
end
function RULES.upgrade(p, key) -- one step further
	local u = type(key) == "string" and Goods.upgrade(key)
	local cost = u and u.costs[(p.data.up[key] or 0) + 1]
	if not cost or p.data.coins < cost then return end
	p.data.coins -= cost
	p.data.up[key] = (p.data.up[key] or 0) + 1
end
function RULES.job(p) -- take one from the board in town. You keep it until it's done
	local town = workspace.World:FindFirstChild("Town")
	if p.data.job or not town or not near(p, town:GetAttribute("Center"), town:GetAttribute("Radius") + 60) or p.data.job then return end
	local pick = {}
	for _, j in Goods.JOBS do if j.fish ~= p.data.lastJob then table.insert(pick, j) end end
	local j = pick[math.random(#pick)]
	p.data.job = {fish = j.fish, n = j.n, pay = j.pay, got = 0}
end
local function inJungle(at) -- the only place at home with chests on land
	local j = workspace.Worlds:FindFirstChild("Jungle")
	return j ~= nil and ((at - j:GetAttribute("Center")) * Vector3.new(1, 0, 1)).Magnitude < 700
end
function RULES.chest(p, at, worth)
	if typeof(at) ~= "Vector3" or at.Y > -9 and at.Y < 2000 and not inJungle(at) or not between(worth, 1, 90) or not near(p, at, 40) then return end
	if rested(p, "chest", 1.5) and rested(p, ("%d %d"):format(at.X // 8, at.Z // 8), 170) then pay(p, math.round(worth)) end
end
function RULES.drift(p, at, what) -- something you fished out of the sea. They come one at a time, so six at once and then one every seven seconds is more than anybody finds
	local worth = type(what) == "string" and Goods.DRIFT[what]
	if not worth or typeof(at) ~= "Vector3" or math.abs(at.Y) > 12 or not near(p, at, 70) then return end
	local now = os.clock()
	p.float = math.min((p.float or 6) + (now - (p.floatAt or now)) / 7, 6)
	p.floatAt = now
	if p.float < 1 or what == "Chest" and not rested(p, "raft", 60) then return end
	p.float -= 1
	pay(p, worth)
end
function RULES.whale(p) if once(p, "whale") then p.data.coins += Goods.WHALE end end
function RULES.isle(p, key)
	local f = type(key) == "string" and key ~= "Home" and workspace.World:FindFirstChild(key)
	local at = f and f:GetAttribute("Center")
	if not at or p.data.isles[key] or not near(p, at, f:GetAttribute("Radius") + 150) then return end
	p.data.isles[key] = true
	p.data.coins += Goods.ISLAND
end
function RULES.world(p, key) -- another world, the first time
	local f = type(key) == "string" and workspace.Worlds:FindFirstChild(key)
	local there = f and near(p, f:GetAttribute("Center"), key == "Jungle" and 950 or 700) -- by boat you're there before you land
	if key == "Hole" then -- any of the blue holes
		task.wait(0.6)
		for _, h in workspace.World.Holes:GetChildren() do there = there or near(p, h:GetAttribute("At"), 150, 1) end
	end
	if there and once(p, "world_" .. key) then p.data.coins += Goods.WORLD end
end
function RULES.bell(p) if near(p, workspace.World.Frostbell:GetAttribute("Center"), 90) and once(p, "bell") then p.data.coins += Goods.BELL end end
function RULES.gift(p) if once(p, "gift") then p.data.boats.Driftwood = true end end
function RULES.purse(p) if not p.data.done.tutorial and once(p, "purse") then p.data.coins += Goods.GIFT end end -- Plop's coins, halfway through the tutorial
function RULES.tutorial(p) -- finished or skipped
	RULES.purse(p)
	once(p, "tutorial")
end
function RULES.umbrella(p, key) -- buys it if you don't have it, then puts it in your hand
	for _, u in Goods.UMBRELLAS do
		if u.key == key then
			if not p.data.umbrellas[key] then
				if p.data.coins < u.price then return end
				p.data.coins -= u.price
				p.data.umbrellas[key] = true
			end
			p.data.umbrella = key
			show(p, "Umbrella", key)
		end
	end
end
function RULES.boat(p, key)
	local m = type(key) == "string" and boats:FindFirstChild(key)
	local price = m and m:GetAttribute("Price")
	if not price or p.data.boats[key] or p.data.coins < price then return end
	p.data.coins -= price
	p.data.boats[key] = true
end

function RULES.look(p, kind, s) -- the graphics menu, once for each kind of device. Only what we know, nothing else gets into the save
	if not table.find({"pc", "phone", "pad"}, kind) or type(s) ~= "table" then return end
	local n = {}
	for k, r in {level = {0, 5}, far = {1, 4}, plants = {1, 4}} do
		if not between(s[k], r[1], r[2]) then return end
		n[k] = math.floor(s[k])
	end
	for _, k in {"shade", "glow", "sway", "dust", "speed"} do n[k] = s[k] == true end
	p.data.look[kind] = n
end

local ask = Instance.new("RemoteFunction")
ask.Name, ask.Parent = "SaveRemote", RS
ask.OnServerInvoke = function(player, what, ...)
	while player.Parent and not (live[player] and live[player].data) do task.wait(0.1) end -- still opening the save
	local p = live[player]
	if not p or not p.data or p.waiting > 20 then return nil end -- nobody does that much at once
	if RULES[what] then
		p.waiting += 1
		while p.asking do task.wait() end -- one thing after the other
		p.asking = true
		local ok, err = pcall(RULES[what], p, ...)
		p.asking = false
		p.waiting -= 1
		if not ok then warn("PlayerSaves: " .. tostring(err)) end
	end
	local d = p.data
	return {coins = d.coins, umbrella = d.umbrella, umbrellas = d.umbrellas, boats = d.boats, isles = d.isles, done = d.done, bag = d.bag, book = d.book, look = d.look, up = d.up, job = d.job, failed = p.failed}
end
function Saves.hasBoat(player, key)
	local p = live[player]
	return p ~= nil and p.data ~= nil and p.data.boats[key] == true
end
function Saves.umbrella(player) -- the one in their hand, nil while the save is still opening
	local p = live[player]
	return p and p.data and p.data.umbrella
end

---------------------------------------------------------------- coming and going
local function leave(player)
	local p = live[player]
	if not p or not p.data then return end -- still opening: join() closes it again
	live[player] = nil
	if not p.kept then return end
	leaving += 1
	save(p, true)
	leaving -= 1
end
local function join(player)
	if live[player] then return end
	local p = {player = player, id = player.UserId, key = "User_" .. player.UserId, last = {}, waiting = 0, kept = false, earned = {}, me = Http:GenerateGUID(false)} -- me: the name of this visit. It goes on the save while it's open, so no other server or visit writes it too
	live[player] = p
	local data, err
	if store then data, err = fetch(p) end
	if err then warn("Nothing is saved this time: " .. err) end
	p.kept, p.failed = data ~= nil, err ~= nil and not barred(err)
	p.data = data or tidy()
	show(p, "Umbrella", p.data.umbrella)
	if not player.Parent then return leave(player) end
	local pause = math.random() * EVERY -- so not everybody saves at the same moment
	while p.kept and live[player] == p do
		task.wait(pause)
		pause = EVERY
		if live[player] == p then save(p) end
	end
end
Players.PlayerAdded:Connect(join)
for _, q in Players:GetPlayers() do task.spawn(join, q) end
Players.PlayerRemoving:Connect(leave)
game:BindToClose(function() -- the server is closing: everyone at once, Roblox gives us 30 seconds
	for player in live do task.spawn(leave, player) end
	while leaving > 0 do task.wait(0.1) end
end)
return Saves
