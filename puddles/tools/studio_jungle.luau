-- Helpers for building the jungle in Studio's edit mode. They live in _G and are gone when the place is opened again. To get them back:
-- python3 tools/pack.py <file> studio_jungle, import the file, then run this in the command bar: loadstring(<the script>.Source)()
-- Nothing here belongs in the published game: take ServerStorage.studio_jungle out before publishing.
local RS, SS, SP, SSS = game.ReplicatedStorage, game.ServerStorage, game.StarterPlayer.StarterPlayerScripts, game.ServerScriptService
local L, T, V, rgb = game:GetService("Lighting"), workspace.Terrain, Vector3.new, Color3.fromRGB
local function clone(s) return require(s:Clone()) end

---------------------------------------------------------------- the light. Before every playtest, save and publish it has to be "home": the game remembers it at the start
local LOOK = {
	home = {
		Lighting = {ClockTime = 9.4, Brightness = 2.2, Ambient = rgb(120, 126, 140), OutdoorAmbient = rgb(130, 138, 152), ExposureCompensation = 0, EnvironmentDiffuseScale = 0.6, EnvironmentSpecularScale = 0.5, ShadowSoftness = 0.2, GeographicLatitude = 30, GlobalShadows = true},
		Sky = {SunAngularSize = 11}, SunRays = {Enabled = false, Intensity = 0.01, Spread = 0.1}, Atmosphere = {Density = 0.27, Offset = 0.1, Color = rgb(204, 224, 238), Decay = rgb(130, 172, 206), Glare = 0, Haze = 1.3},
		Bloom = {Enabled = true, Intensity = 0.3, Size = 24, Threshold = 2}, DepthOfField = {Enabled = false}, Grade = {Enabled = true, Brightness = 0, Contrast = 0, Saturation = 0, TintColor = rgb(255, 255, 255)},
		Clouds = {Enabled = false, Cover = 0.55, Density = 0.35, Color = rgb(240, 244, 250)},
		Terrain = {WaterColor = rgb(58, 140, 178), WaterTransparency = 0.55, WaterReflectance = 0.35, WaterWaveSize = 0.22, WaterWaveSpeed = 11, GrassLength = 0.7},
	},
	jungle = { -- the same as WILD and LOOK.Jungle in PuddleOther
		Lighting = {ClockTime = 9.3, Brightness = 3.3, Ambient = rgb(96, 98, 80), OutdoorAmbient = rgb(132, 134, 108), ExposureCompensation = 0.18, EnvironmentDiffuseScale = 0.35, EnvironmentSpecularScale = 0.7, ShadowSoftness = 0.35},
		Sky = {SunAngularSize = 5}, SunRays = {Enabled = true, Intensity = 0.14, Spread = 0.85}, Atmosphere = {Density = 0.31, Offset = 0.05, Color = rgb(222, 226, 210), Decay = rgb(158, 168, 150), Glare = 0.5, Haze = 2},
		Bloom = {Enabled = true, Intensity = 0.55, Size = 30, Threshold = 1.5}, Grade = {Contrast = 0.1, Saturation = 0.05, TintColor = rgb(255, 248, 232)},
		Clouds = {Enabled = true, Cover = 0.6, Density = 0.2, Color = rgb(255, 255, 255)},
		Terrain = {WaterColor = rgb(48, 78, 68), WaterTransparency = 0.7, WaterReflectance = 0.45, WaterWaveSize = 0.05, WaterWaveSpeed = 7, GrassLength = 0.25},
	},
}
local function piece(name) return name == "Lighting" and L or name == "Terrain" and T or name == "Clouds" and T:FindFirstChildOfClass("Clouds") or L[name] end
function _G.Dress(name) for n, list in LOOK[name] do for k, v in list do piece(n)[k] = v end end end
function _G.Off(name) -- what isn't as it should be. Empty = all right
	local out = {}
	for n, list in LOOK[name or "home"] do
		for k, v in list do
			local is = piece(n)[k]
			local same = is == v
			if typeof(v) == "number" then same = math.abs(is - v) < 0.002 elseif typeof(v) == "Color3" then same = math.abs(is.R - v.R) + math.abs(is.G - v.G) + math.abs(is.B - v.B) < 0.006 end
			if not same then table.insert(out, `{n}.{k} is {is}, should be {v}`) end
		end
	end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- scripts
_G.WHERE = {JungleMap = {RS, "ModuleScript"}, WorldJungle = {SS, "ModuleScript"}, WorldOther = {SS, "ModuleScript"}, PlayerSaves = {SSS, "ModuleScript"}, studio_jungle = {SS, "ModuleScript"},
	PuddleJungle = {SP, "ModuleScript"}, PuddleBeasts = {SP, "ModuleScript"}, PuddleGraphics = {SP, "ModuleScript"}, PuddleOther = {SP, "ModuleScript"}, PuddleWorld = {SP, "ModuleScript"}, PuddleCore = {SP, "LocalScript"}}
local function check(src)
	local c = 0
	for i = 1, #src do c = (c * 31 + src:byte(i)) % 1000003 end
	return c
end
function _G.Deliver(wait) -- after importing a file from tools/pack.py: puts the texts into the real scripts and gives the check numbers back
	local d
	for _ = 1, wait or 40 do
		for _, x in workspace:GetDescendants() do if x.Name == "ScriptDelivery" and x:IsA("Folder") then d = x end end -- Studio puts an import under whatever is selected
		if d then break end
		task.wait(0.25)
	end
	if not d then return "no delivery" end
	local out = {}
	for _, s in d:GetChildren() do
		local w, ok, err = _G.WHERE[s.Name], loadstring(s.Source)
		if w and ok then
			local t = w[1]:FindFirstChild(s.Name) or Instance.new(w[2])
			t.Name, t.Source, t.Parent = s.Name, s.Source, w[1]
			table.insert(out, s.Name .. " " .. check(t.Source))
		else table.insert(out, s.Name .. " NOT: " .. tostring(err or "unknown name")) end
	end
	for _, x in workspace:GetDescendants() do if x.Name == "ScriptDelivery" then x:Destroy() end end
	game:GetService("Selection"):Set({})
	return table.concat(out, "\n")
end
function _G.Edit(s, pairs) -- small changes {{old, new}, ...}. Every old text has to be there exactly once
	local src = s.Source
	for i, p in pairs do
		local a, b = src:find(p[1], 1, true)
		assert(a, "change " .. i .. " not found")
		assert(not src:find(p[1], b + 1, true), "change " .. i .. " is there twice")
		src = src:sub(1, a - 1) .. p[2] .. src:sub(b + 1)
	end
	assert(loadstring(src))
	s.Source = src
	return check(src)
end
function _G.Dump(...) -- the way back: writes scripts into Studio's log, where tools/pull.py picks them up
	local out = {}
	for _, name in {...} do
		local w = _G.WHERE[name]
		local s = w and w[1]:FindFirstChild(name)
		if not s then table.insert(out, name .. " NOT: isn't there") continue end
		local text = buffer.tostring(game:GetService("EncodingService"):Base64Encode(buffer.fromstring(s.Source)))
		local n, number = math.ceil(#text / 800), check(s.Source) -- the log cuts long lines
		for i = 1, n do
			print(`@@DUMP {name} {number} {i} {n} {text:sub(i * 800 - 799, i * 800)} @@END`)
			if i % 40 == 0 then task.wait() end
		end
		table.insert(out, `{name} {number}`)
	end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- the island without playing. eye and look count from its middle
function _G.Props() -- builds everything that stands on the ground again
	local t = os.clock()
	local J = clone(SS.WorldJungle)
	local ok, a, b = xpcall(function() return J.props() end, function(e) return tostring(e) .. "\n" .. debug.traceback() end)
	if not ok then return a end
	local s = {}
	for _, f in workspace.Worlds.Jungle:GetChildren() do table.insert(s, f.Name .. " " .. #f:GetDescendants()) end
	return `props {ok} {a} {b}, {math.round((os.clock() - t) * 10) / 10} s\n{table.concat(s, ", ")}`
end
local function eyes(eye, look)
	local Map = clone(RS.JungleMap)
	workspace.CurrentCamera.CFrame = CFrame.lookAt(Map.AT + eye, Map.AT + look)
	return Map.AT + eye, Map.AT
end
function _G.Grow(eye, look, fresh, q) -- lets the forest grow around you, in workspace.JungleTest
	local at = eyes(eye, look)
	if fresh or not _G.Jungle or not workspace:FindFirstChild("JungleTest") then
		if _G.Jungle then pcall(_G.Jungle.stop) end
		if workspace:FindFirstChild("JungleTest") then workspace.JungleTest:Destroy() end
		local f = Instance.new("Folder")
		f.Name, f.Parent = "JungleTest", workspace
		local old = RS.JungleMap -- a script that has been required once stays in memory as it was
		local new = old:Clone()
		old.Parent, new.Parent = nil, RS
		_G.Jungle = clone(SP.PuddleJungle)
		for k, v in q or {full = 170, shrub = 200, cover = 110, low = 520} do _G.Jungle.Q[k] = v end
		_G.Jungle.start(at, f)
	end
	local P, t, n = _G.Jungle, os.clock(), 0
	while os.clock() - t < 40 do
		P.update(1 / 60, os.clock(), at, at, 0.03)
		n += 1
		if P.count().waiting == 0 and n > 100 then break end
		task.wait()
	end
	local c = P.count()
	return `{math.round((os.clock() - t) * 10) / 10} s; trees {c.trees}: far {c.far}, low {c.low}, full {c.full}; small {c.small}`
end
function _G.Zoo(eye, look, secs, fresh, pos, each) -- lets the animals live for a while, without sound. pos = where the player would stand. each = called every frame
	local at, mid = eyes(eye, look)
	pos = mid + (pos or V(0, 900, 0))
	if fresh or not _G.Beasts then
		if _G.Beasts then pcall(_G.Beasts.stop) end
		if SS:FindFirstChild("ZooBox") then SS.ZooBox:Destroy() end
		if workspace:FindFirstChild("JungleBeasts") then workspace.JungleBeasts:Destroy() end
		for _, g in game:GetService("SoundService"):GetChildren() do if g.Name == "Jungle" then g:Destroy() end end
		local f = Instance.new("Folder")
		f.Name, f.Parent = "ZooBox", SS
		SP.PuddleJungle:Clone().Parent = f
		SP.PuddleBeasts:Clone().Parent = f
		_G.Beasts = require(f.PuddleBeasts)
		_G.Beasts.start({folder = workspace.Worlds.Jungle})
		game:GetService("SoundService").Jungle.Volume = 0
	end
	local B, t, n, worst = _G.Beasts, os.clock(), 0, 0
	local last = t
	while os.clock() - t < secs do
		local now = os.clock()
		local ok, err = xpcall(B.update, function(e) return tostring(e) .. debug.traceback() end, math.min(now - last, 0.05), now, at, pos)
		if not ok then return "ERROR " .. err end
		worst, last = math.max(worst, os.clock() - now), now
		n += 1
		if each and each(n) then break end
		task.wait()
	end
	local c = B.count()
	return `{n} frames in {math.round((os.clock() - t) * 10) / 10} s, slowest {math.round(worst * 10000) / 10} ms; beasts {c.beasts} birds {c.birds} flies {c.flies}`
end
function _G.Tidy() -- takes away everything that was only for looking
	if _G.Jungle then pcall(_G.Jungle.stop) end
	if _G.Beasts then pcall(_G.Beasts.stop) end
	_G.Jungle, _G.Beasts = nil, nil
	for _, x in {workspace:FindFirstChild("JungleTest"), workspace:FindFirstChild("JungleBeasts"), SS:FindFirstChild("ZooBox")} do x:Destroy() end
	for _, g in game:GetService("SoundService"):GetChildren() do if g.Name == "Jungle" then g:Destroy() end end
	_G.Dress("home")
end
