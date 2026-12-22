-- Sea floor writer (build tool). sea(W, x0, x1, z0, z1): writes every 128-stud tile in that range.
-- The jungle island stands in the north-east corner (x > 300, z < -300): after writing there, run WorldJungle.ground() again.
local B = {}
function B.sea(W, x0, x1, z0, z1)
	local t, N, S = workspace.Terrain, 32, 128
	for cx = x0, x1 - S, S do for cz = z0, z1 - S, S do
		local top, hol, hf = {}, {}, {}
		local lo, hi = 1e9, -1e9
		for i = -2, N + 3 do -- three rows more on every side, to know what the neighbours look like
			top[i], hol[i], hf[i] = {}, {}, {}
			for k = -2, N + 3 do
				local x, z = cx + i * 4 - 2, cz + k * 4 - 2
				local y = W.floor(x, z)
				local under, f = W.hollow(x, z)
				if under then y = math.max(y, -84) end
				top[i][k], hol[i][k], hf[i][k] = y, under, f or false
				hi, lo = math.max(hi, y), math.min(lo, under and -204 or y - 34)
			end
		end
		local y0, y1 = math.floor(lo / 4) * 4, math.min(math.ceil(hi / 4) * 4 + 4, 0)
		if y1 < 0 then t:FillBlock(CFrame.new(cx + S / 2, y1 / 2, cz + S / 2), Vector3.new(S, -y1, S), Enum.Material.Water) end
		local ny = (y1 - y0) / 4
		local M, O, L = {}, {}, {}
		for i = 1, N do
			M[i], O[i], L[i] = {}, {}, {}
			for y = 1, ny do M[i][y], O[i][y], L[i][y] = table.create(N, 23), table.create(N, 0), table.create(N, 1) end
		end
		for i = 1, N do for k = 1, N do
			local h, under, f = top[i][k], hol[i][k], hf[i][k]
			local a, b = top[i - 1][k] - top[i + 1][k], top[i][k - 1] - top[i][k + 1]
			local low = h - 22 -- the rock is 34 thick, or as thick as it takes to reach below everything near it: no windows in the walls of a hole
			for di = -3, 3 do for dk = -3, 3 do low = math.min(low, top[i + di][k + dk]) end end
			low -= 12
			local steep = math.sqrt(a * a + b * b) / 8
			local x, z = cx + i * 4 - 2, cz + k * 4 - 2
			local mat
			if steep > 0.85 then mat = h < -70 and 26 or 25
			elseif h < -62 then mat = 24
			elseif h < -12 and math.noise(x / 48, z / 48, 3) > 0.16 then mat = 27
			else mat = h < -40 and 24 or 23 end
			for y = 1, ny do
				local c = y0 + y * 4 - 2
				local occ, m = math.clamp((h - c) / 4 + 0.5, 0, 1), mat
				if c < h - 6 then m = h < -60 and 26 or 25 end
				if under then
					if c < -96 then
						if f then
							occ, m = math.clamp((f - c) / 4 + 0.5, 0, 1), c < f - 5 and 26 or 28
						else
							m = 26
						end
					end
					if c < -202 then occ = 1 end
				elseif c < low then occ = 0 end
				O[i][y][k], M[i][y][k] = occ, m
				if occ >= 1 or (not under and c < low) then L[i][y][k] = 0 end
			end
		end end
		t:WriteVoxelChannels(Region3.new(Vector3.new(cx, y0, cz), Vector3.new(cx + S, y1, cz + S)), 4, {SolidMaterialIndex = M, SolidOccupancy = O, LiquidOccupancy = L})
		task.wait()
	end end
end
return B
