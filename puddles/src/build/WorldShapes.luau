-- Build tool: low-poly shapes, material shortcuts and kit placement for the open world.
local SS = game:GetService("ServerStorage")
local LP = require(SS.LowPoly:Clone())
local kit = game:GetService("ReplicatedStorage").LowPolyKit
local S = {LP = LP, kit = kit}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local MATS = {grass = {M.Grass, "PI_Grass"}, rock = {M.Rock, "PI_Rock"}, sand = {M.Sand, "PI_Sand"}, bark = {M.Wood, "PI_Bark"}, planks = {M.WoodPlanks, "PI_Planks"},
	leaf = {M.LeafyGrass, "PI_Leaf"}, brick = {M.Brick, "PI_Brick"}, flat = {M.SmoothPlastic, ""}, neon = {M.Neon, ""}, glass = {M.Glass, ""}}
function S.style(p, mat, color)
	p.Material, p.MaterialVariant = MATS[mat][1], MATS[mat][2]
	if color then
		if p:IsA("PartOperation") then p.UsePartColor = true end
		p.Color = color
	end
	return p
end
function S.block(parent, name, size, cf, color, mat, solid)
	local p = LP.block(parent, name, size, cf, color)
	S.style(p, mat or "flat")
	p.CanCollide = solid ~= false
	return p
end
function S.tri(parent, name, a, b, c, t, out, color, mat)
	local made = LP.tri(parent, name, a, b, c, t, out, color)
	for _, p in made do S.style(p, mat or "flat") end
	return made
end

-- closed shell from a list of rings (each a list of points); a ring with one point is a tip
function S.loft(parent, name, rings, t, color, mat, capLow, capHigh)
	local parts = {}
	local function add(a, b, c, out, col) for _, p in S.tri(parent, name, a, b, c, t, out, col, mat) do table.insert(parts, p) end end
	local function col(k, i) return typeof(color) == "function" and color(k, i) or color end
	local function mid(r) local s = Vector3.zero for _, p in r do s += p end return s / #r end
	for k = 1, #rings - 1 do
		local lo, hi = rings[k], rings[k + 1]
		local m = (mid(lo) + mid(hi)) / 2
		local n = math.max(#lo, #hi)
		for i = 1, n do
			local j = i % n + 1
			local a, b = lo[#lo == 1 and 1 or i], lo[#lo == 1 and 1 or j]
			local c, d = hi[#hi == 1 and 1 or i], hi[#hi == 1 and 1 or j]
			if #lo > 1 then add(a, b, #hi == 1 and c or d, (a + b) / 2 - m, col(k, i)) end
			if #hi > 1 then add(a, d, c, (c + d) / 2 - m, col(k, i)) end
		end
	end
	local function cap(r, dir, k)
		for i = 2, #r - 1 do add(r[1], r[i], r[i + 1], dir, col(k, i)) end
	end
	if capLow and #rings[1] > 1 then cap(rings[1], mid(rings[1]) - mid(rings[2]), 1) end
	if capHigh and #rings[#rings] > 1 then cap(rings[#rings], mid(rings[#rings]) - mid(rings[#rings - 1]), #rings - 1) end
	return parts
end
function S.ring(n, r, y, turn, rz)
	local out = {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + (turn or 0)
		out[i] = V(math.cos(a) * r, y, math.sin(a) * (rz or r))
	end
	return out
end
function S.merge(parts, name, fidelity)
	local home = parts[1].Parent
	-- start from a small upright block hidden inside, so the result isn't tilted like its first triangle
	local first = parts[1]
	local seed = LP.block(home, name, V(0.2, 0.2, 0.2), C((first.CFrame * C(0, 0, 0)).Position), first.Color)
	seed.Material, seed.MaterialVariant = first.Material, first.MaterialVariant
	table.insert(parts, 1, seed)
	local u, ok, why = LP.merge(parts, name, fidelity)
	if not ok then error("merge failed for " .. name .. ": " .. tostring(why)) end
	u.Parent = home
	return u
end

---------------------------------------------------------------- reusable templates, one stud big, stretched when placed
local store = SS:FindFirstChild("WorldTemplates")
if not store then store = Instance.new("Folder") store.Name, store.Parent = "WorldTemplates", SS end
local WORK = workspace
local function make(name, rings, fidelity, capLow, capHigh, t)
	if store:FindFirstChild(name) then return store[name] end
	local f = Instance.new("Folder")
	f.Parent = WORK
	for _, r in rings do for i, p in r do r[i] = p * 10 end end
	local parts = S.loft(f, name, rings, t or 1.4, Color3.new(1, 1, 1), "flat", capLow, capHigh)
	local u = S.merge(parts, name, fidelity or Enum.CollisionFidelity.Hull)
	u.UsePartColor = true
	u.CFrame = C()
	u.Parent = store
	f:Destroy()
	return u
end
local rng = Random.new(5)
function S.templates()
	local ring = S.ring
	make("Hex", {ring(6, 0.5, -0.5), ring(6, 0.5, 0.5)}, nil, true, true)
	make("Taper", {ring(6, 0.5, -0.5), ring(6, 0.32, 0.5)}, nil, true, true)
	make("Cone", {ring(7, 0.5, -0.5), {V(0, 0.5, 0)}}, nil, true)
	make("Cap", {{V(0, -0.2, 0)}, ring(9, 0.5, -0.36), ring(9, 0.49, -0.12, 0.2), ring(9, 0.33, 0.24, 0.4), {V(0, 0.5, 0)}})
	make("Crystal", {ring(5, 0.3, -0.5), ring(5, 0.5, 0.08, 0.3), {V(0.08, 0.5, 0.05)}}, nil, true)
	local b = {}
	for k, e in {{0.3, -0.45}, {0.5, -0.12}, {0.44, 0.2}, {0.2, 0.46}} do
		b[k] = ring(7, e[1], e[2], k * 0.4)
		for i, p in b[k] do b[k][i] = p * rng:NextNumber(0.86, 1.08) end
	end
	make("Boulder", b, nil, true, true)
	-- a curved rib: square tube swept along an arc
	local rib = {}
	for k = 0, 7 do
		local a = k / 7 * math.rad(118)
		local r, w = 0.5, 0.055 * (1 - (k / 7) ^ 2 * 0.72)
		local c = V(math.sin(a) * r, 0, -math.cos(a) * r) -- arc in the XZ plane, stood up when placed
		local out = V(math.sin(a), 0, -math.cos(a))
		rib[k + 1] = {c + out * w + V(0, w, 0), c - out * w + V(0, w, 0), c - out * w - V(0, w, 0), c + out * w - V(0, w, 0)}
	end
	make("Rib", rib, Enum.CollisionFidelity.PreciseConvexDecomposition, true, true, 0.22)
	return store
end
-- place a template: size is the finished size in studs
function S.shape(parent, kind, size, cf, color, mat, name, solid)
	local src = store[kind]
	local u = src:Clone()
	u.Name = name or kind
	u.Size = src.Size / 10 * size
	u.CFrame, u.Anchored, u.CanCollide = cf, true, solid ~= false
	S.style(u, mat or "flat", color)
	u.Parent = parent
	return u
end

---------------------------------------------------------------- kit models
local FLIP = A(math.pi, 0, 0)
function S.under(cf) -- where something sits in the upside-down copy
	local p = cf.Position
	local _, yaw = cf:ToOrientation()
	return C(p.X, -100 - p.Y, p.Z) * FLIP * A(0, -yaw, 0)
end
function S.put(parent, name, cf, scale, paint)
	local m = kit[name]:Clone()
	m:ScaleTo(scale or 1)
	local grow = scale or 1
	m:PivotTo(cf)
	for _, p in m:GetChildren() do
		if p:IsA("BasePart") then
			p.Anchored = true
			local h = p:GetAttribute("Hinge")
			if h then p:SetAttribute("Hinge", cf * (h * grow)) end
			if paint then paint(p) end
		end
	end
	m.Parent = parent
	return m
end
return S
