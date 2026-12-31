from play1 import *
x('''
local V = Vector3.new
LOGS = {}
Market = require(PLAYER.PlayerScripts.PuddleMarket)
local last = {}
function note(k, v) v = tostring(v) if last[k] ~= v then last[k] = v LOGS[#LOGS + 1] = ("%6.1f  %s: %s"):format(os.clock(), k, v) end end
local api -- find the game's own state through the guide
function BOTSTEP(pullOn)
	local pos = HRP.Position
	local words = saying() or lean()
	note("plop", words) note("hint", Guide.hint) note("big", UI.root.Big.Text)
	local h = Guide.hint or ""
	local home = World.Home
	local pud for _, p in ipairs(World.puddles) do if p.isle == home and p.n == 1 then pud = p end end
	local below = pos.Y < -98
	BOT.move, BOT.aim = V(0, 0, 0), nil
	local act = game:GetService("ReplicatedStorage").PuddleInput
	local function pull(on) if (MOUSEDOWN or false) ~= on then MOUSEDOWN = on; (on and act.Pull.Pressed or act.Pull.Released):Fire() end end
	if h == "Press 1" then
		pull(false)
		if (T1 or 0) == 0 then T1 = os.clock() + 1.4 elseif os.clock() > T1 then T1 = 1e9 act.Umbrella.Pressed:Fire() end
		return
	end
	if below then
		local fish for _, c in ipairs(Fish.list) do if c.tame or TARGET == c then fish = c end end
		if h:match("Point at") or h:match("hook") then
			if fish then BOT.aim = fish.pos aimAt(fish.pos, true) pull(true) end
		elseif h:match("pull") then
			local g = UI.root.Grip.Frame
			local share = 0
			for _, c in ipairs(UI.root.Grip:GetChildren()) do if c._c == "Frame" then share = c.Size.X.Scale end end
			if fish then aimAt(fish.pos, true) end
			if MOUSEDOWN then if share < 0.36 then pull(false) end elseif share > 0.8 then pull(true) end
		elseif h:match("Look up") or h:match("Swim up") then
			pull(false)
			aimAt(pud.down.Position, true) BOT.move = V(BOT.look.X, 0, BOT.look.Z).Magnitude > 0.05 and V(BOT.look.X, 0, BOT.look.Z).Unit or V(1, 0, 0)
		else pull(false) end
		return
	end
	pull(false)
	local go
	local PPS, stall = game:GetService("ProximityPromptService"), Market.isles.Home
	local function every() if os.clock() > (ACTAT or 0) then ACTAT = os.clock() + 0.8 return true end end -- as quick as a person
	if h:match("at the stall to sell") then
		go = stall.stand if flat(go, pos) < 3 and every() then PPS.PromptTriggered:Fire(stall.sell) end
	elseif h:match("buy one you like") then
		go = stall.rack
		if flat(go, pos) < 3 and every() then
			if UI.anyOpen() ~= "Shop" then PPS.PromptTriggered:Fire(stall.shop) else local b = UI.root.Shop.Board b.Thumb2.Activated:Fire() b.Buy.Activated:Fire() end
		end
	elseif h:match("buy an upgrade") then
		if every() then if UI.anyOpen() ~= "Upgrades" then act.Upgrades.Pressed:Fire() else UI.root.Upgrades.Board.Lungs.Buy.Activated:Fire() end end
	elseif h:match("for the map") then if every() then act.Map.Pressed:Fire() end
	elseif h:match("Press E") or h:match("Walk up") then
		local b = workspace.Fleet:GetChildren()[1]
		if b then
			if flat(b.Seat.Position, pos) < 19 then
				if not SATAT then SATAT = os.clock() + 1 end
				if os.clock() > SATAT then b.Seat.HopIn.Triggered:Fire(PLAYER) end
			else go = b.Seat.Position end
		end
	elseif words == "Follow me!" or words == "Jump in HERE!" or words == "Come on!" or words == "Over HERE!" or words == "It's only water!" or words == "Hop in!" then go = pud.up.Position
	elseif words and (words:match("surprise") or words:match("This way") or words:match("dock")) then go = home.dock:GetAttribute("Stand") end
	if go and flat(go, pos) > 1.5 then aimAt(go) BOT.move = BOT.look end
end
BOTON = true
RUN.PreSimulation:Connect(function() if BOTON then BOTSTEP() end end)
''')

def log(n=60):
    k=L.eval('#LOGS'); print('\n'.join('   '+L.eval('LOGS[%d]'%i) for i in range(max(1,k-n+1),k+1)))
def show(tag):
    print(tag,'| guide',L.eval('Guide.active'),'finished',L.eval('Guide.finished'),'state',L.eval('API.state()'),'riding',L.eval('Boat.riding'),'coins',L.eval('UI.root.Corner.Coins.Text'),'at',L.eval('tostring(HRP.Position)'),'boats',L.eval('#workspace.Fleet:GetChildren()'),'row',L.eval('UI.root.Progress.Visible'),'lean',L.eval('UI.root.Lean.Visible'),'big',L.eval('UI.root.Big.Text'))
