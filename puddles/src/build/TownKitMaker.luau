-- Build tool: reusable pieces for the town (windows, doors, roofs, awnings, umbrellas...). Each one is a single merged part.
-- Run K.all() to rebuild them into ServerStorage.TownKit. Everything is drawn around the origin with its front facing -Z.
local SS = game:GetService("ServerStorage")
local S = require(SS.WorldShapes:Clone())
local V, C, A, rgb, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local sin, cos, PI = math.sin, math.cos, math.pi
local block, ring, shade = S.block, S.ring, S.LP.shade
local K = {}
local CREAM, DARK, WOOD, IRON = rgb(248, 240, 222), rgb(84, 62, 52), rgb(158, 112, 78), rgb(50, 56, 70)
local INKY = rgb(36, 40, 52)
local LIT, SKY = rgb(255, 220, 146), rgb(116, 166, 192)
K.CREAM, K.DARK, K.WOOD, K.IRON = CREAM, DARK, WOOD, IRON
K.PAINT = {teal = rgb(46, 128, 134), red = rgb(196, 72, 64), navy = rgb(54, 78, 126), green = rgb(84, 134, 88), white = rgb(238, 234, 224), gold = rgb(228, 172, 72)}
K.ROOF = {slate = rgb(96, 110, 146), rust = rgb(182, 84, 68), teal = rgb(62, 124, 130), plum = rgb(122, 82, 112), brown = rgb(138, 98, 76), navy = rgb(66, 84, 126)}
K.BROLLY = {red = rgb(226, 78, 74), orange = rgb(244, 146, 66), yellow = rgb(250, 208, 84), green = rgb(110, 188, 116), teal = rgb(64, 176, 180), blue = rgb(84, 136, 218), purple = rgb(154, 112, 206), pink = rgb(240, 134, 172)}

local store
local HULL, FINE, BOX = Enum.CollisionFidelity.Hull, Enum.CollisionFidelity.PreciseConvexDecomposition, Enum.CollisionFidelity.Box
local function fuse(name, mat, paint, fid, build)
	if store:FindFirstChild(name) then store[name]:Destroy() end
	local f = Instance.new("Folder")
	f.Parent = workspace
	local ok, why = pcall(build, function(size, cf, color) return block(f, "b", size, cf, color or rgb(255, 255, 255), mat) end, f)
	if not ok then f:Destroy() error(name .. ": " .. tostring(why)) end
	local u = S.merge(f:GetChildren(), name, fid or BOX)
	u.UsePartColor, u.CanCollide, u.CanTouch, u.CanQuery = paint, false, false, false
	if paint then u.Color = rgb(255, 255, 255) end
	u:SetAttribute("Mid", u.Position)
	u.Parent = store
	f:Destroy()
	return u
end

---------------------------------------------------------------- windows, doors, shopfronts
local function glazing(b, w, h, pane)
	b(V(w, h, 0.2), C(0, 0, -0.1), pane)
	for s = -1, 1, 2 do
		b(V(0.36, h + 0.36, 0.46), C(s * w / 2, 0, -0.22), CREAM)
		b(V(w + 0.36, 0.36, 0.46), C(0, s * h / 2, -0.22), CREAM)
	end
	b(V(0.17, h, 0.34), C(0, 0, -0.17), CREAM)
	b(V(w, 0.17, 0.34), C(0, h * 0.12, -0.17), CREAM)
	b(V(w + 0.9, 0.34, 0.9), C(0, -h / 2 - 0.3, -0.4), shade(CREAM, -0.05))
end
local function windows()
	for lit, pane in {[""] = SKY, Lit = LIT} do
		fuse("Win" .. lit, "flat", false, nil, function(b) glazing(b, 2.5, 3.6, pane) end)
		fuse("Wide" .. lit, "flat", false, nil, function(b) glazing(b, 4.6, 3.6, pane) for s = -1, 1, 2 do b(V(0.17, 3.6, 0.34), C(s * 1.2, 0, -0.17), CREAM) end end)
		fuse("Round" .. lit, "flat", false, nil, function(b)
			for k = 0, 2 do b(V(2.2, 2.2, 0.2), C(0, 0, -0.1 - k * 0.004) * A(0, 0, k * PI / 6), pane) end
			for k = 0, 11 do b(V(0.76, 0.36, 0.42), A(0, 0, k * PI / 6) * C(0, 1.3, -0.2), CREAM) end
			b(V(0.16, 2.5, 0.34), C(0, 0, -0.17), CREAM)
			b(V(2.5, 0.16, 0.34), C(0, 0, -0.17), CREAM)
		end)
		for name, col in K.PAINT do
			fuse("Shut" .. lit .. "_" .. name, "flat", false, nil, function(b)
				glazing(b, 2.5, 3.6, pane)
				for s = -1, 1, 2 do
					b(V(1.3, 3.9, 0.24), C(s * 2.15, 0, -0.12), col)
					for k = -1, 1 do b(V(0.9, 0.95, 0.2), C(s * 2.15, k * 1.2, -0.2), shade(col, -0.14)) end
				end
			end)
		end
	end
	for name, col in K.PAINT do
		fuse("Door_" .. name, "flat", false, nil, function(b)
			local trim = name == "white" and rgb(196, 176, 146) or CREAM
			for s = -1, 1, 2 do
				b(V(0.5, 7.2, 0.6), C(s * 1.95, 3.6, -0.2), trim)
				for _, y in {1.5, 3.7} do b(V(1.15, 1.6, 0.2), C(s * 0.74, y, -0.28), shade(col, -0.13)) end
				b(V(0.35, 0.35, 1.3), C(s * 2, 7, -0.75), trim)
			end
			b(V(3.5, 6.8, 0.4), C(0, 3.4, -0.1), col)
			b(V(2.4, 1.1, 0.2), C(0, 5.75, -0.28), LIT)
			b(V(0.14, 1.1, 0.26), C(0, 5.75, -0.3), col)
			b(V(0.34, 0.34, 0.3), C(0, 3, -0.4), rgb(240, 196, 96))
			b(V(5.2, 0.4, 2), C(0, 7.55, -0.8) * A(rad(-9), 0, 0), shade(col, -0.2))
			b(V(4.6, 0.5, 1.7), C(0, 0.25, -0.8), rgb(168, 164, 160))
		end)
		fuse("Shop_" .. name, "flat", false, nil, function(b)
			b(V(8.4, 1.9, 0.7), C(0, 0.95, -0.2), col)
			for k = -1, 1 do b(V(2.3, 1.1, 0.2), C(k * 2.7, 1, -0.55), shade(col, -0.14)) end
			b(V(8.2, 4.4, 0.2), C(0, 4.1, -0.1), LIT)
			for k = -2, 2 do b(V(math.abs(k) == 2 and 0.55 or 0.2, 4.6, 0.55), C(k * 2, 4.1, -0.26), math.abs(k) == 2 and col or CREAM) end
			b(V(8, 0.2, 0.4), C(0, 5.3, -0.2), CREAM)
			b(V(9, 1.4, 0.8), C(0, 6.9, -0.26), col)
			b(V(9.4, 0.35, 1.2), C(0, 7.75, -0.4), shade(col, -0.18))
			b(V(8.6, 0.3, 1.1), C(0, 1.95, -0.4), CREAM)
			local goods = {K.PAINT.red, K.PAINT.gold, K.PAINT.teal, rgb(240, 150, 170), K.PAINT.green, rgb(150, 120, 200)}
			for k = 1, 6 do b(V(0.7, 0.6 + (k * 37 % 5) * 0.22, 0.2), C(-3.4 + k * 0.97, 2.5, -0.24), goods[k]) end
		end)
	end
end

---------------------------------------------------------------- roofs, drawn 10 wide, 10 high, 10 deep and stretched to fit
local function roofs()
	for name, col in K.ROOF do
		local function strip(b, x0, y0, x1, y1, tone) -- one course of shingles on both sides
			for s = -1, 1, 2 do
				local dx, dy = x1 - x0, y1 - y0
				local len = math.sqrt(dx * dx + dy * dy)
				local mid = V(s * (x0 + x1) / 2, (y0 + y1) / 2, 0)
				b(V(len * 1.12, 0.5, 10), C(mid) * A(0, 0, s * (math.atan2(dy, dx) - PI) - s * 0.05), shade(col, tone))
			end
		end
		fuse("Gable_" .. name, "planks", false, HULL, function(b)
			for k = 0, 3 do strip(b, 5 * (1 - k / 4), 10 * k / 4, 5 * (1 - (k + 1) / 4), 10 * (k + 1) / 4, k % 2 == 0 and -0.07 or 0.05) end
			b(V(0.9, 0.8, 10.1), C(0, 10.1, 0), shade(col, -0.2))
		end)
		fuse("Barn_" .. name, "planks", false, HULL, function(b)
			local pts = {{5, 0}, {4.3, 3.1}, {3.6, 6.2}, {1.8, 8.4}, {0, 10}}
			for k = 1, 4 do strip(b, pts[k][1], pts[k][2], pts[k + 1][1], pts[k + 1][2], k % 2 == 0 and 0.05 or -0.07) end
			b(V(0.9, 0.7, 10.1), C(0, 10, 0), shade(col, -0.2))
		end)
		fuse("Hip_" .. name, "planks", false, HULL, function(_, f)
			for k = 0, 3 do
				local function rect(t, grow, y) local x, z = 5 * (1 - t) + 0.25 + grow, 5 - 3.2 * t + grow return {V(-x, y, -z), V(x, y, -z), V(x, y, z), V(-x, y, z)} end
				local a, c = k / 4, (k + 1) / 4
				S.loft(f, "b", {rect(a, 0.35, 10 * a - 0.25), rect(c, 0, 10 * c)}, 0.5, shade(col, k % 2 == 0 and -0.07 or 0.05), "planks", k == 0, k == 3)
			end
			block(f, "b", V(0.9, 0.8, 4.6), C(0, 10.2, 0), shade(col, -0.2), "planks")
		end)
	end
	fuse("StepGable", "brick", true, HULL, function(b)
		for _, e in {{10.4, 1.4, 2.8}, {8, 4, 2.6}, {5.4, 6.4, 2.4}, {2.8, 8.8, 2.8}} do b(V(e[1], e[3], 1), C(0, e[2], 0)) end
	end)
	fuse("StepCope", "flat", false, nil, function(b)
		for _, e in {{10.4, 2.8}, {8, 5.3}, {5.4, 7.6}, {2.8, 10.2}} do for s = -1, 1, 2 do b(V(1.7, 0.4, 1.5), C(s * (e[1] / 2 - 0.65), e[2] + 0.15, 0), CREAM) end end
		b(V(3.2, 0.45, 1.5), C(0, 10.4, 0), CREAM)
		b(V(1, 1.1, 1), C(0, 11, 0), CREAM)
	end)
	fuse("Chimney", "brick", false, HULL, function(b)
		b(V(2, 6, 2), C(0, 0, 0), rgb(176, 116, 96))
		b(V(2.6, 0.7, 2.6), C(0, 3.1, 0), rgb(146, 92, 78))
		for s = -1, 1, 2 do b(V(0.7, 1.1, 0.7), C(s * 0.5, 3.9, 0), rgb(206, 130, 92)) end
	end)
end

---------------------------------------------------------------- umbrellas and cloth
local function dome(f, n, rows, tone, t)
	S.loft(f, "b", rows, t, tone, "flat")
end
local function cloth()
	for name, col in K.BROLLY do
		fuse("Brolly_" .. name, "flat", false, nil, function(b, f)
			dome(f, 8, {ring(8, 2.8, 0), ring(8, 1.75, 0.95), {V(0, 1.45, 0)}}, function(_, i) return shade(col, i % 2 == 0 and 0.04 or -0.12) end, 0.16)
			b(V(0.16, 4, 0.16), C(0, -0.4, 0), rgb(92, 78, 74))
			b(V(0.24, 0.6, 0.24), C(0, 1.6, 0), rgb(240, 200, 110))
			b(V(0.16, 0.16, 0.7), C(0, -2.35, -0.26), rgb(170, 110, 70))
		end)
	end
	for name, cols in {RedBig = {rgb(222, 74, 68), CREAM}, TealBig = {rgb(38, 150, 158), rgb(250, 234, 198)}, GoldBig = {rgb(250, 196, 78), rgb(250, 240, 220)}} do
		fuse(name, "flat", false, FINE, function(b, f)
			local n = 12
			local out, inner = ring(n, 10, 0), ring(n, 9.2, -0.5)
			dome(f, n, {out, ring(n, 7.6, 2.5), ring(n, 4.2, 4.3), {V(0, 5.3, 0)}}, function(k, i) return shade(cols[i % 2 + 1], (k - 2) * 0.03) end, 0.4)
			for i = 1, n do -- scalloped edge
				local p, q = out[i], out[i % n + 1]
				S.tri(f, "b", p, q, (p + q) / 2 * 1.01 - V(0, 1.5, 0), 0.3, p + q, shade(cols[i % 2 + 1], -0.08), "flat")
				local rib = (inner[i] + V(0, 0.1, 0))
				b(V(0.22, 0.22, 8.6), CFrame.lookAt(rib * 0.52 + V(0, 2.55, 0), rib * 0.96 + V(0, 0.4, 0)), rgb(150, 156, 170))
			end
			b(V(0.8, 1.6, 0.8), C(0, 5.9, 0), rgb(240, 200, 110))
		end)
	end
	for name, cols in {red = {K.PAINT.red, CREAM}, teal = {K.PAINT.teal, CREAM}, navy = {K.PAINT.navy, CREAM}, gold = {K.PAINT.gold, rgb(250, 244, 230)}, green = {K.PAINT.green, CREAM}} do
		fuse("Awning_" .. name, "flat", false, HULL, function(b)
			for k = -4, 4 do
				local col = cols[k % 2 + 1]
				b(V(1.02, 0.2, 3.9), CFrame.lookAt(V(k, 0, 0), V(k, -1.5, -3.5)) * C(0, 0, -1.9), col)
				b(V(1.02, k % 2 == 0 and 0.95 or 0.7, 0.16), C(k, k % 2 == 0 and -1.95 or -1.84, -3.5), shade(col, -0.07))
			end
		end)
		fuse("Stall_" .. name, "flat", false, HULL, function(b)
			for s = -1, 1, 2 do for z = -1, 1, 2 do b(V(0.4, 9 + z * 0.6, 0.4), C(s * 4.2, 4.5 + z * 0.3, z * 2), DARK) end end
			b(V(8.6, 3, 2.8), C(0, 1.5, -0.6), WOOD)
			for k = -1, 1 do b(V(2.5, 2.1, 0.2), C(k * 2.8, 1.5, -2.06), shade(WOOD, -0.16)) end
			b(V(9.2, 0.35, 3.6), C(0, 3.1, -0.7), shade(WOOD, 0.18))
			for k = -4, 4 do
				b(V(1.08, 0.2, 5.8), C(k * 1.06, 9.4, 0) * A(rad(-9), 0, 0), cols[k % 2 + 1])
				b(V(1.08, k % 2 == 0 and 1 or 0.75, 0.16), C(k * 1.06, 8.5, -2.9), shade(cols[k % 2 + 1], -0.07))
			end
		end)
	end
	local flags = {K.PAINT.red, K.PAINT.gold, K.PAINT.teal, CREAM, rgb(240, 150, 100)}
	fuse("Bunting", "flat", false, nil, function(b, f) -- 20 studs along X
		local function p(t) return V(t * 20 - 10, -2.2 * sin(t * PI), 0) end
		for k = 0, 9 do
			local a, c = p(k / 10), p((k + 1) / 10)
			b(V(0.1, 0.1, (c - a).Magnitude + 0.05), CFrame.lookAt((a + c) / 2, c), rgb(90, 80, 80))
			local m = (a + c) / 2
			S.tri(f, "b", m + V(-0.7, 0, 0), m + V(0.7, 0, 0), m + V(0, -1.5, 0), 0.12, V(0, 0, -1), flags[k % 5 + 1], "flat")
		end
	end)
	fuse("Laundry", "flat", false, nil, function(b)
		local function p(t) return V(t * 14 - 7, -1.1 * sin(t * PI), 0) end
		for k = 0, 6 do local a, c = p(k / 7), p((k + 1) / 7) b(V(0.1, 0.1, (c - a).Magnitude + 0.05), CFrame.lookAt((a + c) / 2, c), rgb(90, 80, 80)) end
		local cols = {rgb(240, 236, 226), rgb(120, 170, 210), rgb(236, 150, 140), rgb(250, 220, 140), rgb(150, 190, 150)}
		for k = 1, 5 do
			local m = p(k / 6)
			if k % 2 == 1 then b(V(1.5, 1.9, 0.14), C(m - V(0, 1, 0)), cols[k]) for s = -1, 1, 2 do b(V(0.7, 0.6, 0.14), C(m + V(s * 0.95, -0.5, 0)) * A(0, 0, rad(s * -24)), cols[k]) end
			else for s = -1, 1, 2 do b(V(0.62, 2.1, 0.14), C(m + V(s * 0.36, -1.2, 0)), cols[k]) end b(V(1.34, 0.5, 0.14), C(m - V(0, 0.3, 0)), cols[k]) end
		end
	end)
end

---------------------------------------------------------------- street furniture
local function street()
	fuse("LampPost", "flat", false, HULL, function(b)
		b(V(1.2, 0.8, 1.2), C(0, 0.4, 0), IRON)
		b(V(0.8, 1.2, 0.8), C(0, 1.3, 0), IRON)
		b(V(0.42, 8.6, 0.42), C(0, 5, 0), IRON)
		b(V(0.9, 0.3, 0.9), C(0, 8.9, 0), IRON)
		b(V(2.2, 0.2, 0.2), C(0, 8.1, 0), IRON)
		for x = -1, 1, 2 do for z = -1, 1, 2 do b(V(0.14, 1.7, 0.14), C(x * 0.56, 9.9, z * 0.56), IRON) end end
		b(V(1.6, 0.3, 1.6), C(0, 10.8, 0), IRON)
		b(V(1, 0.45, 1), C(0, 11.1, 0), IRON)
		b(V(0.3, 0.6, 0.3), C(0, 11.5, 0), IRON)
	end)
	fuse("Bench", "flat", false, HULL, function(b)
		for s = -1, 1, 2 do b(V(0.4, 1.7, 1.9), C(s * 2.2, 0.85, 0), IRON) b(V(0.35, 2, 0.3), C(s * 2.2, 2.5, 0.85) * A(rad(-10), 0, 0), IRON) end
		for k = -1, 1 do b(V(5.6, 0.25, 0.6), C(0, 1.75, k * 0.66), shade(WOOD, k * 0.06)) end
		for k = 0, 1 do b(V(5.6, 0.6, 0.22), C(0, 2.5 + k * 0.8, 0.8 + k * 0.14) * A(rad(-10), 0, 0), shade(WOOD, 0.08 - k * 0.1)) end
	end)
	local petals = {rgb(236, 92, 100), rgb(250, 206, 90), rgb(240, 150, 190), rgb(250, 246, 236), rgb(160, 130, 220)}
	fuse("Planter", "flat", false, HULL, function(b)
		b(V(4.4, 1.7, 2), C(0, 0.85, 0), shade(WOOD, -0.1))
		b(V(4.8, 0.3, 2.4), C(0, 1.7, 0), WOOD)
		for k = -2, 2 do b(V(1.5, 1.4, 1.5), C(k * 0.85, 2.2 + (k % 2) * 0.25, (k % 2) * 0.3) * A(k, k * 1.3, 0.6), shade(rgb(86, 142, 78), (k % 2) * 0.12)) end
		for k = 1, 9 do b(V(0.55, 0.45, 0.55), C(-2 + k * 0.42, 3 + (k * 7 % 3) * 0.2, (k * 5 % 4) * 0.45 - 0.7) * A(k, k * 2, 0), petals[k % 5 + 1]) end
	end)
	fuse("FlowerBox", "flat", false, nil, function(b)
		b(V(3.3, 0.7, 0.9), C(0, 0, -0.5), shade(WOOD, -0.12))
		for k = -2, 2 do b(V(0.95, 0.8, 0.9), C(k * 0.64, 0.5, -0.5) * A(k, k, 0.5), shade(rgb(86, 142, 78), (k % 2) * 0.12)) b(V(0.45, 0.4, 0.45), C(k * 0.66, 0.95, -0.7) * A(k, 1, k), petals[(k + 2) % 5 + 1]) end
	end)
	local goods = {apples = {rgb(222, 74, 66), rgb(240, 132, 74)}, lemons = {rgb(250, 212, 82), rgb(170, 200, 90)}, plums = {rgb(142, 92, 168), rgb(222, 112, 150)}, bread = {rgb(222, 162, 96), rgb(196, 128, 74)}}
	for name, cols in goods do
		fuse("Crate_" .. name, "flat", false, HULL, function(b)
			b(V(2.6, 0.25, 2), C(0, 0.12, 0), DARK)
			for s = -1, 1, 2 do b(V(2.6, 1, 0.2), C(0, 0.6, s * 0.95), WOOD) b(V(0.2, 1, 2), C(s * 1.25, 0.6, 0), shade(WOOD, -0.08)) end
			for x = -1, 1 do for z = -1, 1 do b(name == "bread" and V(0.95, 0.5, 0.6) or V(0.66, 0.66, 0.66), C(x * 0.76, 1.05 + (x + z) % 2 * 0.16, z * 0.55) * A(x + 0.4, z * 1.7 + x, 0.6), shade(cols[(x + z) % 2 + 1], (x * z) * 0.06)) end end
		end)
	end
	fuse("Crate_fish", "flat", false, HULL, function(b)
		b(V(2.8, 0.7, 2.1), C(0, 0.35, 0), rgb(96, 140, 166))
		b(V(2.5, 0.2, 1.8), C(0, 0.72, 0), rgb(226, 240, 248))
		for k = -1, 1 do b(V(0.5, 0.35, 1.3), C(k * 0.8, 0.95, 0) * A(0, k * 0.2, 0), shade(rgb(130, 176, 200), k * 0.14)) b(V(0.6, 0.12, 0.4), C(k * 0.8, 0.98, 0.85) * A(0, k * 0.2, 0), rgb(92, 134, 164)) end
	end)
	fuse("Crate", "planks", false, HULL, function(b)
		b(V(2.8, 2.8, 2.8), C(0, 1.4, 0), WOOD)
		for x = -1, 1, 2 do for z = -1, 1, 2 do b(V(0.45, 3, 0.45), C(x * 1.3, 1.5, z * 1.3), DARK) end end
	end)
	fuse("Rail", "flat", false, BOX, function(b) -- 10 studs along X
		for k = -2, 2 do b(V(0.3, 3.2, 0.3), C(k * 2.5, 1.6, 0), IRON) end
		b(V(10.1, 0.3, 0.45), C(0, 3.2, 0), IRON)
		b(V(10, 0.16, 0.16), C(0, 1.2, 0), IRON)
		for k = -7, 7 do if k % 4 ~= 0 then b(V(0.14, 2.2, 0.14), C(k * 0.66, 2.1, 0), IRON) end end
	end)
	fuse("Bollard", "flat", false, HULL, function(b)
		b(V(1.2, 1.7, 1.2), C(0, 0.85, 0), IRON)
		b(V(1.7, 0.6, 1.7), C(0, 1.9, 0), IRON)
	end)
	fuse("Table", "flat", false, HULL, function(b)
		b(V(0.4, 2.4, 0.4), C(0, 1.2, 0), IRON)
		for k = 0, 1 do b(V(2.6, 0.25, 2.6), C(0, 2.5 + k * 0.004, 0) * A(0, k * PI / 4, 0), CREAM) end
		for s = -1, 1, 2 do
			b(V(1.3, 0.22, 1.3), C(s * 2.6, 1.5, 0), K.PAINT.red)
			b(V(0.2, 1.7, 1.3), C(s * 3.2, 2.3, 0), K.PAINT.red)
			b(V(0.3, 1.5, 0.3), C(s * 2.6, 0.75, 0), IRON)
		end
		b(V(0.4, 0.5, 0.4), C(0.5, 2.85, 0.3), rgb(250, 250, 250))
	end)
	fuse("Bridge", "brick", false, FINE, function(b) -- spans 18 studs along Z, walk along Z
		local stone, pale = rgb(168, 164, 162), rgb(212, 204, 190)
		local function y(z) return 3.2 * cos(z / 18 * PI) end
		for k = 0, 8 do
			local z0, z1 = -9 + k * 2, -7 + k * 2
			local p, q = V(0, y(z0), z0), V(0, y(z1), z1)
			local cf, len = CFrame.lookAt((p + q) / 2, q), (q - p).Magnitude + 0.25
			b(V(11, 1.5, len), cf * C(0, -0.75, 0), shade(stone, (k % 2) * 0.05))
			for s = -1, 1, 2 do
				b(V(0.9, 2.4, len), cf * C(s * 5.4, 1.1, 0), shade(stone, -0.06 + (k % 2) * 0.05))
				b(V(1.3, 0.45, len), cf * C(s * 5.4, 2.5, 0), pale)
			end
		end
	end)
	fuse("Rowboat", "planks", false, HULL, function(b, f)
		local rows = {{3.6, 1.35, 1.0}, {1.5, 1.8, 1.0}, {-1.5, 1.6, 1.1}, {-3.6, 0.8, 1.4}, {-4.4, 0.12, 1.7}}
		local function pts(r) return {V(-r[2], r[3], r[1]), V(-r[2] * 0.7, -0.2, r[1]), V(r[2] * 0.7, -0.2, r[1]), V(r[2], r[3], r[1])} end
		for i = 1, #rows - 1 do
			local a, c = pts(rows[i]), pts(rows[i + 1])
			for j = 1, 3 do
				local out = (a[j] + c[j + 1]) / 2 - V(0, 1, (rows[i][1] + rows[i + 1][1]) / 2)
				S.tri(f, "b", a[j], a[j + 1], c[j + 1], 0.22, out, j == 2 and rgb(120, 86, 62) or rgb(214, 96, 80), "planks")
				S.tri(f, "b", a[j], c[j + 1], c[j], 0.22, out, j == 2 and rgb(120, 86, 62) or rgb(214, 96, 80), "planks")
			end
		end
		b(V(2.7, 1.2, 0.24), C(0, 0.45, 3.6), rgb(196, 82, 70))
		for _, z in {1.9, -1.4} do b(V(3.1, 0.2, 0.9), C(0, 0.75, z), WOOD) end
	end)
	fuse("MillWheel", "planks", false, HULL, function(b) -- turns around Z
		for k = 0, 9 do
			local r = A(0, 0, k / 10 * PI * 2)
			for s = -1, 1, 2 do b(V(4.6, 0.7, 0.5), r * C(0, 6.6, s * 1.7), DARK) end
			b(V(0.4, 2.6, 4), r * C(0, 6.6, 0), WOOD)
			b(V(0.45, 6.4, 0.45), r * C(0, 3.3, (k % 2) * 2.6 - 1.3), DARK)
		end
		b(V(1.8, 1.8, 5), C(0, 0, 0), DARK)
	end)
	fuse("ClockFace", "flat", false, nil, function(b, f) -- blue = rain, yellow = sunny
		local n = 12
		for k = 0, n - 1 do
			local a0, a1 = -k / n * PI * 2 + PI / 2, -(k + 1) / n * PI * 2 + PI / 2
			local col = k == n - 1 and rgb(255, 210, 90) or shade(rgb(96, 164, 214), (k % 2) * 0.12 - 0.03)
			S.tri(f, "b", V(0, 0, 0), V(-cos(a0) * 5, sin(a0) * 5, 0), V(-cos(a1) * 5, sin(a1) * 5, 0), 0.4, V(0, 0, -1), col, "flat")
			b(V(2.75, 0.7, 0.9), A(0, 0, (k + 0.5) / n * PI * 2) * C(0, 5, 0), rgb(240, 200, 110))
			b(V(0.24, 0.9, 0.3), A(0, 0, k / n * PI * 2) * C(0, 4.1, -0.1), CREAM)
		end
	end)
end

---------------------------------------------------------------- hanging picture signs: the wall is at z = 0, the sign sticks out into the street
local function signs()
	local bread, sea = rgb(224, 168, 100), rgb(110, 176, 206)
	local function sign(name, board, draw)
		fuse("Sign_" .. name, "flat", false, nil, function(b)
			b(V(0.22, 0.22, 4.2), C(0, 2.5, -2.1), IRON)
			b(V(0.18, 0.18, 2.4), C(0, 1.75, -0.9) * A(rad(-48), 0, 0), IRON)
			b(V(0.3, 1.8, 0.3), C(0, 1.9, -0.12), IRON)
			for s = -1, 1, 2 do b(V(0.1, 0.7, 0.1), C(0, 2.1, -2.4 + s * 0.8), IRON) end
			for k = 0, 5 do -- a round board with a rim
				b(V(0.42, 3.5, 0.95), C(0, 0.1, -2.4) * A(k * PI / 6, 0, 0), CREAM)
				b(V(0.54, 3, 0.82), C(0, 0.1, -2.4) * A(k * PI / 6, 0, 0), board)
			end
			draw(function(u, v, w, h, color, turn, t) -- u: out into the street, v: up
				for s = -1, 1, 2 do b(V(0.2 + (t or 0), h, w), C(s * 0.3, 0.1 + v, -2.4 - u) * A(rad(turn or 0), 0, 0), color) end
			end)
		end)
	end
	local P = K.PAINT
	sign("umbrella", P.navy, function(q)
		q(0, 0.15, 2.3, 0.42, P.red) q(0, 0.5, 1.8, 0.4, CREAM) q(0, 0.82, 1.1, 0.34, P.red) q(0, 1.1, 0.24, 0.3, P.gold)
		q(0, -0.45, 0.16, 1.1, WOOD) q(0.2, -0.95, 0.5, 0.17, WOOD) q(0.4, -0.82, 0.16, 0.3, WOOD)
	end)
	sign("loaf", P.green, function(q)
		q(0, -0.25, 2.1, 0.9, bread) q(0, 0.25, 1.8, 0.5, shade(bread, 0.08)) q(0, 0.55, 1.2, 0.3, shade(bread, 0.14))
		for k = -1, 1 do q(k * 0.55, 0.2, 0.16, 0.7, shade(bread, -0.25), 24, 0.06) end
	end)
	sign("fish", P.white, function(q)
		q(0.1, 0, 1.5, 0.75, sea) q(0.1, 0, 1, 1.05, sea) q(-0.95, 0, 0.6, 0.6, shade(sea, -0.2), 45) q(0.1, 0.55, 0.6, 0.3, shade(sea, -0.2))
		q(0.55, 0.15, 0.2, 0.2, INKY, 0, 0.08) q(0.25, -0.05, 0.14, 0.6, shade(sea, -0.14), 0, 0.06)
	end)
	sign("anchor", P.red, function(q)
		q(0, -0.05, 0.26, 1.9, CREAM) q(0, 0.65, 1.1, 0.24, CREAM) q(-0.55, -0.7, 0.95, 0.26, CREAM, -34) q(0.55, -0.7, 0.95, 0.26, CREAM, 34)
		for k = 0, 2 do q(0, 1.05, 0.5, 0.5, CREAM, k * 30) end q(0, 1.05, 0.22, 0.22, P.red, 45, 0.08)
	end)
	sign("sock", P.gold, function(q)
		q(0.2, 0.35, 0.8, 1.3, P.teal) q(-0.2, -0.45, 1.6, 0.65, P.teal) q(0.2, 0.95, 0.96, 0.34, CREAM, 0, 0.06) q(-0.85, -0.45, 0.4, 0.6, CREAM, 0, 0.06) q(0.2, 0.4, 0.84, 0.2, CREAM, 0, 0.05)
	end)
	sign("letter", rgb(126, 98, 178), function(q)
		q(0, 0, 2.2, 1.45, CREAM) q(-0.5, 0.28, 1.25, 0.14, rgb(170, 160, 150), 30, 0.05) q(0.5, 0.28, 1.25, 0.14, rgb(170, 160, 150), -30, 0.05) q(0, -0.02, 0.42, 0.42, P.red, 45, 0.1)
	end)
	sign("book", P.green, function(q)
		q(-0.55, 0, 1.05, 1.5, P.red) q(0.55, 0, 1.05, 1.5, P.red) q(-0.52, 0.04, 0.85, 1.25, CREAM, 0, 0.08) q(0.52, 0.04, 0.85, 1.25, CREAM, 0, 0.08) q(0, 0, 0.16, 1.5, shade(P.red, -0.3), 0, 0.12)
		for k = -1, 1 do q(-0.52, k * 0.32, 0.55, 0.1, rgb(170, 160, 150), 0, 0.12) q(0.52, k * 0.32, 0.55, 0.1, rgb(170, 160, 150), 0, 0.12) end
	end)
	sign("clock", P.navy, function(q)
		for k = 0, 2 do q(0, 0, 1.9, 1.9 * 0.55, P.gold, k * 60) end
		for k = 0, 2 do q(0, 0, 1.55, 1.55 * 0.55, CREAM, k * 60, 0.05) end
		q(0, 0.3, 0.16, 0.75, INKY, 0, 0.1) q(-0.22, 0, 0.55, 0.16, INKY, 0, 0.1) q(0, 0, 0.26, 0.26, P.red, 0, 0.14)
	end)
	sign("soup", P.red, function(q)
		q(0, -0.35, 2, 0.6, CREAM) q(0, -0.72, 1.3, 0.35, shade(CREAM, -0.08)) q(0, 0, 1.7, 0.18, P.gold, 0, 0.05)
		for k = -1, 1 do q(k * 0.5, 0.6 + (k % 2) * 0.12, 0.16, 0.6, CREAM, k * 12) end
	end)
	sign("thread", P.teal, function(q)
		q(0, 0.75, 1.3, 0.32, WOOD) q(0, -0.75, 1.3, 0.32, WOOD) q(0, 0, 0.95, 1.2, P.red)
		for k = -1, 1 do q(0, k * 0.36, 1, 0.1, shade(P.red, -0.25), 6, 0.06) end q(0.95, 0, 0.12, 1.7, rgb(214, 220, 228), 12)
	end)
	sign("lantern", rgb(150, 92, 74), function(q)
		q(0, -0.05, 0.95, 1.15, LIT) q(0, 0.65, 1.3, 0.26, IRON) q(0, -0.72, 1.3, 0.26, IRON) q(0, 0.88, 0.7, 0.24, IRON)
		for k = -1, 1 do q(k * 0.44, -0.05, 0.12, 1.2, IRON, 0, 0.08) end
	end)
	sign("crate", P.green, function(q)
		q(0, -0.05, 1.7, 1.5, WOOD) q(0, 0.6, 1.8, 0.24, shade(WOOD, 0.2), 0, 0.06) q(0, -0.7, 1.8, 0.24, shade(WOOD, 0.2), 0, 0.06) q(0, -0.05, 1.9, 0.2, shade(WOOD, 0.2), 36, 0.05)
	end)
	sign("cup", P.teal, function(q)
		q(0.1, -0.2, 1.3, 1.05, CREAM) q(-0.75, -0.15, 0.5, 0.62, CREAM) q(-0.72, -0.15, 0.26, 0.34, P.teal, 0, 0.05) q(0.1, -0.85, 1.8, 0.2, CREAM) q(0.1, 0.24, 1.1, 0.16, rgb(150, 96, 62), 0, 0.05)
		for k = 0, 1 do q(-0.1 + k * 0.45, 0.75, 0.14, 0.5, CREAM, 10) end
	end)
	sign("wheel", P.navy, function(q)
		for k = 0, 7 do
			local a = k / 8 * PI * 2
			q(cos(a) * 0.95, sin(a) * 0.95, 0.24, 0.8, WOOD, -k * 45)
			if k < 4 then q(0, 0, 0.16, 2.7, shade(WOOD, 0.2), k * 45, -0.05) end
		end
		q(0, 0, 0.5, 0.5, P.gold, 45, 0.06)
	end)
end

function K.all()
	store = SS:FindFirstChild("TownKit") or Instance.new("Folder")
	store.Name, store.Parent = "TownKit", SS
	local log = {}
	for name, fn in {windows = windows, roofs = roofs, cloth = cloth, street = street, signs = signs} do
		local ok, why = pcall(fn)
		table.insert(log, name .. (ok and " ok" or " FAILED " .. tostring(why)))
		task.wait()
	end
	table.insert(log, #store:GetChildren() .. " pieces")
	return table.concat(log, "\n")
end
return K
