-- a tiny stand-in for the Roblox API: enough to run my build scripts and write down every part they make
local unpack = table.unpack
local fmt = string.format
string.format = function(f, ...) -- %d takes any number, like Luau
	local a, i = {...}, 0
	for spec in f:gmatch("%%[%-%+ #0]*%d*%.?%d*([%a%%])") do if spec ~= "%" then i = i + 1 if spec == "d" and type(a[i]) == "number" then a[i] = a[i] >= 0 and math.floor(a[i]) or math.ceil(a[i]) end end end
	return fmt(f, unpack(a, 1, select("#", ...)))
end
function __iter(a, b, c)
	if type(a) == "function" then return a, b, c end
	local n, keys, k = 0, nil, 0
	return function() -- arrays first in order, then the rest
		if not keys then
			k = k + 1
			if rawget(a, k) ~= nil then return k, a[k] end
			n = k - 1
			keys = {}
			for q in next, a do if not (type(q) == "number" and q >= 1 and q <= n and q % 1 == 0) then keys[#keys + 1] = q end end
			table.sort(keys, function(x, y) return tostring(x) < tostring(y) end)
			k = 0
		end
		k = k + 1
		local q = keys[k]
		if q ~= nil then return q, a[q] end
	end
end
math.clamp = function(x, a, b) return math.max(a, math.min(b, x)) end
math.round = function(x) return math.floor(x + 0.5) end
math.sign = function(x) return x > 0 and 1 or x < 0 and -1 or 0 end
math.atan2 = function(y, x) return math.atan(y, x) end
math.pow = function(a, b) return a ^ b end
local perm = {}
do local x = 1234 for i = 0, 255 do perm[i] = i end for i = 255, 1, -1 do x = (x * 1103515245 + 12345) % 2147483648 local j = x % (i + 1) perm[i], perm[j] = perm[j], perm[i] end for i = 256, 511 do perm[i] = perm[i - 256] end end
local function grad(h, x, y, z) h = h & 15 local u = h < 8 and x or y local v = h < 4 and y or (h == 12 or h == 14) and x or z return ((h & 1) == 0 and u or -u) + ((h & 2) == 0 and v or -v) end
math.noise = function(x, y, z)
	y, z = y or 0, z or 0
	local X, Y, Z = math.floor(x) & 255, math.floor(y) & 255, math.floor(z) & 255
	x, y, z = x - math.floor(x), y - math.floor(y), z - math.floor(z)
	local function f(t) return t * t * t * (t * (t * 6 - 15) + 10) end
	local u, v, w = f(x), f(y), f(z)
	local A = perm[X] + Y local AA, AB = perm[A] + Z, perm[A + 1] + Z
	local B = perm[X + 1] + Y local BA, BB = perm[B] + Z, perm[B + 1] + Z
	local function l(t, a, b) return a + t * (b - a) end
	return l(w, l(v, l(u, grad(perm[AA], x, y, z), grad(perm[BA], x - 1, y, z)), l(u, grad(perm[AB], x, y - 1, z), grad(perm[BB], x - 1, y - 1, z))),
		l(v, l(u, grad(perm[AA + 1], x, y, z - 1), grad(perm[BA + 1], x - 1, y, z - 1)), l(u, grad(perm[AB + 1], x, y - 1, z - 1), grad(perm[BB + 1], x - 1, y - 1, z - 1))))
end
table.find = function(t, v) for i, x in ipairs(t) do if x == v then return i end end end
table.clear = function(t) for k in pairs(t) do t[k] = nil end end
table.clone = function(t) local r = {} for k, v in pairs(t) do r[k] = v end return r end
table.create = function(n, v) local r = {} for i = 1, n do r[i] = v end return r end

---------------------------------------------------------------- vectors
Vector3, CFrame, Color3, Vector2, UDim2, UDim = {}, {}, {}, {}, {}, {}
local VM, CM, KM = {}, {}, {}
local function V(x, y, z) return setmetatable({X = x or 0, Y = y or 0, Z = z or 0}, VM) end
Vector3.new = V
VM.__index = function(s, k)
	if k == "Magnitude" then return math.sqrt(s.X * s.X + s.Y * s.Y + s.Z * s.Z) end
	if k == "Unit" then local m = s.Magnitude return V(s.X / m, s.Y / m, s.Z / m) end
	return VM[k]
end
VM.Dot = function(a, b) return a.X * b.X + a.Y * b.Y + a.Z * b.Z end
VM.Cross = function(a, b) return V(a.Y * b.Z - a.Z * b.Y, a.Z * b.X - a.X * b.Z, a.X * b.Y - a.Y * b.X) end
VM.Lerp = function(a, b, t) return V(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t, a.Z + (b.Z - a.Z) * t) end
VM.__add = function(a, b) return V(a.X + b.X, a.Y + b.Y, a.Z + b.Z) end
VM.__sub = function(a, b) return V(a.X - b.X, a.Y - b.Y, a.Z - b.Z) end
VM.__unm = function(a) return V(-a.X, -a.Y, -a.Z) end
VM.__eq = function(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
VM.__mul = function(a, b) if type(a) == "number" then return V(a * b.X, a * b.Y, a * b.Z) elseif type(b) == "number" then return V(a.X * b, a.Y * b, a.Z * b) end return V(a.X * b.X, a.Y * b.Y, a.Z * b.Z) end
VM.__div = function(a, b) if type(b) == "number" then return V(a.X / b, a.Y / b, a.Z / b) end return V(a.X / b.X, a.Y / b.Y, a.Z / b.Z) end
VM.__tostring = function(a) return ("%.2f, %.2f, %.2f"):format(a.X, a.Y, a.Z) end
Vector3.zero, Vector3.one, Vector3.xAxis, Vector3.yAxis, Vector3.zAxis = V(0, 0, 0), V(1, 1, 1), V(1, 0, 0), V(0, 1, 0), V(0, 0, 1)
Vector2.new = function(x, y) return setmetatable({X = x or 0, Y = y or 0}, {__index = function(s, k) if k == "Magnitude" then return math.sqrt(s.X ^ 2 + s.Y ^ 2) elseif k == "Dot" then return function(a, b) return a.X * b.X + a.Y * b.Y end end end,
	__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end, __add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end, __mul = function(a, b) return Vector2.new(a.X * b, a.Y * b) end}) end
UDim2.fromScale = function(...) return {...} end UDim2.new, UDim2.fromOffset, UDim.new = UDim2.fromScale, UDim2.fromScale, UDim2.fromScale
-- cframe: p + rows r (r[1..9])
local function M(p, r) return setmetatable({p = p, r = r}, CM) end
local I3 = {1, 0, 0, 0, 1, 0, 0, 0, 1}
local function mm(a, b)
	local o = {}
	for i = 0, 2 do for j = 0, 2 do o[i * 3 + j + 1] = a[i * 3 + 1] * b[j + 1] + a[i * 3 + 2] * b[j + 4] + a[i * 3 + 3] * b[j + 7] end end
	return o
end
local function mv(a, v) return V(a[1] * v.X + a[2] * v.Y + a[3] * v.Z, a[4] * v.X + a[5] * v.Y + a[6] * v.Z, a[7] * v.X + a[8] * v.Y + a[9] * v.Z) end
local function cols(x, y, z) return {x.X, y.X, z.X, x.Y, y.Y, z.Y, x.Z, y.Z, z.Z} end
local function look(dir, up)
	local b = -dir.Unit
	up = up or V(0, 1, 0)
	local x = up:Cross(b)
	if x.Magnitude < 1e-5 then x = V(0, 0, 1):Cross(b) if x.Magnitude < 1e-5 then x = V(1, 0, 0) end end
	x = x.Unit
	return cols(x, b:Cross(x), b)
end
CFrame.new = function(a, b, c, ...)
	if a == nil then return M(V(0, 0, 0), I3) end
	if type(a) == "number" then local r = {...} return M(V(a, b, c), #r == 9 and r or I3) end
	if b then return M(a, look(b - a)) end
	return M(a, I3)
end
CFrame.lookAt = function(a, b, u) return M(a, look(b - a, u)) end
CFrame.lookAlong = function(a, d, u) return M(a, look(d, u)) end
CFrame.fromMatrix = function(p, x, y, z) return M(p, cols(x, y, z or x:Cross(y))) end
CFrame.Angles = function(x, y, z)
	local cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
	return M(V(0, 0, 0), mm(mm({1, 0, 0, 0, cx, -sx, 0, sx, cx}, {cy, 0, sy, 0, 1, 0, -sy, 0, cy}), {cz, -sz, 0, sz, cz, 0, 0, 0, 1}))
end
CFrame.fromAxisAngle = function(a, t)
	a = a.Unit
	local c, s, x, y, z = math.cos(t), math.sin(t), a.X, a.Y, a.Z
	local k = 1 - c
	return M(V(0, 0, 0), {c + x * x * k, x * y * k - z * s, x * z * k + y * s, y * x * k + z * s, c + y * y * k, y * z * k - x * s, z * x * k - y * s, z * y * k + x * s, c + z * z * k})
end
CFrame.identity = M(V(0, 0, 0), I3)
CFrame.fromOrientation = function(x, y, z) return CFrame.Angles(0, y, 0) * CFrame.Angles(x, 0, 0) * CFrame.Angles(0, 0, z) end
CFrame.fromEulerAnglesYXZ = function(x, y, z) return CFrame.Angles(0, y, 0) * CFrame.Angles(x, 0, 0) * CFrame.Angles(0, 0, z) end
CM.__index = function(s, k)
	if k == "Position" then return s.p elseif k == "X" then return s.p.X elseif k == "Y" then return s.p.Y elseif k == "Z" then return s.p.Z end
	local r = s.r
	if k == "RightVector" then return V(r[1], r[4], r[7]) elseif k == "UpVector" then return V(r[2], r[5], r[8]) elseif k == "LookVector" then return V(-r[3], -r[6], -r[9]) elseif k == "Rotation" then return M(V(0, 0, 0), r) end
	return CM[k]
end
CM.__mul = function(a, b) if getmetatable(b) == CM then return M(a.p + mv(a.r, b.p), mm(a.r, b.r)) end return a.p + mv(a.r, b) end
CM.__add = function(a, v) return M(a.p + v, a.r) end
CM.__sub = function(a, v) return M(a.p - v, a.r) end
CM.Inverse = function(a) local r = a.r local t = {r[1], r[4], r[7], r[2], r[5], r[8], r[3], r[6], r[9]} return M(-mv(t, a.p), t) end
CM.ToObjectSpace = function(a, b) return a:Inverse() * b end
CM.VectorToWorldSpace = function(a, v) return mv(a.r, v) end
CM.PointToObjectSpace = function(a, v) return a:Inverse() * v end
CM.ToOrientation = function(a) local r = a.r return math.asin(math.clamp(-r[6], -1, 1)), math.atan(r[3], r[9]), math.atan(r[4], r[5]) end
CM.GetComponents = function(a) return a.p.X, a.p.Y, a.p.Z, table.unpack(a.r) end
CM.VectorToObjectSpace = function(a, v) return a:Inverse().Rotation * v end
CM.PointToWorldSpace = function(a, v) return a * v end
CM.ToEulerAnglesYXZ = function(a) return a:ToOrientation() end
CM.__eq = function(a, b) if a.p ~= b.p then return false end for i = 1, 9 do if a.r[i] ~= b.r[i] then return false end end return true end
CM.Orthonormalize = function(a) return a end
CM.Lerp = function(a, b, t) return M(a.p:Lerp(b.p, t), t < 0.5 and a.r or b.r) end
-- colours
Color3.new = function(r, g, b) return setmetatable({R = r or 0, G = g or 0, B = b or 0}, KM) end
Color3.fromRGB = function(r, g, b) return Color3.new(r / 255, g / 255, b / 255) end
Color3.fromHSV = function(h, s, v)
	local i = math.floor(h * 6) local f = h * 6 - i
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local c = ({[0] = {v, t, p}, {q, v, p}, {p, v, t}, {p, q, v}, {t, p, v}, {v, p, q}})[i % 6]
	return Color3.new(c[1], c[2], c[3])
end
KM.__index = KM
KM.ToHSV = function(c)
	local mx, mn = math.max(c.R, c.G, c.B), math.min(c.R, c.G, c.B)
	local d, h = mx - mn, 0
	if d > 0 then if mx == c.R then h = ((c.G - c.B) / d) % 6 elseif mx == c.G then h = (c.B - c.R) / d + 2 else h = (c.R - c.G) / d + 4 end end
	return h / 6, mx > 0 and d / mx or 0, mx
end
KM.Lerp = function(a, b, t) return Color3.new(a.R + (b.R - a.R) * t, a.G + (b.G - a.G) * t, a.B + (b.B - a.B) * t) end
Enum = setmetatable({}, {__index = function(t, k) local e = setmetatable({}, {__index = function(s, n) local v = {Name = n, Enum = k, Value = 200} rawset(s, n, v) return v end}) rawset(t, k, e) return e end})
Font = {new = function() return {} end}
PhysicalProperties = {new = function() return {} end}
TweenInfo = {new = function() return {} end}
function typeof(x) local m = getmetatable(x) return m == VM and "Vector3" or m == CM and "CFrame" or m == KM and "Color3" or type(x) == "table" and rawget(x, "_c") and "Instance" or type(x) end
Random = {new = function(seed)
	local s = (seed or 1) * 7919 % 2147483647 + 11
	local r = {}
	local function nx() s = (s * 48271) % 2147483647 return s / 2147483647 end
	for _ = 1, 5 do nx() end
	function r:NextNumber(a, b) a, b = a or 0, b or 1 return a + (b - a) * nx() end
	function r:NextInteger(a, b) return a + math.floor(nx() * (b - a + 1)) end
	function r:NextUnitVector() local z, t = 2 * nx() - 1, 2 * math.pi * nx() local q = math.sqrt(1 - z * z) return V(q * math.cos(t), z, q * math.sin(t)) end
	return r
end}
RaycastParams = {new = function() return {FilterDescendantsInstances = {}} end}
OverlapParams = RaycastParams

---------------------------------------------------------------- instances
Instance = {}
local IM = {}
local PARTS = {Part = true, WedgePart = true, PartOperation = true, MeshPart = true, VehicleSeat = true}
local function inst(class) return setmetatable({_c = class, _k = {}, _a = {}, _p = {Name = class, Archivable = true}}, IM) end
Instance.new = function(class, parent)
	local i = inst(class)
	if PARTS[class] then local p = i._p p.Size, p.CFrame, p.Color, p.Transparency, p.CanCollide, p.CanQuery, p.Shape, p.Anchored = V(4, 1.2, 2), CFrame.new(), Color3.new(0.6, 0.6, 0.6), 0, true, true, nil, false end
	if parent then i.Parent = parent end
	return i
end
local F = {}
function F.IsA(s, c) return s._c == c or c == "Instance" or c == "BasePart" and PARTS[s._c] == true or c == "Light" and s._c:match("Light$") ~= nil or c == "LuaSourceContainer" and s._c:match("Script$") ~= nil or c == "GuiObject" and (s._c:match("Frame$") or s._c:match("^Text") or s._c:match("^Image") or s._c == "CanvasGroup") and true or false end
function F.GetChildren(s) return {unpack(s._k)} end
function F.GetDescendants(s) local o = {} local function w(x) for _, c in ipairs(x._k) do o[#o + 1] = c w(c) end end w(s) return o end
function F.FindFirstChild(s, n, deep) for _, c in ipairs(s._k) do if c._p.Name == n then return c end end if deep then for _, c in ipairs(s:GetDescendants()) do if c._p.Name == n then return c end end end end
F.WaitForChild = F.FindFirstChild
function F.FindFirstChildOfClass(s, n) for _, c in ipairs(s._k) do if c._c == n then return c end end end
function F.FindFirstChildWhichIsA(s, n) for _, c in ipairs(s._k) do if c:IsA(n) then return c end end end
function F.SetAttribute(s, k, v) s._a[k] = v end
function F.GetAttribute(s, k) return s._a[k] end
local function detach(s) local p = s._par if p then for i, c in ipairs(p._k) do if c == s then table.remove(p._k, i) break end end s._par = nil end end
function F.Destroy(s) detach(s) s._dead = true end
function F.ClearAllChildren(s) for _, c in ipairs(s:GetChildren()) do c:Destroy() end end
function F.Clone(s)
	local c = inst(s._c)
	for k, v in pairs(s._p) do c._p[k] = v end
	for k, v in pairs(s._a) do c._a[k] = v end
	c._pieces, c._base = s._pieces, s._base
	if rawget(s, "_m") then rawset(c, "_m", s._m) end
	for _, q in ipairs(s._k) do local d = q:Clone() d._par = c c._k[#c._k + 1] = d if s._p.PrimaryPart == q then c._p.PrimaryPart = d end end
	return c
end
function F.GetBoundingBox(s)
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in ipairs(s:GetDescendants()) do if p:IsA("BasePart") then
		local r, z = p._p.CFrame.r, p._p.Size * 0.5
		local e = V(math.abs(r[1]) * z.X + math.abs(r[2]) * z.Y + math.abs(r[3]) * z.Z, math.abs(r[4]) * z.X + math.abs(r[5]) * z.Y + math.abs(r[6]) * z.Z, math.abs(r[7]) * z.X + math.abs(r[8]) * z.Y + math.abs(r[9]) * z.Z)
		local a, b = p._p.CFrame.p - e, p._p.CFrame.p + e
		lo, hi = V(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)), V(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z))
	end end
	return CFrame.new((lo + hi) * 0.5), hi - lo
end
function F.GetPivot(s) if s:IsA("BasePart") then return s._p.CFrame end local pp = s._p.PrimaryPart if pp then return pp._p.CFrame end return s._p.WorldPivot or (function() local c = s:GetBoundingBox() return c end)() end
function F.PivotTo(s, cf)
	if s:IsA("BasePart") then s._p.CFrame = cf return end
	local m = cf * s:GetPivot():Inverse()
	for _, p in ipairs(s:GetDescendants()) do if p:IsA("BasePart") then
		local q = m * p._p.CFrame -- keep the corners square, or tiny errors grow
		local x = q.RightVector.Unit
		local y = q.UpVector y = (y - x * y:Dot(x)).Unit
		p._p.CFrame = M(q.p, cols(x, y, x:Cross(y)))
	end end
	if s._p.WorldPivot then s._p.WorldPivot = cf end
end
function F.GetScale(s) return s._scale or 1 end
function F.ScaleTo(s, k)
	local old = s._scale or 1
	local f, piv = k / old, s:GetPivot()
	s._scale = k
	for _, p in ipairs(s:GetDescendants()) do if p:IsA("BasePart") then
		local rel = piv:Inverse() * p._p.CFrame
		p.Size = p._p.Size * f
		p._p.CFrame = piv * (CFrame.new(rel.p * f) * rel.Rotation)
	end end
end
-- a merged part remembers its pieces exactly: L = 3x3 (turn and size together), p = where, both measured from the middle
local function lin(r, k) return {r[1] * k.X, r[2] * k.Y, r[3] * k.Z, r[4] * k.X, r[5] * k.Y, r[6] * k.Z, r[7] * k.X, r[8] * k.Y, r[9] * k.Z} end
local function squash(k, L) return {L[1] * k.X, L[2] * k.X, L[3] * k.X, L[4] * k.Y, L[5] * k.Y, L[6] * k.Y, L[7] * k.Z, L[8] * k.Z, L[9] * k.Z} end
PIECES = function(p, cf, size)
	if not p._pieces then return {{p._c == "WedgePart" and "w" or p._p.Shape and (p._p.Shape.Name == "Cylinder" and "c" or p._p.Shape.Name == "Ball" and "s") or "b", lin(cf.r, size), cf.p, p._p.Color, p._p.Material and p._p.Material.Name}} end
	local k, o = V(size.X / p._base.X, size.Y / p._base.Y, size.Z / p._base.Z), {}
	for i, q in ipairs(p._pieces) do o[i] = {q[1], mm(cf.r, squash(k, q[2])), cf.p + mv(cf.r, q[3] * k), q[4], q[5]} end
	return o
end
function F.UnionAsync(s, others)
	local u = Instance.new("PartOperation")
	local list = {s, unpack(others)}
	local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	local frame = s._p.CFrame
	local inv = frame:Inverse()
	local ps = {}
	for _, p in ipairs(list) do for _, q in ipairs(PIECES(p, inv * p._p.CFrame, p._p.Size)) do ps[#ps + 1] = q end end
	for _, q in ipairs(ps) do
		local r = q[2]
		local e = V(math.abs(r[1]) + math.abs(r[2]) + math.abs(r[3]), math.abs(r[4]) + math.abs(r[5]) + math.abs(r[6]), math.abs(r[7]) + math.abs(r[8]) + math.abs(r[9])) * 0.5
		local a, b = q[3] - e, q[3] + e
		lo, hi = V(math.min(lo.X, a.X), math.min(lo.Y, a.Y), math.min(lo.Z, a.Z)), V(math.max(hi.X, b.X), math.max(hi.Y, b.Y), math.max(hi.Z, b.Z))
	end
	local mid = (lo + hi) * 0.5
	for _, q in ipairs(ps) do q[3] = q[3] - mid end
	u._pieces, u._base = ps, hi - lo
	u._p.Size, u._p.Color, u._p.Material, u._p.MaterialVariant = hi - lo, s._p.Color, s._p.Material, s._p.MaterialVariant
	u._p.CFrame = frame * CFrame.new(mid)
	return u
end
function F.GetPropertyChangedSignal() return {Connect = function() end} end
function METHODS(t) for k, v in pairs(t) do F[k] = v end end
IM.__index = function(s, k)
	local own = rawget(s, "_m")
	if own and own[k] then return own[k] end
	if F[k] then return F[k] end
	if k == "Parent" then return rawget(s, "_par") end
	if k == "ClassName" then return s._c end
	if k == "Position" and PARTS[s._c] then return s._p.CFrame and s._p.CFrame.p end
	local v = s._p[k]
	if v ~= nil then return v end
	local c = F.FindFirstChild(s, k)
	if not c and rawget(s, "_auto") then return s._auto(k) end
	return c
end
IM.__newindex = function(s, k, v)
	if k == "Parent" then detach(s) if v then rawset(s, "_par", v) v._k[#v._k + 1] = s end return end
	if k:sub(1, 1) == "_" then rawset(s, k, v) return end
	if k == "Position" and getmetatable(v) == VM and PARTS[s._c] then s._p.CFrame = CFrame.new(v) * (s._p.CFrame or CFrame.new()).Rotation return end
	if v ~= v or type(v) == "table" and getmetatable(v) == VM and (v.X ~= v.X or v.Y ~= v.Y or v.Z ~= v.Z) then error("NaN written to " .. k .. " of " .. s._p.Name, 2) end
	if v == nil and not ({Adornee = 1, PrimaryPart = 1, CurrentCamera = 1, Attachment0 = 1, Attachment1 = 1, Part0 = 1, Part1 = 1, SoundGroup = 1, CameraSubject = 1, Character = 1, MouseBehavior = 1, Value = 1, Occupant = 1})[k] then error("nil written to " .. k .. " of " .. s._p.Name .. " (" .. s._c .. ")", 2) end
	s._p[k] = v
end
IM.__tostring = function(s) return s._p.Name end

---------------------------------------------------------------- world
game, workspace = inst("DataModel"), inst("Workspace")
workspace._p.Name = "Workspace"
script = inst("ModuleScript")
local services = {Workspace = workspace}
function F.GetService(_, n) if not services[n] then services[n] = inst(n) services[n]._p.Name = n end return services[n] end

local terrain = Instance.new("Terrain", workspace)
terrain.Name = "Terrain"
function F.FillBlock() end
function F.FillCylinder() end
task = {wait = function() return 0.03 end, spawn = function(f, ...) f(...) end, delay = function() end, defer = function() end}
SIM = {floor = nil, pocket = nil, side = nil}
-- rays: against the parts of the folders in the filter, or against the sea floor
local cache = setmetatable({}, {__mode = "k"})
local function boxes(f)
	local e = cache[f]
	if e and e.n == #f._k then return e end
	e = {n = #f._k}
	for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") then
		local r = p._p.Size.Magnitude / 2
		e[#e + 1] = {p, p._p.CFrame, p._p.Size * 0.5, r, p._c == "WedgePart"}
	end end
	e.grid = {}
	for _, q in ipairs(e) do -- which 12-stud squares each part covers, for straight-down rays
		local r, z, c = q[2].r, q[3], q[2].p
		local ex, ez = math.abs(r[1]) * z.X + math.abs(r[2]) * z.Y + math.abs(r[3]) * z.Z, math.abs(r[7]) * z.X + math.abs(r[8]) * z.Y + math.abs(r[9]) * z.Z
		for gx = math.floor((c.X - ex) / 12), math.floor((c.X + ex) / 12) do for gz = math.floor((c.Z - ez) / 12), math.floor((c.Z + ez) / 12) do
			local k = gx * 100000 + gz
			local g = e.grid[k]
			if not g then g = {} e.grid[k] = g end
			g[#g + 1] = q
		end end
	end
	cache[f] = e
	return e
end
local stamp = 0
local function against(f, o, d, u, L, params, best, hit)
	local set = boxes(f)
	local respect = params.RespectCanCollide
	stamp = stamp + 1
	local function try(e)
		if e.stamp == stamp then return end
		e.stamp = stamp
		local part = e[1]._p
		if respect then if not part.CanCollide then return end elseif part.CanQuery == false then return end
		local c = e[2].p - o
		local t = c:Dot(u)
		if t > -e[4] and t < L + e[4] and (c - u * t).Magnitude < e[4] then
			local inv = e[2]:Inverse()
			local a, v, z = inv * o, mv(inv.r, u), e[3]
			local t0, t1, ax = -1e9, 1e9, nil
			for _, k in ipairs({"X", "Y", "Z"}) do
				if math.abs(v[k]) < 1e-9 then if math.abs(a[k]) > z[k] then t0 = 2e9 end
				else
					local p, q = (-z[k] - a[k]) / v[k], (z[k] - a[k]) / v[k]
					local s = -1
					if p > q then p, q, s = q, p, 1 end
					if p > t0 then t0, ax = p, k == "X" and V(s, 0, 0) or k == "Y" and V(0, s, 0) or V(0, 0, s) end
					if q < t1 then t1 = q end
				end
			end
			if e[5] then -- the sloped face of a wedge: full height at +Z, nothing at -Z
				local n = V(0, z.Z, -z.Y).Unit
				local dn, da = v:Dot(n), a:Dot(n)
				if math.abs(dn) < 1e-9 then if da > 0 then t0 = 2e9 end
				else local q = -da / dn if dn < 0 then if q > t0 then t0, ax = q, n end elseif q < t1 then t1 = q end end
			end
			if t0 <= t1 and t1 > 0 and t0 > 0 and t0 < L and (not best or t0 < best) then best, hit = t0, {Position = o + u * t0, Normal = mv(e[2].r, ax), Instance = e[1], Material = part.Material, Distance = t0} end
		end
	end
	local flat = math.sqrt(d.X * d.X + d.Z * d.Z)
	local n = math.max(1, math.ceil(flat / 6))
	local seen
	for i = 0, flat < 0.01 and 0 or n do
		local x, z = o.X + d.X * i / n, o.Z + d.Z * i / n
		local k = math.floor(x / 12) * 100000 + math.floor(z / 12)
		if k ~= seen then seen = k for _, e in ipairs(set.grid[k] or {}) do try(e) end end
	end
	return best, hit
end
function F.Raycast(_, o, d, params)
	local best, hit
	local L, u = d.Magnitude, d.Unit
	for _, f in ipairs(params.FilterDescendantsInstances) do
		if f == terrain then
			local got
			if math.abs(d.X) + math.abs(d.Z) < 0.01 then
				local y
				if o.Y < -96 then local _, q = SIM.hollow(o.X, o.Z) y = q else y = SIM.floor(o.X, o.Z) end
				if y and y < o.Y and y > o.Y + d.Y then
					local n = V(SIM.floor(o.X - 2, o.Z) - SIM.floor(o.X + 2, o.Z), 4, SIM.floor(o.X, o.Z - 2) - SIM.floor(o.X, o.Z + 2)).Unit
					if o.Y < -96 then n = V(0, 1, 0) end
					got = {Position = V(o.X, y, o.Z), Normal = n, Instance = terrain, Material = Enum.Material.Sand, Distance = o.Y - y}
				end
			else
				for t = 0, L, 2 do
					local p = o + u * t
					local solid
					if p.Y < -100 then local ok, q = SIM.hollow(p.X, p.Z) solid = not q or p.Y < q else solid = SIM.floor(p.X, p.Z) > p.Y end
					if solid then got = {Position = p, Normal = -u, Instance = terrain, Material = Enum.Material.Sand, Distance = t} break end
				end
			end
			if got and (not best or got.Distance < best) then best, hit = got.Distance, got end
		else
			best, hit = against(f, o, d, u, L, params, best, hit)
		end
	end
	return hit
end
function F.Spherecast(w, o, r, d, params) return F.Raycast(w, o, d.Unit * (d.Magnitude + r), params) end
function F.GetPartBoundsInRadius(_, at, r, params)
	local out, seen = {}, {}
	for _, f in ipairs(params.FilterDescendantsInstances) do if f ~= terrain then
		local set = boxes(f)
		for gx = math.floor((at.X - r) / 12), math.floor((at.X + r) / 12) do for gz = math.floor((at.Z - r) / 12), math.floor((at.Z + r) / 12) do
			for _, e in ipairs(set.grid[gx * 100000 + gz] or {}) do
				if not seen[e] and (params.RespectCanCollide and e[1]._p.CanCollide or not params.RespectCanCollide and e[1]._p.CanQuery ~= false) then -- like Roblox: CanQuery off means a search doesn't find it
					seen[e] = true
					local l = e[2]:Inverse() * at
					local q = V(math.max(0, math.abs(l.X) - e[3].X), math.max(0, math.abs(l.Y) - e[3].Y), math.max(0, math.abs(l.Z) - e[3].Z))
					if q.Magnitude < r then out[#out + 1] = e[1] end
				end
			end
		end end
	end end
	return out
end
function F.GetPartBoundsInBox(w, cf, size, params) return F.GetPartBoundsInRadius(w, cf.p, size.Magnitude / 3, params) end
function F.BulkMoveTo(_, list, frames) for i, p in ipairs(list) do p._p.CFrame = frames[i] end end
print_ = print
warn = print
