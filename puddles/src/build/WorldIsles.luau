-- Build tool: makes each island of the open world. Run I.build("Pinewatch") from the command bar to rebuild one, I.home() for the new half of the home island.
local SS = game:GetService("ServerStorage")
local S = require(SS.WorldShapes:Clone())
local W = require(SS.WorldDef:Clone())
local Land = require(SS.WorldLand:Clone())
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local rad, sin, cos, sqrt, abs, PI = math.rad, math.sin, math.cos, math.sqrt, math.abs, math.pi
local block, shape, put = S.block, S.shape, S.put
local smooth, mix = W.smooth, W.mix
local I = {}
local WOOD, DARK, CREAM = rgb(150, 106, 74), rgb(92, 66, 52), rgb(248, 240, 222)
local Town -- the town's houses and street pieces, borrowed for huts, barns and beach umbrellas
local function town() Town = Town or require(SS.WorldTown:Clone()) return Town end
local function far(x, z, px, pz) return sqrt((x - px) ^ 2 + (z - pz) ^ 2) end

---------------------------------------------------------------- what each island looks like
-- hill(u, x, z): height on land, u = 0 in the middle, 1 at the shore. flats: level spots {x, z, radius, height}. puddles: {x, z, radius}, each on a flat.
local LOOK = {
	Pinewatch = {
		step = 20, low = {rgb(224, 204, 158), "sand"}, mid = {rgb(92, 142, 74), "grass"}, steep = {rgb(116, 122, 136), "rock"}, high = {rgb(236, 242, 248), "sand", 80},
		hill = function(u, x, z)
			local d = far(x, z, -20, -30)
			return 4 + 11 * smooth((0.86 - u) / 0.09) + 24 * smooth((88 - d) / 20) + 53 * smooth((50 - d) / 42) + 18 * smooth((36 - far(x, z, 98, -6)) / 17) + W.noise(x / 30, z / 30) * 4
		end,
		flats = {{62, 84, 23, 15}, {-92, 54, 24, 15}, {-20, -30, 13, 92}, {98, -6, 16, 33}, {34, -4, 15, 39}, {-106, -52, 18, 15}, {34, -118, 18, 14}, {-34, 118, 15, 12}},
		puddles = {{62, 84, 10}, {-92, 54, 9}, {34, -4, 9}, {-106, -52, 8}, {34, -118, 10}},
		way = {rgb(186, 156, 112), "sand"},
		paths = {
			{{0, 158, 2.6}, {4, 136, 8}, {28, 108, 14}, {40, 74, 16}, {41, 46, 22}, {38, 24, 31}, {22, 12, 38.5}, {0, 7, 46}, {-29, 5, 53}, {-48, -14, 60}, {-47, -37, 67}, {-30, -52, 74}, {-10, -47, 81}, {-3, -33, 88}, {-14, -28, 92}},
			{{8, 128}, {-28, 112}, {-58, 90}, {-66, 60}, {-70, 28}, {-90, -4}, {-86, -44}, {-80, -84}, {-46, -112}, {-6, -130}, {34, -140}, {66, -122}, {96, -92}, {120, -58}, {128, -20}, {126, 16}, {106, 52}, {86, 72}},
		},
	},
	Maple = {
		low = {rgb(228, 208, 160), "sand"}, mid = {rgb(148, 146, 74), "grass"}, steep = {rgb(136, 118, 112), "rock"},
		hill = function(u, x, z)
			return 3.5 + 8 * smooth((0.86 - u) / 0.1) + 10 * smooth((54 - far(x, z, 60, -44)) / 17) + 14 * smooth((44 - far(x, z, -64, -30)) / 15) + W.noise(x / 34, z / 34, 3) * 4
		end,
		flats = {{6, 54, 28, 11.5}, {60, -44, 22, 21.5}, {-64, -30, 18, 25.5}, {-98, 50, 21, 12}, {104, 42, 21, 12}, {4, -114, 25, 12}},
		puddles = {{6, 54, 11}, {-98, 50, 9}, {104, 42, 9}, {-6, -112, 9}, {-64, -34, 7}},
		way = {rgb(196, 166, 118), "sand"},
		paths = {
			{{-14, 146, 2.6}, {-4, 118, 8}, {4, 86, 11.5}, {26, 66, 11.5}, {30, 40, 11.5}, {36, 10, 13}, {48, -16, 19}, {50, -30, 21.5}},
			{{-2, 106}, {-34, 86}, {-62, 68}, {-80, 58}},
			{{30, 40}, {54, 43}, {84, 42}},
			{{36, 10}, {22, -20}, {10, -56}, {4, -92}},
		},
	},
	Bonesand = {
		low = {rgb(234, 212, 162), "sand"}, mid = {rgb(238, 218, 172), "sand"}, steep = {rgb(206, 178, 138), "rock"},
		hill = function(u, x, z)
			return 2.6 + 6 * smooth((0.88 - u) / 0.16) + 8 * math.max(0, sin((x * 0.7 + z) / 24 + W.noise(x / 50, z / 50) * 3)) * smooth((0.84 - u) / 0.2)
		end,
		flats = {{0, 0, 18, 6}, {72, 64, 31, 6}, {-92, 68, 23, 7}, {-84, -78, 21, 8}, {24, -122, 18, 6}, {112, -30, 16, 7}},
		puddles = {{62, 74, 9}, {90, 58, 7.5}, {74, 44, 6.5}, {-92, 68, 9}, {-84, -78, 9}, {24, -122, 9}},
		way = {rgb(214, 182, 126), "sand"},
		paths = {
			{{16, -150, 2.6}, {6, -132, 5.5}, {4, -104, 6}, {24, -80}, {42, -48}, {52, -8}, {50, 32}},
			{{4, -104}, {-22, -114}, {-52, -108}, {-68, -90}},
			{{50, 26}, {22, 66}, {-20, 82}, {-56, 78}, {-74, 70}},
		},
	},
	Cinder = {
		low = {rgb(74, 72, 80), "sand"}, mid = {rgb(84, 80, 90), "rock"}, steep = {rgb(58, 56, 66), "rock"},
		hill = function(u, x, z)
			local d = far(x, z, -14, -22)
			return 3 + 7 * smooth((0.88 - u) / 0.1) + 52 * smooth((80 - d) / 56) - 34 * smooth((25 - d) / 13) + W.noise(x / 22, z / 22) * 3.4
		end,
		flats = {{60, 62, 17, 14}, {90, 88, 14, 9}, {104, 34, 14, 8}, {-92, 66, 18, 8}, {-58, -116, 16, 7}},
		puddles = {{60, 62, 8}, {90, 88, 7.5}, {104, 34, 7}, {-92, 66, 10}, {-58, -116, 8.5}},
		way = {rgb(142, 130, 128), "sand"},
		rings = {{-14, -22, 15, 21, 9, 0.8}, {-14, -22, 29, 60, 13, 1.8}},
		paths = {
			{{0, 140, 2.6}, {-14, 112, 9}, {-48, 62, 13}, {-66, 14, 24}, {-64, -38, 36}, {-30, -70, 47}, {12, -62, 55}, {19, -40, 60.5}},
			{{-6, 122}, {24, 100}, {44, 78}},
			{{-48, 62}, {-76, 66}},
			{{76, 50}, {92, 40}},
			{{72, 74}, {80, 81}},
		},
	},
	Mire = {
		low = {rgb(150, 138, 104), "sand"}, mid = {rgb(86, 116, 78), "grass"}, steep = {rgb(96, 88, 92), "rock"},
		hill = function(u, x, z)
			return 2.8 + 5 * smooth((0.9 - u) / 0.1) + 9 * smooth((44 - far(x, z, -58, -62)) / 17) + W.noise(x / 23, z / 23, 5) * 3.6
		end,
		flats = {{-4, 40, 36, 6.5}, {-58, -62, 20, 16.5}, {88, -14, 18, 7}, {-96, 16, 16, 7}, {26, -110, 18, 6}, {82, 76, 19, 6.5}, {-60, 110, 15, 5.5}},
		puddles = {{-14, 34, 11}, {18, 56, 7}, {88, -14, 9}, {-96, 16, 8}, {26, -110, 9}, {82, 76, 8}, {-60, 110, 7.5}},
		way = {rgb(128, 106, 84), "sand"},
		paths = {{{148, 38, 2.6}, {132, 35}}, {{-26, 6}, {-44, -26}, {-52, -44}}, {{-24, 72}, {-40, 90}, {-52, 100}}},
	},
	Frostbell = {
		step = 20, low = {rgb(206, 220, 232), "sand"}, mid = {rgb(236, 243, 250), "sand"}, steep = {rgb(134, 164, 194), "rock"},
		hill = function(u, x, z)
			local d = far(x, z, 34, -44)
			return 3.5 + 9 * smooth((0.86 - u) / 0.09) + 26 * smooth((74 - d) / 30) + 22 * smooth((32 - d) / 25) + W.noise(x / 30, z / 30, 8) * 4
		end,
		flats = {{-44, 60, 45, 12.5}, {34, -44, 15, 60}, {102, 46, 18, 12.5}, {-106, -34, 18, 12.5}, {18, -136, 15, 7}},
		puddles = {{-62, 62, 7.5}, {-26, 80, 6.5}, {-34, 40, 6.5}, {102, 46, 8}, {-106, -34, 8.5}, {18, -136, 8.5}},
		way = {rgb(186, 206, 228), "sand"},
		paths = {
			{{-8, 156, 2.6}, {-10, 128, 9}, {6, 96, 12.5}, {32, 54, 15}, {58, 18, 20}, {82, -10, 27}, {86, -50, 34}, {58, -84, 41}, {20, -76, 47}, {8, -50, 54}, {22, -34, 60}},
			{{32, 54}, {58, 48}, {84, 46}},
			{{-62, 12}, {-84, -8}, {-96, -20}},
			{{58, -84}, {44, -108}, {28, -124}},
		},
	},
	Court = {
		low = {rgb(226, 208, 168), "sand"}, mid = {rgb(108, 146, 98), "grass"}, steep = {rgb(150, 150, 146), "rock"},
		hill = function(u, x, z)
			return 2.6 + 6 * smooth((0.89 - u) / 0.12) + W.noise(x / 28, z / 28, 2) * 2.6
		end,
		flats = {{0, 0, 70, 8}, {100, 58, 16, 7}, {-100, -56, 16, 7}, {-72, 96, 15, 6.5}, {84, -88, 16, 6.5}},
		puddles = {{0, 0, 15}, {45, 45, 6.5}, {-45, 45, 6.5}, {45, -45, 6.5}, {-45, -45, 6.5}, {100, 58, 8.5}, {-100, -56, 8.5}},
		way = {rgb(196, 180, 146), "sand"},
		paths = {
			{{116, -78, 2.6}, {101, -67, 6}, {88, -59, 7.5}, {70, -38, 8}, {54, -20, 8}},
			{{54, 18}, {76, 38}, {88, 50}},
			{{-58, -30}, {-86, -48}},
			{{-24, 60}, {-44, 84}, {-60, 92}},
		},
	},
	Wreck = {
		step = 16, low = {rgb(232, 212, 164), "sand"}, mid = {rgb(236, 216, 170), "sand"}, steep = {rgb(170, 160, 146), "rock"},
		hill = function(u, x, z) return 2.2 + 3.6 * smooth((0.84 - u) / 0.3) end,
		flats = {{36, -34, 14, 5.4}, {-46, 28, 14, 5}, {8, 54, 13, 4.8}},
		puddles = {{36, -34, 8.5}, {-46, 28, 8}, {8, 54, 7}},
		way = {rgb(212, 184, 130), "sand"},
		paths = {{{44, -74, 2.6}, {28, -58}, {14, -40}, {20, -12}, {34, 6}}},
	},
	Keys = {
		step = 13, low = {rgb(238, 220, 176), "sand"}, mid = {rgb(110, 168, 96), "grass"}, steep = {rgb(150, 146, 146), "rock"},
		spots = {{0, 0, 36}, {66, -24, 25}, {104, 32, 21}, {50, 66, 27}, {-42, 62, 28}, {-84, 4, 26}, {-44, -62, 28}, {30, -84, 22}}, -- little islands {x, z, radius}
		hill = function(u, x, z) return 2.8 + 2.4 * smooth((0.9 - u) / 0.08) end,
		flats = {{0, 0, 19, 5.2}, {66, -24, 13, 4.6}, {50, 66, 14, 4.6}, {-42, 62, 15, 4.8}, {-84, 4, 13, 4.6}, {-44, -62, 15, 4.8}},
		puddles = {{0, 0, 9}, {66, -24, 7}, {50, 66, 7.5}, {-42, 62, 8}, {-84, 4, 7}, {-44, -62, 7.5}},
	},
	HomeEast = {
		step = 18, low = {rgb(234, 214, 164), "sand"}, mid = {rgb(98, 156, 80), "grass"}, steep = {rgb(112, 120, 140), "rock"},
		hill = function(u, x, z)
			return 3 + 6 * smooth((0.86 - u) / 0.11) + 26 * smooth((46 - far(x, z, 46, -44)) / 28) + W.noise(x / 26, z / 26, 6) * 3
		end,
		flats = {{4, 16, 24, 9}, {50, -46, 18, 35}, {10, 78, 17, 3.6}, {-36, -62, 17, 8}, {82, 26, 16, 8.5}},
		puddles = {{4, 16, 11}, {10, 78, 9.5}, {-36, -62, 8}, {82, 26, 8.5}},
		way = {rgb(200, 172, 120), "sand"},
		paths = {
			{{-60, 8, 2.2}, {-38, 12, 5}, {-20, 16, 9}, {-8, 34, 9}, {8, 41, 9}, {26, 32, 9}, {36, 12, 11}, {54, 0, 16}, {70, -16, 22}, {71, -42, 29}, {60, -50, 35}},
			{{8, 41}, {9, 52}, {10, 62}},
			{{-20, 16}, {-26, -10}, {-32, -36}, {-35, -50}},
			{{26, 32}, {48, 30}, {66, 27}},
		},
	},
}

---------------------------------------------------------------- shared bits
local function ctx(key)
	local def = W.get(key)
	local look, rng = LOOK[key], W.random(def.seed)
	local p1, p2, p3 = rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)
	local walks = {}
	for k, p in look.paths or {} do walks[k] = Land.walk(p, 8.5) end
	local function shore(a) return def.r * (1 + 0.09 * sin(2 * a + p1) + 0.065 * sin(3 * a + p2) + 0.035 * sin(5 * a + p3)) end
	local function height(x, z) -- local coordinates
		local d, a = sqrt(x * x + z * z), math.atan2(z, x)
		local u = d / shore(a)
		if look.spots then -- a handful of little islands instead of one
			u = 2
			for _, s in look.spots do u = math.min(u, far(x, z, s[1], s[2]) / (s[3] * (1 + 0.1 * sin(3 * math.atan2(z - s[2], x - s[1]) + s[1])))) end
		end
		local size = look.spots and 26 or def.r
		local y
		if u > 0.96 then y = 1.6 - (u - 0.96) * size * (look.spots and 1.1 or 0.36) else y = mix(1.6, look.hill(u, x, z), smooth((0.96 - u) / 0.1)) end
		local near, to = 17, nil
		for _, walk in walks do
			for k = 1, #walk - 1 do
				local p, q = walk[k], walk[k + 1]
				if p[3] and q[3] and abs(p[1] - x) < 28 and abs(p[2] - z) < 28 then
					local dx, dz = q[1] - p[1], q[2] - p[2]
					local t = math.clamp(((x - p[1]) * dx + (z - p[2]) * dz) / (dx * dx + dz * dz), 0, 1)
					local e = far(x, z, p[1] + dx * t, p[2] + dz * t)
					if e < near then near, to = e, mix(p[3], q[3], t) end
				end
			end
		end
		if to then y = mix(y, to, 1 - smooth((near - 6) / 10)) end
		for _, f in look.flats do
			y = mix(y, f[4], 1 - smooth((far(x, z, f[1], f[2]) - f[3]) / math.max(6, f[3] * 0.45)))
		end
		if key == "HomeEast" then -- slide in under the beach of the old island
			local o = far(x + def.x, z + def.z, 0, 0)
			y = o < 54 and math.min(y, -2.4) or mix(math.min(y, 1.1), y, smooth((o - 62) / 18))
		end
		return y, u
	end
	return {def = def, look = look, rng = rng, height = height, shore = shore, walks = walks, at = V(def.x, 0, def.z), used = {}}
end
local function levelAt(c, x, z) for _, f in c.look.flats do if far(x, z, f[1], f[2]) < f[3] then return f[4] end end end

local function ground(c, top, flip)
	local look, rng, size = c.look, c.rng, c.look.spots and 26 or c.def.r
	local east, pools = c.def.key == "HomeEast", {}
	for k, p in look.puddles do pools[k] = {p[1], p[2], p[3], levelAt(c, p[1], p[2])} end
	Land.land({
		height = c.height, level = function(x, z) return levelAt(c, x, z) end, step = look.step or 22, reach = c.def.r * 1.4, cut = 1.06 + 12 / size,
		puddles = pools, flats = look.flats, rings = look.rings, paths = c.walks, wide = 3.7,
		face = function(a, b, d, nrm, y, way)
			if east and math.max(a.Y, b.Y, d.Y) < -2 then return end
			local kind, name = look.mid, "Ground"
			if way then kind = look.way
			elseif nrm.Y < 0.74 then kind, name = look.steep, "Rock"
			elseif y < 3.3 then kind = look.low
			elseif look.high and y > look.high[3] then kind = look.high end
			local col, t = S.LP.shade(kind[1], rng:NextNumber(-0.07, 0.05)), nrm.Y < 0.74 and 1.7 or 3.2
			S.tri(top, name, c.at + a, c.at + b, c.at + d, t, V(0, 1, 0), col, kind[2])
			if flip and y > -2 then
				local function m(p) return c.at + V(p.X, -100 - p.Y, p.Z) end
				S.tri(flip, name, m(a), m(b), m(d), t, V(0, -1, 0), col, kind[2])
			end
		end,
	}, rng)
end

local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Include
local function drop(c, x, z) -- where the ground really is
	local hit = workspace:Raycast(c.at + V(x, 180, z), V(0, -230, 0), cast)
	return hit and hit.Position, hit and hit.Normal
end
local function on(c, x, z, yaw) -- a CFrame standing on the ground
	local p = drop(c, x, z)
	return C(p or c.at + V(x, 5, z)) * A(0, rad(yaw or 0), 0)
end
local function free(c, x, z, r)
	for _, f in c.look.puddles do if far(x, z, f[1], f[2]) < f[3] * 1.5 + r then return false end end
	for _, f in c.look.flats do if far(x, z, f[1], f[2]) < f[3] * 0.62 + r then return false end end
	for _, walk in c.walks do for _, p in walk do if far(x, z, p[1], p[2]) < 6 + r then return false end end end
	for _, o in c.used do if far(x, z, o[1], o[2]) < o[3] + r then return false end end
	return true
end
local function keep(c, x, z, r) table.insert(c.used, {x, z, r}) end
-- scatter n things: gap = room they need, lo/hi = how far out (0 middle, 1 shore), fn(pos, cf) places one
local function scatter(c, n, gap, lo, hi, fn, flatOnly)
	local placed, tries = 0, 0
	while placed < n and tries < n * 30 do
		tries += 1
		local x, z
		if c.look.spots then
			local s = c.look.spots[c.rng:NextInteger(1, #c.look.spots)]
			local a, d = c.rng:NextNumber(0, PI * 2), sqrt(c.rng:NextNumber(lo * lo, hi * hi)) * s[3]
			x, z = s[1] + cos(a) * d, s[2] + sin(a) * d
		else
			local a = c.rng:NextNumber(0, PI * 2)
			local d = sqrt(c.rng:NextNumber(lo * lo, hi * hi)) * c.shore(a)
			x, z = cos(a) * d, sin(a) * d
		end
		if free(c, x, z, gap) then
			local p, nrm = drop(c, x, z)
			if p and p.Y > 1.8 and nrm.Y > (flatOnly and 0.82 or 0.68) then
				keep(c, x, z, gap)
				placed += 1
				fn(p, C(p) * A(0, c.rng:NextNumber(0, 6.28), 0), placed)
			end
		end
	end
end
-- kit model above ground, and its twin hanging in the puddle world
local function both(c, name, cf, scale, paint, onlyTop)
	put(c.props, name, cf, scale, paint)
	if c.flip and not onlyTop then put(c.flipProps, name, S.under(cf), scale, paint) end
end
local function mirrorBlock(cf)
	local m, p = V(1, -1, 1), cf.Position
	local r, u = cf.RightVector * m, cf.UpVector * m
	return CFrame.fromMatrix(V(p.X, -100 - p.Y, p.Z), r, u, r:Cross(u))
end
local function bblock(c, name, size, cf, color, mat, solid)
	local p = block(c.props, name, size, cf, color, mat, solid)
	if c.flip then block(c.flipProps, name, size, mirrorBlock(cf), color, mat, solid) end
	return p
end
local function bshape(c, kind, size, cf, color, mat, name, solid)
	local p = shape(c.props, kind, size, cf, color, mat, name, solid)
	if c.flip then
		local at = cf.Position
		shape(c.flipProps, kind, size, C(at.X, -100 - at.Y, at.Z) * A(PI, 0, 0) * cf.Rotation:Inverse(), color, mat, name, solid)
	end
	return p
end
local function glow(p, color, range, power)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color, range, power or 0.9, p
	return p
end
local function lamp(parent, cf, color, range) return glow(block(parent, "Lantern", V(1, 1.3, 1), cf, color or rgb(255, 220, 140), "neon", false), color or rgb(255, 200, 120), range or 18) end
local function house(c, cf, o) return town().building(c.props, c.flipProps, cf, o) end
local function piece(c, name, cf, o) return town().piece(c.props, c.flipProps, name, cf, o) end
local function sign(c, cf, text) -- a post with wooden letters on both sides
	block(c.props, "Post", V(0.7, 6.4, 0.7), cf * C(0, 3.2, 0.32), DARK, "bark")
	town().plank(c.props, nil, cf * C(0, 5.2, 0) * A(0, 0, rad(2)), text, 1.05, "teal", 14, true)
end
-- a little dock running out over the water; angle in degrees, local to the island
local function dock(c, angle)
	local a = rad(angle)
	local dir = V(cos(a), 0, sin(a))
	local from = c.shore(a) - 9
	if c.look.spots then local s = c.look.spots[1] from = s[3] - 6 end
	local base = CFrame.lookAlong(c.at + dir * from + V(0, 2.7, 0), dir)
	for k = 0, 13 do
		block(c.props, "Dock", V(8, 0.45, 2.35), base * C(0, 0, -k * 2.6) * A(0, rad(c.rng:NextNumber(-2, 2)), rad(c.rng:NextNumber(-1, 1))), S.LP.shade(WOOD, c.rng:NextNumber(-0.12, 0.08)), "planks")
		if k % 4 == 1 then for s = -1, 1, 2 do block(c.props, "Post", V(0.9, 12, 0.9), base * C(s * 4.1, -3.4, -k * 2.6), DARK, "bark") end end
	end
	local tip = base * C(3.6, 0, -13 * 2.6)
	block(c.props, "Post", V(0.5, 7, 0.5), tip * C(0, 3.4, 0), DARK, "bark")
	lamp(c.props, tip * C(0, 7.3, 0))
	local post = (base * C(-7.4, 0, 4)).Position
	local dirt = drop(c, post.X - c.at.X, post.Z - c.at.Z)
	sign(c, base.Rotation + V(post.X, math.max(dirt and dirt.Y or 0, 1.6) - 0.3, post.Z), c.def.title)
	local spot = block(c.props, "BoatSpot", V(6, 1, 10), base * C(10, -2.2, -24), WOOD, "flat", false)
	spot.Transparency, spot.CanQuery = 1, false
	spot:SetAttribute("Stand", (spot.CFrame * C(-10, 2.5, 0.6)).Position)
	keep(c, dir.X * from, dir.Z * from, 13)
	for back = 9, 30, 3 do -- where you wake up when you run out of air: dry land at the start of the dock, never in a puddle
		local x, z = dir.X * (from - back), dir.Z * (from - back)
		local p, wet = drop(c, x, z), false
		for _, q in c.look.puddles do if far(x, z, q[1], q[2]) < q[3] + 9 then wet = true end end
		if p and p.Y > 2 and not wet then c.root:SetAttribute("Shore", p + V(0, 4, 0)) keep(c, x, z, 4) break end
	end
end
local function tint(...) -- repaint leaves with one of these colours
	local cols = {...}
	return function(c)
		local base = cols[c.rng:NextInteger(1, #cols)]
		return function(p) if p.Name == "Leaf" or p.Name == "Leaves" then S.style(p, "leaf", S.LP.shade(base, c.rng:NextNumber(-0.12, 0.08))) end end
	end
end
local function rocks(c, n, color, lo, hi, big)
	scatter(c, n, 4, lo or 0.55, hi or 0.95, function(_, cf)
		both(c, "Rock" .. c.rng:NextInteger(1, 3), cf - V(0, 1, 0), c.rng:NextNumber(0.4, big or 1.1), color and function(q) S.style(q, "rock", S.LP.shade(color, c.rng:NextNumber(-0.1, 0.1))) end)
	end)
end
local function sprinkle(c, names, n, lo, hi, paint)
	scatter(c, n, 0.6, lo or 0.05, hi or 0.86, function(_, cf)
		put(c.props, names[c.rng:NextInteger(1, #names)], cf, c.rng:NextNumber(0.9, 1.5), paint)
	end, true)
end

---------------------------------------------------------------- things to build
local function campfire(c, f)
	for k = 1, 7 do shape(c.props, "Boulder", V(1.4, 1.1, 1.4), f * A(0, k * 0.9, 0) * C(2.1, 0.4, 0), rgb(120, 122, 132), "rock", "Stone") end
	for k = 1, 3 do block(c.props, "Log", V(0.6, 0.6, 3), f * A(0, k * 1.05, 0) * C(0, 0.6, 0) * A(rad(14), 0, 0), DARK, "bark", false) end
	for k = 1, 3 do shape(c.props, "Cone", V(1.5 - k * 0.3, 2.6 - k * 0.5, 1.5 - k * 0.3), f * C((k - 2) * 0.5, 1.4, (k % 2) * 0.4), ({rgb(255, 120, 50), rgb(255, 170, 60), rgb(255, 220, 120)})[k], "neon", "Flame", false) end
	lamp(c.props, f * C(0, 0.6, 0), rgb(255, 150, 70), 26).Size = V(0.6, 0.4, 0.6)
	for k = 1, 3 do block(c.props, "Log", V(1.3, 1.3, 5), f * A(0, k * 2.1, 0) * C(5.4, 0.6, 0), rgb(120, 84, 60), "bark") end
end
local function tent(c, cf, color)
	for s = -1, 1, 2 do
		for k = 0, 2 do bblock(c, "Tent", V(0.35, 7.9, 3), cf * C(s * 2.35, 3, (k - 1) * 3) * A(0, 0, s * rad(37)), k == 1 and CREAM or color, "flat") end
	end
	bblock(c, "Pole", V(0.35, 0.35, 10.4), cf * C(0, 6.2, 0), DARK, "bark")
	for s = -1, 1, 2 do bblock(c, "Pole", V(0.35, 6.4, 0.35), cf * C(0, 3.1, s * 5), DARK, "bark") end
	bblock(c, "Rug", V(7, 0.2, 9), cf * C(0, 0.15, 0), rgb(196, 92, 80), "flat")
end
local function ropeBridge(c, a, b, sag) -- a and b are local to the island
	a, b = c.at + a, c.at + b
	local n = math.ceil((b - a).Magnitude / 2.6)
	local function p(t) return a:Lerp(b, t) - V(0, sin(t * PI) * (sag or 3), 0) end
	for k = 0, n do
		local cf = CFrame.lookAt(p(k / n), p(k / n + 0.01))
		block(c.props, "Bridge", V(6, 0.45, 2.45), cf, S.LP.shade(WOOD, (k % 2) * 0.1 - 0.05), "planks")
		if k % 3 == 0 then for s = -1, 1, 2 do block(c.props, "Post", V(0.35, 3.4, 0.35), cf * C(s * 2.9, 1.6, 0), DARK, "bark", false) end end
		if k < n then for s = -1, 1, 2 do
			local q, r = cf * V(s * 2.9, 3, 0), CFrame.lookAt(p((k + 1) / n), p((k + 1) / n + 0.01)) * V(s * 2.9, 3, 0)
			block(c.props, "Rope", V(0.16, 0.16, (r - q).Magnitude), CFrame.lookAt((q + r) / 2, r), rgb(196, 170, 126), "flat", false)
		end end
	end
end
local function lookout(c, cf, roof) -- a deck on posts under a big umbrella
	for x = -1, 1, 2 do for z = -1, 1, 2 do bblock(c, "Post", V(1.1, 13, 1.1), cf * C(x * 5.4, 6, z * 5.4), DARK, "bark") end end
	bblock(c, "Deck", V(13, 0.7, 13), cf * C(0, 11.8, 0), WOOD, "planks")
	for k = 1, 15 do bblock(c, "Stairs", V(4.4, 0.6, 1.5), cf * C(0, 12.1 - k * 0.78, 6.4 + k * 1.15), S.LP.shade(WOOD, (k % 2) * 0.08), "planks") end
	for _, e in {{0, -6.3, 0}, {-6.3, 0, 90}, {6.3, 0, 90}} do piece(c, "Rail", cf * C(e[1], 12.1, e[2]) * A(0, rad(e[3]), 0), {solid = true, s = V(1.25, 0.9, 1)}) end
	bblock(c, "Post", V(0.8, 14, 0.8), cf * C(0, 18, 0), DARK, "bark")
	piece(c, roof or "GoldBig", cf * C(0, 23, 0), {s = 0.95, solid = true})
	shape(c.props, "Taper", V(1.1, 3, 1.1), cf * C(3.4, 14.4, -4.6) * A(rad(72), 0, 0), rgb(214, 166, 80), "flat", "Telescope", false)
	block(c.props, "Post", V(0.3, 2.4, 0.3), cf * C(3.4, 13.2, -4.4), DARK, "bark", false)
end
local function shade(c, x, z, kind, scale, chairs) -- a big umbrella with somewhere to sit
	local cf = on(c, x, z, c.rng:NextNumber(0, 360))
	bblock(c, "Post", V(0.7, 11, 0.7), cf * C(0, 5, 0), DARK, "bark")
	piece(c, kind, cf * C(0, 9.4, 0) * A(rad(4), 0, rad(3)), {s = scale or 0.8, solid = true})
	for k = 1, chairs or 2 do piece(c, "Bench", cf * A(0, k * 2.3, 0) * C(0, 0, 4.4), {solid = true, small = true, top = true}) end
	keep(c, x, z, 9)
end
local function statue(c, name, cf, scale, color) -- a stone copy of someone
	put(c.props, name, cf * C(0, 2.3 * scale, 0), scale, function(p) if p.Name == "Root" then p.Transparency = 1 else S.style(p, "rock", color) end end)
end

---------------------------------------------------------------- island by island
local BUILD = {}
function BUILD.Pinewatch(c)
	dock(c, 92)
	-- log cabin and campfire in the forest
	local o = C(c.at + V(-112, 15, 68)) * A(0, rad(222), 0)
	for k = 0, 5 do
		local y, col = 0.7 + k * 1.25, S.LP.shade(rgb(134, 92, 62), (k % 2) * 0.08 - 0.04)
		bblock(c, "Cabin", V(13, 1.25, 1), o * C(0, y, 5), col, "bark")
		for s = -1, 1, 2 do
			bblock(c, "Cabin", V(1, 1.25, 11), o * C(s * 6, y, 0), col, "bark")
			if k < 5 then bblock(c, "Cabin", V(4.6, 1.25, 1), o * C(s * 4.2, y, -5), col, "bark") end
		end
	end
	bblock(c, "Cabin", V(13, 1.25, 1), o * C(0, 7.4, -5), rgb(120, 82, 58), "bark")
	for s = -1, 1, 2 do bblock(c, "Roof", V(16, 0.7, 9), o * C(0, 10.4, s * 3.4) * A(rad(s * 38), 0, 0), rgb(86, 98, 130), "planks") end
	bblock(c, "Cabin", V(12, 0.5, 10), o * C(0, 0.2, 0), WOOD, "planks")
	bblock(c, "Chimney", V(2.2, 9, 2.2), o * C(4.4, 9.6, 3), rgb(130, 126, 130), "brick")
	lamp(c.props, o * C(3, 6.4, -6))
	keep(c, -112, 68, 11)
	campfire(c, C(c.at + V(-84, 15, 74)))
	keep(c, -84, 74, 8)
	-- tents in the meadow
	for k, e in {{82, 98, 215}, {46, 102, 150}, {82, 70, 300}} do tent(c, C(c.at + V(e[1], 15, e[2])) * A(0, rad(e[3]), 0), ({rgb(214, 88, 78), rgb(60, 136, 146), rgb(236, 180, 82)})[k]) keep(c, e[1], e[2], 7) end
	-- lookout on the eastern hill, and a rope bridge to it from the mountain lake
	lookout(c, C(c.at + V(100, 33, 2)) * A(0, PI, 0))
	ropeBridge(c, V(48, 39.2, -4), V(84, 33.2, -5), 2.4)
	-- flag on the summit
	local top = C(c.at + V(-22, 91.6, -32))
	block(c.props, "Post", V(0.6, 13, 0.6), top * C(0, 6, 0), DARK, "bark")
	for _, e in {{3.4, rgb(226, 90, 84), 0.15}, {1.1, CREAM, 0.17}} do -- called a leaf, so the wind moves it
		local f = block(c.props, "Leaf", V(e[3], e[1], 5.4), top * C(0, 10.6, 2.9), e[2], "flat", false)
		f:SetAttribute("Hinge", (top * C(0, 10.6, 0.2)).Position)
		f:SetAttribute("Sway", 0.3)
	end
	sign(c, top * C(6, 0, 3) * A(0, rad(-70), 0), "You made it")
	shade(c, 34, -98, "TealBig", 0.75)
	sign(c, on(c, 44, 122, 20), "To the top")
	local deep = tint(rgb(46, 92, 64), rgb(38, 80, 62), rgb(58, 104, 66))
	scatter(c, 52, 7.5, 0.2, 0.87, function(_, cf) both(c, "Pine" .. c.rng:NextInteger(1, 2), cf - V(0, 0.6, 0), c.rng:NextNumber(0.9, 1.75), deep(c), c.rng:NextNumber() < 0.4) end)
	rocks(c, 18, rgb(118, 124, 138), nil, nil, 1.5)
	sprinkle(c, {"Tuft1", "Tuft2", "Flower1", "Flower3", "Mushroom"}, 90)
end
function BUILD.Maple(c)
	dock(c, 96)
	-- windmill
	local o = C(c.at + V(62, 21.5, -46)) * A(0, rad(205), 0)
	for k = 0, 3 do bshape(c, "Hex", V(14.6 - k * 1.9, 7, 14.6 - k * 1.9), o * C(0, 3.5 + k * 7, 0), k % 2 == 0 and rgb(238, 228, 208) or rgb(226, 212, 188), "brick", "Mill") end
	bshape(c, "Cone", V(14, 8, 14), o * C(0, 31.4, 0), rgb(168, 70, 62), "planks", "MillRoof")
	piece(c, "Door_red", o * C(0, 0, -6.6), {s = 1.05})
	piece(c, "RoundLit", o * C(0, 14, -5.6))
	block(c.props, "Axle", V(1.4, 1.4, 5), o * C(0, 24.4, -5), DARK, "bark", false)
	local hub = o * C(0, 24.4, -7.8)
	for k = 0, 3 do
		local arm = hub * A(0, 0, k * PI / 2)
		for _, b in {{V(0.7, 18, 0.5), C(0, 9, 0), DARK, "bark"}, {V(3.8, 14, 0.2), C(2, 11, 0.1), rgb(244, 236, 218), "flat"}} do
			local p = block(c.props, "Turn", b[1], arm * b[2], b[3], b[4], false)
			p:SetAttribute("Hub", hub)
			p:SetAttribute("Speed", 0.35)
		end
	end
	ropeBridge(c, V(-47, 25.6, -31), V(40, 21.6, -42), 4.6)
	-- a barn with hay, a scarecrow that likes umbrellas, pumpkins
	house(c, C(c.at + V(20, 12, -118)) * A(0, rad(100), 0), {w = 18, d = 22, n = 2, wall = "coral", mat = "planks", roof = "Barn", top = "brown", shut = "white", rise = 12, side = 1})
	keep(c, 20, -118, 17)
	for k, e in {{2, -132}, {-6, -134}, {-2, -131}, {38, -100}, {42, -104}} do bshape(c, "Hex", V(5, 3.6, 5), C(c.at + V(e[1], k == 3 and 16.6 or 14.4, e[2])) * A(rad(90), 0, k), rgb(232, 190, 98), "leaf", "Hay") end
	local sc = C(c.at + V(-104, 12, 66)) * A(0, rad(150), 0)
	block(c.props, "Post", V(0.6, 9, 0.6), sc * C(0, 4.5, 0), DARK, "bark")
	block(c.props, "Coat", V(2.6, 3.4, 1.4), sc * C(0, 5, 0), rgb(88, 118, 160), "flat")
	block(c.props, "Coat", V(8, 0.9, 0.9), sc * C(0, 6.1, 0), rgb(88, 118, 160), "flat", false)
	shape(c.props, "Boulder", V(2.4, 2.2, 2.4), sc * C(0, 7.9, 0), rgb(240, 146, 62), "flat", "Pumpkin")
	piece(c, "Brolly_red", sc * C(3.8, 8.6, 0), {top = true})
	for k = 1, 22 do
		local x, z = -98 + c.rng:NextNumber(-20, 20), 50 + c.rng:NextNumber(-18, 18)
		if far(x, z, -98, 50) > 13 and far(x, z, -104, 66) > 4 then
			local cf, w = on(c, x, z, k * 50), c.rng:NextNumber(1.8, 3.6)
			shape(c.props, "Boulder", V(w, w * 0.8, w), cf * C(0, w * 0.3, 0), S.LP.shade(rgb(240, 138, 52), c.rng:NextNumber(-0.12, 0.06)), "flat", "Pumpkin")
			block(c.props, "Stem", V(0.3, 0.7, 0.3), cf * C(0, w * 0.75, 0) * A(0.2, 0, 0.3), rgb(96, 128, 62), "flat", false)
		end
	end
	keep(c, -98, 50, 24)
	-- orchard around a pool
	local fire = tint(rgb(206, 78, 58), rgb(226, 128, 52), rgb(236, 174, 70), rgb(178, 58, 62))
	for k = 0, 8 do
		local a = k / 9 * PI * 2
		both(c, "Tree" .. k % 3 + 1, on(c, 104 + cos(a) * 18.5, 42 + sin(a) * 18.5, k * 40) - V(0, 0.6, 0), 0.9, fire(c), k % 2 == 0)
	end
	keep(c, 104, 42, 24)
	house(c, C(c.at + V(38, 11.5, 72)) * A(0, rad(-60), 0), {w = 13, d = 12, n = 1, wall = "butter", mat = "brick", roof = "Gable", top = "rust", shut = "green", rise = 9, side = 1})
	keep(c, 38, 72, 11)
	shade(c, -20, 74, "RedBig", 0.85, 3)
	scatter(c, 40, 8, 0.15, 0.86, function(_, cf) both(c, "Tree" .. c.rng:NextInteger(1, 3), cf - V(0, 0.6, 0), c.rng:NextNumber(0.85, 1.6), fire(c), c.rng:NextNumber() < 0.4) end)
	scatter(c, 18, 4, 0.2, 0.88, function(_, cf) both(c, "Bush", cf, c.rng:NextNumber(0.7, 1.3), fire(c), true) end)
	rocks(c, 11, rgb(140, 124, 120))
	sprinkle(c, {"Tuft1", "Tuft2", "Flower2", "Flower3", "Mushroom"}, 90, nil, nil, function(p) if p.Name == "Leaf" and p.Parent and p.Parent.Name:match("Tuft") then p.UsePartColor, p.Color = true, rgb(176, 160, 82) end end)
end
function BUILD.Bonesand(c)
	dock(c, -84)
	local bone, B = rgb(238, 216, 172), 1.5
	-- the skeleton of something enormous
	local o = C(c.at + V(-8, 0, -6)) * A(0, rad(28), 0)
	for k = 0, 9 do
		local z, big = (k - 4.5) * 9.5 * B, 34 * B * (1 - ((k - 3.5) / 8.5) ^ 2)
		local mid = o * C(0, big * 0.235 + (k % 3 == 1 and 0 or 4), z) * A(rad((k % 2) * 7 - 3), 0, 0)
		for s = -1, 1, 2 do
			local x, up = mid.RightVector * s, mid.UpVector
			shape(c.props, "Rib", V(big, big * 1.3, big), CFrame.fromMatrix(mid.Position + x * big * 0.25 + up * big * 0.133, x, (-up):Cross(x), -up), S.LP.shade(bone, c.rng:NextNumber(-0.05, 0.03)), "flat", "Bone")
		end
		shape(c.props, "Hex", V(6 - k * 0.3, 6.6, 6 - k * 0.3) * B, mid * C(0, big * 0.5 + 0.6, 0) * A(rad(90), 0, 0), bone, "flat", "Bone")
	end
	local h = o * C(0, 13, -58 * B - 4)
	shape(c.props, "Boulder", V(20, 17, 24) * B, h, bone, "flat", "Bone")
	shape(c.props, "Taper", V(13, 22, 9) * B, h * C(0, -5, -25) * A(rad(-84), 0, 0), S.LP.shade(bone, -0.05), "flat", "Bone")
	for s = -1, 1, 2 do shape(c.props, "Boulder", V(3.6, 5.4, 5.4) * B, h * C(s * 7.4, 4.5, -11), rgb(58, 50, 60), "flat", "Socket", false) end
	for k = -4, 4 do local p = (o * C(0, 0, k * 14)).Position - c.at keep(c, p.X, p.Z, 13) end
	-- the oasis: three pools under palms
	for k = 0, 10 do
		local a = k / 11 * PI * 2
		both(c, "Palm", on(c, 74 + cos(a) * 29, 60 + sin(a) * 28, k * 70) - V(0, 0.4, 0), c.rng:NextNumber(0.9, 1.4), nil, k % 2 == 0)
	end
	keep(c, 74, 60, 34)
	shade(c, 50, 54, "TealBig", 0.8, 3)
	-- camp of umbrella tents
	for k, e in {{-112, 80, "RedBig"}, {-78, 90, "GoldBig"}, {-110, 50, "TealBig"}} do
		local cf = C(c.at + V(e[1], 7, e[2]))
		bblock(c, "Post", V(0.8, 10, 0.8), cf * C(0, 5, 0), DARK, "bark")
		piece(c, e[3], cf * C(0, 6.6, 0) * A(rad(k * 2 - 3), 0, rad(4)), {s = 0.95, solid = true})
		bblock(c, "Rug", V(9, 0.25, 7), cf * C(0, 0.1, 0) * A(0, k, 0), ({rgb(196, 86, 74), rgb(60, 128, 138), rgb(226, 170, 84)})[k], "flat")
		for q = 1, 3 do shape(c.props, "Boulder", V(2, 0.9, 2), cf * A(0, q * 2.1 + k, 0) * C(3, 0.5, 0), ({rgb(236, 120, 104), rgb(120, 190, 200), rgb(250, 214, 124)})[(q + k) % 3 + 1], "flat", "Cushion", false) end
		keep(c, e[1], e[2], 11)
	end
	campfire(c, C(c.at + V(-93, 7, 90)))
	-- stone arches
	for k, e in {{-108, -96, 40, 34}, {-114, -56, 105, 27}, {-82, -112, 75, 24}} do
		local cf, big = C(c.at + V(e[1], 6, e[2])) * A(0, rad(e[3]), 0), e[4]
		for s = -1, 1, 2 do
			local x, up = cf.RightVector * s, V(0, 1, 0)
			shape(c.props, "Rib", V(big, big * 2.6, big), CFrame.fromMatrix(cf.Position + V(0, big * 0.09, 0) + x * big * 0.25 + up * big * 0.133, x, (-up):Cross(x), -up), S.LP.shade(rgb(214, 164, 116), k * 0.03), "rock", "Arch")
		end
	end
	keep(c, -84, -92, 30)
	-- cacti
	scatter(c, 20, 4, 0.2, 0.86, function(_, cf)
		local t, col = c.rng:NextNumber(5, 10), S.LP.shade(rgb(96, 158, 96), c.rng:NextNumber(-0.1, 0.08))
		bshape(c, "Hex", V(1.8, t, 1.8), cf * C(0, t / 2 - 0.4, 0), col, "flat", "Cactus")
		for s = -1, 1, 2 do
			local y = t * c.rng:NextNumber(0.35, 0.6)
			block(c.props, "Cactus", V(2.2, 1.1, 1.1), cf * C(s * 1.6, y, 0), col, "flat")
			block(c.props, "Cactus", V(1.1, 2.6, 1.1), cf * C(s * 2.4, y + 1.2, 0), col, "flat")
		end
		shape(c.props, "Boulder", V(1, 0.8, 1), cf * C(0, t - 0.2, 0), rgb(240, 120, 150), "flat", "Bloom", false)
	end)
	scatter(c, 9, 7, 0.6, 0.92, function(_, cf) both(c, "Palm", cf - V(0, 0.4, 0), c.rng:NextNumber(0.9, 1.5)) end)
	rocks(c, 14, rgb(206, 182, 146), 0.3, 0.95, 1.2)
	scatter(c, 7, 5, 0.4, 0.9, function(_, cf) put(c.props, "Shell", cf * A(rad(-14), 0, 0), c.rng:NextNumber(4, 8)) end)
	sprinkle(c, {"Shell", "Starfish", "Tuft2", "Reed"}, 60, 0.3, 0.98)
end
function BUILD.Cinder(c)
	dock(c, 90)
	local ash, LAVA = {rgb(66, 62, 74), rgb(54, 52, 64), rgb(82, 78, 92)}, rgb(255, 112, 40)
	-- the crater glows, and lava runs down to the sea
	glow(shape(c.props, "Hex", V(52, 2, 52), C(c.at + V(-14, 27.6, -22)), LAVA, "neon", "Lava"), rgb(255, 120, 50), 60, 2.2)
	for _ = 1, 9 do shape(c.props, "Hex", V(c.rng:NextNumber(4, 10), 2.4, c.rng:NextNumber(4, 10)), C(c.at + V(-14 + c.rng:NextNumber(-17, 17), 27.8, -22 + c.rng:NextNumber(-17, 17))), rgb(60, 48, 54), "rock", "Crust") end
	for k = 1, 8 do
		local a, last = k / 8 * PI * 2 + 0.3, nil
		local river = k == 2 or k == 7
		for s = 0, river and 13 or 7 do
			local d = 27 + s * 7.5
			local aa = a + sin(s * 1.3 + k) * 0.08
			local p = drop(c, -14 + cos(aa) * d, -22 + sin(aa) * d)
			if p and last and p.Y > 0.4 then block(c.props, "Crack", V(river and 5.5 + sin(s) or 1.6 - s * 0.14, 0.6, (p - last).Magnitude + 1), CFrame.lookAt((p + last) / 2 + V(0, 0.05, 0), p), S.LP.shade(LAVA, (s % 2) * -0.08), "neon", false) end
			if p and river then keep(c, p.X - c.at.X, p.Z - c.at.Z, 5) end
			last = p
		end
	end
	keep(c, -14, -22, 40)
	-- basalt columns, like steps
	for g = 1, 18 do
		local a = g / 18 * PI * 2
		local d = c.shore(a) * c.rng:NextNumber(0.7, 0.9)
		local gx, gz = cos(a) * d, sin(a) * d
		if free(c, gx, gz, 7) then
			local tall = c.rng:NextNumber(10, 30)
			for k = 0, 8 do
				local ox, oz = ({0, 1, 0.5, -0.5, -1, -0.5, 0.5, 1.5, -1.5})[k + 1] * 5.2, ({0, 0, 0.87, 0.87, 0, -0.87, -0.87, 0.87, -0.87})[k + 1] * 5.2
				local hgt = tall * c.rng:NextNumber(0.35, 1) * (k == 0 and 1.15 or 0.85)
				shape(c.props, "Hex", V(5.9, hgt + 14, 5.9), C(c.at + V(gx + ox, hgt / 2 - 3, gz + oz)) * A(0, rad(30), 0), S.LP.shade(ash[k % 3 + 1], c.rng:NextNumber(-0.08, 0.1)), "rock", "Basalt")
			end
			keep(c, gx, gz, 11)
		end
	end
	-- three hot springs in a row, with pale rims and steam
	for k, e in {{60, 62, 14, 8}, {90, 88, 9, 7.5}, {104, 34, 8, 7}} do
		for q = 1, 11 do
			local a = q / 11 * PI * 2
			bshape(c, "Boulder", V(4.4, 2.4, 3.6), C(c.at + V(e[1] + cos(a) * (e[4] + 4.4), e[3] + 0.3, e[2] + sin(a) * (e[4] + 4.4))) * A(0, -a, 0), S.LP.shade(rgb(232, 216, 196), c.rng:NextNumber(-0.1, 0.03)), "rock", "Rim")
		end
		for q = 1, 4 do
			local s = shape(c.props, "Boulder", V(3, 2.4, 3) * (0.7 + q * 0.25), C(c.at + V(e[1] + sin(q * 2 + k) * 5, e[3] + 2 + q * 3, e[2] + cos(q * 2.6) * 5)), rgb(244, 246, 250), "flat", "Steam", false)
			s.Transparency, s.CastShadow, s.CanQuery = 0.55 + q * 0.08, false, false
			s:SetAttribute("Base", e[3] + 0.4) -- the game makes it rise from here
		end
	end
	shade(c, 76, 40, "RedBig", 0.75)
	-- black glass
	scatter(c, 16, 6, 0.3, 0.9, function(_, cf, k)
		for j = 1, 3 do
			local h = c.rng:NextNumber(5, j == 1 and 18 or 9)
			bshape(c, "Crystal", V(h * 0.3, h, h * 0.3), cf * A(0, j * 2.1, 0) * C(j == 1 and 0 or 2, h * 0.3, 0) * A(0, 0, rad(j == 1 and 6 or -24)), ({rgb(48, 40, 62), rgb(66, 52, 84), rgb(40, 38, 50)})[(k + j) % 3 + 1], "glass", "Obsidian").Reflectance = 0.12
		end
	end)
	scatter(c, 16, 6, 0.4, 0.87, function(_, cf) -- burnt trees with glowing tips
		local t = put(c.props, "Tree1", cf - V(0, 0.5, 0), c.rng:NextNumber(0.7, 1.2))
		for _, q in t:GetChildren() do if q.Name == "Leaf" then q:Destroy() elseif q:IsA("BasePart") then S.style(q, "bark", rgb(48, 42, 48)) end end
	end)
	rocks(c, 18, rgb(70, 66, 78), 0.3, 0.98, 1.3)
	sprinkle(c, {"Tuft1", "Reed"}, 40, 0.4, 0.95, function(p) p.UsePartColor, p.Color = true, rgb(196, 104, 62) end)
end
function BUILD.Mire(c)
	dock(c, 14)
	local caps, stem = {rgb(206, 74, 88), rgb(126, 92, 196), rgb(70, 158, 168), rgb(232, 146, 74), rgb(210, 110, 170)}, rgb(236, 224, 204)
	local function top(cf, h, w, col)
		bshape(c, "Cap", V(w, w * 0.62, w), cf * C(0, h + w * 0.08, 0), col, "flat", "MushCap")
		local under = shape(c.props, "Hex", V(w * 0.8, 0.3, w * 0.8), cf * C(0, h - w * 0.13, 0), rgb(255, 226, 170), "neon", "Gills", false)
		under.Transparency = 0.25
		if w > 17 then glow(under, rgb(255, 206, 140), 26, 0.7) end
		for k = 1, 6 do
			local a, high = k * 1.05 + h, k % 2 == 0
			local r = w * (high and 0.24 or 0.4)
			shape(c.props, "Boulder", V(1, 0.7, 1) * w * 0.12, cf * C(cos(a) * r, h + w * (high and 0.29 or 0.13), sin(a) * r), rgb(250, 240, 224), "flat", "Dot", false)
		end
	end
	local function shroom(cf, h, w, col)
		bshape(c, "Taper", V(w * 0.3, h, w * 0.3), cf * C(0, h / 2 - 1, 0), stem, "flat", "Stem")
		bshape(c, "Hex", V(w * 0.46, 0.7, w * 0.46), cf * C(0, h * 0.68, 0), S.LP.shade(stem, -0.12), "flat", "Frill", false)
		top(cf, h, w, col)
	end
	local function hut(cf, h, w, col, door) -- somebody lives in this one
		bshape(c, "Taper", V(w * 0.66, h + 1, w * 0.66), cf * C(0, h / 2 - 0.5, 0), stem, "flat", "Stem")
		top(cf, h, w, col)
		piece(c, "Door_" .. door, cf * C(0, 0, -w * 0.285), {s = 0.95})
		piece(c, "RoundLit", cf * C(0, h * 0.72, -w * 0.225), {s = 0.95})
		for s = -1, 1, 2 do piece(c, "RoundLit", cf * A(0, rad(s * 120), 0) * C(0, h * 0.48, -w * 0.25)) end
		piece(c, "Chimney", cf * C(w * 0.2, h + w * 0.34, w * 0.05), {s = 0.75})
		lamp(c.props, cf * C(3, 6.6, -w * 0.3))
		local p = cf.Position - c.at
		keep(c, p.X, p.Z, w * 0.45)
	end
	shroom(C(c.at + V(-58, 15.5, -62)), 38, 46, caps[1])
	keep(c, -58, -62, 15)
	-- mushroom village
	hut(C(c.at + V(62, 6.5, 92)) * A(0, rad(20), 0), 13, 21, caps[2], "gold")
	hut(C(c.at + V(100, 6.5, 84)) * A(0, rad(75), 0), 12, 19, caps[4], "teal")
	hut(C(c.at + V(94, 6.5, 58)) * A(0, rad(150), 0), 14, 22, caps[5], "green")
	hut(C(c.at + V(-36, 6.5, 62)) * A(0, rad(-30), 0), 12, 20, caps[3], "red")
	-- boardwalks over the wet ground
	local function walkway(pts)
		for k = 1, #pts - 1 do
			local a, b = pts[k], pts[k + 1]
			local n = math.floor(far(a[1], a[2], b[1], b[2]) / 2.4)
			local dir = V(b[1] - a[1], 0, b[2] - a[2]).Unit
			for q = 0, n do
				local x, z = mix(a[1], b[1], q / n), mix(a[2], b[2], q / n)
				local p = drop(c, x, z)
				if p then
					local at = CFrame.lookAlong(V(p.X, math.max(p.Y + 0.35, 3.4), p.Z), dir)
					block(c.props, "Dock", V(5.4, 0.4, 2.2), at * A(0, rad(c.rng:NextNumber(-3, 3)), 0), S.LP.shade(WOOD, c.rng:NextNumber(-0.12, 0.08)), "planks")
					if q % 4 == 0 then for s = -1, 1, 2 do block(c.props, "Post", V(0.6, 4.6, 0.6), at * C(s * 2.9, -0.4, 0), DARK, "bark", false) end end
					if q % 6 == 3 then keep(c, x, z, 4) end
				end
			end
		end
	end
	walkway({{136, 34}, {112, 44}, {82, 58}, {50, 46}, {32, 50}})
	walkway({{-30, 22}, {-60, 18}, {-86, 17}})
	walkway({{0, 14}, {20, -30}, {25, -98}})
	scatter(c, 18, 12, 0.3, 0.88, function(_, cf, k) shroom(cf - V(0, 0.6, 0), c.rng:NextNumber(10, 26), c.rng:NextNumber(12, 26), caps[k % 5 + 1]) end)
	scatter(c, 32, 3, 0.1, 0.9, function(_, cf, k)
		for j = 1, 3 do
			local h, w = c.rng:NextNumber(1.6, 4), c.rng:NextNumber(1.8, 3.6)
			local at = cf * C(c.rng:NextNumber(-2, 2), 0, c.rng:NextNumber(-2, 2))
			shape(c.props, "Taper", V(w * 0.3, h, w * 0.3), at * C(0, h / 2, 0), stem, "flat", "Stem", false)
			shape(c.props, "Cap", V(w, w * 0.7, w), at * C(0, h, 0), caps[(k + j) % 5 + 1], "flat", "MushCap", false)
		end
	end)
	local moss = tint(rgb(78, 108, 74), rgb(92, 120, 70))
	scatter(c, 16, 7, 0.35, 0.88, function(_, cf) both(c, "Tree1", cf - V(0, 0.5, 0), c.rng:NextNumber(0.8, 1.4), moss(c), c.rng:NextNumber() < 0.4) end)
	rocks(c, 13, rgb(102, 98, 100))
	sprinkle(c, {"Reed", "Tuft1", "Tuft2", "Mushroom", "Mushroom", "Reed"}, 120, 0.05, 0.96)
end
function BUILD.Frostbell(c)
	dock(c, 93)
	-- the frozen lake with three holes in the ice
	bshape(c, "Hex", V(96, 0.8, 96), C(c.at + V(-44, 12.18, 60)), rgb(190, 226, 242), "flat", "IceSheet")
	for k = 1, 9 do block(c.props, "IceCrack", V(c.rng:NextNumber(8, 22), 0.1, 0.35), C(c.at + V(-44 + c.rng:NextNumber(-26, 26), 12.6, 60 + c.rng:NextNumber(-26, 26))) * A(0, k * 0.7, 0), rgb(224, 244, 252), "flat", false) end
	keep(c, -44, 60, 44)
	local function igloo(cf)
		local f = Instance.new("Folder")
		f.Parent = workspace
		local snow = rgb(236, 244, 250)
		S.loft(f, "s", {S.ring(9, 7.4, -0.6), S.ring(9, 7, 2.4), S.ring(9, 5.6, 4.9), S.ring(9, 3, 6.7), {V(0, 7.3, 0)}}, 0.5, function(k, i) return S.LP.shade(snow, ((k + i) % 2) * -0.05) end, "flat")
		local u = S.merge(f:GetChildren(), "Igloo", Enum.CollisionFidelity.Hull)
		u.CFrame = cf * C(0, 3.35, 0)
		u.Parent = c.props
		f:Destroy()
		for s = -1, 1, 2 do block(c.props, "Igloo", V(1, 4, 4), cf * C(s * 2.3, 1.9, -7.6), S.LP.shade(snow, -0.05), "flat") end
		block(c.props, "Igloo", V(5.6, 1, 4.2), cf * C(0, 4.3, -7.6), snow, "flat")
		block(c.props, "Igloo", V(3.8, 3.9, 0.4), cf * C(0, 1.9, -6.6), rgb(40, 62, 92), "flat")
		lamp(c.props, cf * C(3.6, 2.4, -9.4), rgb(255, 206, 130), 16)
		local p = cf.Position - c.at
		keep(c, p.X, p.Z, 10)
	end
	igloo(on(c, -98, 74, -100) + V(0, 0.2, 0))
	igloo(on(c, -86, 100, -140) + V(0, 0.2, 0))
	igloo(on(c, 2, 110, 150) + V(0, 0.2, 0))
	for k, e in {{-20, 100, 20}, {10, 74, 60}, {112, 62, -30}} do -- snowmen
		local cf = on(c, e[1], e[2], e[3])
		for j, r in {3.6, 2.7, 1.9} do shape(c.props, "Boulder", V(r, r * 0.94, r), cf * C(0, ({1.4, 4, 5.9})[j], 0) * A(0, j, 0), rgb(246, 250, 254), "flat", "Snowman", j == 1) end
		shape(c.props, "Cone", V(0.4, 1.4, 0.4), cf * C(0, 5.9, -1.4) * A(rad(-90), 0, 0), rgb(244, 140, 60), "flat", "Carrot", false)
		for s = -1, 1, 2 do block(c.props, "Eye", V(0.22, 0.22, 0.2), cf * C(s * 0.36, 6.3, -0.86), rgb(36, 40, 52), "flat", false) end
		block(c.props, "Scarf", V(2.1, 0.4, 2.1), cf * C(0, 5, 0), ({rgb(226, 78, 74), rgb(64, 176, 180), rgb(250, 208, 84)})[k], "flat", false)
		piece(c, "Brolly_" .. ({"red", "teal", "yellow"})[k], cf * C(2.6, 7.4, 0) * A(0, 0, rad(-10)), {top = true, s = 0.9})
	end
	-- crystal garden
	local ice = {rgb(120, 214, 246), rgb(150, 178, 255), rgb(178, 236, 250)}
	local function crystals(cf, k, big)
		for j = 1, 4 do
			local h = c.rng:NextNumber(5, j == 1 and 17 or 9) * (big or 1)
			local q = bshape(c, "Crystal", V(h * 0.34, h, h * 0.34), cf * A(0, j * 1.6, 0) * C(j == 1 and 0 or 2.2, h * 0.32, 0) * A(0, 0, rad(j == 1 and 4 or -26)), ice[(k + j) % 3 + 1], j == 1 and "neon" or "glass", "Ice")
			q.Transparency = j == 1 and 0.15 or 0.2
		end
	end
	for k = 1, 9 do local a = k / 9 * PI * 2 crystals(on(c, 102 + cos(a) * 18, 46 + sin(a) * 18, k * 50), k, 1.25) end
	keep(c, 102, 46, 24)
	scatter(c, 18, 6, 0.25, 0.9, function(_, cf, k) crystals(cf, k) end)
	for k, e in {{-106, -34, 20, 34}, {60, 96, 100, 30}} do -- arches of ice
		local cf, big = C(c.at + V(e[1], 11, e[2])) * A(0, rad(e[3]), 0), e[4]
		for s = -1, 1, 2 do
			local x, up = cf.RightVector * s, V(0, 1, 0)
			shape(c.props, "Rib", V(big, big * 2.2, big), CFrame.fromMatrix(cf.Position + V(0, big * 0.17, 0) + x * big * 0.25 + up * big * 0.133, x, (-up):Cross(x), -up), ice[k + 1], "glass", "Arch").Transparency = 0.15
		end
	end
	-- the bell the island is named after, frozen on the summit
	local o = C(c.at + V(34, 59.6, -44)) * A(0, rad(30), 0)
	for s = -1, 1, 2 do bblock(c, "Post", V(1.5, 16, 1.5), o * C(s * 6, 7.6, 0) * A(0, 0, rad(s * 5)), DARK, "bark") end
	bblock(c, "Post", V(16, 1.6, 2), o * C(0, 15.5, 0), DARK, "bark")
	bshape(c, "Taper", V(7, 7.6, 7), o * C(0, 10.4, 0), rgb(226, 184, 96), "flat", "Bell")
	bshape(c, "Hex", V(8.4, 1.1, 8.4), o * C(0, 6.4, 0), rgb(206, 160, 80), "flat", "Bell")
	shape(c.props, "Boulder", V(2, 2, 2), o * C(0, 5.4, 0), rgb(120, 92, 62), "flat", "Bell", false)
	local rope = block(c.props, "Bell", V(0.25, 4, 0.25), o * C(0, 3, 0), rgb(206, 178, 130), "flat", false)
	rope:SetAttribute("Top", (o * C(0, 14.4, 0)))
	local ring = Instance.new("ProximityPrompt")
	ring.Name, ring.ActionText, ring.ObjectText, ring.MaxActivationDistance, ring.RequiresLineOfSight, ring.Parent = "RingBell", "Ring the bell", "Frostbell", 12, false, rope
	for k = 1, 13 do -- icebergs drifting offshore
		local a = k / 13 * PI * 2 + 0.3
		local d, z = c.def.r + c.rng:NextNumber(50, 150), c.rng:NextNumber(12, 38)
		shape(c.props, "Boulder", V(z, z * 0.9, z * c.rng:NextNumber(0.8, 1.2)), C(c.at + V(cos(a) * d, -z * 0.12, sin(a) * d)) * A(0, k, rad(c.rng:NextNumber(-10, 10))), S.LP.shade(rgb(214, 234, 246), c.rng:NextNumber(-0.06, 0.03)), "rock", "Iceberg")
	end
	local snow = tint(rgb(206, 224, 232), rgb(186, 210, 220), rgb(150, 184, 190))
	scatter(c, 38, 7, 0.25, 0.86, function(_, cf) both(c, "Pine" .. c.rng:NextInteger(1, 2), cf - V(0, 0.6, 0), c.rng:NextNumber(0.85, 1.6), snow(c), c.rng:NextNumber() < 0.4) end)
	rocks(c, 15, rgb(138, 164, 192), nil, nil, 1.3)
	sprinkle(c, {"Tuft1", "Tuft2"}, 40, 0.1, 0.86, function(p) p.UsePartColor, p.Color = true, rgb(166, 200, 206) end)
end
function BUILD.Court(c)
	dock(c, -34)
	local stone = rgb(206, 200, 184)
	local function s(k) return S.LP.shade(stone, c.rng:NextNumber(-0.1, 0.03) + (k or 0)) end
	local o = C(c.at + V(0, 8, 0))
	for r = 1, 4 do -- paving around the great pool
		local d, n = 19 + r * 5.4, 14 + r * 5
		for k = 1, n do
			if c.rng:NextNumber() > 0.13 then bblock(c, "Paving", V(d * 6.283 / n - 0.35, 0.7, 5), o * A(0, k / n * PI * 2, 0) * C(0, 0.12, d) * A(rad(c.rng:NextNumber(-1.6, 1.6)), 0, rad(c.rng:NextNumber(-1.6, 1.6))), s(), "brick") end
		end
	end
	for k = 1, 16 do -- columns, some broken
		local cf = o * A(0, k / 16 * PI * 2, 0) * C(0, 0, 46)
		local whole = k % 3 ~= 0
		local h = whole and 24 or c.rng:NextNumber(6, 14)
		bblock(c, "Column", V(6, 1.6, 6), cf * C(0, 0.9, 0), s(-0.05), "brick")
		bshape(c, "Hex", V(4.4, h, 4.4), cf * C(0, h / 2 + 1.4, 0), s(), "brick", "Column")
		if whole then
			bblock(c, "Column", V(5.8, 1.6, 5.8), cf * C(0, h + 2, 0), s(-0.03), "brick")
			if (k + 1) % 3 ~= 0 and k ~= 16 then
				local nxt = o * A(0, (k + 1) / 16 * PI * 2, 0) * C(0, 0, 46)
				bblock(c, "Column", V(4, 2.6, (nxt.Position - cf.Position).Magnitude + 3), CFrame.lookAt((nxt.Position + cf.Position) / 2 + V(0, h + 4.1, 0), nxt.Position + V(0, h + 4.1, 0)), s(-0.02), "brick")
			end
		else
			bshape(c, "Hex", V(4.2, 9, 4.2), cf * C(6, 2, 4) * A(rad(90), 0, rad(c.rng:NextNumber(0, 180))), s(-0.06), "brick", "Column")
		end
	end
	for x = -1, 1, 2 do for z = -1, 1, 2 do -- the four small pools
		for q = -1, 1, 2 do for w = -1, 1, 2 do
			local cf = o * C(x * 45 + q * 10.5, 0, z * 45 + w * 10.5)
			local h = (q + w + x) % 3 == 0 and 4 or 8
			bshape(c, "Hex", V(2.6, h, 2.6), cf * C(0, h / 2, 0), s(-0.03), "brick", "Column")
			if h == 8 then bshape(c, "Taper", V(4, 1.8, 4), cf * C(0, h + 0.8, 0) * A(PI, 0, 0), s(), "brick", "Bowl") end
		end end
	end end
	keep(c, 0, 0, 74)
	-- a great stone umbrella leaning over the pool, and a giant frog who has always been here
	local u = o * C(-58, 0, 2) * A(0, rad(90), 0) * A(rad(-8), 0, 0)
	bshape(c, "Hex", V(4, 58, 4), u * C(0, 28, 0), s(-0.08), "brick", "Statue")
	bshape(c, "Cap", V(62, 23, 62), u * C(0, 58, 0), s(-0.02), "rock", "Statue")
	for k = 1, 8 do bblock(c, "Statue", V(1.4, 1.4, 27), u * C(0, 54, 0) * A(0, k / 8 * PI * 2, 0) * C(0, -1.4, 14) * A(rad(7), 0, 0), s(-0.1), "rock") end
	statue(c, "Plop", o * C(0, 3, -66) * A(0, PI, 0), 4.2, rgb(172, 180, 160))
	bblock(c, "Statue", V(16, 4, 14), o * C(0, 1, -66), s(-0.06), "brick")
	-- what's left of an aqueduct
	for k = 0, 5 do
		local a, b = V(66 + k * 9, 0, -112 + k * 21), V(75 + k * 9, 0, -91 + k * 21)
		local p = drop(c, a.X, a.Z)
		if p then
			local h = 24
			local foot = CFrame.lookAlong(V(p.X, 7, p.Z), (b - a).Unit)
			bblock(c, "Aqueduct", V(5, h, 5), foot * C(0, h / 2 - 2, 0), s(-0.05), "brick")
			if k ~= 2 and k < 5 then
				bblock(c, "Aqueduct", V(6.4, 4, 24), foot * C(0, h, -11.4), s(), "brick")
				for q = -1, 1, 2 do bblock(c, "Aqueduct", V(4.4, 4.2, 7), foot * C(0, h - 3.6, -11.4 + q * 6.6) * A(rad(q * 38), 0, 0), s(-0.08), "brick") end
			end
			keep(c, a.X, a.Z, 6)
		end
	end
	shade(c, 78, 62, "GoldBig", 0.75)
	campfire(c, C(c.at + V(-78, 6.5, 112)))
	keep(c, -78, 112, 8)
	tent(c, C(c.at + V(-60, 6.5, 100)) * A(0, rad(130), 0), rgb(96, 142, 190))
	keep(c, -60, 100, 8)
	local vine = tint(rgb(84, 134, 78), rgb(104, 152, 84))
	scatter(c, 20, 6, 0.6, 0.9, function(_, cf) both(c, "Tree" .. c.rng:NextInteger(1, 3), cf - V(0, 0.5, 0), c.rng:NextNumber(0.8, 1.4), vine(c), c.rng:NextNumber() < 0.4) end)
	scatter(c, 10, 6, 0.75, 0.94, function(_, cf) both(c, "Palm", cf - V(0, 0.4, 0), c.rng:NextNumber(0.8, 1.3)) end)
	scatter(c, 14, 4, 0.5, 0.9, function(_, cf) both(c, "Bush", cf, c.rng:NextNumber(0.6, 1.2), vine(c), true) end)
	rocks(c, 11, rgb(160, 158, 150))
	sprinkle(c, {"Tuft1", "Tuft2", "Flower1", "Flower2", "Reed"}, 90, 0.4, 0.95)
end
-- broken ship: half on the sandbar, half on the sea floor
local function hull(parent, cf, k, from, to)
	local parts = {}
	local rows = {} -- {along, half width, keel depth, rail height}
	for i = 0, 8 do
		local t = i / 8
		if t >= from and t <= to then table.insert(rows, {(t - 0.5) * 62, 9.6 * math.sin(math.clamp(t * 0.86 + 0.16, 0, 1) * math.pi) ^ 0.7 + 0.5, 8.5 - 2 * t, 7 + 5 * (2 * t - 1) ^ 2}) end
	end
	local function pts(r)
		local z, w, d, h = r[1], r[2], r[3], r[4]
		return {V(-w, h, z), V(-w * 0.94, 0, z), V(-w * 0.55, -d * 0.7, z), V(0, -d, z), V(w * 0.55, -d * 0.7, z), V(w * 0.94, 0, z), V(w, h, z)}
	end
	for i = 1, #rows - 1 do
		local a, b = pts(rows[i]), pts(rows[i + 1])
		for j = 1, 6 do
			if not ((i * 7 + j * 3 + k) % 9 == 0) then -- missing planks
				local col = S.LP.shade((j == 1 or j == 6) and rgb(122, 86, 64) or rgb(104, 74, 58), ((i + j) % 3) * 0.05 - 0.06)
				local out = (a[j] + b[j + 1]) / 2 - V(0, 2, (rows[i][1] + rows[i + 1][1]) / 2)
				for _, t in {{a[j], a[j + 1], b[j + 1]}, {a[j], b[j + 1], b[j]}} do
					local w = {}
					for q, p in t do w[q] = cf * p end
					S.tri(parent, "Hull", w[1], w[2], w[3], 0.7, cf:VectorToWorldSpace(out), col, "planks")
				end
			end
		end
		local z = (rows[i][1] + rows[i + 1][1]) / 2
		if i % 2 == 0 then block(parent, "Hull", V(rows[i][2] * 1.7, 0.6, 7.4), cf * C(0, 3.4, z), rgb(134, 98, 72), "planks") end
	end
	return rows
end
function BUILD.Wreck(c)
	dock(c, -60)
	local cf = C(c.at + V(-6, 4.4, -2)) * A(0, rad(35), 0) * A(rad(-16), 0, rad(17))
	hull(c.props, cf, 1, 0.5, 1)
	block(c.props, "Mast", V(1.8, 34, 1.8), cf * C(0, 16, 9) * A(rad(14), 0, 0), DARK, "bark")
	block(c.props, "Mast", V(18, 1, 1), cf * C(0, 25, 11.5) * A(rad(14), 0, rad(9)), DARK, "bark")
	for k = -2, 2 do block(c.props, "Sail", V(3.2, 11 - abs(k) * 2.6, 0.2), cf * C(k * 3.2, 19 + abs(k) * 1.1, 11) * A(rad(14), 0, rad(9)), S.LP.shade(rgb(222, 210, 186), k * 0.03), "flat", false) end
	keep(c, -6, -2, 24)
	local sx, sz = c.def.x + 118, c.def.z + 60 -- the other half lies on the sea floor
	local half = C(sx, W.floor(sx, sz) + 7, sz) * A(0, rad(-28), 0) * A(rad(9), 0, rad(-24))
	hull(c.props, half, 4, 0, 0.5)
	block(c.props, "Hull", V(13, 9, 1), half * C(0, 4, -28), rgb(112, 80, 62), "planks")
	block(c.props, "Mast", V(1.8, 38, 1.8), half * C(12, 4, 14) * A(rad(80), 0, rad(30)), DARK, "bark")
	-- the anchor
	local an = on(c, -40, -40, 60) * A(0, 0, rad(24))
	block(c.props, "Anchor", V(1.6, 17, 1.6), an * C(0, 8, 0), rgb(92, 96, 110), "rock")
	block(c.props, "Anchor", V(9, 1.4, 1.4), an * C(0, 13, 0), rgb(92, 96, 110), "rock")
	for s = -1, 1, 2 do block(c.props, "Anchor", V(8.4, 1.8, 1.8), an * C(s * 3.6, 2, 0) * A(0, 0, rad(s * 34)), rgb(92, 96, 110), "rock") end
	keep(c, -40, -40, 9)
	-- somebody has been digging
	tent(c, on(c, 30, 26, 200), rgb(236, 180, 82))
	keep(c, 30, 26, 8)
	campfire(c, on(c, 44, 16, 0))
	keep(c, 44, 16, 8)
	for s = -1, 1, 2 do block(c.props, "Mark", V(6, 0.3, 1.1), on(c, -20, 62, 0) * C(0, 0.1, 0) * A(0, rad(s * 45), 0), rgb(206, 62, 58), "flat", false) end
	shade(c, 58, -14, "RedBig", 0.7)
	scatter(c, 11, 6, 0.35, 0.92, function(_, q) both(c, "Palm", q - V(0, 0.4, 0), c.rng:NextNumber(0.9, 1.35), nil, c.rng:NextNumber() < 0.5) end)
	scatter(c, 10, 3, 0.2, 0.9, function(_, q) put(c.props, "Barrel", q * A(0, 0, c.rng:NextNumber() < 0.5 and rad(90) or 0) + V(0, 0.4, 0), 1) end)
	rocks(c, 9, nil, 0.4, 0.95, 0.9)
	sprinkle(c, {"Shell", "Starfish", "Tuft2", "Reed"}, 50, 0.2, 0.96)
end
function BUILD.Keys(c)
	dock(c, 80)
	local glows = {rgb(255, 214, 120), rgb(255, 150, 120), rgb(130, 226, 220), rgb(200, 160, 255)}
	local spots = c.look.spots
	-- rope bridges between the little islands
	for _, e in {{1, 2}, {2, 3}, {1, 4}, {1, 5}, {5, 6}, {1, 7}, {1, 8}, {3, 4}} do
		local a, b = spots[e[1]], spots[e[2]]
		local d = V(b[1] - a[1], 0, b[2] - a[2])
		local u = d.Unit
		local p, q = V(a[1], 0, a[2]) + u * a[3] * 0.74, V(b[1], 0, b[2]) - u * b[3] * 0.74
		if (q - p):Dot(u) > 6 then
			ropeBridge(c, V(p.X, 4.7, p.Z), V(q.X, 4.7, q.Z), 1.6)
			for k = 1, 3 do -- lanterns along the ropes
				local m = p:Lerp(q, k / 4)
				local l = lamp(c.props, C(c.at + V(m.X, 6.2, m.Z)) * CFrame.lookAlong(Vector3.zero, u).Rotation * C(3.4, 0, 0), glows[(k + e[1] + e[2]) % 4 + 1], 16)
				l.Size = V(0.9, 1.2, 0.9)
				if k ~= 2 then l:ClearAllChildren() end -- they all glow, but only the middle one is a real light
			end
			keep(c, p.X, p.Z, 4)
			keep(c, q.X, q.Z, 4)
		end
	end
	for n, s in spots do -- tall lantern posts on every one
		for k = 1, 2 do
			local a = k * 2.6 + n
			local cf = on(c, s[1] + cos(a) * s[3] * 0.7, s[2] + sin(a) * s[3] * 0.7, k * 80 + n * 30)
			bblock(c, "Post", V(0.6, 11, 0.6), cf * C(0, 5, 0), DARK, "bark")
			block(c.props, "Post", V(3.4, 0.4, 0.4), cf * C(1.4, 10, 0), DARK, "bark", false)
			block(c.props, "Rope", V(0.1, 1.2, 0.1), cf * C(2.7, 9.3, 0), DARK, "flat", false)
			lamp(c.props, cf * C(2.7, 8, 0), glows[(n + k) % 4 + 1], 20).Size = V(1.4, 1.9, 1.4)
			keep(c, s[1] + cos(a) * s[3] * 0.7, s[2] + sin(a) * s[3] * 0.7, 3)
		end
	end
	-- a hut on stilts
	local hx = C(c.at + V(104, 9, 34)) * A(0, rad(70), 0)
	for x = -1, 1, 2 do for z = -1, 1, 2 do bblock(c, "Post", V(1, 13, 1), hx * C(x * 5.6, -5.6, z * 5), DARK, "bark") end end
	bblock(c, "Deck", V(17, 0.7, 17), hx * C(0, -0.3, -1), WOOD, "planks")
	house(c, hx, {w = 11, d = 9.5, n = 1, wall = "aqua", mat = "planks", roof = "Hip", top = "rust", shut = "gold", rise = 7, side = 1})
	for k = 1, 8 do bblock(c, "Stairs", V(4, 0.6, 1.5), hx * C(0, -0.3 - k * 0.68, -9.4 - k * 1.15), S.LP.shade(WOOD, (k % 2) * 0.08), "planks") end
	keep(c, 104, 34, 14)
	shade(c, 16, 24, "TealBig", 0.75)
	shade(c, -54, 78, "GoldBig", 0.6, 1)
	local lush = tint(rgb(92, 160, 90), rgb(116, 174, 92))
	scatter(c, 30, 4.6, 0.3, 0.86, function(_, cf) both(c, "Palm", cf - V(0, 0.4, 0), c.rng:NextNumber(0.8, 1.3), nil, c.rng:NextNumber() < 0.4) end)
	scatter(c, 14, 3, 0.2, 0.8, function(_, cf) both(c, "Bush", cf, c.rng:NextNumber(0.5, 0.9), lush(c), true) end)
	rocks(c, 10, rgb(156, 152, 150), 0.6, 0.98, 0.7)
	sprinkle(c, {"Shell", "Starfish", "Tuft1", "Tuft2", "Flower2", "Reed"}, 80, 0.2, 0.96)
end
function BUILD.HomeEast(c)
	-- stone steps from the old rocky ledge down to the new path
	local down = V(22, 0, 4).Unit
	for k = 1, 3 do
		block(c.props, "Stairs", V(6.4 + k * 0.6, 3.4, 2.1), CFrame.lookAlong(c.at + V(-62, 4.8 - k * 0.9, 8) + down * (3.7 + k * 1.8), down) * A(0, rad(({3, -4, 2})[k]), 0), S.LP.shade(rgb(150, 152, 164), k * 0.03 - 0.04), "rock")
	end
	-- lookout with a view of every island
	lookout(c, C(c.at + V(45.5, 35, -40.6)) * A(0, rad(140), 0), "RedBig")
	-- the frog grove: an old stone frog watching over a pool
	statue(c, "Plop", C(c.at + V(-50, 9.6, -70)) * A(0, rad(-120), 0), 3, rgb(160, 170, 156))
	bblock(c, "Statue", V(11, 3, 10), C(c.at + V(-50, 8.4, -70)) * A(0, rad(-120), 0), rgb(150, 156, 158), "brick")
	for k = 0, 6 do
		local a = k / 7 * PI * 2 + 0.2
		bshape(c, "Boulder", V(3.4, 5 + (k % 3) * 2, 3), C(c.at + V(-36 + cos(a) * 14.5, 9.4, -62 + sin(a) * 14.5)) * A(0, a, 0), S.LP.shade(rgb(140, 148, 158), (k % 2) * -0.08), "rock", "Stone")
	end
	keep(c, -40, -64, 22)
	-- Plop lives here
	house(c, C(c.at + V(-6, 9, -10)) * A(0, rad(195), 0), {w = 12, d = 11, n = 1, wall = "mint", mat = "brick", roof = "Gable", top = "rust", shut = "gold", door = "red", rise = 9, side = 1})
	keep(c, -6, -10, 11)
	sign(c, on(c, 6, -6, 195), "Plop")
	-- a day at the cove
	shade(c, -14, 84, "TealBig", 0.75, 2)
	for k, e in {{26, 90, "pink"}, {34, 72, "yellow"}, {-24, 66, "orange"}, {2, 98, "blue"}} do
		local cf = on(c, e[1], e[2], k * 80)
		piece(c, "Brolly_" .. e[3], cf * A(rad(8), 0, rad(6)) * C(0, 6.6, 0), {s = 2.2})
		block(c.props, "Post", V(0.3, 8, 0.3), cf * A(rad(8), 0, rad(6)) * C(0, 3, 0), CREAM, "flat", false)
		block(c.props, "Towel", V(2.6, 0.2, 5.6), cf * C(3.4, 0.14, 1), ({rgb(236, 120, 110), rgb(120, 190, 210), rgb(250, 212, 120), rgb(160, 200, 140)})[k], "flat", false)
		keep(c, e[1], e[2], 5)
	end
	-- picnic by the meadow pool
	shade(c, 36, 34, "GoldBig", 0.7, 3)
	piece(c, "Table", on(c, -22, 34, 30), {solid = true})
	piece(c, "Table", on(c, -28, 24, 80), {solid = true})
	local green, red = tint(rgb(74, 138, 66), rgb(92, 152, 72), rgb(62, 118, 70)), tint(rgb(176, 58, 62), rgb(214, 120, 52), rgb(92, 152, 72))
	scatter(c, 26, 7, 0.3, 0.86, function(_, cf, k) both(c, k % 4 == 0 and "Pine1" or "Tree" .. c.rng:NextInteger(1, 3), cf - V(0, 0.6, 0), c.rng:NextNumber(0.85, 1.4), (k % 3 == 0 and red or green)(c), c.rng:NextNumber() < 0.4) end)
	scatter(c, 12, 6, 0.7, 0.95, function(_, cf) both(c, "Palm", cf - V(0, 0.4, 0), c.rng:NextNumber(0.9, 1.3), nil, c.rng:NextNumber() < 0.5) end)
	scatter(c, 14, 4, 0.25, 0.86, function(_, cf) both(c, "Bush", cf, c.rng:NextNumber(0.6, 1.2), green(c), true) end)
	rocks(c, 10, rgb(112, 120, 140), 0.5, 0.96, 1)
	sprinkle(c, {"Tuft1", "Tuft2", "Flower1", "Flower2", "Flower3", "Mushroom"}, 90)
	sprinkle(c, {"Shell", "Starfish", "Reed"}, 24, 0.86, 0.98)
end

---------------------------------------------------------------- coral and kelp on the shelf around an island
local CORAL = {"CoralBranch1", "CoralBranch2", "CoralBranch3", "CoralBranch4", "CoralBranch5", "CoralShelf1", "CoralShelf2", "CoralShelf3", "CoralShelf4", "CoralTube1", "CoralTube2", "CoralTube3", "CoralFan1", "CoralFan2", "CoralMound1", "CoralMound2", "Anemone1", "Anemone2"}
local sea = RaycastParams.new()
sea.FilterType, sea.FilterDescendantsInstances, sea.IgnoreWater = Enum.RaycastFilterType.Include, {workspace.Terrain}, true
local function garden(parent, rng, cx, cz, n, near, far, from, reach, spread)
	for k = 1, n do
		local a, d = rng:NextNumber(0, 6.28), rng:NextNumber(near, far)
		local gx, gz = cx + math.cos(a) * d, cz + math.sin(a) * d
		local kelp = k % 4 == 0
		for j = 1, kelp and 4 or 5 do
			local x, z = gx + rng:NextNumber(-spread, spread), gz + rng:NextNumber(-spread, spread)
			local hit = workspace:Raycast(V(x, from, z), V(0, -reach, 0), sea)
			if hit and hit.Normal.Y > 0.78 and hit.Position.Y < from - (kelp and 9 or 13) and hit.Position.Y > from - reach then
				local name = kelp and "SeaKelp" .. rng:NextInteger(1, 2) or CORAL[rng:NextInteger(1, #CORAL)]
				local room = kelp and math.clamp((from - 1 - hit.Position.Y) / 22, 0.3, 1.4) or 1.5
				put(parent, name, C(hit.Position - V(0, 0.3, 0)) * A(rng:NextNumber(-0.12, 0.12), rng:NextNumber(0, 6.28), rng:NextNumber(-0.12, 0.12)), math.min(rng:NextNumber(0.7, 1.4), room))
			end
		end
		if k % 3 == 0 then
			local hit = workspace:Raycast(V(gx, from, gz), V(0, -reach, 0), sea)
			if hit and hit.Position.Y < from - 12 then put(parent, "Rock" .. rng:NextInteger(1, 3), C(hit.Position) * A(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), 0), rng:NextNumber(0.5, 1.1), function(p) S.style(p, "rock", rgb(96, 112, 140)) end) end
		end
	end
end
I.garden, I.seaRay = garden, sea

---------------------------------------------------------------- puddles and putting it together
local function folder(name, parent) local f = Instance.new("Folder") f.Name, f.Parent = name, parent return f end
local function puddles(c, top, under, first)
	local home = workspace.PuddleTest
	for n, p in c.look.puddles do
		local y = levelAt(c, p[1], p[2]) or (drop(c, p[1], p[2]) or V(0, 6, 0)).Y
		local at = c.at + V(p[1], y + (c.def.key == "Frostbell" and n < 4 and 0.3 or 0.12), p[2])
		for side, parent in {Street = top, Below = under} do
			local pud = home[side].Puddle3:Clone()
			pud.Name, pud.Size = "Puddle" .. n + first, V(0.3, p[3] * 2, p[3] * 2)
			local to = side == "Street" and at or V(at.X, -100 - at.Y, at.Z)
			pud.CFrame = home[side].Puddle3.CFrame.Rotation + to
			pud:SetAttribute("Radius", p[3])
			pud:SetAttribute("CloseAt", 0)
			pud:SetAttribute("East", first > 0 or nil)
			pud.Parent = parent
			local rim = home[side].Rim3:Clone()
			rim.Name = "Rim" .. n + first
			rim:PivotTo(rim:GetPivot() + (to - home[side].Puddle3.Position))
			rim.WorldPivot = C(to)
			rim:ScaleTo(p[3] / 9)
			rim:SetAttribute("East", first > 0 or nil)
			for _, q in rim:GetDescendants() do if q:IsA("BasePart") then S.style(q, c.look.low[2], S.LP.shade(c.look.low[1], -0.22)) end end
			rim.Parent = parent
		end
	end
end
local function count(f) local n = 0 for _, d in f:GetDescendants() do if d:IsA("BasePart") then n += 1 end end return n end
function I.build(key)
	assert(BUILD[key], "can't build " .. tostring(key)) -- before anything is deleted: Home and Town aren't made here
	local world = workspace:FindFirstChild("World") or folder("World", workspace)
	if world:FindFirstChild(key) then world[key]:Destroy() end
	local c = ctx(key)
	local root = folder(key)
	root:SetAttribute("Title", c.def.title)
	root:SetAttribute("Center", c.at)
	root:SetAttribute("Radius", c.def.r)
	root:SetAttribute("Den", V(c.def.pocket * 0.68, -168, c.def.pocket * 0.68)) -- half width of the fishes' home, and how deep it goes
	local top, under = folder("Top", root), folder("Under", root)
	local flipped = folder("Flipped", under)
	local gr = folder("Ground", top)
	c.root, c.props = root, folder("Props", top)
	c.flip, c.flipProps = folder("Ground", flipped), folder("Props", flipped)
	root.Parent = world
	ground(c, gr, c.flip)
	task.wait()
	cast.FilterDescendantsInstances = {gr}
	BUILD[key](c)
	task.wait()
	puddles(c, top, under, 0)
	local ceiling = workspace.PuddleTest.Below.Ceiling:Clone()
	ceiling.Size, ceiling.CFrame, ceiling.Parent = V(c.def.pocket * 2 + 44, 2, c.def.pocket * 2 + 44), C(c.at + V(0, -99, 0)), under
	I.garden(folder("Reef", under), c.rng, c.def.x, c.def.z, 32, 6, c.def.pocket * 0.7, -112, 80, 10)
	task.wait()
	I.garden(folder("Shelf", root), c.rng, c.def.x, c.def.z, 18, c.def.r + 24, c.def.r + 130, -2, 90, 11)
	return key .. ": " .. count(top) .. " parts on top, " .. count(under) .. " below, " .. #c.look.puddles .. " puddles"
end
-- the big new half of the home island, joined to the old beach
function I.home()
	local street, below = workspace.PuddleTest.Street, workspace.PuddleTest.Below
	for _, f in {street.Island, below.FlippedIsland} do if f:FindFirstChild("East") then f.East:Destroy() end end
	for _, f in {street, below} do for _, d in f:GetChildren() do if d:GetAttribute("East") then d:Destroy() end end end
	local first = 0
	while street:FindFirstChild("Puddle" .. first + 1) do first += 1 end
	local c = ctx("HomeEast")
	local up, down = folder("East"), folder("East")
	local gr = folder("Ground", up)
	c.props = folder("Props", up)
	c.flip, c.flipProps = folder("Ground", down), folder("Props", down)
	up.Parent, down.Parent = street.Island, below.FlippedIsland
	ground(c, gr, c.flip)
	cast.FilterDescendantsInstances = {gr}
	BUILD.HomeEast(c)
	puddles(c, street, below, first)
	local h = workspace.World.Home
	h:SetAttribute("Center", V(56, 0, -8))
	h:SetAttribute("Radius", 160)
	return "home: " .. count(up) .. " parts on top, " .. count(down) .. " below, puddles " .. first .. " + " .. #c.look.puddles
end
-- blue holes in the open sea: a buoy on top, coral around the edge, glowing crystals down the shaft
function I.holes()
	local world = workspace.World
	if world:FindFirstChild("Holes") then world.Holes:Destroy() end
	local all = folder("Holes", world)
	local rng = W.random(303)
	local glows = {rgb(96, 226, 220), rgb(150, 140, 255), rgb(120, 200, 255), rgb(230, 140, 240)}
	for n, h in W.HOLES do
		local g = folder("Hole" .. n, all)
		g:SetAttribute("At", V(h[1], 0, h[2]))
		g:SetAttribute("R", h[3])
		g:SetAttribute("Floor", W.HOLE_FLOOR)
		local cf = C(h[1], 0, h[2])
		shape(g, "Hex", V(6, 2.4, 6), cf * C(0, 0.3, 0), rgb(226, 86, 78), "flat", "Buoy")
		shape(g, "Hex", V(4.6, 1.6, 4.6), cf * C(0, 2.1, 0), CREAM, "flat", "Buoy")
		block(g, "Buoy", V(0.45, 10, 0.45), cf * C(0, 7, 0), DARK, "bark")
		town().piece(g, nil, "Brolly_" .. ({"yellow", "teal", "pink", "orange", "purple", "red"})[n], cf * C(0, 12.4, 0), {s = 1.7, top = true})
		lamp(g, cf * C(0, 9.6, 0), rgb(255, 220, 140), 24)
		for k = 1, 30 do
			local a, y = k * 2.4, -38 - k * 5.8
			local dir = V(cos(a), 0, sin(a))
			local hit = workspace:Raycast(V(h[1], y, h[2]), dir * 90, I.seaRay)
			if hit then
				local z = rng:NextNumber(4, 11)
				local out = (hit.Normal + V(0, 0.4, 0)).Unit
				local p = shape(g, "Crystal", V(z * 0.36, z, z * 0.36), CFrame.lookAlong(hit.Position + out * z * 0.3, out) * A(rad(-90), 0, 0), glows[k % 4 + 1], k % 2 == 0 and "neon" or "glass", "Crystal")
				p.Transparency = k % 2 == 0 and 0.1 or 0.2
				if k % 5 == 0 then glow(p, glows[k % 4 + 1], 34, 1.1) end
			end
		end
		I.garden(g, rng, h[1], h[2], 9, h[3] + 6, h[3] + 36, -2, 130, 6)
		I.garden(g, rng, h[1], h[2], 4, 2, h[3] * 0.5, -120, 110, 7)
		task.wait()
	end
	return #W.HOLES .. " blue holes, " .. count(all) .. " parts"
end
-- everything except the town (that one is WorldTown.build)
function I.all()
	local log = {}
	for _, i in W.ISLANDS do
		if i.pocket and i.key ~= "Town" then
			local ok, r = pcall(I.build, i.key)
			table.insert(log, ok and r or i.key .. " FAILED " .. tostring(r))
			task.wait()
		end
	end
	for _, f in {"home", "holes"} do
		local ok, r = pcall(I[f])
		table.insert(log, ok and r or f .. " FAILED " .. tostring(r))
	end
	return table.concat(log, "\n")
end
return I
