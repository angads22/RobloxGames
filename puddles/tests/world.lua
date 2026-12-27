-- builds the whole map in the stand-in, plus a simple old home island, a body with legs, and boats that float
local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local test = workspace.PuddleTest
local function part(parent, name, size, cf, color) local p = Instance.new("Part") p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = name, size, cf, color or rgb(120, 170, 90), Enum.Material.Grass, true p.Parent = parent return p end
part(test.Street.Island, "Ground", V(124, 6, 124), C(0, 1.88, 0))
part(test.Below.FlippedIsland, "Ground", V(124, 6, 124), C(0, -101.88, 0))
local reef = Instance.new("Folder") reef.Name = "Reef" reef.Parent = test.Below
for _, side in ipairs({"Street", "Below"}) do for n = 1, 3 do local p = test[side]["Puddle" .. n] p:SetAttribute("Radius", 9) p:SetAttribute("CloseAt", 0) end end
local home = workspace.World.Home
home:SetAttribute("Title", "Drizzle Cay") home:SetAttribute("Center", V(0, 0, 0)) home:SetAttribute("Radius", 62)
for k = 0, 8 do part(home, "Dock", V(2.6, 0.5, 8), C(-60 - k * 2.4, 4.6, 20), rgb(150, 106, 74)) end
local spot = part(home, "BoatSpot", V(6, 1, 10), C(-92, 0.5, 20) * A(0, 1.57, 0)) spot.Transparency = 1 spot.CanCollide = false
spot:SetAttribute("Stand", V(-78, 7.6, 20))
kit._auto = KITAUTO
part(test.Street, "Tank", V(7, 4, 5), C(-6, 6.9, 48), rgb(190, 230, 240)) -- the fish tank
local I = require(SS.WorldIsles)
LOG = I.all() .. "\n" .. tostring(require(SS.WorldTown).build()) .. "\n" .. require(SS.WorldOther).all()
-- the jungle: only the ledges you stand on. The real one is far too big for the stand-in
local Map = require(RS.JungleMap)
do
	local j, AT = Instance.new("Folder"), Map.AT
	j.Name = "Jungle"
	for k, v in pairs({Title = "The Jungle", Note = "Follow the path to the camp", Center = AT, Drop = AT + V(109.6, 23.5, 295.9), Face = V(-0.5, 0, -0.87), Bottom = AT.Y - 90, Level = AT.Y, Wild = true}) do j:SetAttribute(k, v) end
	local function gate(parent, cf, to)
		local w = part(parent, "Way", V(11, 13, 4), cf * C(0, 6, 1.2)) w.CanCollide, w.Transparency = false, 1
		w:SetAttribute("To", to) w:SetAttribute("Kind", "fall") w:SetAttribute("R", 8)
	end
	part(j, "Ground", V(70, 4, 70), C(AT + V(108, 18.5, 296)))
	gate(j, C(AT + V(128, 20.5, 308)) * A(0, 0.98, 0), "Home")
	part(j, "Dock", V(8, 1, 30), C(AT + V(40, 1.9, 640))) -- the pier
	local spot = part(j, "BoatSpot", V(6, 1, 10), C(AT + V(54, 0, 674)) * A(0, math.pi, 0)) spot.CanCollide, spot.Transparency = false, 1
	spot:SetAttribute("Stand", AT + V(40, 5.4, 646))
	for _, s in ipairs({{-46, 31, -192, 70}, {-60, 112.7, -262, 60}, {346, 28, -86, 45}, {-206, 12.4, 176, 45}, {181, 65, 150, 40}}) do
		part(j, "Ground", V(24, 4, 24), C(AT + V(s[1], s[2] - 2, s[3])))
		local p = part(j, "ChestSpot", V(2, 1, 2), C(AT + V(s[1], s[2], s[3]))) p.CanCollide, p.Transparency = false, 1
		p:SetAttribute("Worth", s[4])
	end
	j.Parent = workspace.Worlds
	local g = Instance.new("Folder") g.Name = "JungleGate"
	gate(g, C(34, 1.8, -34) * A(0, 2.4, 0), "Jungle") -- not where it really stands: here the other ways in are somewhere else, and this one needs its distance to them
	g.Parent = test.Street:FindFirstChild("Props") or test.Street
end
local bathAt, glowAt = workspace.Worlds.Bath:GetAttribute("Center"), workspace.Worlds.Glow:GetAttribute("Center") -- the game hides the worlds you're not in
local prop = Instance.new("Folder") -- what the island keeps for its people
for _, n in ipairs({"Pull", "Umbrella", "Map"}) do
	local f = RS:FindFirstChild("PuddleInput") or (function() local q = Instance.new("Folder") q.Name = "PuddleInput" q.Parent = RS return q end)()
	local a = Instance.new("InputAction") a.Name = n a.Parent = f
	local t = Instance.new("InputBinding") t.Name = "Touch" t.Parent = a
end
-- who drives: the bot sets BOT.move (horizontal), BOT.look, BOT.mouse
BOT = {move = V(0, 0, 0), look = V(0, 0, -1), jump = false}
local cam = workspace.CurrentCamera
METHODS({
	WorldToViewportPoint = function(c, p)
		local l = c._p.CFrame:Inverse() * p
		local s = c._p.ViewportSize
		local k = s.Y / 2 / math.tan(math.rad(c._p.FieldOfView / 2))
		local on = l.Z < 0
		local x, y = s.X / 2 + l.X / math.max(-l.Z, 0.01) * k, s.Y / 2 - l.Y / math.max(-l.Z, 0.01) * k
		return V(x, y, -l.Z), on and x > 0 and x < s.X and y > 0 and y < s.Y
	end,
	InvokeServer = function(r, ...)
		local a = r._p.OnServerInvoke(PLAYER, ...)
		if r.Name ~= "SaveRemote" then return a end
		task.wait(LAG or 0.1)
		return PLAIN(a, "answer")
	end,
	FireServer = function(r, ...) -- a moment later, and only plain things arrive
		local a, n = {...}, select("#", ...)
		for i = 1, n do PLAIN(a[i], "message") end
		task.delay(LAG or 0.05, function() r.OnServerEvent:Fire(PLAYER, table.unpack(a, 1, n)) end)
	end,
	SetNetworkOwner = function() end, PreloadAsync = function() end, IsLoaded = function() return true end, SetStateEnabled = function() end,
	GetState = function(h) return h._state or Enum.HumanoidStateType.Running end,
	ChangeState = function() end, GetAppliedDescription = function() end, LoadAnimation = function() return {} end,
})
MORE_DEFAULTS()
for _, b in ipairs(RS.Boats:GetChildren()) do rawset(b.Seat, "_m", {Sit = function(seat, hum) seat.Occupant = hum hum.Sit = true hum.SeatPart = seat end}) end
UISM = game:GetService("UserInputService")._m
UISM.GetMouseLocation = function()
	if BOT.aim then local p = cam:WorldToViewportPoint(BOT.aim) return Vector2.new(p.X, p.Y) end
	return cam.ViewportSize / 2
end
function BODY(at)
	local m = Instance.new("Model") m.Name = "Tester"
	local h = part(m, "HumanoidRootPart", V(2, 2, 1), C(at)) h.Transparency = 1 h.Anchored = false h.AssemblyLinearVelocity = V(0, 0, 0)
	for _, n in ipairs({"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do part(m, n, V(1, 2, 1), C(at)) end
	for _, j in ipairs({{"RootJoint", h, "Torso", C(0, 0, 0), C(0, 0, 0)}, {"Neck", "Torso", "Head", C(0, 1, 0), C(0, -0.5, 0)}, {"Right Shoulder", "Torso", "Right Arm", C(1, 0.5, 0), C(-0.5, 0.5, 0)}, {"Left Shoulder", "Torso", "Left Arm", C(-1, 0.5, 0), C(0.5, 0.5, 0)},
		{"Right Hip", "Torso", "Right Leg", C(1, -1, 0), C(0.5, 1, 0)}, {"Left Hip", "Torso", "Left Leg", C(-1, -1, 0), C(-0.5, 1, 0)}}) do
		local a = type(j[2]) == "string" and m[j[2]] or j[2]
		local k = Instance.new("Motor6D") k.Name, k.Part0, k.Part1, k.C0, k.C1, k.Transform, k.Parent = j[1], a, m[j[3]], j[4], j[5], C(0, 0, 0), a
	end
	m.PrimaryPart = h
	local hum = Instance.new("Humanoid") hum.FloorMaterial = Enum.Material.Air hum.JumpHeight = 7.2 hum.MoveDirection = V(0, 0, 0) hum.Jump = false hum.Parent = m
	m.Parent = workspace
	return m
end
local feet = RaycastParams.new()
feet.FilterDescendantsInstances = {test, workspace.World, workspace.Worlds}
feet.RespectCanCollide = true
local vy = 0
SWIMMING = false
RUN.PostSimulation:Connect(function(dt) -- after the game's own step
	local c = PLAYER.Character
	if not c then return end
	local h, hum = c.HumanoidRootPart, c.Humanoid
	local pos = h.Position
	local v = V(0, 0, 0)
	local fleet = workspace:FindFirstChild("Fleet")
	for _, b in ipairs(fleet and fleet:GetChildren() or {}) do -- boats obey their two movers
		local hull = b.PrimaryPart
		local push, turn = hull:FindFirstChild("Push"), hull:FindFirstChild("Turn")
		local seat = b.Seat
		seat.ThrottleFloat, seat.SteerFloat = seat.Occupant and (BOT.throttle or 0) or 0, seat.Occupant and (BOT.steer or 0) or 0
		if push and turn then
			local to = CFrame.new(hull.Position + push.VectorVelocity * dt) * turn.CFrame.Rotation
			if not rawget(b, "_rel") then local r, inv = {}, hull.CFrame:Inverse() for _, p in ipairs(b:GetDescendants()) do if p:IsA("BasePart") then r[p] = inv * p._p.CFrame end end rawset(b, "_rel", r) end
			for p, rel in pairs(b._rel) do p._p.CFrame = to * rel end
			hull.AssemblyLinearVelocity = push.VectorVelocity
		end
		if seat.Occupant and BOT.jump then seat.Occupant = nil hum.Sit = false h.CFrame = h.CFrame + V(4, 3, 4) BOT.jump = false end
	end
	local mover = h:FindFirstChildOfClass("LinearVelocity")
	local wetHere = pos.Y < -98 or pos.Y < 1.5 and SIM.floor(pos.X, pos.Z) < pos.Y
	local level = 0
	if pos.Y > 2000 then -- the other worlds: only the bath and the canyon hold water
		local q, w = pos - bathAt, (pos - glowAt) * V(1, 0, 1)
		level = 3000
		wetHere = pos.Y < 3001.5 and (math.abs(q.X) < 150 and math.abs(q.Z) < 92 and q.Y > -74 or w.Magnitude < 122 and pos.Y > 2940)
	end
	if pos.Y < 1000 and Map.coast(pos.X - Map.AT.X, pos.Z - Map.AT.Z) > -150 then level = Map.level(pos) wetHere = pos.Y < level + 1.5 end -- lakes and rivers at many heights
	local solid = workspace:Raycast(pos + V(0, 1.5, 0), V(0, -5.2, 0), feet)
	if solid and pos.Y > -98 and not (pos.Y > 2000 and pos.Y < 2998) then wetHere = false end
	hum.MoveDirection = hum.Sit and V(0, 0, 0) or BOT.move
	hum.Jump = BOT.jump
	local state = Enum.HumanoidStateType.Running
	if hum.Sit then
		state = Enum.HumanoidStateType.Seated
		h.CFrame = hum.SeatPart.CFrame * C(0, 2, 0)
		vy = 0
	elseif mover and mover.Enabled then
		v = mover.VectorVelocity
		if wetHere then state = Enum.HumanoidStateType.Swimming end
	elseif wetHere then
		state = Enum.HumanoidStateType.Swimming
		vy = 0
		local d = BOT.move.Magnitude > 0.05 and BOT.look or V(0, 0, 0)
		v = d * hum.WalkSpeed
		if pos.Y > -98 and pos.Y + v.Y * dt > level + 1 then v = V(v.X, 0, v.Z) end
	else
		v = BOT.move * hum.WalkSpeed
		local thrown = h.AssemblyLinearVelocity
		if thrown.Y > 100 and thrown.Y > vy + 40 then vy = thrown.Y FLING = V(thrown.X, 0, thrown.Z) end
		if LASTV and ((thrown - LASTV) * V(1, 0, 1)).Magnitude > 12 then FLING = V(thrown.X, 0, thrown.Z) end -- scripts may push sideways at any time
		vy = vy - (workspace.Gravity or 196) * dt
		if pos.Y > 2000 and thrown.Y ~= vy and LASTV and thrown ~= LASTV then vy = thrown.Y - (workspace.Gravity or 196) * dt v = V(thrown.X, 0, thrown.Z) FLING = nil end -- gliding. Gravity still pulls, like in Roblox
		hum.FloorMaterial = solid and vy < 1 and Enum.Material.Grass or Enum.Material.Air
		if FLING and pos.Y < 2000 then v = v + FLING if solid and vy < 0 then FLING = nil end end
		if solid then
			local up = solid.Position.Y + 3
			if pos.Y + vy * dt <= up then
				if vy < -20 then hum.StateChanged:Fire(Enum.HumanoidStateType.Freefall, Enum.HumanoidStateType.Landed) end
				vy = 0
				h.CFrame = h.CFrame + V(0, up - pos.Y, 0)
			end
			if BOT.jump then vy = 50 BOT.jump = false hum.StateChanged:Fire(Enum.HumanoidStateType.Running, Enum.HumanoidStateType.Jumping) end
		else
			state = Enum.HumanoidStateType.Freefall
		end
		v = V(v.X, vy, v.Z)
	end
	hum._state = state
	if state ~= Enum.HumanoidStateType.Running then hum.FloorMaterial = Enum.Material.Air end
	if not hum.Sit then
		local to = h.Position + v * dt
		if to.Y < -98 and SIM.hollow(to.X, to.Z) then to = V(to.X, math.max(math.min(to.Y, -101), -190), to.Z) end
		h.CFrame = CFrame.new(to) * h.CFrame.Rotation
		h.AssemblyLinearVelocity = v
		LASTV = v
	else h.AssemblyLinearVelocity = hum.SeatPart.Parent.PrimaryPart.AssemblyLinearVelocity or v end
	for _, n in ipairs({"Head", "Torso", "Left Arm", "Right Arm", "Left Leg", "Right Leg"}) do c[n].CFrame = h.CFrame end
	-- the camera follows
	local eye = h.Position + V(0, 1.5, 0)
	cam.Focus = CFrame.new(eye)
	cam.CFrame = CFrame.lookAt(eye - BOT.look * 12, eye)
end)
