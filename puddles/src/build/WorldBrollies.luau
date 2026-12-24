-- Builds the umbrellas from the fourth on: LowPolyKit.Open4, Closed4 and so on, in the order of PuddleGoods.UMBRELLAS. All in one:
-- require(game.ServerStorage.WorldBrollies).all()
-- The stick stands on the y axis and the hand holds it at y = -2.3 (PuddleRig). An open one has to reach equally far to all four sides, or it hangs crooked in the hand
local B = {}
local LP = require(game:GetService("ServerStorage").LowPoly)
local V, C, A, rgb, rad, pi, sin, cos = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad, math.pi, math.sin, math.cos
local FLAT, WHITE, CREAM, BLACK = V(1, 0, 1), rgb(250, 250, 252), rgb(248, 234, 208), rgb(40, 36, 46)
local shade = LP.shade
local list -- the pieces of what's being built

---------------------------------------------------------------- helpers
local function b(size, cf, color) table.insert(list, LP.block(workspace, "Bit", size, cf, color)) end
local function tri(p, q, r, color, out, thick) for _, w in LP.tri(workspace, "Bit", p, q, r, thick or 0.1, out, color) do table.insert(list, w) end end
local function ring(n, r, y, turn)
	local l = {}
	for i = 1, n do local a = (turn or pi / n) + (i - 1) * 2 * pi / n l[i] = V(cos(a) * r, y, sin(a) * r) end
	return l
end
local function dome(rings, paint, thick) -- from the rim to the tip. With 8 sides, side 2 looks to the front (+z)
	for k = 1, #rings - 1 do
		local lo, hi = rings[k], rings[k + 1]
		for i = 1, #lo do
			local j = i % #lo + 1
			local p, q, r, s = lo[i], lo[j], hi[i] or hi[1], hi[j] or hi[1]
			local out, color = (p + q + r + s) / 4 - V(0, 0.2, 0), paint(k, i)
			tri(p, q, r, color, out, thick)
			if #hi > 1 then tri(q, s, r, color, out, thick) end
		end
	end
end
local function on(rings, k, i, u, v, lift) -- a spot on side i between rings k and k + 1: x along the rim, y away from the roof
	local lo, hi = rings[k], rings[k + 1]
	local j = i % #lo + 1
	local p, q, r, s = lo[i], lo[j], hi[i] or hi[1], hi[j] or hi[1]
	local along, up = (q - p).Unit, (r:Lerp(s, 0.5) - p:Lerp(q, 0.5)).Unit
	local n = along:Cross(up)
	if n:Dot((p + q) / 2) < 0 then n = -n end
	return CFrame.fromMatrix(p:Lerp(q, u):Lerp(r:Lerp(s, u), v) + n * (lift or 0.02), along, n)
end
local function dot(cf, r, color, high) for k = 0, 1 do b(V(r * 1.7, high or 0.1, r * 1.7), cf * A(0, k * pi / 4, 0), color) end end
local function puff(at, s, color, flat) -- a ball of three blocks
	flat = flat or 1
	b(V(s, s * 0.62 * flat, s * 0.62), C(at), color)
	b(V(s * 0.7, s * flat, s * 0.7), C(at), shade(color, 0.03))
	b(V(s * 0.62, s * 0.62 * flat, s), C(at), shade(color, -0.03))
end
local function star(cf, s, color) for k = 0, 1 do b(V(s, 0.08, s * 0.26), cf * A(0, k * pi / 2, 0), color) end end
local function grip(stick, hook, top) -- the stick, and the hook you hold it by
	b(V(0.2, top + 2.3, 0.2), C(0, (top - 2.3) / 2, 0), stick)
	b(V(0.36, 0.98, 0.36), C(0, -2.6, 0), hook)
	b(V(0.96, 0.32, 0.36), C(0.3, -2.93, 0), hook)
	b(V(0.3, 0.5, 0.36), C(0.63, -2.68, 0), shade(hook, 0.08))
end
local function rolled(c1, c2, stick, hook, tip) -- closed: the tip is down, the hook up
	local top, low = ring(6, 0.55, 1.25, 0), ring(6, 0.13, -1.95, 0)
	dome({low, top, ring(6, 0.16, 1.6, 0)}, function(k, i) return shade(i % 2 == 0 and c1 or c2, k == 2 and 0.1 or 0) end, 0.12)
	b(V(0.2, 4.3, 0.2), C(0, -0.1, 0), stick)
	b(V(0.22, 0.6, 0.22), C(0, -2.2, 0), tip or stick)
	b(V(0.34, 0.94, 0.34), C(0, 2.38, 0), hook)
	b(V(0.98, 0.32, 0.34), C(0.32, 2.69, 0), hook)
	b(V(0.3, 0.56, 0.34), C(0.78, 2.41, 0), shade(hook, 0.08))
	return {low, top}
end

---------------------------------------------------------------- the umbrellas
local SET = {}
SET.Leaf = {
	open = function()
		local green, mid = rgb(92, 176, 74), V(0, 2.3, 0)
		local rim = {V(0, 0.75, 3.1), V(1.25, 1.2, 2.25), V(2.45, 1.15, 0.95), V(3.1, 1, -0.5), V(2.6, 0.95, -2.05), V(1.35, 0.85, -3.1), V(0, 1.75, -1.5)}
		for s = -1, 1, 2 do
			for i = 1, 6 do
				local p, q = rim[i] * V(s, 1, 1), rim[i + 1] * V(s, 1, 1)
				tri(p, q, mid, shade(green, (i % 2 == 0 and 0.1 or -0.06) + s * 0.03), (p + q) / 2 * FLAT * 0.3 + V(0, 1, 0), 0.12)
				local way = p - mid -- a vein
				if i > 1 or s == 1 then b(V(i == 1 and 0.16 or 0.1, 0.1, way.Magnitude * 0.94), CFrame.lookAt(mid + way * 0.47 + V(0, 0.04, 0), p + V(0, 0.04, 0)), rgb(186, 226, 128)) end
			end
		end
		local at = CFrame.lookAt(mid:Lerp(V(2.45, 1.15, 0.95), 0.55) + V(0, 0.16, 0), V(2.45, 1.2, 0.95)) -- a ladybird
		b(V(0.62, 0.3, 0.74), at, rgb(226, 58, 48)) b(V(0.46, 0.44, 0.56), at, rgb(236, 72, 58)) b(V(0.4, 0.26, 0.24), at * C(0, 0, -0.44), BLACK) b(V(0.07, 0.46, 0.64), at, BLACK)
		for s = -1, 1, 2 do dot(at * C(s * 0.2, 0.17, 0.12), 0.07, BLACK) end
		puff(V(-1.3, 1.86, 0.9), 0.42, rgb(150, 214, 246)) -- a drop
		grip(rgb(110, 160, 66), rgb(136, 186, 78), 2.2)
	end,
	closed = function()
		local r = rolled(rgb(92, 176, 74), rgb(74, 150, 66), rgb(110, 160, 66), rgb(136, 186, 78))
		for i = 1, 6, 2 do b(V(0.07, 0.08, 2.7), on(r, 1, i, 0.5, 0.45) * A(0, pi / 2, 0) * A(0, pi / 2, 0), rgb(186, 226, 128)) end
		tri(V(-0.5, 1.2, 0.1), V(-0.1, 1.3, 0.5), V(-0.75, 0.2, 0.7), rgb(120, 196, 88), V(-1, 0, 1), 0.1)
	end,
}
SET.Melon = {
	open = function()
		local r = {ring(10, 3.1, 0.8), ring(10, 2.78, 1.18), ring(10, 2.6, 1.34), ring(10, 1.5, 2.12), {V(0, 2.5, 0)}}
		dome(r, function(k, i) return k == 1 and (i % 2 == 0 and rgb(56, 138, 70) or rgb(112, 190, 92)) or k == 2 and rgb(240, 246, 214) or shade(i % 2 == 0 and rgb(236, 76, 86) or rgb(222, 60, 74), k == 4 and 0.05 or 0) end)
		for i = 1, 10 do
			b(V(0.17, 0.1, 0.34), on(r, 3, i, i % 2 == 0 and 0.32 or 0.62, 0.42), BLACK)
			if i % 2 == 0 then b(V(0.17, 0.1, 0.34), on(r, 3, i, 0.72, 0.8), BLACK) else b(V(0.16, 0.1, 0.3), on(r, 4, i, 0.5, 0.4), BLACK) end
		end
		b(V(0.24, 0.4, 0.24), C(0, 2.6, 0), rgb(56, 138, 70))
		grip(rgb(112, 190, 92), rgb(56, 138, 70), 2.5)
	end,
	closed = function()
		local r = rolled(rgb(236, 76, 86), rgb(222, 60, 74), rgb(112, 190, 92), rgb(56, 138, 70))
		dome({ring(6, 0.6, 1.02, 0), ring(6, 0.62, 1.28, 0), ring(6, 0.18, 1.66, 0)}, function(k, i) return k == 1 and rgb(240, 246, 214) or i % 2 == 0 and rgb(56, 138, 70) or rgb(112, 190, 92) end, 0.12)
		for i = 1, 6 do b(V(0.1, 0.08, 0.2), on(r, 1, i, 0.5, 0.5 + i % 3 * 0.14), BLACK) end
	end,
}
SET.Frog = {
	open = function()
		local green, r = rgb(108, 194, 84), {ring(8, 3.1, 0.85), ring(8, 2.35, 1.75), ring(8, 1.1, 2.3), {V(0, 2.42, 0)}}
		dome(r, function(k, i) return shade(k == 1 and i == 2 and rgb(176, 224, 128) or green, (i % 2 == 0 and 0.05 or -0.07) + k * 0.02) end)
		for s = -1, 1, 2 do
			puff(V(s * 1.15, 2.4, 0.95), 1.35, green)
			puff(V(s * 1.18, 2.52, 1.22), 0.98, WHITE)
			dot(C(s * 1.14, 2.56, 1.72) * A(pi / 2, 0, 0), 0.26, BLACK, 0.14)
			b(V(0.14, 0.14, 0.16), C(s * 1.14 + 0.12, 2.7, 1.74), WHITE)
			dot(on(r, 1, s < 0 and 3 or 1, s < 0 and 0.26 or 0.74, 0.45), 0.24, rgb(244, 150, 160)) -- cheeks
			b(V(0.14, 0.1, 0.52), on(r, 1, 2, 0.5 + s * 0.27, 0.42) * A(0, s * 1.05, 0), rgb(48, 98, 54)) -- the ends of the smile
			dot(on(r, 1, 2, 0.5 + s * 0.08, 0.8), 0.06, rgb(48, 98, 54))
		end
		b(V(1, 0.1, 0.14), on(r, 1, 2, 0.5, 0.33), rgb(48, 98, 54))
		grip(rgb(64, 130, 62), rgb(236, 170, 70), 2.3)
	end,
	closed = function()
		rolled(rgb(108, 194, 84), rgb(86, 168, 72), rgb(64, 130, 62), rgb(236, 170, 70))
		for s = -1, 1, 2 do puff(V(s * 0.34, 1.42, 0.3), 0.46, WHITE) b(V(0.18, 0.18, 0.08), C(s * 0.34, 1.44, 0.54), BLACK) end
	end,
}
SET.Shroom = {
	open = function()
		local red, r = rgb(218, 62, 54), {ring(10, 2.75, 0.7), ring(10, 3.1, 1.15), ring(10, 2.55, 2.05), ring(10, 1.35, 2.7), {V(0, 2.92, 0)}}
		dome(r, function(k, i) return shade(red, (i % 2 == 0 and 0.06 or -0.05) + (k - 2) * 0.04) end)
		dome({ring(10, 2.7, 0.76), {V(0, 1.2, 0)}}, function(_, i) return i % 2 == 0 and CREAM or shade(CREAM, -0.08) end)
		for i = 1, 10 do local a = i * pi / 5 b(V(0.08, 0.34, 2), C(cos(a) * 1.5, 0.84, sin(a) * 1.5) * A(0, pi / 2 - a, 0) * A(0.16, 0, 0), shade(CREAM, -0.14)) end
		for i = 1, 10, 2 do dot(on(r, 2, i, 0.5, 0.45), 0.4, WHITE, 0.14) end
		for i = 2, 10, 3 do dot(on(r, 3, i, 0.5, 0.4), 0.33, WHITE, 0.14) end
		dot(on(r, 4, 5, 0.5, 0.45), 0.22, WHITE, 0.14)
		for k = 0, 1 do b(V(0.38, 3.6, 0.38), C(0, -0.5, 0) * A(0, k * pi / 4, 0), k == 0 and CREAM or shade(CREAM, -0.05)) end
		dome({ring(8, 0.8, -0.2), ring(8, 0.24, 0.3)}, function(_, i) return shade(CREAM, i % 2 * -0.08) end)
		grip(CREAM, rgb(196, 150, 110), 1)
	end,
	closed = function()
		local r = rolled(rgb(218, 62, 54), rgb(196, 50, 46), CREAM, rgb(196, 150, 110), CREAM)
		for i = 1, 6 do dot(on(r, 1, i, 0.5, 0.36 + i % 3 * 0.24), 0.09 + i % 3 * 0.03, WHITE) end
	end,
}
SET.Cloud = {
	open = function()
		puff(V(0, 1.95, 0), 3.3, WHITE, 0.62)
		for i = 1, 6 do local a, s = i * pi / 3, i % 3 == 0 and 2.5 or 2.2 + i % 3 * 0.12 puff(V(cos(a) * (3.1 - s / 2), 1.42 + i % 3 * 0.16, sin(a) * 1.8), s, shade(rgb(244, 248, 254), i % 2 * -0.03), 0.66) end
		dome({ring(8, 2.35, 0.86), {V(0, 0.98, 0)}}, function(_, i) return shade(rgb(176, 194, 220), i % 2 * 0.05) end, 0.16)
		for i = 1, 6 do -- it rains under this one
			local a, y = i * pi / 3 + 0.5, 0.25 - i % 3 * 0.42
			b(V(0.05, 0.95 - y, 0.05), C(cos(a) * 1.9, (0.95 + y) / 2, sin(a) * 1.9), rgb(206, 220, 238))
			b(V(0.26, 0.26, 0.26), C(cos(a) * 1.9, y, sin(a) * 1.9) * A(0.62, 0, pi / 4), rgb(96, 176, 236))
		end
		b(V(0.2, 3, 0.2), C(0, -0.4, 0), rgb(206, 220, 238))
		local bolt = rgb(255, 206, 66)
		b(V(0.36, 0.9, 0.34), C(0.04, -2.12, 0) * A(0, 0, 0.3), bolt) b(V(0.72, 0.28, 0.34), C(0.02, -2.48, 0) * A(0, 0, -0.35), shade(bolt, 0.05)) b(V(0.32, 0.72, 0.34), C(0.18, -2.74, 0) * A(0, 0, 0.42), bolt)
	end,
	closed = function()
		rolled(rgb(244, 248, 254), rgb(208, 220, 238), rgb(206, 220, 238), rgb(255, 206, 66))
		for i = 1, 5 do local a = i * 1.257 puff(V(cos(a) * 0.36, 1.2 + i % 2 * 0.2, sin(a) * 0.36), 0.56, WHITE) end
		b(V(0.2, 0.2, 0.2), C(0, -2.38, 0) * A(0.62, 0, pi / 4), rgb(96, 176, 236))
	end,
}
SET.Jelly = {
	open = function()
		local SKIN = {rgb(236, 100, 176), rgb(204, 108, 220), rgb(164, 122, 240), rgb(214, 196, 252)}
		local r = {ring(8, 3.1, 0.7), ring(8, 2.98, 1.35), ring(8, 2.1, 2.25), ring(8, 0.9, 2.72), {V(0, 2.84, 0)}}
		dome(r, function(k, i) return shade(SKIN[k], i % 2 == 0 and 0.05 or -0.05) end)
		dome({ring(8, 2.95, 0.82), {V(0, 1.4, 0)}}, function(_, i) return shade(rgb(112, 66, 168), i % 2 * 0.1) end)
		for i = 1, 8 do
			local p, q = r[1][i], r[1][i % 8 + 1]
			tri(p, q, (p + q) / 2 * V(0.97, 1, 0.97) - V(0, 0.46, 0), rgb(250, 156, 206), (p + q) * FLAT) -- frills
			dot(on(r, 2, i, 0.5, 0.45), i % 2 == 0 and 0.3 or 0.2, rgb(250, 206, 244))
			local a, at = pi / 8 + (i - 1) * pi / 4, p * V(0.93, 1, 0.93) -- a tentacle
			for k = 1, 4 do
				local to = V(cos(a) * (2.88 - k % 2 * 0.26), 0.7 - k * (i % 2 == 0 and 0.5 or 0.36), sin(a) * (2.88 - k % 2 * 0.26))
				b(V(0.2 - k * 0.025, 0.1, (to - at).Magnitude + 0.06), CFrame.lookAt((at + to) / 2, to, V(cos(a), 0.01, sin(a))), k % 2 == 0 and rgb(250, 186, 224) or rgb(236, 130, 200))
				at = to
			end
		end
		for i = 1, 4 do local a = i * pi / 2 for k = 0, 2 do b(V(0.5 - k * 0.1, 0.62, 0.09), C(cos(a) * (0.55 - k % 2 * 0.16), 0.95 - k * 0.55, sin(a) * (0.55 - k % 2 * 0.16)) * A(0, pi / 2 - a, 0) * A(k % 2 * 0.5 - 0.25, 0, 0), shade(rgb(232, 178, 250), k * -0.06)) end end
		grip(rgb(150, 96, 206), rgb(236, 100, 176), 2.6)
	end,
	closed = function()
		local r = rolled(rgb(204, 108, 220), rgb(236, 100, 176), rgb(150, 96, 206), rgb(236, 100, 176))
		for i = 1, 6 do dot(on(r, 1, i, 0.5, 0.5 + i % 2 * 0.24), 0.08, rgb(250, 206, 244)) end
		for i = 1, 3 do local a = i * 2.09 b(V(0.1, 1.5, 0.08), C(cos(a) * 0.52, 0.6, sin(a) * 0.52) * A(sin(a) * -0.12, 0, cos(a) * 0.12), rgb(250, 186, 224)) end
	end,
}
SET.Shark = {
	open = function()
		local grey, r = rgb(96, 126, 152), {ring(8, 2.84, 0.6), ring(8, 3.1, 1.1), ring(8, 2.35, 1.95), ring(8, 1, 2.42), {V(0, 2.5, 0)}}
		dome(r, function(k, i) return k == 1 and shade(rgb(232, 238, 242), i % 2 * -0.04) or shade(grey, (i % 2 == 0 and 0.06 or -0.06) + k * 0.02) end)
		dome({ring(8, 2.74, 0.68), {V(0, 1.6, 0)}}, function(_, i) return shade(rgb(166, 50, 62), i % 2 * -0.12) end) -- its mouth, with your head in it
		for i = 1, 8 do
			local p, q = r[1][i], r[1][i % 8 + 1]
			for k = 0, 1 do
				local a, z = p:Lerp(q, k / 2 + 0.04), p:Lerp(q, k / 2 + 0.46)
				tri(a, z, (a + z) / 2 * V(0.96, 1, 0.96) - V(0, 0.52, 0), WHITE, (a + z) * FLAT, 0.12)
			end
		end
		for k = 0, 1 do -- the fin: one side of it each
			local x = k == 0 and 0.13 or -0.13
			tri(V(x, 2.1, 1.35), V(x * 0.4, 3.42, -0.85), V(x, 2.15, -1.05), shade(grey, k * -0.1 - 0.08), V(x, 0, 0), 0.13)
		end
		for s = -1, 1, 2 do
			local side = s < 0 and 3 or 1
			dot(on(r, 2, side, s < 0 and 0.24 or 0.76, 0.5), 0.27, WHITE) dot(on(r, 2, side, s < 0 and 0.22 or 0.78, 0.5, 0.07), 0.16, BLACK)
			for k = 0, 2 do b(V(0.09, 0.1, 0.62), on(r, 2, s < 0 and 4 or 8, 0.36 + k * 0.14, 0.42), shade(grey, -0.35)) end
		end
		grip(rgb(66, 80, 98), rgb(232, 238, 242), 2.4)
	end,
	closed = function()
		rolled(rgb(96, 126, 152), rgb(82, 110, 136), rgb(66, 80, 98), rgb(232, 238, 242), WHITE)
		tri(V(-0.42, 1, 0), V(-0.98, -0.1, 0), V(-0.3, 0, 0), rgb(82, 110, 136), V(0, 0, 1), 0.16)
		for s = -1, 1, 2 do b(V(0.14, 0.14, 0.1), C(s * 0.22, 0.9, 0.44), BLACK) end
		for k = -1, 1 do b(V(0.11, 0.16, 0.08), C(k * 0.13, 0.58, 0.42) * A(0, 0, pi / 4), WHITE) end
	end,
}
SET.Galaxy = {
	open = function()
		local SKY = {rgb(38, 34, 98), rgb(66, 42, 140), rgb(116, 58, 178)}
		local r = {ring(8, 3.1, 0.82), ring(8, 2.35, 1.68), ring(8, 1.1, 2.26), {V(0, 2.42, 0)}}
		dome(r, function(k, i) return shade(SKY[k]:Lerp(SKY[k % 3 + 1], i % 4 * 0.14), i % 2 * 0.1) end)
		for i = 1, 8 do
			local p, q = r[1][i], r[1][i % 8 + 1]
			b(V(0.12, 0.12, (q - p).Magnitude * 0.98), CFrame.lookAt((p + q) / 2 * V(0.985, 1, 0.985), q * V(0.985, 1, 0.985)), rgb(250, 208, 110))
			star(on(r, 1, i, 0.28 + i % 3 * 0.2, 0.34 + i % 2 * 0.3) * A(0, i, 0), i % 2 == 0 and 0.56 or 0.34, i % 3 == 0 and WHITE or rgb(255, 224, 128))
			if i % 2 == 0 then star(on(r, 2, i, 0.5, 0.5) * A(0, i * 0.7, 0), 0.34, rgb(180, 236, 255)) else b(V(0.12, 0.08, 0.12), on(r, 1, i, 0.8, 0.7), WHITE) b(V(0.1, 0.08, 0.1), on(r, 2, i, 0.36, 0.36), rgb(255, 190, 236)) end
		end
		puff(V(0, 2.95, 0), 0.94, rgb(246, 150, 96)) -- a planet with a ring
		for i = 1, 8 do local a = i * pi / 4 b(V(0.62, 0.07, 0.26), C(0, 2.95, 0) * A(0.32, 0, 0.2) * A(0, a, 0) * C(0, 0, 0.72), i % 2 == 0 and rgb(255, 226, 168) or rgb(250, 206, 140)) end
		grip(rgb(206, 206, 232), rgb(116, 58, 178), 2.6)
		b(V(0.42, 0.16, 0.42), C(0, -2.06, 0), rgb(250, 208, 110))
	end,
	closed = function()
		local r = rolled(rgb(38, 34, 98), rgb(66, 42, 140), rgb(206, 206, 232), rgb(116, 58, 178), rgb(250, 208, 110))
		for i = 1, 6 do star(on(r, 1, i, 0.5, 0.42 + i % 3 * 0.2) * A(0, i, 0), 0.24, i % 2 == 0 and WHITE or rgb(255, 224, 128)) end
		dome({ring(6, 0.6, 1.18, 0), ring(6, 0.6, 1.34, 0)}, function() return rgb(250, 208, 110) end)
	end,
}
SET.Golden = {
	open = function()
		local gold, pale, ruby = rgb(252, 192, 52), rgb(255, 226, 122), rgb(224, 44, 78)
		local r = {ring(10, 3.02, 0.92), ring(10, 2.45, 1.66), ring(10, 1.3, 2.2), {V(0, 2.42, 0)}}
		dome(r, function(k, i) return shade(i % 2 == 0 and gold or pale, (k - 2) * 0.03) end)
		for i = 1, 10 do
			local p, q = r[1][i], r[1][i % 10 + 1]
			tri(p, q, (p + q) / 2 - V(0, 0.55, 0), shade(gold, -0.12), (p + q) * FLAT)
			b(V(0.24, 0.24, 0.24), C(p * V(1.0, 1, 1.0) - V(0, 0.1, 0)) * A(0.62, i * -pi / 5, pi / 4), i % 2 == 0 and ruby or rgb(64, 156, 230))
			b(V(0.1, 0.1, 1.5), on(r, 2, i, 0, 0.5) * A(0, 0, 0), shade(gold, -0.16))
		end
		local crown = ring(5, 0.66, 2.44, 0.31)
		for i = 1, 5 do
			local p, q = crown[i], crown[i % 5 + 1]
			local up = V(0, 0.42, 0)
			tri(p, q, p * V(1.1, 1, 1.1) + up, gold, (p + q) * FLAT, 0.12) tri(q, q * V(1.1, 1, 1.1) + up, p * V(1.1, 1, 1.1) + up, gold, (p + q) * FLAT, 0.12)
			tri(p * V(1.1, 1, 1.1) + up, q * V(1.1, 1, 1.1) + up, (p + q) / 2 * V(1.35, 1, 1.35) + V(0, 0.95, 0), pale, (p + q) * FLAT, 0.12)
			b(V(0.18, 0.18, 0.18), C((p + q) / 2 * V(1.12, 1, 1.12) + V(0, 0.24, 0)) * A(0.62, i, pi / 4), ruby)
		end
		grip(rgb(255, 244, 214), gold, 2.5)
		b(V(0.44, 0.16, 0.44), C(0, -2.06, 0), ruby)
	end,
	closed = function()
		local gold, ruby = rgb(252, 192, 52), rgb(224, 44, 78)
		rolled(gold, rgb(255, 226, 122), rgb(255, 244, 214), gold, ruby)
		dome({ring(6, 0.62, 1.1, 0), ring(6, 0.64, 1.34, 0)}, function() return shade(gold, -0.12) end)
		for i = 1, 6 do local a = i * pi / 3 + pi / 6 b(V(0.16, 0.16, 0.16), C(cos(a) * 0.57, 1.22, sin(a) * 0.57) * A(0.62, 0, pi / 4), i % 2 == 0 and ruby or rgb(64, 156, 230)) end
	end,
}

---------------------------------------------------------------- building
function B.one(key, i)
	local kit, said = game:GetService("ReplicatedStorage").LowPolyKit, {}
	for _, kind in {"open", "closed"} do
		list = {}
		SET[key][kind]()
		local n = #list
		for k, p in list do if p.CFrame.Rotation == CFrame.identity then list[1], list[k] = p, list[1] break end end -- the first piece decides which way the whole thing points
		local u, ok, why = LP.merge(list, "Core")
		if not ok then for _, p in list do p:Destroy() end error(key .. " " .. kind .. ": " .. tostring(why)) end
		u.Material, u.CanCollide, u.CanQuery, u.CanTouch, u.CastShadow = Enum.Material.SmoothPlastic, false, false, false, true
		local name = (kind == "open" and "Open" or "Closed") .. i
		if kit:FindFirstChild(name) then kit[name]:Destroy() end
		local m = Instance.new("Model")
		m.Name, u.Parent, m.PrimaryPart, m.Parent = name, m, u, kit
		table.insert(said, ("%s %d pieces, %d triangles, %.2f x %.2f x %.2f at %.2f, %.2f, %.2f"):format(name, n, u.TriangleCount, u.Size.X, u.Size.Y, u.Size.Z, u.Position.X, u.Position.Y, u.Position.Z))
	end
	return key .. ": " .. table.concat(said, " | ")
end
function B.all()
	local said = {}
	for i, u in require(game:GetService("ReplicatedStorage").PuddleGoods).UMBRELLAS do if SET[u.key] then table.insert(said, B.one(u.key, i)) task.wait() end end
	return table.concat(said, "\n")
end
return B
