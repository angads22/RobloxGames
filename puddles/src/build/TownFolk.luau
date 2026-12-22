-- Build tool: the people of Port Mizzle. Run F.all() to rebuild them into ReplicatedStorage.LowPolyKit (Folk_...).
-- Every moving piece is one merged part with a Pivot, the same way Plop is made, so PuddlePuppet can walk them around.
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local S = require(SS.WorldShapes:Clone())
local V, C, A, rgb, rad = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad
local ring, shade, block, tri = S.ring, S.LP.shade, S.block, S.tri
local F = {}
local WHITE, INK, PINK, GOLD = rgb(248, 244, 236), rgb(36, 36, 46), rgb(240, 156, 156), rgb(240, 196, 96)

-- species: fur, light = belly and muzzle, coat, boots, hat, extras
F.PEOPLE = {
	Brolly = {kind = "otter", fur = rgb(134, 94, 68), light = rgb(236, 214, 178), coat = rgb(52, 74, 120), boots = rgb(86, 62, 52), hat = "bowler", hatc = rgb(44, 48, 62), bow = rgb(222, 74, 68)},
	Crumb = {kind = "bear", fur = rgb(150, 104, 72), light = rgb(224, 184, 140), coat = rgb(232, 122, 104), boots = rgb(92, 66, 56), hat = "chef", hatc = WHITE, apron = WHITE},
	Scales = {kind = "cat", fur = rgb(140, 148, 166), light = rgb(240, 240, 242), coat = rgb(44, 140, 148), boots = rgb(240, 180, 72), hat = "rain", hatc = rgb(44, 140, 148), apron = rgb(226, 236, 240)},
	Captain = {kind = "penguin", fur = rgb(48, 56, 82), light = rgb(248, 246, 240), coat = rgb(38, 58, 104), boots = rgb(244, 160, 66), hat = "cap", hatc = WHITE, buttons = GOLD},
	Hazel = {kind = "fox", fur = rgb(230, 126, 62), light = rgb(252, 240, 224), coat = rgb(196, 62, 66), boots = rgb(70, 52, 52), scarf = rgb(110, 170, 104)},
	Pip = {kind = "rabbit", fur = rgb(238, 226, 212), light = rgb(255, 250, 242), coat = rgb(240, 140, 176), boots = rgb(120, 170, 220), scarf = rgb(250, 212, 100)},
	Dab = {kind = "duck", fur = rgb(252, 216, 96), light = rgb(255, 234, 150), coat = rgb(84, 144, 220), boots = rgb(226, 78, 74), hat = "rain", hatc = rgb(84, 144, 220)},
	Posty = {kind = "pig", fur = rgb(244, 176, 168), light = rgb(250, 200, 190), coat = rgb(126, 98, 178), boots = rgb(60, 58, 74), hat = "cap", hatc = rgb(126, 98, 178), bag = rgb(170, 116, 72)},
	Tock = {kind = "raccoon", fur = rgb(150, 152, 160), light = rgb(232, 230, 224), coat = rgb(74, 128, 84), boots = rgb(94, 70, 56), hat = "beanie", hatc = rgb(222, 148, 62)},
}

local function make(name, o)
	local m = Instance.new("Model")
	m.Name, m.Parent = "Folk_" .. name, workspace
	local function group(part, pivot, build)
		local f = Instance.new("Folder")
		f.Parent = m
		build(f, function(size, cf, col) return block(f, "p", size, cf, col, "flat") end)
		local u = S.merge(f:GetChildren(), part, Enum.CollisionFidelity.Box)
		u.Parent, u.CanCollide, u.CanTouch = m, false, false
		u:SetAttribute("Pivot", pivot)
		f:Destroy()
		return u
	end
	local fur, light, coat, dark = o.fur, o.light, o.coat, shade(o.coat, -0.14)
	group("Body", V(0, 1.1, 0), function(f, b)
		S.loft(f, "p", {ring(8, 1.02, 0.85, 0.39, 0.9), ring(8, 1.12, 1.25, 0.39, 1), ring(8, 0.96, 2.1, 0.39, 0.86), ring(8, 0.6, 2.8, 0.39, 0.56)}, 0.2, function(k) return k == 1 and dark or coat end, "flat", true, true)
		for k = 0, 2 do b(V(0.2, 0.2, 0.12), C(0, 1.35 + k * 0.42, -0.94 + k * 0.05), o.buttons or shade(coat, 0.35)) end
		b(V(1.4, 0.28, 1.3), C(0, 2.7, 0), dark)
		if o.apron then b(V(1.3, 1.3, 0.14), C(0, 1.55, -0.94) * A(rad(4), 0, 0), o.apron) b(V(0.7, 0.6, 0.12), C(0, 2.45, -0.78) * A(rad(14), 0, 0), o.apron) end
		if o.scarf then b(V(1.6, 0.42, 1.5), C(0, 2.74, 0), o.scarf) b(V(0.42, 1.1, 0.2), C(0.42, 2.2, -0.92) * A(rad(6), 0, rad(8)), shade(o.scarf, -0.1)) end
		if o.bow then for s = -1, 1, 2 do b(V(0.4, 0.34, 0.2), C(s * 0.24, 2.6, -0.76) * A(0, 0, rad(s * 14)), o.bow) end end
		if o.bag then b(V(0.55, 0.9, 1.1), C(-1.15, 1.35, 0.1), o.bag) b(V(0.2, 2.2, 0.2), C(-0.5, 2, -0.7) * A(0, 0, rad(-42)), shade(o.bag, -0.2)) end
	end)
	group("Head", V(0, 2.75, 0), function(f, b)
		local kind = o.kind
		local r = {ring(8, 0.6, 2.7, 0.39, 0.55), ring(8, 1.16, 3, 0.39, 1.06), ring(8, 1.22, 3.5, 0.39, 1.1), ring(8, 1.06, 4.05, 0.39, 0.96), ring(8, 0.56, 4.4, 0.39, 0.5)}
		S.loft(f, "p", r, 0.2, function(k) return (kind == "fox" or kind == "cat" and k == 1 or kind == "otter") and k <= 1 and light or fur end, "flat", true, true)
		local eye = -1.05
		if kind == "penguin" then b(V(1.5, 1.05, 0.14), C(0, 3.5, -0.99), light) eye = -1.1 end
		if kind == "raccoon" then b(V(1.9, 0.5, 0.14), C(0, 3.62, -0.97), rgb(66, 66, 78)) b(V(1.1, 0.2, 0.14), C(0, 3.96, -0.94) * A(rad(-10), 0, 0), light) eye = -1.08 end
		for s = -1, 1, 2 do
			b(V(0.24, 0.36, 0.12), C(s * 0.44, 3.62, eye), kind == "raccoon" and WHITE or INK)
			b(V(0.1, 0.12, 0.06), C(s * 0.4, 3.71, eye - 0.06), kind == "raccoon" and INK or WHITE)
			if kind ~= "penguin" then b(V(0.26, 0.14, 0.1), C(s * 0.8, 3.24, -0.9) * A(0, rad(s * -30), 0), PINK) end
		end
		if kind == "duck" or kind == "penguin" then
			local w = kind == "duck" and 1 or 0.62
			b(V(w, 0.24, 0.9 * w + 0.1), C(0, 3.3, -1.3), rgb(244, 150, 58))
			b(V(w * 0.76, 0.16, 0.6 * w + 0.1), C(0, 3.12, -1.22), rgb(222, 124, 48))
		elseif kind == "pig" then
			b(V(0.8, 0.56, 0.32), C(0, 3.26, -1.12), shade(fur, -0.1))
			for s = -1, 1, 2 do b(V(0.13, 0.24, 0.08), C(s * 0.18, 3.27, -1.29), rgb(150, 88, 92)) end
		else
			local long = kind == "fox" and 0.75 or 0.36
			b(V(0.84, 0.5, long), C(0, 3.16, -1 - long / 2 + 0.1), light)
			b(V(0.3, 0.22, 0.2), C(0, 3.4, -1 - long + 0.12), kind == "rabbit" and PINK or INK)
			b(V(0.06, 0.18, 0.08), C(0, 3.2, -1 - long + 0.08), shade(light, -0.4))
			if kind == "rabbit" then b(V(0.26, 0.24, 0.08), C(0, 2.94, -1.26), WHITE) end
		end
		for s = -1, 1, 2 do -- ears
			if kind == "cat" or kind == "fox" then
				local h = kind == "fox" and 5.35 or 5.05
				tri(f, "p", V(s * 1.02, 3.95, 0), V(s * 0.28, 4.32, 0), V(s * 0.84, h, 0.1), 0.34, V(0, 0, -1), fur, "flat")
				tri(f, "p", V(s * 0.9, 4.08, -0.03), V(s * 0.42, 4.3, -0.03), V(s * 0.8, h - 0.28, 0.05), 0.34, V(0, 0, -1), kind == "fox" and rgb(70, 48, 48) or PINK, "flat")
			elseif kind == "rabbit" then
				b(V(0.46, 1.8, 0.32), C(s * 0.42, 5.1, 0.1) * A(rad(6), 0, rad(s * -9)), fur)
				b(V(0.24, 1.4, 0.12), C(s * 0.42, 5.06, -0.08) * A(rad(6), 0, rad(s * -9)), PINK)
			elseif kind == "pig" then
				b(V(0.55, 0.62, 0.2), C(s * 0.74, 4.28, -0.42) * A(rad(-38), 0, rad(s * -16)), shade(fur, -0.1))
			elseif kind ~= "duck" and kind ~= "penguin" then
				local z = kind == "otter" and 0.44 or 0.62
				for k = 0, 1 do b(V(z, z, 0.3), C(s * 0.92, 4.16, 0.05) * A(0, 0, k * math.pi / 4), fur) end
				b(V(z * 0.55, z * 0.55, 0.1), C(s * 0.92, 4.16, -0.13), light)
			end
		end
		if kind == "duck" and not o.hat then b(V(0.2, 0.5, 0.2), C(0, 4.6, 0.1) * A(rad(20), 0, 0), fur) end
	end)
	if o.hat then
		group("Hat", V(0, 4.3, 0), function(f, b)
			local c, h = o.hatc, o.hat
			if h == "rain" then
				S.loft(f, "p", {ring(8, 1.6, 4.05, 0.39, 1.5), ring(8, 0.92, 4.3, 0.39), ring(8, 0.76, 4.82, 0.39), {V(0, 5.05, 0)}}, 0.16, c, "flat", true)
				b(V(1.72, 0.17, 1.72), C(0, 4.38, 0), shade(c, -0.2))
			elseif h == "bowler" then
				S.loft(f, "p", {ring(8, 1.25, 4.2, 0.39, 1.2), ring(8, 1.25, 4.34, 0.39, 1.2)}, 0.12, c, "flat", true, true)
				S.loft(f, "p", {ring(8, 0.82, 4.32, 0.39), ring(8, 0.82, 4.8, 0.39), ring(8, 0.45, 5.1, 0.39)}, 0.16, c, "flat", true, true)
				b(V(1.56, 0.18, 1.56), C(0, 4.46, 0), rgb(222, 74, 68))
			elseif h == "chef" then
				b(V(1.5, 0.6, 1.4), C(0, 4.55, 0), WHITE)
				for k = 0, 3 do b(V(1.05, 0.75, 1.05), C(math.cos(k * 1.57) * 0.4, 5.05 + (k % 2) * 0.12, math.sin(k * 1.57) * 0.4) * A(0.1 * k, k, 0.1), shade(WHITE, (k % 2) * -0.05)) end
			elseif h == "cap" then
				b(V(1.7, 0.42, 1.6), C(0, 4.42, 0), rgb(38, 46, 78))
				S.loft(f, "p", {ring(8, 0.95, 4.6, 0.39), ring(8, 1.24, 4.95, 0.39), ring(8, 1.1, 5.1, 0.39)}, 0.16, c, "flat", true, true)
				b(V(1.4, 0.12, 0.7), C(0, 4.28, -1) * A(rad(-14), 0, 0), rgb(30, 34, 50))
				b(V(0.36, 0.36, 0.12), C(0, 4.62, -0.86), GOLD)
			else -- beanie
				S.loft(f, "p", {ring(8, 1.1, 4.1, 0.39, 1), ring(8, 1.08, 4.4, 0.39, 1), ring(8, 0.74, 4.85, 0.39), {V(0, 5.05, 0)}}, 0.18, function(k) return k == 1 and shade(c, -0.16) or c end, "flat", true)
				b(V(0.46, 0.46, 0.46), C(0, 5.15, 0) * A(0.6, 0.6, 0), WHITE)
			end
		end)
	end
	for _, e in {{"ArmL", -1}, {"ArmR", 1}} do
		local s = e[2]
		group(e[1], V(s * 0.92, 2.5, 0), function(f, b)
			b(V(0.5, 1.15, 0.52), C(s * 1.04, 1.95, 0), coat)
			b(V(0.58, 0.22, 0.6), C(s * 1.04, 1.4, 0), dark)
			b(V(0.42, 0.42, 0.44), C(s * 1.04, 1.1, 0), fur)
		end)
	end
	for _, e in {{"LegL", -1}, {"LegR", 1}} do
		local s = e[2]
		group(e[1], V(s * 0.46, 1, 0), function(f, b)
			b(V(0.56, 0.6, 0.6), C(s * 0.46, 0.75, 0.02), shade(o.boots, 0.12))
			b(V(0.64, 0.4, 0.68), C(s * 0.47, 0.36, 0), o.boots)
			b(V(0.7, 0.24, 1.05), C(s * 0.48, 0.12, -0.18), shade(o.boots, -0.12))
		end)
	end
	local k = o.kind
	if k ~= "penguin" then
		group("Tail", V(0, 1.35, 0.85), function(f, b)
			if k == "fox" then
				b(V(0.62, 0.62, 1.1), C(0, 1.45, 1.4) * A(rad(24), 0, 0), fur)
				b(V(0.8, 0.8, 0.9), C(0, 1.85, 2.15) * A(rad(34), 0, 0), fur)
				b(V(0.56, 0.56, 0.6), C(0, 2.3, 2.7) * A(rad(40), 0, 0), light)
			elseif k == "raccoon" then
				for j = 0, 3 do b(V(0.5 + (j % 2) * 0.06, 0.5 + (j % 2) * 0.06, 0.46), C(0, 1.4 + j * 0.16, 1.1 + j * 0.42) * A(rad(20), 0, 0), j % 2 == 0 and fur or rgb(66, 66, 78)) end
			elseif k == "cat" then
				b(V(0.26, 0.26, 1), C(0, 1.45, 1.3) * A(rad(18), 0, 0), fur)
				b(V(0.26, 1, 0.26), C(0, 2.02, 1.78) * A(rad(-8), 0, 0), fur)
				b(V(0.28, 0.3, 0.28), C(0, 2.6, 1.72), light)
			elseif k == "otter" then
				b(V(0.6, 0.34, 1.3), C(0, 1.05, 1.4) * A(rad(-22), 0, 0), fur)
			elseif k == "duck" then
				b(V(0.8, 0.26, 0.7), C(0, 1.6, 1.1) * A(rad(30), 0, 0), fur)
			else
				b(V(0.5, 0.5, 0.5), C(0, 1.4, 1.05) * A(0.5, 0.5, 0), k == "rabbit" and WHITE or shade(fur, -0.08))
			end
		end)
	end
	local root = block(m, "Root", V(2.4, 4.8, 2.2), C(0, 2.4, 0), fur, "flat", false)
	root.Transparency = 1
	m.PrimaryPart = root
	for _, p in m:GetChildren() do p.Anchored = true p.CanQuery = false end
	return m
end

function F.all()
	local log = {}
	for name, o in F.PEOPLE do
		local old = S.kit:FindFirstChild("Folk_" .. name)
		if old then old:Destroy() end
		local ok, r = pcall(make, name, o)
		if ok then r.Parent = S.kit table.insert(log, name .. " " .. #r:GetChildren()) else table.insert(log, name .. " FAILED " .. tostring(r)) end
	end
	-- the umbrellas they carry: drawn with the hand at the origin
	for name, col in {red = rgb(226, 78, 74), teal = rgb(64, 176, 180), yellow = rgb(250, 208, 84), purple = rgb(154, 112, 206)} do
		local id = "Hand_" .. name
		if S.kit:FindFirstChild(id) then S.kit[id]:Destroy() end
		local f = Instance.new("Folder")
		f.Parent = workspace
		S.loft(f, "p", {ring(8, 2.7, 3.7), ring(8, 1.7, 4.6), {V(0, 5.1, 0)}}, 0.15, function(_, i) return shade(col, i % 2 == 0 and 0.04 or -0.12) end, "flat")
		block(f, "p", V(0.14, 5.4, 0.14), C(0, 2.3, 0), rgb(92, 78, 74), "flat")
		block(f, "p", V(0.2, 0.5, 0.2), C(0, 5.2, 0), GOLD, "flat")
		block(f, "p", V(0.16, 0.16, 0.5), C(0, -0.4, -0.2), rgb(170, 110, 70), "flat")
		local u = S.merge(f:GetChildren(), id, Enum.CollisionFidelity.Box)
		u.CanCollide, u.CanTouch, u.CanQuery = false, false, false
		u:SetAttribute("Mid", u.Position)
		u.Parent = S.kit
		f:Destroy()
	end
	F.canopy()
	return table.concat(log, ", ")
end
-- the umbrella that shops and the map hang under. A and B are the two colours; the game paints them.
function F.canopy()
	local n, wide, high = 14, 10, 2.9
	for name, odd in {CanopyA = 0, CanopyB = 1} do
		if S.kit:FindFirstChild(name) then S.kit[name]:Destroy() end
		local f = Instance.new("Folder")
		f.Parent = workspace
		local turn = math.pi / 2 - math.pi / n -- a panel right in the middle of the front
		local function p(i, k) -- i: rib, k: 0 at the edge, 1 at the tip
			local a = turn + i / n * math.pi * 2
			local r = wide * math.cos(k * math.pi / 2) ^ 0.9
			return V(math.cos(a) * r, high * math.sin(k * math.pi / 2), -math.sin(a) * r)
		end
		for i = 0, n - 1 do
			if i % 2 == odd then
				for k = 0, 3 do
					local a, b, c, d = p(i, k / 4), p(i + 1, k / 4), p(i, (k + 1) / 4), p(i + 1, (k + 1) / 4)
					local out = (a + b) / 2 * V(1, 0, 1) + V(0, 4, 0)
					local col = shade(rgb(255, 255, 255), k * 0.02 - 0.04)
					tri(f, "p", a, b, d, 0.2, out, col, "flat")
					if k < 3 then tri(f, "p", a, d, c, 0.2, out, col, "flat") end
				end
				local a, b = p(i, 0), p(i + 1, 0) -- a soft scallop along the edge
				local last
				for q = 0, 6 do
					local t = q / 6
					local e = a:Lerp(b, t) - V(0, math.sin(t * math.pi) ^ 0.7 * 1.05, 0)
					if last then tri(f, "p", (a + b) / 2, last, e, 0.2, a + b, rgb(236, 236, 236), "flat") end
					last = e
				end
			end
		end
		local u = S.merge(f:GetChildren(), name, Enum.CollisionFidelity.Box)
		u.CanCollide, u.CanTouch, u.CanQuery, u.UsePartColor = false, false, false, true
		u:SetAttribute("Mid", u.Position)
		u.Parent = S.kit
		f:Destroy()
	end
end
return F
