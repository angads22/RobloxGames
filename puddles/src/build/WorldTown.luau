-- Build tool: Port Mizzle, the big harbour town. T.build() makes the whole island (about 10 s).
-- Needs ServerStorage.TownKit (run TownKitMaker.all() first). Coordinates here are the town's own: x points at the home island, y up.
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local S = require(SS.WorldShapes:Clone())
local W = require(SS.WorldDef:Clone())
local Isles = require(SS.WorldIsles:Clone())
local Letters = require(SS.WorldLetters:Clone())
local Land = require(SS.WorldLand:Clone())
local kit = SS:WaitForChild("TownKit")
local V, C, A, rgb, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local sin, cos, abs, min, max, sqrt, PI = math.sin, math.cos, math.abs, math.min, math.max, math.sqrt, math.pi
local smooth, mix, shade = W.smooth, W.mix, S.LP.shade
local T = {}
local def
for _, i in W.ISLANDS do if i.key == "Town" then def = i end end
local TOWN = C(def.x, 0, def.z) * A(0, rad(def.turn), 0)
local rng
local FAST = {} -- set by build(): the folders things go into

---------------------------------------------------------------- colours
local PAVE, PAVE2, WALLS, EDGE = rgb(196, 188, 178), rgb(210, 196, 172), rgb(158, 160, 172), rgb(222, 214, 200)
local CREAM, DARK, WOOD, IRON = rgb(248, 240, 222), rgb(92, 66, 52), rgb(150, 106, 74), rgb(50, 56, 70)
local PLASTER = {coral = rgb(236, 128, 108), butter = rgb(255, 224, 152), mint = rgb(152, 210, 176), sky = rgb(130, 188, 218), cream = rgb(246, 234, 208), rose = rgb(240, 168, 168), lilac = rgb(188, 170, 216), clay = rgb(216, 136, 96), sage = rgb(170, 192, 146), white = rgb(248, 244, 236), aqua = rgb(110, 192, 194)}

---------------------------------------------------------------- placing things: once above, once in the upside-down copy
local function at(x, y, z, yaw) return TOWN * C(x, y, z) * A(0, rad(yaw or 0), 0) end
local function mirror(cf) -- exact mirror image, as long as the thing is the same left and right
	local m, p = V(1, -1, 1), cf.Position
	return CFrame.fromMatrix(V(p.X, -100 - p.Y, p.Z), -(cf.RightVector * m), cf.UpVector * m, -(cf.LookVector * m))
end
local function add(p, o)
	o = o or {}
	if o.small then p:SetAttribute("Small", true) end
	p.Parent = FAST.up
	if not o.top then
		local q = p:Clone()
		q.CFrame = mirror(p.CFrame)
		for _, l in q:GetDescendants() do if l:IsA("Light") then l:Destroy() end end
		q.Parent = FAST.down
	end
	return p
end
local function bl(size, cf, color, mat, o)
	local p = S.block(nil, o and o.name or "Town", size, cf, color, mat, not (o and o.soft))
	return add(p, o)
end
local function sh(kind, size, cf, color, mat, o)
	return add(S.shape(nil, kind, size, cf, color, mat, o and o.name or "Town", not (o and o.soft)), o)
end
local function pc(name, cf, o) -- a piece from the town kit
	o = o or {}
	local src = kit[name]
	local s = o.s or 1
	if typeof(s) == "number" then s = V(s, s, s) end
	local p = src:Clone()
	p.Size, p.CFrame = src.Size * s, cf * C(src:GetAttribute("Mid") * s)
	p.CanCollide = o.solid == true
	p.CanQuery = p.CanCollide
	if o.color then p.UsePartColor, p.Color = true, o.color end
	p.Name = o.name or "Town"
	return add(p, o)
end
local function wedge(size, cf, color, mat, o)
	local w = Instance.new("WedgePart")
	w.Size, w.CFrame, w.Anchored, w.Name = size, cf, true, "Town"
	w.TopSurface, w.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	S.style(w, mat, color)
	return add(w, o)
end
local function model(name, cf, scale, paint, onlyTop) -- trees, rocks, barrels from the nature kit
	local m = S.put(FAST.up, name, cf, scale, paint)
	if not onlyTop then S.put(FAST.down, name, S.under(cf), scale, paint) end
	return m
end
local function light(p, range, color, power)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = color or rgb(255, 200, 120), range or 20, power or 0.9, p
	return p
end
local function solid(size, cf) -- something you bump into but can't see (thin things would make the camera jump)
	local p = S.block(FAST.up, "Solid", size, cf, WOOD, "flat", true)
	p.Transparency, p.CastShadow = 1, false
	return p
end
local function stall(kind, cf)
	pc(kind, cf)
	solid(V(8.8, 3.4, 3.2), cf * C(0, 1.7, -0.6))
end
local function lamp(x, y, z, lit)
	pc("LampPost", at(x, y, z))
	solid(V(0.9, 11, 0.9), at(x, y + 5.5, z))
	local p = bl(V(0.95, 1.4, 0.95), at(x, y + 9.9, z), rgb(255, 222, 146), "neon", {name = "Lantern", soft = true})
	if lit then light(p, 24) end
end
-- a painted plank with wooden letters; cf is the middle of it, front facing -Z
local BOARD = {teal = rgb(40, 116, 126), red = rgb(176, 62, 56), navy = rgb(46, 66, 110), green = rgb(70, 116, 76), white = rgb(238, 232, 218), gold = rgb(230, 174, 76)}
local function plank(cf, words, high, paint, widest, both, o)
	local col = BOARD[paint] or paint
	local pale = paint == "white" or paint == "gold"
	for _, p in Letters.board(cf, words, high, col, pale and rgb(66, 54, 58) or CREAM, widest, both) do add(p, o) end
end
local ICON = {["Harbour Office"] = "wheel", ["Dry Goods"] = "crate", ["The Anchor"] = "anchor", ["Wet Socks"] = "sock", ["Brolly & Sons"] = "umbrella", ["Soggy Biscuit"] = "cup", ["Crumb & Cloud"] = "loaf", ["Dripping Net"] = "fish",
	["Puddle Post"] = "letter", ["Drizzle & Co"] = "thread", ["Mizzle Books"] = "book", ["Tick & Drip"] = "clock", ["Hot Soup"] = "soup", ["Dry Attic"] = "lantern"}

---------------------------------------------------------------- the land
local STONE = {{10, 116, -98, 98, 3.8}, {-62, 18, -90, 90, 15.8}} -- paved areas: x0, x1, z0, z1, and how low the earth stays under them
local FLATS = {{-146, 44, 14, 5}, {-128, -72, 14, 6}, {84, -121, 13, 6}, {50, -127, 13, 6.6}, {16, -125, 12, 7.6}, {-22, -124, 12, 9.5}, {40, 134, 18, 6}, {0, 139, 12, 7}}
local function coast(a) return 186 * (1 + 0.05 * sin(2 * a + 0.8) + 0.035 * sin(3 * a + 2.1) + 0.02 * sin(5 * a)) end
local function height(x, z) -- second value: how far in from the water's edge
	local d = sqrt(x * x + z * z)
	local e = min(coast(math.atan2(z, x)) - d, max(108 - x, abs(z) - 92))
	if e < 0 then return 1.4 + e * 0.34, e end
	local y = 5 + 12 * smooth((24 - x) / 14) * smooth((140 - abs(z)) / 44) + 11 * smooth((40 - sqrt((x + 104) ^ 2 + z * z)) / 20)
	local steps = x > -90 and x < -54 and smooth((28 - abs(z)) / 9) or 0 -- keep the ground below the stairs up the hill
	y = mix(1.4, y + W.noise(x / 26, z / 26, 4) * 2.6 * (1 - steps) - 1.8 * steps, smooth(e / 24))
	for _, f in FLATS do y = mix(y, f[4], 1 - smooth((sqrt((x - f[1]) ^ 2 + (z - f[2]) ^ 2) - f[3]) / 9)) end
	for _, r in STONE do if x > r[1] - 1 and x < r[2] + 1 and z > r[3] - 1 and z < r[4] + 1 then y = min(y, r[5]) end end
	return y, e
end
T.height, T.coast = height, coast
local SAND, GRASS, ROCK, DIRT = rgb(228, 208, 160), rgb(108, 158, 86), rgb(128, 128, 140), rgb(196, 168, 118)
local PATHS = {{{-58, 58}, {-84, 62}, {-112, 56}, {-132, 48}}, {{-58, -58}, {-84, -66}, {-108, -72}, {-118, -72}}, {{-150, 30}, {-160, 0}, {-152, -34}, {-138, -60}}}
local WALKS = {}
for k, p in PATHS do WALKS[k] = Land.walk(p, 8.5) end
local function level(x, z) for _, f in FLATS do if sqrt((x - f[1]) ^ 2 + (z - f[2]) ^ 2) < f[3] then return f[4] end end end
local function ground()
	local pools = {}
	for _, p in T.PUDDLES do if level(p[1], p[3]) then table.insert(pools, {p[1], p[3], p[4], p[2]}) end end -- the ones that aren't in the paving
	Land.land({
		height = function(x, z) local y, e = height(x, z) return y, -e end, level = level, step = 20, reach = 240, cut = 13, puddles = pools, flats = FLATS, paths = WALKS, wide = 3.4,
		face = function(pa, pb, pd, nrm, y, way)
			local paved = 0 -- nothing under the paving
			for _, p in {pa, pb, pd} do
				for _, s in STONE do if p.X > s[1] + 1.5 and p.X < s[2] - 1.5 and p.Z > s[3] + 1.5 and p.Z < s[4] - 1.5 then paved += 1 break end end
			end
			if paved == 3 then return end
			local col, mat = GRASS, "grass"
			if way then col, mat = DIRT, "sand" elseif nrm.Y < 0.78 then col, mat = ROCK, "rock" elseif y < 3.4 then col, mat = SAND, "sand" end
			col = shade(col, rng:NextNumber(-0.07, 0.05))
			local t = nrm.Y < 0.74 and 1.7 or 3.2
			S.tri(FAST.ground, "Ground", TOWN * pa, TOWN * pb, TOWN * pd, t, V(0, 1, 0), col, mat)
			if y > -2 then
				local function m(p) local w = TOWN * p return V(w.X, -100 - w.Y, w.Z) end
				S.tri(FAST.sky, "Ground", m(pa), m(pb), m(pd), t, V(0, -1, 0), col, mat)
			end
		end,
	}, rng)
end
local function slab(x0, x1, z0, z1, y, deep, color)
	local mid = at((x0 + x1) / 2, y - deep / 2, (z0 + z1) / 2)
	bl(V(x1 - x0, deep, z1 - z0), mid, color, "brick", {name = "Paved", top = true})
	S.block(FAST.down, "Paved", V(x1 - x0, 0.5, z1 - z0), mirror(at((x0 + x1) / 2, y - 0.25, (z0 + z1) / 2)), color, "brick") -- thin, so it never pokes through a puddle
end
local function stairs(cf, w, run, rise, n, deep) -- cf: the foot, going up along -Z
	for k = 1, n do
		local h = rise * k + deep
		bl(V(w, h, run + 0.06), cf * C(0, h / 2 - deep, -run * (k - 0.5)), shade(EDGE, (k % 2) * 0.06 - 0.08), "brick", {name = "Stairs"})
	end
end
local function banister(cf, w, run, rise, n)
	local len, up = run * n, rise * n
	for s = -1, 1, 2 do
		local a, b = cf * V(s * (w / 2 + 0.6), 0.6, 0), cf * V(s * (w / 2 + 0.6), up + 0.6, -len)
		bl(V(1.3, 3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), WALLS, "brick")
		bl(V(1.8, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b) * C(0, 1.7, 0), EDGE, "flat")
		for _, p in {a, b} do
			bl(V(2.4, 5, 2.4), C(p + V(0, 1, 0)) * TOWN.Rotation, WALLS, "brick")
			bl(V(2.9, 0.6, 2.9), C(p + V(0, 3.7, 0)) * TOWN.Rotation, EDGE, "flat")
		end
	end
end

---------------------------------------------------------------- houses
-- front faces -Z of its own frame. o: w, d, n (floors), wall, mat, roof (Gable/Side/Hip/Barn/Step), top (roof colour), shut, trim, door, shop, sign, awn, open, side
local count = 0
local function house(x, y, z, yaw, o)
	count += 1
	local w, d, n = o.w or 14, o.d or 17, o.n or 3
	local F = 8.4
	local H = F * n
	local cf = at(x, y, z, yaw)
	local function on(px, py, pz, ry) return cf * C(px, py, pz) * A(0, rad(ry or 0), 0) end
	local wall, mat, trim, shut, top = PLASTER[o.wall], o.mat or "brick", o.trim or CREAM, o.shut or "teal", o.top or "slate"
	local dark = trim ~= CREAM
	bl(V(w + 0.8, 1.6, d + 0.8), on(0, 0.8, 0), WALLS, "brick")
	if o.open then -- a shop you can look into: counter in front, shelves at the back
		bl(V(w, F, d * 0.4), on(0, F / 2, d * 0.3), wall, mat)
		bl(V(w, H - F, d), on(0, F + (H - F) / 2, 0), wall, mat)
		bl(V(w - 1, 0.4, d * 0.6), on(0, 1.5, -d * 0.2), WOOD, "planks")
		for s = -1, 1, 2 do bl(V(1.1, F, 1.1), on(s * (w / 2 - 0.55), F / 2, -d / 2 + 0.55), DARK, "bark") bl(V(0.6, F, d * 0.6), on(s * (w / 2 - 0.3), F / 2, -d * 0.2), wall, mat) end
		bl(V(w + 0.6, 1.1, 1.3), on(0, F - 0.3, -d / 2 + 0.45), DARK, "bark")
		bl(V(w - 2.6, 3.1, 1.6), on(0, 3, -d / 2 + 1.5), WOOD, "planks")
		bl(V(w - 1.8, 0.4, 2.3), on(0, 4.7, -d / 2 + 1.4), shade(WOOD, 0.2), "planks")
		bl(V(w - 1.4, 0.3, 1.5), on(0, 6, d * 0.1 - 0.75), shade(WOOD, 0.1), "planks", {soft = true})
	else
		bl(V(w, H, d), on(0, H / 2, 0), wall, mat)
	end
	for s = -1, 1, 2 do
		for q = -1, 1, 2 do
			local low = o.open and q == -1 and F or 0
			bl(V(1, H - low, 1), on(s * (w / 2 - 0.12), low + (H - low) / 2, q * (d / 2 - 0.12)), trim, dark and "bark" or "flat")
		end
	end
	for k = 1, n - 1 do bl(V(w + 0.7, 0.6, d + 0.7), on(0, F * k, 0), trim, dark and "bark" or "flat") end
	bl(V(w + 1, 0.8, d + 1), on(0, H, 0), trim, dark and "bark" or "flat")
	-- roof
	local kind, r = o.roof or "Gable", o.rise or w * 0.62
	local function gable(width, long, up, base, turn) -- the wall under a pointed roof
		for s = -1, 1, 2 do wedge(V(long, up, width / 2), cf * A(0, turn, 0) * C(s * width / 4, base + up / 2, 0) * A(0, -s * PI / 2, 0), wall, mat) end
	end
	if kind == "Gable" or kind == "Step" then
		gable(w, d - (kind == "Step" and 1 or 0), r, H, 0)
		pc("Gable_" .. top, on(0, H - 0.5, kind == "Step" and 0.8 or 0), {s = V((w + 2.2) / 10, (r + 1.3) / 10, (d + (kind == "Step" and 0.2 or 2)) / 10), solid = true})
		if kind == "Step" then
			local s = V((w + 1.6) / 10.4, (r + 3) / 10, 1.1)
			pc("StepGable", on(0, H, -d / 2 + 0.4), {s = s, color = wall, solid = true})
			pc("StepCope", on(0, H, -d / 2 + 0.4), {s = s})
		end
	elseif kind == "Side" then
		r = o.rise or d * 0.5
		gable(d, w, r, H, PI / 2)
		pc("Gable_" .. top, on(0, H - 0.5, 0, 90), {s = V((d + 2.4) / 10, (r + 1.3) / 10, (w + 1) / 10), solid = true})
		bl(V(4.4, 4.4, 5), on(0, H + 2.4, -d / 2 + 3.4), wall, mat) -- dormer
		pc("Gable_" .. top, on(0, H + 4.2, -d / 2 + 3.2), {s = V(0.62, 0.3, 0.62)})
		pc("Win" .. (rng:NextNumber() < 0.5 and "Lit" or ""), on(0, H + 2.5, -d / 2 + 0.88), {s = 0.8})
	elseif kind == "Barn" then
		bl(V(w * 0.74, r * 0.6, d), on(0, H + r * 0.3, 0), wall, mat)
		for s = -1, 1, 2 do
			wedge(V(d, r * 0.6, w * 0.13), on(s * w * 0.435, H + r * 0.3, 0) * A(0, -s * PI / 2, 0), wall, mat)
			wedge(V(d, r * 0.36, w * 0.37), on(s * w * 0.185, H + r * 0.78, 0) * A(0, -s * PI / 2, 0), wall, mat)
		end
		pc("Barn_" .. top, on(0, H - 0.4, 0), {s = V((w + 1.8) / 10, (r + 1) / 10, (d + 2) / 10), solid = true})
	else
		pc("Hip_" .. top, on(0, H + 0.3, 0), {s = V((w + 1.4) / 10, r / 10, (d + 1.6) / 10), solid = true})
	end
	if kind == "Gable" or kind == "Barn" or kind == "Step" then pc("Round" .. (rng:NextNumber() < 0.6 and "Lit" or ""), on(0, H + r * 0.36, -d / 2 - (kind == "Step" and 0.2 or 0.02))) end
	pc("Chimney", on(w * 0.3 * (count % 2 == 0 and 1 or -1), H + r * 0.72, d * 0.2), {solid = true})
	-- windows
	local function pane(k, px, pz, ry, plain)
		local lit = rng:NextNumber() < 0.45 and "Lit" or ""
		pc(plain and "Win" .. lit or "Shut" .. lit .. "_" .. shut, on(px, F * (k - 1) + 4.7, pz, ry))
		if not plain and not (o.sign and k == 2) and rng:NextNumber() < 0.45 then pc("FlowerBox", on(px, F * (k - 1) + 2.35, pz), {small = true, top = true}) end
	end
	local gap = w * 0.25
	for k = 2, n do for s = -1, 1, 2 do pane(k, s * gap, -d / 2 - 0.02) end end
	for k = 1, n do for s = -1, 1, 2 do if not (k == 1 and s == -1) then pane(k, s * gap, d / 2 + 0.02, 180, true) end end end
	if o.side then for k = 1, n do for q = -1, 1, 2 do pane(k, o.side * (w / 2 + 0.02), q * d * 0.25, o.side == 1 and -90 or 90) end end end
	pc("Door_" .. (o.door or shut), on(-gap, 0, d / 2 + 0.42, 180))
	-- ground floor front
	if not o.open then
		if o.shop then
			pc("Door_" .. (o.door or o.shop), on(-w / 2 + 2.9, 0, -d / 2 - 0.42))
			pc("Shop_" .. o.shop, on(w / 2 - 5, 0, -d / 2 - 0.42), {s = V(min(1, (w - 5.4) / 9), 1, 1)})
			if o.awn then pc("Awning_" .. o.awn, on(w / 2 - 5, 8.3, -d / 2 - 0.3), {s = V(min(1, (w - 5.4) / 9), 1, 0.9)}) end
		else
			local s = count % 2 == 0 and 1 or -1
			pc("Door_" .. (o.door or shut), on(s * gap, 0, -d / 2 - 0.42))
			pane(1, -s * gap, -d / 2 - 0.02)
		end
	elseif o.awn then
		pc("Awning_" .. o.awn, on(0, 10.2, -d / 2 - 0.2), {s = V((w + 0.6) / 9, 1, 1.05)})
	end
	if o.sign then -- a name in wooden letters, and a picture hanging over the street
		plank(on(0, o.open and 10.5 or 9.75, -d / 2 - (o.open and 2.5 or 0.55)), o.sign, 1.05, o.shop or o.awn or "navy", w - 1)
		if ICON[o.sign] then pc("Sign_" .. ICON[o.sign], on(-(w / 2 - 0.4), 12.4, -d / 2 - 0.1)) end
	end
	if o.ivy then
		for k = 1, 3 do bl(V(2.2 + k % 2, 5, 0.5), on(o.ivy * (w / 2 - 1), 3 + k * 4.4, -d / 2 - 0.2) * A(0, 0, k * 0.12), shade(rgb(78, 132, 72), rng:NextNumber(-0.1, 0.1)), "leaf", {soft = true}) end
	end
	return cf, on
end

---------------------------------------------------------------- the town, part by part
local BROLLIES = {"red", "yellow", "teal", "pink", "blue", "orange", "purple", "green"}
local function sky(x0, x1, z0, z1, y, cols, rows) -- umbrellas hanging over a street
	local k = 0
	for r = 1, rows do
		for c = 1, cols do
			k += 1
			local x, z = x0 + (x1 - x0) * (c - 0.5) / cols, z0 + (z1 - z0) * (r - 0.5) / rows
			pc("Brolly_" .. BROLLIES[(k * 3 + r) % 8 + 1], at(x + ((r % 2) - 0.5) * 1.6, y + ((k * 7) % 3) * 0.7, z) * A(rng:NextNumber(-0.16, 0.16), rng:NextNumber(0, 6), rng:NextNumber(-0.16, 0.16)), {small = true, s = 0.95, top = k % 2 == 0})
		end
		local za = z0 + (z1 - z0) * (r - 0.5) / rows
		bl(V(x1 - x0 + 1, 0.1, 0.1), at((x0 + x1) / 2, y + 2.6, za), rgb(70, 64, 70), "flat", {soft = true, small = true, top = true})
	end
end
local function lowerTown()
	slab(10, 116, -98, 44, 5, 15, PAVE)
	slab(10, 20, 44, 58, 5, 15, PAVE)
	slab(10, 116, 58, 98, 5, 15, PAVE)
	-- pale stones along the water
	for k = 0, 23 do local z = -94 + k * 8.18 if abs(z - 51) > 8 and abs(z) > 7 then bl(V(2.2, 1, 7.9), at(115.2, 5.05, z), shade(EDGE, (k % 2) * 0.05 - 0.03), "flat") end end
	for k = 0, 11 do for _, z in {43.1, 58.9} do local x = 24 + k * 7.6 if abs(x - 74) > 9 and abs(x - 108) > 9 then bl(V(7.4, 0.9, 1.8), at(x, 5.05, z), shade(EDGE, (k % 2) * 0.05 - 0.03), "flat") end end end
	for k = 0, 9 do local z = -88 + k * 18.5 if abs(z - 51) > 9 and abs(z) > 9 then pc("Bollard", at(113.4, 5, z), {solid = true}) end end
	pc("Bridge", at(74, 5, 51), {solid = true})
	pc("Bridge", at(108, 5, 51), {solid = true})
	-- steps into the water, so nobody gets stuck swimming
	for _, z in {-92, 92} do stairs(at(126, -3.6, z, 90), 7, 1.25, 1.08, 8, 1) end
	stairs(at(30, -3.6, 46.6, 90), 5, 1.25, 1.08, 8, 1) -- and one in the canal
	-- row on the quay and row behind it
	house(90, 5, -58, -90, {w = 14, n = 3, wall = "butter", roof = "Step", top = "rust", shut = "teal"})
	house(91, 5, -73, -90, {w = 14.6, d = 18, n = 3, wall = "white", mat = "planks", roof = "Side", top = "navy", shut = "navy", shop = "navy", sign = "Harbour Office"})
	house(90, 5, -88.5, -90, {w = 15, n = 2, wall = "clay", roof = "Barn", top = "brown", shut = "green", shop = "green", awn = "green", sign = "Dry Goods", side = -1, rise = 11})
	house(90, 5, 67, -90, {w = 14.6, n = 4, wall = "coral", roof = "Gable", top = "slate", shut = "white", shop = "red", awn = "red", sign = "The Anchor", side = -1})
	house(90, 5, 82.5, -90, {w = 14.6, n = 3, wall = "sky", mat = "planks", roof = "Gable", top = "plum", shut = "white", side = 1, ivy = 1})
	house(58, 5, -58, -90, {w = 14, n = 3, wall = "aqua", roof = "Gable", top = "brown", shut = "white", ivy = -1})
	house(58, 5, -73, -90, {w = 14.6, n = 4, wall = "rose", roof = "Hip", top = "plum", shut = "white", shop = "white", awn = "navy", sign = "Wet Socks"})
	house(58, 5, -88.5, -90, {w = 15, n = 3, wall = "cream", trim = DARK, mat = "flat", roof = "Gable", top = "rust", shut = "red", side = -1})
	house(58, 5, 67, -90, {w = 14.6, n = 3, wall = "lilac", mat = "planks", roof = "Side", top = "teal", shut = "gold", side = -1})
	house(58, 5, 82.5, -90, {w = 14.6, n = 2, wall = "sage", roof = "Gable", top = "slate", shut = "red", side = 1, rise = 11})
	-- shops around the square
	local _, on = house(58, 5, 36, 0, {w = 15, d = 14, n = 3, wall = "coral", mat = "planks", roof = "Side", top = "teal", shut = "white", open = true, awn = "red", sign = "Brolly & Sons", side = 1, rise = 7})
	for k = 1, 5 do
		pc("Brolly_" .. BROLLIES[k], on(-6 + k * 2.4, 6.4, 1.2) * A(rad(70), 0, rad(k * 9)), {s = 0.5, small = true})
		model("Closed" .. (k % 3 + 1), on(-6 + k * 2.4, 5.6, -5.9) * A(0, 0, rad(80 + k * 4)), 0.5, nil, true)
	end
	local spot = S.block(FAST.up, "ShopSpot", V(1, 1, 1), on(0, 5.4, -6.6), WOOD, "flat", false)
	spot.Transparency, spot.CanQuery = 1, false
	local pr = Instance.new("ProximityPrompt")
	pr.Name, pr.ActionText, pr.ObjectText, pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.Parent = "ShopPrompt", "Umbrellas", "Brolly & Sons", 12, false, spot
	house(90, 5, 36, 0, {w = 15, d = 14, n = 3, wall = "butter", roof = "Gable", top = "teal", shut = "teal", shop = "teal", awn = "teal", sign = "Soggy Biscuit", side = -1})
	_, on = house(58, 5, -43, 180, {w = 15, d = 15, n = 3, wall = "white", roof = "Gable", top = "rust", shut = "red", open = true, awn = "gold", sign = "Crumb & Cloud", side = -1})
	for k = 1, 4 do pc("Crate_bread", on(-6.5 + k * 2.7, 4.9, -6.1), {s = 0.8, small = true}) end
	_, on = house(90, 5, -43, 180, {w = 15, d = 15, n = 3, wall = "sky", roof = "Barn", top = "navy", shut = "navy", open = true, awn = "navy", sign = "Dripping Net", side = 1})
	for k = 1, 4 do pc("Crate_fish", on(-6.5 + k * 2.7, 4.9, -6.1), {s = 0.8, small = true}) end
	-- the market under one enormous umbrella
	bl(V(1.5, 24, 1.5), at(74, 16, -17), DARK, "bark")
	pc("RedBig", at(74, 25.5, -17) * A(rad(3), 0, rad(-3)), {s = 1.45, solid = true})
	stall("Stall_teal", at(74, 5, -5.6, 180))
	stall("Stall_gold", at(62, 5, -17, 90))
	stall("Stall_green", at(86, 5, -17, -90))
	for k, n in {"Crate_apples", "Crate_lemons", "Crate_plums"} do
		pc(n, at(71 + k * 1.6 - 0.2, 8.2, -4.9, 180), {s = 0.75, small = true})
		pc(n, at(61.4, 8.2, -20.6 + k * 1.8, 90), {s = 0.75, small = true})
		pc(k == 2 and "Crate_fish" or n, at(86.8, 8.2, -20.4 + k * 1.7, -90), {s = 0.75, small = true})
	end
	for _, e in {{66.5, -25}, {69, -26.5}, {81.5, -25.5}, {67.5, -9}} do pc("Crate", at(e[1], 5, e[2], e[1] * 7), {solid = true, s = 0.85, small = true}) end
	for k, e in {{"Crate_plums", 66.5, -25}, {"Crate_apples", 81.5, -25.5}} do pc(e[1], at(e[2], 7.6, e[3], k * 40), {s = 0.9, small = true}) end
	-- rings of paving around the big puddle
	for r = 1, 2 do
		local d, n = 11.4 + r * 3.1, 14 + r * 4
		for k = 1, n do bl(V(d * 6.283 / n - 0.3, 0.6, 2.9), at(80, 4.86, 15) * A(0, k / n * PI * 2, 0) * C(0, 0, d) * A(0, 0, rad(rng:NextNumber(-1, 1))), shade(r == 1 and WALLS or EDGE, rng:NextNumber(-0.1, 0.06)), "brick", {name = "Paving"}) end
	end
	for _, e in {{99.5, -31}, {99.5, 26.5}, {51, -31}, {51, 26.5}, {101, -66}, {101, 75}, {69, -80}, {79, 90}, {34, 20}, {34, -20}, {101, 4.5}, {101, -8}} do lamp(e[1], 5, e[2], e[1] < 60) end
	for _, e in {{65.5, 15, -90}, {94.5, 15, 90}, {104, -52, -90}, {104, 34, -90}, {27, 32, 0}} do pc("Bench", at(e[1], 5, e[2], e[3]), {solid = true, small = true}) end
	for _, e in {{48, -8, 90}, {48, 8, 90}, {99.6, -24, 90}, {99.6, 20, 90}, {82, -80.5, 90}, {80.6, 62, 90}, {24, 38, 0}, {26, -90, 0}} do pc("Planter", at(e[1], 5, e[2], e[3]), {solid = true, small = true}) end
	for _, e in {{87, 25.5}, {93.5, 25}, {105, 30}, {105, 39}} do pc("Table", at(e[1], 5, e[2], e[1] * 11), {solid = true, small = true}) end
	for _, e in {{88, 27}, {104.6, 34.6}} do pc("Brolly_" .. (e[1] < 90 and "teal" or "red"), at(e[1], 10.3, e[2]), {s = 2.1, small = true}) bl(V(0.25, 5.4, 0.25), at(e[1], 7.7, e[2]), DARK, "bark", {small = true, soft = true}) end
	sky(67, 81, -96, -52, 21, 2, 8)
	sky(67, 81, 61, 96, 21, 2, 6)
	for _, e in {{74, -33.5, 24}, {74, 28, 24}} do pc("Bunting", at(e[1], e[3], e[2]), {small = true}) end
	for k = -1, 1, 2 do pc("Bunting", at(100, 22, k * 18, 90), {small = true, s = V(1.3, 1, 1)}) end
	-- canal: waterfall out of the terrace, mill wheel, little boats
	bl(V(2, 7, 11), at(18.4, 11, 51), WALLS, "brick")
	bl(V(2.2, 5, 7.6), at(18.7, 11.2, 51), rgb(34, 52, 70), "flat")
	bl(V(1, 12, 6.4), at(20.2, 6, 51), rgb(170, 226, 246), "glass", {name = "Falls", soft = true}).Transparency = 0.35
	bl(V(3, 0.6, 9), at(21.6, 0.3, 51), rgb(240, 250, 254), "flat", {name = "Foam", soft = true}).Transparency = 0.3
	local wheel = kit.MillWheel:Clone()
	local hub = at(38, 3.6, 51)
	wheel.CFrame, wheel.Name, wheel.Parent = hub * C(kit.MillWheel:GetAttribute("Mid")), "Turn", FAST.up
	wheel:SetAttribute("Hub", hub)
	wheel:SetAttribute("Speed", 0.5)
	for _, z in {45.5, 56.5} do bl(V(1.6, 10, 1.6), at(38, 0.6, z), DARK, "bark") end
	bl(V(1.2, 1.2, 14), at(38, 3.6, 52), DARK, "bark")
	house(36, 5, 64.5, 0, {w = 12, d = 9, n = 2, wall = "cream", trim = DARK, mat = "flat", roof = "Gable", top = "brown", shut = "green", side = 1, rise = 6})
	pc("Rowboat", at(92, 0.4, 47.6, 86), {solid = true})
	pc("Rowboat", at(60, 0.4, 54.6, -94), {solid = true, color = nil})
	pc("Rowboat", at(48.5, 0.4, 47.4, 80), {solid = true})
end

local function upperTown()
	slab(-62, 18, -90, 90, 17, 14, PAVE2)
	for _, e in {{V(0.8, 12, 180), 17.6, 11, 0}, {V(80, 12, 0.8), -22, 11, -89.6}, {V(80, 12, 0.8), -22, 11, 89.6}} do S.block(FAST.down, "Paved", e[1], mirror(at(e[2], e[3], e[4])), WALLS, "brick") end
	-- the big wall: pale cap, buttresses, dark arches
	bl(V(2, 1, 180), at(17.4, 17.05, 0), EDGE, "flat", {top = true})
	for k = -5, 5 do
		local z = k * 16.4
		if abs(z) > 14 and abs(abs(z) - 74) > 6 and abs(z - 51) > 9 then
			bl(V(2.2, 12, 3), at(18.6, 11, z), shade(WALLS, -0.08), "brick")
			if abs(z + 8.2) > 14 and abs(abs(z + 8.2) - 74) > 7 and abs(z + 8.2 - 51) > 9 then
				bl(V(0.5, 6.5, 6), at(18.1, 8.2, z + 8.2), rgb(62, 66, 84), "flat")
				bl(V(0.5, 6, 6), at(18.1, 11.4, z + 8.2), rgb(62, 66, 84), "flat").Shape = Enum.PartType.Cylinder
				bl(V(0.4, 7.4, 7.4), at(18.02, 11.4, z + 8.2), EDGE, "flat").Shape = Enum.PartType.Cylinder
				bl(V(0.4, 6.6, 7.4), at(18.02, 8.1, z + 8.2), EDGE, "flat")
				pc("RoundLit", at(18.6, 11.4, z + 8.2, -90), {s = 0.8})
			end
		end
	end
	local foot = at(42, 5, 0, 90)
	stairs(foot, 18, 1.6, 0.8, 15, 1)
	banister(foot, 18, 1.6, 0.8, 15)
	for s = -1, 1, 2 do
		local side = at(42, 5, s * 74, 90)
		stairs(side, 7.6, 1.6, 0.8, 15, 1)
		banister(side, 7.6, 1.6, 0.8, 15)
		for k = 0, 4 do pc("Rail", at(17.2, 17.4, s * (16.6 + k * 10.2), 90), {solid = true}) end
		pc("Rail", at(17.2, 17.4, s * 65.2, 90), {solid = true, s = V(0.72, 1, 1)})
		pc("Rail", at(17.2, 17.4, s * 85, 90), {solid = true, s = V(0.9, 1, 1)})
	end
	-- two rows of tall houses with a street between them
	local C1 = {
		{18.5, "mint", "brick", "Gable", "plum", "white", 3, "gold", "gold", "Puddle Post"}, {33.5, "butter", "planks", "Side", "rust", "teal", 4}, {48.5, "rose", "brick", "Step", "slate", "white", 3, "white", "teal", "Drizzle & Co"}, {63, "sky", "planks", "Gable", "navy", "white", 4},
		{-18.5, "clay", "brick", "Step", "teal", "white", 3, "green", "green", "Mizzle Books"}, {-33.5, "cream", "flat", "Gable", "rust", "green", 4, nil, nil, nil, DARK}, {-48.5, "lilac", "planks", "Hip", "slate", "white", 3}, {-63, "coral", "brick", "Gable", "brown", "teal", 3},
	}
	for _, e in C1 do house(1, 17, e[1], -90, {w = 14.4, d = 18, wall = e[2], mat = e[3], roof = e[4], top = e[5], shut = e[6], n = e[7], shop = e[8], awn = e[9], sign = e[10], trim = e[11], side = abs(e[1]) == 63 and (e[1] > 0 and 1 or -1) or abs(e[1]) == 18.5 and (e[1] > 0 and -1 or 1) or nil}) end
	house(1, 17, 85, -90, {w = 11, d = 16, n = 2, wall = "sage", mat = "planks", roof = "Gable", top = "teal", shut = "white", side = 1})
	house(1, 17, -85, -90, {w = 11, d = 16, n = 2, wall = "aqua", mat = "brick", roof = "Gable", top = "rust", shut = "white", side = -1})
	local C2 = {
		{16.5, "sky", "brick", "Hip", "navy", "white", 3, "navy", "navy", "Tick & Drip"}, {31.5, "coral", "planks", "Gable", "slate", "white", 4}, {46.5, "white", "brick", "Side", "rust", "red", 3, "red", "red", "Hot Soup"}, {61.5, "sage", "brick", "Barn", "brown", "gold", 3}, {77, "lilac", "planks", "Gable", "plum", "white", 4},
		{-16.5, "butter", "brick", "Hip", "rust", "green", 3, "teal", "teal", "Dry Attic"}, {-31.5, "aqua", "planks", "Gable", "navy", "white", 4}, {-46.5, "cream", "flat", "Side", "brown", "navy", 3, nil, nil, nil, DARK}, {-61.5, "coral", "brick", "Step", "slate", "white", 3}, {-77, "mint", "planks", "Gable", "teal", "white", 4},
	}
	for _, e in C2 do house(-31, 17, e[1], -90, {w = 14.4, d = 18, wall = e[2], mat = e[3], roof = e[4], top = e[5], shut = e[6], n = e[7], shop = e[8], awn = e[9], sign = e[10], trim = e[11], side = abs(e[1]) == 77 and (e[1] > 0 and 1 or -1) or abs(e[1]) == 16.5 and (e[1] > 0 and -1 or 1) or nil}) end
	sky(-22, -8, 14, 84, 33, 2, 12)
	sky(-22, -8, -84, -14, 33, 2, 12)
	for _, e in {{14.5, 12, true}, {14.5, -12, true}, {-10.5, 10}, {-19.5, -10}, {-10.5, 72}, {-19.5, -55}, {-44, 12, true}, {-44, -12}, {-45, 60}, {-45, -60}} do lamp(e[1], 17, e[2], e[3]) end
	for _, e in {{14, 30, 90}, {14, -42, 90}, {-10.6, -26, 90}, {-19.6, 40, -90}, {-58.5, 29, -90}, {-56, -40, -90}} do pc("Bench", at(e[1], 17, e[2], e[3]), {solid = true, small = true}) end
	for _, e in {{12, 42}, {12, -28}, {12, 57}, {12, -56}, {-10.4, 26}, {-19.6, -40}, {-46, 28}, {-46, -28}} do pc("Planter", at(e[1], 17, e[2], 90), {solid = true, small = true}) end
	for _, z in {24, 66, -24, -54} do pc("Laundry", at(-49, 32, z), {small = true, s = V(1.2, 1, 1)}) end
	for _, e in {{-52, 20}, {-52, -20}, {-54, 58}, {-54, -58}, {-50, 80}, {-50, -80}} do
		bl(V(7, 1.4, 7), at(e[1], 17.5, e[2]), WALLS, "brick")
		bl(V(6, 0.4, 6), at(e[1], 18.2, e[2]), rgb(110, 84, 60), "flat")
		model("Tree" .. rng:NextInteger(1, 3), at(e[1], 17.8, e[2], rng:NextNumber(0, 360)), 0.75)
	end
end

local function hill() -- the rain clock
	local foot = at(-61, 17, 0, 90)
	stairs(foot, 12, 1.45, 0.79, 14, 2)
	banister(foot, 12, 1.45, 0.79, 14)
	sh("Hex", V(50, 9, 50), at(-105, 23.6, 0), WALLS, "brick")
	sh("Hex", V(46, 0.5, 46), at(-105, 28.1, 0), PAVE2, "brick")
	local cf = at(-107, 28.2, 0, -90)
	local function on(x, y, z, ry) return cf * C(x, y, z) * A(0, rad(ry or 0), 0) end
	local white, trim = rgb(246, 236, 214), rgb(206, 178, 140)
	bl(V(34, 1.4, 22), on(0, 0.7, 2), WALLS, "brick")
	bl(V(30, 14, 17), on(0, 7, 3), white, "brick")
	for x = -1, 1, 2 do for z = -1, 1, 2 do bl(V(1.6, 14, 1.6), on(x * 14.6, 7, 3 + z * 8.1), trim, "brick") end end
	bl(V(31.4, 1, 18.4), on(0, 14.2, 3), CREAM, "flat")
	pc("Hip_teal", on(0, 14.6, 3), {s = V(3.3, 0.9, 2.1), solid = true})
	for s = -1, 1, 2 do
		for k = 0, 1 do pc("Wide" .. (k == 0 and "Lit" or ""), on(s * 10.6, 4.4 + k * 5.6, -5.52)) end
		for q = -1, 1, 2 do pc("WideLit", on(s * 15.02, 7, 3 + q * 4, s == 1 and -90 or 90)) end
	end
	-- the tower
	bl(V(13, 38, 13), on(0, 19, -3), white, "brick")
	for x = -1, 1, 2 do for z = -1, 1, 2 do bl(V(1.8, 38, 1.8), on(x * 5.9, 19, -3 + z * 5.9), trim, "brick") end end
	for _, y in {14.4, 20.6, 37.6} do bl(V(14.6, 1, 14.6), on(0, y, -3), CREAM, "flat") end
	pc("Door_teal", on(0, 1.2, -9.52), {s = 1.35})
	pc("RoundLit", on(0, 17.4, -9.6), {s = 1.2})
	plank(on(0, 12.6, -9.9), "Weather Hall", 1.1, "teal", 12.4)
	for k, e in {{0, 29, -9.7, 0}, {-6.7, 29, -3, 90}, {6.7, 29, -3, -90}} do
		local face = on(e[1], e[2], e[3], e[4])
		pc("ClockFace", face, {s = 1.12})
		for j, b in {{V(0.7, 4.4, 0.35), 1.7}, {V(1.5, 1.1, 0.36), 3.6}} do -- the hand; the game turns it
			local h = S.block(FAST.up, "ClockHand", b[1], face * C(0, b[2], -0.7 - j * 0.01), rgb(206, 62, 58), "flat", false)
			h:SetAttribute("Hub", face)
		end
		bl(V(1.3, 1.3, 0.7), face * C(0, 0, -0.75), rgb(240, 200, 110), "flat", {soft = true})
	end
	-- the bell under a striped umbrella
	for x = -1, 1, 2 do for z = -1, 1, 2 do bl(V(1.5, 9, 1.5), on(x * 5.4, 42.6, -3 + z * 5.4), trim, "brick") end end
	bl(V(13.6, 0.9, 13.6), on(0, 47.2, -3), CREAM, "flat")
	sh("Taper", V(5, 5, 5), on(0, 43.6, -3), rgb(236, 190, 92), "flat", {name = "Bell"})
	sh("Hex", V(6, 0.8, 6), on(0, 41, -3), rgb(214, 166, 80), "flat", {name = "Bell"})
	pc("RedBig", on(0, 48.4, -3), {s = 1.2, solid = true})
	bl(V(0.4, 5, 0.4), on(0, 56.6, -3), IRON, "flat")
	S.put(FAST.up, "Puddle Perch", on(0, 59.4, -3, 90), 0.8, function(p) S.style(p, "flat", rgb(244, 200, 96)) end)
	lamp(-86, 28.4, 13, true)
	lamp(-86, 28.4, -13, true)
	for _, z in {-19, 19} do pc("Bench", at(-108, 28.4, z, z > 0 and 180 or 0), {solid = true, small = true}) pc("Planter", at(-93, 28.4, z, 90), {solid = true, small = true}) end
end

local function harbour()
	-- the main pier
	for k = 0, 23 do
		local x = 117.4 + k * 2.55
		local y = k < 4 and 4.7 - k * 0.32 or 3.4
		bl(V(2.4, 0.5, 11), at(x, y, 0, rng:NextNumber(-1, 1)), shade(WOOD, rng:NextNumber(-0.1, 0.1)), "planks", {name = "Dock"})
		if k % 4 == 3 then for s = -1, 1, 2 do bl(V(1.1, 13, 1.1), at(x, -1.6, s * 5.6), DARK, "bark") end end
	end
	for k = 0, 4 do bl(V(2.4, 0.5, 30), at(178.6 + k * 2.55, 3.4, 0), shade(WOOD, rng:NextNumber(-0.1, 0.1)), "planks", {name = "Dock"}) end
	for _, z in {-14, 14} do for _, x in {179, 189} do bl(V(1.1, 13, 1.1), at(x, -1.6, z), DARK, "bark") end end
	lamp(182, 3.6, 13)
	lamp(182, 3.6, -13)
	lamp(140, 3.6, -5)
	lamp(160, 3.6, 5)
	-- the welcome sign
	for s = -1, 1, 2 do
		bl(V(1.5, 15, 1.5), at(118, 12, s * 7.4), DARK, "bark")
		pc("Brolly_" .. (s == 1 and "yellow" or "teal"), at(118, 20.4, s * 7.4), {s = 1.3})
	end
	plank(at(118, 17, 0, -90), "Port Mizzle", 1.9, "teal", 15.4)
	local back = Letters.word("Mind the puddles", 0.95, CREAM)
	back.CFrame = at(118, 17, 0, 90) * C(0, 0, -0.34)
	add(back)
	-- where your boat turns up
	local spot = S.block(FAST.up, "BoatSpot", V(6, 1, 10), at(152, 0.5, 16, -90), WOOD, "flat", false)
	spot.Transparency, spot.CanQuery = 1, false
	spot:SetAttribute("Stand", (at(152, 6, 3)).Position)
	plank(at(146, 8.9, 4.6, 90), "Boats", 1.1, "red", 8, true)
	bl(V(0.5, 6, 0.5), at(146, 6.4, 4.9), DARK, "bark", {small = true})
	-- things on the pier
	for _, e in {{186, -9, 1}, {184, -11, 0.8}, {126, 3.6, 0.8}, {170, -3.6, 0.9}} do pc("Crate", at(e[1], e[1] < 122 and 4.6 or 3.65, e[2], e[1] * 3), {solid = true, s = e[3], small = true}) end
	for _, e in {{188, 9}, {185.6, 10.6}, {128.6, -3.8}, {112, -34}, {110, -36.5}, {111.5, 22}} do model("Barrel", at(e[1], e[1] > 117 and 3.6 or 5, e[2], e[1] * 9), 1, nil, true) end
	pc("Crate_fish", at(186, 6.65, -9, 20), {s = 1, small = true})
	-- moored sailing boats
	for k, e in {{150, -14, 88}, {168, -15, 93}} do
		for _, p in RS.Boats.Driftwood:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "Root" and p.Name ~= "Seat" then
				local q = p:Clone()
				for _, c in q:GetChildren() do if not c:IsA("Light") then c:Destroy() end end
				q.Anchored, q.CFrame, q.CanQuery = true, at(e[1], 0.1, e[2], e[3]) * p.CFrame, p.Name == "Solid"
				if q.Name == "Sail" then q.Color = shade(k == 1 and rgb(120, 180, 200) or rgb(244, 204, 110), rng:NextNumber(-0.08, 0.05)) end
				q.Parent = FAST.up
			end
		end
	end
	-- crane
	local cr = at(107, 5, -91)
	bl(V(5, 7, 5), cr * C(0, 3.5, 0), WOOD, "planks")
	bl(V(1.5, 24, 1.5), cr * C(0, 14, 0), DARK, "bark")
	bl(V(26, 1.3, 1.3), cr * C(8, 24, 0) * A(0, 0, rad(16)), DARK, "bark")
	bl(V(12, 0.8, 0.8), cr * C(4.4, 18.6, 0) * A(0, 0, rad(56)), DARK, "bark", {soft = true})
	bl(V(0.25, 15, 0.25), cr * C(20, 20.4, 0), rgb(90, 80, 74), "flat", {soft = true, top = true})
	pc("Crate", cr * C(20, 10, 0) * A(0, 0.4, 0), {s = 1.4, solid = true})
	-- breakwater and harbour light
	for k = 0, 8 do
		local t = k / 8
		local s = 13 + (k * 5 % 4)
		sh("Boulder", V(s, s * 0.8, s), at(150 + 26 * t + sin(k * 2) * 2, 0.4 + (k % 3) * 0.7, 106 - 32 * t) * A(k, k * 1.7, 0), shade(ROCK, rng:NextNumber(-0.12, 0.05)), "rock", {name = "Breakwater"})
	end
	sh("Hex", V(24, 16, 24), at(178, -3, 66), WALLS, "brick")
	local L = at(178, 5, 66)
	for k = 0, 3 do sh("Taper", V(13.5 - k * 1.5, 9.4, 13.5 - k * 1.5) * V(1, 1, 1), L * C(0, 4.6 + k * 8.6, 0), k % 2 == 0 and rgb(214, 80, 72) or rgb(248, 242, 230), "brick", {name = "Light"}) end
	sh("Hex", V(10, 0.9, 10), L * C(0, 35.6, 0), IRON, "flat")
	local glow = sh("Hex", V(5, 5, 5), L * C(0, 38.4, 0), rgb(255, 232, 160), "neon", {name = "Glow"})
	light(glow, 60, rgb(255, 224, 150), 1.4)
	pc("GoldBig", L * C(0, 41.4, 0), {s = 0.75, solid = true})
	pc("Door_white", L * C(0, 0, -5.6), {s = 1.1})
	local hb = L * C(0, 38.4, 0) * A(rad(-90), 0, 0)
	for s = -1, 1, 2 do
		local beam = S.block(FAST.up, "Turn", V(46, 2.6, 2.6), hb * C(s * 26, 0, 0), rgb(255, 240, 180), "neon", false)
		beam.Transparency, beam.CastShadow, beam.CanQuery = 0.86, false, false
		beam:SetAttribute("Hub", hb)
		beam:SetAttribute("Speed", 0.3)
	end
end

local KEEP = {{-146, 44, 18}, {-128, -72, 17}, {40, 134, 22}, {0, 139, 13}, {84, -121, 13}, {50, -127, 13}, {16, -125, 12}, {-22, -124, 12}, {-105, 0, 32}, {178, 66, 20}}
local cast = RaycastParams.new()
cast.FilterType = Enum.RaycastFilterType.Include
local function drop(x, z)
	local hit = workspace:Raycast(at(x, 160, z).Position, V(0, -220, 0), cast)
	return hit and hit.Position, hit and hit.Normal
end
local function free(x, z, r)
	for _, s in STONE do if x > s[1] - r and x < s[2] + r and z > s[3] - r and z < s[4] + r then return false end end
	if x > -86 - r and x < -58 and abs(z) < 10 + r then return false end
	if abs(x - 74) < 6 + r and z > 90 then return false end -- the path to the park
	for _, k in KEEP do if sqrt((x - k[1]) ^ 2 + (z - k[2]) ^ 2) < k[3] + r then return false end end
	return true
end
local function scatter(n, gap, lo, hi, fn)
	local done = 0
	for _ = 1, n * 40 do
		if done >= n then break end
		local a = rng:NextNumber(-PI, PI)
		local d = sqrt(rng:NextNumber(lo * lo, hi * hi)) * coast(a)
		local x, z = cos(a) * d, sin(a) * d
		if free(x, z, gap) then
			local p, nrm = drop(x, z)
			if p and p.Y > 1.7 and nrm.Y > 0.74 then
				table.insert(KEEP, {x, z, gap})
				done += 1
				fn(p, C(p) * A(0, rng:NextNumber(0, 6.28), 0), done)
			end
		end
	end
end
local function leaves(...)
	local cols = {...}
	return function()
		local base = cols[rng:NextInteger(1, #cols)]
		return function(p) if p.Name == "Leaf" or p.Name == "Leaves" then S.style(p, "leaf", shade(base, rng:NextNumber(-0.12, 0.08))) end end
	end
end
local function outskirts()
	for _, walk in WALKS do for _, p in walk do table.insert(KEEP, {p[1], p[2], 5}) end end
	cast.FilterDescendantsInstances = {FAST.ground}
	-- cottages with gardens
	for k, e in {{84, -121, 172, "white", "brown", "red", 6}, {50, -127, 186, "sage", "rust", "white", 6.6}, {16, -125, 178, "butter", "plum", "green", 7.6}, {-22, -124, 190, "rose", "slate", "white", 9.5}} do
		local _, on = house(e[1], e[7], e[2], e[3], {w = 13, d = 11, n = 1, wall = e[4], mat = k % 2 == 0 and "planks" or "brick", roof = "Gable", top = e[5], shut = e[6], rise = 9, side = 1})
		for q = 0, 5 do bl(V(0.5, 2.4, 0.5), on(-9 + q * 3.6, 0.9, -12), CREAM, "flat", {small = true, top = true}) end
		for q = 0, 1 do bl(V(18.4, 0.35, 0.3), on(0, 1 + q * 0.8, -12), CREAM, "flat", {small = true, top = true}) end
		for q = 1, 3 do pc("Planter", on(-9 + q * 1.4, 0, -8 + q * 2.2, 90), {small = true, top = true, s = 0.8}) end
	end
	-- the park
	local g = at(0, 7, 139)
	sh("Hex", V(20, 1.6, 20), g * C(0, 0.3, 0), PAVE2, "brick")
	for k = 0, 5 do bl(V(0.7, 11, 0.7), g * A(0, k * PI / 3, 0) * C(0, 6, 8.2), CREAM, "flat") end
	pc("TealBig", g * C(0, 11.6, 0), {s = 1.02, solid = true})
	for k = 0, 2 do pc("Bench", g * A(0, k * PI * 2 / 3 + 0.5, 0) * C(0, 1.1, 5.4), {solid = true, small = true}) end
	for _, e in {{62, 128, 70}, {20, 120, -10}, {58, 150, 140}} do pc("Bench", at(e[1], 6, e[2], e[3]), {solid = true, small = true}) end
	lamp(61, 6, 136, true)
	lamp(19, 6.2, 131)
	for k = 0, 9 do -- stepping stones from the lane to the puddle
		local t = k / 9
		local p = drop(74 - 14 * t ^ 1.6, 102 + 30 * t)
		if p then bl(V(3.4, 0.7, 2.6), C(p + V(0, 0.02, 0)) * A(0, k * 0.7, 0), shade(EDGE, (k % 3) * 0.04 - 0.05), "brick", {name = "Paving", top = true}) end
	end
	local green = leaves(rgb(82, 140, 72), rgb(98, 154, 76), rgb(70, 124, 74))
	local bloom = leaves(rgb(240, 160, 186), rgb(246, 190, 120), rgb(236, 120, 110))
	scatter(26, 8, 0.3, 0.86, function(_, cf, k) model("Tree" .. rng:NextInteger(1, 3), cf - V(0, 0.6, 0), rng:NextNumber(0.8, 1.3), (k % 3 == 0 and bloom or green)(), k % 3 == 1) end)
	scatter(12, 6, 0.62, 0.95, function(_, cf, k) model("Palm", cf - V(0, 0.5, 0), rng:NextNumber(0.85, 1.25), nil, k % 2 == 0) end)
	scatter(16, 3.5, 0.3, 0.9, function(_, cf) model("Bush", cf, rng:NextNumber(0.7, 1.2), green(), true) end)
	scatter(10, 5, 0.5, 0.97, function(_, cf) model("Rock" .. rng:NextInteger(1, 3), cf - V(0, 1, 0), rng:NextNumber(0.4, 0.9), function(q) S.style(q, "rock", shade(ROCK, rng:NextNumber(-0.1, 0.1))) end) end)
	-- a day at the beach
	for k = 1, 6 do
		local a = PI + (k - 3.5) * 0.19
		local d = coast(a) - 13 - (k % 2) * 6
		local p = drop(cos(a) * d, sin(a) * d)
		if p then
			local lean = C(p) * A(rad(8), k, rad(6))
			pc("Brolly_" .. BROLLIES[k + 1], lean * C(0, 6.6, 0), {s = 2.2, small = true})
			bl(V(0.3, 8, 0.3), lean * C(0, 3, 0), CREAM, "flat", {small = true, soft = true})
			bl(V(2.6, 0.2, 5.6), C(p + V(3, 0.15, 1)) * A(0, k * 1.3, 0), ({rgb(236, 120, 110), rgb(120, 190, 210), rgb(250, 212, 120)})[k % 3 + 1], "flat", {small = true, soft = true, top = true})
		end
	end
	local names = {"Tuft1", "Tuft2", "Flower1", "Flower2", "Flower3", "Tuft1", "Mushroom"}
	scatter(110, 0.6, 0.25, 0.9, function(_, cf) model(names[rng:NextInteger(1, #names)], cf, rng:NextNumber(0.9, 1.5), nil, true) end)
	scatter(22, 0.8, 0.86, 0.985, function(_, cf) model(({"Shell", "Starfish", "Reed"})[rng:NextInteger(1, 3)], cf, rng:NextNumber(0.9, 1.5), nil, true) end)
end

---------------------------------------------------------------- puddles, reef, and putting it all together
T.PUDDLES = {{80, 5, 15, 9, rgb(112, 116, 132), "rock"}, {31, 5, -50, 7, rgb(112, 116, 132), "rock"}, {40, 6, 134, 10, rgb(146, 122, 86), "sand"},
	{-51, 17, 43, 6.5, rgb(112, 116, 132), "rock"}, {-146, 5, 44, 10, rgb(146, 122, 86), "sand"}, {-128, 6, -72, 8.5, rgb(146, 122, 86), "sand"}}
local function puddles(top, under)
	local home = workspace.PuddleTest
	for n, p in T.PUDDLES do
		local w = at(p[1], p[2] + 0.12, p[3]).Position
		for side, parent in {Street = top, Below = under} do
			local pud = home[side].Puddle3:Clone()
			pud.Name, pud.Size = "Puddle" .. n, V(0.3, p[4] * 2, p[4] * 2)
			local to = side == "Street" and w or V(w.X, -100 - w.Y, w.Z)
			pud.CFrame = home[side].Puddle3.CFrame.Rotation + to
			pud:SetAttribute("Radius", p[4])
			pud:SetAttribute("CloseAt", 0)
			pud.Parent = parent
			local rim = home[side].Rim3:Clone()
			rim.Name = "Rim" .. n
			rim:PivotTo(rim:GetPivot() + (to - home[side].Puddle3.Position))
			rim.WorldPivot = C(to)
			rim:ScaleTo(p[4] / 9)
			for _, q in rim:GetDescendants() do if q:IsA("BasePart") then S.style(q, p[6], p[5]) end end
			rim.Parent = parent
		end
	end
end
function T.build(only)
	local world = workspace.World
	if world:FindFirstChild("Town") then world.Town:Destroy() end
	rng, count = W.random(def.seed), 0
	local function folder(name, parent) local f = Instance.new("Folder") f.Name, f.Parent = name, parent return f end
	local root = folder("Town")
	root:SetAttribute("Title", def.title)
	root:SetAttribute("Center", V(def.x, 0, def.z))
	root:SetAttribute("Radius", def.r)
	root:SetAttribute("Frame", TOWN)
	root:SetAttribute("Shore", at(106, 9, 9).Position)
	root:SetAttribute("Den", V(138, -186, 138)) -- half width of the fishes' home, and how deep it goes
	local top, under = folder("Top", root), folder("Under", root)
	local flipped = folder("Flipped", under)
	FAST.ground, FAST.up = folder("Ground", top), folder("Props", top)
	FAST.sky, FAST.down = folder("Ground", flipped), folder("Props", flipped)
	root.Parent = world
	local log = {}
	for _, e in {{"ground", ground}, {"lower", lowerTown}, {"upper", upperTown}, {"hill", hill}, {"harbour", harbour}, {"outskirts", outskirts}, {"puddles", function() puddles(top, under) end}} do
		local ok, why = pcall(e[2])
		if not ok then table.insert(log, e[1] .. " FAILED " .. tostring(why)) end
		task.wait()
	end
	local ceiling = workspace.PuddleTest.Below.Ceiling:Clone()
	ceiling.Size, ceiling.CFrame, ceiling.Parent = V(450, 2, 450), C(def.x, -99, def.z), under
	Isles.garden(folder("Reef", under), rng, def.x, def.z, 46, 8, 168, -112, 90, 11)
	task.wait()
	Isles.garden(folder("Shelf", root), rng, def.x, def.z, 24, def.r + 22, def.r + 135, -2, 90, 12)
	local up, down = 0, 0
	for _, d in top:GetDescendants() do if d:IsA("BasePart") then up += 1 end end
	for _, d in under:GetDescendants() do if d:IsA("BasePart") then down += 1 end end
	table.insert(log, count .. " houses, " .. up .. " parts on top, " .. down .. " below")
	return table.concat(log, "\n")
end

---------------------------------------------------------------- the same houses and pieces for the other islands
-- up / down: the folders for the thing and for its upside-down twin (down may be nil). cf: the middle of its base, front facing -Z
local function borrow(up, down, cf, fn)
	local a, b, c = FAST.up, FAST.down, TOWN
	FAST.up, FAST.down, TOWN = up, down or Instance.new("Folder"), cf
	rng = rng or W.random(7)
	local r, q = fn()
	FAST.up, FAST.down, TOWN = a, b, c
	return r, q
end
function T.building(up, down, cf, o) return borrow(up, down, cf, function() return house(0, 0, 0, 0, o) end) end
function T.piece(up, down, name, cf, o) return borrow(up, down, cf, function() return pc(name, cf, o) end) end
function T.lamp(up, down, cf, lit) return borrow(up, down, cf, function() lamp(0, 0, 0, lit) end) end
function T.plank(up, down, cf, words, high, paint, widest, both) return borrow(up, down, cf, function() plank(cf, words, high, paint, widest, both) end) end
return T
