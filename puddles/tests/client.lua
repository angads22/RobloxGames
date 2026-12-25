-- loads the game's own client scripts into the stand-in
local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local SS, RS = game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
require(SS.WorldShapes).templates() require(SS.TownKitMaker).all()
local town = SS.TownKit
local function part(m, name, size, cf, color) local p = Instance.new("Part") p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = name, size, cf, color, Enum.Material.SmoothPlastic, true p.Parent = m return p end
for i = 1, 12 do -- stand-in umbrellas
	local c = ({"red", "teal", "purple"})[(i - 1) % 3 + 1]
	for _, k in ipairs({"Open", "Closed"}) do
		local m = Instance.new("Model")
		m.Name = k .. i
		if k == "Open" then
			local t = town["Brolly_" .. c]:Clone()
			t.Size, t.Name = t.Size * (5.6 / t.Size.X), "Core"
			t.CFrame = C(0, 1.6, 0)
			t.CanQuery = false t.Parent = m m.PrimaryPart = t
			part(m, "Pole", V(0.16, 5, 0.16), C(0, -0.6, 0), rgb(110, 78, 58))
		else
			local col = K and rgb(200, 80, 80) or rgb(226, 78, 74)
			local p = part(m, "Core", V(0.8, 4, 0.8), C(0, 0.6, 0), ({rgb(226, 78, 74), rgb(64, 176, 180), rgb(154, 112, 206)})[(i - 1) % 3 + 1]) m.PrimaryPart = p
			part(m, "Pole", V(0.16, 6, 0.16), C(0, 0, 0), rgb(110, 78, 58))
		end
		m._p.WorldPivot = C()
		m.Parent = kit
	end
end
for _, n in ipairs({"Puddle Perch", "Lanternfish", "Duskfin", "Glassfin", "Stormray", "Minnow", "Bonefin", "Ember Eel"}) do
	local m = Instance.new("Model") m.Name = n m._p.WorldPivot = C()
	m.PrimaryPart = part(m, "Core", V(1.3, 1.9, 3.6), C(), rgb(120, 190, 210))
	part(m, "Tail", V(0.3, 1.7, 1.2), C(0, 0, 2.2), rgb(90, 160, 190))
	for s = -1, 1, 2 do part(m, "Eye", V(0.2, 0.5, 0.5), C(s * 0.68, 0.3, -1.1), rgb(30, 40, 60)) end
	m.Parent = kit
end
do -- a stand-in for the small world on the map: one block for each piece
	local f = Instance.new("Folder") f.Name = "MapKit"
	for i, n in ipairs({"Home", "Town", "Pinewatch", "Maple", "Bonesand", "Cinder", "Mire", "Frostbell", "Court", "Wreck", "Keys", "Jungle", "Sea", "Hole", "Rose", "Cloud", "You", "Arrow", "Boat"}) do
		local m = Instance.new("Model") m.Name = n m._p.WorldPivot = C()
		part(m, "Piece", n == "Sea" and V(200, 2, 200) or n == "Jungle" and V(80, 20, 80) or i < 12 and V(30, 6, 30) or V(4, 1, 4), C(0, n == "Sea" and -1 or 1, 0), rgb(60 + i * 8, 200 - i * 6, 120))
		m.Parent = f
	end
	f.Parent = RS
end
for n, size in pairs({Barrel = V(3.2, 3, 3.2), Chest = V(4.2, 3, 2.9)}) do if not kit:FindFirstChild(n) then local m = Instance.new("Model") m.Name = n part(m, "Core", size, C(0, size.Y / 2, 0), rgb(150, 100, 60)) m._p.WorldPivot = C() m.Parent = kit end end
do local ok, e = pcall(require(SS.WorldSealife).all) print("sea life", ok, e, kit:FindFirstChild("Whale") ~= nil) end
print("boat log", require(SS.WorldBoats).all())
print("boats", RS.Boats and #RS.Boats:GetChildren(), "frog", kit:FindFirstChild("Plop") ~= nil)
do local F = require(SS.TownFolk) local ok, e = pcall(F.canopy) print("canopy", ok, e) KITAUTO = kit._auto kit._auto = nil local ok2, e2 = pcall(F.all) print("folk", ok2, tostring(e2):sub(1, 200)) end
-- module loader with a proper `script` and a memory
local cache = {}
local STUB = {}
function stub(name) return setmetatable({}, {__index = function(t, k) local f = function() end rawset(t, k, f) return f end}) end
local scripts = PLAYER.PlayerScripts
do -- the save server's surroundings
	local g = Instance.new("ModuleScript") g.Name = "PuddleGoods" g.Parent = RS
	local j = Instance.new("ModuleScript") j.Name = "JungleMap" j.Parent = RS
	local s = Instance.new("ModuleScript") s.Name = "PlayerSaves" s.Parent = game:GetService("ServerScriptService")
	METHODS({GetPlayers = function() return {PLAYER} end, GenerateGUID = function() return "this one" end, GetDataStore = function() if UNPUBLISHED then error("You must publish this place to the web to access DataStore.", 0) end return STORE end, BindToClose = function(_, f) CLOSE = f end})
end
for name in pairs(SRC) do if name:match("^Puddle") then local m = Instance.new("ModuleScript") m.Name = name m.Parent = scripts end end
for _, n in ipairs({"PuddleSound", "PuddleWeather", "PuddleRig", "PuddleInput", "PuddleJungle", "PuddleBeasts"}) do if not scripts:FindFirstChild(n) then local m = Instance.new("ModuleScript") m.Name = n m.Parent = scripts end end
local old = require
function require(m)
	if cache[m] then return cache[m] end
	local src = SRC[m.Name]
	local r
	if STUBS and STUBS[m.Name] then cache[m] = STUBS[m.Name] return cache[m] end
	if not src then r = STUBS and STUBS[m.Name] or stub(m.Name)
	else
		local env = setmetatable({script = m}, {__index = _G})
		local f, e = load(src, "=" .. m.Name, "t", env)
		assert(f, e)
		r = f()
	end
	if m.Name:match("^Puddle") or m.Name == "JungleMap" or m.Name == "PlayerSaves" then cache[m] = r end -- both server scripts work with the same saves
	return r
end
Random = {new = function(seed) return require(SS.WorldDef).random(seed or 7) end}
do local r0 = Random.new Random.new = function(s) local r = r0(s) r.NextUnitVector = function(q) local z, t = q:NextNumber(-1, 1), q:NextNumber(0, 6.28) local k = math.sqrt(1 - z * z) return V(k * math.cos(t), z, k * math.sin(t)) end return r end end

workspace.Gravity = 196.2 workspace.Terrain.WaterColor = Color3.fromRGB(12, 84, 92) game:GetService("Lighting").ClockTime = 9.4
do -- what the light is like in the place itself. The game mixes it with the light of the jungle
	local L, T = game:GetService("Lighting"), workspace.Terrain
	local function set(i, t) for k, v in pairs(t) do i[k] = v end end
	local function add(class, name, t) local i = L:FindFirstChildOfClass(class) if not i then i = Instance.new(class) i.Name = name i.Parent = L end set(i, t) end
	set(L, {Brightness = 3, OutdoorAmbient = Color3.fromRGB(124, 130, 144), EnvironmentDiffuseScale = 1, EnvironmentSpecularScale = 1, ShadowSoftness = 0.2, GlobalShadows = true})
	set(T, {WaterTransparency = 0.2, WaterReflectance = 0.4, WaterWaveSize = 0.12, WaterWaveSpeed = 8})
	add("Atmosphere", "Atmosphere", {Glare = 0, Offset = 0.1}) add("Sky", "Sky", {SunAngularSize = 11}) add("SunRaysEffect", "SunRays", {Enabled = true, Intensity = 0.05, Spread = 0.6}) add("BloomEffect", "Bloom", {Enabled = true, Intensity = 0.4, Size = 24, Threshold = 1.6})
	add("ColorCorrectionEffect", "Grade", {Contrast = 0.04, Saturation = 0, TintColor = Color3.fromRGB(255, 250, 240)}) add("DepthOfFieldEffect", "Dof", {Enabled = false})
end
