-- The other players. Roblox only tells your screen where they are, so it moves their arms and legs itself, with the same code as yours (PuddleRig and PuddleMoves), and hangs the right umbrella on them.
-- What they're up to stands on their characters: their own screens say it and ServerScriptService.PoseServer checks it. How fast they go and whether they're up in the air is worked out here.
local P = {}
local FAR, NEAR = 150, 50 -- studs from the camera. Further away than FAR nobody moves, up to NEAR it's every frame
local SLOW = 0.05 -- seconds between two looks at somebody who's nearly FAR away
local LAMP = 8 -- studs that the lamps on their umbrellas shine. Yours does more, but lamps that move are expensive: the full light of ten people cost six frames a second
local V, clamp = Vector3.new, math.clamp
local function get(n) return require(script.Parent:WaitForChild(n)) end
local Rig, Gear, Moves, Fish = get("PuddleRig"), get("PuddleGear"), get("PuddleMoves"), get("PuddleFish")
local Players, RS, Tags = game:GetService("Players"), game:GetService("ReplicatedStorage"), game:GetService("CollectionService")
local UMBRELLAS, kit = require(RS:WaitForChild("PuddleGoods")).UMBRELLAS, RS:WaitForChild("LowPolyKit")
local INDEX = {}
for i, u in UMBRELLAS do INDEX[u.key] = i end
local things = Instance.new("Folder") -- their umbrellas and fish
things.Name, things.Parent = "OtherPlayers", workspace

---------------------------------------------------------------- what the others get to know about you
local remote
local sent, sentAt = {}, -9
function P.tell(rig, act) -- every frame, but only what's new goes out, and not more than ten times a second
	remote = remote or RS:FindFirstChild("PoseRemote")
	local now = os.clock()
	if not remote or now - sentAt < 0.1 then return end
	local say = {act.mode == "drag" and act.pulling and "heave" or act.mode, rig.inWater == true, rig.held == true, rig.open == true, Moves.name or "", Moves.count}
	for i, v in say do
		if v ~= sent[i] then
			sent, sentAt = say, now
			remote:FireServer(table.unpack(say))
			return
		end
	end
end

---------------------------------------------------------------- everybody who's here
local here = {} -- character -> what your screen knows about it
local function add(c)
	if here[c] or c.Name == Players.LocalPlayer.Name then return end -- that's you. Your reflections in the puddles are copies of you with the same tag, so it has to be the name
	here[c] = {char = c, away = true, wait = 0, calm = 0, gear = {}, act = {mode = "land", vel = Vector3.zero, speed = 0}}
end
local function gone(c)
	local o = here[c]
	if not o then return end
	here[c] = nil
	if o.moves then o.moves:gone() end
	for _, p in o.gear do p:Destroy() end
end
local function build(o) -- once they're close enough to see
	o.rig = false -- on its way
	task.spawn(function()
		local rig, hum = Rig.new(o.char), o.char:WaitForChild("Humanoid", 10) -- this waits until everything is there
		if not rig or not hum or here[o.char] ~= o then return end
		o.hum, o.moves, o.rig = hum, Moves.body(rig, things), rig
	end)
end
local function equip(o, key)
	for _, old in o.gear do old:Destroy() end
	local i = INDEX[key] or 1
	local a, b = kit["Open" .. i].Core, kit["Closed" .. i].Core
	local openU, stick = a:Clone(), b:Clone()
	openU.Transparency, stick.Transparency = 1, 1
	openU.Parent, stick.Parent = things, things
	o.key, o.gear = key, {openU, stick}
	o.rig:setGear(openU, stick, a.CFrame, b.CFrame)
	Gear.dress(UMBRELLAS[i], openU, stick)
	for _, p in o.gear do
		local lamp = p:FindFirstChildOfClass("PointLight")
		if lamp then lamp.Range = LAMP end
	end
end

local function move(o)
	local c, rig, act, dt = o.char, o.rig, o.act, o.wait
	o.wait = 0
	local mode, key = c:GetAttribute("Mode") or "land", c:GetAttribute("Umbrella")
	local wet, held, open = c:GetAttribute("Wet") == true, c:GetAttribute("Held") == true, c:GetAttribute("Open") == true
	local cf = rig.hrp.CFrame
	local pos, look = cf.Position, cf.LookVector
	local way = pos - (o.pos or pos)

	-- the umbrella
	local swap = o.key ~= nil and key ~= o.key
	if key ~= o.key then equip(o, key) end
	if o.away or way.Magnitude > 40 then -- they've just come into sight or gone through a puddle: no reaching for it, they've had it all along
		o.away, o.calm, act.vel, way = false, 0, Vector3.zero, Vector3.zero
		rig.open = open
		rig:cut(wet)
		if not wet then rig:hold(held) end
		if rig.clip then rig.clipT = rig.clipLen end
	else
		rig:swim(wet)
		rig:shelter(open)
		if swap and held and not wet then rig:redraw() elseif held ~= rig.held then rig:hold(held) end
	end

	-- the body
	local vel = act.vel:Lerp(way / dt, 1 - math.exp(-20 * dt))
	local flat = V(vel.X, 0, vel.Z).Magnitude
	o.calm = math.abs(vel.Y) < 3 and o.calm + dt or 0 -- whoever doesn't rise or fall is standing on something, even if the ray doesn't know it
	act.vel, act.mode, act.pulling = vel, mode == "heave" and "drag" or mode, mode == "heave"
	act.speed = clamp(vel.Magnitude / (mode == "swim" and 19 or 16), 0, 1) -- PuddleCore: 0.8 of how fast you can go
	act.grounded = o.calm > 0.15 or workspace:Raycast(pos, V(0, -4, 0), Fish.query) ~= nil
	act.steer = mode == "sit" and o.look and flat > 3 and clamp(look:Cross(o.look).Y / dt, -1, 1) or 0
	act.aim = wet and (vel.Magnitude > 4 and vel.Unit or look) or nil -- your screen doesn't have their fish, but it's where they're going
	o.pos, o.look = pos, look
	dt = math.min(dt, 0.1)
	rig:update(dt, act)
	o.moves:follow(dt, act, c)
end

local BODY = "PuddleBody" -- the tag from PoseServer
Tags:GetInstanceAddedSignal(BODY):Connect(add)
Tags:GetInstanceRemovedSignal(BODY):Connect(gone)
for _, c in Tags:GetTagged(BODY) do add(c) end
game:GetService("RunService").PreSimulation:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	for c, o in here do
		local root = c:FindFirstChild("HumanoidRootPart")
		local far = root and (root.Position - eye).Magnitude or FAR + 1
		if far > FAR then
			o.away = true
		elseif not o.rig then
			if o.rig == nil then build(o) end
		elseif o.hum.Health > 0 then
			o.wait += dt
			if o.away or o.wait >= SLOW * (far - NEAR) / (FAR - NEAR) then move(o) end
		end
	end
end)
return P
