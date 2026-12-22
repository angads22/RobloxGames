-- Everything that swims. Each kind lives somewhere: under an island's puddles, or out in the open sea at a certain depth.
local F = {list = {}}
local V, A = Vector3.new, CFrame.Angles
local kit = game:GetService("ReplicatedStorage"):WaitForChild("LowPolyKit")
local rng = Random.new()

F.KINDS = require(game:GetService("ReplicatedStorage"):WaitForChild("PuddleGoods")).FISH -- every fish, its colours and what it's worth
F.HOMES = { -- who lives under which island
	Home = {["Puddle Perch"] = 7, Lanternfish = 4, Duskfin = 3, Stormray = 1},
	Town = {["Puddle Perch"] = 5, Lanternfish = 4, Duskfin = 3, Pennyfin = 5, Stormray = 1},
	Pinewatch = {["Puddle Perch"] = 4, Lanternfish = 3, Mossback = 5, Stormray = 1},
	Maple = {["Puddle Perch"] = 4, Duskfin = 3, Emberkoi = 5, Stormray = 1},
	Bonesand = {["Puddle Perch"] = 4, Lanternfish = 3, Duskfin = 2, Bonefin = 5, Stormray = 1},
	Cinder = {Lanternfish = 4, Duskfin = 4, Cindermaw = 5},
	Mire = {Lanternfish = 6, Duskfin = 2, Sporefin = 5, Stormray = 1},
	Frostbell = {["Puddle Perch"] = 3, Lanternfish = 3, Duskfin = 3, Glasswing = 4},
	Court = {Lanternfish = 4, Duskfin = 4, Stormray = 2, ["Crown Ray"] = 3},
	Wreck = {["Puddle Perch"] = 4, Lanternfish = 2, ["Rust Snapper"] = 4},
	Keys = {["Puddle Perch"] = 4, Lanternfish = 4, Glimmerfin = 5},
	Hole = {Gloomjaw = 3, Lanternfish = 2, Voidray = 2, ["Old Trenchlight"] = 1}, -- the blue holes out at sea
}
local SEA_COUNT = 13

local zoo = Instance.new("Folder")
zoo.Name, zoo.Parent = "Creatures", workspace
local query = RaycastParams.new()
query.FilterType, query.RespectCanCollide, query.IgnoreWater = Enum.RaycastFilterType.Include, true, true
local near = OverlapParams.new()
near.FilterType, near.RespectCanCollide = Enum.RaycastFilterType.Include, true
function F.solid(list) query.FilterDescendantsInstances, near.FilterDescendantsInstances = list, list end
F.query, F.folder = query, zoo

local rigs = setmetatable({}, {__mode = "k"})
function F.body(kind, scale) -- scale = finished size, only given for the little ones in the tank
	local m = kit[kind.model]:Clone()
	local s = (scale or kind.size) / F.KINDS[kind.model].size
	if s ~= 1 then m:ScaleTo(s) end
	m.Name = kind.name
	local rig = {}
	for _, p in m:GetChildren() do
		local h = p:GetAttribute("Hinge")
		local spin = p.Name == "Tail" and 0 or p.Name == "FinL" and -1 or p.Name == "FinR" and 1 or nil
		rig[p] = {rel = p.CFrame, hinge = h and CFrame.new(h * s), back = h and CFrame.new(-h * s), side = spin}
		if kind.paint and p:IsA("PartOperation") and p.Name ~= "Glow" and p.Name ~= "Eye" then
			p.UsePartColor, p.Color = true, spin and kind.paint[2] or kind.paint[1]
			if kind.clear then p.Transparency = kind.clear end
		elseif kind.paint and p.Name == "Glow" and p:IsA("PartOperation") then
			p.UsePartColor, p.Color = true, kind.color
		end
	end
	rigs[m] = rig
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness = kind.color, scale and 6 or 12 + kind.size * 1.4, 0.7
	light.Parent = m:FindFirstChild("Glow") or m.Core
	return m
end
function F.pose(m, cf, t, ray)
	cf *= ray and A(math.sin(t * 3) * 0.1, 0, math.sin(t * 1.6) * 0.15) or A(0, math.sin(t * 4.5) * 0.12, 0)
	for p, r in rigs[m] do
		if r.hinge and r.side then
			local swing
			if r.side == 0 then
				swing = ray and A(math.sin(t * 3 - 1) * 0.2, 0, 0) or A(0, math.sin(t * 4.5 - 0.9) * 0.5, 0)
			else
				swing = A(0, 0, (ray and math.sin(t * 3.4) * 0.38 or math.sin(t * 5) * 0.35) * r.side)
			end
			p.CFrame = cf * r.hinge * swing * r.back * r.rel
		else
			p.CFrame = cf * r.rel
		end
	end
end

local zone
local function add(kind, pos)
	local m = F.body(kind)
	m.Parent = zoo
	local c = {kind = kind, model = m, pos = pos, dir = rng:NextUnitVector(), want = rng:NextUnitVector(), nextTurn = 0, ray = kind.model == "Stormray"}
	c.dir = V(c.dir.X, c.dir.Y * 0.3, c.dir.Z).Unit
	table.insert(F.list, c)
	return c
end
F.add = add
-- somewhere in the sea around you: picks a spot first, then a fish that likes that depth
local floorCast = RaycastParams.new()
floorCast.FilterType, floorCast.IgnoreWater = Enum.RaycastFilterType.Include, true
floorCast.FilterDescendantsInstances = {workspace.Terrain}
function F.floor(x, z)
	local hit = workspace:Raycast(V(x, 0, z), V(0, -300, 0), floorCast)
	return hit and hit.Position.Y or -60
end
local function seaSpot(eye, from, to)
	for _ = 1, 8 do
		local a, d = rng:NextNumber(0, math.pi * 2), rng:NextNumber(from, to)
		local x, z = eye.X + math.cos(a) * d, eye.Z + math.sin(a) * d
		local low = F.floor(x, z) + 5
		if low < -12 then
			local y = rng:NextNumber(math.max(low, math.min(eye.Y, -8) - 55), math.min(-7, math.min(eye.Y, -8) + 45))
			if y > low then return V(x, y, z) end
		end
	end
end
local function seaKind(y)
	local total, pool = 0, {}
	for _, k in F.KINDS do
		if k.odds and -y >= k.deep[1] and -y <= k.deep[2] then total += k.odds table.insert(pool, k) end
	end
	local roll = rng:NextNumber(0, total)
	for _, k in pool do roll -= k.odds if roll <= 0 then return k end end
end
local function denSpot(z, size)
	local pos
	for _ = 1, 24 do
		pos = V(rng:NextNumber(z.min.X + 20, z.max.X - 20), rng:NextNumber(z.min.Y + 14, z.max.Y - 14), rng:NextNumber(z.min.Z + 18, z.max.Z - 18))
		if #workspace:GetPartBoundsInRadius(pos, size * 1.6, near) == 0 then break end
	end
	return pos
end
-- z = {key, min, max} for a puddle world, {key = "Sea"} for the open sea, nil for nothing
function F.setZone(z, eye, keep)
	if zone == z or (zone and z and zone.key == z.key) then return end
	zone = z
	for i = #F.list, 1, -1 do
		if F.list[i] ~= keep then F.list[i].model:Destroy() table.remove(F.list, i) end
	end
	if not z then return end
	if z.key == "Sea" then
		for _ = 1, SEA_COUNT do
			local p = seaSpot(eye, 25, 120)
			local k = p and seaKind(p.Y)
			if k then add(k, p) end
		end
	else
		for name, n in F.HOMES[z.key] or {} do
			local k = F.KINDS[name]
			for _ = 1, n do add(k, denSpot(z, k.size)) end
		end
	end
end
function F.zone() return zone end
function F.remove(c, wait)
	local i = table.find(F.list, c)
	if i then table.remove(F.list, i) end
	c.model:Destroy()
	local z = zone
	if c.once then return end
	task.delay(wait, function() if zone == z and z and z.key ~= "Sea" then add(c.kind, denSpot(z, c.kind.size)) end end)
end

local function avoid(pos, dir, reach)
	local hit = workspace:Spherecast(pos, 2, dir * reach, query)
	if hit then dir = (dir + hit.Normal * 1.6).Unit end
	if zone.key == "Sea" then
		if pos.Y > -8 then dir = (dir - V(0, 1.2, 0)).Unit end
	else
		local a, b = zone.min, zone.max
		local push = V(pos.X < a.X + 8 and 1 or pos.X > b.X - 8 and -1 or 0, pos.Y < a.Y + 8 and 1 or pos.Y > b.Y - 12 and -1 or 0, pos.Z < a.Z + 8 and 1 or pos.Z > b.Z - 8 and -1 or 0)
		if push.Magnitude > 0 then dir = (dir + push * 1.5).Unit end
	end
	return dir
end
local refill = 0
-- fight = {who = hooked creature, tired, pull, share = energy left 0-1, steer, at = your position}
function F.update(now, dt, eye, fight)
	if not zone then return end
	if zone.key == "Sea" then
		for _, c in F.list do -- fish you leave behind turn up again ahead of you
			if c ~= fight.who and (V(c.pos.X, 0, c.pos.Z) - V(eye.X, 0, eye.Z)).Magnitude > 165 then
				local p = seaSpot(eye, 95, 145)
				if p and -p.Y >= c.kind.deep[1] and -p.Y <= c.kind.deep[2] then c.pos = p end
			end
		end
		if now > refill then
			refill = now + 1
			if #F.list < SEA_COUNT then
				local p = seaSpot(eye, 80, 140)
				local k = p and seaKind(p.Y)
				if k then add(k, p) end
			else -- slowly swap fish that don't belong this deep
				for i, c in F.list do
					if c ~= fight.who and not c.once and (c.pos - eye).Magnitude > 110 and -eye.Y > 10 and (-eye.Y < c.kind.deep[1] - 30 or -eye.Y > c.kind.deep[2] + 30) then c.model:Destroy() table.remove(F.list, i) break end
				end
			end
		end
	end
	for i, c in F.list do
		local k, mine = c.kind, c == fight.who
		if now > c.nextTurn then
			local wild = mine and not fight.tired
			c.nextTurn = now + k.turn * rng:NextNumber(0.6, 1.3) * (wild and 1 or 2.5)
			local r = rng:NextUnitVector()
			c.want = (c.dir + V(r.X, r.Y * 0.6, r.Z) * (wild and k.wild * 1.6 or 1)).Unit
			if c.tame then c.want = V(r.X, r.Y * 0.1, r.Z).Unit end
		end
		if mine and fight.tired then
			local to = fight.at - c.pos
			if to.Magnitude > 8 then c.pos += to.Unit * (to.Magnitude - 8) * math.min(1, dt * 6) end
			c.dir = c.dir:Lerp(to.Unit, dt * 5)
		else
			local want, speed = c.want, k.speed * 0.32
			if mine then
				want += fight.steer * 1.1
				want = want.Magnitude > 0.05 and want.Unit or c.dir
				speed = k.speed * (fight.pull and 0.75 or 1) * (0.65 + 0.35 * fight.share) * (c.tame and 0.55 or 1)
			elseif c.tame then -- the tutorial fish waits near its spot
				speed = 3
				if (c.pos - c.tame).Magnitude > 5 then want = (c.tame - c.pos).Unit end
			end
			local nd = c.dir:Lerp(want, math.min(1, dt * (mine and 4 or 1.5)))
			nd = nd.Magnitude > 0.05 and nd.Unit or want
			c.dir = avoid(c.pos, nd, mine and 11 or 8)
			local p = c.pos + c.dir * speed * dt
			if zone.key == "Sea" then
				c.pos = V(p.X, math.min(p.Y, -4), p.Z)
			else
				local a, b = zone.min, zone.max
				c.pos = V(math.clamp(p.X, a.X, b.X), math.clamp(p.Y, a.Y, b.Y), math.clamp(p.Z, a.Z, b.Z))
			end
		end
		if c.dir.Magnitude < 0.05 then c.dir = Vector3.xAxis end
		if mine or (c.pos - eye).Magnitude < 150 then F.pose(c.model, CFrame.lookAlong(c.pos, c.dir.Unit), now * (mine and not fight.tired and 1.8 or 1) + i, c.ray) end
	end
end
return F
