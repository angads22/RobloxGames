-- So that players see each other: every screen says in a few words what its own body is doing. This checks it and writes it on the character, for all the other screens (PuddlePlayers moves the body there).
-- Which umbrella you have comes from the save, so nobody can show off one that isn't theirs. The fish is a catch that PlayerSaves has accepted (it can't know if you really caught it, only if you could have).
local GAP = 0.1 -- seconds between two changes of one player. If more comes in, the newest waits for its turn and the rest is forgotten
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local Goods, Saves = require(RS:WaitForChild("PuddleGoods")), require(script.Parent:WaitForChild("PlayerSaves"))
local MODES = {land = true, sit = true, swim = true, tow = true, drag = true, heave = true} -- what PuddleRig can do. tow: a tired fish behind you, drag: the fish pulls, heave: you pull
local MOVES = {[""] = true} -- nothing from the wheel right now
for _, name in Goods.MOVES do MOVES[name] = true end

local live = {} -- player -> what the others see
local ORDER = {"Umbrella", "Mode", "Wet", "Held", "Open", "Move", "MoveAt", "Fish", "FishAt"} -- they arrive in this order. The times come after what they belong to, because a new time is what makes the other screens look
local function write(p) -- on the body they have right now
	local c = p.player.Character
	if not c then return end
	for _, k in ORDER do if c:GetAttribute(k) ~= p.now[k] then c:SetAttribute(k, p.now[k]) end end
end
local function born(p, c)
	write(p)
	c:AddTag("PuddleBody") -- PuddlePlayers looks for these
end
local function stamp() return workspace:GetServerTimeNow() end -- the same clock on every screen, so whoever looks later knows how long it has been going on

local function take(p)
	local w, now = p.wait, p.now
	p.wait, p.at = nil, os.clock()
	if w.Move ~= now.Move or w.n ~= p.n then now.MoveAt = stamp() end -- the same move once more counts as a new one
	now.Mode, now.Wet, now.Held, now.Open, now.Move, p.n = w.Mode, w.Wet, w.Held, w.Open, w.Move, w.n
	write(p)
end
local remote = Instance.new("RemoteEvent")
remote.Name = "PoseRemote"
-- wet: the umbrella points ahead, as in the water. held: it's in your hand, not on your back. n: how many moves you've started so far
remote.OnServerEvent:Connect(function(player, mode, wet, held, open, move, n)
	local p = live[player]
	if not p or not MODES[mode] or not MOVES[move] or type(wet) ~= "boolean" or type(held) ~= "boolean" or type(open) ~= "boolean" or type(n) ~= "number" or n ~= n then return end
	local first = p.wait == nil
	p.wait = {Mode = mode, Wet = wet, Held = held, Open = open, Move = move, n = n}
	if not first then return end -- one is in line already, it takes this one along
	local rest = p.at + GAP - os.clock()
	if rest > 0 then task.wait(rest) end
	if live[player] == p then take(p) end
end)
remote.Parent = RS

function Saves.shown(player, what, v) -- "Umbrella" or "Fish"
	local p = live[player]
	if not p then return end
	p.now[what] = v
	if what == "Fish" then p.now.FishAt = stamp() end
	write(p)
end

local function join(player)
	if live[player] then return end
	local p = {player = player, at = -GAP, n = 0, now = {Umbrella = Saves.umbrella(player) or Goods.UMBRELLAS[1].key, Mode = "land", Wet = false, Held = false, Open = false, Move = "", MoveAt = 0}}
	live[player] = p
	player.CharacterAdded:Connect(function(c) born(p, c) end)
	if player.Character then born(p, player.Character) end
end
Players.PlayerAdded:Connect(join)
for _, q in Players:GetPlayers() do join(q) end
Players.PlayerRemoving:Connect(function(player) live[player] = nil end)
