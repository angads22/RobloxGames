-- Build tool: low-poly ground that fits. Puddles, paths, craters and level spots get their own corners first, then the gaps are filled evenly.
local SS = game:GetService("ServerStorage")
local S = require(SS.WorldShapes:Clone())
local V = Vector3.new
local cos, sin, sqrt, abs, PI = math.cos, math.sin, math.sqrt, math.abs, math.pi
local L = {}

-- joins points {x, z} into well-shaped triangles (Delaunay). Gives a list of {i, j, k}
function L.weave(P)
	local n, far = #P, 40000
	local X, Z = {}, {}
	for i, p in P do X[i], Z[i] = p[1], p[2] end
	X[n + 1], Z[n + 1], X[n + 2], Z[n + 2], X[n + 3], Z[n + 3] = -far, -far, far, -far, 0, far
	local function circle(a, b, c)
		local ax, az, bx, bz = X[b] - X[a], Z[b] - Z[a], X[c] - X[a], Z[c] - Z[a]
		local d = 2 * (ax * bz - az * bx)
		local p, q = ax * ax + az * az, bx * bx + bz * bz
		local ux, uz = (bz * p - az * q) / d, (ax * q - bx * p) / d
		return {a, b, c, X[a] + ux, Z[a] + uz, ux * ux + uz * uz}
	end
	local T = {circle(n + 1, n + 2, n + 3)}
	for i = 1, n do
		local x, z, edge, order, left = X[i], Z[i], {}, {}, {}
		for _, t in T do
			if (x - t[4]) ^ 2 + (z - t[5]) ^ 2 < t[6] then
				for e = 1, 3 do
					local a, b = t[e], t[e % 3 + 1]
					local key = math.min(a, b) * 8192 + math.max(a, b)
					if edge[key] == nil then edge[key] = {a, b} table.insert(order, key) else edge[key] = false end
				end
			else
				table.insert(left, t)
			end
		end
		for _, key in order do local e = edge[key] if e then table.insert(left, circle(e[1], e[2], i)) end end
		T = left
	end
	local out = {}
	for _, t in T do if math.max(t[1], t[2], t[3]) <= n then table.insert(out, t) end end
	return out
end

-- a path as evenly spaced points {x, z, y or nil, dx, dz}; corners are rounded a little
function L.walk(path, gap)
	local out = {}
	local n = #path
	local function at(k) return path[math.clamp(k, 1, n)] end
	for k = 1, n - 1 do
		local a, b, c, d = at(k - 1), at(k), at(k + 1), at(k + 2)
		local len = sqrt((c[1] - b[1]) ^ 2 + (c[2] - b[2]) ^ 2)
		local m = math.max(1, math.round(len / gap))
		for q = 0, k == n - 1 and m or m - 1 do
			local t = q / m
			local function f(i) return 0.5 * (2 * b[i] + (c[i] - a[i]) * t + (2 * a[i] - 5 * b[i] + 4 * c[i] - d[i]) * t * t + (3 * b[i] - a[i] - 3 * c[i] + d[i]) * t ^ 3) end
			table.insert(out, {f(1), f(2), b[3] and c[3] and b[3] + (c[3] - b[3]) * t})
		end
	end
	for k, p in out do
		local a, b = out[math.max(k - 1, 1)], out[math.min(k + 1, #out)]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		local m = sqrt(dx * dx + dz * dz)
		p[4], p[5] = dx / m, dz / m
	end
	return out
end

-- o.height(x, z) -> y, u (u grows towards the sea, nothing is made past o.cut)     o.step, o.reach: corner spacing, how far out to look
-- o.puddles {x, z, radius, y}   o.flats {x, z, radius, y}   o.rings {x, z, radius, y, corners, wobble}   o.paths: lists from L.walk, o.wide = half their width
-- o.face(a, b, c, nrm, y, path): makes one triangle, corners are Vector3 in island coordinates
function L.land(o, rng)
	local pts = {}
	local function add(x, z, y, u, gap, tag, k)
		for _, p in pts do if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < gap * gap then return end end
		table.insert(pts, {x, z, y, u, tag, k})
	end
	local function inside(x, z, more)
		for _, p in o.puddles do if (p[1] - x) ^ 2 + (p[2] - z) ^ 2 < (p[3] * 1.2 + 1.2 + more) ^ 2 then return true end end
	end
	for _, p in o.puddles do
		local r = p[3] * 1.2 + 1.2
		local n = math.max(9, math.round(r * PI * 2 / 8))
		for k = 1, n do
			local a, q = k / n * PI * 2 + p[1], r + rng:NextNumber(0, 0.5)
			add(p[1] + cos(a) * q, p[2] + sin(a) * q, p[4], 0, 0.2, "level")
		end
	end
	for _, p in o.rings or {} do
		for k = 1, p[5] do
			local a, w = k / p[5] * PI * 2 + 0.2, p[6] or 0
			local r = p[3] + rng:NextNumber(-w, w)
			add(p[1] + cos(a) * r, p[2] + sin(a) * r, p[4] + rng:NextNumber(-w, w), 0, 3)
		end
	end
	for id, walk in o.paths or {} do
		for k, p in walk do
			if not inside(p[1], p[2], 2) then
				for s = -1, 1, 2 do
					local w = o.wide * rng:NextNumber(0.86, 1.14)
					local x, z = p[1] - p[5] * s * w, p[2] + p[4] * s * w
					if not inside(x, z, 2) then
						local y, u = o.height(x, z)
						add(x, z, o.level(x, z) or p[3] or y, u, 3.4, id, k)
					end
				end
			end
		end
	end
	for _, f in o.flats do
		local n = math.max(6, math.round(f[3] * PI * 2 / (o.step * 0.72)))
		for k = 1, n do
			local a = k / n * PI * 2 + f[2]
			local r = f[3] + rng:NextNumber(-0.6, 0.6) -- never a perfect circle, that leaves gaps
			local x, z = f[1] + cos(a) * r, f[2] + sin(a) * r
			if not inside(x, z, 4) then add(x, z, f[4], select(2, o.height(x, z)), o.step * 0.4, "level") end
		end
	end
	local n, wild = math.ceil(o.reach / o.step), o.step * 0.18
	for r = -n, n do for q = -n, n do
		local x = (q + (r % 2) * 0.5) * o.step + rng:NextNumber(-wild, wild)
		local z = r * o.step * 0.866 + rng:NextNumber(-wild, wild)
		if not inside(x, z, o.step * 0.36) then
			local y, u = o.height(x, z)
			add(x, z, y + (o.level(x, z) and 0 or rng:NextNumber(-0.7, 0.7) * (u < 0.9 and 1 or 0.3)), u, o.step * 0.56)
		end
	end end
	local made = 0
	for _, t in L.weave(pts) do
		local a, b, c = pts[t[1]], pts[t[2]], pts[t[3]]
		if math.min(a[4], b[4], c[4]) <= o.cut then
			local pa, pb, pc = V(a[1], a[3], a[2]), V(b[1], b[3], b[2]), V(c[1], c[3], c[2])
			local nrm = (pb - pa):Cross(pc - pa)
			if nrm.Magnitude > 0.5 then
				nrm = nrm.Unit
				if nrm.Y < 0 then nrm = -nrm end
				local way = type(a[5]) == "number" and type(b[5]) == "number" and type(c[5]) == "number"
				if way and (a[5] ~= b[5] or b[5] ~= c[5] or math.max(a[6], b[6], c[6]) - math.min(a[6], b[6], c[6]) > 1) then -- where paths meet: only the small triangles
					way = math.max((pa - pb).Magnitude, (pb - pc).Magnitude, (pc - pa).Magnitude) < 14
				end
				o.face(pa, pb, pc, nrm, (pa.Y + pb.Y + pc.Y) / 3, way)
				made += 1
			end
		end
	end
	return made
end
return L
