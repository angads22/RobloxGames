-- Build tool: the jungle island. Run it in Studio's edit mode, piece by piece:
-- J.kit() makes clean models out of the imports in ServerStorage.JungleImport and puts them in ReplicatedStorage.JungleKit.
-- J.ground() makes the land from ReplicatedStorage.JungleMap and the sea floor around it, J.sea() cuts the flat sea open there,
-- J.props() puts camp, rocks, logs, falls, the pier and the way home on it, J.home() builds the gate on the beach of the home island, J.all() does all of it.
-- Every model and picture in here was made for this game in Blender (puddles/models).
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local J = {}
local V, C, A, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local PI, sin, cos, abs, min, max, floor = math.pi, math.sin, math.cos, math.abs, math.min, math.max, math.floor
local BACK = A(0, PI, 0) -- the import turns everything half way round

---------------------------------------------------------------- the kit
-- colour, normal and roughness picture, cut = leaves with holes between them, tint
local SHEETS = {
	conifer = {84044310600213, 105072833222934, cut = true, tint = rgb(255, 236, 178)}, jungle = {90560054847982, 101786828364285, cut = true, tint = rgb(255, 236, 178)},
	ground = {134410883794417, 140255922962299, cut = true, tint = rgb(255, 236, 178)}, far = {100872130185724, 92167539986735, cut = true, tint = rgb(255, 236, 178)},
	bark = {85070388620878, 121542085640622, 130614366486628}, barkgrey = {118476219253570, 115882168752848, 111777135088376},
	wood = {131252076284753, 92211015187646, 138734452554352}, camp = {133829706824175, 87902415919853, 119637826331727, both = true},
	boulder1 = {80225510674200, 89511645439778, 70581460676629}, boulder2 = {107520009031641, 102160979268994, 79686004749700}, boulder3 = {93806246850706, 75588209527849, 117096310377363},
	slab = {130470938172382, 86337760267255, 130621012709552}, cliff1 = {109967689016360, 81213929227002, 120529532758489},
	log1 = {100597051031092, 75412893730284, 89242449381141, tint = rgb(196, 208, 208)}, log2 = {79847885337984, 73215616492487, 79586510214293, tint = rgb(196, 208, 208)}, log3 = {139531781500622, 94611874968359, 100779707587401, tint = rgb(196, 208, 208)},
	jaguar = {130794072693486, 85942866038854, 109343326942129}, crocodile = {119752122242845, 72113185343229, 138398072891633}, capybara = {125121762481047, 112262457249438, 100088455945384},
	elephant = {135725386699215, 119828300407357, 91513797713908}, macaw = {87789882691310, 123951852057326, 122776144802338}, macaw2 = {84789543382089, 125654302886335, 122776144802338},
	monarch = {124458007544277, 121001146693003, cut = true}, morpho = {117360021495378, 121001146693003, cut = true},
}
local MODELS = { -- name = {sheet, where its middle is, counted from its foot}
	bench_bark = {"bark", 0.12, 1.02, -0.07}, bridge_bark = {"bark", 0, 0.36, -0.02}, dock_bark = {"bark", 0, -3.89, -13.22}, fir_a_low_trunk = {"bark", -0.05, 36.83, 0.6},
	fir_a_trunk = {"bark", 0.29, 37.24, -0.52}, fir_b_low_trunk = {"bark", 0.28, 29.13, -0.09}, fir_b_trunk = {"bark", -0.12, 29.46, 0.14}, fir_c_low_trunk = {"bark", -0.31, 43.55, -0.43},
	fir_c_trunk = {"bark", 0.12, 44.02, -0.22}, fire_bark = {"bark", 0.01, 0.9, 0.07}, sign_bark = {"bark", 0.02, 3.63, -0.01}, tower_bark = {"bark", 0.01, 13.89, -0.02},
	giant_a_low_trunk = {"barkgrey", 1.7, 28.82, -1.12}, giant_a_trunk = {"barkgrey", 2.9, 29.26, 2.5}, giant_b_low_trunk = {"barkgrey", 0.35, 18.05, 2.15}, giant_b_trunk = {"barkgrey", -0.64, 18.28, 1.54},
	palm_a_low_trunk = {"barkgrey", 0.25, 13.03, 2.25}, palm_a_trunk = {"barkgrey", 0.23, 13.03, 2.27}, palm_b_low_trunk = {"barkgrey", -1.08, 9.23, -2.8}, palm_b_trunk = {"barkgrey", -1.06, 9.24, -2.69},
	boulder1 = {"boulder1", 0.24, 0.34, 0.15}, boulder2 = {"boulder2", -2.9, 0.34, -1.1}, boulder3 = {"boulder3", 0.47, 0.31, 0.19}, barrel_cloth = {"camp", 0, 1.85, 0},
	bridge_cloth = {"camp", 0, -0.6, 0}, canoe_cloth = {"camp", 0, 1.95, 0}, crate_cloth = {"camp", 0, 1.72, 0}, dock_cloth = {"camp", 0.5, 0.34, -14.85},
	fire_cloth = {"camp", 0, 4.18, 0}, lamp_cloth = {"camp", 0.92, 6.66, 0}, table_cloth = {"camp", -1.7, 3.19, 0}, tarp_cloth = {"camp", 0, 4.47, 0},
	tent_cloth = {"camp", 0, 4.02, 0.75}, tower_cloth = {"camp", 0, 20.89, 0}, cliff1 = {"cliff1", 2.24, 1.86, -0.02},
	fir_a_crown = {"conifer", -0.3, 42.6, -0.53}, fir_a_low_crown = {"conifer", -0.62, 42.32, 0.14}, fir_b_crown = {"conifer", 0.91, 31.9, -0.47}, fir_b_low_crown = {"conifer", 0.68, 30.76, -0.43},
	fir_c_crown = {"conifer", -0.88, 53.68, -0.53}, fir_c_low_crown = {"conifer", -1.07, 53.09, -0.33}, fir_a_far = {"far", 0, 39.35, 0}, fir_b_far = {"far", 0, 32.89, 0},
	fir_c_far = {"far", 0, 46.36, 0}, giant_a_far = {"far", 0, 35.28, 0}, giant_b_far = {"far", 0, 22.21, 0}, palm_a_far = {"far", 0, 16.53, 0},
	cover_a = {"ground", 0.03, 0.69, 0.02}, cover_b = {"ground", -0.21, 0.67, -0.58}, cover_c = {"ground", 0.16, 0.64, -0.18}, fern_a = {"ground", 1.35, 0.92, 0.61},
	fern_b = {"ground", 0, 1.12, 0.09}, reeds = {"ground", -0.01, 2.36, -1.01}, banana = {"jungle", 0.55, 6.14, -0.72}, bush_a = {"jungle", 0.11, 2.72, -0.27},
	bush_b = {"jungle", 0.18, 2.72, 0.18}, bush_c = {"jungle", -0.21, 2.24, 0.2}, giant_a_crown = {"jungle", 3.64, 37.15, 2.43}, giant_a_low_crown = {"jungle", 0.97, 57.21, 0.65},
	giant_b_crown = {"jungle", -0.16, 34.41, 1.94}, giant_b_low_crown = {"jungle", 0.96, 35.04, 1.91}, palm_a_crown = {"jungle", 1.73, 26.7, 5.24}, palm_a_low_crown = {"jungle", 0.84, 26.35, 5.56},
	palm_b_crown = {"jungle", -3.63, 18.68, -6.8}, palm_b_low_crown = {"jungle", -4.32, 18.54, -7.01}, rhodo = {"jungle", 0.04, 2.53, -0.04}, split = {"jungle", -0.02, 2.1, -0.22},
	vines = {"jungle", 0.15, -6.99, 0.14}, log1 = {"log1", 0.16, 0.26, 0.33}, log2 = {"log2", 0.01, 0.55, 0.51}, log3 = {"log3", 0.01, 0.49, 0.01},
	slab = {"slab", 1.48, 0.18, -1.08}, barrel_wood = {"wood", 0, 1.85, 0}, bench_wood = {"wood", 0, 1.01, 0}, bridge_wood = {"wood", -0.01, -0.04, 0.01},
	canoe_wood = {"wood", 0, 1.2, 0}, crate_wood = {"wood", 0, 1.7, 0}, dock_wood = {"wood", 0.01, -3.95, -12.94}, fire_wood = {"wood", -0.12, 3.04, 0.66},
	lamp_wood = {"wood", 0.91, 3.82, 0}, sign_wood = {"wood", 0.2, 3.6, 0.08}, table_wood = {"wood", 0, 1.52, 0}, tarp_wood = {"wood", 0, 4.26, 0},
	tent_wood = {"wood", 0, 4.09, 0.13}, tower_wood = {"wood", 0.04, 15.42, 1.16},
}
local HARD = {boulder1 = "Hull", boulder2 = "Hull", boulder3 = "Hull", slab = "Hull", log1 = "Hull", log2 = "Hull", log3 = "Hull", cliff1 = "PreciseConvexDecomposition"}
local ANIMALS = {capybara = "KitAnimals1", jaguar = "KitAnimals1", crocodile = "KitAnimals1", monarch = "KitAnimals1", morpho = "KitAnimals1", elephant = "KitAnimals2", macaw = "KitAnimals2", macaw2 = "KitAnimals2"}
local function kit() local k = RS:FindFirstChild("JungleKit") or Instance.new("Folder") k.Name, k.Parent = "JungleKit", RS return k end
-- the surfaces: one per sheet, all others are copies of it. Roblox packs the pictures of each new one into a bundle, and only about one a second
function J.skins(names, gap)
	local box = SS:FindFirstChild("JungleSkins") or Instance.new("Folder")
	box.Name, box.Parent = "JungleSkins", SS
	for _, n in names or {} do
		local s = SHEETS[n]
		if box:FindFirstChild(n) then box[n]:Destroy() end
		local a = Instance.new("SurfaceAppearance")
		a.Name = n
		a.ColorMap, a.NormalMap = "rbxassetid://" .. s[1], "rbxassetid://" .. s[2]
		if s[3] then a.RoughnessMap = "rbxassetid://" .. s[3] end
		a.AlphaMode = s.cut and Enum.AlphaMode.Transparency or Enum.AlphaMode.Overlay
		if s.tint then a.Color = s.tint end
		a.Parent = box
		task.wait(gap or 1.5)
	end
	local miss = {}
	for n in SHEETS do if not box:FindFirstChild(n) then table.insert(miss, n) end end
	return miss
end
local function dress(p, sheet)
	for _, c in p:GetChildren() do if not c:IsA("Bone") then c:Destroy() end end
	local s = SHEETS[sheet]
	local skin = SS.JungleSkins[sheet]:Clone()
	skin.Name, skin.Parent = "Skin", p
	p.TextureID = ""
	p.DoubleSided = s.cut or s.both or false
	p.Anchored, p.CanTouch, p.Massless, p.Color, p.Material = true, false, true, Color3.new(1, 1, 1), Enum.Material.SmoothPlastic
end
function J.kit()
	local imp, k, n = SS.JungleImport, kit(), 0
	local from = {} -- the newest import of a model counts
	for _, f in {"JunglePlants", "JungleStone", "KitTrees", "KitGreen", "KitCamp", "KitStone1", "KitStone2", "KitStone3"} do
		for _, d in imp[f]:GetDescendants() do if d:IsA("MeshPart") then from[d.Name] = d end end
	end
	local miss = {}
	for name, m in MODELS do
		local d = from[name]
		if d then
			if k:FindFirstChild(name) then k[name]:Destroy() end
			local p = d:Clone()
			p.Name = name
			dress(p, m[1])
			if name == "rhodo" then p.Skin.Color = rgb(255, 253, 240) end -- or its pink flowers turn red
			local cut = SHEETS[m[1]].cut
			p.CollisionFidelity = HARD[name] and Enum.CollisionFidelity[HARD[name]] or Enum.CollisionFidelity.Box
			p.RenderFidelity = cut and Enum.RenderFidelity.Precise or Enum.RenderFidelity.Automatic
			p.CanCollide, p.CanQuery = HARD[name] ~= nil, HARD[name] ~= nil
			p.CastShadow = m[1] ~= "far"
			p.PivotOffset = BACK * C(-V(m[2], m[3], m[4]))
			p.Parent = k
			p:PivotTo(C(0, -500, 0))
			n += 1
		else table.insert(miss, name) end
	end
	for name, f in ANIMALS do
		local d = imp[f]:FindFirstChild(name, true)
		if d then
			if k:FindFirstChild(name) then k[name]:Destroy() end
			local at = d:FindFirstChildOfClass("Motor6D").C0
			local p = d:Clone()
			p.Name = name
			dress(p, name)
			-- several animals came in one file, and the import mixed up bones with the same name. The mesh knows how they really belong together
			local e, made = game:GetService("AssetService"):CreateEditableMeshAsync(Content.fromUri(p.MeshId), {FixedSize = true}), {}
			for _, id in e:GetBones() do
				local b, up = Instance.new("Bone"), made[e:GetBoneParent(id) or 0]
				made[id] = b
				b.Name, b.CFrame, b.Parent = e:GetBoneName(id), up and e:GetBoneCFrame(e:GetBoneParent(id)):Inverse() * e:GetBoneCFrame(id) or e:GetBoneCFrame(id), up or p
			end
			e:Destroy()
			p.CollisionFidelity, p.RenderFidelity = Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise
			p.CanCollide, p.CanQuery = false, false
			p.PivotOffset = at:Inverse() * BACK
			p.Parent = k
			p:PivotTo(C(0, -500, 0))
			n += 1
		else table.insert(miss, name) end
	end
	return n, miss
end

---------------------------------------------------------------- the land
local FLOOR, PATH, GRASS, PEBBLE, ROCK, MOSS, SAND, SNOW, MUD = 29, 30, 31, 32, 33, 34, 35, 36, 37
local SLOTS = { -- slot = {Roblox material, our picture for it, tint}
	[FLOOR] = {"LeafyGrass", "JG_Floor", {1, 1, 1}}, [PATH] = {"Ground", "JG_Path", {1, 0.9, 0.76}}, [GRASS] = {"LeafyGrass", "JG_Grass", {0.86, 0.84, 0.6}}, [PEBBLE] = {"Cobblestone", "JG_Pebble", {1, 1, 1}},
	[ROCK] = {"Rock", "JG_Rock", {1, 1, 1}}, [MOSS] = {"Slate", "JG_RockMoss", {1, 1, 1}}, [SAND] = {"Sand", "", {0.92, 0.86, 0.75}}, [SNOW] = {"Snow", "", {1, 1, 1}}, [MUD] = {"Mud", "", {0.8, 0.76, 0.66}},
}
-- The island stands in the north-east corner of the old sea (3072 x 3072) and sticks out of it. X1, Z0: how far the real water goes now,
-- X0, Z1: where the new piece starts. All of them on the edge of a tile. Flat plates go on behind it, see J.sea
local SEA, HALF, X0, X1, Z0, Z1 = 960, 1536, 532, 2260, -2320, -528
-- what lies on top here. n: a bit of noise, so nothing has a straight edge
local function top(Map, x, z, h, slope, near, which, path, d)
	local n = math.noise(x * 0.06, 3.1, z * 0.06) + math.noise(x * 0.21, 8.3, z * 0.21) * 0.6
	if d < -120 + n * 18 then -- out here it's the sea floor of the other islands
		if slope > 0.85 then return h < -70 and 26 or 25 elseif h < -62 then return 24 end
		return h < -12 and math.noise((x + Map.AT.X) / 48, (z + Map.AT.Z) / 48, 3) > 0.16 and 27 or h < -40 and 24 or 23
	end
	if d < 2 then return SAND end
	if near < 1.5 then return which.mud and MUD or slope > 1.6 and ROCK or PEBBLE end
	if path < 3.6 + n * 1.6 and slope < 1.1 then return PATH end
	if h > 226 + n * 40 and slope < 1.75 + n * 0.4 then return SNOW end
	if slope > 0.98 + n * 0.3 or h > 176 + n * 36 then return h < 168 and n > -0.12 and MOSS or ROCK end
	if near < 5.5 + n * 5 then return which.mud and MUD or PEBBLE end
	local north = Map.smooth(-60, -400, z)
	if d < 52 - 45 * north + n * 7 and h < 7 then return SAND end
	local dx, dz = x - Map.CAMP.x, z - Map.CAMP.z
	local camp = math.sqrt(dx * dx + dz * dz)
	if camp < 27 + n * 12 then return PATH elseif camp < 46 then return n > 0 and GRASS or FLOOR end
	if h > 128 then return n > 0.1 and MOSS or n > -0.25 and FLOOR or ROCK end
	local f = Map.forest(x, z, near, path)
	if f < 0.34 + n * 0.3 then return n > 0.42 and FLOOR or GRASS end
	return n > 0.62 and MOSS or n < -0.62 and PATH or FLOOR
end
function J.slots()
	game:GetService("MaterialService").JG_Grass.BaseMaterial = Enum.Material.LeafyGrass -- Grass itself grows blades, and they look black in the shade
	for slot, m in SLOTS do workspace.Terrain:SetMaterialSlot(slot, Enum.Material[m[1]], m[2], Color3.new(m[3][1], m[3][2], m[3][3])) end
end
-- box = {x0, x1, z0, z1}: only this piece, counted from the middle. Everything is worked out from the map again, so a piece always fits
function J.ground(box)
	local Map, T = require(RS.JungleMap:Clone()), workspace.Terrain
	local at, S = Map.AT, 64
	local W = require(SS.WorldDef:Clone())
	local function land(x, z) -- the map knows the island. Away from its coast the ground goes down to the old sea floor, and up again outside of the old sea
		local h, near, which, path, d = Map.ground(x, z)
		if d < -90 then
			local wx, wz = x + at.X, z + at.Z
			local deep, out = W.floor(wx, wz), max(abs(wx), abs(wz)) - HALF
			if out > 0 then deep += (max(deep, -46) - deep) * Map.smooth(0, 110, out) end
			h += (min(h, deep) - h) * Map.smooth(90, 290, -d)
		end
		return h, near, which, path, d
	end
	local function ours(x, z, far) -- does this tile belong to us? In the old sea only close to the island
		x += at.X z += at.Z
		if x + S <= HALF and z >= -HALF then return far > -300 end
		return x >= X0 and x + S <= X1 and z >= Z0 and z + S <= Z1
	end
	J.slots()
	box = box or {-SEA, SEA, -SEA, SEA}
	local pause, done = os.clock(), 0
	for x0 = floor(box[1] / S) * S, box[2] - 1, S do
		for z0 = floor(box[3] / S) * S, box[4] - 1, S do
			local far = Map.coast(x0 + S / 2, z0 + S / 2)
			if ours(x0, z0, far) then
				local H, N, B, P, D = {}, {}, {}, {}, {}
				local lo, hi = 1e9, -1e9
				for i = 0, 17 do -- one column more on each side, for the slopes
					H[i], N[i], B[i], P[i], D[i] = {}, {}, {}, {}, {}
					for k = 0, 17 do
						local h, near, which, path, d = land(x0 + i * 4 - 2, z0 + k * 4 - 2)
						H[i][k], N[i][k], B[i][k], P[i][k], D[i][k] = h, near, which or false, path, d
						lo, hi = min(lo, h), max(hi, h, which and near < 6 and which.level or 0, 0)
					end
				end
				local y0, y1 = floor((lo - (far < -60 and 8 or 16)) / 4) * 4, math.ceil((hi + 2) / 4) * 4
				local ny = (y1 - y0) / 4
				local M, O, L = {}, {}, {}
				for i = 1, 16 do
					local m, o, l = {}, {}, {}
					for j = 1, ny do m[j], o[j], l[j] = table.create(16, ROCK), table.create(16, 0), table.create(16, 0) end
					for k = 1, 16 do
						local x, z, h, near, which = x0 + i * 4 - 2, z0 + k * 4 - 2, H[i][k], N[i][k], B[i][k]
						local gx, gz = (H[i + 1][k] - H[i - 1][k]) / 8, (H[i][k + 1] - H[i][k - 1]) / 8
						local slope = math.sqrt(gx * gx + gz * gz)
						local skin = top(Map, x, z, h, slope, near, which, P[i][k], D[i][k])
						local steep = 1 / math.sqrt(1 + min(slope, 1.5) ^ 2) -- a steep wall is thinner than it is high
						local level = which and near < 4 and h < which.level + 3 and which.level or D[i][k] < 26 and h < 3 and 0 or nil
						local up = h - 2 -- the surface comes out two studs above what you write
						for j = 1, ny do
							local low = y0 + (j - 1) * 4
							local full = math.clamp(0.5 + (up - low - 2) / 4 * steep, 0, 1)
							if up - low >= 4 and full > 0.8 then full = 1 end
							o[j][k] = full
							m[j][k] = (skin == GRASS or skin == FLOOR or skin == PATH) and up - low > 14 and ROCK or skin
							if level and low < level and full < 1 then l[j][k] = min(1, (level - low) / 4) end
						end
					end
					M[i], O[i], L[i] = m, o, l
				end
				T:WriteVoxelChannels(Region3.new(at + V(x0, y0, z0), at + V(x0 + S, y1, z0 + S)), 4, {SolidMaterialIndex = M, SolidOccupancy = O, LiquidOccupancy = L})
				done += 1
				if os.clock() - pause > 0.05 then task.wait() pause = os.clock() end
			end
		end
	end
	return done
end

---------------------------------------------------------------- everything that stands on it
local PIC = {fall = "rbxassetid://105891451977176", spray = "rbxassetid://134399843083115", foam = "rbxassetid://118000296608368", mist = "rbxassetid://90976105177077", dot = "rbxassetid://114899257842520"}
local seq, key, range = NumberSequence.new, NumberSequenceKeypoint.new, NumberRange.new
local Map, AT, world, cast, taken
local function folder(name, parent) local f = Instance.new("Folder") f.Name, f.Parent = name, parent return f end
local function ground(x, z) -- the real ground there, and which way it leans
	local hit = workspace:Raycast(AT + V(x, 480, z), V(0, -540, 0), cast)
	return hit and hit.Position.Y - AT.Y or -30, hit and hit.Normal or Vector3.yAxis
end
local function model(f, name, cf, scale) -- one mesh from the kit, with its foot at cf
	local p, s = kit()[name]:Clone(), scale or 1
	if s ~= 1 then
		local q = p.PivotOffset
		p.Size *= s
		p.PivotOffset = q.Rotation + q.Position * s
	end
	p:PivotTo(cf)
	p.Parent = f
	return p
end
local function thing(f, name, cf, scale) for _, part in {"_wood", "_cloth", "_bark"} do if kit():FindFirstChild(name .. part) then model(f, name .. part, cf, scale) end end end
local function hard(f, cf, size, wood) -- nobody sees it, but you can stand on it and bump into it
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Transparency, p.CastShadow, p.CanTouch, p.Size, p.CFrame, p.Material = "Hard", true, 1, false, false, size, cf, wood == false and Enum.Material.Rock or Enum.Material.WoodPlanks
	p.Parent = f
	return p
end
local function ghost(f, name, size, cf, info)
	local p = hard(f, cf, size)
	p.Name, p.CanCollide, p.CanQuery = name, false, false
	for k, v in info or {} do p:SetAttribute(k, v) end
	return p
end
local function at(x, z, turn, up) return C(AT + V(x, ground(x, z) + (up or 0), z)) * A(0, turn or 0, 0) end
local function face(x, z, tx, tz) return math.atan2(tx - x, tz - z) end -- turns +Z towards that spot

-- falling water: sheets of it on top of each other, each with its own speed, then spray, mist and foam where it lands
local function emitter(p, props)
	local e = Instance.new("ParticleEmitter")
	for k, v in props do e[k] = v end
	e:SetAttribute("Rate", e.Rate)
	e.Parent = p
	return e
end
local function fall(f, o)
	local out = V(o.dx, 0, o.dz).Unit
	local side, drop = out:Cross(Vector3.yAxis), o.top - o.foot
	local hub = ghost(f, "Fall", V(1, 1, 1), C(AT + V(o.x, o.top, o.z)), {Loud = min(1, o.wide * drop / 1500)})
	local function sheet(off, wide, far, speed, long, clear, lift)
		local a, b, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a.CFrame = CFrame.fromMatrix(side * off - out * 2.4 + V(0, lift, 0), out, side) -- a sheet is as wide as its Y axis points
		b.CFrame = CFrame.fromMatrix(side * off * 1.06 + out * far + V(0, -drop - 0.4, 0), -Vector3.yAxis, side)
		a.Parent, b.Parent = hub, hub
		m.Attachment0, m.Attachment1, m.CurveSize0, m.CurveSize1 = a, b, min(far * 1.5, 2.4 + far), drop * 0.72
		m.Width0, m.Width1, m.Segments, m.FaceCamera = wide, wide * 1.12, max(10, min(26, floor(drop / 3))), false
		m.Texture, m.TextureMode, m.TextureLength, m.TextureSpeed = PIC.fall, Enum.TextureMode.Wrap, long, speed
		m.LightInfluence, m.LightEmission, m.Brightness, m.Color = 1, 0, 0.92, ColorSequence.new(rgb(226, 238, 240), rgb(246, 251, 253))
		m.Transparency = seq({key(0, min(1, clear + 0.28)), key(0.12, clear), key(0.8, clear), key(1, min(1, clear + 0.35))})
		m.Parent = hub
	end
	local w = o.wide
	sheet(0, w * 0.94, o.far * 0.62, 0.55, max(18, drop * 0.55), 0.12, 0.1)
	sheet(w * 0.02, w * 0.86, o.far * 0.76, 0.8, max(14, drop * 0.4), 0.3, 0.2)
	if w > 10 then
		for i = -1, 1 do sheet(i * w * 0.27, w * 0.36, o.far * (0.86 + 0.1 * abs(i)), 0.95 + 0.13 * i, max(12, drop * (0.34 + 0.05 * i)), 0.35, 0.28) end
		for i = -1, 1, 2 do sheet(i * w * 0.49, w * 0.1, o.far * 0.8, 0.9 + 0.1 * i, max(12, drop * 0.45), 0.5, 0.15) sheet(i * w * 0.545, w * 0.05, o.far * 0.66, 0.75, max(12, drop * 0.5), 0.62, 0.05) end -- thin threads at the edges
	else
		sheet(0, w * 0.6, o.far, 1.05, max(10, drop * 0.3), 0.3, 0.28)
		sheet(w * 0.52, w * 0.16, o.far * 0.7, 0.85, max(12, drop * 0.4), 0.5, 0.1)
	end
	local big = o.small and 0.2 or min(1, 0.35 + drop / 90)
	local land = C(AT + V(o.x, o.foot + 0.5, o.z) + out * o.far * 0.8) * A(0, math.atan2(-out.X, -out.Z), 0)
	local p = ghost(f, "Splash", V(w * 0.95, 0.6, 4), land)
	emitter(p, {Name = "Spray", Texture = PIC.spray, Rate = w * 1.6 * big, Lifetime = range(0.5, 1.1), Speed = range(9 * big, 22 * big), SpreadAngle = Vector2.new(38, 38), Acceleration = V(0, -34, 0), Rotation = range(0, 360), RotSpeed = range(-60, 60),
		Size = seq({key(0, 1.4 * big), key(1, 6 * big)}), Transparency = seq({key(0, 0.45), key(0.5, 0.7), key(1, 1)}), LightInfluence = 1, LightEmission = 0.1})
	emitter(p, {Name = "Mist", Texture = PIC.mist, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(5, 8), FlipbookStartRandom = true, Rate = max(1, w * 0.5 * big), Lifetime = range(4, 7),
		Speed = range(min(1.5, 5 * big), 6 * big), SpreadAngle = Vector2.new(50, 50), Acceleration = V(out.X * 0.7, 0.35, out.Z * 0.7), Drag = 0.4, Rotation = range(0, 360), RotSpeed = range(-9, 9),
		Size = seq({key(0, 7 * big), key(1, 30 * big)}), Transparency = seq({key(0, 1), key(0.15, 0.74), key(0.6, 0.86), key(1, 1)}), LightInfluence = 1, LightEmission = 0.05})
	local q = ghost(f, "Foam", V(w * 1.05, 0.1, 9), land * C(0, -0.32, -2.5))
	emitter(q, {Name = "Foam", Texture = PIC.foam, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, Rate = o.small and 3 or max(3, w * 0.55), Lifetime = range(2.5, 4.5), Speed = range(0.02, 0.05), SpreadAngle = Vector2.zero, Rotation = range(0, 360), RotSpeed = range(-14, 14),
		Size = seq({key(0, o.small and 1.5 or 3), key(1, o.small and 5 or 11)}), Transparency = seq({key(0, 1), key(0.12, 0.3), key(0.6, 0.6), key(1, 1)}), LightInfluence = 1, Color = ColorSequence.new(rgb(246, 250, 250)), ZOffset = 0.2})
	return hub
end

-- rocks and logs. They keep away from paths and from each other
local ROCKS = {"boulder1", "boulder1", "boulder3", "boulder3", "boulder2", "slab"}
local function room(x, z, r)
	for _, t in taken do if (t[1] - x) ^ 2 + (t[2] - z) ^ 2 < (t[3] + r) ^ 2 then return false end end
	table.insert(taken, {x, z, r})
	return true
end
local function rocks(f, rng)
	local n = 0
	for try = 1, 9000 do
		if n % 40 == 0 and try % 200 == 0 then task.wait() end
		local x, z = rng:NextNumber(-620, 620), rng:NextNumber(-600, 600)
		local h, near, water, path, d = Map.ground(x, z)
		local roll = rng:NextNumber()
		local name, s, sink
		if d < 6 or path < 6 then -- nothing
		elseif near > -7 and near < 4 and water and not water.mud then
			if roll < 0.75 then name, s, sink = ROCKS[rng:NextInteger(1, 6)], 0.55 + rng:NextNumber() ^ 2 * 1.5, near < 0 and 0.2 or 0.35 end
		elseif h > 125 and h < 250 then
			if roll < 0.05 then name, s, sink = rng:NextNumber() < 0.6 and "boulder1" or "boulder2", 0.9 + rng:NextNumber() * 1.6, 0.5 end
		elseif d < 40 and h < 8 then
			if roll < 0.03 then name, s, sink = "boulder3", 0.6 + rng:NextNumber(), 0.6 end
		elseif near > 8 and Map.forest(x, z, near, path) > 0.3 then
			if roll < 0.035 then name, s, sink = ROCKS[rng:NextInteger(1, 5)], 0.6 + rng:NextNumber() ^ 2 * 1.4, 0.45
			elseif roll < 0.056 then name, s, sink = ({"log1", "log2", "log2", "log3"})[rng:NextInteger(1, 4)], rng:NextNumber(0.75, 1.1), 0.3 end
		end
		local dx, dz = x - Map.CAMP.x, z - Map.CAMP.z
		if name and dx * dx + dz * dz > 40 ^ 2 then
			local long = name:find("log") and kit()[name].Size.X * s / 2 or 0
			local r = max(long * 0.7, kit()[name].Size.X * s * 0.36)
			if room(x, z, r) then
				local y, up = ground(x, z)
				local cf
				if long > 0 then -- both ends on the ground
					local t = rng:NextNumber() * PI
					local e = V(cos(t), 0, sin(t)) * long * 0.8
					local a, b = ground(x + e.X, z + e.Z), ground(x - e.X, z - e.Z)
					if abs(a - b) < long * 0.9 and max(a, b) - y < 5 and y - (a + b) / 2 < 4 then
						local dir = (e * 2 + V(0, a - b, 0)).Unit
						cf = CFrame.fromMatrix(AT + V(x, (a + b) / 2 + 1.1 * s, z), dir, dir:Cross(V(-dir.Z, 0, dir.X).Unit) * -1) * A(rng:NextNumber() * 6.28, 0, 0)
					end
				elseif up.Y > 0.45 then
					cf = C(AT + V(x, y - kit()[name].Size.Y * s * sink * 0.5 + 0.6 * s, z)) * A(rng:NextNumber(-0.16, 0.16), rng:NextNumber() * 6.28, rng:NextNumber(-0.16, 0.16))
				end
				if cf and path > r + 2.5 then -- a big one next to a path would lie on it
					model(f, name, cf, s)
					n += 1
				end
			end
		end
	end
	return n
end

-- a signpost. The first and third board point right, the second one left
local function sign(f, q, words)
	local function write(cf, wide, what)
		local p = ghost(f, "Words", V(wide, 1, 0.05), cf)
		local g, t = Instance.new("SurfaceGui"), Instance.new("TextLabel")
		g.Face, g.SizingMode, g.PixelsPerStud, g.LightInfluence, g.MaxDistance = Enum.NormalId.Back, Enum.SurfaceGuiSizingMode.PixelsPerStud, 60, 1, 120
		t.BackgroundTransparency, t.Size, t.Text, t.TextScaled, t.TextColor3, t.TextTransparency = 1, UDim2.fromScale(1, 1), what, true, rgb(238, 226, 196), 0.12
		t.FontFace = Font.new("rbxasset://fonts/families/PermanentMarker.json")
		t.Parent, g.Parent = g, p
	end
	thing(f, "sign", q)
	hard(f, q * C(0, 4, 0), V(0.9, 8, 0.9))
	for i, b in {{1.45, 7.17, 4.4, 0.026}, {-1.25, 5.65, 4, 0.03}, {1.05, 4.42, 3.6, 0.032}} do
		if words[i] then -- on the front, and on the back next to the post
			write(q * C(b[1], b[2], 0.43) * A(0, 0, b[4]), b[3], words[i])
			write(q * C(b[1] + (i == 2 and -0.45 or 0.45), b[2], 0.27) * A(0, PI, -b[4]), b[3] - 0.9, words[i])
		end
	end
end
local function camp(f)
	local c = Map.CAMP
	local function by(angle, r) return c.x + cos(math.rad(angle)) * r, c.z + sin(math.rad(angle)) * r end
	local function lamp(x, z, turn)
		local cf = at(x, z, turn)
		thing(f, "lamp", cf)
		hard(f, cf * C(0, 4.4, 0), V(0.6, 9, 0.6))
		local p = ghost(f, "Light", V(0.4, 0.4, 0.4), cf * C(1.62, 6.1, 0))
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = rgb(255, 186, 104), 20, 1.5, false, p
	end
	-- the fire in the middle
	local fx, fz = c.x - 4, c.z
	local cf = at(fx, fz, 0.4)
	thing(f, "fire", cf)
	hard(f, cf * C(0, 0.7, 0), V(3, 1.6, 3))
	for i = 0, 8 do
		local a = i / 9 * PI * 2
		model(f, "boulder3", at(fx + cos(a) * 2.7, fz + sin(a) * 2.7, i * 2.1, 0.1), 0.3 + i % 3 * 0.05)
	end
	local p = ghost(f, "Flames", V(1.7, 0.3, 1.7), cf * C(0, 1.1, 0))
	emitter(p, {Name = "Flame", Texture = PIC.dot, Rate = 34, Lifetime = range(0.35, 0.8), Speed = range(2.5, 5), SpreadAngle = Vector2.new(9, 9), Size = seq({key(0, 1.5), key(0.4, 1.1), key(1, 0.1)}), Transparency = seq({key(0, 0.5), key(0.6, 0.55), key(1, 1)}), LightEmission = 1, LightInfluence = 0,
		Color = ColorSequence.new({ColorSequenceKeypoint.new(0, rgb(255, 214, 120)), ColorSequenceKeypoint.new(0.5, rgb(255, 140, 44)), ColorSequenceKeypoint.new(1, rgb(190, 50, 20))})})
	emitter(p, {Name = "Spark", Texture = PIC.dot, Rate = 5, Lifetime = range(1, 2.2), Speed = range(4, 8), SpreadAngle = Vector2.new(22, 22), Drag = 0.8, Size = seq(0.12), LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(rgb(255, 170, 70)), Brightness = 4})
	emitter(p, {Name = "Smoke", Texture = PIC.mist, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Loop, FlipbookFramerate = range(6, 9), FlipbookStartRandom = true, Rate = 5, Lifetime = range(5, 8), Speed = range(3, 4.5), SpreadAngle = Vector2.new(6, 6), Acceleration = V(0.5, 0.3, 0.2),
		Rotation = range(0, 360), RotSpeed = range(-12, 12), Size = seq({key(0, 1.4), key(1, 11)}), Transparency = seq({key(0, 1), key(0.1, 0.72), key(1, 1)}), Color = ColorSequence.new(rgb(176, 176, 178)), LightInfluence = 1})
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness, glow.Shadows, glow.Parent = rgb(255, 150, 70), 26, 2.4, true, p
	for _, b in {{8, 0}, {74, 0}, {-46, 0}} do
		local x, z = fx + cos(math.rad(b[1])) * 8.4, fz + sin(math.rad(b[1])) * 8.4
		local q = at(x, z, face(x, z, fx, fz))
		thing(f, "bench", q)
		hard(f, q * C(0, 1, 0), V(8.8, 2.2, 2.4))
	end
	-- tents, all open towards the fire
	for _, t in {{9, 36}, {55, 36}, {107, 36}, {164, 28}} do -- paths leave at -61, 30, 79 and 135
		local x, z = by(t[1], t[2])
		local q = at(x, z, face(x, z, fx, fz))
		thing(f, "tent", q)
		for k = -1, 1, 2 do hard(f, q * C(k * 4.1, 4, 0) * A(0, 0, k * 0.8), V(0.5, 11, 13.6)) end
		hard(f, q * C(0, 3, -6.4), V(9, 6, 0.5))
		table.insert(taken, {x, z, 9})
	end
	-- the kitchen: a sheet over a table
	local x, z = by(-26, 31)
	cf = at(x, z, face(x, z, fx, fz))
	thing(f, "tarp", cf)
	for _, k in {{-10.4, -7}, {10.4, -7}, {-10.4, 7}, {10.4, 7}} do hard(f, cf * C(k[1], 4, k[2]), V(0.7, 8, 0.7)) end
	thing(f, "table", cf * C(0, 0, 0.6))
	hard(f, cf * C(0, 1.6, 0.6), V(8.4, 3.1, 3.2))
	for k = -1, 1, 2 do hard(f, cf * C(0, 0.8, 0.6 + k * 2.9), V(8.4, 1.7, 1.1)) end
	table.insert(taken, {x, z, 12})
	local function crate(q, s) thing(f, "crate", q, s) hard(f, q * C(0, 1.7 * s, 0), V(3.6, 3.4, 3.6) * s) end
	local function barrel(q, s)
		thing(f, "barrel", q, s)
		local h = hard(f, q * C(0, 1.85 * s, 0) * A(0, 0, PI / 2), V(3.7, 2.9, 2.9) * s)
		h.Shape = Enum.PartType.Cylinder
	end
	crate(cf * C(-7.4, 0, -4.4) * A(0, 0.2, 0), 1) crate(cf * C(-7.2, 3.4, -4.5) * A(0, 0.7, 0), 0.8) crate(cf * C(-3.2, 0, -5) * A(0, -0.15, 0), 1)
	barrel(cf * C(7.6, 0, -4.6), 1) barrel(cf * C(8.2, 0, -1.2), 0.9) barrel(cf * C(4.6, 0, -5.2), 0.95)
	x, z = by(-8, 44) crate(at(x, z, 0.5), 1)
	x, z = by(90, 38) barrel(at(x, z), 1)
	x, z = by(146, 37) crate(at(x, z, 1.2), 0.9)
	for _, l in {{18, 20}, {-76, 22}, {98, 21}, {146, 22}} do x, z = by(l[1], l[2]) lamp(x, z, -face(fx, fz, x, z) + PI / 2) end
	-- signs where the paths begin
	x, z = by(-68, 34)
	for _, s in {{x, z, face(x, z, fx, fz) + 0.3, {"Waterfalls", "Lake", "Lookout"}}, {113.5, 283, face(113.5, 283, 110, 300), {"Elephants", "Base camp", "Lookout"}}, {115, 314, face(115, 314, 96, 296), {nil, "Home"}}} do
		sign(f, at(s[1], s[2], s[3]), s[4])
		table.insert(taken, {s[1], s[2], 3})
	end
	-- the jetty: from the shore out into the lake
	local lx, lz = c.x, c.z
	local dir = V(-70 - c.x, 0, 216 - c.z).Unit
	for i = 1, 200 do
		local _, near = Map.ground(lx, lz)
		if near < 1.5 then break end
		lx, lz = lx + dir.X, lz + dir.Z
	end
	local deck = C(AT + V(lx - dir.X * 3, 14.4, lz - dir.Z * 3)) * A(0, math.atan2(-dir.X, -dir.Z), 0)
	thing(f, "dock", deck)
	hard(f, deck * C(0, -0.4, -13), V(7, 0.8, 27))
	thing(f, "canoe", deck * C(6.4, -2.9, -15) * A(0, 0.05, 0))
	hard(f, deck * C(6.4, -1.9, -15), V(3.4, 1.6, 15))
	lamp(lx - dir.X * 6 - dir.Z * 5, lz - dir.Z * 6 + dir.X * 5, math.atan2(-dir.X, -dir.Z))
	cf = at(lx - dir.X * 7 + dir.Z * 14, lz - dir.Z * 7 - dir.X * 14, -0.6, 0.15) * A(0, 0, 0.12)
	thing(f, "canoe", cf) hard(f, cf * C(0, 1.1, 0), V(3.4, 2, 15.6))
	table.insert(taken, {lx, lz, 14})
	return deck
end

local function tower(f)
	local cf = at(Map.TOWER.x, Map.TOWER.z, face(Map.TOWER.x, Map.TOWER.z, 140, 188))
	thing(f, "tower", cf)
	hard(f, cf * C(0, 19.5, 0), V(12.4, 1, 12.4))
	for _, k in {{-5.2, -5.2}, {5.2, -5.2}, {-5.2, 5.2}, {5.2, 5.2}} do hard(f, cf * C(k[1], 15, k[2]), V(1.2, 30, 1.2)) end
	for _, k in {{-6, 0, 0.4, 12}, {6, 0, 0.4, 12}, {0, -6, 12, 0.4}, {-3.9, 6, 4.4, 0.4}, {3.9, 6, 4.4, 0.4}} do hard(f, cf * C(k[1], 21.8, k[2]), V(k[3], 3.8, k[4])) end
	local t = Instance.new("TrussPart")
	t.Name, t.Anchored, t.Transparency, t.CastShadow, t.CanTouch, t.Size, t.CFrame, t.Parent = "Hard", true, 1, false, false, V(2, 24, 2), cf * C(0, 11, 7.7), f
	table.insert(taken, {Map.TOWER.x, Map.TOWER.z, 15})
	ghost(f, "ChestSpot", V(2, 1, 2), cf * C(3.6, 20, -3.6), {Worth = 40})
end

local function bridge(f)
	local b = Map.BRIDGE
	local cf = C(AT + V(b.x, b.y, b.z)) * A(0, b.turn, 0)
	thing(f, "bridge", cf)
	local n = 16
	local function sag(z) return -4.6 * (1 - (z / 28) ^ 2) end
	for i = 0, n - 1 do
		local z0, z1 = -28 + 56 / n * i, -28 + 56 / n * (i + 1)
		local y0, y1 = sag(z0), sag(z1)
		local q = cf * C(0, (y0 + y1) / 2 - 0.35, (z0 + z1) / 2) * A(-math.atan2(y1 - y0, z1 - z0), 0, 0)
		hard(f, q, V(5.4, 0.7, 56 / n + 0.35))
		for k = -1, 1, 2 do hard(f, q * C(k * 2.9, 2, 0), V(0.3, 3.8, 56 / n + 0.35)) end
	end
	for k = -1, 1, 2 do hard(f, cf * C(0, -0.5, k * 30), V(6, 1, 5), true) end
end

-- a mossy gate with water falling through it. to = where it takes you
function J.gate(f, cf, to)
	local g = folder("Gate", f)
	for k = -1, 1, 2 do
		model(g, "cliff1", cf * C(k * 13.2, 4.6, -2.6) * A(0, k * 0.5 + (k > 0 and PI or 0), k * 0.06), 0.62)
		model(g, "boulder1", cf * C(k * 9.6, 0.4, 3.6) * A(0.1, k * 1.7, 0), 0.95)
		model(g, "boulder3", cf * C(k * 6.6, 0.1, 6.4) * A(0, k * 2.6, 0.1), 0.8)
	end
	model(g, "slab", cf * C(0, 13.6, -1.6) * A(0.03, 0.06, -0.03), 2.35)
	model(g, "cliff1", cf * C(0.6, 3.6, -7.6) * A(0, 0.1, 0), 0.74) -- behind the water it's dark
	model(g, "boulder1", cf * C(-5.5, 15.4, -3) * A(0.1, 0.8, 0.1), 0.9)
	model(g, "boulder2", cf * C(5.4, 14.8, -4) * A(0, 2.2, 0), 0.8)
	model(g, "log2", cf * C(1.5, 16.6, 0.6) * A(0, 0.25, 0.05), 0.85)
	for _, v in {{-5.6, 13.2, 3.2, 0.9}, {5.4, 13.4, 3.4, 0.8}, {-9.6, 11.4, 2.8, 0.6}} do model(g, "vines", cf * C(v[1], v[2], v[3]), v[4]) end
	for _, v in {{"fern_a", -8.4, 0, 8, 1}, {"fern_b", 8.8, 0, 7.4, 0.8}, {"rhodo", -13.6, 0, 7.6, 1.1}, {"split", 12.4, 0, 6.6, 1.1}, {"fern_a", -3, 15.6, 1, 0.9}, {"cover_a", 0, 15.2, -2, 0.9}} do model(g, v[1], cf * C(v[2], v[3], v[4]) * A(0, v[2], 0), v[5]) end
	local out, p = cf:VectorToWorldSpace(Vector3.zAxis), (cf * C(0, 0, 1.4)).Position - AT
	fall(g, {x = p.X, z = p.Z, dx = out.X, dz = out.Z, top = p.Y + 13, foot = p.Y, wide = 11, far = 1.6, small = true})
	ghost(g, "Way", V(11, 13, 4), cf * C(0, 6, 1.2), {To = to, Kind = "fall", R = 8})
	hard(g, cf * C(0, 7, -5), V(16, 14, 1), false)
	return g
end

local function ready()
	Map, taken = require(RS.JungleMap:Clone()), {}
	AT = Map.AT
	cast = RaycastParams.new()
	cast.FilterType, cast.FilterDescendantsInstances, cast.IgnoreWater = Enum.RaycastFilterType.Include, {workspace.Terrain}, true
end
-- the pier on the beach: boats from the other islands land here, and you can call your own
local function pier(f)
	local x, z = 40, 480
	while Map.coast(x, z) > 3 do z += 1 end
	local deck = C(AT + V(x, 2.4, z - 2)) * BACK -- its -Z goes out to sea
	thing(f, "dock", deck)
	hard(f, deck * C(0, -0.4, -13), V(7, 0.8, 27))
	hard(f, deck * C(0, -1.35, 3) * A(0.22, 0, 0), V(7, 0.8, 9)) -- from the sand onto the planks
	thing(f, "crate", at(x - 9, z - 13, 0.5))
	hard(f, at(x - 9, z - 13, 0.5) * C(0, 1.7, 0), V(3.6, 3.4, 3.6))
	local spot = ghost(f, "BoatSpot", V(6, 1, 10), C(AT + V(x + 14, 0, z + 34)) * BACK, {Stand = (deck * C(0, 3, -20)).Position})
	spot.CanTouch = false
	return x, z
end
-- the flat plates behind the real water: cut open where the jungle is now. Can run again and again
function J.sea()
	local far = workspace.World.FarSea
	local like = {}
	for _, p in far:GetChildren() do
		local x, z, w, l = p.Position.X, p.Position.Z, p.Size.X, p.Size.Z
		like[p.Name] = like[p.Name] or p:Clone()
		if p:GetAttribute("Jungle") or p.Name == "Sea" and x > 900 and z < -900 or p.Name == "Seam" and (x == 1533 and z == -1024 or z == -1533 and x == 1024) then p:Destroy() end
	end
	local function plate(name, x0, x1, z0, z1)
		local p = like[name]:Clone()
		p.Size, p.CFrame = V(x1 - x0, p.Size.Y, z1 - z0), C((x0 + x1) / 2, p.Position.Y, (z0 + z1) / 2)
		p:SetAttribute("Jungle", true)
		p.Parent = far
	end
	plate("Sea", 512, X1, -3072, Z0) plate("Sea", 512, X0, Z0, -HALF) -- north and west of it
	plate("Sea", X1, 3072, -3072, -1792) plate("Sea", X1, 3072, -1792, -512) plate("Sea", HALF, X1, Z1, -512) -- east and south
	plate("Seam", X0 - 4, X0 + 10, Z0, -HALF) plate("Seam", X0, X1, Z0 - 4, Z0 + 10) plate("Seam", X1 - 10, X1 + 4, Z0, Z1) plate("Seam", HALF, X1, Z1 - 10, Z1 + 4)
	plate("Seam", 1526, 1540, Z1, 0) plate("Seam", 0, X0, -1540, -1526) -- what's left of the two old ones
	for _, p in far:GetChildren() do -- where the real water ends: a very flat roof over the edge. A strip shows its dark side when you look down from up high
		if p.Name ~= "Seam" then continue end
		local alongZ, off = p.Size.Z > p.Size.X, nil
		local at = alongZ and p.Position.X or p.Position.Z
		for e, o in alongZ and {[-HALF] = -1, [HALF] = 1, [X0] = -1, [X1] = 1} or {[-HALF] = -1, [HALF] = 1, [Z0] = -1, [Z1] = 1} do if math.abs(at + o * 3 - e) < 0.1 then off = o end end
		if not off then continue end
		local dir, len = alongZ and V(off, 0, 0) or V(0, 0, off), math.max(p.Size.X, p.Size.Z)
		local edge = (alongZ and V(at, 0, p.Position.Z) or V(p.Position.X, 0, at)) + dir * 3
		for _, h in {{-10, -0.14, 1, 0.12}, {1, 0.12, 15, -0.3}} do -- from the edge outwards: where, how high, to where, how high
			local a, b = edge + dir * h[1] + V(0, h[2], 0), edge + dir * h[3] + V(0, h[4], 0)
			local run = b - a
			local up = run:Cross(alongZ and Vector3.zAxis or Vector3.xAxis).Unit
			if up.Y < 0 then up = -up end
			local half = p:Clone()
			half.Size, half.CFrame, half.Parent = V(run.Magnitude, 0.4, len), CFrame.fromMatrix((a + b) / 2 - up * 0.2, run.Unit, up), far
		end
		p:Destroy()
	end
	return #far:GetChildren()
end
-- the way in from home: on the beach where you arrive, with its back against the rocks
function J.home()
	ready()
	local props = workspace.PuddleTest.Street.Props
	if props:FindFirstChild("JungleGate") then props.JungleGate:Destroy() end
	local f, cf = folder("JungleGate"), C(13.5, 1.8, 35) * A(0, -0.65, 0)
	J.gate(f, cf, "Jungle")
	sign(f, cf * C(-17, 0, 8) * A(0, -0.8, 0), {"The Jungle", "Shop", "Beach"})
	f.Parent = props
	return "gate at home: " .. #f:GetDescendants()
end
function J.props()
	ready()
	local all = workspace:FindFirstChild("Worlds")
	if all:FindFirstChild("Jungle") then all.Jungle:Destroy() end
	world = Instance.new("Folder")
	world.Name = "Jungle"
	local T = workspace.Terrain
	-- the cave behind the big fall. The mountain is only a shell: under the high lake there has to be rock first, or you'd look into nothing
	T:FillBlock(C(AT + V(-46, 52, -218)), V(100, 76, 60), Enum.Material.Rock)
	for i = 0, 9 do T:FillBall(AT + V(-46 + sin(i * 0.5) * 3, 37 - i * 0.2, -171 - i * 2.9), 8.6 - i * 0.12, Enum.Material.Air) end
	T:FillBlock(C(AT + V(-46, 22, -187)), V(28, 12, 32), Enum.Material.Rock)
	J.repaint({-68, -24, 16, 60, -216, -170}, ROCK)
	task.wait(0.2)
	local f = folder("Falls", world)
	for _, o in Map.FALLS do fall(f, o) end
	local rng = Random.new(77)
	-- the wall next to the big fall, and rocks where the water lands
	f = folder("Rocks", world)
	for _, r in {{"cliff1", -88, -161, 29, 0.3, 0.95}, {"cliff1", -5, -160, 29, 2.9, 0.9}, {"boulder1", -68, -159, 29, 0.6, 2.2}, {"boulder1", -25, -159, 29, 2.1, 2}, {"boulder2", -60, -150, 27.2, 1.2, 0.9}, {"boulder1", -31, -150, 27, 4, 1.3}, {"boulder3", -42, -148, 27.4, 0, 1.5},
		{"boulder1", 28, 4, 17, 1.2, 1.8}, {"boulder1", -9, 8, 17, 3.3, 1.9}, {"boulder2", 22, 15, 11.4, 0.4, 0.8}, {"boulder3", -1, 14, 11.6, 2, 1.8}, {"boulder1", -288, 397, 10, 0.5, 1.7}, {"boulder1", -322, 389, 10, 2.5, 1.8}, {"boulder2", -296, 408, 0.4, 1.5, 0.9}, {"boulder3", -318, 402, 0.6, 3, 1.9}, {"boulder1", -278, 408, 2, 4, 1.4}, {"boulder1", -334, 392, 3, 1, 1.6}, {"boulder1", -289.5, 405, 4.8, 2.7, 2.3}, {"cliff1", 6, -246, 117, 2.2, 1.1}} do
		model(f, r[1], C(AT + V(r[2], r[4], r[3])) * A(0, r[5], 0), r[6])
		table.insert(taken, {r[2], r[3], kit()[r[1]].Size.X * r[6] * 0.4})
	end
	-- big trunks across the river
	for _, l in {{"log3", -11, 106, 17.2, 0.917, 0.398, 1.25}, {"log1", -35, -84, 32.6, 0.95, -0.31, 1.25}, {"log3", -196, 278, 16.6, 0.6, 0.8, 1.05}} do
		model(f, l[1], CFrame.fromMatrix(AT + V(l[2], l[4], l[3]), V(l[5], 0.02, l[6]).Unit, Vector3.yAxis), l[7])
		table.insert(taken, {l[2], l[3], 12})
	end
	local c = folder("Camp", world)
	camp(c)
	tower(folder("Tower", world))
	bridge(folder("Bridge", world))
	local px, pz = pier(folder("Pier", world))
	local g = Map.GATE
	local gate = at(g.x, g.z, face(g.x, g.z, Map.CAMP.x, Map.CAMP.z))
	J.gate(world, gate, "Home")
	table.insert(taken, {g.x, g.z, 20})
	table.insert(taken, {-98, -236, kit().cliff1.Size.X * 0.48}) -- here you get out of the high lake, towards the path
	local n = rocks(f, rng)
	model(f, "cliff1", C(AT + V(-94, 118, -264)) * A(0, 0.84, 0), 1)
	-- something to find
	local spots = folder("Spots", world)
	for _, s in {{-46, 31, -192, 70}, {-60, 0, -262, 60}, {346, 0, -86, 45}, {-206, 0, 176, 45}} do ghost(spots, "ChestSpot", V(2, 1, 2), C(AT + V(s[1], s[2] > 0 and s[2] or ground(s[1], s[3]), s[3])), {Worth = s[4]}) end
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Parent = rgb(178, 212, 224), 30, 0.5, ghost(spots, "Glow", V(1, 1, 1), C(AT + V(-46, 38, -190)))
	for _, r in f:GetChildren() do -- boats need room around the pier
		local d = r:GetPivot().Position - AT
		if abs(d.X - px - 4) < 34 and d.Z > pz - 8 and d.Z < pz + 90 then r:Destroy() end
	end
	local drop = gate * C(0, 6, 22) -- far enough for the camera to stand in front of the gate, too
	for k, v in {Title = "The Jungle", Note = "Follow the path to the camp. The water gate there takes you home", Center = AT, Drop = drop.Position, Face = V(-0.5, 0, -0.87), Bottom = AT.Y - 90, Level = AT.Y, Wild = true} do world:SetAttribute(k, v) end
	world.Parent = all
	return n, #world:GetDescendants()
end
-- one material for every solid voxel in a box (x0, x1, y0, y1, z0, z1 from the middle)
function J.repaint(b, slot)
	local r = Region3.new(AT + V(b[1], b[3], b[5]), AT + V(b[2], b[4], b[6])):ExpandToGrid(4)
	local ch = workspace.Terrain:ReadVoxelChannels(r, 4, {"SolidMaterialIndex", "SolidOccupancy", "LiquidOccupancy"})
	for i, a in ch.SolidMaterialIndex do for j, o in a do for k in o do if ch.SolidOccupancy[i][j][k] > 0 then o[k] = slot end end end end
	ch.Size = nil -- comes with the answer, but isn't wanted back
	workspace.Terrain:WriteVoxelChannels(r, 4, ch)
end
function J.all() J.ground() J.sea() task.wait(1) J.home() return J.props() end
return J
