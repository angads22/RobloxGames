-- The job board in town: someone wants a few of one fish and pays extra for it. One job at a time.
-- The server picks the job, counts your catches and pays (PlayerSaves). The jobs are in ReplicatedStorage.PuddleGoods, the board is built by ServerStorage.WorldOther.
local J = {job = nil}
local Goods = require(game:GetService("ReplicatedStorage"):WaitForChild("PuddleGoods"))
local function get(n) return require(script.Parent:WaitForChild(n)) end
local UI, Sound, World, Save = get("PuddleUI"), get("PuddleSound"), get("PuddleWorld"), get("PuddleSave")
local GOLD = Color3.fromRGB(255, 222, 120)
local prompt = World.Town and World.Town.top:FindFirstChild("JobPrompt", true)
local turn = 0

local function later(wait, msg, color) -- after "You caught a ..." has been read. Only the newest one still counts
	turn += 1
	local mine = turn
	task.delay(wait, function() if turn == mine then UI.shout(msg, color) end end)
end
local function where(name) for _, j in Goods.JOBS do if j.fish == name then return j.where end end return "" end
local function label()
	if not prompt then return end
	local j = J.job
	prompt.ActionText = j and "Read it again" or "Take a job"
	prompt.ObjectText = j and ("%s: %d of %d"):format(j.fish, j.got, j.n) or "Job board"
end
local function tell(wait)
	local j = J.job
	later(wait, ("Wanted: %d x %s, %s. Pays %d extra"):format(j.n - j.got, j.fish, where(j.fish), j.pay), GOLD)
end
function J.ask() -- you're at the board
	if J.job then tell(0) else Save.tell("job") end
end
function J.heard(s, first) -- the server's newest answer
	local old, new = J.job, s.job
	J.job = new
	label()
	if first then return end -- just joined: the board shows it, no need to shout
	if new and not old then
		tell(0)
		Sound.tune({0, 5, 9}, 0.09)
	elseif new and new.got > old.got then
		later(2.4, ("Job: %d of %d %s"):format(new.got, new.n, new.fish), GOLD)
	elseif old and not new then
		later(2.4, ("Job done! +%d coins"):format(old.pay), GOLD)
		task.delay(2.4, Sound.tune, {0, 4, 7, 12, 16}, 0.09)
	end
end
label()
return J
