-- Build tool: the other worlds behind the water, and the barrels, wells and falls that take you there.
-- O.all() makes everything, O.sky() / O.bath() / O.glow() / O.ways() only that piece. They stand far away, high above an empty bit of sea.
-- What the game looks for: "Way" (a way out or in: To, Kind, R), "Lift" (air that carries you up: R, Top), "ChestSpot" (Worth), and Rise / Bubble / Fly / LiftRing / Curtain (they move).
local SS = game:GetService("ServerStorage")
local S = require(SS.WorldShapes:Clone())
local W = require(SS.WorldDef:Clone())
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, sin, cos, PI = math.rad, math.sin, math.cos, math.pi
local block, shape, put, shade = S.block, S.shape, S.put, S.LP.shade
local O = {}
local Town
local function piece(f, name, cf, o) Town = Town or require(SS.WorldTown:Clone()) return Town.piece(f, nil, name, cf, o) end
local WHITE, WATER = rgb(248, 250, 252), rgb(98, 196, 226)

---------------------------------------------------------------- helpers
local work
-- one solid piece out of rings, made around 0,0,0 and then moved into place
local function solid(f, name, rings, color, mat, cf, fidelity, low, high)
	local parts = S.loft(work, name, rings, 1.2, color, mat, low, high)
	local u = S.merge(parts, name, fidelity or Enum.CollisionFidelity.PreciseConvexDecomposition)
	u.CFrame = cf * u.CFrame
	u.Parent = f
	return u
end
local function ball(f, name, d, at, color, clear, hard)
	local p = block(f, name, V(d, d, d), C(at), color, clear and "glass" or "flat", hard == true)
	p.Shape = Enum.PartType.Ball
	p.Transparency, p.CastShadow = clear or 0, not clear
	return p
end
local function glow(p, color, range, power)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, power or 1, p
	return p
end
local function ghost(f, name, size, cf, info) -- nobody sees it, the game reads it
	local p = block(f, name, size, cf, WATER, "flat", false)
	p.Transparency, p.CanQuery, p.CanTouch, p.CastShadow = 1, false, false, false
	for k, v in info do p:SetAttribute(k, v) end
	return p
end
-- In the game the water becomes a flat square window you can look through (DISC in PuddleOther). This edge hides its corners
local function edge(m, cf, n, from, to, high, color, mat, solid)
	for k = 1, n do block(m, "Edge", V(2 * to * math.tan(PI / n), high + k % 2 * 0.04, to - from), cf * A(0, k / n * PI * 2, 0) * C(0, 0, -(from + to) / 2), shade(color, (k % 3 - 1) * 0.04), mat, solid == true) end
end
local function disc(f, r, cf, color) -- a round sheet of water
	local p = block(f, "WaterDisc", V(0.12, r * 2, r * 2), cf * A(0, 0, PI / 2), color or WATER, "glass", false)
	p.Shape = Enum.PartType.Cylinder
	p.Transparency, p.CastShadow, p.CanQuery = 0.25, false, false
	return p
end
local function world(key, title, note, center, info)
	local all = workspace:FindFirstChild("Worlds") or Instance.new("Folder")
	all.Name, all.Parent = "Worlds", workspace
	if all:FindFirstChild(key) then all[key]:Destroy() end
	local f = Instance.new("Folder")
	f.Name = key
	f:SetAttribute("Title", title) f:SetAttribute("Note", note) f:SetAttribute("Center", center)
	for k, v in info do f:SetAttribute(k, v) end
	f.Parent = all
	return f
end
local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Include
local function count(f) local n = 0 for _, d in f:GetDescendants() do if d:IsA("BasePart") then n += 1 end end return n end
local function open() work = Instance.new("Folder") work.Name, work.Parent = "OtherWork", workspace end
local function shut() work:Destroy() end

---------------------------------------------------------------- the sky: what you fall into when you touch the sea
-- islands: x, height, z, radius
local SKY = {{0, 0, 0, 48}, {122, 26, -44, 28}, {-112, 44, -72, 30}, {-152, -16, 62, 26}, {72, -28, 142, 30}, {192, 58, 88, 24}, {-30, 72, -192, 32}, {212, -10, -142, 28}, {-236, 28, -34, 22}, {-72, 60, 190, 26}}
local STONES = {{80, 13, 26, 8}, {-80, 21, -22, 9}, {8, 36, -118, 9}, {-96, 22, 128, 8}, {142, 42, 26, 8}, {-176, 12, 4, 8}, {166, 8, -92, 8}, {0, 14, 96, 9}}
local PETAL = {rgb(246, 156, 180), rgb(252, 190, 150), rgb(238, 132, 160), rgb(250, 214, 164)}
local function skyIsland(f, rng, at, r, main)
	local n, bump = r > 20 and 12 or 8, {}
	for i = 1, n do bump[i] = rng:NextNumber(0.86, 1.1) end
	local function ring(k, y) local t = {} for i = 1, n do local a = i / n * PI * 2 t[i] = V(cos(a) * r * k * bump[i], y, sin(a) * r * k * bump[i]) end return t end
	local rock = rgb(126, 108, 156)
	solid(f, "Rock", {{V(r * 0.06, -r * 1.05, 0)}, ring(0.36, -r * 0.66), ring(0.74, -r * 0.3), ring(1.01, -2.4), ring(1, -0.2)}, function(k) return shade(rock, k * 0.05 - 0.16 + rng:NextNumber(-0.05, 0.05)) end, "rock", C(at), Enum.CollisionFidelity.Hull, false, true)
	local flat = main and 0.3 or 0.8
	local cap = solid(f, "Ground", {ring(1.03, -1.2), ring(1.02, 0), ring(0.72, flat), ring(0.4, flat * 1.5), {V(0, flat * 1.7, 0)}}, function() return shade(rgb(124, 192, 172), rng:NextNumber(-0.09, 0.06)) end, "grass", C(at), nil, true)
	cast.FilterDescendantsInstances = {cap}
	return function(x, z) -- a spot on top
		local hit = workspace:Raycast(at + V(x, 12, z), V(0, -24, 0), cast)
		return hit and hit.Position or at + V(x, 0.5, z)
	end
end
function O.sky()
	open()
	local at = V(0, 3000, -6000)
	local f = world("Sky", "The Skyfall", "Your umbrella carries you. Point it at the flying fish", at, {Drop = at + V(6, 196, 30), Bottom = 2862, Air = true, DenMin = at + V(-200, -34, -190), DenMax = at + V(200, 92, 190)})
	local rng = Random.new(404)
	local blooms = {"pink", "orange", "yellow", "purple", "red", "teal"}
	for n, i in SKY do
		local c, r, main = at + V(i[1], i[2], i[3]), i[4], n == 1
		local on = skyIsland(f, rng, c, r, main)
		local used = main and {{0, 0, 17}} or {}
		local function place(gap, fn)
			for _ = 1, 24 do
				local a, d = rng:NextNumber(0, 6.28), math.sqrt(rng:NextNumber(0.02, 0.72)) * r
				local x, z = cos(a) * d, sin(a) * d
				local ok = true
				for _, u in used do if (V(u[1], 0, u[2]) - V(x, 0, z)).Magnitude < u[3] + gap then ok = false end end
				if ok then table.insert(used, {x, z, gap}) fn(C(on(x, z) - V(0, 0.2, 0)) * A(0, rng:NextNumber(0, 6.28), 0)) return end
			end
		end
		local function pink(p) if p.Name == "Leaf" then S.style(p, "leaf", shade(PETAL[rng:NextInteger(1, 4)], rng:NextNumber(-0.06, 0.04))) end end
		for _ = 1, main and 5 or 2 do place(6, function(cf) put(f, "Tree" .. rng:NextInteger(1, 3), cf, rng:NextNumber(0.75, 1.15), pink) end) end
		for k = 1, main and 3 or 1 do -- umbrellas grow here like flowers
			place(5, function(cf)
				local h = rng:NextNumber(9, 17)
				block(f, "Stem", V(0.7, h, 0.7), cf * C(0, h / 2, 0), rgb(116, 148, 126), "bark")
				piece(f, "Brolly_" .. blooms[(n + k) % 6 + 1], cf * C(0, h, 0) * A(rad(rng:NextNumber(-7, 7)), 0, rad(rng:NextNumber(-7, 7))), {s = rng:NextNumber(1.5, 2.6), top = true})
			end)
		end
		for _ = 1, math.floor(r / 4) do place(1.6, function(cf) put(f, ({"Tuft1", "Tuft2", "Flower1", "Flower2", "Flower3", "Bush"})[rng:NextInteger(1, 6)], cf, rng:NextNumber(0.9, 1.5), pink) end) end
		for _ = 1, 2 do place(3, function(cf) put(f, "Rock" .. rng:NextInteger(1, 3), cf, rng:NextNumber(0.35, 0.7), function(p) S.style(p, "rock", rgb(146, 130, 176)) end) end) end
		if not main then -- a column of rising air beside it, on the side that faces the middle
			local way = (at - c) * V(1, 0, 1)
			local p = c + way.Unit * (r + 11)
			ghost(f, "Lift", V(4, 4, 4), C(p.X, c.Y - 62, p.Z), {R = 9, Top = c.Y + 26})
			for k = 1, 5 do
				local q = shape(f, "Hex", V(13, 0.35, 13), C(p.X, c.Y - 62 + k * 16, p.Z), rgb(255, 246, 226), "neon", "LiftRing", false)
				q.Transparency, q.CastShadow, q.CanQuery = 0.75, false, false
				q:SetAttribute("Low", c.Y - 62) q:SetAttribute("Top", c.Y + 24)
			end
		end
		if n == 7 or n == 6 or n == 4 then ghost(f, "ChestSpot", V(1, 1, 1), C(on(r * 0.35, r * 0.2)), {Worth = n == 6 and 60 or 40}) end
		task.wait()
	end
	for _, i in STONES do
		local on = skyIsland(f, rng, at + V(i[1], i[2], i[3]), i[4])
		put(f, "Tuft1", C(on(2, 1)), 1.3)
	end
	-- the pond in the middle takes you home
	for k = 1, 13 do
		local a = k / 13 * PI * 2
		shape(f, "Boulder", V(3.4, 1.9, 2.6), C(at + V(cos(a) * 8.7, 0.6, sin(a) * 8.7)) * A(0, -a, 0), shade(rgb(196, 180, 214), rng:NextNumber(-0.08, 0.05)), "rock", "Stone")
	end
	edge(f, C(at + V(0, 0.75, 0)), 16, 6.9, 10.4, 1.1, rgb(196, 180, 214), "rock", true)
	disc(f, 8, C(at + V(0, 1.05, 0)))
	ghost(f, "Way", V(16, 4, 16), C(at + V(0, 1.1, 0)), {To = "Home", Kind = "pond", R = 7.2})
	-- the sea hangs overhead: boats and weeds stick out of it, upside down, and it leaks
	workspace.Terrain:FillBlock(C(at.X, 3246, at.Z), V(1100, 8, 1100), Enum.Material.Water)
	for k = 1, 8 do
		local a, d = k * 2.1, 60 + k * 21
		local cf = C(at.X + cos(a) * d, 3241.6, at.Z + sin(a) * d) * A(0, a, PI)
		if k % 2 == 0 then piece(f, "Rowboat", cf, {s = 1.6}) else for j = 1, 4 do put(f, "SeaKelp" .. j % 2 + 1, cf * C(rng:NextNumber(-9, 9), 0, rng:NextNumber(-9, 9)), rng:NextNumber(0.8, 1.5)) end end
	end
	for _, i in {{2, 9, 6}, {7, -8, 8}} do -- two long threads of water falling down onto an island
		local s = SKY[i[1]]
		local p = at + V(s[1] + i[2], s[2], s[3] + i[3])
		local h = 3242 - p.Y
		for k = -1, 1 do
			local w = block(f, "Curtain", V(2.6, h, 0.5), C(p + V(k * 2.1, h / 2, math.abs(k) * -0.5)), k == 0 and rgb(214, 240, 250) or rgb(150, 212, 236), "glass", false)
			w.Transparency, w.CastShadow = 0.35, false
		end
		for k = 1, 9 do shape(f, "Boulder", V(3, 1.6, 2.4), C(p + V(cos(k * 0.7) * 5, 0.9, sin(k * 0.7) * 5)) * A(0, -k * 0.7, 0), rgb(176, 160, 200), "rock", "Stone") end
		disc(f, 4.6, C(p + V(0, 1.2, 0)))
		ghost(f, "Way", V(7, 12, 4), C(p + V(0, 6, 0)), {To = "Glow", Kind = "fall", R = 4})
	end
	-- clouds, most of them underneath
	for k = 1, 64 do
		local a, d = rng:NextNumber(0, 6.28), math.sqrt(rng:NextNumber(0.01, 1)) * 440
		local low = k <= 48
		local c = C(at.X + cos(a) * d, low and rng:NextNumber(2872, 2906) or rng:NextNumber(3040, 3160), at.Z + sin(a) * d) * A(0, rng:NextNumber(0, 3), 0)
		for j = 1, low and 3 or 4 do
			local p = block(f, "Cloud", V(rng:NextNumber(34, 74), rng:NextNumber(10, 20), rng:NextNumber(26, 48)) * (low and 1 or 0.6), c * C((j - 2) * 26, rng:NextNumber(-4, 6), rng:NextNumber(-12, 12)) * A(0, rng:NextNumber(-0.4, 0.4), 0), rgb(255, 236, 224):Lerp(rgb(244, 206, 214), rng:NextNumber()), "flat", false)
			p.CastShadow, p.CanQuery = false, false
		end
	end
	shut()
	return "Skyfall: " .. count(f) .. " parts"
end

---------------------------------------------------------------- the bath: barrels, wells, buckets and your fish tank. You come out tiny
function O.bath()
	open()
	local at = V(3000, 3000, -6000)
	local X, Z, DEEP = 150, 92, 74 -- half length, half width, depth
	local f = world("Bath", "The Big Bath", "You're tiny! The way home is down the drain", at, {Drop = at + V(6, 58, -28), Bottom = 2880, Level = at.Y, DenMin = at + V(-X + 14, -DEEP + 6, -Z + 12), DenMax = at + V(X - 14, -7, Z - 12)})
	local rng = Random.new(808)
	local TUB, TILE = rgb(240, 244, 248), rgb(164, 214, 214)
	local function b(name, size, x, y, z, color, mat, hard, turn) return block(f, name, size, C(at + V(x, y, z)) * (turn or C()), color, mat, hard) end
	-- the tub
	local high = DEEP + 24
	for s = -1, 1, 2 do
		b("Tub", V(X * 2 + 16, high, 12), 0, 24 - high / 2, s * (Z + 6), TUB)
		b("Tub", V(12, high, Z * 2 + 16), s * (X + 6), 24 - high / 2, 0, TUB)
		b("Tub", V(X * 2 + 44, 7, 24), 0, 26, s * (Z + 10), shade(TUB, 0.03))
		b("Tub", V(24, 7, Z * 2 + 44), s * (X + 10), 26, 0, shade(TUB, 0.03))
		for t = -1, 1, 2 do b("Tub", V(46, high, 14), s * (X - 6), 24 - high / 2, t * (Z - 6), shade(TUB, -0.03), "flat", true, A(0, s * t * PI / 4, 0)) end
	end
	b("Tub", V(X * 2 + 24, 8, Z * 2 + 24), 0, -DEEP - 4, 0, shade(TUB, -0.05))
	for k = 1, 26 do -- rubber dots on the bottom
		local p = shape(f, "Hex", V(13, 1, 13), C(at + V(-118 + (k - 1) % 9 * 26, -DEEP + 0.4, -50 + (k - 1) // 9 * 42)) * A(0, k, 0), ({rgb(250, 196, 120), rgb(248, 150, 160), rgb(130, 206, 196)})[k % 3 + 1], "flat", "Dot")
		p.CanQuery = true
	end
	workspace.Terrain:FillBlock(C(at + V(0, -DEEP / 2, 0)), V(X * 2, DEEP, Z * 2), Enum.Material.Water)
	-- the bathroom around it, big square tiles
	local RX, RZ, UP = 330, 260, 210
	for s = -1, 1, 2 do
		b("Tiles", V(RX * 2, UP + 130, 6), 0, (UP - 130) / 2, s * RZ, TILE)
		b("Tiles", V(6, UP + 130, RZ * 2), s * RX, (UP - 130) / 2, 0, shade(TILE, -0.05))
		for k = -7, 7 do b("Joint", V(1.6, UP + 130, 1), k * 44, (UP - 130) / 2, s * (RZ - 3.4), rgb(232, 244, 242), "flat", false) end
		for k = -5, 5 do b("Joint", V(1, UP + 130, 1.6), s * (RX - 3.4), (UP - 130) / 2, k * 44, rgb(232, 244, 242), "flat", false) end
		for k = 0, 7 do
			b("Joint", V(RX * 2, 1.6, 1), 0, -110 + k * 44, s * (RZ - 3.4), rgb(232, 244, 242), "flat", false)
			b("Joint", V(1, 1.6, RZ * 2), s * (RX - 3.4), -110 + k * 44, 0, rgb(232, 244, 242), "flat", false)
		end
	end
	b("Tiles", V(RX * 2, 6, RZ * 2), 0, UP, 0, rgb(238, 240, 236))
	b("Tiles", V(RX * 2, 6, RZ * 2), 0, -130, 0, rgb(226, 180, 150), "planks")
	for k, i in {{0, 0, 150}, {-90, 30, 90}, {100, -10, 90}} do -- round windows full of daylight
		local p = shape(f, "Hex", V(i[3] * 0.78, 5, i[3] * 0.78), C(at + V(i[1] * 1.6, 128 + i[2] * 0.6, -RZ + 5)) * A(PI / 2, 0, 0), rgb(255, 246, 222), "neon", "Window", false)
		shape(f, "Hex", V(i[3] * 0.9, 4, i[3] * 0.9), p.CFrame * C(0, -1, 0), WHITE, "flat", "Frame", false)
		glow(p, rgb(255, 240, 210), 60, 1)
	end
	-- the duck
	local function oval(n, w, l, y, z, tilt) local t = {} for i = 1, n do local a = i / n * PI * 2 t[i] = V(cos(a) * w, y + sin(a) * (tilt or 0), z + sin(a) * l) end return t end
	local duck = C(at + V(-52, 0, -14)) * A(0, rad(-38), 0)
	local YELLOW = rgb(252, 208, 66)
	local function yellow() return shade(YELLOW, rng:NextNumber(-0.05, 0.03)) end
	solid(f, "Duck", {oval(12, 9, 14, -8, 0), oval(12, 17, 25, -3, 0), oval(12, 19, 28, 5, 1), oval(12, 15, 23, 13, 1), oval(12, 8, 13, 18, 0)}, yellow, "flat", duck, nil, true, true)
	solid(f, "Duck", {oval(8, 1, 3, 20, 33), oval(8, 4, 6, 12, 28), oval(8, 7, 8, 6, 21)}, yellow, "flat", duck, Enum.CollisionFidelity.Hull, true, true)
	solid(f, "Duck", {oval(10, 7, 7, 15, -13), oval(10, 11.4, 11.4, 21, -14), oval(10, 12.4, 12.4, 28, -14), oval(10, 9, 9, 35, -14), oval(10, 3, 3, 38.6, -14)}, yellow, "flat", duck, Enum.CollisionFidelity.Hull, true, true)
	for s = -1, 1, 2 do
		solid(f, "Duck", {oval(8, 2, 6, 5, 6), oval(8, 3, 11, 9, 5), oval(8, 1.4, 7, 15, 8)}, yellow, "flat", duck * C(s * 18.6, 0, 0), Enum.CollisionFidelity.Hull, true, true)
		ball(f, "Eye", 4.2, (duck * C(s * 6.6, 30.5, -23.6)).Position, rgb(40, 44, 56))
		ball(f, "Eye", 1.4, (duck * C(s * 6.9, 31.6, -25.6)).Position, WHITE)
	end
	solid(f, "Beak", {{V(0, 25, -36)}, oval(6, 6.6, 0.4, 25.8, -31, 2), oval(6, 6, 0.4, 26.4, -24, 3)}, rgb(244, 130, 58), "flat", duck, Enum.CollisionFidelity.Hull, true, true)
	-- soap, sponge, a wooden boat: things to stand on
	local soap = C(at + V(58, 1.4, 44)) * A(0, rad(24), rad(2))
	block(f, "Soap", V(46, 11, 26), soap, rgb(246, 160, 186), "flat")
	block(f, "Soap", V(42, 13, 22), soap, rgb(250, 176, 198), "flat")
	for k = -1, 1 do block(f, "Soap", V(28 - math.abs(k) * 8, 0.8, 1.6), soap * C(0, 6.7, k * 5), rgb(228, 132, 164), "flat") end
	local sponge = C(at + V(64, 1.2, -48)) * A(0, rad(-16), rad(-2))
	block(f, "Sponge", V(44, 15, 28), sponge, rgb(248, 206, 96), "flat")
	for k = 1, 26 do local p = block(f, "Hole", V(1, 0.2, 1) * rng:NextNumber(1.6, 4), sponge * C(rng:NextNumber(-19, 19), 7.55, rng:NextNumber(-11, 11)) * A(0, k, 0), rgb(222, 168, 62), "flat", false) p.CastShadow = false end
	block(f, "Sponge", V(44, 5, 28), sponge * C(0, -9.6, 0), rgb(110, 176, 120), "flat")
	piece(f, "Rowboat", C(at + V(-6, 0.4, 62)) * A(0, rad(70), 0), {s = 3.4, solid = true})
	for _, i in {{-112, 58, 8}, {-104, -62, 9}, {14, -66, 7}, {116, 20, 9}, {-8, 18, 6}, {24, 8, 5}} do -- foam
		for k = 1, i[3] do
			local d = rng:NextNumber(9, 17)
			ball(f, "Foam", d, at + V(i[1] + rng:NextNumber(-13, 13), rng:NextNumber(-2, 2), i[2] + rng:NextNumber(-11, 11)), shade(WHITE, rng:NextNumber(-0.04, 0)), nil, true)
		end
	end
	-- on the edge: bottles, a cup with a toothbrush
	for k, i in {{-96, 84, rgb(108, 178, 214), rgb(250, 240, 210)}, {-62, 66, rgb(238, 128, 118), WHITE}, {96, 96, rgb(150, 130, 206), rgb(252, 214, 120)}, {126, 58, rgb(112, 190, 150), WHITE}} do
		local cf = C(at + V(i[1], 29.5, -Z - 13)) * A(0, k, 0)
		shape(f, "Hex", V(22, i[2], 22), cf * C(0, i[2] / 2, 0), i[3], "flat", "Bottle")
		shape(f, "Taper", V(22, 9, 22), cf * C(0, i[2] + 4.5, 0), i[3], "flat", "Bottle")
		shape(f, "Hex", V(11, 12, 11), cf * C(0, i[2] + 14, 0), i[4], "flat", "Bottle")
		shape(f, "Hex", V(22.6, i[2] * 0.42, 22.6), cf * C(0, i[2] * 0.5, 0), i[4], "flat", "Label")
	end
	local cup = C(at + V(20, 29.5, Z + 13))
	shape(f, "Taper", V(30, 34, 30), cup * C(0, 17, 0) * A(PI, 0, 0), rgb(126, 200, 214), "flat", "Cup")
	block(f, "Brush", V(4, 96, 5), cup * C(4, 56, 0) * A(0, 0, rad(-13)), rgb(244, 120, 120), "flat")
	block(f, "Brush", V(7, 20, 6), cup * C(14, 98, 0) * A(0, 0, rad(-13)), WHITE, "flat")
	-- the tap: its water leads on to the canyon
	local metal = rgb(214, 180, 104)
	shape(f, "Hex", V(24, 70, 24), C(at + V(-X - 24, 64, 0)) * A(0, 0, 0), metal, "flat", "Tap")
	shape(f, "Hex", V(20, 52, 20), C(at + V(-X - 2, 92, 0)) * A(0, 0, PI / 2), metal, "flat", "Tap")
	shape(f, "Hex", V(20, 22, 20), C(at + V(-X + 22, 84, 0)), metal, "flat", "Tap")
	for s = -1, 1, 2 do shape(f, "Hex", V(20, 9, 20), C(at + V(-X - 24, 70, s * 22)) * A(PI / 2, 0, 0), s < 0 and rgb(110, 170, 220) or rgb(232, 110, 104), "flat", "Tap") end
	for k = 1, 3 do
		local p = b("Curtain", V(12 - k * 2.4, 74, 12 - k * 2.4), -X + 22, 37, 0, rgb(170, 226, 246):Lerp(WHITE, k * 0.2), "glass", false, A(0, k * 0.5, 0))
		p.Transparency, p.CastShadow = 0.4, false
	end
	ghost(f, "Way", V(13, 30, 13), C(at + V(-X + 22, 14, 0)), {To = "Glow", Kind = "fall", R = 7})
	-- the drain
	local hole = at + V(104, -DEEP, 0)
	shape(f, "Hex", V(40, 2, 40), C(hole + V(0, 0.9, 0)), metal, "flat", "Drain")
	shape(f, "Hex", V(31, 2.4, 31), C(hole + V(0, 1, 0)), rgb(24, 34, 52), "flat", "Drain")
	for k = 0, 2 do block(f, "Drain", V(31, 1.2, 2.6), C(hole + V(0, 2.2, 0)) * A(0, k * PI / 3, 0), metal, "flat", false) end
	for k = 1, 4 do
		local p = shape(f, "Hex", V(30 - k * 5, 0.4, 30 - k * 5), C(hole + V(0, 3 + k * 3, 0)), rgb(214, 244, 250), "neon", "Swirl", false)
		p.Transparency, p.CastShadow, p.CanQuery = 0.8, false, false
	end
	ghost(f, "Way", V(30, 12, 30), C(hole + V(0, 6, 0)), {To = "Home", Kind = "drain", R = 14})
	glow(b("Lantern", V(2, 2, 2), 104, -DEEP + 14, 0, rgb(200, 244, 255), "neon", false), rgb(150, 230, 255), 50, 1.4)
	for k = 1, 22 do ball(f, "Chain", 2.6, hole + V(26 + k * 0.5, 2 + k * 4.6, 12 + k * 0.9), rgb(206, 212, 222)) end
	shape(f, "Taper", V(26, 9, 26), C(hole + V(24, 5.4, 12)) * A(0, 0, rad(14)), rgb(66, 74, 92), "flat", "Plug")
	-- on the bottom: giant sea toys and two chests
	for _, i in {{"Starfish", -96, -30, 9}, {"Shell", 40, 52, 11}, {"Starfish", 20, -58, 7}, {"Shell", -60, 60, 9}} do put(f, i[1], C(at + V(i[2], -DEEP + 0.6, i[3])) * A(0, i[2], 0), i[4]) end
	for _, i in {{-116, -46, 40}, {66, 62, 40}} do ghost(f, "ChestSpot", V(1, 1, 1), C(at + V(i[1], -DEEP, i[2])), {Worth = i[3]}) end
	for k = 1, 34 do -- bubbles, they climb and wobble
		local p = ball(f, "Bubble", rng:NextNumber(2, 8), at + V(rng:NextNumber(-X + 20, X - 20), rng:NextNumber(-DEEP + 6, 60), rng:NextNumber(-Z + 14, Z - 14)), rgb(206, 238, 252), 0.72)
		p.CanQuery = false
	end
	shut()
	return "Big Bath: " .. count(f) .. " parts"
end

---------------------------------------------------------------- the canyon behind every waterfall: night, and the water falls up
function O.glow()
	open()
	local at = V(-3000, 3000, -6000)
	local R, DEEP = 118, 58
	local f = world("Glow", "The Upfall", "Here the water falls up. Walk into it to go home", at, {Drop = at + V(0, 34, 58), Bottom = 2900, Level = at.Y, DenMin = at + V(-74, -DEEP + 8, -74), DenMax = at + V(74, -8, 74)})
	local rng = Random.new(1212)
	local ROCK = rgb(64, 70, 108)
	local n = 18
	local rings = {}
	for k, i in {{-64, 104}, {-34, 116}, {-4, 120}, {4, 138}, {14, 143}, {60, 141}, {112, 147}, {176, 160}} do
		rings[k] = {}
		for j = 1, n do
			local a, q = j / n * PI * 2, i[2] * (k == 3 and 1 or rng:NextNumber(0.95, 1.06))
			rings[k][j] = at + V(cos(a) * q, i[1] + (k < 3 and 0 or k > 4 and rng:NextNumber(-7, 7) or 0), sin(a) * q)
		end
	end
	for k = 1, #rings - 1 do
		for j = 1, n do -- faces look inwards
			local q = j % n + 1
			local a, b, c, d = rings[k][j], rings[k][q], rings[k + 1][j], rings[k + 1][q]
			local inward = (at - a) * V(1, 0, 1)
			if k == 3 then inward = V(0, 1, 0) end -- the shore you can walk on
			local col = shade(k == 3 and rgb(74, 100, 116) or ROCK, k * 0.05 - 0.2 + rng:NextNumber(-0.09, 0.07))
			local mat = k == 3 and "sand" or "rock"
			S.tri(f, k == 3 and "Ground" or "Rock", a, b, d, 5, inward, col, mat)
			S.tri(f, k == 3 and "Ground" or "Rock", a, d, c, 5, inward, col, mat)
		end
	end
	for j = 1, n do S.tri(f, "Ground", rings[1][j], rings[1][j % n + 1], at + V(0, -DEEP - 2, 0), 5, V(0, 1, 0), shade(rgb(62, 74, 112), rng:NextNumber(-0.1, 0.08)), "sand") end
	workspace.Terrain:FillCylinder(C(at + V(0, -32, 0)), 64, R + 6, Enum.Material.Water)
	-- the falls
	local tones = {rgb(110, 236, 240), rgb(150, 150, 255), rgb(110, 200, 255)}
	for k = 1, 6 do
		local a = k / 6 * PI * 2 + 0.3
		local cf = CFrame.lookAt(at + V(cos(a) * 130, 0, sin(a) * 130), at)
		local tone = tones[k % 3 + 1]
		for j = -1, 1 do
			local p = block(f, "Curtain", V(6.4, 172, 0.8), cf * C(j * 5.4, 88, math.abs(j) * 1.6 - 1) * A(rad(-1), 0, 0), tone:Lerp(WHITE, j == 0 and 0.3 or 0), "neon", false)
			p.Transparency, p.CastShadow, p.CanQuery = j == 0 and 0.45 or 0.6, false, false
		end
		for j = 1, 9 do
			local p = block(f, "Rise", V(rng:NextNumber(1.4, 3.4), rng:NextNumber(5, 15), 0.5), cf * C(rng:NextNumber(-7, 7), j * 19, -2.4), WHITE, "neon", false)
			p.Transparency, p.CastShadow, p.CanQuery = 0.35, false, false
			p:SetAttribute("Low", at.Y + 2) p:SetAttribute("Top", at.Y + 172)
		end
		for j = 1, 7 do shape(f, "Boulder", V(6, 4, 5) * rng:NextNumber(0.6, 1.2), cf * C(-12 + j * 3.4 + rng:NextNumber(-1, 1), 4.2, -6 - math.abs(j - 4) * 0.4) * A(0, j, 0), shade(ROCK, 0.1), "rock", "Stone", j == 1 or j == 7) end
		glow(block(f, "Lantern", V(1, 1, 1), cf * C(0, 10, -4), tone, "neon", false), tone, 60, 1.6).Transparency = 1
		ghost(f, "Way", V(15, 16, 8), cf * C(0, 11, -1), {To = "Home", Kind = "fall", R = 8})
	end
	-- the island in the middle with a glowing tree
	local mid = {}
	for k, i in {{-26, 17}, {-6, 22}, {1.6, 21}, {3.4, 13}} do mid[k] = {} for j = 1, 10 do local a = j / 10 * PI * 2 mid[k][j] = V(cos(a) * i[2] * rng:NextNumber(0.92, 1.08), i[1], sin(a) * i[2] * rng:NextNumber(0.92, 1.08)) end end
	mid[5] = {V(0, 4, 0)}
	solid(f, "Ground", mid, function(k) return shade(k < 2 and ROCK or rgb(66, 116, 122), rng:NextNumber(-0.07, 0.07)) end, "grass", C(at), nil, true)
	put(f, "Tree2", C(at + V(0, 3.6, 0)), 2.1, function(p) if p.Name == "Leaf" then S.style(p, "neon", rgb(96, 226, 220):Lerp(rgb(150, 140, 255), rng:NextNumber())) p.Transparency = 0.1 else S.style(p, "bark", rgb(96, 84, 128)) end end)
	glow(block(f, "Lantern", V(1, 1, 1), C(at + V(0, 22, 0)), rgb(130, 230, 240), "neon", false), rgb(120, 220, 245), 60, 1.8).Transparency = 1
	-- lily pads to hop across
	for k = 1, 16 do
		local a, d = k * 2.4, 34 + k * 4.7
		local z = rng:NextNumber(9, 16)
		local p = C(at + V(cos(a) * d, 0.35, sin(a) * d)) * A(0, k, 0)
		shape(f, "Hex", V(z, 0.7, z), p, shade(rgb(52, 132, 118), rng:NextNumber(-0.1, 0.1)), "flat", "Pad")
		shape(f, "Hex", V(z + 1, 0.3, z + 1), p * C(0, 0.1, 0), rgb(120, 236, 210), "neon", "Pad", false)
		if k % 3 == 0 then glow(shape(f, "Crystal", V(2.6, 2.4, 2.6), p * C(z * 0.2, 1.4, 0), rgb(250, 170, 230), "neon", "Bloom", false), rgb(240, 150, 230), 18, 1) end
	end
	-- mushrooms and crystals on the shore, weeds and stones below
	local caps = {rgb(250, 130, 210), rgb(130, 236, 220), rgb(170, 150, 255), rgb(255, 206, 130)}
	for k = 1, 34 do
		local a = rng:NextNumber(0, 6.28)
		local near = false
		for q = 1, 6 do local g = (a - (q / 6 * PI * 2 + 0.3) + PI) % (PI * 2) - PI if math.abs(g) < 0.11 then near = true end end
		if not near then
			local p = at + V(cos(a), 0, sin(a)) * rng:NextNumber(123, 131) + V(0, 0.2, 0)
			local col = caps[k % 4 + 1]
			if k % 5 == 0 then
				local z = rng:NextNumber(5, 12)
				shape(f, "Crystal", V(z * 0.4, z, z * 0.4), C(p + V(0, z * 0.4, 0)) * A(rng:NextNumber(-0.3, 0.3), k, rng:NextNumber(-0.3, 0.3)), col, "neon", "Crystal").Transparency = 0.15
			else
				local h = rng:NextNumber(3, 15)
				shape(f, "Taper", V(h * 0.2, h, h * 0.2), C(p + V(0, h / 2, 0)), rgb(206, 200, 232), "flat", "Stem")
				local cap = shape(f, "Cap", V(h * 0.9, h * 0.42, h * 0.9), C(p + V(0, h + h * 0.08, 0)), col, "neon", "Shroom")
				cap.Transparency = 0.15
				if k % 3 == 0 then glow(cap, col, 26, 0.9) end
			end
		end
	end
	for k = 1, 26 do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(26, 92)
		local cf = C(at + V(cos(a) * d, -DEEP + 0.4, sin(a) * d)) * A(0, k, 0)
		if k % 3 == 0 then put(f, "Rock" .. rng:NextInteger(1, 3), cf, rng:NextNumber(0.8, 1.7), function(p) S.style(p, "rock", ROCK) end)
		else put(f, k % 3 == 1 and "SeaKelp" .. k % 2 + 1 or "CoralBranch" .. k % 5 + 1, cf, rng:NextNumber(1, 1.9), function(p) S.style(p, "neon", caps[rng:NextInteger(1, 4)]:Lerp(rgb(40, 60, 110), 0.45)) end) end
	end
	for _, i in {{54, -52}, {-60, 30}} do ghost(f, "ChestSpot", V(1, 1, 1), C(at + V(i[1], -DEEP - 0.6, i[2])), {Worth = 45}) end
	for k = 1, 30 do
		local p = block(f, "Fly", V(0.4, 0.4, 0.4), C(at + V(rng:NextNumber(-95, 95), rng:NextNumber(4, 40), rng:NextNumber(-95, 95))), caps[k % 4 + 1], "neon", false)
		p.CastShadow, p.CanQuery = false, false
	end
	shut()
	return "Upfall: " .. count(f) .. " parts"
end

---------------------------------------------------------------- the ways in: barrels, buckets, wells, doorways of falling water
local MAKE = {}
function MAKE.barrel(m, cf, rng)
	put(m, "Barrel", cf, 1.45)
	local _, size = m:GetBoundingBox()
	disc(m, 1.45, cf * C(0, size.Y + 0.02, 0))
	edge(m, cf * C(0, size.Y + 0.05, 0), 8, 1.2, 1.85, 0.5, rgb(128, 90, 62), "planks")
	return size.Y, 1.9, "Bath", "barrel"
end
function MAKE.bucket(m, cf)
	shape(m, "Taper", V(3.4, 2.6, 3.4), cf * C(0, 1.3, 0) * A(PI, 0, 0), rgb(150, 168, 186), "flat", "Bucket")
	shape(m, "Hex", V(3.6, 0.3, 3.6), cf * C(0, 2.5, 0), rgb(196, 208, 220), "flat", "Bucket")
	disc(m, 1.42, cf * C(0, 2.68, 0))
	edge(m, cf * C(0, 2.7, 0), 6, 1, 1.55, 0.44, rgb(196, 208, 220), "flat")
	return 2.7, 1.8, "Bath", "bucket"
end
function MAKE.well(m, cf, rng, color)
	for k = 1, 12 do
		for y = 0, 1 do block(m, "Stone", V(2.3, 1.5, 1.5), cf * A(0, (k + y * 0.5) / 12 * PI * 2, 0) * C(0, 0.7 + y * 1.45, -4), shade(rgb(150, 152, 164), rng:NextNumber(-0.13, 0.08)), "rock") end
	end
	for s = -1, 1, 2 do block(m, "Post", V(0.7, 9.4, 0.7), cf * C(s * 4, 4.7, 0), rgb(92, 66, 52), "bark") end
	block(m, "Post", V(8.6, 0.6, 0.6), cf * C(0, 8.2, 0), rgb(92, 66, 52), "bark")
	shape(m, "Hex", V(1.5, 3, 1.5), cf * C(0, 8.2, 0) * A(0, 0, PI / 2), rgb(150, 106, 74), "flat", "Roll", false)
	block(m, "Rope", V(0.16, 3.6, 0.16), cf * C(0.4, 6.2, 0.7), rgb(226, 206, 160), "flat", false)
	piece(m, "Brolly_" .. color, cf * C(0, 9.2, 0), {s = 2, top = true})
	disc(m, 3.5, cf * C(0, 2.1, 0))
	return 2.2, 3.4, "Bath", "well"
end
function MAKE.fall(m, cf, rng)
	local col = rgb(122, 126, 142)
	for s = -1, 1, 2 do
		for k = 0, 3 do shape(m, "Boulder", V(5.2 - k * 0.5, 4.6, 5 - k * 0.4), cf * C(s * (6.2 - k * 0.12), 1.6 + k * 3.5, rng:NextNumber(-0.3, 0.3)) * A(0, k * 1.7 + s, 0), shade(col, rng:NextNumber(-0.12, 0.08)), "rock", "Stone") end
		shape(m, "Boulder", V(3, 2, 2.6), cf * C(s * 5.4, 0.6, -3.6) * A(0, s, 0), shade(col, 0.05), "rock", "Stone")
	end
	shape(m, "Boulder", V(17, 4.8, 6), cf * C(0, 15.4, 0), shade(col, 0.03), "rock", "Stone")
	for k = -1, 1 do put(m, "Tuft" .. (k == 0 and 2 or 1), cf * C(k * 4, 17, 0), 1.2) end
	for k = -1, 1 do
		local p = block(m, "Curtain", V(3.1, 14, 0.45), cf * C(k * 2.7, 7, math.abs(k) * 0.4), k == 0 and rgb(206, 238, 250) or rgb(140, 212, 238), "glass", false)
		p.Transparency, p.CastShadow, p.CanQuery = 0.3, false, false
	end
	local foam = shape(m, "Hex", V(10, 0.5, 5), cf * C(0, 0.3, 0), rgb(240, 250, 254), "flat", "Foam", false)
	foam.Transparency = 0.25
	return 6, 4.2, "Glow", "fall"
end
local function top(key) return key == "Home" and workspace.PuddleTest.Street or workspace.World[key].Top end
local function clearSpot(key, rng, near, from, to, gap, taken, tries) -- flat, empty ground, as close to `near` as possible
	local isle = workspace.World[key]
	local root = top(key)
	local ground, stuff = RaycastParams.new(), OverlapParams.new()
	ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, {root}
	stuff.FilterType, stuff.FilterDescendantsInstances = Enum.RaycastFilterType.Include, {root}
	tries = tries or 260
	for try = 1, tries do
		local d = from + (to - from) * (try / tries) ^ 0.7 * rng:NextNumber(0.6, 1)
		local a = rng:NextNumber(0, 6.28)
		local x, z = near.X + cos(a) * d, near.Z + sin(a) * d
		local hit = workspace:Raycast(V(x, 170, z), V(0, -180, 0), ground)
		if hit and hit.Position.Y > 2.2 and hit.Normal.Y > 0.93 and hit.Instance.Name == "Ground" then
			local ok, low = true, hit.Position.Y
			for k = 1, 8 do
				local q = workspace:Raycast(V(x + cos(k * 0.785) * gap, 170, z + sin(k * 0.785) * gap), V(0, -180, 0), ground)
				if not q or math.abs(q.Position.Y - hit.Position.Y) > 0.35 + gap * 0.1 or q.Instance.Name ~= "Ground" then ok = false break end
				low = math.min(low, q.Position.Y)
			end
			if ok then
				for _, p in workspace:GetPartBoundsInBox(C(x, hit.Position.Y + 5, z), V(gap * 2, 8, gap * 2), stuff) do if p.Name ~= "Ground" and p.Transparency < 1 then ok = false break end end
			end
			for _, p in ok and root:GetChildren() or {} do if p.Name:match("^Puddle%d") and ((p.Position - hit.Position) * V(1, 0, 1)).Magnitude < p.Size.Y / 2 + gap + 5 then ok = false end end
			for _, q in taken do if (q - hit.Position).Magnitude < 16 + gap then ok = false end end
			if ok then table.insert(taken, hit.Position) return V(x, low, z) end
		end
	end
end
-- small plants and shells have no CanQuery, so clearSpot can't see them: the ones that stand where the water goes move over
local SMALL = {Tuft1 = true, Tuft2 = true, Reed = true, Flower1 = true, Flower2 = true, Flower3 = true, Mushroom = true, Starfish = true, Shell = true}
local function moveOver(key, at, reach)
	local root = top(key)
	local ground, stuff = RaycastParams.new(), OverlapParams.new()
	ground.FilterType, ground.FilterDescendantsInstances = Enum.RaycastFilterType.Include, {root}
	stuff.FilterType, stuff.FilterDescendantsInstances = Enum.RaycastFilterType.Include, {root}
	local function floor(p) local hit = workspace:Raycast(V(p.X, at.Y + 20, p.Z), V(0, -40, 0), ground) return hit and hit.Instance.Name == "Ground" and hit.Position end
	for _, m in root:GetDescendants() do
		local p = SMALL[m.Name] and m:IsA("Model") and m:FindFirstChildWhichIsA("BasePart")
		local away = p and (p.Position - at) * V(1, 0, 1)
		if away and away.Magnitude < reach and math.abs(p.Position.Y - at.Y) < 6 then
			local from, a = floor(p.Position), math.atan2(away.Z, away.X)
			for k = 0, 11 do -- the nearest free spot around it
				local b = a + (k % 2 == 0 and 1 or -1) * math.ceil(k / 2) * PI / 6
				local to = floor(at + V(cos(b), 0, sin(b)) * (reach + 0.4))
				local free = from and to and math.abs(to.Y - from.Y) < 1.6
				for _, q in free and workspace:GetPartBoundsInBox(C(to + V(0, 1.6, 0)), V(1.8, 2.4, 1.8), stuff) or {} do if q.Name ~= "Ground" and q.Transparency < 1 then free = false end end
				if free then
					for _, q in m:GetDescendants() do if q:IsA("BasePart") then q.CFrame += to - from end end
					break
				end
			end
		end
	end
end
local PLAN = { -- what stands on each island, how far from the dock to look (and how often: Home is full, so it takes longer)
	Home = {{"barrel", 6, 70, 1500}, {"well", 24, 170, 3000}, {"bucket", 30, 120}, {"fall", 60, 230, 6000}}, Town = {{"barrel", 8, 60}, {"barrel", 40, 160}, {"well", 30, 200}, {"fall", 40, 260}},
	Pinewatch = {{"barrel", 8, 60}, {"well", 60, 200}, {"fall", 40, 220}}, Maple = {{"well", 14, 90}, {"bucket", 60, 220}, {"fall", 60, 240}}, Bonesand = {{"barrel", 8, 60}, {"well", 60, 240}},
	Cinder = {{"bucket", 8, 60}, {"fall", 30, 240}}, Mire = {{"barrel", 8, 80}, {"fall", 40, 240}}, Frostbell = {{"bucket", 8, 60}, {"well", 40, 240}, {"fall", 40, 260}}, Court = {{"well", 14, 100}, {"fall", 60, 260}},
	Wreck = {{"barrel", 6, 60}, {"barrel", 30, 140}}, Keys = {{"barrel", 6, 40}, {"bucket", 40, 200}},
}
local GAP = {barrel = 2.6, bucket = 2.6, well = 6.4, fall = 9}
local REACH = {barrel = 2.9, bucket = 2.9, well = 5.9} -- no plants closer than this. At the foot of a waterfall they look right
function O.ways()
	local log, made = {}, 0
	local tones = {"teal", "red", "yellow", "purple", "pink", "orange", "green"}
	for _, key in {"Home", "Town", "Pinewatch", "Maple", "Bonesand", "Cinder", "Mire", "Frostbell", "Court", "Wreck", "Keys"} do
		local props = top(key):FindFirstChild("Props")
		if not props then props = Instance.new("Folder") props.Name, props.Parent = "Props", top(key) end -- Home has none of its own
		for _, m in props:GetChildren() do if m:GetAttribute("IsWay") then m:Destroy() end end
		local rng, taken = W.random(7000 + #key * 31 + key:byte(1)), {}
		local near = key == "Home" and V(-34, 6, 36) or workspace.World[key]:GetAttribute("Shore")
		for n, i in PLAN[key] do
			local at = clearSpot(key, rng, near, i[2], i[3], GAP[i[1]], taken, i[4])
			if at then
				local m = Instance.new("Model")
				m.Name = "Way_" .. i[1]
				m:SetAttribute("IsWay", true)
				if REACH[i[1]] then moveOver(key, at, REACH[i[1]]) end
				m.Parent = props
				local face = (near - at) * V(1, 0, 1)
				local cf = CFrame.lookAlong(at - V(0, 0.15, 0), face.Magnitude > 1 and face.Unit or V(0, 0, -1))
				local y, r, to, kind = MAKE[i[1]](m, cf, rng, tones[(n + #key) % 7 + 1])
				ghost(m, "Way", kind == "fall" and V(8, 12, 3) or V(r * 2, 1, r * 2), cf * C(0, y, 0), {To = to, Kind = kind, R = r})
				made += 1
			else
				table.insert(log, "no room for a " .. i[1] .. " on " .. key)
			end
		end
		task.wait()
	end
	-- your fish tank at home counts too
	local street = workspace.PuddleTest.Street
	local tank = street:FindFirstChild("Tank")
	if tank then
		for _, m in street.Props:GetChildren() do if m.Name == "Way_tank" then m:Destroy() end end
		local m = Instance.new("Model")
		m.Name = "Way_tank"
		m:SetAttribute("IsWay", true)
		m.Parent = street.Props
		local p = block(m, "WaterDisc", V(tank.Size.X - 0.5, 0.12, tank.Size.Z - 0.5), tank.CFrame * C(0, tank.Size.Y / 2 - 0.9, 0), WATER, "glass", false)
		p.Transparency, p.CastShadow, p.CanQuery = 0.45, false, false
		ghost(m, "Way", V(tank.Size.X - 1, 1, tank.Size.Z - 1), tank.CFrame * C(0, tank.Size.Y / 2 - 0.8, 0), {To = "Bath", Kind = "tank", R = 2.6})
		made += 1
	end
	return made .. " ways in" .. (#log > 0 and "\n" .. table.concat(log, "\n") or "")
end
-- the job board in town: PuddleJobs looks for the prompt on it
function O.board()
	local props = top("Town").Props
	for _, m in props:GetChildren() do if m.Name == "JobBoard" then m:Destroy() end end
	local near = workspace.World.Town:GetAttribute("Shore")
	local taken = {}
	for _, m in props:GetChildren() do if m:GetAttribute("IsWay") then table.insert(taken, m:GetPivot().Position) end end
	local at = clearSpot("Town", W.random(4242), near, 6, 200, 3, taken)
	if not at then return "no room for the job board" end
	local m = Instance.new("Model")
	m.Name = "JobBoard"
	m.Parent = props
	local face = (near - at) * V(1, 0, 1)
	local cf = CFrame.lookAlong(at - V(0, 0.15, 0), face.Magnitude > 1 and face.Unit or V(0, 0, -1))
	local WOOD, DARK = rgb(150, 106, 74), rgb(92, 66, 52)
	for s = -1, 1, 2 do block(m, "Post", V(0.6, 8, 0.6), cf * C(s * 3.2, 4, 0), DARK, "bark") end
	for k = 0, 3 do block(m, "Plank", V(6.4, 1.05, 0.35), cf * C(0, 3.2 + k * 1.1, 0) * A(0, 0, rad(k % 2 == 0 and 0.6 or -0.6)), shade(WOOD, k % 2 * 0.06 - 0.03), "planks") end
	for s = -1, 1, 2 do block(m, "Roof", V(8, 0.3, 1.7), cf * C(0, 8.1, s * 0.66) * A(rad(s * 28), 0, 0), rgb(42, 146, 158), "planks") end
	for k, i in {{-2.1, 5.7, 4, 250, 240, 214}, {-0.3, 5.2, -5, 252, 214, 120}, {1.8, 5.8, 3, 214, 240, 246}, {-1.6, 3.8, -3, 246, 196, 190}, {0.9, 3.7, 6, 250, 240, 214}} do -- notes, each with a pin
		local n = cf * C(i[1], i[2], -0.22 - k * 0.01) * A(0, 0, rad(i[3]))
		block(m, "Note", V(1.3, 1.6, 0.06), n, rgb(i[4], i[5], i[6]), "flat", false)
		for l = 0, 2 do block(m, "Ink", V(0.9 - l * 0.2, 0.09, 0.04), n * C(0, 0.25 - l * 0.32, -0.04), DARK, "flat", false) end
		shape(m, "Hex", V(0.22, 0.14, 0.22), n * C(0, 0.64, -0.07) * A(PI / 2, 0, 0), rgb(222, 74, 70), "flat", "Pin", false)
	end
	local spot = ghost(m, "JobSpot", V(1, 1, 1), cf * C(0, 4.5, -1.4), {})
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText, pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.Parent = "JobPrompt", "Take a job", "Job board", 11, false, spot
	return "job board at " .. tostring(at)
end
function O.all()
	local log = {}
	S.templates()
	for _, n in {"sky", "bath", "glow", "ways", "board"} do
		local ok, r = xpcall(O[n], debug.traceback)
		table.insert(log, ok and r or n .. " FAILED " .. tostring(r))
	end
	return table.concat(log, "\n")
end
return O
