-- The open world: where the islands sit, how big they are and how deep the sea is. Used by the build tools only.
local W = {}
W.HALF = 1536 -- the map is 3072 x 3072 studs
-- r = how big the island is, pocket = how wide the puddle world under it is
W.ISLANDS = {
	{key = "Home", title = "Drizzle Cay", x = 0, z = 0, r = 62},
	{key = "HomeEast", x = 112, z = -14, r = 108, part = "Home", seed = 5}, -- the big new half of the home island
	{key = "Town", title = "Port Mizzle", x = -560, z = 130, r = 186, pocket = 205, turn = 12.5, seed = 97},
	{key = "Pinewatch", title = "Pinewatch", x = 150, z = -690, r = 170, pocket = 188, seed = 11},
	{key = "Maple", title = "Maple Hollow", x = 760, z = -150, r = 158, pocket = 176, seed = 23},
	{key = "Bonesand", title = "Bonesand", x = -190, z = 680, r = 162, pocket = 180, seed = 37},
	{key = "Cinder", title = "Cinder Steps", x = 800, z = 740, r = 152, pocket = 170, seed = 41},
	{key = "Mire", title = "Mushroom Mire", x = -890, z = -360, r = 162, pocket = 180, seed = 53},
	{key = "Frostbell", title = "Frostbell", x = -480, z = -1050, r = 168, pocket = 186, seed = 67},
	{key = "Court", title = "The Sunken Court", x = -860, z = 640, r = 148, pocket = 166, seed = 79},
	{key = "Wreck", title = "Lost Anchor Bar", x = 400, z = 400, r = 92, pocket = 108, seed = 83},
	{key = "Keys", title = "Lantern Keys", x = 300, z = 930, r = 130, pocket = 150, seed = 101},
}
-- blue holes: deep round shafts in the sea floor
W.HOLES = {{480, -480, 48}, {-170, -860, 46}, {120, 640, 40}, {-540, 560, 50}, {-900, 90, 42}, {620, 1010, 44}}
W.HOLE_FLOOR = -216

-- my own dice and noise, so every machine builds exactly the same world
local perm = {}
do
	local x = 1234
	for i = 0, 255 do perm[i] = i end
	for i = 255, 1, -1 do
		x = x * 48271 % 2147483647
		local j = x % (i + 1)
		perm[i], perm[j] = perm[j], perm[i]
	end
	for i = 256, 512 do perm[i] = perm[i - 256] end
end
local floor = math.floor
local function grad(h, x, y, z)
	h = h % 16
	local u = h < 8 and x or y
	local v = h < 4 and y or (h == 12 or h == 14) and x or z
	return (h % 2 == 0 and u or -u) + (h % 4 < 2 and v or -v)
end
local function noise(x, y, z)
	z = z or 0
	local X, Y, Z = floor(x), floor(y), floor(z)
	x, y, z = x - X, y - Y, z - Z
	X, Y, Z = X % 256, Y % 256, Z % 256
	local u, v, w = x * x * x * (x * (x * 6 - 15) + 10), y * y * y * (y * (y * 6 - 15) + 10), z * z * z * (z * (z * 6 - 15) + 10)
	local A, B = perm[X] + Y, perm[X + 1] + Y
	local AA, AB, BA, BB = perm[A] + Z, perm[A + 1] + Z, perm[B] + Z, perm[B + 1] + Z
	local a, b = grad(perm[AA], x, y, z), grad(perm[BA], x - 1, y, z)
	local c, d = grad(perm[AB], x, y - 1, z), grad(perm[BB], x - 1, y - 1, z)
	local p, q = a + (b - a) * u, c + (d - c) * u
	local low = p + (q - p) * v
	if w == 0 then return low end
	a, b = grad(perm[AA + 1], x, y, z - 1), grad(perm[BA + 1], x - 1, y, z - 1)
	c, d = grad(perm[AB + 1], x, y - 1, z - 1), grad(perm[BB + 1], x - 1, y - 1, z - 1)
	p, q = a + (b - a) * u, c + (d - c) * u
	return low + (p + (q - p) * v - low) * w
end
W.noise = noise
function W.random(seed)
	local s, r = (seed or 1) * 7919 % 2147483647 + 11, {}
	local function nx() s = s * 48271 % 2147483647 return s / 2147483647 end
	for _ = 1, 5 do nx() end
	function r:NextNumber(a, b) a, b = a or 0, b or 1 return a + (b - a) * nx() end
	function r:NextInteger(a, b) return a + floor(nx() * (b - a + 1)) end
	return r
end

local function smooth(k) k = math.clamp(k, 0, 1) return k * k * (3 - 2 * k) end
local function mix(a, b, k) return a + (b - a) * k end
W.smooth, W.mix = smooth, mix
function W.get(key) for _, i in W.ISLANDS do if i.key == key then return i end end end

-- a long trench far out east
W.TRENCH = {Vector2.new(900, -900), Vector2.new(1180, 420)}
local TA, TB = W.TRENCH[1], W.TRENCH[2]
local function trench(x, z)
	local p, d = Vector2.new(x, z), TB - TA
	local k = math.clamp((p - TA):Dot(d) / d:Dot(d), 0, 1)
	local off = (p - (TA + d * k)).Magnitude + noise(x / 70, z / 70, 4) * 34
	return 1 - smooth((off - 34) / 80)
end

-- sea floor height
function W.floor(x, z)
	local d = math.sqrt(x * x + z * z)
	local y
	if d < 160 then y = mix(-13, -32, d / 160)
	elseif d < 460 then y = mix(-32, -56, (d - 160) / 300)
	else y = mix(-56, -122, smooth((d - 460) / 330)) end
	local deep = smooth((d - 460) / 330)
	y += noise(x / 95, z / 95, 1) * mix(9, 26, deep) + noise(x / 36, z / 36, 2) * mix(4, 8, deep)
	y -= trench(x, z) * 92 * smooth((d - 480) / 120)
	for _, i in W.ISLANDS do
		local e = math.sqrt((x - i.x) ^ 2 + (z - i.z) ^ 2)
		if e < i.r + 182 then e += noise(x / 40, z / 40, 7) * 10 end
		if e < i.r + 170 then
			local home = i.key == "Home"
			local land = mix(home and -6 or -7, y, smooth((e - (home and 84 or i.r * 0.98)) / (home and 100 or 160)))
			y = math.max(y, land)
		end
	end
	for _, h in W.HOLES do
		local e = math.sqrt((x - h[1]) ^ 2 + (z - h[2]) ^ 2)
		if e < h[3] + 48 then e += noise(x / 14, z / 14, 6) * 6 end
		if e < h[3] + 40 then y = mix(W.HOLE_FLOOR + noise(x / 16, z / 16, 8) * 10, y, smooth((e - h[3] * 0.74) / (h[3] * 0.4))) end
	end
	return math.min(y, -5)
end

-- hollow under an island: first value true = part of a puddle world, second = height of its floor (nil = solid wall)
function W.hollow(x, z)
	local d = math.sqrt(x * x + z * z)
	if d < 330 then
		local f = -190
		if d > 118 then f = mix(-176, -128, smooth((d - 150) / 180)) + noise(x / 60, z / 60, 9) * 14 end
		return true, f
	end
	local solid = d < 470
	for _, i in W.ISLANDS do
		if i.pocket then
			local e = math.sqrt((x - i.x) ^ 2 + (z - i.z) ^ 2)
			if e < i.pocket + 14 and e < i.pocket + noise(x / 26, z / 26, 5) * 12 then
				local low, k = i.key == "Town" and -197 or -178, i.pocket
				local f = mix(low, -131, smooth((e - k * 0.54) / (k * 0.42)))
				return true, math.max(f + noise(x / 30, z / 30, 9) * 9, -199)
			end
			if e < i.pocket + 38 then solid = true end
		end
	end
	return solid, nil
end

-- run this after moving anything: says if two puddle worlds, or a blue hole and a puddle world, would touch
function W.test()
	local bad = {}
	local list = {{key = "Home", x = 0, z = 0, pocket = 330}}
	for _, i in W.ISLANDS do if i.pocket then table.insert(list, i) end end
	for a = 1, #list do
		for b = a + 1, #list do
			local p, q = list[a], list[b]
			local gap = math.sqrt((p.x - q.x) ^ 2 + (p.z - q.z) ^ 2) - p.pocket - q.pocket
			if gap < 34 then table.insert(bad, p.key .. " and " .. q.key .. " gap " .. math.floor(gap)) end
		end
		for n, h in W.HOLES do
			local gap = math.sqrt((list[a].x - h[1]) ^ 2 + (list[a].z - h[2]) ^ 2) - list[a].pocket - (list[a].key == "Home" and 140 or 38) - h[3]
			if gap < 12 then table.insert(bad, "hole " .. n .. " and " .. list[a].key .. " gap " .. math.floor(gap)) end
		end
	end
	return #bad == 0 and "all clear" or table.concat(bad, "\n")
end
return W
