-- Your coins, umbrellas, boats, catches and islands live on the server (ServerScriptService.PlayerSaves). This asks for them, and tells it what happened.
local S = {state = nil, done = false} -- state: the newest answer. done: your save has been opened (or we gave up)
local remote = game:GetService("ReplicatedStorage"):WaitForChild("SaveRemote")
local sent, open, heard = 0, 0, nil

local function ask(...)
	sent += 1
	open += 1
	local mine = sent
	local ok, s = pcall(remote.InvokeServer, remote, ...)
	open -= 1
	if not ok or not s then return false end
	if mine == sent then -- an older answer doesn't know yet what you did since
		S.state = s
		if heard then heard(s) end
	end
	return true
end
function S.tell(...) task.spawn(ask, ...) end
function S.load()
	task.spawn(function()
		for _ = 1, 3 do
			if ask("load") then break end
			task.wait(1)
		end
		S.done = true
	end)
end
function S.listen(f) -- f gets every new answer
	heard = f
	if S.state then f(S.state) end
end
function S.settle() -- wait until the server has heard everything, 3 seconds at most
	local stop = os.clock() + 3
	while open > 0 and os.clock() < stop do task.wait() end
end
return S
