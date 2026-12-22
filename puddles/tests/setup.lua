local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
for name in pairs(SRC) do local m = Instance.new("ModuleScript") m.Name = name m.Parent = SS end
function require(m)
	local f, e = load(SRC[m.Name], "=" .. m.Name)
	assert(f, e)
	return f()
end
-- stand-in nature models: right name, roughly the right size
local rgb, V, C = Color3.fromRGB, Vector3.new, CFrame.new
local function model(name, list)
	local m = Instance.new("Model")
	m.Name = name
	m._p.WorldPivot = C()
	for _, e in ipairs(list) do
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Material = e[1], e[2], e[3], e[4], Enum.Material.Grass
		p.Parent = m
	end
	return m
end
local leaf, bark = rgb(92, 152, 72), rgb(120, 84, 60)
local made = {}
local function draw(n)
	local k = n:gsub("%d+$", "")
	if k == "Tree" then return {{"Trunk", V(1.2, 9, 1.2), C(0, 4.5, 0), bark}, {"Leaf", V(9, 5, 9), C(0, 10, 0), leaf}, {"Leaf", V(6.4, 4, 6.4), C(0.6, 13.6, 0.4), leaf}} end
	if k == "Pine" then return {{"Trunk", V(1.2, 6, 1.2), C(0, 3, 0), bark}, {"Leaf", V(8.4, 3.6, 8.4), C(0, 6, 0), leaf}, {"Leaf", V(6, 3.6, 6), C(0, 9.4, 0), leaf}, {"Leaf", V(3.4, 4, 3.4), C(0, 13, 0), leaf}} end
	if k == "Palm" then return {{"Trunk", V(1, 12, 1), C(0, 6, 0), bark}, {"Leaf", V(12, 0.6, 2), C(0, 12, 0), leaf}, {"Leaf", V(2, 0.6, 12), C(0, 12.2, 0), leaf}} end
	if k == "Bush" then return {{"Leaf", V(4.6, 3.4, 4.6), C(0, 1.6, 0), leaf}} end
	if k == "Rock" then return {{"Rock", V(6, 4.6, 5.4), C(0, 2, 0), rgb(128, 130, 142)}} end
	if k == "Barrel" then return {{"Wood", V(2.6, 3.4, 2.6), C(0, 1.7, 0), rgb(150, 106, 74)}} end
	if k == "Plop" then return {{"Root", V(1, 1, 1), C(), leaf}, {"Body", V(4, 4.4, 3.4), C(0, 0, 0), leaf}, {"Eye", V(1.2, 1.2, 1.2), C(-1, 2.8, -0.8), leaf}, {"Eye", V(1.2, 1.2, 1.2), C(1, 2.8, -0.8), leaf}} end
	if k:match("Coral") or k:match("Kelp") or k == "Anemone" then return {{"Coral", V(3, k:match("Kelp") and 14 or 4, 3), C(0, k:match("Kelp") and 7 or 2, 0), k:match("Kelp") and rgb(70, 130, 90) or rgb(236, 130, 150)}} end
	if k == "Shell" or k == "Starfish" then return {{"Shell", V(0.8, 0.3, 0.8), C(0, 0.15, 0), rgb(250, 200, 180)}} end
	if k == "Tuft" or k == "Flower" or k == "Mushroom" or k == "Reed" then return {{"Leaf", V(0.8, k == "Reed" and 3 or 1.1, 0.8), C(0, 0.5, 0), k == "Flower" and rgb(250, 160, 190) or k == "Mushroom" and rgb(220, 90, 80) or leaf}} end
	if k == "Closed" then return {{"Cloth", V(1.2, 6, 1.2), C(0, 0, 0), rgb(200, 90, 90)}} end
	if n == "Puddle Perch" then return {{"Fish", V(1.4, 3, 6), C(), rgb(244, 200, 96)}} end
	error("the kit has no model called " .. n)
end
local kit = Instance.new("Folder")
kit.Name = "LowPolyKit"
kit.Parent = RS
kit._auto = function(n)
	local m = model(n, draw(n)) m.Parent = kit
	if n:match("^Tuft%d") or n:match("^Flower%d") or n == "Reed" or n == "Mushroom" or n == "Starfish" or n == "Shell" then for _, p in ipairs(m:GetDescendants()) do if p:IsA("BasePart") then p.CanQuery = false end end end -- as in the place
	return m
end
-- the old home island, only what the builders copy from
local function F(n, p) local f = Instance.new("Folder") f.Name = n f.Parent = p return f end
local test = F("PuddleTest", workspace)
for _, side in ipairs({"Street", "Below"}) do
	local s = F(side, test)
	local y = side == "Street" and 5 or -105
	for n = 1, 3 do
		local p = Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color, p.Shape = "Puddle" .. n, V(0.3, 18, 18), C(n * 30 - 60, y, -20) * CFrame.Angles(0, 0, math.pi / 2), rgb(120, 200, 230), Enum.PartType.Cylinder
		p.Parent = s
		local r = model("Rim" .. n, {})
		for k = 1, 12 do
			local q = Instance.new("Part")
			q.Name, q.Size, q.CFrame, q.Color = "Rim", V(5.4, 0.8, 1.4), C(p.Position) * CFrame.Angles(0, k / 12 * math.pi * 2, 0) * C(0, 0, 9.4), rgb(200, 180, 130)
			q.Parent = r
		end
		r._p.WorldPivot = C(p.Position)
		r.Parent = s
	end
end
F("Island", test.Street) F("FlippedIsland", test.Below)
local cl = Instance.new("Part") cl.Name, cl.Size = "Ceiling", V(400, 2, 400) cl.CFrame = C(0, -99, 0) cl.Parent = test.Below
local world = F("World", workspace)
F("Shelf", F("Home", world))
do local W = require(SS.WorldDef) SIM.floor, SIM.hollow = W.floor, W.hollow end
-- write parts of a folder out as plain numbers: kind, middle, 3x3, colour, see-through, material, name
function DUMP(f, skip)
	local out = {}
	for _, p in ipairs(f:GetDescendants()) do if p:IsA("BasePart") and not (skip and skip[p.Name]) then
		local q = p._p
		local mat = q.Material and q.Material.Name or "-"
		for _, e in ipairs(PIECES(p, q.CFrame, q.Size)) do
			local L, at, col = e[2], e[3], (not p._pieces or q.UsePartColor) and q.Color or e[4]
			out[#out + 1] = ("%s %.2f %.2f %.2f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.3f %.2f %.2f %.2f %.2f %s %s"):format(e[1], at.X, at.Y, at.Z, L[1], L[2], L[3], L[4], L[5], L[6], L[7], L[8], L[9], col.R, col.G, col.B, q.Transparency or 0, mat, (q.Name or "-"):gsub("%s", "_"))
		end
	end end
	return table.concat(out, "\n"), #out
end
