-- Builds what swims and floats out at sea: LowPolyKit.Dolphin, Whale, Bottle, Duck, Crate and Raft. All in one:
-- require(game.ServerStorage.WorldSealife).all()
-- They look to -z, and y = 0 is where the water is. A part with a Hinge moves: PuddleSea bends it around that point
local S = {}
local LP = require(game:GetService("ServerStorage").LowPoly)
local V, C, A, rgb, rad, pi, sin, cos = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, math.rad, math.pi, math.sin, math.cos
local WHITE, BLACK, WOOD = rgb(250, 250, 252), rgb(34, 34, 44), Enum.Material.Wood
local shade = LP.shade
local list -- the pieces of what's being built

---------------------------------------------------------------- helpers
local function b(size, cf, color, mat) table.insert(list, LP.block(workspace, "Bit", size, cf, color, mat)) end
local function tri(p, q, r, color, out, thick) for _, w in LP.tri(workspace, "Bit", p, q, r, thick or 0.12, out, color) do table.insert(list, w) end end
local function hoop(z, w, h, y) -- eight points around the z axis, w and h away from it. Side 8 is on top, 4 below, 2 on the right and 6 on the left
	local l = {}
	for i = 1, 8 do local a = (i - 0.5) * pi / 4 l[i] = V(sin(a) * w, (y or 0) + cos(a) * h, z) end
	return l
end
local function skin(rings, paint, thick) -- from the nose to the tail. The first and the last can be a single point
	for k = 1, #rings - 1 do
		local lo, hi = rings[k], rings[k + 1]
		local mid, n = V(0, 0, 0), 0
		for _, l in {lo, hi} do for _, p in l do mid += p / #l / 2 end end
		for i = 1, 8 do
			local j = i % 8 + 1
			local p, q, r, s = lo[i] or lo[1], lo[j] or lo[1], hi[i] or hi[1], hi[j] or hi[1]
			local away, color = (p + q + r + s) / 4 - mid, paint(k, i)
			if #lo > 1 then tri(p, q, r, color, away, thick) end
			if #hi > 1 then tri(q, s, r, color, away, thick) end
		end
	end
end
local function flat(p, q, r, color, thick) tri(p, q, r, color, V(0, 1, 0), thick) end
local function part(m, name, hinge, color, make) -- the first piece keeps the whole thing straight
	list = {}
	b(V(0.3, 0.3, 0.3), C(hinge or V(0, 0, 0)), color)
	make()
	local u, ok, err = LP.merge(list, name)
	assert(ok, err)
	u.CanCollide, u.CanQuery, u.CanTouch, u.CastShadow = false, false, false, true
	if hinge then u:SetAttribute("Hinge", hinge) end
	u.Parent = m
	return u
end

---------------------------------------------------------------- the models
local MAKE = {}
function MAKE.Dolphin(m)
	local TOP, SIDE, BELLY = rgb(78, 108, 146), rgb(138, 168, 198), rgb(238, 242, 246)
	local function paint(k, i) return (i == 8 or i == 1 or i == 7) and shade(TOP, k % 2 * 0.06) or (i == 2 or i == 6) and shade(SIDE, k % 2 * -0.04) or BELLY end
	part(m, "Core", nil, SIDE, function()
		skin({{V(0, -0.26, -4.9)}, hoop(-4.7, 0.2, 0.15, -0.24), hoop(-3.75, 0.36, 0.28, -0.16), hoop(-3.3, 0.74, 0.7, 0.08), hoop(-2.3, 1.02, 1.02, 0.08), hoop(-0.6, 1.18, 1.22), hoop(1, 0.92, 1), hoop(2.4, 0.5, 0.62, 0.04)}, paint, 0.14)
		for s = -1, 1, 2 do
			tri(V(s * 0.12, 1.05, -0.7), V(s * 0.03, 2.35, 1.25), V(s * 0.12, 0.85, 0.95), shade(TOP, -0.1), V(s, 0, 0), 0.13)
			b(V(0.12, 0.28, 0.26), C(s * 0.84, 0.16, -2.95) * A(0, s * 0.3, 0), BLACK)
			b(V(0.13, 0.1, 0.1), C(s * 0.86, 0.24, -3) * A(0, s * 0.3, 0), WHITE)
			b(V(0.07, 0.07, 1.15), C(s * 0.3, -0.24, -4) * A(0, s * -0.14, 0), shade(TOP, -0.35)) -- the smile
			b(V(0.07, 0.07, 0.5), C(s * 0.55, -0.12, -3.3) * A(rad(-32), s * -0.6, 0), shade(TOP, -0.35))
		end
	end)
	for s = -1, 1, 2 do
		local at = V(s * 0.8, -0.55, -1.7)
		part(m, s < 0 and "FinL" or "FinR", at, TOP, function()
			tri(at + V(0, 0, -0.5), at + V(s * 1.55, -0.75, 1.1), at + V(0, 0, 0.55), shade(TOP, -0.05), V(0, 1, 0), 0.16)
		end)
	end
	part(m, "Tail", V(0, 0.04, 2.35), SIDE, function()
		skin({hoop(2.35, 0.51, 0.63, 0.04), hoop(3.4, 0.29, 0.38, 0.04), {V(0, 0.04, 4.7)}}, paint, 0.12)
		for s = -1, 1, 2 do flat(V(0, 0.12, 3.85), V(s * 1.75, 0.12, 5.25), V(0, 0.12, 4.75), shade(TOP, s * 0.04), 0.16) end
	end)
end
function MAKE.Whale(m)
	local TOP, SIDE, BELLY = rgb(44, 70, 112), rgb(66, 98, 146), rgb(212, 222, 232)
	local function paint(k, i) return (i == 8 or i == 1 or i == 7) and shade(TOP, k % 2 * 0.07) or (i == 2 or i == 6) and shade(SIDE, k % 2 * -0.06) or shade(BELLY, (i + k) % 2 * -0.05) end
	part(m, "Core", nil, SIDE, function()
		skin({{V(0, -0.6, -18)}, hoop(-17, 2.2, 1.3, -0.5), hoop(-14.5, 4.4, 3.2, -0.4), hoop(-9.5, 5.9, 4.9, -0.4), hoop(-3, 6.2, 5.3, -0.3), hoop(3.5, 4.9, 4.4), hoop(9, 2.7, 2.7, 0.2)}, paint, 0.5)
		for s = -1, 1, 2 do
			b(V(0.5, 1, 1), C(s * 5.3, 0.3, -10.6) * A(0, s * 0.24, 0), WHITE)
			b(V(0.6, 0.72, 0.72), C(s * 5.36, 0.26, -10.75) * A(0, s * 0.24, 0), BLACK)
			b(V(0.3, 0.24, 7), C(s * 4.7, -1.05, -13.2) * A(rad(4), s * 0.42, 0), shade(TOP, -0.3)) -- its mouth
			for k = 0, 3 do b(V(0.24, 0.2, 9.5 - k), C(s * (0.6 + k * 1.15), -5.35 + k * 0.42, -6.6) * A(rad(1.5), 0, s * rad(22)), shade(BELLY, -0.22)) end
			for k = 1, 5 do b(V(0.5, 0.4, 0.5), C(s * (1.2 + k % 3 * 0.7), 3.3 - k % 3 * 0.35 - k * 0.12 + (k > 3 and 0.9 or 0), -14 + k * 1.3) * A(0, k, 0), rgb(196, 204, 206)) end -- things that live on it
			tri(V(s * 0.4, 4.1, 2.2), V(s * 0.1, 6, 5.8), V(s * 0.4, 3.2, 6), shade(TOP, -0.08), V(s, 0, 0), 0.4)
		end
		b(V(1.1, 0.3, 1.5), C(0, 4.55, -8.6), shade(TOP, -0.35)) -- where it breathes
	end)
	for s = -1, 1, 2 do
		local at = V(s * 5.2, -2.6, -6.5)
		part(m, s < 0 and "FinL" or "FinR", at, TOP, function()
			tri(at + V(0, 0, -1.7), at + V(s * 7.6, -1.6, 3.4), at + V(0, 0, 1.7), TOP, V(0, 1, 0), 0.5)
			tri(at + V(0, -0.4, -1.6), at + V(s * 7.5, -2, 3.4), at + V(0, -0.4, 1.6), BELLY, V(0, -1, 0), 0.2)
		end)
	end
	part(m, "Tail", V(0, 0.2, 8.8), SIDE, function()
		skin({hoop(8.8, 2.75, 2.75, 0.2), hoop(12.5, 1.5, 1.6, 0.3), hoop(16, 0.7, 0.7, 0.4), {V(0, 0.4, 17.4)}}, paint, 0.4)
		for s = -1, 1, 2 do
			flat(V(0, 0.65, 14.6), V(s * 6.6, 0.75, 18.2), V(0, 0.65, 17.6), shade(TOP, s * 0.04), 0.5)
			tri(V(0, 0.2, 14.8), V(s * 6.4, 0.3, 18.1), V(0, 0.2, 17.5), BELLY, V(0, -1, 0), 0.15)
		end
	end)
end
function MAKE.Bottle(m) -- lies on its side, the neck to the front
	local GLASS, PAPER = rgb(104, 196, 150), rgb(252, 238, 204)
	part(m, "Core", nil, PAPER, function()
		b(V(0.62, 0.62, 1.7), C(0, 0, 0.35), PAPER) b(V(0.62, 0.62, 1.7), C(0, 0, 0.35) * A(0, 0, pi / 4), shade(PAPER, -0.05))
		b(V(0.7, 0.7, 0.3), C(0, 0, 0.35), rgb(214, 66, 62)) b(V(0.7, 0.7, 0.3), C(0, 0, 0.35) * A(0, 0, pi / 4), rgb(214, 66, 62))
		b(V(0.42, 0.42, 0.7), C(0, 0, -2.4), rgb(188, 136, 88)) b(V(0.42, 0.42, 0.7), C(0, 0, -2.4) * A(0, 0, pi / 4), rgb(170, 118, 74))
	end)
	part(m, "Glass", nil, GLASS, function()
		skin({hoop(-2.25, 0.36, 0.36), hoop(-1.4, 0.36, 0.36), hoop(-0.85, 0.92, 0.92), hoop(1.35, 0.92, 0.92), hoop(1.6, 0.74, 0.74), {V(0, 0, 1.6)}}, function(k, i) return shade(GLASS, (i + k) % 2 * 0.08) end, 0.08)
	end).Transparency = 0.38
end
function MAKE.Duck(m)
	local Y, O = rgb(255, 208, 58), rgb(244, 128, 44)
	local function paint(k, i) return shade(Y, (i + k) % 2 * -0.05 - (i > 2 and i < 6 and 0.06 or 0)) end
	part(m, "Core", nil, Y, function()
		skin({{V(0, 0.4, -2.1)}, hoop(-1.7, 0.95, 0.75, 0.35), hoop(-0.8, 1.6, 1.2, 0.3), hoop(0.5, 1.7, 1.25, 0.3), hoop(1.5, 1.1, 0.85, 0.55), {V(0, 1.75, 2.6)}}, paint, 0.2)
		skin({{V(0, 2.3, -2.15)}, hoop(-1.95, 0.7, 0.66, 2.3), hoop(-1.4, 1.12, 1.06, 2.35), hoop(-0.6, 1.14, 1.08, 2.35), hoop(0, 0.72, 0.68, 2.3), {V(0, 2.3, 0.22)}}, paint, 0.2)
		b(V(1.1, 0.24, 0.8), C(0, 2.16, -2.35) * A(rad(-6), 0, 0), O)
		b(V(0.84, 0.2, 0.6), C(0, 1.96, -2.2) * A(rad(10), 0, 0), shade(O, -0.14))
		for s = -1, 1, 2 do
			b(V(0.16, 0.42, 0.36), C(s * 0.86, 2.66, -1.62) * A(0, s * 0.5, 0), BLACK)
			b(V(0.17, 0.15, 0.14), C(s * 0.88, 2.78, -1.7) * A(0, s * 0.5, 0), WHITE)
			tri(V(s * 1.62, 0.95, -0.7), V(s * 1.72, 0.1, 0.1), V(s * 1.5, 1.15, 1.5), shade(Y, 0.1), V(s, 0.2, 0), 0.18)
		end
	end)
end
function MAKE.Crate(m)
	local P, E = rgb(196, 144, 92), rgb(140, 92, 56)
	part(m, "Core", nil, P, function()
		b(V(2.9, 2.9, 2.9), C(0, 0, 0), P, Enum.Material.WoodPlanks)
		for x = -1, 1, 2 do for z = -1, 1, 2 do
			b(V(0.5, 3.2, 0.5), C(x * 1.4, 0, z * 1.4), E, WOOD)
			b(V(0.5, 0.5, 3.2), C(x * 1.4, z * 1.4, 0), shade(E, 0.06), WOOD)
			b(V(3.2, 0.5, 0.5), C(0, x * 1.4, z * 1.4), shade(E, -0.05), WOOD)
		end end
		for s = -1, 1, 2 do -- a drop painted on it
			b(V(1, 1, 0.1), C(0, -0.2, s * 1.48) * A(0, 0, pi / 4), rgb(66, 150, 204)) b(V(1.2, 0.86, 0.1), C(0, -0.34, s * 1.485), rgb(66, 150, 204))
			b(V(0.1, 1, 1), C(s * 1.48, -0.2, 0) * A(pi / 4, 0, 0), rgb(66, 150, 204)) b(V(0.1, 0.86, 1.2), C(s * 1.485, -0.34, 0), rgb(66, 150, 204))
		end
	end)
end
function MAKE.Raft(m) -- the chest from the islands goes on top
	local L = rgb(172, 124, 82)
	part(m, "Core", nil, L, function()
		for k = -2, 2 do b(V(1.12, 0.8, 6.4 + k % 2 * 0.7), C(k * 1.16, 0.15, 0), shade(L, k % 2 * 0.1), WOOD) end
		for s = -1, 1, 2 do b(V(6.2, 0.3, 0.6), C(0, 0.6, s * 2.3), rgb(120, 80, 50), WOOD) end
		b(V(0.34, 6.4, 0.34), C(0, 3.6, 2.5), rgb(120, 80, 50), WOOD)
		for k = 0, 2 do b(V(0.14, 0.72, 2.5 - k * 0.5), C(0, 6.3 - k * 0.7, 2.6 + (2.5 - k * 0.5) / 2), k % 2 == 0 and rgb(222, 74, 70) or WHITE) end
	end)
end

function S.build(name)
	local kit = game:GetService("ReplicatedStorage").LowPolyKit
	local m = Instance.new("Model")
	m.Name = name
	MAKE[name](m)
	m.WorldPivot = C(0, 0, 0) -- so it also grows and shrinks around that point
	local old = kit:FindFirstChild(name)
	if old then old:Destroy() end
	m.Parent = kit
	return m
end
function S.all() for name in MAKE do S.build(name) end end
return S
