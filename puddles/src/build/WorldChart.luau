-- Builds the small world for the map (M): ReplicatedStorage.MapKit. Every island is measured from above and gets its own trees and houses, only smaller,
-- so the map always looks like the real thing. After changing an island: require(game.ServerStorage.WorldChart).all()
local W = {}
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local LP, Map = require(SS.LowPoly), require(RS.JungleMap)
local V, C, A, rgb, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local UP, FLAT = V(0, 1, 0), V(1, 0, 1)
W.MID = V(470, 0, -495) -- this spot of the sea is the middle of the map. PuddleCore has the same number (onMap)
W.SEA = 1 / 16 -- 16 studs of the sea are one on the map
W.ISLE = 1 / 10 -- the islands are bigger than that, or you'd hardly see them
W.HALF = 100 -- the map reaches this far from its middle
-- which pieces of an island are worth showing: the smallest size, and names that never are
local SIZE = {Home = 11, Town = 11, Bonesand = 13, Frostbell = 13, Pinewatch = 11, Maple = 11, Cinder = 12, Mire = 12, Court = 10, Wreck = 8, Keys = 9}
local NEVER = {Drip = true, BoatSpot = true, Beam = true, Glow = true, Mist = true, Leaf = true, Trunk = true, Stone = true, Gills = true, Frill = true}
local TREES = 26 -- at most this many on an island
-- Every piece costs time to draw, and so does every triangle: in the end the whole map has about a hundred pieces. That's why everything gets merged,
-- and what's made of a thousand triangles on the island is a few blocks here
local SHADES = {red = rgb(226, 78, 74), teal = rgb(64, 176, 180), purple = rgb(154, 112, 206), yellow = rgb(244, 196, 80), gold = rgb(244, 196, 80), pink = rgb(240, 140, 180), orange = rgb(242, 150, 70), blue = rgb(80, 140, 220), green = rgb(96, 180, 110)}

---------------------------------------------------------------- helpers
local function plain(p)
	if p.Material ~= Enum.Material.Neon then p.Material = Enum.Material.SmoothPlastic end
	p.MaterialVariant, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "", true, false, false, false, false
	if p:IsA("PartOperation") then p.RenderFidelity = Enum.RenderFidelity.Automatic end -- less detail from far away
	return p
end
local function merge(parts, name, parent) -- one piece, or the loose ones if that fails. Returns how many triangles
	if #parts == 0 then return 0 end
	local u, ok
	if #parts > 1 then u, ok = LP.merge(parts, name) end
	if ok then plain(u).Parent = parent return u.TriangleCount end
	for _, p in parts do plain(p).Name = name p.Parent = parent end
	return #parts * 12
end
local function block(list, size, cf, color) local p = LP.block(workspace, "Toy", size, cf, color) table.insert(list, p) return p end
local function pyramid(list, w, h, cf, color) -- cf: the middle of its foot
	for k = 0, 3 do
		local p = Instance.new("CornerWedgePart") -- its high corner is at +x, -z
		p.Size, p.CFrame, p.Color, p.Material, p.Anchored = V(w / 2, h, w / 2), cf * A(0, k * math.pi / 2, 0) * C(-w / 4, h / 2, w / 4), color, Enum.Material.SmoothPlastic, true
		p.TopSurface, p.BottomSurface, p.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, workspace
		table.insert(list, p)
	end
end
local function wedge(list, size, cf, color)
	local p = Instance.new("WedgePart")
	p.Size, p.CFrame, p.Color, p.Material, p.Anchored = size, cf, color, Enum.Material.SmoothPlastic, true
	p.TopSurface, p.BottomSurface, p.Parent = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth, workspace
	table.insert(list, p)
end
-- simpler than the real ones: those have 700 triangles each. at: the foot, h: how high, snow: with a white top
local function pine(list, at, h, turn, snow)
	local green, cf = rgb(30, 92, 66), C(at) * A(0, turn, 0)
	block(list, V(h * 0.09, h * 0.4, h * 0.09), cf * C(0, h * 0.12, 0), rgb(98, 70, 54))
	pyramid(list, h * 0.5, h * 0.52, cf * C(0, h * 0.2, 0), green)
	pyramid(list, h * 0.36, h * 0.5, cf * C(0, h * 0.5, 0) * A(0, 0.7, 0), snow and rgb(238, 246, 252) or LP.shade(green, 0.16))
end
local function palm(list, at, top, turn) -- top: the middle of its leaves
	local way = top - at
	block(list, V(0.16, way.Magnitude, 0.16), CFrame.lookAt(at + way / 2, top, V(1, 0, 0)) * A(math.pi / 2, 0, 0), rgb(150, 110, 78))
	for k = 1, 6 do
		local a = turn + k * math.pi / 3
		block(list, V(0.42, 0.09, 1.15), C(top) * A(0, a, 0) * A(-0.42, 0, 0) * C(0, 0, -0.5), LP.shade(rgb(62, 150, 74), k % 2 * 0.14))
	end
end
local function leafy(list, t, mid) -- a tree with leaves, from its own colors
	local lo, hi, col, n = V(1, 1, 1) * 1e9, V(1, 1, 1) * -1e9, V(0, 0, 0), 0
	for _, d in t:GetDescendants() do
		if d.Name == "Leaf" and d:IsA("BasePart") then lo, hi, col, n = lo:Min(d.Position - d.Size / 3), hi:Max(d.Position + d.Size / 3), col + V(d.Color.R, d.Color.G, d.Color.B), n + 1 end
	end
	if n == 0 then return end
	local c, s = ((lo + hi) / 2 - mid) * W.ISLE, (hi - lo) * W.ISLE
	local color = Color3.new(col.X / n, col.Y / n, col.Z / n)
	local trunk = t:FindFirstChild("Trunk", true)
	local foot = trunk and (trunk.Position - V(0, trunk.Size.Y / 2, 0) - mid) * W.ISLE or c - V(0, s.Y, 0)
	local way = c - foot
	if way.Magnitude > 0.05 then block(list, V(0.24, way.Magnitude, 0.24), CFrame.lookAt(foot + way / 2, c, V(1, 0, 0)) * A(math.pi / 2, 0, 0), trunk and trunk.Color or rgb(110, 82, 60)) end
	block(list, V(s.X * 0.9, s.Y * 0.62, s.Z * 0.8), C(c - V(0, s.Y * 0.08, 0)) * A(0.1, n, 0.08), color)
	block(list, V(s.X * 0.6, s.Y * 0.7, s.Z * 0.7), C(c + V(s.X * 0.1, s.Y * 0.2, 0)) * A(-0.12, n + 0.9, 0.1), LP.shade(color, 0.1))
end
local function disc(list, wide, high, cf, color)
	local p = block(list, V(high, wide, wide), cf * A(0, 0, math.pi / 2), color)
	p.Shape = Enum.PartType.Cylinder
end
-- which umbrella is it? The pieces of the town have lost their names, but not their shape as Roblox stores it
local function stamp(p)
	local b = buffer.tostring(game:GetService("SerializationService"):SerializeInstancesAsync({p}))
	local at = b:find("SSTR", 1, true)
	return at and b:sub(at, at + 1200) or ""
end
local brollies
local function shadeOf(p)
	if not brollies then
		brollies = {}
		for _, d in SS.TownKit:GetChildren() do
			local c = d:IsA("UnionOperation") and (d.Name:match("^Brolly_(%w+)") or d.Name:match("^(%w+)Big$"))
			if c then brollies[stamp(d)] = SHADES[c:lower()] end
		end
	end
	return brollies[stamp(p)]
end
local function model(name) local m = Instance.new("Model") m.Name = name m.WorldPivot = C() return m end

-- a lot of parts: neighbours become one piece, but none gets too big for a union. Returns how many pieces, how many triangles
local function heap(list, name, parent)
	local function size(p) return p:IsA("PartOperation") and p.TriangleCount or 12 end
	table.sort(list, function(a, b) return math.atan2(a.Position.Z, a.Position.X) < math.atan2(b.Position.Z, b.Position.X) end)
	local pieces, tris, some, sum = 0, 0, {}, 0
	local function close()
		if #some == 0 then return end
		local before = #parent:GetChildren()
		tris += merge(some, name, parent)
		pieces += #parent:GetChildren() - before
		some, sum = {}, 0
		task.wait()
	end
	for _, p in list do
		if p.Material == Enum.Material.Neon then plain(p).Parent = parent pieces += 1 tris += size(p)
		else
			if sum + size(p) > 6000 or #some >= 90 then close() end
			table.insert(some, p)
			sum += size(p)
		end
	end
	close()
	return pieces, tris
end

-- the ground: a net of triangles over whatever ask(x, z) says. ask -> height, color. No height: water. s: how much smaller
local function land(parent, ask, r, step, s, thick)
	local rnd, pts, tall = Random.new(5), {}, step * 0.866
	local n = math.ceil(r / step) + 1
	for j = -n, n do
		pts[j] = {}
		for i = -n, n do
			local x, z = (i + (j % 2) / 2 + rnd:NextNumber(-0.17, 0.17)) * step, (j + rnd:NextNumber(-0.17, 0.17)) * tall
			pts[j][i] = {x = x, z = z, h = (ask(x, z))}
		end
	end
	local function near(j, i) -- the six around it
		local k = j % 2
		return {pts[j][i - 1], pts[j][i + 1], pts[j - 1] and pts[j - 1][i - 1 + k], pts[j - 1] and pts[j - 1][i + k], pts[j + 1] and pts[j + 1][i - 1 + k], pts[j + 1] and pts[j + 1][i + k]}
	end
	for j = -n, n do -- a point in the water next to one on land moves to the shore between them
		for i = -n, n do
			local p = pts[j][i]
			if not p.h then
				local x, z, c = 0, 0, 0
				for _, q in near(j, i) do
					if q.h then
						local a, b = 0, 1 -- a: land, b: water
						for _ = 1, 6 do local m = (a + b) / 2 if ask(q.x + (p.x - q.x) * m, q.z + (p.z - q.z) * m) then a = m else b = m end end
						x += q.x + (p.x - q.x) * a z += q.z + (p.z - q.z) * a c += 1
					end
				end
				if c > 0 then p.sx, p.sz = x / c, z / c end
			end
		end
		if j % 6 == 0 then task.wait() end
	end
	local list = {}
	local function at(p) return p.h and V(p.x, p.h, p.z) * s or V(p.sx * s, -0.25, p.sz * s) end
	local function tri(a, b, c)
		if not (a and b and c) or not (a.h or b.h or c.h) or not (a.h or a.sx) or not (b.h or b.sx) or not (c.h or c.sx) then return end
		local p, q, o = at(a), at(b), at(c)
		if (q - p):Cross(o - p).Magnitude < 0.02 then return end
		local m, steep = (p + q + o) / 3 / s, math.abs((q - p):Cross(o - p).Unit.Y)
		local _, col = ask(m.X, m.Z, steep)
		if not col then for _, e in {a, b, c} do if e.h then _, col = ask(e.x, e.z, steep) break end end end
		table.insert(list, {p, q, o, LP.shade(col, rnd:NextNumber(-0.05, 0.05)), math.atan2(m.Z, m.X)})
	end
	for j = -n, n - 1 do
		for i = -n, n do
			local k = j % 2
			tri(pts[j][i], pts[j][i + 1], pts[j + 1][i + k])
			tri(pts[j][i], pts[j + 1][i + k], pts[j + 1][i - 1 + k])
		end
	end
	table.sort(list, function(a, b) return a[5] < b[5] end) -- pieces of the cake, so no union gets too big
	local tris = 0
	for from = 1, #list, 70 do
		local parts = {}
		for k = from, math.min(from + 69, #list) do
			local t = list[k]
			for _, p in LP.tri(workspace, "Land", t[1], t[2], t[3], thick, UP, t[4]) do table.insert(parts, p) end
		end
		tris += merge(parts, "Land", parent)
		task.wait()
	end
	return tris
end

---------------------------------------------------------------- the islands
function W.isle(name, kit)
	local f = workspace.World[name]
	local mid, r = f:GetAttribute("Center"), f:GetAttribute("Radius")
	local top = name == "Home" and workspace.PuddleTest.Street or f.Top
	local m, floor, trees = model(name), {}, {}
	for _, d in top:GetDescendants() do
		if d.Name == "Ground" and d:IsA("Folder") or d.Name == "Paved" then table.insert(floor, d) end
		if d:IsA("Model") and (d.Name:match("^Tree%d") or d.Name:match("^Pine%d") or d.Name == "Palm") then table.insert(trees, d) end
	end
	local ray = RaycastParams.new()
	ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, floor
	local function ask(x, z)
		local hit = workspace:Raycast(mid + V(x, 300, z), V(0, -299.4, 0), ray)
		if hit then return hit.Position.Y, hit.Instance.Color end
	end
	local ground = land(m, ask, r * 1.35, 27, W.ISLE, 0.3)
	local function small(d)
		local c = d:Clone()
		c:ClearAllChildren()
		for k in c:GetAttributes() do c:SetAttribute(k, nil) end
		for _, t in c:GetTags() do c:RemoveTag(t) end
		c.Size, c.CFrame = d.Size * W.ISLE, C((d.Position - mid) * W.ISLE) * d.CFrame.Rotation
		return plain(c)
	end
	local list, bones = {}, 0
	local function near(p) return ((p - mid) * FLAT).Magnitude < r * 1.4 and p.Y > -5 end
	for _, d in top:GetDescendants() do
		if d:IsA("BasePart") and not d:IsA("MeshPart") and d.Transparency < 0.5 and near(d.Position) and not NEVER[d.Name] and not d:FindFirstAncestor("Ground") and d.Name ~= "Paved" then
			local q = {d.Size.X, d.Size.Y, d.Size.Z}
			table.sort(q)
			if q[3] >= SIZE[name] and q[2] >= SIZE[name] * 0.35 then
				local s, cf = d.Size * W.ISLE, C((d.Position - mid) * W.ISLE) * d.CFrame.Rotation
				local union, k = d:IsA("PartOperation"), d.Name
				if k == "Bank" then -- a puddle
					disc(list, s.X, 0.5, C(cf.Position), name == "Frostbell" and rgb(206, 224, 238) or rgb(204, 188, 156))
					disc(list, s.X * 0.74, 0.62, C(cf.Position), rgb(70, 172, 224))
				elseif k == "MushCap" then
					for i = 0, 1 do
						block(list, V(s.X * 0.72, s.Y * 0.5, s.X * 0.72), cf * C(0, -s.Y * 0.18, 0) * A(0, i * math.pi / 4, 0), d.Color)
						block(list, V(s.X * 0.46, s.Y * 0.42, s.X * 0.46), cf * C(0, s.Y * 0.24, 0) * A(0, 0.39 + i * math.pi / 4, 0), LP.shade(d.Color, 0.1))
					end
				elseif k == "Stem" then block(list, V(s.X * 0.6, s.Y, s.Z * 0.6), cf, d.Color)
				elseif k == "Basalt" or k == "Obsidian" then block(list, V(s.X * 0.82, s.Y, s.Z * 0.82), cf, LP.shade(rgb(74, 68, 88), (#list % 5 - 2) * 0.07))
				elseif k == "Breakwater" then block(list, s * 0.7, cf * A(0.4, 0.5, 0.3), LP.shade(rgb(116, 122, 140), (#list % 4 - 1) * 0.08))
				elseif union and d.TriangleCount == 1444 then
					local color = shadeOf(d) or SHADES.red
					pyramid(list, s.X * 0.74, s.Y * 0.66, cf * C(0, -s.Y * 0.25, 0), color)
					pyramid(list, s.X * 0.74, s.Y * 0.68, cf * C(0, -s.Y * 0.25, 0) * A(0, math.pi / 4, 0), rgb(250, 248, 242))
				elseif k == "Bone" and bones % 2 == 1 then bones += 1 -- every other rib will do
				else
					if k == "Bone" then bones += 1 end
					local c = small(d)
					c.Parent = workspace
					table.insert(list, c)
				end
			end
		end
	end
	local every, k = math.max(1, #trees / TREES), 0
	for i, t in trees do
		if i >= k and near(t:GetPivot().Position) then
			k += every
			local parts, box, size = list, t:GetBoundingBox()
			local foot, up = (box.Position - mid) * W.ISLE, size.Y * W.ISLE / 2
			if t.Name == "Palm" then
				local crown, c = V(0, 0, 0), 0
				for _, d in t:GetDescendants() do if d.Name == "Leaf" and d:IsA("BasePart") then crown += d.Position c += 1 end end
				local trunk = t:FindFirstChild("Trunk", true)
				local down = trunk and trunk.CFrame * V(0, -trunk.Size.Y / 2, 0) or box.Position - V(0, size.Y / 2, 0)
				if c > 0 then palm(parts, (down - mid) * W.ISLE, (crown / c - mid) * W.ISLE + V(0, 0.1, 0), i) end
			elseif t.Name:match("^Pine") then pine(parts, foot - V(0, up, 0), up * 2, i, name == "Frostbell")
			else leafy(parts, t, mid) end
		end
	end
	local n, tris = heap(list, "Things", m)
	m.Parent = kit
	return ("%s: ground %d, %d things in %d pieces, %d"):format(name, ground, #list, n, tris)
end

---------------------------------------------------------------- the jungle, from its own formula
function W.jungle(kit)
	local m, s, rnd = model("Jungle"), W.SEA, Random.new(12)
	local function ask(x, z, flat)
		local h, near, which, path, d = Map.ground(x, z)
		if d < 1 then return end
		if near < 14 then h = math.min(h, which.level - 2) end
		h = math.max(h, 0.6)
		if d < 48 and h < 8 then return h, rgb(232, 214, 168) end
		if h > 268 then return h, rgb(236, 242, 248) end
		if (flat or 1) < 0.66 or h > 176 then return h, rgb(112, 118, 124) end
		local mead = (V(x - Map.MEADOW.x, 0, z - Map.MEADOW.z)).Magnitude < Map.MEADOW.r - 8
		if mead then return h, rgb(134, 168, 78) end
		local k = 0.5 + math.noise(x / 130, 4.2, z / 130)
		return h, rgb(44, 104, 56):Lerp(rgb(78, 142, 66), math.clamp(k, 0, 1))
	end
	local ground = land(m, ask, 800, 50, s, 0.35)
	-- fresh water
	local wet, blue, white = {}, rgb(92, 196, 226), rgb(226, 246, 252)
	for _, w in Map.WATER do
		local y = (w.level + 2.5) * s
		if w.line then
			for i = 1, #w.line - 1 do
				local a, b = V(w.line[i][1] * s, y, w.line[i][2] * s), V(w.line[i + 1][1] * s, y, w.line[i + 1][2] * s)
				block(wet, V(w.w * 2.5 * s, 0.3, (b - a).Magnitude + w.w * 1.6 * s), CFrame.lookAt((a + b) / 2, b), blue)
			end
		else
			local mid, color = V(w.x * s, y, w.z * s), w.mud and rgb(120, 150, 110) or blue
			local function rim(k) local g = k * math.pi / 5 return mid + V(math.cos(g) * w.rx * s * 1.2, 0, math.sin(g) * w.rz * s * 1.2) end
			for k = 1, 10 do for _, p in LP.tri(workspace, "Toy", mid, rim(k), rim(k + 1), 0.3, UP, color) do table.insert(wet, p) end end
		end
	end
	for _, f in Map.FALLS do
		local a, b = V((f.x - f.dx * 6) * s, (f.top + 3) * s, (f.z - f.dz * 6) * s), V((f.x + f.dx * f.far * 1.6) * s, f.foot * s, (f.z + f.dz * f.far * 1.6) * s)
		block(wet, V(f.wide * 1.25 * s, 0.45, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b, V(f.dx, 0.2, f.dz)), white)
	end
	merge(wet, "Water", m)
	-- trees: a few shapes, many copies
	local shapes = {}
	for k, g in {rgb(34, 84, 50), rgb(44, 100, 54), rgb(30, 74, 58)} do
		local parts, hold = {}, Instance.new("Folder")
		block(parts, V(0.3, 0.9, 0.3), C(0, 0.3, 0), rgb(96, 70, 52))
		pyramid(parts, 1.9, 2.1, C(0, 0.6, 0) * A(0, 0.3, 0), g)
		pyramid(parts, 1.4, 1.9, C(0, 1.7, 0) * A(0, 0.9, 0), LP.shade(g, 0.12))
		merge(parts, "Fir", hold)
		table.insert(shapes, hold)
	end
	for k, g in {rgb(66, 134, 60), rgb(88, 150, 66), rgb(206, 112, 160)} do -- the last one blooms
		local parts, hold = {}, Instance.new("Folder")
		block(parts, V(0.3, 1.4, 0.3), C(0, 0.6, 0), rgb(110, 82, 60))
		block(parts, V(1.7, 1, 1.5), C(0, 1.6, 0) * A(0.1, 0.4, 0.12), g)
		block(parts, V(1.2, 1.1, 1.3), C(0.35, 2.1, 0.2) * A(0.2, 1.1, -0.1), LP.shade(g, 0.12))
		merge(parts, "Leafy", hold)
		table.insert(shapes, hold)
	end
	local stand, tries, wood = {}, 0, {}
	while #stand < 230 and tries < 6000 do
		tries += 1
		local x, z = rnd:NextNumber(-700, 700), rnd:NextNumber(-700, 700)
		local h, near, _, path, d = Map.ground(x, z)
		if d > 40 and h < 190 and near > 22 and path > 16 and Map.forest(x, z, near, path) > 0.45 then
			local free = true
			for _, p in stand do if math.abs(p.X - x) < 30 and math.abs(p.Z - z) < 30 then free = false break end end
			if free then
				table.insert(stand, V(x, h, z))
				local pick = rnd:NextNumber() < 0.62 and rnd:NextInteger(1, 3) or rnd:NextNumber() < 0.9 and rnd:NextInteger(4, 5) or 6
				local k, turn = rnd:NextNumber(0.85, 1.5), rnd:NextNumber(0, 6.28)
				for _, p in shapes[pick]:GetChildren() do
					local c = p:Clone()
					c.Size, c.CFrame, c.Parent = p.Size * k, C(V(x, h, z) * s) * A(0, turn, 0) * C(p.Position * k - V(0, 0.15, 0)) * p.CFrame.Rotation, workspace
					table.insert(wood, c)
				end
			end
		end
	end
	local forest, leaves = heap(wood, "Trees", m)
	-- the camp, the lookout, the gate, the pier, and an elephant on the meadow
	local toys = {}
	local camp = V(Map.CAMP.x, Map.CAMP.y, Map.CAMP.z) * s
	for k, c in {rgb(232, 128, 60), rgb(74, 156, 160), rgb(236, 188, 74)} do
		local at = C(camp) * A(0, k * 2.1, 0) * C(0, 0, 1.7)
		for q = 0, 1 do wedge(toys, V(1.7, 1.15, 0.8), at * A(0, q * math.pi, 0) * C(0, 0.5, 0.4) * A(0, math.pi, 0), LP.shade(c, q * -0.12)) end
	end
	block(toys, V(0.5, 0.35, 0.5), C(camp + V(0, 0.2, 0)), rgb(255, 150, 50))
	local t = V(Map.TOWER.x, Map.TOWER.y, Map.TOWER.z) * s
	block(toys, V(0.7, 2.6, 0.7), C(t + V(0, 1.2, 0)), rgb(128, 92, 62))
	block(toys, V(1.6, 0.25, 1.6), C(t + V(0, 2.5, 0)), rgb(150, 110, 74))
	pyramid(toys, 1.9, 0.9, C(t + V(0, 3.1, 0)), rgb(214, 74, 70))
	block(toys, V(0.3, 0.7, 0.3), C(t + V(0, 2.9, 0)), rgb(128, 92, 62))
	local g = V(Map.GATE.x, Map.GATE.y, Map.GATE.z) * s
	block(toys, V(0.35, 1.7, 0.35), C(g + V(-0.7, 0.8, 0)), rgb(150, 152, 158)) block(toys, V(0.35, 1.7, 0.35), C(g + V(0.7, 0.8, 0)), rgb(150, 152, 158)) block(toys, V(2, 0.35, 0.45), C(g + V(0, 1.7, 0)), rgb(170, 172, 178))
	block(toys, V(0.9, 0.2, 3.6), C(40 * s, 0.4, 632 * s), rgb(146, 104, 70))
	local e = C(V(Map.MEADOW.x, Map.MEADOW.y + 4, Map.MEADOW.z) * s) * A(0, 0.7, 0)
	local gray = rgb(142, 146, 158)
	block(toys, V(1.5, 1.4, 2.3), e * C(0, 1.6, 0), gray) block(toys, V(1.1, 1.1, 0.9), e * C(0, 2, -1.5), LP.shade(gray, 0.06)) block(toys, V(0.35, 1.5, 0.35), e * C(0, 1.4, -2.1) * A(0.25, 0, 0), gray)
	for x = -1, 1, 2 do
		block(toys, V(0.75, 0.95, 0.16), e * C(x * 0.8, 2.1, -1.2) * A(0, x * -0.5, 0), LP.shade(gray, 0.14))
		for z = -1, 1, 2 do block(toys, V(0.48, 1.1, 0.48), e * C(x * 0.46, 0.5, z * 0.8), LP.shade(gray, -0.1)) end
	end
	merge(toys, "Toys", m)
	m.Parent = kit
	return ("Jungle: ground %d, %d trees in %d pieces, %d"):format(ground, #stand, forest, leaves)
end

---------------------------------------------------------------- the sea and the small things
function W.sea(kit)
	local m, rnd, H = model("Sea"), Random.new(3), W.HALF
	local isles = {}
	for _, f in workspace.World:GetChildren() do if f:GetAttribute("Title") then table.insert(isles, {at = (f:GetAttribute("Center") - W.MID) * W.SEA, r = f:GetAttribute("Radius") * W.ISLE}) end end
	local function shore(p) -- how far it is to the next beach
		local d = -Map.coast((p.X / W.SEA + W.MID.X) - Map.AT.X, (p.Z / W.SEA + W.MID.Z) - Map.AT.Z) * W.SEA
		for _, i in isles do d = math.min(d, ((p - i.at) * FLAT).Magnitude - i.r) end
		return d
	end
	local N = 24
	local step, pts = H * 2 / N, {}
	for j = 0, N do
		pts[j] = {}
		for i = 0, N do
			local x, z = -H + i * step, -H + j * step
			if i > 0 and i < N then x += rnd:NextNumber(-0.3, 0.3) * step end
			if j > 0 and j < N then z += rnd:NextNumber(-0.3, 0.3) * step end
			pts[j][i] = V(x, 0, z)
		end
	end
	local deep, mid, light = rgb(38, 122, 180), rgb(58, 164, 206), rgb(132, 222, 220)
	local tris, parts = 0, {}
	for j = 0, N - 1 do
		for i = 0, N - 1 do
			local a, b, c, d = pts[j][i], pts[j][i + 1], pts[j + 1][i + 1], pts[j + 1][i]
			for _, t in (i + j) % 2 == 0 and {{a, b, c}, {a, c, d}} or {{a, b, d}, {b, c, d}} do
				local k = shore((t[1] + t[2] + t[3]) / 3)
				local col = k < 6 and light:Lerp(mid, math.clamp(k / 6, 0, 1)) or mid:Lerp(deep, math.clamp((k - 6) / 20, 0, 1))
				for _, p in LP.tri(workspace, "Sea", t[1], t[2], t[3], 2.4, UP, LP.shade(col, rnd:NextNumber(-0.045, 0.045))) do table.insert(parts, p) end
			end
		end
		if j % 3 == 2 then tris += merge(parts, "Sea", m) parts = {} task.wait() end
	end
	-- a tray of wood around it
	local wood, frame = rgb(150, 104, 72), {}
	for k = 0, 3 do block(frame, V(H * 2 + 10, 6, 5), A(0, k * math.pi / 2, 0) * C(0, -1.6, H + 2.5), LP.shade(wood, k % 2 * 0.08)) end
	for k = 0, 3 do block(frame, V(7.4, 7.6, 7.4), A(0, k * math.pi / 2, 0) * C(H + 2.5, -1.6, H + 2.5), rgb(226, 178, 92)) end
	block(frame, V(H * 2 + 4, 1.6, H * 2 + 4), C(0, -3.4, 0), LP.shade(wood, -0.2))
	for _, p in frame do plain(p).Name = "Tray" p.Parent = m end
	m.Parent = kit
	return ("Sea: %d"):format(tris)
end
function W.small(kit)
	local white = rgb(250, 252, 255)
	local parts, m = {}, model("Cloud")
	for _, b in {{0, 0.6, 0, 7}, {-4.4, 0, 0.6, 5}, {4.3, 0.1, -0.7, 5.4}, {1.2, 0, 3.2, 4.6}, {-1.4, 0, -3.3, 4.6}} do -- a puff is three blocks of the same size, each one long in another direction
		local s = b[4]
		for k, size in {V(s, s * 0.62, s * 0.62), V(s * 0.7, s * 0.84, s * 0.7), V(s * 0.62, s * 0.62, s)} do block(parts, size, C(b[1], b[2] + s * 0.3, b[3]), LP.shade(white, (k - 1) * -0.03 + b[2] * 0.05)) end
	end
	merge(parts, "Cloud", m) m.Parent = kit
	-- a blue hole, 10 wide
	parts, m = {}, model("Hole")
	for ring, q in {{5, 0.1, rgb(92, 196, 214)}, {4.1, 0.2, rgb(26, 84, 142)}, {2.6, 0.3, rgb(14, 52, 104)}} do
		local function rim(k) local g = k * math.pi / 5 return V(math.cos(g) * q[1], q[2], math.sin(g) * q[1]) end
		for k = 1, 10 do for _, p in LP.tri(workspace, "Hole", V(0, q[2], 0), rim(k), rim(k + 1), 0.1, UP, q[3]) do table.insert(parts, p) end end
	end
	merge(parts, "Hole", m) m.Parent = kit
	-- the compass: north is -z
	parts, m = {}, model("Rose")
	for k = 0, 7 do
		local long, turn = k % 2 == 0 and (k == 0 and 9 or 7.4) or 4.2, A(0, -k * math.pi / 4, 0)
		local tip, l, r2, o = turn * V(0, 0.3, -long), turn * V(-1.3, 0.3, -1.6), turn * V(1.3, 0.3, -1.6), V(0, 0.3, 0)
		local dark, pale = k == 0 and rgb(206, 60, 58) or rgb(38, 62, 92), k == 0 and rgb(244, 112, 100) or rgb(250, 246, 234)
		for _, p in LP.tri(workspace, "Rose", o, l, tip, 0.25, UP, dark) do table.insert(parts, p) end
		for _, p in LP.tri(workspace, "Rose", o, r2, tip, 0.25, UP, pale) do table.insert(parts, p) end
	end
	merge(parts, "Rose", m) m.Parent = kit
	-- the arrow under you, pointing to -z
	parts, m = {}, model("Arrow")
	for _, x in {-1, 1} do for _, p in LP.tri(workspace, "Arrow", V(0, 0, -6.4), V(x * 2.5, 0, 0.6), V(0, 0, -1), 0.5, UP, x < 0 and rgb(236, 72, 68) or rgb(255, 118, 104)) do table.insert(parts, p) end end
	merge(parts, "Arrow", m) m.Parent = kit
	-- you: your first umbrella. And your boat
	for name, from in {You = RS.LowPolyKit.Open1, Boat = RS.Boats.Driftwood} do
		m = model(name)
		local loose = {}
		local k = name == "You" and 1.15 or 0.42
		local mid = name == "You" and C(0, -3, 0) or C(from:GetPivot().Position) * (from.PrimaryPart and from.PrimaryPart.CFrame.Rotation or C())
		for _, d in from:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 0.5 then
				local c, at = d:Clone(), mid:ToObjectSpace(d.CFrame)
				c:ClearAllChildren()
				c.Size, c.CFrame, c.Parent = d.Size * k, C(at.Position * k) * at.Rotation, workspace
				table.insert(loose, c)
			end
		end
		heap(loose, name, m)
		m.Parent = kit
	end
end
function W.all()
	local old = RS:FindFirstChild("MapKit")
	local kit, said = Instance.new("Folder"), {}
	kit.Name = "MapKit"
	for name in SIZE do table.insert(said, W.isle(name, kit)) end
	table.insert(said, W.jungle(kit))
	table.insert(said, W.sea(kit))
	W.small(kit)
	if old then old:Destroy() end
	kit.Parent = RS
	return table.concat(said, "\n")
end
return W
