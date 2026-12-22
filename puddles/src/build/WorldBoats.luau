-- Build tool: the three boats, the frog guide and the treasure chest. Run B.all() to rebuild them into ReplicatedStorage.
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local S = require(SS.WorldShapes:Clone())
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, sin, cos, PI = math.rad, math.sin, math.cos, math.pi
local block, shape, tri = S.block, S.shape, S.tri
local B = {}
local WOOD, DARK = rgb(150, 106, 74), rgb(92, 66, 52)

-- Every boat points along -Z, floats with its waterline at y = 0, and is one welded body around an invisible Root.
local function boat(name, size)
	local m = Instance.new("Model")
	m.Name = name
	local root = block(m, "Root", V(size.X, 1, size.Z), C(0, 0, 0), rgb(255, 255, 255), "flat", false)
	root.Transparency = 1
	m.PrimaryPart = root
	m.Parent = workspace
	return m
end
local function solid(m, size, cf) -- invisible walls and floors you can stand on
	local p = block(m, "Solid", size, cf, rgb(255, 255, 255), "flat", true)
	p.Transparency = 1
	return p
end
local function seat(m, cf)
	local s = Instance.new("VehicleSeat")
	s.Name, s.Size, s.CFrame, s.Transparency, s.CanCollide, s.Anchored, s.HeadsUpDisplay = "Seat", V(2, 0.4, 2), cf, 1, false, true, false
	s.TopSurface, s.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	s.Parent = m
	return s
end
local function point(m, name, at)
	local a = Instance.new("Attachment")
	a.Name, a.Position, a.Parent = name, at, m.PrimaryPart
end
local function lamp(m, cf, color, range)
	local p = block(m, "Lantern", V(0.8, 1.1, 0.8), cf, color or rgb(255, 220, 140), "neon", false)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color or rgb(255, 200, 120), range or 20, 1, p
end
local function finish(m, stats)
	local root = m.PrimaryPart
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and p ~= root then
			p.Massless, p.CanTouch, p.CanQuery = true, p:IsA("VehicleSeat"), p.Name == "Solid"
			if p.Name ~= "Turn" then
				local w = Instance.new("WeldConstraint")
				w.Part0, w.Part1, w.Parent = root, p, p
			else
				local w = Instance.new("Weld")
				w.Name, w.Part0, w.Part1, w.C0, w.Parent = "Pivot", root, p, root.CFrame:ToObjectSpace(p.CFrame), p
			end
		end
	end
	for _, p in m:GetDescendants() do if p:IsA("BasePart") then p.Anchored = false end end
	root.CanTouch, root.CanQuery = false, false
	root.CustomPhysicalProperties = PhysicalProperties.new(0.6, 0.3, 0.2)
	for k, v in stats do m:SetAttribute(k, v) end
	return m
end

-- hull from cross sections, bow last. Each row: z, half width at rail, half width at waterline, keel depth, rail height
local function hull(m, rows, colors, t)
	local parts = {}
	local function pts(r)
		local z, w, b, d, h = r[1], r[2], r[3], r[4], r[5]
		return {V(-w, h, z), V((-w - b) / 2 - 0.05, h * 0.42, z), V(-b, -d * 0.25, z), V(-b * 0.5, -d * 0.8, z), V(0, -d, z), V(b * 0.5, -d * 0.8, z), V(b, -d * 0.25, z), V((w + b) / 2 + 0.05, h * 0.42, z), V(w, h, z)}
	end
	local strip = {1, 2, 3, 3, 3, 3, 2, 1}
	for i = 1, #rows - 1 do
		local a, b = pts(rows[i]), pts(rows[i + 1])
		for j = 1, 8 do
			local col = S.LP.shade(colors[strip[j]], ((i * 3 + j) % 4) * 0.018 - 0.027)
			local zc = (rows[i][1] + rows[i + 1][1]) / 2
			local out = (a[j] + b[j + 1]) / 2 - V(0, 1.2, zc)
			for _, f in {{a[j], a[j + 1], b[j + 1]}, {a[j], b[j + 1], b[j]}} do
				for _, p in tri(m, "Hull", f[1], f[2], f[3], t, out, col, "planks") do p.CanCollide = false table.insert(parts, p) end
			end
		end
	end
	-- stern board
	local s = pts(rows[1])
	for j = 2, 8 do for _, p in tri(m, "Hull", s[1], s[j], s[j + 1], t, V(0, 0, 1), colors[2], "planks") do p.CanCollide = false table.insert(parts, p) end end
	local u = S.merge(parts, "Hull", Enum.CollisionFidelity.Box)
	u.CanCollide = false
	-- rail along the top edge
	for side = -1, 1, 2 do
		for i = 1, #rows - 1 do
			local p, q = V(side * rows[i][2], rows[i][5], rows[i][1]), V(side * rows[i + 1][2], rows[i + 1][5], rows[i + 1][1])
			block(m, "Rail", V(0.5, 0.4, (q - p).Magnitude + 0.2), CFrame.lookAt((p + q) / 2, q), colors[4], "bark", false)
		end
	end
	return u
end
local function walls(m, rows, low, high) -- keep feet inside
	for side = -1, 1, 2 do
		for i = 1, #rows - 1 do
			local p, q = V(side * rows[i][2], (low + high) / 2, rows[i][1]), V(side * rows[i + 1][2], (low + high) / 2, rows[i + 1][1])
			solid(m, V(0.5, high - low, (q - p).Magnitude + 0.2), CFrame.lookAt((p + q) / 2, q))
		end
	end
end

local function deck(m, rows, y, color, gap) -- planks cut to the shape of the hull
	for i = 1, #rows - 1 do
		local a, b = rows[i], rows[i + 1]
		local steps = math.max(1, math.floor(math.abs(a[1] - b[1]) / 1.6))
		for k = 1, steps do
			local z0, z1 = a[1] + (b[1] - a[1]) * (k - 1) / steps, a[1] + (b[1] - a[1]) * k / steps
			local w = a[3] + (b[3] - a[3]) * k / steps
			if w > 0.9 then block(m, "Deck", V(w * 2 - (gap or 0.3), 0.3, math.abs(z1 - z0) - 0.06), C(0, y, (z0 + z1) / 2 + (i == 1 and k == 1 and -0.2 or 0)), S.LP.shade(color, ((i + k) % 3) * 0.05 - 0.05), "planks", true) end
		end
	end
end

function B.Driftwood()
	local m = boat("Driftwood", V(4.4, 0, 11))
	local rows = {{7, 2.7, 2.2, 1.1, 2}, {4, 3.3, 2.8, 1.3, 1.8}, {0, 3.5, 3, 1.4, 1.75}, {-4, 2.9, 2.4, 1.3, 2.05}, {-7, 1.5, 1.1, 0.9, 2.7}, {-8.6, 0.15, 0.1, 0.2, 3.3}}
	hull(m, rows, {rgb(222, 196, 150), rgb(94, 156, 160), rgb(70, 118, 128), rgb(112, 80, 58)}, 0.3)
	walls(m, rows, 0.4, 2.6)
	deck(m, rows, 0.42, WOOD)
	for _, z in {4.2, 0.2, -3.8} do block(m, "Bench", V(z == -3.8 and 4.9 or 5.8, 0.35, 1.5), C(0, 1.25, z), S.LP.shade(WOOD, 0.12), "planks", true) end
	block(m, "Solid", V(5, 2.2, 0.5), C(0, 1.4, 7), WOOD, "planks", true).Transparency = 1
	-- mast, patched sail, crow of a lantern
	block(m, "Mast", V(0.45, 13, 0.45), C(0, 6.8, -2), DARK, "bark", false)
	block(m, "Boom", V(0.3, 0.3, 8), C(0, 3.7, 2) * A(rad(4), 0, 0), DARK, "bark", false)
	local patch = {rgb(240, 228, 202), rgb(232, 214, 182), rgb(214, 120, 96), rgb(240, 228, 202), rgb(236, 222, 194)}
	for k = 1, 5 do
		local y0, y1 = 4.1 + (k - 1) * 1.6, 4.1 + k * 1.6
		local w0, w1 = 7.2 * (1 - (k - 1) / 5), 7.2 * (1 - k / 5)
		local function p(w, y) return V(0.2 + math.sin(w / 7.2 * PI) * 0.75, y, -1.7 + w) end
		for _, f in {{p(0, y0), p(w0, y0), p(0, y1)}, {p(w0, y0), p(math.max(w1, 0.02), y1), p(0, y1)}} do
			for _, q in tri(m, "Sail", f[1], f[2], f[3], 0.14, V(1, 0, 0), patch[k], "flat") do q.CanCollide = false end
		end
	end
	lamp(m, C(0, 4.3, -7.9), nil, 16)
	block(m, "Hook", V(0.2, 1.4, 0.2), C(0, 3.7, -7.7), DARK, "bark", false)
	-- tiller and rudder
	block(m, "Rudder", V(0.25, 3, 1.2), C(0, -0.1, 7.8), DARK, "planks", false)
	block(m, "Tiller", V(0.25, 0.25, 3), C(0.4, 2.2, 6) * A(rad(-6), rad(8), 0), DARK, "bark", false)
	S.put(m, "Barrel", C(-0.9, 0.5, -5.1), 0.5)
	seat(m, C(0, 1.6, 4.2))
	point(m, "Bow", V(0, 0.2, -7.4)) point(m, "SternL", V(-2, 0.1, 7)) point(m, "SternR", V(2, 0.1, 7))
	return finish(m, {Speed = 40, Turn = 1.15, Order = 1, Title = "Driftwood", Price = 0, Length = 16})
end

function B.Upbrella()
	-- a giant umbrella, floating upside down; its handle is the mast
	local m = boat("Upbrella", V(7, 0, 7))
	local n, cols = 10, {rgb(34, 150, 158), rgb(248, 232, 196)}
	local function rim(k, r, y) local a = (k + 0.5) / n * PI * 2 return V(cos(a) * r, y, sin(a) * r) end
	local parts = {}
	for k = 0, n - 1 do
		local col = cols[k % 2 + 1]
		local lv = {{0.35, -1.7}, {3.4, -1.1}, {5.6, 0.4}, {6.9, 2.5}}
		for j = 1, 3 do
			local a, b = rim(k, lv[j][1], lv[j][2]), rim(k + 1, lv[j][1], lv[j][2])
			local c, d = rim(k, lv[j + 1][1], lv[j + 1][2]), rim(k + 1, lv[j + 1][1], lv[j + 1][2])
			for _, f in {{a, b, d}, {a, d, c}} do for _, p in tri(m, "Hull", f[1], f[2], f[3], 0.25, V(f[1].X, -4, f[1].Z), S.LP.shade(col, (j - 2) * 0.03), "flat") do table.insert(parts, p) end end
		end
		-- scalloped edge
		local a, b = rim(k, 6.9, 2.5), rim(k + 1, 6.9, 2.5)
		for _, p in tri(m, "Hull", a, b, (a + b) / 2 * V(1.1, 0, 1.1) + V(0, 3.2, 0), 0.25, V(a.X, 0, a.Z), S.LP.shade(col, -0.07), "flat") do table.insert(parts, p) end
	end
	local u = S.merge(parts, "Hull", Enum.CollisionFidelity.Box)
	u.CanCollide = false
	for k = 0, n - 1 do -- metal ribs
		local a, b = rim(k, 5.4, 0.5), rim(k, 6.75, 2.45)
		block(m, "RibBar", V(0.16, 0.16, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(216, 220, 226), "flat", false)
	end
	for k = 0, 9 do
		local a = k / 10 * PI * 2
		solid(m, V(4.4, 3, 0.5), A(0, a, 0) * C(0, 1.8, 6.4))
	end
	shape(m, "Hex", V(9.6, 0.35, 9.6), C(0, 0.4, 0), rgb(196, 150, 106), "planks", "Deck")
	block(m, "Mast", V(0.7, 15, 0.7), C(0, 7.6, 0), rgb(120, 84, 62), "bark", true)
	local last = V(0, 15, 0) -- the curved handle
	for k = 1, 7 do
		local a = k / 7 * rad(200)
		local p = V(0, 15 + sin(a) * 2, -2 + cos(a) * 2)
		block(m, "Handle", V(0.95, 0.95, (p - last).Magnitude + 0.45), CFrame.lookAt((p + last) / 2, p), S.LP.shade(rgb(168, 108, 66), (k % 2) * 0.05), "bark", false)
		last = p
	end
	lamp(m, C(last + V(0, -1.6, 0)), nil, 26)
	block(m, "Hook", V(0.12, 1.3, 0.12), C(last + V(0, -0.6, 0)), DARK, "bark", false)
	-- bunting from the handle to the rim
	for s = -1, 1, 2 do
		local a, b = V(0, 14, 0), V(s * 6.4, 3, 1)
		block(m, "Rope", V(0.08, 0.08, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), rgb(70, 60, 60), "flat", false)
		for k = 1, 5 do
			local p = a:Lerp(b, k / 6)
			block(m, "Pennant", V(0.1, 0.9, 0.7), C(p - V(0, 0.5, 0)), ({rgb(226, 90, 84), rgb(248, 206, 96), rgb(110, 190, 150)})[k % 3 + 1], "flat", false)
		end
	end
	for _, e in {{V(-2.8, 0.9, -1.6), rgb(226, 104, 92)}, {V(2.8, 0.9, -1.6), rgb(250, 212, 112)}} do shape(m, "Boulder", V(2.4, 0.9, 2.4), C(e[1]), e[2], "flat", "Cushion", false) end
	shape(m, "Boulder", V(2.8, 1, 2.8), C(0, 1, 3.2), rgb(120, 190, 200), "flat", "Cushion", false)
	seat(m, C(0, 1.5, 3.2))
	point(m, "Bow", V(0, 0.2, -5.6)) point(m, "SternL", V(-3, 0.1, 5)) point(m, "SternR", V(3, 0.1, 5))
	return finish(m, {Speed = 54, Turn = 1.75, Order = 2, Title = "The Upbrella", Price = 120, Length = 14})
end

function B.Stormchaser()
	local m = boat("Stormchaser", V(6, 0, 19))
	local rows = {{12, 3.9, 3.5, 1.6, 2.6}, {7, 4.5, 4.1, 2, 2.5}, {1, 4.7, 4.2, 2.1, 2.7}, {-5, 4.1, 3.4, 2, 3.3}, {-10, 2.5, 1.8, 1.6, 4.3}, {-13.6, 0.2, 0.1, 0.4, 5.4}}
	hull(m, rows, {rgb(238, 232, 220), rgb(44, 66, 106), rgb(178, 62, 58), rgb(196, 146, 92)}, 0.35)
	walls(m, rows, 0.6, 4)
	deck(m, rows, 0.6, rgb(196, 152, 108), 0.5)
	solid(m, V(7.4, 3, 0.5), C(0, 2, 12))
	-- wheelhouse
	local white, navy = rgb(242, 238, 228), rgb(44, 66, 106)
	for s = -1, 1, 2 do
		block(m, "House", V(0.4, 2.6, 6), C(s * 2.7, 2, -1.6), white, "planks", true)
		for _, z in {-4.4, -1.6, 1.2} do block(m, "House", V(0.4, 2.9, 0.45), C(s * 2.7, 4.7, z), white, "planks", true) end
		block(m, "Window", V(0.1, 2.4, 5.2), C(s * 2.7, 4.6, -1.6), rgb(150, 206, 226), "glass", false).Transparency = 0.55
	end
	block(m, "House", V(5.4, 2.6, 0.4), C(0, 2, -4.5), white, "planks", true)
	block(m, "Window", V(4.8, 2.5, 0.1), C(0, 4.6, -4.5), rgb(150, 206, 226), "glass", false).Transparency = 0.55
	block(m, "House", V(6.8, 0.5, 7.6), C(0, 6.4, -1.8), navy, "planks", true)
	block(m, "House", V(5.8, 0.3, 6.6), C(0, 6.75, -1.8), S.LP.shade(navy, 0.25), "planks", true)
	-- wheel
	block(m, "Wheel", V(1.4, 1.8, 0.5), C(0, 1.7, -3.4), DARK, "planks", false)
	for k = 0, 3 do block(m, "Wheel", V(2.3, 0.2, 0.2), C(0, 3, -3) * A(rad(-20), 0, k * PI / 4), rgb(150, 98, 62), "bark", false) end
	-- smoking chimney, mast light, roof umbrella
	shape(m, "Hex", V(1.7, 3.6, 1.7), C(1.7, 8.5, 0.2), rgb(178, 62, 58), "flat", "Funnel", false)
	shape(m, "Hex", V(2, 0.7, 2), C(1.7, 10.3, 0.2), rgb(40, 42, 52), "flat", "Funnel", false)
	block(m, "Mast", V(0.35, 7, 0.35), C(-1.6, 10, -2.6), DARK, "bark", false)
	lamp(m, C(-1.6, 13.8, -2.6), nil, 34)
	lamp(m, C(0, 5.9, -11.6), rgb(255, 236, 190), 30)
	shape(m, "Cap", V(8.4, 3.2, 8.4), C(0, 11.6, 6.8) * A(rad(7), 0, 0), rgb(250, 200, 84), "flat", "Shade", false)
	block(m, "ShadePole", V(0.35, 10.4, 0.35), C(0, 6, 7.4) * A(rad(7), 0, 0), DARK, "bark", false)
	-- crates, buoys, tyres
	for _, e in {{V(-2.6, 1.7, 9.4), 2}, {V(-2.4, 3.3, 9.2), 1.4}, {V(2.7, 1.6, 9.8), 1.8}} do block(m, "Crate", V(e[2], e[2], e[2]), C(e[1]) * A(0, e[2], 0), rgb(176, 128, 84), "planks", true) end
	for s = -1, 1, 2 do for _, z in {6, 1} do shape(m, "Hex", V(1.7, 0.7, 1.7), C(s * 4.95, 1.4, z) * A(0, 0, rad(90)), rgb(240, 132, 66), "flat", "Buoy", false) end end
	seat(m, C(0, 1.4, -0.9))
	block(m, "Stool", V(1.7, 0.6, 1.7), C(0, 1, -0.9), rgb(178, 62, 58), "flat", false)
	point(m, "Bow", V(0, 0.2, -11)) point(m, "SternL", V(-3, 0.1, 12)) point(m, "SternR", V(3, 0.1, 12)) point(m, "Smoke", V(1.7, 10.8, 0.2))
	return finish(m, {Speed = 74, Turn = 1.0, Order = 3, Title = "Stormchaser", Price = 400, Length = 26, Engine = true})
end

---------------------------------------------------------------- Plop, the frog who shows you around
function B.Plop()
	local m = Instance.new("Model")
	m.Name = "Plop"
	m.Parent = workspace
	local skin, belly, coat = rgb(112, 178, 84), rgb(222, 230, 170), rgb(250, 200, 70)
	local function group(name, pivot, build) -- each group is one moving piece
		local f = Instance.new("Folder")
		f.Parent = m
		build(f)
		local parts = f:GetChildren()
		local u = S.merge(parts, name, Enum.CollisionFidelity.Box)
		u.Parent, u.CanCollide, u.CanTouch = m, false, false
		u:SetAttribute("Pivot", pivot)
		f:Destroy()
		return u
	end
	local ring = S.ring
	group("Body", V(0, 1.1, 0), function(f)
		S.loft(f, "b", {ring(8, 0.75, 0.75, 0.39), ring(8, 1.2, 1.15, 0.39, 1.05), ring(8, 1.06, 2, 0.39, 0.95), ring(8, 0.62, 2.7, 0.39, 0.6)}, 0.2, coat, "flat", true, true)
		for k = 0, 2 do block(f, "b", V(0.22, 0.22, 0.12), C(0, 1.25 + k * 0.45, -1.06 + math.abs(k - 0.6) * 0.06), rgb(120, 82, 50), "flat") end
		block(f, "b", V(1.5, 0.3, 1.35), C(0, 2.62, 0), S.LP.shade(coat, -0.12), "flat")
	end)
	group("Head", V(0, 2.6, 0), function(f)
		S.loft(f, "h", {ring(8, 0.7, 2.6, 0.39, 0.6), ring(8, 1.42, 2.95, 0.39, 1.15), ring(8, 1.46, 3.3, 0.39, 1.2), ring(8, 1, 3.85, 0.39, 0.85)}, 0.2, function(k, i) return k == 1 and belly or skin end, "flat", true, true)
		for s = -1, 1, 2 do
			block(f, "h", V(0.72, 0.72, 0.66), C(s * 0.72, 4, -0.34) * A(0, 0, rad(s * -8)), skin, "flat")
			block(f, "h", V(0.56, 0.56, 0.12), C(s * 0.74, 4.02, -0.7) * A(0, 0, rad(s * -8)), rgb(250, 250, 244), "flat")
			block(f, "h", V(0.24, 0.32, 0.1), C(s * 0.7, 4, -0.78), rgb(34, 34, 42), "flat")
			block(f, "h", V(0.3, 0.16, 0.1), C(s * 0.95, 3.1, -1.06) * A(0, rad(s * -24), 0), rgb(240, 150, 140), "flat")
		end
		block(f, "h", V(1.3, 0.09, 0.1), C(0, 3.06, -1.17), rgb(60, 86, 52), "flat")
		for s = -1, 1, 2 do block(f, "h", V(0.32, 0.09, 0.1), C(s * 0.76, 3.13, -1.12) * A(0, rad(s * -14), rad(s * 28)), rgb(60, 86, 52), "flat") end
	end)
	group("Hat", V(0, 4, 0.2), function(f)
		S.loft(f, "t", {ring(8, 1.75, 3.98, 0.39, 1.6), ring(8, 0.98, 4.24, 0.39), ring(8, 0.82, 4.78, 0.39), {V(0, 5.05, 0)}}, 0.16, coat, "flat", true)
		block(f, "t", V(1.86, 0.18, 1.86), C(0, 4.32, 0), S.LP.shade(coat, -0.2), "flat")
	end).CFrame *= C(0, 0.5, 0.5) * A(rad(9), 0, 0)
	for _, e in {{"ArmL", -1}, {"ArmR", 1}} do
		group(e[1], V(e[2] * 1.02, 2.4, 0), function(f)
			block(f, "a", V(0.52, 1.1, 0.52), C(e[2] * 1.1, 1.85, 0), coat, "flat")
			block(f, "a", V(0.42, 0.4, 0.42), C(e[2] * 1.1, 1.18, 0), skin, "flat")
			for k = -1, 1 do block(f, "a", V(0.18, 0.3, 0.18), C(e[2] * 1.1 + k * 0.17, 0.9, 0) * A(0, 0, rad(k * 16)), skin, "flat") end
		end)
	end
	for _, e in {{"LegL", -1}, {"LegR", 1}} do
		group(e[1], V(e[2] * 0.72, 1, 0.1), function(f)
			block(f, "l", V(0.72, 0.62, 1.1), C(e[2] * 0.82, 0.72, 0.1), skin, "flat")
			block(f, "l", V(0.62, 0.52, 0.62), C(e[2] * 0.86, 0.36, -0.1), rgb(70, 132, 160), "flat")
			block(f, "l", V(0.82, 0.24, 1.3), C(e[2] * 0.88, 0.12, -0.36), rgb(70, 132, 160), "flat")
		end)
	end
	local root = block(m, "Root", V(2.8, 4.6, 2.4), C(0, 2.3, 0), skin, "flat", false)
	root.Transparency = 1
	m.PrimaryPart = root
	return m
end
function B.Chest()
	local m = Instance.new("Model")
	m.Name = "Chest"
	m.Parent = workspace
	local base = block(m, "Core", V(4, 1.9, 2.6), C(0, 0.95, 0), rgb(150, 98, 64), "planks")
	m.PrimaryPart = base
	block(m, "Trim", V(4.2, 0.35, 2.8), C(0, 1.85, 0), rgb(226, 178, 84), "flat")
	for s = -1, 1, 2 do block(m, "Trim", V(0.4, 2, 2.75), C(s * 1.5, 0.95, 0), rgb(226, 178, 84), "flat") end
	block(m, "Gold", V(3.4, 0.5, 2), C(0, 1.9, 0), rgb(255, 214, 92), "neon", false)
	for _, l in {block(m, "Lid", V(4, 1, 2.6), C(0, 2.5, 0), rgb(166, 110, 72), "planks"), block(m, "Lid", V(4.2, 0.3, 2.75), C(0, 2.15, 0), rgb(226, 178, 84), "flat"), block(m, "Lid", V(0.7, 0.8, 0.25), C(0, 2.1, -1.4), rgb(255, 226, 130), "flat")} do l:SetAttribute("Hinge", V(0, 2, 1.3)) end
	return m
end

function B.all()
	local f = RS:FindFirstChild("Boats")
	if f then f:Destroy() end
	f = Instance.new("Folder")
	f.Name, f.Parent = "Boats", RS
	local log = {}
	for _, n in {"Driftwood", "Upbrella", "Stormchaser"} do
		local ok, r = pcall(B[n])
		if ok then r.Parent = f table.insert(log, n .. " ok " .. #r:GetDescendants()) else table.insert(log, n .. " FAILED " .. tostring(r)) end
	end
	for _, n in {"Plop", "Chest"} do
		if S.kit:FindFirstChild(n) then S.kit[n]:Destroy() end
		local ok, r = pcall(B[n])
		if ok then for _, p in r:GetDescendants() do if p:IsA("BasePart") then p.Anchored = true end end r.Parent = S.kit table.insert(log, n .. " ok " .. #r:GetDescendants()) else table.insert(log, n .. " FAILED " .. tostring(r)) end
	end
	return table.concat(log, "\n")
end
return B
