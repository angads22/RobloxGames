-- The jungle comes alive around you: trees, ferns, flowers and mist. Only while you're there, and only on your own screen.
-- The ground, the rocks and the camp are built by ServerStorage.WorldJungle. What grows where is worked out from ReplicatedStorage.JungleMap,
-- always the same way, so everybody sees the same forest. PuddleBeasts does the animals, PuddleGraphics says how much of everything you want.
local P = {}
local RS, Lighting = game:GetService("ReplicatedStorage"), game:GetService("Lighting")
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local sin, cos, min, max, abs, floor, sqrt, noise = math.sin, math.cos, math.min, math.max, math.abs, math.floor, math.sqrt, math.noise
local Map = require(RS:WaitForChild("JungleMap"))
local AT, AWAY, CHUNK = Map.AT, C(0, 8000, 0), 64

-- how much: distances in studs from your eyes, thick = the share of the small plants, shade = who throws a shadow: 0 nobody, 1 trees and bushes, 2 ferns too. PuddleGraphics changes these
P.Q = {from = 750, full = 120, low = 430, shrub = 170, cover = 85, thick = 1, shade = 1, sway = true, dust = true}
local HURRY, CALM = 0.008, 0.0014 -- seconds of work per frame: when you've just arrived / after that

-- parts of a tree when it's {far away, further off, close}. r = how thick the trunk is, from / to = smallest and biggest
local KINDS = {
	fir_a = {r = 1.7, from = 0.72, to = 1.12, tilt = 0.03}, fir_b = {r = 1.4, from = 0.7, to = 1.15, tilt = 0.04}, fir_c = {r = 1.8, from = 0.75, to = 1.1, tilt = 0.03},
	giant_a = {r = 4.2, from = 0.75, to = 1.15, tilt = 0.05}, giant_b = {r = 1.9, from = 0.8, to = 1.3, tilt = 0.07}, palm_a = {r = 0.8, from = 0.8, to = 1.3, tilt = 0.1}, palm_b = {r = 0.8, from = 0.8, to = 1.3, tilt = 0.1, far = "palm_a_far"},
	bush_a = {from = 0.6, to = 1.15, near = "shrub"}, bush_b = {from = 0.7, to = 1.3, near = "shrub"}, bush_c = {from = 0.65, to = 1.1, near = "shrub"}, rhodo = {from = 0.8, to = 1.35, near = "shrub"}, banana = {from = 0.7, to = 1.15, near = "shrub"},
	split = {from = 0.7, to = 1.2, near = "cover"}, reeds = {from = 0.7, to = 1.2, near = "cover"}, fern_a = {from = 0.8, to = 1.35, near = "cover"}, fern_b = {from = 0.6, to = 1, near = "cover"},
	cover_a = {from = 0.8, to = 1.15, near = "cover", lay = true}, cover_b = {from = 0.8, to = 1.1, near = "cover", lay = true}, cover_c = {from = 0.8, to = 1.15, near = "cover", lay = true},
}
for name, k in KINDS do
	if k.near then k[3] = {name} else k[1], k[2], k[3] = {k.far or name .. "_far"}, {name .. "_low_trunk", name .. "_low_crown"}, {name .. "_trunk", name .. "_crown"} end
end

local kit, folder, cast, touch, motes
local base, mid, pools, sizeOf = {}, {}, {}, {} -- of each model: its size, where its middle is, spare ones. And how big each part is right now
local chunks, trees, near, queue = {}, {}, {}, {} -- near: chunks with small plants close enough to see
local walls = {} -- invisible trunks you bump into

---------------------------------------------------------------- what grows here
local function ground(x, z) -- the real ground, not the formula: it's a bit rougher
	local hit = workspace:Raycast(AT + V(x, 460, z), V(0, -470, 0), cast)
	if hit then return hit.Position, hit.Normal end
end
local function add(list, kind, at, up, rng, sink)
	local k = KINDS[kind]
	local s = k.from + (k.to - k.from) * rng:NextNumber() ^ 1.3
	local cf = C(at - V(0, (sink or 0.25) * s, 0))
	if k.lay then -- a patch lies on the slope
		local side = up:Cross(V(0, 0, 1)).Unit
		cf = CFrame.fromMatrix(cf.Position, side, up)
	else cf *= A((rng:NextNumber() - 0.5) * 2 * (k.tilt or 0.1), 0, (rng:NextNumber() - 0.5) * 2 * (k.tilt or 0.1)) end
	table.insert(list, {k = k, kind = kind, cf = cf * A(0, rng:NextNumber() * 6.283, 0), at = cf.Position, s = s, lod = 0, own = rng:NextNumber() * 6.283, far = 0.86 + rng:NextNumber() * 0.28, rank = rng:NextNumber()})
end
local function bare(x, z) -- nothing grows in the campfire and in the cave behind the big fall
	return (x - Map.CAMP.x) ^ 2 + (z - Map.CAMP.z) ^ 2 < 30 ^ 2 or abs(x + 46) < 20 and z > -212 and z < -156
end
local function free(at, r) return #workspace:GetPartBoundsInRadius(at + V(0, r * 0.6, 0), r, touch) == 0 end -- no trees through rocks and tents
local FIRS, FLOWER = {"fir_a", "fir_a", "fir_b", "fir_c"}, {"rhodo", "bush_b", "rhodo", "bush_c"}
local function plantTrees(cx, cz, list)
	local rng, G = Random.new(cx * 7919 + cz * 104729 + 11), 17
	for x0 = cx, cx + CHUNK - 1, G do
		for z0 = cz, cz + CHUNK - 1, G do
			local x, z, roll, which = x0 + rng:NextNumber() * G * 0.92, z0 + rng:NextNumber() * G * 0.92, rng:NextNumber(), rng:NextNumber()
			local h, wet, _, path, d = Map.ground(x, z)
			if d > 9 and h < 214 then
				local k = Map.forest(x, z, wet, path)
				if h < 10 and d < 74 then -- palms along the beach
					if roll < 0.2 * k + 0.05 and d > 16 and path > 7 then
						local at, up = ground(x, z)
						if at and up.Y > 0.8 and free(at, 2) then add(list, which < 0.6 and "palm_a" or "palm_b", at, up, rng, 0.6) end
					end
				elseif roll < k * (1 - Map.smooth(150, 214, h) * 0.85) then
					local at, up = ground(x, z)
					if at and up.Y > 0.74 and free(at, 2.4) then
						local cold = noise(x / 130, 17.3, z / 130) * 0.9 + Map.smooth(40, 90, h) + 0.52
						if which < cold then add(list, FIRS[rng:NextInteger(1, #FIRS)], at, up, rng, 0.9)
						elseif which > 0.93 and up.Y > 0.9 then add(list, "giant_a", at, up, rng, 1.2)
						else add(list, which > 0.88 and "palm_a" or "giant_b", at, up, rng, 0.9) end
					end
				end
			end
		end
	end
end
local function plantSmall(cx, cz, shrubs, cover)
	local rng = Random.new(cx * 15485863 + cz * 32452843 + 5)
	local cz0, G = cz, 18
	for x0 = cx, cx + CHUNK - 1, G do
		for z0 = cz0, cz0 + CHUNK - 1, G do
			local x, z, roll, which = x0 + rng:NextNumber() * G, z0 + rng:NextNumber() * G, rng:NextNumber(), rng:NextNumber()
			local h, wet, water, path, d = Map.ground(x, z)
			if d > 40 and h < 170 and wet > 2.5 and path > 5.5 and not bare(x, z) then
				local k = Map.forest(x, z, max(wet, 12), max(path, 14))
				local edge = path < 16 or wet < 14 -- flowers like the light next to paths and water
				if roll < (edge and 0.8 or 0.5) * k + 0.02 then
					local at, up = ground(x, z)
					if at and up.Y > 0.72 and free(at, 2) then
						add(shrubs, wet < 16 and which < 0.42 and h < 60 and "banana" or edge and FLOWER[1 + floor(which * 3.99)] or which < 0.4 and "bush_a" or which < 0.6 and "bush_b" or which < 0.85 and "bush_c" or "rhodo", at, up, rng, 0.35)
					end
				end
			end
		end
	end
	G = 9
	for x0 = cx, cx + CHUNK - 1, G do
		for z0 = cz0, cz0 + CHUNK - 1, G do
			local x, z, roll, which = x0 + rng:NextNumber() * G, z0 + rng:NextNumber() * G, rng:NextNumber(), rng:NextNumber()
			local h, wet, water, path, d = Map.ground(x, z)
			if d > 44 and h < 190 and wet > 0.6 and path > 4.4 and not bare(x, z) then
				local k = Map.forest(x, z, max(wet, 13), max(path, 15))
				local w, edge = noise(x / 38, 41.1, z / 38), path < 15
				local much = edge and 0.92 or wet < 9 and 0.7 or 0.3 + 0.55 * k
				if roll < much then
					local at, up = ground(x, z)
					if at and up.Y > 0.7 then
						local kind
						if water and water.mud and wet < 8 then kind = which < 0.75 and "reeds" or "split"
						elseif k < 0.3 and not edge then kind = which < 0.5 and "cover_b" or which < 0.8 and "cover_a" or "reeds"
						elseif edge then kind = which < 0.4 and "cover_a" or which < 0.66 and "cover_b" or which < 0.8 and "cover_c" or which < 0.92 and "fern_a" or "split"
						elseif w > 0.1 then kind = which < 0.42 and "fern_a" or which < 0.68 and "fern_b" or which < 0.86 and "cover_c" or "split"
						elseif w < -0.12 then kind = which < 0.42 and "cover_a" or which < 0.72 and "cover_b" or which < 0.88 and "fern_a" or "cover_c"
						else kind = which < 0.25 and "fern_b" or which < 0.45 and "fern_a" or which < 0.65 and "cover_c" or which < 0.85 and "cover_a" or "split" end
						add(cover, kind, at, up, rng, 0.12)
					end
				end
			end
		end
	end
end

---------------------------------------------------------------- putting them there and taking them away
local function take(name)
	local q = pools[name]
	if #q > 0 then return table.remove(q) end
	local p = kit[name]:Clone()
	sizeOf[p] = 1
	p.Parent = folder
	return p
end
local function dark(k) return P.Q.shade >= (k.lay and 3 or k.near == "cover" and 2 or 1) end -- a flat patch never has a shadow: you wouldn't see it, but it's a lot of work
local function set(t, lod)
	if t.lod == lod then return end
	if t.parts then
		for i, p in t.parts do p.CFrame = AWAY table.insert(pools[t.names[i]], p) end
		t.parts = nil
	end
	t.lod = lod
	local names = t.k[lod]
	if not names then return end
	t.names, t.parts, t.place = names, {}, {}
	local shadow = lod > 1 and dark(t.k)
	for i, n in names do
		local p, s = take(n), t.s
		if sizeOf[p] ~= s then p.Size = base[n] * s sizeOf[p] = s end
		if p.CastShadow ~= shadow then p.CastShadow = shadow end
		local m = mid[n]
		t.place[i] = m.Rotation + m.Position * s
		p.CFrame = t.cf * t.place[i]
		t.parts[i] = p
	end
end
local function want(t, eye) -- which version of it you should see from here. Not back and forth at the border
	local Q, d = P.Q, (t.at - eye).Magnitude * t.far
	if t.k.near then
		return d < Q[t.k.near] * (t.lod > 0 and 1.08 or 1) and t.rank <= Q.thick and 3 or 0
	end
	return d < Q.full * (t.lod == 3 and 1.08 or 1) and 3 or d < Q.low * (t.lod == 2 and 1.05 or 1) and 2 or 1
end

---------------------------------------------------------------- starting, every frame, stopping
local turn, turnNear, wallAt, swayAt, moving = 1, 1, 0, 0, {}
local samples -- see P.prepare
local frames, parts = {}, {}
function P.start(eye, parent)
	if folder then return end
	kit = RS:WaitForChild("JungleKit")
	folder = Instance.new("Folder")
	folder.Name, folder.Parent = "JunglePlants", parent or workspace
	cast, touch = RaycastParams.new(), OverlapParams.new()
	cast.FilterType, cast.FilterDescendantsInstances, cast.IgnoreWater = Enum.RaycastFilterType.Include, {workspace.Terrain}, true
	local worlds = workspace:FindFirstChild("Worlds")
	touch.FilterType, touch.FilterDescendantsInstances, touch.MaxParts = Enum.RaycastFilterType.Include, {worlds and worlds:FindFirstChild("Jungle") or folder}, 1
	for name, k in KINDS do
		for i = 1, 3 do for _, n in k[i] or {} do if not base[n] then base[n], mid[n], pools[n] = kit[n].Size, kit[n].PivotOffset:Inverse(), {} end end end
	end
	motes = Instance.new("Part") -- motes drifting in the sunlight around you
	motes.Name, motes.Size, motes.Transparency, motes.Anchored, motes.CanCollide, motes.CanQuery, motes.CanTouch = "Motes", V(76, 26, 76), 1, true, false, false, false
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle = "rbxassetid://114899257842520", 26, NumberRange.new(5, 9), NumberRange.new(0.2, 0.9), Vector2.new(180, 180)
	e.Size, e.Transparency = NumberSequence.new(0.07, 0.11), NumberSequence.new({NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.35), NumberSequenceKeypoint.new(0.7, 0.35), NumberSequenceKeypoint.new(1, 1)})
	e.Color, e.LightEmission, e.LightInfluence, e.Enabled, e.Parent = ColorSequence.new(rgb(255, 246, 214)), 0.7, 1, P.Q.dust, motes
	motes.CFrame, motes.Parent = C(eye or AT), folder
	table.clear(queue)
	for cx = -704, 704 - CHUNK, CHUNK do
		for cz = -704, 704 - CHUNK, CHUNK do
			if Map.coast(cx + 32, cz + 32) > -50 then table.insert(queue, {x = cx, z = cz, mid = AT + V(cx + 32, 20, cz + 32)}) end
		end
	end
	local from = eye or AT
	table.sort(queue, function(a, b) return (a.mid - from).Magnitude > (b.mid - from).Magnitude end) -- the last one is the closest
end
function P.stop() -- a few pieces per frame: it's thousands, and you may just be sailing away
	if not folder then return end
	local old = folder
	folder, motes, samples = nil, nil, nil
	for _, t in {chunks, trees, near, queue, pools, sizeOf, base, mid, walls, moving} do table.clear(t) end
	task.spawn(function()
		for i, p in old:GetChildren() do
			p:Destroy()
			if i % 50 == 0 then task.wait() end
		end
		old:Destroy()
	end)
end
function P.awake() return folder ~= nil end
function P.stands() return folder ~= nil and #queue == 0 end
local flat = V(1, 0, 1)
local function grow(eye, stop) -- new pieces of forest, the closest first
	while #queue > 0 and os.clock() < stop do
		local c = table.remove(queue)
		c.trees = {}
		plantTrees(c.x, c.z, c.trees)
		for _, t in c.trees do table.insert(trees, t) set(t, want(t, eye)) end
		table.insert(chunks, c)
	end
end
local function around(eye, stop) -- small plants only in the pieces around you
	local reach = max(P.Q.shrub, P.Q.cover) + 48
	for _ = 1, 40 do
		turn = turn % max(#chunks, 1) + 1
		local c = chunks[turn]
		if not c then return end
		local close = ((c.mid - eye) * flat).Magnitude < reach
		if close and not c.on then
			if not c.small then
				if os.clock() > stop then return end
				c.small = {}
				plantSmall(c.x, c.z, c.small, c.small)
			end
			c.on = true
			table.insert(near, c)
		elseif not close and c.on then
			c.on = false
			table.remove(near, table.find(near, c))
			for _, t in c.small do set(t, 0) end
		end
	end
end
local function look(now, eye, stop, all) -- which version of each you should see now. A few hundred trees and a sixth of the small ones per frame
	for _ = 1, min(#trees, 320) do
		turnNear = turnNear % #trees + 1
		local t = trees[turnNear]
		local lod = want(t, eye)
		if lod ~= t.lod then
			set(t, lod)
			if os.clock() > stop then break end
		end
	end
	for i, c in near do
		if all or (i + floor(now * 60)) % 6 == 0 then
			for _, t in c.small do
				local lod = want(t, eye)
				if lod ~= t.lod then
					set(t, lod)
					if os.clock() > stop then return end
				end
			end
		end
	end
end
local function trunks(eye, pos) -- the ones you can bump into, and everything the wind moves
	local n = 0
	table.clear(moving)
	for _, t in trees do
		if t.lod == 3 and t.parts then
			if ((t.at - pos) * flat).Magnitude < 46 and n < 40 then
				n += 1
				local w = walls[n]
				if not w then
					w = Instance.new("Part")
					w.Shape, w.Anchored, w.Transparency, w.CastShadow, w.CanQuery, w.CanTouch, w.Name, w.Parent = Enum.PartType.Cylinder, true, 1, false, false, false, "Trunk", folder
					walls[n] = w
				end
				local r = t.k.r * t.s * 2
				w.Size, w.CFrame = V(26, r, r), t.cf * C(0, 11, 0) * A(0, 0, math.pi / 2)
			end
			if (t.at - eye).Magnitude < 95 then table.insert(moving, t) end
		end
	end
	for i = n + 1, #walls do walls[i].CFrame = AWAY end
	for _, c in near do for _, t in c.small do if t.parts and (t.at - eye).Magnitude < 55 then table.insert(moving, t) end end end
end
local function wind(now) -- a light wind goes through everything close to you
	table.clear(parts) table.clear(frames)
	for _, t in moving do
		if t.parts then
			local gust = 0.55 + 0.45 * sin(now * 0.31 + t.at.X * 0.012 + t.at.Z * 0.009)
			local k = (t.k.near == "cover" and 0.035 or t.k.near and 0.022 or 0.0045) * gust
			local bend = A(sin(now * 1.15 + t.own) * k, 0, cos(now * 0.93 + t.own * 1.7) * k)
			local i = #t.parts -- only the crown, the trunk stands still
			table.insert(parts, t.parts[i])
			table.insert(frames, t.cf * bend * t.place[i])
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
end
-- eye = where you look from, pos = where you stand, most = seconds this may take
function P.update(dt, now, eye, pos, most)
	if not folder then return end
	local busy = #queue > 0
	local stop = os.clock() + (most or busy and HURRY or CALM)
	grow(eye, stop)
	around(eye, stop)
	look(now, eye, stop, busy or most)
	if now > wallAt then
		wallAt = now + 0.2
		trunks(eye, pos or eye)
		motes.CFrame = C(eye)
	end
	if P.Q.sway and now > swayAt then
		swayAt = now + 1 / 30 -- every time something moves, its shadow has to be drawn again
		wind(now)
	end
end
function P.clear(a, b, r) -- is there no tree in the way from a to b? For the animals
	local d = (b - a) * flat
	local long = max(d.Magnitude, 0.01)
	local u = d / long
	for _, t in trees do
		if t.k.near then continue end
		local o = (t.at - a) * flat
		local k = math.clamp(o:Dot(u), 0, long)
		if (o - u * k).Magnitude < t.k.r * t.s + r then return false end
	end
	return true
end
local warmed, warm = false, false
function P.warm() -- fetch the shapes before you get there
	if warmed then return end
	warmed = true
	task.spawn(function()
		local list = RS:WaitForChild("JungleKit"):GetChildren()
		for i = 1, #list, 8 do game:GetService("ContentProvider"):PreloadAsync(table.move(list, i, min(i + 7, #list), 1, {})) end
		warm = true
	end)
end
-- Behind the curtain when you arrive. A picture is only unpacked when it's drawn for the first time: until then the trees are white, and the game stops
-- for a moment. So one small piece of every surface hangs right in front of your eyes until it's all there
local EACH = {"fir_a_crown", "fir_a_trunk", "giant_b_crown", "giant_b_trunk", "fern_a", "fir_a_far", "cliff1", "slab", "boulder1", "boulder2", "boulder3", "log1",
	"log2", "log3", "tent_cloth", "tent_wood", "elephant", "capybara", "jaguar", "crocodile", "macaw", "macaw2", "monarch", "morpho"}
function P.prepare(view, tiny) -- true: the forest stands. tiny: there is no curtain, so they have to be too small to notice
	if not folder then return true end
	if not samples then
		samples = {}
		for _, n in EACH do
			if tiny and kit[n]:FindFirstChildWhichIsA("Bone", true) then continue end -- skin on bones keeps its size: a black elephant right in front of you
			local p = kit[n]:Clone()
			p.Size *= (tiny and 0.02 or 1.5) / max(p.Size.X, p.Size.Y, p.Size.Z)
			p.CastShadow, p.Parent = false, folder
			table.insert(samples, p)
		end
	end
	for i, p in samples do p.CFrame = view * (tiny and C((i - 12.5) * 0.05, -3.3, -5) or C((i % 6 - 2.5) * 1.7, (floor((i - 1) / 6) - 1.5) * 1.7, -5)) end
	return warm and #queue == 0
end
function P.reveal()
	for _, p in samples or {} do p:Destroy() end
	samples = nil
end
function P.again() -- after a change in P.Q. How far and how much follows by itself in the next frames
	local function shade(t) if t.parts and t.lod > 1 then for _, p in t.parts do p.CastShadow = dark(t.k) end end end
	for _, t in trees do shade(t) end
	for _, c in near do for _, t in c.small do shade(t) end end
	if motes then motes.ParticleEmitter.Enabled = P.Q.dust end
end
function P.count()
	local n = {0, 0, 0}
	for _, t in trees do if n[t.lod] then n[t.lod] += 1 end end
	local s = 0
	for _, c in near do for _, t in c.small do if t.parts then s += 1 end end end
	return {far = n[1], low = n[2], full = n[3], small = s, waiting = #queue, trees = #trees}
end
return P
