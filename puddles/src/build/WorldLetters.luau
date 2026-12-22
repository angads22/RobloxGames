-- Build tool: chunky wooden letters and name boards, so signs look like someone made them.
-- L.word("WET SOCKS", 1.2, color) gives one merged part, centred, front facing -Z.
local SS = game:GetService("ServerStorage")
local S = require(SS.WorldShapes:Clone())
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local L = {}
-- every letter is a few strokes on a grid that is 6 high: width, then lines of x,y points
local GLYPH = {
	A = {4, "0,0 2,6 4,0|0.8,2 3.2,2"}, B = {4, "0,0 0,6 2.6,6 3.7,5.1 3.7,4 2.6,3.2 0,3.2|2.6,3.2 4,2.2 4,1 2.8,0 0,0"},
	C = {4, "4,4.9 3,6 1,6 0,5 0,1 1,0 3,0 4,1.1"}, D = {4, "0,0 0,6 2.4,6 4,4.6 4,1.4 2.4,0 0,0"},
	E = {3.7, "3.7,6 0,6 0,0 3.7,0|0,3.1 2.9,3.1"}, F = {3.6, "3.6,6 0,6 0,0|0,3 2.8,3"},
	G = {4.2, "4,5 3,6 1,6 0,5 0,1 1,0 3,0 4.2,1 4.2,2.8 2.5,2.8"}, H = {4, "0,0 0,6|4,0 4,6|0,3 4,3"},
	I = {0.4, "0.2,0 0.2,6"}, J = {3, "3,6 3,1 2,0 1,0 0,1.1"}, K = {4, "0,0 0,6|4,6 0,2.4|1.4,3.6 4,0"}, L = {3.5, "0,6 0,0 3.5,0"},
	M = {5, "0,0 0,6 2.5,2 5,6 5,0"}, N = {4, "0,0 0,6 4,0 4,6"}, O = {4.2, "1.1,0 0,1.1 0,4.9 1.1,6 3.1,6 4.2,4.9 4.2,1.1 3.1,0 1.1,0"},
	P = {4, "0,0 0,6 2.8,6 4,5 4,3.8 2.8,2.8 0,2.8"}, Q = {4.2, "1.1,0 0,1.1 0,4.9 1.1,6 3.1,6 4.2,4.9 4.2,1.1 3.1,0 1.1,0|2.5,1.6 4.4,-0.4"},
	R = {4, "0,0 0,6 2.8,6 4,5 4,3.8 2.8,2.8 0,2.8|2,2.8 4,0"}, S = {4, "4,5.1 3,6 1,6 0,5.1 0,4 1,3.3 3,2.8 4,2 4,0.9 3,0 1,0 0,0.9"},
	T = {4.2, "0,6 4.2,6|2.1,6 2.1,0"}, U = {4, "0,6 0,1.1 1.1,0 2.9,0 4,1.1 4,6"}, V = {4, "0,6 2,0 4,6"},
	W = {5.4, "0,6 1.3,0 2.7,4 4.1,0 5.4,6"}, X = {4, "0,0 4,6|0,6 4,0"}, Y = {4, "0,6 2,3 4,6|2,3 2,0"}, Z = {4, "0,6 4,6 0,0 4,0"},
	["&"] = {4.2, "4.2,0 0.9,4.3 0.9,5.3 1.7,6 2.6,5.3 2.6,4.5 0,2.1 0,0.9 1,0 2.4,0 4.2,2.2"}, ["'"] = {0.4, "0.2,6 0.2,4.7"}, ["!"] = {0.4, "0.2,6 0.2,2.2|0.2,0.3 0.2,0"},
	["-"] = {2.4, "0,3 2.4,3"}, ["1"] = {1.6, "0,4.8 1.4,6 1.4,0"}, ["2"] = {4, "0,5 1,6 3,6 4,5 4,3.9 0,0 4,0"}, ["3"] = {4, "0,5 1,6 3,6 4,5 4,4 3,3.2 1.6,3.2|3,3.2 4,2.2 4,1 3,0 1,0 0,1"},
}
local store = SS:FindFirstChild("WorldTemplates") or Instance.new("Folder")
store.Name, store.Parent = "WorldTemplates", SS

function L.word(words, high, color, deep, mat)
	words = words:upper()
	local src = store:FindFirstChild("Word_" .. words)
	if not src then
		local f = Instance.new("Folder")
		f.Parent = workspace
		local pen, strokes = 0, {}
		for ch in words:gmatch(".") do
			local g = GLYPH[ch]
			if g then
				for line in g[2]:gmatch("[^|]+") do
					local last
					for x, y in line:gmatch("([%d%.%-]+),([%d%.%-]+)") do
						local p = V(pen + tonumber(x), tonumber(y), 0)
						if last then table.insert(strokes, {last, p}) end
						last = p
					end
				end
				pen += g[1] + 1.8
			else
				pen += 2.6
			end
		end
		local half = (pen - 1.8) / 2
		for i, s in strokes do
			local a, b = s[1], s[2]
			local d = b - a
			S.block(f, "w", V(d.Magnitude + 1.1, 1.3, 1 + (i % 4) * 0.03), C(half - (a.X + b.X) / 2, (a.Y + b.Y) / 2 - 3, 0) * A(0, 0, -math.atan2(d.Y, d.X)), Color3.new(1, 1, 1), "flat")
		end
		src = S.merge(f:GetChildren(), "Word_" .. words, Enum.CollisionFidelity.Box)
		src.UsePartColor, src.CanCollide, src.CanQuery, src.CanTouch = true, false, false, false
		src.CFrame = C()
		src.Parent = store
		f:Destroy()
	end
	local k = high / 6
	local p = src:Clone()
	p.Name = "Word"
	p.Size = V(src.Size.X * k, src.Size.Y * k, deep or 0.35)
	S.style(p, mat or "flat", color)
	return p
end
-- letters on a painted plank with a rim. Returns the parts, not placed in the world yet. cf: middle of the board, front facing -Z
function L.board(cf, words, high, paint, lettering, widest, both)
	local word = L.word(words, high, lettering)
	local k = math.min(1, (widest or 99) / (word.Size.X + high * 1.3))
	word.Size *= V(k, k, 1)
	high *= k
	local w, h = word.Size.X + high * 1.2, high * 1.95
	local out = {
		S.block(nil, "Board", V(w, h, 0.36), cf, paint, "planks", false),
		S.block(nil, "Board", V(w + 0.36, h + 0.36, 0.24), cf * C(0, 0, both and 0 or 0.1), S.LP.shade(paint, -0.3), "flat", false),
		word,
	}
	word.CFrame = cf * C(0, 0, -0.3)
	if both then
		local b = word:Clone()
		b.CFrame = cf * A(0, math.pi, 0) * C(0, 0, -0.3)
		table.insert(out, b)
	end
	for _, p in out do p.CanQuery = false end
	return out, w, h
end
return L
