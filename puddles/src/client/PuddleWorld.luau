-- The open world on your screen: which islands are near, what can be hidden to keep it fast, treasure chests, windmills.
local World = {isles = {}, puddles = {}, chests = {}, holes = {}}
local V, A = Vector3.new, CFrame.Angles
local Sound = require(script.Parent:WaitForChild("PuddleSound"))
local kit = game:GetService("ReplicatedStorage"):WaitForChild("LowPolyKit")
local root, home = workspace:WaitForChild("World"), workspace:WaitForChild("PuddleTest")
local TINY = {Tuft1 = true, Tuft2 = true, Reed = true, Flower1 = true, Flower2 = true, Flower3 = true, Mushroom = true, Shell = true, Starfish = true, Paving = false}

---------------------------------------------------------------- hide what's too far away to matter, a few pieces per frame
local queue = {}
local function bundle(list, on, off) return {items = list, on = on, off = off, shown = true, busy = 0} end
local function gather(...)
	local out = {}
	for _, f in {...} do for _, c in f:GetChildren() do table.insert(out, {c, f}) end end
	return out
end
local function toggle(b, show)
	if b.shown == show then return end
	b.shown = show
	local i = table.find(queue, b)
	if not i then table.insert(queue, b) b.busy = 0 end
	b.busy = 0
end
local function work(budget)
	while budget > 0 and queue[1] do
		local b = queue[1]
		b.busy += 1
		local e = b.items[b.busy]
		if e then
			if e[1].Parent ~= (b.shown and e[2] or nil) then e[1].Parent = b.shown and e[2] or nil budget -= 1 end
		else
			table.remove(queue, 1)
		end
	end
end

---------------------------------------------------------------- read the map
for _, f in root:GetChildren() do
	local title = f:GetAttribute("Title")
	if not title then continue end
	local isle = {key = f.Name, title = title, at = f:GetAttribute("Center"), r = f:GetAttribute("Radius"), folder = f, bundles = {}}
	if f.Name == "Home" then
		isle.top, isle.under = home:WaitForChild("Street"), home:WaitForChild("Below")
		isle.view = {up = isle.top:WaitForChild("Island"), down = isle.under:WaitForChild("FlippedIsland"), reef = isle.under:WaitForChild("Reef")}
		isle.den = {key = "Home", min = V(-94, -172, -92), max = V(206, -104, 96)}
	else
		isle.top, isle.under = f:WaitForChild("Top"), f:FindFirstChild("Under")
		local props, small, rest = isle.top:WaitForChild("Props"), {}, {}
		for _, c in props:GetChildren() do table.insert((TINY[c.Name] or c:GetAttribute("Small")) and small or rest, {c, props}) end
		isle.small = bundle(small, 330, 420)
		table.insert(isle.bundles, isle.small)
		table.insert(isle.bundles, bundle(rest, 780, 900)) -- far away only the land itself stays
		if isle.under then
			isle.view = {up = isle.top, down = isle.under:WaitForChild("Flipped"), reef = isle.under:WaitForChild("Reef")}
			local d = f:GetAttribute("Den") or V(86, -168, 86) -- how far the fish may roam under this island
			isle.den = {key = f.Name, min = isle.at + V(-d.X, d.Y, -d.Z), max = isle.at + V(d.X, -106, d.Z)}
		end
	end
	local n = 1
	while isle.top:FindFirstChild("Puddle" .. n) and isle.under do
		table.insert(World.puddles, {isle = isle, n = n, up = isle.top["Puddle" .. n], down = isle.under:WaitForChild("Puddle" .. n), rimUp = isle.top["Rim" .. n], rimDown = isle.under:WaitForChild("Rim" .. n)})
		n += 1
	end
	if f.Name ~= "Home" and isle.under then
		isle.deep = bundle(gather(isle.under.Flipped.Ground, isle.under.Flipped.Props, isle.under.Reef, isle.under), 150, 240)
		table.insert(isle.bundles, isle.deep)
	end
	local shelf = f:FindFirstChild("Shelf")
	if shelf then table.insert(isle.bundles, bundle(gather(shelf), 330, 430)) end
	isle.dock = f:FindFirstChild("BoatSpot", true)
	table.insert(World.isles, isle)
	World[f.Name] = isle
end
-- blue holes: deep shafts in the open sea, each with its own fish
for _, h in root:FindFirstChild("Holes") and root.Holes:GetChildren() or {} do
	local at, r = h:GetAttribute("At"), h:GetAttribute("R")
	local k = r * 0.72
	table.insert(World.holes, {at = at, r = r, den = {key = "Hole", min = at + V(-k, h:GetAttribute("Floor") + 8, -k), max = at + V(k, -44, k)}})
end
function World.hole(pos) for _, h in World.holes do if ((pos - h.at) * V(1, 0, 1)).Magnitude < h.r * 0.95 then return h end end end
function World.ready(isle) return not isle.deep or (isle.deep.shown and not table.find(queue, isle.deep)) end
function World.loading() return #queue > 0 end

local ground = RaycastParams.new()
ground.FilterType, ground.IgnoreWater = Enum.RaycastFilterType.Include, true
function World.solid() return {home, root, workspace.Terrain} end
ground.FilterDescendantsInstances = {home.Street, root}
function World.land(x, z)
	local hit = workspace:Raycast(V(x, 150, z), V(0, -200, 0), ground)
	return hit and hit.Position
end
-- a safe dry spot on an island, near its dock
function World.shore(isle)
	if isle.key == "Home" then return V(-34, 6, 36) end
	if isle.folder:GetAttribute("Shore") then return isle.folder:GetAttribute("Shore") end
	local to = isle.dock and (isle.dock.Position - isle.at) * V(1, 0, 1) or V(0, 0, 1)
	for k = 0.84, 0.5, -0.06 do
		local p = isle.at + to.Unit * isle.r * k
		local hit = World.land(p.X + 7, p.Z + 7)
		if hit and hit.Y > 1.5 then return hit + V(0, 4, 0) end
	end
	return isle.at + V(0, 60, 0)
end
function World.nearest(pos)
	local best, d
	for _, i in World.isles do
		local e = ((pos - i.at) * V(1, 0, 1)).Magnitude - i.r
		if not d or e < d then best, d = i, e end
	end
	return best, d
end

---------------------------------------------------------------- windmills and anything else that turns
local spinners = {}
for _, p in root:GetDescendants() do
	if p.Name == "Turn" and p:GetAttribute("Hub") then
		local hub = p:GetAttribute("Hub")
		table.insert(spinners, {p = p, hub = hub, rel = hub:ToObjectSpace(p.CFrame), v = p:GetAttribute("Speed") or 0.4})
	end
end

-- steam rising from the hot springs
local puffs = {}
for _, p in root:GetDescendants() do
	if p.Name == "Steam" and p:GetAttribute("Base") then table.insert(puffs, {p = p, at = p.Position, base = p:GetAttribute("Base"), size = p.Size, own = #puffs * 0.37 % 1}) end
end
-- the bell on Frostbell's summit: ring it and it swings
local bell = {parts = {}, t = 99}
do
	local cold = root:FindFirstChild("Frostbell")
	for _, p in cold and cold.Top.Props:GetChildren() or {} do
		if p.Name == "Bell" then
			bell.top = p:GetAttribute("Top") or bell.top
			table.insert(bell.parts, {p = p, cf = p.CFrame})
		end
	end
	if not bell.top then bell.parts = {} end
	for _, b in bell.parts do b.rel = bell.top:ToObjectSpace(b.cf) end
end
function World.ring() bell.t = 0 end

---------------------------------------------------------------- treasure on the sea floor
World.onChest = nil -- the game sets this: called with (coins, position)
local sea = RaycastParams.new()
sea.FilterType, sea.IgnoreWater, sea.FilterDescendantsInstances = Enum.RaycastFilterType.Include, true, {workspace.Terrain}
local chestFolder = Instance.new("Folder")
chestFolder.Name, chestFolder.Parent = "Chests", workspace
function World.floor(x, z)
	local hit = workspace:Raycast(V(x, 0, z), V(0, -300, 0), sea)
	return hit and hit.Position, hit and hit.Normal
end
function World.bury(x, z, worth)
	local at, nrm = World.floor(x, z)
	if not at or at.Y > -9 then return nil end
	local c = {at = at, cf = CFrame.new(at) * CFrame.fromAxisAngle(V(nrm.Z, 0, -nrm.X).Magnitude > 0.01 and V(nrm.Z, 0, -nrm.X).Unit or V(1, 0, 0), math.acos(math.clamp(nrm.Y, -1, 1))) * A(0, x * 0.7, 0), worth = worth or math.round(8 - at.Y * 0.32), lid = 0, open = false}
	table.insert(World.chests, c)
	return c
end
do
	local rng = Random.new(77)
	for _, i in World.isles do
		local want, tries = i.key == "Home" and 4 or 3, 0
		while want > 0 and tries < 30 do
			tries += 1
			local a, d = rng:NextNumber(0, 6.28), i.r + rng:NextNumber(i.key == "Home" and 60 or 45, 150)
			if World.bury(i.at.X + math.cos(a) * d, i.at.Z + math.sin(a) * d) then want -= 1 end
		end
	end
	World.bury(532, 440, 45) -- beside the wreck
	for k = 1, 4 do World.bury(900 + k * 70, -900 + k * 330) end -- down in the trench, far out east
	for _, h in World.holes do World.bury(h.at.X + 6, h.at.Z - 5, 90) end -- at the bottom of every blue hole
end
local function build(c)
	local m = kit.Chest:Clone()
	m:PivotTo(c.cf * CFrame.new(0, 0.7, 0))
	c.model, c.lids = m, {}
	for _, p in m:GetChildren() do
		p.CanCollide = p.Name == "Core"
		if p.Name == "Lid" then
			local h = m.PrimaryPart.CFrame * CFrame.new(p:GetAttribute("Hinge") - V(0, 0.95, 0))
			table.insert(c.lids, {p = p, h = h, rel = h:ToObjectSpace(p.CFrame)})
		end
	end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = Color3.fromRGB(255, 214, 110), 22, 1.4, m.Core
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText, pr.HoldDuration, pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.Enabled = "OpenChest", "Open", "Sunken chest", 0.35, 13, false, not c.open
	pr.Parent = m.Core
	pr.Triggered:Connect(function()
		if c.open then return end
		c.open, c.again, pr.Enabled = true, os.clock() + 180, false
		if World.onChest then World.onChest(c.worth, c.at) end
	end)
	c.prompt = pr
	m.Parent = chestFolder
end

---------------------------------------------------------------- every frame
World.onArrive = nil -- called with the island when you reach it
local check, last, lastAt = 0, nil, {}
function World.update(dt, now, pos, budget)
	work(budget or 60)
	for _, s in spinners do
		if (s.hub.Position - pos).Magnitude < 420 then s.p.CFrame = s.hub * A(0, 0, now * s.v) * s.rel end
	end
	for _, s in puffs do
		if (s.at - pos).Magnitude < 260 then
			local k = (now * 0.15 + s.own) % 1
			s.p.Size = s.size * (0.4 + k)
			s.p.CFrame = CFrame.new(s.at.X + math.sin(k * 5 + s.own * 9) * 1.3, s.base + k * 13, s.at.Z) * A(0, k * 2 + s.own * 6, 0)
			s.p.Transparency = 0.45 + 0.55 * (k < 0.15 and 1 - k / 0.15 or (k - 0.15) / 0.85)
		end
	end
	if bell.t < 7 then
		bell.t += dt
		local swing = math.sin(bell.t * 4.4) * 0.5 * math.max(0, 1 - bell.t / 7)
		for _, b in bell.parts do b.p.CFrame = bell.top * A(0, 0, swing) * b.rel end
	end
	for _, c in World.chests do
		if c.model and c.lid ~= (c.open and 1 or 0) then
			c.lid += math.clamp((c.open and 1 or 0) - c.lid, -dt * 3, dt * 3)
			local k = 1 - (1 - c.lid) ^ 3
			for _, l in c.lids do l.p.CFrame = l.h * A(math.rad(100) * k, 0, 0) * l.rel end
		end
	end
	check -= dt
	if check > 0 then return end
	check = 0.2
	for _, i in World.isles do
		local d = ((pos - i.at) * V(1, 0, 1)).Magnitude - i.r
		i.away = d
		for _, b in i.bundles do
			if d < b.on then toggle(b, true) elseif d > b.off then toggle(b, false) end
		end
		if d < 58 and pos.Y > -60 and last ~= i then
			last = i
			if now - (lastAt[i] or -99) > 45 and World.onArrive then World.onArrive(i, not i.seen) end
			i.seen, lastAt[i] = true, now
		elseif last == i and d > 120 then
			last = nil
		end
	end
	for _, c in World.chests do
		local d = (c.at - pos).Magnitude
		if d < 210 and not c.model then build(c) elseif d > 260 and c.model then c.model:Destroy() c.model = nil c.lid = 0 end
		if c.open and now > c.again and d > 60 then
			c.open = false
			if c.prompt then c.prompt.Enabled = true end
		end
	end
end
return World
