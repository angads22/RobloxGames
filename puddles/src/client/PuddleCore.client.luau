-- PUDDLES: the main script. Boats and savings live on the server, everything else runs on your own screen. The other players are in PuddlePlayers.
-- Every kind of water is a way into another world: puddles lead under the island, the rest is in PuddleOther (built by ServerStorage.WorldOther).
-- Where to change things: fish, umbrellas and rewards = ReplicatedStorage.PuddleGoods, saving = ServerScriptService.PlayerSaves, boats = PuddleBoat, sounds = PuddleSound, what Plop says = PuddleGuide,
-- islands = ServerStorage.WorldIsles (build tool). Numbers for the feel of the game are right below.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local TweenService = game:GetService("TweenService")
local Prompts = game:GetService("ProximityPromptService")
local RS = game:GetService("ReplicatedStorage")
local function get(name) return require(script.Parent:WaitForChild(name)) end
local UI = get("PuddleUI")
local bootAt = os.clock()
UI.loading(true)
local Graphics = get("PuddleGraphics")
local Save, Goods = get("PuddleSave"), require(RS:WaitForChild("PuddleGoods"))
Save.load() -- can take a few seconds, so ask first
if not game:IsLoaded() then game.Loaded:Wait() end
do -- wait for the things you see first, but never longer than 12 seconds
	local start, ready = os.clock(), false
	task.spawn(function()
		local k = RS:WaitForChild("LowPolyKit")
		game:GetService("ContentProvider"):PreloadAsync({k.Plop, k.Open1, k.Closed1, k["Puddle Perch"], RS:WaitForChild("Boats").Driftwood, workspace:WaitForChild("PuddleTest").Street})
		ready = true
	end)
	while not ready and os.clock() - start < 12 do task.wait(0.05) end
	script:SetAttribute("LoadTime", os.clock() - start)
end
local Rig, Portal, Weather, Wind = get("PuddleRig"), get("PuddlePortal"), get("PuddleWeather"), get("PuddleWind")
local Sound, World, Fish = get("PuddleSound"), get("PuddleWorld"), get("PuddleFish")
local Boat, Puppet, Guide = get("PuddleBoat"), get("PuddlePuppet"), get("PuddleGuide")
local Other = get("PuddleOther")
local Jobs = get("PuddleJobs")
local New = {Market = get("PuddleMarket"), Names = get("PuddleNames"), Chart = get("PuddleChart"), Gear = get("PuddleGear"), Moves = get("PuddleMoves"), Players = get("PuddlePlayers"), Sea = get("PuddleSea"), Book = get("PuddleBook")} -- in one table: a script can only have 200 names of its own, and this one is nearly there
local Town = script.Parent:FindFirstChild("PuddleTown") and get("PuddleTown")

local CFG = {
	TUTORIAL = true,              -- set to false to skip Plop while you're testing
	STORM = 90, DRY = 8,          -- seconds of rain / seconds between storms
	WALK = 16, SWIM = 24, TOW = 20, FLOAT = 20, JUMP = 15, HIKE = 21, -- walking / swimming / swimming with a tired catch / walking and jumping in the sky / walking in the jungle, it's big
	AIM_PIXELS = 260, ROPE = 12,
	PULL_DRAIN = 24, RIDE_DRAIN = 4, -- creature energy lost per second
	GRIP_COST = 30, GRIP_REGEN = 24, BUMP_COST = 30,
	BREATH = 40, PULL_AIR = 1.5, BUMP_AIR = 3,
}
local rgb, V = Color3.fromRGB, Vector3.new
local UMBRELLAS = Goods.UMBRELLAS

local player = Players.LocalPlayer
local street = workspace:WaitForChild("PuddleTest"):WaitForChild("Street")
local kit = RS:WaitForChild("LowPolyKit")
local rng = Random.new()
local HOME = World.Home

local state, here = "street", nil -- "street" = the islands, "below" = the puddle world under the island `here`, "other" = one of the worlds in PuddleOther
local place = nil -- which other world you're in
local inSea, under, dryFor = false, false, 0 -- swimming in open water there / head under water
local lastDry, leftAt, leftBoat, landedFor = Vector3.new(-34, 6, 36), nil, -99, 0 -- where you come back to / where you went into the other worlds
local rain, dry = CFG.STORM, 0
local hooked, tired, grip, energy = nil, false, 100, 0
local pulling, bumpAt, enterAt, rollFrom, hookAfter, reelAt = false, 0, 0, 0, 0, 0
local coins, bag, caught = 0, {}, 0
local have, equipped = {true}, 1
local breath, lastBeat = CFG.BREATH, 0
local calm, noDive, boatDue, boatTry = false, false, false, 0 -- set by the tutorial
local plungeUntil = 0 -- the first moment after jumping in, when you shoot down through the water
local char, hum, hrp, mover, turner, rig, lamp
local act = {mode = "land", vel = Vector3.zero, speed = 0} -- what the animator needs to know
local usedUmbrella, wasRiding, started, finishedAt = false, false, false, nil
local curtain = true -- the loading screen is still up
local BAD, GOOD = rgb(255, 160, 160), rgb(170, 245, 195)

local function gear() return UMBRELLAS[equipped] end
local function lungs() return CFG.BREATH * gear().air + New.Market.stat("Lungs") end
function New.swim(tow) return (tow and CFG.TOW or CFG.SWIM) * New.Market.stat("Fins") end
local function showBag()
	for i = 2, 8 do
		local c = bag[i - 1]
		UI.slot(i, c and c.name or "", c and ("%.1f kg"):format(c.kg) or "")
	end
	UI.coins(coins)
	New.Market.bag(bag)
	New.Market.learn(New.Market.up, coins)
end
UI.fish = function(name) -- the little pictures of what you caught
	local m = Fish.body(Fish.KINDS[name], 3)
	for _, d in m:GetDescendants() do if d:IsA("Light") then d:Destroy() end end
	return m
end
UI.sound = function(what)
	if what == "coin" then Sound.play("coins")
	elseif what == "open" then Sound.play("whoosh", {volume = 0.5, pitch = 1.3})
	elseif what == "close" then Sound.play("whoosh", {volume = 0.35, pitch = 1.7})
	else Sound.play("click") end
end

---------------------------------------------------------------- mood: how the air and water look
local air = Lighting:FindFirstChildOfClass("Atmosphere")
local grade, dof, sky = Lighting:FindFirstChild("Grade"), Lighting:FindFirstChildOfClass("DepthOfFieldEffect"), Lighting:FindFirstChildOfClass("Sky")
local moodKind, moodDepth, soaked -- soaked: what you see right now is under water
local PIECE = {Lighting = Lighting, Atmosphere = air, Sky = sky, Grade = grade, Terrain = workspace.Terrain, Clouds = workspace.Terrain:FindFirstChildOfClass("Clouds"),
	SunRays = Lighting:FindFirstChildOfClass("SunRaysEffect"), Bloom = Lighting:FindFirstChildOfClass("BloomEffect")}
local usual, dressed = {}, false -- how the place itself has everything that some world changes / it's changed right now
for _, sides in Other.LOOK do
	for _, m in sides do
		for name, props in m.more or {} do
			local i = PIECE[name]
			if i then
				usual[i] = usual[i] or {}
				for k in props do usual[i][k] = i[k] end
			end
		end
	end
end
local DAY, SEA_COLOR = Lighting.ClockTime, workspace.Terrain.WaterColor
local AIR = {dens = 0.27, haze = 1.3, col = rgb(204, 224, 238), decay = rgb(130, 172, 206), expo = 0, amb = rgb(124, 130, 144), tint = rgb(255, 250, 240)}
local POCKET = {dens = 0.4, haze = 2.6, col = rgb(64, 140, 184), decay = rgb(28, 90, 142), expo = 0.12, amb = rgb(138, 170, 186), tint = rgb(210, 240, 246), wet = true}
local function deep(d) -- darker the deeper you go
	return {dens = 0.4 + 0.16 * d, haze = 2.6, col = rgb(72, 160, 196):Lerp(rgb(16, 44, 82), d), decay = rgb(34, 104, 150):Lerp(rgb(8, 24, 52), d), expo = 0.1 - 0.75 * d, amb = rgb(142, 174, 188):Lerp(rgb(74, 98, 136), d), tint = rgb(212, 241, 246):Lerp(rgb(176, 206, 240), d), wet = true}
end
-- between home and the jungle the light changes bit by bit. t: see Other.near
local OURS = {Terrain = {WaterTransparency = 0.2, WaterColor = SEA_COLOR}, Grade = {Contrast = 0.04}} -- at home these come from mood, not from the place
local function between(t)
	local a, b, k, wet = AIR, Other.LOOK.Jungle.air, math.min(t, 1), math.clamp(t - 1, 0, 1)
	local m = {clock = DAY + ((b.clock or DAY) - DAY) * k, more = {}}
	for p, v in a do
		if type(v) == "number" then m[p] = v + (b[p] - v) * k elseif typeof(v) == "Color3" then m[p] = v:Lerp(b[p], k) end
	end
	for name, props in b.more do
		local was, now = usual[PIECE[name] or 0], {}
		for p, v in was and props or {} do
			local from, q = OURS[name] and OURS[name][p] or was[p], name == "Terrain" and wet or k
			if was.Enabled == false and (p == "Intensity" or p == "Cover" or p == "Density") then from = 0 end
			if type(v) == "number" then now[p] = from + (v - from) * q elseif typeof(v) == "Color3" then now[p] = from:Lerp(v, q) else now[p] = q > 0 and v end
		end
		m.more[name] = now
	end
	return m
end
local function mood(kind, depth, look)
	depth = math.floor((depth or 0) * 30 + 0.5) / 30
	if kind == moodKind and depth == moodDepth then return end
	moodKind, moodDepth = kind, depth
	local m = look or kind == "air" and AIR or kind == "pocket" and POCKET or kind == "near" and between(depth / 4) or deep(depth)
	local wet = m.wet == true
	soaked = wet
	if dressed then -- everything back, but nothing that changes again right away
		for name, i in PIECE do
			local new = m.more and m.more[name]
			for k, v in usual[i] or {} do if not new or new[k] == nil then i[k] = v end end
		end
	end
	dressed = m.more ~= nil
	if air then air.Density, air.Haze, air.Color, air.Decay = m.dens, m.haze, m.col, m.decay end
	Lighting.ExposureCompensation, Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.ClockTime = m.expo, m.amb, m.amb, m.clock or DAY
	workspace.Terrain.WaterTransparency, workspace.Terrain.WaterColor = wet and 0.55 or 0.2, m.water or SEA_COLOR -- a clean blue sea from above, clear water when you're in it
	if sky then sky.CelestialBodiesShown = not wet end
	if grade then grade.TintColor, grade.Saturation, grade.Contrast = m.tint, wet and 0.08 or 0, wet and 0.1 or 0.04 end
	if dof then dof.Enabled, dof.FocusDistance, dof.InFocusRadius, dof.NearIntensity, dof.FarIntensity = wet, 22, 54, 0, 0.25 end
	for name, props in m.more or {} do if PIECE[name] then for k, v in props do PIECE[name][k] = v end end end
	Graphics.light() -- what you've switched off stays off
	Sound.underwater(wet)
end
mood("air")
Graphics.onChange = function() moodKind, dressed = nil, true end -- the light is set again with the next frame
for _, p in Other.places do if p.wild then Graphics.watch(p.folder) end end
Graphics.watch(street:WaitForChild("Props"))

---------------------------------------------------------------- tell everyone what's solid
Weather.ground({street, workspace.World, workspace.Terrain})
Fish.solid(World.solid())
Boat.solid(World.solid())
Wind.start(street, HOME.under)
Wind.school(kit.Minnow.Core)
for _, i in World.isles do if i ~= HOME then Wind.isle(i.top, i.under or Instance.new("Folder"), i.at, i.r) end end
-- the map in PuddleUI ends before the jungle, so everything goes onto it a bit smaller
local SMALL = 0.756
local function onMap(p) return V(-50, 0, -80) + (p - V(470, 0, -495)) * SMALL end
local dot = {key = "Pinewatch", title = "The Jungle", at = onMap(Other.places.Jungle.center), r = 690 * SMALL} -- the jungle on the map, as green as Pinewatch
do
	local all = table.clone(World.isles)
	table.insert(all, setmetatable({key = "Jungle", at = Other.places.Jungle.center, r = 660}, {__index = dot}))
	New.Names.build(all)
	New.Sea.build(World.isles, World.holes)
	New.Book.build(World.isles)
	local isles, holes = {dot}, {}
	for _, i in World.isles do table.insert(isles, setmetatable({at = onMap(i.at), r = i.r * SMALL}, {__index = i})) end
	for _, h in World.holes do table.insert(holes, {at = onMap(h.at), r = h.r * SMALL}) end
	UI.buildMap(isles, holes)
end

---------------------------------------------------------------- umbrella + line
local openU, stick, a0, a1, line
local function reflect() -- your twin in the puddles
	if char and rig then
		for _, p in World.puddles do if p.street then p.street:setMe(char, {openU, stick}) end end
		Other.dressed(char, {openU, stick})
	end
end
local function equip(i) -- always builds a fresh umbrella and line, so nothing depends on the old ones surviving
	equipped = i
	for _, old in {a0, a1, line, openU, stick} do old:Destroy() end
	a0, a1, line = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	line.Attachment0, line.Attachment1, line.Width0, line.Width1, line.FaceCamera = a0, a1, 0.12, 0.12, true
	line.LightEmission, line.Transparency, line.Enabled = 0.6, NumberSequence.new(0.1), false
	local a, b = kit["Open" .. i].Core, kit["Closed" .. i].Core
	openU, stick = a:Clone(), b:Clone()
	openU.Transparency, stick.Transparency = 1, 1
	openU.Parent, stick.Parent = workspace, workspace
	if rig then rig:setGear(openU, stick, a.CFrame, b.CFrame) end
	a0.Position, a0.Parent, a1.Parent, line.Parent = V(0.4, stick.Size.Y / 2, 0), stick, stick, stick
	New.Gear.dress(UMBRELLAS[i], openU, stick)
	reflect()
	breath = math.min(breath, lungs())
	UI.umbrella(i)
	showBag()
end
equip(1)
local glow = Instance.new("Highlight")
glow.FillTransparency, glow.OutlineColor, glow.Enabled, glow.Parent = 0.85, Color3.new(1, 1, 1), false, workspace
-- take the umbrella out / put it on your back
local function toggleUmbrella()
	if state == "below" or inSea or place and place.air or not rig then return end
	usedUmbrella = true
	rig:hold(not rig.held)
	UI.select(rig.held)
end
local MOVES = { -- what each umbrella move sounds like: {sound, when, how}
	equip = {{"whoosh", 0.3, {pitch = 1.1}}}, equipOpen = {{"whoosh", 0.3, {pitch = 1.1}}, {"flap", 0.72}, {"pop", 0.8, {pitch = 0.6}}},
	raise = {{"whoosh", 0.12, {volume = 0.6}}, {"flap", 0.26}, {"pop", 0.34, {pitch = 0.6}}}, lower = {{"flap", 0.05, {pitch = 0.75, volume = 0.8}}, {"whoosh", 0.16, {volume = 0.5}}},
	stow = {{"whoosh", 0.18, {pitch = 0.9, volume = 0.8}}, {"click", 0.5, {pitch = 0.6}}},
}

UI.buildShop(UMBRELLAS, kit, function(i)
	if not have[i] then
		if coins < UMBRELLAS[i].price then UI.shout("Not enough coins", BAD) Sound.play("bonk", {volume = 0.35, pitch = 1.3}) return end
		coins -= UMBRELLAS[i].price
		have[i] = true
		Sound.tune({0, 4, 7}, 0.07)
		Sound.play("sparkle")
	else
		Sound.play("click")
	end
	if i ~= equipped then
		equip(i)
		if rig then rig:redraw() UI.select(true) end
		Save.tell("umbrella", UMBRELLAS[i].key)
	end
	UI.refreshShop(UMBRELLAS, have, equipped, coins)
end)
New.Gear.shelf(UMBRELLAS)

---------------------------------------------------------------- boats and docks
local dockAt = HOME
local docks = table.clone(World.isles)
do -- the pier on the jungle's beach
	local spot = Other.places.Jungle.folder:FindFirstChild("BoatSpot", true)
	if spot then table.insert(docks, {key = "Jungle", title = Other.places.Jungle.title, dock = spot}) end
end
UI.buildBoats(Boat.LIST, RS.Boats, function(i)
	local b = Boat.LIST[i]
	if not Boat.have[b.key] then
		if coins < b.price then UI.shout("Not enough coins", BAD) Sound.play("bonk", {volume = 0.35, pitch = 1.3}) return end
		coins -= b.price
		Boat.have[b.key] = true
		Save.tell("boat", b.key)
		showBag()
		Sound.tune({0, 4, 7, 12}, 0.07)
		Sound.play("sparkle")
	end
	UI.openBoats(false)
	local at = dockAt.dock.CFrame
	task.spawn(function()
		Save.settle() -- the server only launches a boat that's yours
		Boat.launch(b.key, at)
	end)
end)
for _, i in docks do
	local stand = i.dock and i.dock:GetAttribute("Stand")
	if stand then
		local at = Instance.new("Attachment")
		at.Name, at.Parent = "DockPrompt", i.dock
		at.WorldPosition = stand + V(0, 2.4, 0)
		local pr = Instance.new("ProximityPrompt")
		pr.Name, pr.ActionText, pr.ObjectText, pr.MaxActivationDistance, pr.RequiresLineOfSight, pr.UIOffset = "DockPrompt", "Boats", i.title, 10, false, Vector2.new(0, 40)
		pr.KeyboardKeyCode, pr.GamepadKeyCode = Enum.KeyCode.F, Enum.KeyCode.ButtonB -- E is for hopping in, so both can show at once
		pr.Parent = at
		i.prompt = pr
	end
end
for _, w in Other.ways do
	if w.kind ~= "fall" then
		local pr = Instance.new("ProximityPrompt")
		pr.Name, pr.ActionText, pr.ObjectText, pr.MaxActivationDistance, pr.RequiresLineOfSight = "WayPrompt", "Hop in", w.kind, w.kind == "well" and 9 or w.kind == "tank" and 10 or 6.5, false
		pr.Parent = w.part
		w.prompt = pr
	end
end
local visit -- into another world, see below
function New.sell() -- everything at once
	if #bag == 0 then
		UI.shout("Your bag is empty. Today " .. New.Market.wanted() .. " pays double")
		Sound.play("click")
		return
	end
	local n, sum = #bag, New.Market.total(bag)
	coins += sum
	table.clear(bag)
	New.sold = true
	Save.tell("sell")
	showBag()
	UI.shout(("Sold %d fish! +%d coins"):format(n, sum), rgb(255, 222, 120))
	Sound.tune({0, 4, 7, 12}, 0.07)
	Sound.play("sparkle")
end
New.Market.onBuy = function(u, cost)
	if not cost then Sound.play("click") return end
	if coins < cost then UI.shout("Not enough coins", BAD) Sound.play("bonk", {volume = 0.35, pitch = 1.3}) return end
	coins -= cost
	New.Market.up[u.key] = (New.Market.up[u.key] or 0) + 1
	Save.tell("upgrade", u.key)
	showBag()
	if hum and not Boat.riding and not hooked and state == "street" then hum.WalkSpeed = New.legs() end -- new boots work at once
	Sound.tune({0, 5, 9, 12}, 0.07)
	Sound.play("sparkle")
end
local rangIt, openedAt = false, nil
Prompts.PromptTriggered:Connect(function(p)
	openedAt = hrp and hrp.Position
	if p.Name == "ShopPrompt" then
		UI.refreshShop(UMBRELLAS, have, equipped, coins)
		UI.openShop(not UI.shopOpen())
	elseif p.Name == "DockPrompt" then
		for _, i in docks do if i.prompt == p then dockAt = i end end
		UI.refreshBoats(Boat.LIST, Boat.have, coins)
		UI.openBoats(UI.anyOpen() ~= "Boats")
	elseif p.Name == "SellPrompt" then New.sell()
	elseif p.Name == "JobPrompt" then Jobs.ask()
	elseif p.Name == "WayPrompt" then
		for _, w in Other.ways do if w.prompt == p and state == "street" and not Guide.active and not Boat.riding then Other.splash(w) visit(Other.places[w.to]) break end end
	elseif p.Name == "RingBell" then
		World.ring()
		for k = 0, 2 do task.delay(k * 0.72, Sound.play, "bell", {volume = 1 - k * 0.25, pitch = 0.62}) end
		if not rangIt then -- the climb is worth something, once
			rangIt = true
			coins += Goods.BELL
			Save.tell("bell")
			showBag()
			UI.shout("The whole sea heard that! +" .. Goods.BELL .. " coins", rgb(255, 222, 120))
			Sound.tune({0, 7, 12, 16, 19}, 0.12)
		end
	end
end)
Boat.onBump = function() Guide.bonk() end
local edgeAt = 0
Boat.onEdge = function() if os.clock() > edgeAt then edgeAt = os.clock() + 6 UI.shout("Too foggy out there. Turning back") end end

---------------------------------------------------------------- islands and treasure
World.onArrive = function(isle, first)
	if isle == HOME and not finishedAt then return end
	UI.arrive(isle.title, first and isle ~= HOME and "New island!  +" .. Goods.ISLAND .. " coins" or nil)
	if first and isle ~= HOME then
		coins += Goods.ISLAND
		Save.tell("isle", isle.key)
		showBag()
		Sound.tune({0, 5, 9, 12, 17}, 0.1)
		Sound.play("bell", {volume = 0.7})
	else
		Sound.tune({0, 7}, 0.12, 0.6)
	end
end
World.onChest = function(worth, at)
	coins += worth
	Save.tell("chest", at, worth)
	showBag()
	UI.shout("+" .. worth .. " coins!", rgb(255, 222, 120))
	Sound.play("creak", {pitch = 0.8})
	task.delay(0.25, Sound.play, "sparkle")
	Sound.tune({0, 4, 7, 12, 16}, 0.09)
end

New.Sea.onFind = function(name, at) -- something from the sea
	coins += Goods.DRIFT[name]
	Save.tell("drift", at, name)
	showBag()
	if name == "Bottle" then New.Sea.letter() else UI.shout("+" .. Goods.DRIFT[name] .. " coins!", rgb(255, 222, 120)) end
	Sound.play(name == "Duck" and "frog" or "plank", {pitch = name == "Duck" and 2.4 or 1})
	if name == "Chest" then task.delay(0.3, Sound.play, "sparkle") end
	Sound.tune(name == "Chest" and {0, 4, 7, 12, 16} or {4, 9, 12}, 0.09, 0.8)
end
New.Sea.onWhale = function()
	coins += Goods.WHALE
	Save.tell("whale")
	showBag()
	UI.shout("You met the whale! +" .. Goods.WHALE .. " coins", rgb(150, 214, 250))
	Sound.tune({0, 7, 12, 16, 19}, 0.13)
end

---------------------------------------------------------------- letting go, and crossing between the worlds
local function release() -- back to normal Roblox swimming
	if mover then mover.Enabled, turner.Enabled = false, false end
	if hum and hum.PlatformStand then hum.PlatformStand = false end
end
local function unhook()
	hooked, tired = nil, false
	line.Enabled = false
	a1.Parent = stick
	release()
	if rig and place and place.air then rig:swim(false) end
end
local PLUNGE = 0.6
local GRAVITY = workspace.Gravity
local function legs() -- how you walk and jump here
	local up = place and place.air
	workspace.Gravity = up and GRAVITY * 0.6 or GRAVITY
	hum.JumpHeight = up and CFG.JUMP or 7.2
	return up and CFG.FLOAT or (place and place.wild and CFG.HIKE or CFG.WALK) * New.Market.stat("Boots")
end
New.legs = legs
local function jolt(turn) -- when you come out on the other side. turn: which way to look
	local cam = workspace.CurrentCamera
	if turn then cam.CFrame = CFrame.lookAlong(cam.CFrame.Position, turn.Unit - V(0, 0.16, 0)) end
	cam.FieldOfView = 100
	TweenService:Create(cam, TweenInfo.new(0.7, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {FieldOfView = 70}):Play()
end
local function go(newState, pos, pud, to, turn) -- to: the other world, if that's where you're going. turn: which way to look
	unhook()
	turn = to and to.face or turn
	state, place, enterAt, rollFrom = newState, to, os.clock(), math.pi
	Other.show(to) -- before you get there
	here = pud and pud.isle or nil
	inSea, under, landedFor = false, false, 0
	breath, grip = lungs(), 100
	UI.closeAll()
	Graphics.settle(to and to.wild and "wild" or "home")
	local isBelow = newState == "below"
	local dives = isBelow or to and to.deep
	local walk = legs()
	hum.WalkSpeed, act.fly = dives and New.swim() or walk, nil
	turn = turn and turn.Magnitude > 0.5 and turn or nil
	hrp.CFrame = turn and CFrame.lookAlong(pos, turn) or CFrame.new(pos) * hrp.CFrame.Rotation
	hrp.AssemblyLinearVelocity = to and not dives and V(0, -30, 0) or Vector3.zero
	plungeUntil = dives and os.clock() + PLUNGE or 0
	if dives then mover.VectorVelocity, mover.Enabled = V(0, -40, 0), true end
	if rig then
		rig:shelter(to and to.air or not dives and not to and rain > 0)
		rig:cut(dives == true)
		UI.select(true)
	end
	local win = pud and pud[isBelow and "below" or "street"]
	if win then
		win:burst()
		Weather.crown(win.center, isBelow and -0.6 or 1, win.r)
	end
	if to and to.look then mood(to.key, 0, to.look.air) elseif to then mood("sea", 0.3) else mood(isBelow and "pocket" or "air") end
	Sound.play("dive", {pitch = (isBelow or to) and 0.95 or 1.12})
	Sound.play("bubbles")
	UI.flash()
	jolt(turn)
end
local blockers = OverlapParams.new()
blockers.FilterType, blockers.RespectCanCollide, blockers.FilterDescendantsInstances = Enum.RaycastFilterType.Include, true, {street, workspace.World}
local function dryside(p) -- a clear spot next to a puddle
	local c, r = p.up.Position, p.up:GetAttribute("Radius")
	for k = 0, 7 do
		local a = math.pi + k * math.pi / 4 * (k % 2 == 0 and 1 or -1)
		local at = c + V(math.cos(a), 0, math.sin(a)) * (r + 4.5)
		local y = Puppet.ground(at, 6)
		if math.abs(y - c.Y) < 2.6 and #workspace:GetPartBoundsInBox(CFrame.new(at.X, y + 3.3, at.Z), V(3, 4, 3), blockers) == 0 then return V(at.X, y + 3.4, at.Z) end
	end
	return c + V(-r - 4, 4, 0)
end

local shelf, shown = 0, {}
local function putInTank(kind)
	local tank = street:FindFirstChild("Tank")
	if not tank then return end
	local m = Fish.body(kind, 1.5)
	m.Parent = Fish.folder
	table.insert(shown, {m = m, ray = kind.model == "Stormray", base = tank.Position + V((shelf % 4) * 3.2 - 4.8, (math.floor(shelf / 4) % 2) * 2.4 - 1.2, 0)})
	shelf += 1
	if #shown > 8 then table.remove(shown, 1).m:Destroy() end
end
local function landed(c) -- you caught it
	local k, roll = c.kind, rng:NextNumber() ^ (1 / (1 + New.Market.stat("Bait")))
	local kg = k.kg[1] + (k.kg[2] - k.kg[1]) * roll
	local out, half = Goods.stow(bag, {name = k.name, kg = kg, worth = Goods.worth(k, kg)}, New.Market.stat("Bag")) -- it's worth something once you sell it
	coins += half
	Save.tell("catch", k.name, kg)
	caught += 1
	if out then task.delay(2.7, UI.shout, ("Bag full! The %s went for half: %d"):format(out.name, half), BAD) end
	putInTank(k)
	Fish.remove(c, 6)
	showBag()
	Sound.tune(k.value >= 40 and {0, 4, 7, 12, 16, 19, 24} or {0, 4, 7, 12}, 0.08)
	if k.value >= 40 then task.delay(0.3, Sound.play, "sparkle") end
	UI.shout(("You caught a %s at %.1fkg!"):format(k.name, kg), k.color)
	New.Moves.caught(k)
end
local function radiusOf(p)
	local base, close = p:GetAttribute("Radius"), p:GetAttribute("CloseAt")
	if rain <= close then return 0 end
	return base * math.clamp((rain - close) / 30, 0.35, 1)
end
local function flat(a, b) return ((a - b) * V(1, 0, 1)).Magnitude end

---------------------------------------------------------------- the other worlds: in and out
local seenWorlds = {}
local function curtained(to, hello) -- hello: nil if you've only been away for a moment. A forest needs a moment. Until it stands you look at the same curtain as at the start
	local body, from, rough = hrp, os.clock(), os.clock()
	UI.loading(true)
	for _, c in UI.gui:GetChildren() do if c.Name == "Curtain" and c:FindFirstChild("Frame") then c.Frame.Word.Text = "Growing the forest..." end end -- the last one may still be fading
	hum.WalkSpeed, hum.JumpHeight, Other.behind = 0.1, 0, true
	task.spawn(function()
		local here = true
		repeat
			local dt = task.wait()
			here = hrp == body and place == to
			if dt > 0.09 or here and not Other.prepare(workspace.CurrentCamera.CFrame) then rough = os.clock() end
		until not here or os.clock() - from > 12 or os.clock() - rough > 0.5
		Other.behind = false
		Other.reveal()
		UI.loading(false)
		if not here then return end
		hum.WalkSpeed, enterAt = legs(), os.clock()
		Graphics.settle()
		if not hello then return end
		hrp.CFrame = CFrame.lookAlong(hrp.Position, to.face)
		jolt(to.face)
		hello()
	end)
end
local function greet(to) -- the first time you get there is worth something
	local first = not seenWorlds[to.key]
	seenWorlds[to.key] = true
	if to.wild then dot.seen = true end
	if first then
		coins += Goods.WORLD
		Save.tell("world", to.key)
		showBag()
	end
	return function()
		UI.arrive(to.title, first and "New world!  +" .. Goods.WORLD .. " coins" or nil)
		Sound.tune(first and {0, 5, 9, 12, 17, 21} or {0, 7, 12}, first and 0.1 or 0.12, not first and 0.6 or nil)
		if first then Sound.play("sparkle") end
	end
end
function visit(to)
	if not to then return end
	leftAt = not to.wild and (leftAt or hrp.Position) or nil -- the jungle is on the map, the other worlds aren't
	go("other", to.drop, nil, to)
	local hello = greet(to)
	if to.wild then curtained(to, hello) else hello() end
end
-- The jungle lies in the same sea as home. Near its coast its own rules count, however you got there: you can swim, and there are lakes at every height
local JUNGLE, hailed = Other.places.Jungle, -99
local BEACH, OUT = nil, nil -- in front of its gate at home, and which way that is
for _, w in Other.ways do if w.to == "Jungle" then BEACH, OUT = (w.cf * CFrame.new(0, 0, 10)).Position, w.cf:VectorToWorldSpace(Vector3.zAxis) end end
local function border(pos, now, riding)
	local d = (state == "street" or place == JUNGLE) and Other.coast(pos)
	if state == "street" and d > -120 then
		state, place, here, inSea, under = "other", JUNGLE, nil, false, false
		if rig then rig:shelter(false) end
		Graphics.settle("wild")
		if now - hailed > 60 then greet(JUNGLE)() end
	elseif place == JUNGLE and d < -150 then
		if inSea and rig then rig:swim(false) end
		state, place, inSea, under = "street", nil, false, false
		Graphics.settle("home")
	else
		if place == JUNGLE then hailed = now end
		return
	end
	if not riding then hum.WalkSpeed = legs() end
end
local function comeHome(why, gate) -- with your catch, if you were bringing one. gate: through the water in the jungle camp, that always leads to the beach at home
	local c = hooked and tired and not why and hooked or nil
	local lost = hooked and not c
	local aboard = not gate and leftBoat > 0 and Boat.alive()
	if gate and BEACH then lastDry = BEACH end
	go("street", aboard and Boat.model.PrimaryPart.Position + V(0, 5, 0) or lastDry, nil, nil, gate and OUT or nil)
	leftBoat, leftAt = -99, nil
	border(hrp.Position, os.clock(), aboard)
	if place == JUNGLE and not aboard and not Other.stands() then -- back on its shore, but the forest went to sleep while you were away
		Other.show(JUNGLE)
		curtained(JUNGLE)
	end
	Weather.crown(hrp.Position - V(0, 2, 0), 1, 5)
	if aboard then
		local at = lastDry
		task.spawn(function() -- the server puts you back in your seat
			for _ = 1, 4 do if Boat.aboard() then return end task.wait(0.25) end
			if state == "street" and hrp then hrp.CFrame = CFrame.new(at) end
		end)
	end
	if c then landed(c) end
	if why then
		UI.shout(lost and why .. "... it got away" or why, BAD)
		Sound.tune({0, -3, -7}, 0.13)
	end
end
local shoreCast = RaycastParams.new()
shoreCast.FilterType, shoreCast.IgnoreWater, shoreCast.FilterDescendantsInstances = Enum.RaycastFilterType.Include, true, {street, workspace.World, workspace.Terrain, workspace:WaitForChild("Worlds")}
local function ashore(pos) -- hopping out of a boat: onto the dock, or the nearest bit of land you could jump to
	for _, i in docks do
		local stand = i.dock and i.dock:GetAttribute("Stand")
		if stand and flat(stand, pos) < 44 then return stand + V(0, 1, 0) end
	end
	if World.hole(pos) then return nil end -- over a blue hole you want to go in. The buoy in the middle isn't land
	for r = 8, 24, 4 do
		for k = 0, 11 do
			local x, z = pos.X + math.cos(k * 0.524) * r, pos.Z + math.sin(k * 0.524) * r
			local hit = workspace:Raycast(V(x, 26, z), V(0, -26, 0), shoreCast)
			if hit and hit.Instance.Name ~= "Buoy" and hit.Position.Y > 1 and hit.Position.Y < 14 and hit.Normal.Y > 0.7 then return hit.Position + V(0, 3.4, 0) end
		end
	end
end
local function touchSea(pos)
	Sound.play("splash")
	Weather.crown(V(pos.X, 0.2, pos.Z), 0.8, 5)
	if Guide.active then -- not yet!
		hrp.CFrame, hrp.AssemblyLinearVelocity = CFrame.new(ashore(pos) or lastDry), Vector3.zero
		Guide.wrongWater()
		return
	end
	if World.canal(pos) then
		local best
		for _, p in World.puddles do if p.isle == World.Town and (not best or flat(p.up.Position, pos) < flat(best.up.Position, pos)) then best = p end end
		if best and World.ready(best.isle) then go("below", best.down.Position - V(0, 8, 0), best) return end
	end
	local h = World.hole(pos)
	visit(h and Other.hole(h) or Other.places.Sky)
end

---------------------------------------------------------------- what the server remembers about you
local met = false
Save.listen(function(s) -- its numbers always win over what this screen made of it
	coins, rangIt = s.coins, s.done.bell == true
	bag, New.sold, New.paid = table.clone(s.bag), s.done.sold == true, s.done.purse == true or s.done.tutorial == true
	New.Market.up = s.up
	New.Book.learn(s)
	for i, u in UMBRELLAS do
		have[i] = s.umbrellas[u.key]
		if u.key == s.umbrella and i ~= equipped then equip(i) end
	end
	for _, b in Boat.LIST do Boat.have[b.key] = s.boats[b.key] end
	Jobs.heard(s, not met)
	if not met then -- just joined: the islands on your map and your last catches
		met = true
		Graphics.load(s.look)
		for _, i in World.isles do i.seen = i.seen or s.isles[i.key] end
		for key in s.done do if key:sub(1, 6) == "world_" then seenWorlds[key:sub(7)] = true end end
		New.Sea.met = s.done.whale == true
		dot.seen = seenWorlds.Jungle
		local n = 0
		for name in s.book do -- some of the kinds you know swim in the tank
			if Fish.KINDS[name] and n < 8 then n += 1 putInTank(Fish.KINDS[name]) end
		end
		UI.coins(coins, true)
	end
	showBag()
	if UI.anyOpen() == "Shop" then UI.refreshShop(UMBRELLAS, have, equipped, coins) elseif UI.anyOpen() == "Boats" then UI.refreshBoats(Boat.LIST, Boat.have, coins) end
end)

---------------------------------------------------------------- a new body
local begin
local function setup(c)
	char, hum, hrp = c, c:WaitForChild("Humanoid"), c:WaitForChild("HumanoidRootPart")
	local at = Instance.new("Attachment")
	at.Parent = hrp
	mover = Instance.new("LinearVelocity")
	mover.Attachment0, mover.MaxForce, mover.VectorVelocity, mover.Enabled = at, 60000, Vector3.zero, false
	mover.Parent = hrp
	turner = Instance.new("AlignOrientation")
	turner.Mode, turner.Attachment0, turner.Responsiveness, turner.MaxTorque, turner.Enabled = Enum.OrientationAlignmentMode.OneAttachment, at, 18, 100000, false
	turner.Parent = hrp
	lamp = Instance.new("PointLight")
	lamp.Color, lamp.Range, lamp.Brightness, lamp.Enabled, lamp.Parent = rgb(255, 226, 180), 34, 0, false, hrp
	rig, state, here, place, inSea, under, leftBoat, leftAt = nil, "street", nil, nil, false, false, -99, nil
	legs()
	equip(equipped)
	unhook()
	mood("air")
	hum.Died:Connect(function() -- the umbrella drops with you instead of falling through the island
		for _, p in {openU, stick} do p.CanCollide = p.Transparency < 1 end
	end)
	hum.StateChanged:Connect(function(old, new)
		if new == Enum.HumanoidStateType.Jumping then
			Guide.jumped()
			if act.mode == "land" then Sound.play("whoosh", {volume = 0.25, pitch = 1.5}) end
		elseif new == Enum.HumanoidStateType.Landed and state == "street" and not inSea then
			Sound.play("step", {volume = 1.5, pitch = 0.8})
		end
	end)
	task.spawn(function()
		local r = Rig.new(c)
		if char ~= c or not r then return end
		r:setGear(openU, stick, kit["Open" .. equipped].Core.CFrame, kit["Closed" .. equipped].Core.CFrame)
		r:shelter(rain > 0)
		r.onMove = function(name)
			for _, m in MOVES[name] or {} do task.delay(m[2], Sound.play, m[1], m[3]) end
		end
		rig = r
		UI.select(false)
		task.wait(0.6) -- let hats and clothes arrive, then copy the avatar for the reflections
		if char == c then reflect() end
		if not started then begin() end
	end)
end

---------------------------------------------------------------- aiming + input
local function wet() return state == "below" or inSea end
local function wild() return wet() or place ~= nil and place.air == true end -- anywhere you can hook something
local function findTarget()
	local cam = workspace.CurrentCamera
	local aim = UIS.PreferredInput == Enum.PreferredInput.KeyboardAndMouse and UIS:GetMouseLocation() or cam.ViewportSize / 2
	local best, bestPx = nil, CFG.AIM_PIXELS
	for _, c in Fish.list do
		if (c.pos - hrp.Position).Magnitude < gear().reach then
			if c.tame then return c end -- the tutorial fish always wins
			local p, on = cam:WorldToViewportPoint(c.pos)
			local px = (Vector2.new(p.X, p.Y) - aim).Magnitude
			if on and px < bestPx then best, bestPx = c, px end
		end
	end
	return best
end
local function tryHook()
	if not wild() or hooked or not hrp or os.clock() < hookAfter or plungeUntil > 0 or UI.anyOpen() then return end
	local c = findTarget()
	if c then
		hooked, tired, energy, grip = c, false, c.kind.energy, 100
		line.Color, line.Enabled = ColorSequence.new(Color3.new(1, 1, 1)), true
		a1.Parent, a1.Position = c.model.Core, Vector3.zero -- tie the line to the fish itself
		hum.PlatformStand = true
		if place and place.air then rig:swim(true) end
		mover.VectorVelocity = hrp.AssemblyLinearVelocity
		mover.Enabled, turner.Enabled = true, true
		Sound.play("reel")
		Sound.tune({0, 12}, 0.06)
	end
end
local input = RS:WaitForChild("PuddleInput")
local action = input:WaitForChild("Pull")
action:WaitForChild("Touch").UIButton = UI.Touch
action.Pressed:Connect(function() pulling = true tryHook() end)
action.Released:Connect(function() pulling = false end)
local take = input:WaitForChild("Umbrella")
take:WaitForChild("Touch").UIButton = UI.Slot1
take.Pressed:Connect(toggleUmbrella)
local chart = input:WaitForChild("Map")
chart:WaitForChild("Touch").UIButton = UI.MapButton
chart.Pressed:Connect(function() if not Guide.active or Guide.free then UI.openMap() end end)

local function steerDir()
	local cam, md = workspace.CurrentCamera.CFrame, hum.MoveDirection
	if md.Magnitude < 0.05 then return Vector3.zero end
	local f = V(cam.LookVector.X, 0, cam.LookVector.Z)
	f = f.Magnitude > 0.01 and f.Unit or Vector3.zAxis
	local d = cam.LookVector * md:Dot(f) + cam.RightVector * md:Dot(cam.RightVector)
	return d.Magnitude > 0.05 and d.Unit or Vector3.zero
end

---------------------------------------------------------------- what the tutorial may ask for
local api = {
	hrp = function() return hum and hum.Health > 0 and hrp and hrp.Parent and hrp or nil end,
	state = function() return state end, inSea = function() return inSea end, under = function() return under end,
	held = function() return rig ~= nil and rig.held end, riding = function() return Boat.riding end,
	hooked = function() return hooked end, tired = function() return tired end, grip = function() return grip end, pulling = function() return pulling end,
	calm = function(on) calm = on if on then rain = math.max(rain, CFG.STORM) else rain = CFG.STORM finishedAt = finishedAt or os.clock() end end,
	noDive = function(on) noDive = on end,
	noShops = function(on) New.Market.shut(on) for _, i in World.isles do if i.prompt then i.prompt.Enabled = not on end end end,
	purse = function() if not New.paid then New.paid = true coins += Goods.GIFT Save.tell("purse") showBag() return true end end, -- true: you didn't have it yet
	finish = function() Save.tell("tutorial") end,
	stall = function() return New.Market.at(HOME) end, openStall = function() New.Market.shut(false) end, pulse = function(on) New.Market.pulse(on) end,
	fish = function() return #bag end, coins = function() return coins end, upgrading = function() return New.Market.shown() end,
	fancy = function() for i = 2, #UMBRELLAS do if have[i] then return true end end return false end, -- an umbrella besides the old one
	better = function() for _, n in New.Market.up do if n > 0 then return true end end return false end,
	gift = function() if not Boat.have.Driftwood then Boat.have.Driftwood = true Save.tell("gift") end boatDue = not Boat.alive() end, -- back after leaving halfway: you own it, but it still has to come
	boatAt = function() return Boat.alive() and Boat.model.PrimaryPart.Position or nil end,
	tameFish = function(at)
		Fish.setZone(HOME.den, at)
		for i = #Fish.list, 1, -1 do if Fish.list[i].tame then Fish.remove(Fish.list[i], 0) end end
		local c = Fish.add(Fish.KINDS["Puddle Perch"], at)
		c.tame, c.once = at, true
		return c
	end,
}
function begin()
	started = true
	local rough = os.clock()
	repeat -- keep the curtain up until everything near you is there. Nothing tells us when the shapes are unpacked, so: 8 seconds, then as soon as it runs smoothly
		if task.wait() > 0.09 then rough = os.clock() end
		local age = os.clock() - bootAt
	until age > 40 or Save.done and (age > 16 or age > 8 and not World.loading() and os.clock() - rough > 0.7)
	curtain = false
	Guide.ready()
	UI.loading(false)
	Graphics.settle()
	local s = Save.state
	if s and s.done.tutorial then -- you've been here before
		Guide.again(api)
		finishedAt = os.clock()
		local n = 0
		for _, i in World.isles do if i.seen then n += 1 end end
		UI.arrive("Welcome back!", n .. " of " .. #World.isles .. " islands found")
		Sound.tune({0, 7}, 0.12, 0.6)
	elseif CFG.TUTORIAL then Guide.start(api) else Guide.none(api) finishedAt = os.clock() end
	if not s or s.failed then UI.arrive("Your save didn't load", "This visit won't be kept. Rejoin to try again") end
end

---------------------------------------------------------------- puddle windows
local calmed = 0 -- it doesn't rain on the jungle: 0 = far away from it, 1 = there
local function wetness() return (rain > 0 and math.clamp(rain / 40, 0.25, 1) or 0) * (1 - calmed) end
local plates, plate = {}, 0 -- the flat sea behind the real water has to change its colour, too
for _, p in workspace.World:FindFirstChild("FarSea") and workspace.World.FarSea:GetChildren() or {} do table.insert(plates, {p = p, color = p.Color, shine = p.Reflectance}) end
local function approach(near) -- the chunky clouds and the birds of home fade away when you get close to the jungle
	local k, c = math.floor(math.min(near, 1) * 40 + 0.5) / 40, math.floor(math.clamp(near - 1, 0, 1) * 40 + 0.5) / 40
	if k ~= calmed then
		calmed = k
		local living = workspace:FindFirstChild("Living")
		for _, p in living and living:GetDescendants() or {} do if p:IsA("BasePart") then p.LocalTransparencyModifier = k end end
	end
	if c ~= plate then
		plate = c
		for _, s in plates do s.p.Color, s.p.Reflectance = s.color:Lerp(rgb(96, 134, 150), c), s.shine + (0.12 - s.shine) * c end
	end
end
local buildAt = 0
local function window(p, side)
	local up = side == "street"
	local part, v, rim = up and p.up or p.down, p.isle.view, up and p.rimUp or p.rimDown
	rim.WorldPivot = CFrame.new(part.Position) -- the ring of sand shrinks towards the water, not towards the ground. Or the window's corners stick out of a small puddle
	p[side] = Portal.new({part = part, side = up and 1 or -1, content = up and {v.down, v.reef} or {v.up}, offset = V(0, -100 - 2 * part.Position.Y, 0), rim = rim,
		water = up and rgb(46, 142, 190) or rgb(150, 206, 238), ambient = up and rgb(150, 178, 190) or rgb(165, 170, 180), light = V(-0.5, up and 1 or -1, -0.35)})
	if up and char and rig then p.street:setMe(char, {openU, stick}) end
end
local function drawPuddles(dt)
	local now, cam = os.clock(), workspace.CurrentCamera
	local eye, w = cam.CFrame.Position, wetness()
	local below = state == "below"
	local sunk = below or eye.Y < (Other.level(place, eye) or place and -1e9 or 0) - 0.3
	local open = not below and (not place or place.wild)
	local near = open and Other.near(eye) or 0
	approach(near)
	if place and place.look and (sunk or not open) then mood(place.key .. (sunk and "_under" or ""), 0, sunk and place.look.under or place.look.air)
	elseif below then mood("pocket") elseif sunk then mood("sea", math.clamp((-eye.Y - 18) / 130, 0, 1)) elseif near > 0 then mood("near", near * 4) else mood("air") end
	Wind.update(dt, now, w, sunk or not below and not open or calmed == 1, eye, below)
	Other.update(dt, now, place, eye, char, char and rig and {openU, stick} or nil)

	local best, bestD = nil, 60
	for _, p in World.puddles do
		p.d = ((below and p.down or p.up).Position - eye).Magnitude
		if p.d < bestD then best, bestD = p, p.d end
	end
	for n, p in World.puddles do
		if p.d < Graphics.Q.puddles and World.ready(p.isle) then
			if now > buildAt and not (p.street and p.below) then -- one at a time, so it never stutters
				buildAt = now + 0.2
				window(p, p[below and "below" or "street"] and (below and "street" or "below") or (below and "below" or "street"))
			end
			local goal = radiusOf(p.up)
			p.size = (p.size or 0) + (goal - (p.size or 0)) * math.min(1, dt * 4) -- they well up when it rains and soak away when it stops
			local r = goal == 0 and p.size < 0.35 and 0 or p.size
			local warn = goal > 0 and rain - p.up:GetAttribute("CloseAt") < 10 and math.sin(now * 12) > 0
			for _, side in {"street", "below"} do
				local q = p[side]
				if q then
					if side == state then q:update(dt, now, eye, r, w, warn, p == best, side == "street" and Fish.zone() == p.isle.den and Fish.list or nil)
					else q:update(dt, now, q.center - q.back * 5, r, 0, false, false) end
				end
			end
			for _, part in {p.up, p.down} do
				local l = part:FindFirstChildOfClass("PointLight")
				if l then l.Enabled = goal > 0 end
			end
			for k = 1, 4 do -- light beams breathe slowly
				local s = p.down:FindFirstChild("Shaft" .. k)
				if s then
					local b = 1 + 0.16 * math.sin(now * 0.45 + k * 1.9 + n)
					s.Width0, s.Width1, s.Enabled = r * s:GetAttribute("W0") * b, r * s:GetAttribute("W1") * b, goal > 0
				end
			end
			p.on = true
		elseif p.on then
			p.on = false
			for _, side in {"street", "below"} do if p[side] then p[side].gui.Enabled = false end end
		elseif p.d > 520 and (p.street or p.below) then -- far away: throw its windows out, they come back when you do
			for _, side in {"street", "below"} do
				local q = p[side]
				if q then
					if q.rim then q.rim:ScaleTo(q.rimScale) end -- the next window takes the size of the sand ring as its full size
					q:destroy()
					p[side] = nil
				end
			end
		end
	end
	Weather.update(dt, eye, cam.CFrame.LookVector, place and 0 or w, sunk, function(at)
		for _, p in World.puddles do
			if p.on and p.street and p.d < 90 then
				local o = at - p.street.center
				if math.abs(o.Y) < 3 and V(o.X, 0, o.Z).Magnitude < p.street.r * 0.95 then
					p.street:ripple(o, 2 + math.random() * 1.8, 0.85)
					return true
				end
			end
		end
		return false
	end)

	-- boats pull the view back a little when they go fast
	if Boat.riding then
		local k = math.clamp(math.abs(Boat.speed) / 74, 0, 1)
		cam.FieldOfView += (70 + 13 * k - cam.FieldOfView) * math.min(1, dt * 3)
	elseif cam.FieldOfView > 70.3 and now - enterAt > 1 then
		cam.FieldOfView += (70 - cam.FieldOfView) * math.min(1, dt * 5)
	end
	New.Names.update(dt, Boat.riding or place == JUNGLE and inSea and Other.coast(eye) < -10, state == "street" or place == JUNGLE)
	do -- dolphins, the whale, and what floats around
		local i, b = New.Sea.info, Boat.alive() and Boat.model.PrimaryPart or nil
		i.on, i.riding, i.hull, i.speed = (state == "street" or place == JUNGLE) and not Guide.active and hrp ~= nil, Boat.riding, b, math.abs(Boat.speed or 0)
		i.wide, i.long, i.me, i.look = b and b.Size.X or 6, Boat.kind and Boat.kind.length or 16, hrp and hrp.Position or eye, cam.CFrame.LookVector
		New.Sea.update(dt, os.clock())
	end
	UI.drawMap(onMap(leftAt or hrp and hrp.Position or eye), cam.CFrame.LookVector, Boat.alive() and onMap(Boat.model.PrimaryPart.Position) or nil)
end

---------------------------------------------------------------- the tug of war
local function fight(now, dt, steer)
	local pos = hrp.Position
	local to = hooked.pos - pos
	local slack = to.Magnitude - CFG.ROPE
	local vel = steer * 9 + (slack > 0 and to.Unit * math.min(slack * 7, 75) or Vector3.zero)
	if pulling then
		energy -= CFG.PULL_DRAIN * gear().pull * dt
		grip -= CFG.GRIP_COST * New.Market.stat("Grip") * dt
		if now > reelAt then -- the reel climbs a scale as the fish gets tired
			reelAt = now + 0.13
			local k = 1 + math.floor((1 - math.max(energy, 0) / hooked.kind.energy) * 14)
			Sound.play("pop", {note = Sound.scale(k) - 7, volume = 0.6})
			if rng:NextNumber() < 0.16 then Sound.play("reel", {volume = 0.55}) end
			if grip < 40 then Sound.play("creak", {volume = 0.7}) end
		end
	else
		energy -= CFG.RIDE_DRAIN * dt
		grip = math.min(100, grip + CFG.GRIP_REGEN * dt)
	end
	if vel.Magnitude > 14 and now > bumpAt and workspace:Spherecast(pos, 1.2, vel.Unit * 3, Fish.query) then
		bumpAt, enterAt, rollFrom = now + 0.9, now, 0.12
		if rig then rig:bump() end
		grip -= CFG.BUMP_COST
		breath -= CFG.BUMP_AIR
		Sound.play("bonk")
		Sound.play("bubbles")
		UI.shout("Bonk!", rgb(255, 196, 150))
		Guide.bonk()
	end
	if calm then grip = math.max(grip, 12) end -- you can't lose the first one
	local L = Other.level(place, pos)
	if L and pos.Y > L - 2.5 then vel = V(vel.X, math.min(vel.Y, -3), vel.Z) end
	mover.VectorVelocity = mover.VectorVelocity:Lerp(vel, math.min(1, dt * 7))
	if math.abs(to.Unit.Y) < 0.98 then turner.CFrame = CFrame.lookAlong(Vector3.zero, to.Unit) end
	if grip <= 0 then
		local c = hooked
		unhook()
		grip, hookAfter = 100, now + 1.5
		c.dir = (c.pos - pos).Unit
		Sound.tune({0, -5}, 0.12)
		UI.shout("You lost your grip", BAD)
	elseif energy <= 0 then
		tired = true
		release()
		Sound.tune({0, 7, 12}, 0.07)
		if place and place.air then rig:swim(false) end
		UI.shout(state == "below" and "It's worn out. Get to a puddle!" or place.air and "It's worn out. Bring it down to land!" or place.deep and "It's worn out. Get it out of here!" or "It's worn out. Swim up for air!", GOOD)
	end
end

---------------------------------------------------------------- swimming, breath, ways in and out
local lastKick, lastStep = 0, 0
local function washUp(isle, why)
	local lost = hooked ~= nil
	go("street", World.shore(isle or HOME))
	UI.shout(lost and why .. "... it got away" or why, BAD)
	Sound.tune({0, -3, -7}, 0.13)
end
local function water(now, dt, pos)
	local s = hum:GetState()
	local L = Other.level(place, pos)
	if state == "street" then -- any water you fall into takes you somewhere else
		if not Boat.riding and pos.Y < 3 and s == Enum.HumanoidStateType.Swimming and now - enterAt > 0.8 then touchSea(pos) return end
	elseif L then -- in or out of the water there?
		local swim = pos.Y < L + 3 and (s == Enum.HumanoidStateType.Swimming or hooked ~= nil or inSea and pos.Y < L - 3 or place.deep)
		dryFor = swim and 0 or dryFor + dt
		if swim and not inSea then
			inSea = true
			if not place.deep then
				local hard = math.clamp(-hrp.AssemblyLinearVelocity.Y / 40, 0.25, 1)
				Sound.play(hard > 0.6 and "dive" or "splash", {volume = 0.5 + hard * 0.6})
				Weather.crown(V(pos.X, L + 0.2, pos.Z), 0.3 + hard * 0.7, 3 + hard * 3)
			end
			hum.WalkSpeed = New.swim()
			if rig then rig:swim(true) UI.select(true) end
		elseif inSea and dryFor > 0.22 then
			inSea, under = false, false
			if hooked then unhook() end
			hum.WalkSpeed = legs()
			Sound.play("splash", {volume = 0.6, pitch = 1.2})
			if rig then rig:swim(false) UI.select(rig.held) end
		end
		local head = pos + hrp.CFrame.UpVector * 1.5
		local was = under
		under = inSea and head.Y < L + (under and 0.1 or -0.5)
		if was and not under then
			Sound.play("splash", {volume = 0.7})
			Weather.crown(V(pos.X, L + 0.2, pos.Z), 0.4, 3)
			if breath < lungs() * 0.5 then Sound.tune({0, 5}, 0.09) end
		elseif under and not was then
			Sound.play("bubbles", {volume = 1.4})
		end
	end
	if hooked and tired then hum.WalkSpeed = New.swim(true) elseif wet() then hum.WalkSpeed = New.swim() end

	-- strokes and bubbles
	if wet() and rig and not Boat.riding then
		local k = math.floor(rig.kick / math.pi)
		if k ~= lastKick then
			lastKick = k
			if act.speed > 0.35 then
				if state == "other" and not under then Sound.play("stroke")
				elseif rng:NextNumber() < 0.3 then Sound.play("bubbles", {volume = 0.5}) end
			end
		end
	end

	-- breath
	local down = state == "below" or under
	if down then breath -= dt * (hooked and not tired and pulling and CFG.PULL_AIR or 1)
	else breath = math.min(lungs(), breath + dt * lungs() / 1.4) end
	if calm then breath = math.max(breath, lungs() * 0.35) end
	if breath <= 0 then if place then comeHome("Out of breath") else washUp(here, "Out of breath") end return end

	-- land the catch: through a puddle, or up to the surface of the sea
	if plungeUntil > 0 then -- shoot down, slow to a stop, then it's normal swimming
		local k = math.clamp((plungeUntil - now) / PLUNGE, 0, 1)
		mover.VectorVelocity = V(0, -40 * k, 0)
		if k == 0 then plungeUntil = 0 if not hooked or tired then mover.Enabled = false end end
	end
	local free = plungeUntil == 0 and (not hooked or tired)
	local moving = hum.MoveDirection.Magnitude > 0.05 or hum.Jump
	if free then -- let go of the keys and you hover, instead of drifting up like Roblox does by itself
		if down and not moving then
			if not mover.Enabled then mover.VectorVelocity, mover.Enabled = hrp.AssemblyLinearVelocity, true end
			mover.VectorVelocity = mover.VectorVelocity:Lerp(V(0, 0.5 * math.sin(now * 1.4), 0), math.min(1, dt * 5))
		elseif mover.Enabled then
			mover.Enabled = false
		end
	end
	if state == "below" and now - enterAt > 1 and free and moving then
		for _, p in World.puddles do
			if p.isle == here then
				local r = radiusOf(p.down)
				if r > 0 and pos.Y > p.down.Position.Y - 7 and flat(pos, p.down.Position) < r + 1.5 then
					local c = hooked
					go("street", dryside(p), p)
					if c then landed(c) end
					return
				end
			end
		end
	elseif place and not place.deep and hooked and tired and inSea and not under then
		local c = hooked
		unhook()
		landed(c)
	end
	if pulling and not hooked and wild() then tryHook() end
end

---------------------------------------------------------------- main loop
local zoneAt, thunderAt, burnAt = 0, os.clock() + 20, 0
local flung, flungFrom = Vector3.zero, -9
local function pickZone(pos)
	if state == "below" then return here.den end
	if place then return place.den end
	local isle, d = World.nearest(pos)
	return isle.den and d < 12 and not Boat.riding and isle.den or nil
end
local function hintText(target, pos)
	if Guide.active then return Guide.hint or "" end
	local d = UIS.PreferredInput
	local touch, pad = d == Enum.PreferredInput.Touch, d == Enum.PreferredInput.Gamepad
	local key = touch and "the button" or pad and "R2" or "click"
	if hooked and tired then return state == "below" and "Swim up into a puddle" or place.air and "Bring it down to land" or place.deep and "Swim up and out" or "Swim up to the surface" end
	if hooked then return "Hold " .. key .. " to pull, let go to rest" end
	if target then return "Hold " .. key .. " to hook the " .. target.kind.name end
	if state == "below" then return "Swim where you look" end
	if Boat.riding then return math.abs(Boat.speed) < 4 and (touch and "Steer with the stick, jump to hop out" or pad and "Left stick to sail, A to hop out" or "W A S D to sail, Space to hop out") or "" end
	if place then return os.clock() - enterAt < 11 and place.note or "" end
	if #bag > 0 and (New.Market.full() or not New.sold) then return New.Market.full() and "Your bag is full. Sell it at a fish stall" or "Sell your fish at the stall, there's one on every island" end
	if rig and not usedUmbrella and not rig.held then return touch and "Tap slot 1 for your umbrella" or "Press 1 for your umbrella" end
	for _, p in World.puddles do if p.d and p.d < 70 then return rain > 0 and "Jump into a puddle" or "Waiting for rain..." end end
	return ""
end
local function step(dt)
	local now = os.clock()
	dt = math.min(dt, 0.05)
	if rain > 0 then
		if not calm then rain = math.max(0, rain - dt) end
		if now > thunderAt then
			thunderAt = now + rng:NextNumber(26, 60)
			Sound.play("thunder", {volume = rng:NextNumber(0.4, 1)})
		end
		if rain == 0 then
			dry = CFG.DRY
			if state == "below" and hrp then washUp(here, "The rain stopped. You washed up") end
		end
	else
		dry -= dt
		if dry <= 0 then
			rain = CFG.STORM
			thunderAt = now + 0.4
			UI.shout("It's raining")
		end
	end
	UI.storm(rain, CFG.STORM, dry)
	UI.count(now)
	for i, e in shown do
		Fish.pose(e.m, CFrame.new(e.base + V(0, math.sin(now * 2 + i) * 0.25, 0)) * CFrame.Angles(0, math.pi / 2 + math.sin(now * 0.6 + i) * 0.5, 0), now + i, e.ray)
	end
	local alive = hrp and hrp.Parent and hum.Health > 0
	if not alive then Sound.update(dt) return end

	local pos = hrp.Position
	World.update(dt, now, pos, (curtain or now - enterAt < 1.5) and 900 or 60, place ~= nil and not place.wild)
	if not place then New.Market.update(now, pos) end
	local riding = Boat.update(dt, now, hum)
	border(pos, now, riding)
	if riding ~= wasRiding then
		wasRiding = riding
		if riding then
			Sound.play("plank", {pitch = 0.8, volume = 1.3})
			UI.closeAll()
			if rig and rain <= 0 then rig:hold(false) UI.select(false) end
			player.CameraMinZoomDistance = 10 + Boat.kind.length * 0.75
		else
			player.CameraMinZoomDistance, player.CameraMaxZoomDistance = 0.5, 15
			local to = ashore(pos)
			leftBoat = to and -99 or now
			if to then hrp.CFrame, hrp.AssemblyLinearVelocity = CFrame.new(to) * hrp.CFrame.Rotation, Vector3.zero end
			task.delay(0.3, function() player.CameraMaxZoomDistance = 128 end)
		end
	end
	if boatDue and now > boatTry and state == "street" and (pos - HOME.dock.Position).Magnitude < 140 then
		boatTry = now + 0.8
		task.spawn(function() if Boat.launch("Driftwood", HOME.dock.CFrame) then boatDue = false end end)
	end

	local steer = steerDir()
	water(now, dt, pos)
	if hooked and not tired then fight(now, dt, steer) end
	pos = hrp.Position
	if now > zoneAt and not hooked then
		zoneAt = now + 0.3
		local z = pickZone(pos)
		Fish.setZone(z, pos)
		if z then Wind.den = V((z.min.X + z.max.X) / 2, place and (z.min.Y + z.max.Y) / 2 or -152, (z.min.Z + z.max.Z) / 2) end
		local isle, d = World.nearest(pos)
		if d < 120 then Wind.hub = isle.at end
	end
	Fish.update(now, dt, pos, {who = hooked, tired = tired, pull = pulling, share = hooked and math.max(energy, 0) / hooked.kind.energy or 0, steer = steer, at = pos})

	-- where you come back to, and all the other water
	if (state == "street" or place == JUNGLE) and not riding and not inSea and hum.FloorMaterial ~= Enum.Material.Air and hum.FloorMaterial ~= Enum.Material.Water and pos.Y > 2 and not Other.close(pos) then
		lastDry = pos + V(0, 1, 0)
		if now - leftBoat > 4 then leftBoat = -99 end
	end
	if state == "street" and not riding then
		if not noDive and not Guide.active and now - enterAt > 1.2 then
			for _, w in Other.ways do if (w.at - pos).Magnitude < 16 and Other.inside(w, pos) then Other.splash(w) visit(Other.places[w.to]) return end end
		end
	elseif place then
		if place.air then
			local ground = workspace:Raycast(pos, V(0, -400, 0), Fish.query)
			local grounded = hum.FloorMaterial ~= Enum.Material.Air
			landedFor = grounded and landedFor + dt or 0
			if not hooked or tired then act.fly = Other.fly(dt, place, hrp, hum, hum.MoveDirection, grounded, ground and ground.Distance or 400) else act.fly = nil end
			if not hooked then hum.WalkSpeed = act.fly == "glide" and Other.SPEED or CFG.FLOAT end -- your body steers itself towards WalkSpeed, also in the air
			if hooked and tired and landedFor > 0.15 then
				local c = hooked
				unhook()
				landed(c)
			end
		end
		if not hooked or tired then
			for _, w in place.ways do
				if now - enterAt > 1.2 and Other.inside(w, pos) then
					if w.to == "Home" then comeHome(nil, place.wild) else
						local c = hooked
						visit(Other.places[w.to])
						if c then landed(c) end
					end
					return
				end
			end
		end
		if place.deep and (pos.Y > place.rim or flat(pos, place.center) > place.r) or place.bottom and pos.Y < place.bottom then comeHome(hooked and not tired and "It got away" or nil) return end
		if place.reach and flat(pos, place.center) > place.reach then comeHome("Too far out! The sea took you home") return end
	end

	-- jump into a puddle
	if state == "street" and not noDive and not riding and now - enterAt > 1.2 then
		for _, p in World.puddles do
			local h = pos.Y - p.up.Position.Y
			local r = radiusOf(p.up)
			if r > 0 and flat(pos, p.up.Position) < r and h > -2 and h < 6 and World.ready(p.isle) then
				go("below", p.down.Position - V(0, 8, 0), p)
				break
			end
		end
	end

	local open = openedAt and UI.anyOpen()
	if (open == "Shop" or open == "Boats") and flat(pos, openedAt) > 20 then UI.closeAll() end -- you walked away

	-- the volcano spits you out
	if now > flungFrom and now < flungFrom + 1.1 then hrp.AssemblyLinearVelocity = V(flung.X, hrp.AssemblyLinearVelocity.Y, flung.Z) end -- clear over the rim
	local hot = World.Cinder
	if hot and (hot.away or 0) < -60 and state == "street" and not riding and now > burnAt then
		local hit = workspace:Raycast(pos, V(0, -4.4, 0), Fish.query)
		if hit and hit.Instance.Name == "Lava" then
			burnAt = now + 1
			local out = (pos - hit.Instance.Position) * V(1, 0, 1)
			out = out.Magnitude > 2 and out.Unit or hrp.CFrame.LookVector
			flung, flungFrom = out * 46, now + 0.2
			hrp.AssemblyLinearVelocity = V(0, 128, 0)
			UI.shout("HOT! HOT! HOT!", rgb(255, 160, 90))
			Sound.play("whoosh", {pitch = 0.7, volume = 1.2})
			Sound.play("pop", {pitch = 0.5, volume = 1.2})
			Guide.jumped()
		end
	end

	local target = wild() and not hooked and findTarget() or nil
	if rig and state == "street" then rig:shelter(rain > 0) end
	UI.hint(hintText(target, pos))
	glow.Adornee, glow.Enabled = target and target.model or nil, target ~= nil
	UI.Touch.Visible = wild() and UIS.PreferredInput == Enum.PreferredInput.Touch
	local fighting = hooked ~= nil and not tired
	UI.fight(fighting, fighting and hooked.kind.name or "", fighting and energy / hooked.kind.energy or 0, grip / 100, fighting and hooked.kind.color or nil)
	local low = UI.breath(state == "below" or under or inSea and breath < lungs() * 0.97, breath / lungs(), now, under and ("Breath      %d deep"):format(Other.level(place, pos) - pos.Y) or nil)
	if low > 0 and now - lastBeat > 0.95 - low * 0.45 then
		lastBeat = now
		Sound.play("pop", {note = -15, volume = 1.2})
		task.delay(0.16, Sound.play, "pop", {note = -17, volume = 0.8})
	end
	local dark = place and place.deep and math.clamp((-pos.Y - 40) / 90, 0, 1) or 0
	lamp.Enabled, lamp.Brightness = dark > 0.02, dark * 1.3

	-- what you hear around you
	local _, off = World.nearest(pos)
	local dip, hum2 = soaked, place and Other.HUM[place.key]
	Sound.loop("rain", hum2 and hum2[1] == "rain" and hum2[2] or state == "street" and not dip and wetness() * 0.9 or 0, hum2 and hum2[1] == "rain" and hum2[3] or 1)
	Sound.loop("sea", hum2 and hum2[1] == "sea" and hum2[2] or state == "street" and not dip and math.clamp(1 - math.abs(off) / 160, 0.45, 1) or place == JUNGLE and not dip and math.clamp(1 - Other.coast(pos) / 150, 0, 1) or 0, hum2 and hum2[1] == "sea" and hum2[3] or 1)
	Sound.loop("gulls", state == "street" and not dip and off < 60 and rain <= 20 and 1 or 0)
	Sound.loop("deep", dip and 1 or 0)
	Sound.update(dt)

	if rig then
		local on = hum:GetState()
		act.mode = riding and "sit" or hooked and not tired and "drag" or act.fly and "land" or wet() and (hooked and "tow" or "swim") or "land"
		act.vel, act.pulling, act.steer = hrp.AssemblyLinearVelocity, pulling, riding and Boat.steer or 0
		act.speed = math.clamp(act.vel.Magnitude / (hum.WalkSpeed * 0.8), 0, 1)
		act.grounded = on ~= Enum.HumanoidStateType.Freefall and on ~= Enum.HumanoidStateType.Jumping
		act.aim = hooked and (hooked.pos - hrp.Position).Unit or nil
		rig:update(dt, act)
		New.Moves.update(dt, rig, act, hum, hrp, Guide.active or UI.anyOpen() ~= nil)
		New.Players.tell(rig, act)
		local k = math.floor(rig.stride / math.pi)
		if k ~= lastStep then
			lastStep = k
			if act.mode == "land" and act.grounded and V(act.vel.X, 0, act.vel.Z).Magnitude > 3 then
				local hit = workspace:Raycast(pos, V(0, -5, 0), Fish.query)
				local m = hit and hit.Material
				if m == Enum.Material.WoodPlanks or m == Enum.Material.Wood then Sound.play("plank", {volume = 0.6})
				else Sound.play("step", {pitch = m == Enum.Material.Sand and 0.85 or m == Enum.Material.Grass and 1.05 or 1.3, volume = 0.7}) end
			end
		end
	end
	Guide.update(dt, now)
	if Town then Town.update(dt, now, pos, {rain = rain, storm = CFG.STORM, dry = dry, gap = CFG.DRY, out = not dip, move = New.Moves.name, busy = riding or place ~= nil or Guide.active or UI.anyOpen() ~= nil}) end
	Puppet.flush()
end

player.CharacterAdded:Connect(setup)
if player.Character then setup(player.Character) end
RunService.PreSimulation:Connect(step)
RunService:BindToRenderStep("PuddleWindows", Enum.RenderPriority.Camera.Value + 2, function(dt) drawPuddles(math.min(dt, 0.05)) end)
local soil = RaycastParams.new()
soil.FilterType, soil.FilterDescendantsInstances, soil.IgnoreWater = Enum.RaycastFilterType.Include, {workspace.Terrain}, true
RunService:BindToRenderStep("PuddleRoll", Enum.RenderPriority.Camera.Value + 1, function(dt)
	local a = math.clamp((os.clock() - enterAt) / 0.7, 0, 1)
	if a < 1 and rollFrom > 1 and state == "street" and hrp then -- you came up looking at the sky, so ease the view back down
		local cam = workspace.CurrentCamera
		local at, look = cam.CFrame.Position, cam.CFrame.LookVector
		local pitch, yaw = math.asin(math.clamp(look.Y, -1, 1)), math.atan2(-look.X, -look.Z)
		if pitch > -0.2 then
			local focus = cam.Focus.Position
			local p = pitch + (-0.24 - pitch) * math.min(1, dt * 9)
			cam.CFrame = CFrame.new(focus) * CFrame.fromEulerAnglesYXZ(p, yaw, 0) * CFrame.new(0, 0, (at - focus).Magnitude)
		end
	end
	if a < 1 and rollFrom ~= 0 then
		workspace.CurrentCamera.CFrame *= CFrame.Angles(0, 0, rollFrom * (1 - a) ^ 3)
	end
	if place and place.wild then -- on a steep slope the camera would sit in the ground and look through it
		local cam = workspace.CurrentCamera
		local at = cam.CFrame.Position
		local hit = workspace:Raycast(at + V(0, 5, 0), V(0, -6.2, 0), soil)
		if hit then cam.CFrame += V(0, hit.Position.Y + 1.2 - at.Y, 0) end
	end
end)
