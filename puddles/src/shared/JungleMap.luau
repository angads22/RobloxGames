--!native
--!optimize 2
-- The shape of the jungle island as a formula: mountain, rivers, lakes, paths, coast. ServerStorage.WorldJungle builds the ground from it,
-- PuddleJungle asks it what grows where and how high the water stands. x and z count from the middle of the island, 0 is the sea.
local M = {}
local V, noise, abs, min, max, sqrt, exp, clamp = Vector3.new, math.noise, math.abs, math.min, math.max, math.sqrt, math.exp, math.clamp
M.AT = V(1300, 0, -1360) -- the middle of the island, at sea level: the north-east corner of the same sea as home

---------------------------------------------------------------- where things are
M.CAMP = {x = 64, z = 266, r = 44, y = 16.5}
M.GATE = {x = 128, z = 308, y = 17.5} -- the water that takes you home
M.TOWER = {x = 176, z = 150, y = 45}
M.MEADOW = {x = 335, z = -40, r = 118, y = 26}
M.PEAK = {x = -36, z = -428}
M.BRIDGE = {x = -12, z = -45, y = 39.4, turn = math.atan2(0.817, -0.577)} -- over the river
M.REST = {x = -236, z = -46} -- the jaguar's rock
-- water: a lake (x, z, rx, rz) or a river (line, w = half its width). It ends at `stop` (falls off there) and starts at `wall`
local WATER = {
	{name = "High", x = -50, z = -224, rx = 64, rz = 38, level = 112, deep = 10},
	{name = "Spout", line = {{-50, -198}, {-46, -166}}, w = 11, level = 112, deep = 5, stop = {-46, -172, 0, 1}},
	{name = "Plunge", x = -46, z = -130, rx = 50, rz = 38, level = 28, deep = 17, wall = {-46, -170, 0, 1}},
	{name = "River1", line = {{-42, -104}, {-30, -68}, {-4, -34}, {8, 4}}, w = 11.5, level = 28, deep = 5.5, stop = {8, 0, 0.2, 0.98}},
	{name = "Mid", x = 12, z = 37, rx = 38, rz = 31, level = 12, deep = 11, wall = {8, 1, 0.2, 0.98}},
	{name = "River2", line = {{6, 56}, {-10, 104}, {-30, 150}, {-50, 190}}, w = 14, level = 12, deep = 6},
	{name = "Mirror", x = -70, z = 222, rx = 108, rz = 60, level = 12, deep = 14},
	{name = "Swamp", x = -188, z = 206, rx = 46, rz = 36, level = 12, deep = 4.5, mud = true},
	{name = "River3", line = {{-160, 250}, {-226, 300}, {-286, 366}, {-324, 430}}, w = 12, level = 12, deep = 5, stop = {-304, 395, -0.53, 0.848}},
	{name = "Pond", x = 318, z = 8, rx = 30, rz = 21, level = 24, deep = 5, mud = true},
}
M.WATER = WATER
-- falling water: from (x, top, z) towards (dx, dz), this wide, down to `foot`
M.FALLS = {
	{key = "Big", x = -46, z = -171, dx = 0, dz = 1, top = 112, foot = 28, wide = 25, far = 9.5},
	{key = "Left", x = -86, z = -172.5, dx = 0.1, dz = 0.99, top = 80, foot = 28, wide = 6, far = 5},
	{key = "Right", x = -8, z = -172.5, dx = -0.1, dz = 0.99, top = 92, foot = 28, wide = 8, far = 5},
	{key = "Middle", x = 8, z = 0, dx = 0.2, dz = 0.98, top = 28, foot = 12, wide = 27, far = 10},
	{key = "Coast", x = -304, z = 395, dx = -0.53, dz = 0.848, top = 12, foot = 0, wide = 24, far = 8},
}
local PATHS = {
	{{128, 296}, {98, 286}, {64, 266}}, -- from the gate to the camp
	{{64, 266}, {96, 208}, {100, 134}, {74, 76}, {60, 24}, {42, -22}, {30, -52}, {12, -62}}, -- up the river to the bridge
	{{-36, -28}, {-72, -46}, {-98, -88}, {-108, -128}}, -- from the bridge to the big pool
	{{-98, -88}, {-160, -122}, {-216, -190}, {-206, -262}, {-150, -250}, {-116, -226}}, -- up to the high lake
	{{96, 208}, {140, 188}, {176, 158}}, -- to the lookout
	{{176, 150}, {226, 78}, {272, 0}, {330, -50}}, -- to the elephants
	{{64, 266}, {76, 330}, {60, 410}, {92, 520}, {96, 600}}, -- to the beach
	{{64, 266}, {24, 306}, {-60, 306}, {-150, 296}}, -- round the lake
}
M.PATHS = PATHS
local MOUND = {{12, -62, 39.6, 7, 30}, {-36, -28, 39.6, 7, 30}, {176, 150, 45, 13, 74}, {128, 308, 17.5, 20, 46}, {-236, -46, 34, 12, 44}} -- x, z, height, flat until, gone at

---------------------------------------------------------------- helpers
local function smooth(a, b, x) local t = clamp((x - a) / (b - a), 0, 1) return t * t * (3 - 2 * t) end
local function mix(a, b, t) return a + (b - a) * t end
local function fbm(x, z, s, n, seed)
	local v, a = 0, 1
	for i = 1, n do
		v += noise(x * s, seed + i * 7.31, z * s) * a
		s *= 2.03 a *= 0.5
	end
	return v
end
local function crest(x, z, s, n, seed) -- sharp ridges, 0 to about 1
	local v, a, sum = 0, 1, 0
	for i = 1, n do
		local k = 1 - abs(noise(x * s, seed + i * 5.17, z * s)) * 2
		v += k * k * a sum += a
		s *= 2.1 a *= 0.5
	end
	return v / sum
end
local function toLine(line, x, z) -- how far it is to a line through points
	local best = 1e9
	for i = 1, #line - 1 do
		local a, b = line[i], line[i + 1]
		local ex, ez = b[1] - a[1], b[2] - a[2]
		local t = clamp(((x - a[1]) * ex + (z - a[2]) * ez) / (ex * ex + ez * ez), 0, 1)
		local dx, dz = x - a[1] - ex * t, z - a[2] - ez * t
		best = min(best, dx * dx + dz * dz)
	end
	return sqrt(best)
end
M.smooth, M.fbm, M.toLine = smooth, fbm, toLine
for _, w in WATER do -- a box round each, so most of them are skipped quickly
	if w.line then
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		for _, p in w.line do x0, x1, z0, z1 = min(x0, p[1]), max(x1, p[1]), min(z0, p[2]), max(z1, p[2]) end
		w.box = {x0 - w.w - 40, x1 + w.w + 40, z0 - w.w - 40, z1 + w.w + 40}
	else w.box = {w.x - w.rx - 40, w.x + w.rx + 40, w.z - w.rz - 40, w.z + w.rz + 40} end
end
local function shore(w, x, z) -- distance to the edge of this water, negative inside. nil: this water has nothing to say here
	local b = w.box
	if x < b[1] or x > b[2] or z < b[3] or z > b[4] then return nil end
	local s, q = w.stop, w.wall
	if s and (x - s[1]) * s[3] + (z - s[2]) * s[4] > 0 then return nil end
	if q and (x - q[1]) * q[3] + (z - q[2]) * q[4] < 0 then return nil end
	local wob = noise(x * 0.045, w.level + 0.37, z * 0.045) * 5 + noise(x * 0.13, w.level + 9.1, z * 0.13) * 1.6
	if w.line then return toLine(w.line, x, z) - w.w - wob * 0.55 end
	local ex, ez = (x - w.x) / w.rx, (z - w.z) / w.rz
	return (sqrt(ex * ex + ez * ez) - 1) * min(w.rx, w.rz) * 1.12 - wob
end
function M.pathAt(x, z) local d = 1e9 for _, p in PATHS do d = min(d, toLine(p, x, z)) end return d end

---------------------------------------------------------------- the ground
-- how far the coast is, positive = inland
function M.coast(x, z)
	local r = sqrt(x * x + z * z) + 1e-6
	local ux, uz = x / r, z / r
	local bay = clamp((ux * -0.6 + uz * 0.8 - 0.965) / 0.035, 0, 1) -- where the last fall drops into the sea
	return 628 + noise(ux * 1.6, 5.13, uz * 1.6) * 120 + noise(x * 0.013, 2.7, z * 0.013) * 30 + noise(x * 0.041, 8.7, z * 0.041) * 8 - bay * bay * 95 - r
end
local function dist(p, x, z) local dx, dz = x - p.x, z - p.z return sqrt(dx * dx + dz * dz) end
-- height, distance to fresh water (negative = in it), that water, distance to a path, distance to the coast
function M.ground(x, z)
	local d = M.coast(x, z)
	if d < -8 then return max(-27, d * 0.17 - 1.2 + noise(x * 0.03, 1.1, z * 0.03) * 2), 1e9, nil, 1e9, d end
	local path = M.pathAt(x, z)
	local calm = smooth(5, 24, path) -- no bumps on a path
	local camp, mead = 1 - smooth(M.CAMP.r - 4, M.CAMP.r + 34, dist(M.CAMP, x, z)), 1 - smooth(M.MEADOW.r - 20, M.MEADOW.r + 60, dist(M.MEADOW, x, z))
	-- lowland: higher towards the mountain, with hills
	local north = smooth(-60, -400, z)
	local wide = mix(52, 7, north)
	local base = 13 + 18 * smooth(300, -150, z) + fbm(x, z, 1 / 200, 2, 11.3) * 27 * smooth(90, 230, d) * (1 - camp) * (1 - mead * 0.8) + fbm(x, z, 1 / 46, 2, 4.4) * 4.6 * calm * (1 - camp)
	base = mix(base, M.MEADOW.y + noise(x / 60, 7.7, z / 60) * 5, mead)
	-- the mountain: steep in the south, where the big fall is, gentle at the sides
	local px, pz = x - M.PEAK.x, z - M.PEAK.z
	local pd = sqrt(px * px + pz * pz) + 1e-6
	local south = pz / pd
	local still = smooth(46, 120, abs(x + 46)) -- the cliff is straight behind the fall
	local E = 256 + (noise(px / pd * 1.9, 3.3, pz / pd * 1.9) * 52 + noise(x * 0.03, 6.6, z * 0.03) * 13 * smooth(0.6, 0.8, south)) * (south > 0 and still or 1)
	local w = 5 + 88 * (1 - smooth(0.70, 0.88, south))
	local u = clamp(1 - pd / (E - 6), 0, 1)
	local top = 115 + 262 * u ^ 1.28 + (crest(x, z, 1 / 120, 4, 21.7) - 0.42) * 118 * smooth(0.10, 0.62, u) * calm + noise(x / 24, 13.1, z / 24) * 6 * calm
	local h = mix(base, top, smooth(E + w, E - w, pd))
	-- down to the beach, or a cliff in the north
	local rise = smooth(wide * 0.75, wide + mix(95, 34, north), d)
	h = mix(0.6 + 3.6 * clamp(d / wide, -0.3, 1), h, rise)
	h = max(h, min(9, 1 + d * 0.09) + noise(x / 31, 9.3, z / 31) * 3) -- no holes down to the sea
	h = mix(h, M.CAMP.y + noise(x / 17, 3.9, z / 17) * 0.5, camp)
	for _, m in MOUND do
		local q = sqrt((x - m[1]) ^ 2 + (z - m[2]) ^ 2)
		if q < m[5] and m[3] ~= 39.6 then h = mix(h, m[3], 1 - smooth(m[4], m[5], q)) end
	end
	-- banks first, then the beds
	local near, which = 1e9, nil
	for _, o in WATER do
		local s = shore(o, x, z)
		if s then
			if s < near then near, which = s, o end
			if s < 30 then
				local k = 1 - smooth(1, 30, s)
				h = mix(h, max(o.level + 1.1 + max(s, 0) * 0.22, min(h, o.level + 5 + max(s, 0) * 0.9)), k)
			end
		end
	end
	for _, m in MOUND do
		if m[3] == 39.6 then
			local q = sqrt((x - m[1]) ^ 2 + (z - m[2]) ^ 2)
			if q < m[5] then h = mix(h, m[3], 1 - smooth(m[4], m[5], q)) end
		end
	end
	for _, o in WATER do
		local s = shore(o, x, z)
		if s and s < 0 then
			local deep = o.deep
			if o.stop then deep = mix(1.3, deep, smooth(1, 16, -((x - o.stop[1]) * o.stop[3] + (z - o.stop[2]) * o.stop[4]))) end -- shallow where it falls
			h = min(h, o.level - 0.4 - deep * smooth(0, o.line and 9 or 20, -s) + noise(x * 0.09, 5.5, z * 0.09) * 1.2 * min(1, -s * 0.1))
		end
	end
	return h, near, which, path, d
end
-- how high the water stands where you are. Far below everything if there is none
function M.level(pos)
	local x, y, z = pos.X - M.AT.X, pos.Y - M.AT.Y, pos.Z - M.AT.Z
	local best, gap = -1000, 14
	for _, o in WATER do
		local s = shore(o, x, z)
		if s and s < 7 and y < o.level + 14 and abs(y - o.level) < max(gap, o.deep + 6) then best, gap = o.level, abs(y - o.level) end
	end
	if best == -1000 and y < 14 and M.coast(x, z) < 26 then best = 0 end
	return best + M.AT.Y
end

---------------------------------------------------------------- what grows where: how much of the usual forest stands here, 0 to about 1.3
function M.forest(x, z, near, path)
	local k = 1 - smooth(0.42, 0.05, 0.5 + noise(x / 90, 31.7, z / 90)) * 0.75
	k *= smooth(M.CAMP.r + 4, M.CAMP.r + 26, dist(M.CAMP, x, z)) * smooth(22, 40, dist(M.GATE, x, z)) * smooth(18, 34, dist(M.TOWER, x, z)) * smooth(20, 40, dist(M.REST, x, z))
	k *= 0.05 + 0.95 * smooth(M.MEADOW.r - 26, M.MEADOW.r + 22, dist(M.MEADOW, x, z))
	k *= smooth(7, 15, path) * smooth(3, 13, near)
	if z < 236 and z > -168 then -- you can see from the camp all the way up to the big fall
		local mid = 52 + (z - 236) * 0.242
		k *= smooth(26, 54, abs(x - mid))
	end
	if z < 296 and z > -168 then -- and from where you arrive, too
		local t = (306 - z) / 477
		k *= smooth(9 + 26 * t, 20 + 44 * t, abs(x - 116 + 162 * t))
	end
	return k
end
return M
