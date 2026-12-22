-- Plop the frog: shows new players around, then leaves. He comes back once, to show that you can dive in the sea.
-- Rules he follows: leads the way, points, reacts, 1 to 5 words with a picture, one thing at a time, always a SKIP.

---------------------------------------------------------------- everything he says
local HELLO = {"Hi! I'm PLOP!", "frog"}
local STEP = {
	umbrella = {"Grab your umbrella!", "umbrella", nag = {"It's on your BACK!", "Go on, grab it!"}, key = "Press 1", touch = "Tap slot 1", pad = "Press Y"},
	follow = {"Follow me!", "puddle", nag = {"Come on!", "Over HERE!"}},
	jump = {"Jump in HERE!", "splash", nag = {"It's only water!", "Hop in!"}},
	hook = {"Hook THAT one!", "fish", nag = {"Point at the fish!", "Click it! Hold!"}, key = "Point at the fish and hold click", touch = "Hold the big button", pad = "Hold R2"},
	pull = {"PULL! Hold on!", "pull", nag = {"Hold to pull!", "Pull, then rest!"}, key = "Hold click to pull, let go to rest", touch = "Hold to pull, let go to rest", pad = "Hold R2 to pull, let go to rest"},
	up = {"Now UP! Swim!", "up", nag = {"Into the light!", "Up, up, UP!"}, key = "Look up and hold W", touch = "Look up and swim", pad = "Look up and swim"},
	boat = {"I've got a surprise!", "boat", nag = {"This way!", "To the dock!"}},
	hop = {"This one's YOURS!", "boat", nag = {"Hop in!", "Take a seat!"}, key = "Press E to hop in", touch = "Tap Hop in", pad = "Press X to hop in"},
	-- the second visit
	out = {"You can DIVE here!", "down", nag = {"Out you go!", "Jump in the sea!"}, key = "Press Space to hop out", touch = "Tap jump to hop out", pad = "Press A to hop out"},
	down = {"Look DOWN! Swim!", "down", nag = {"Deeper! Deeper!", "Down, down!"}, key = "Look down and hold W", touch = "Look down and swim", pad = "Look down and swim"},
	chest = {"A CHEST! Open it!", "chest", nag = {"It's shiny!", "Open it! Open it!"}, key = "Hold E at the chest", touch = "Hold Open at the chest", pad = "Hold X at the chest"},
	air = {"Now UP! Breathe!", "air", nag = {"Air! Air! Up!", "Breathe, silly!"}, key = "Hold Space to swim up", touch = "Hold jump to swim up", pad = "Hold A to swim up"},
}
local CHEER = {"Nice!", "Ha! YES!", "Look at you go!", "Splish splash!", "Ribbit! YES!"}
local CAUGHT = {"You GOT one!", "fish"}
local TOWN = {"See that TOWN? Go!", "town"}
local BYE = {"Bye bye!", "frog"}
local BACK = {"Hey! I'm BACK!", "frog"}
local BYE2 = {"Go find more!", "chest"}
local WAIT_UP = "Come on!"
local NOPE = {far = "Wait! Other way!", sea = "Wrong water, silly!", rest = "Let go! REST!", again = "Again! PULL!"}
local BONK = {"Ouch! Bonk!", "Mind the rocks!"}
local TICKLE = {"Ribbit! Hehe!", "Hey! My hat!", "Boop!"}

local ORDER = {"umbrella", "puddle", "splash", "fish", "pull", "up", "boat"} -- the seven little pictures
local GIFT = require(game:GetService("ReplicatedStorage"):WaitForChild("PuddleGoods")).GIFT -- coins, whether you finish or skip

---------------------------------------------------------------- the guide
local G = {active = false, hint = nil, finished = false, taught = false}
local RunService, UIS, Tween = game:GetService("RunService"), game:GetService("UserInputService"), game:GetService("TweenService")
local Puppet = require(script.Parent:WaitForChild("PuddlePuppet"))
local UI = require(script.Parent:WaitForChild("PuddleUI"))
local Sound = require(script.Parent:WaitForChild("PuddleSound"))
local World = require(script.Parent:WaitForChild("PuddleWorld"))
local Weather = require(script.Parent:WaitForChild("PuddleWeather"))
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local rng = Random.new()
local api, plop, bubble, lean, spoken, skipped, skipButton
local ticks, stage = {}, 0

local function flat(a, b) return ((a - b) * V(1, 0, 1)).Magnitude end
local function me() local h = api.hrp() return h and h.Position end
local function pick(list) return list[rng:NextInteger(1, #list)] end
local function wait(t) -- stops early when you skip
	local stop = os.clock() + t
	while os.clock() < stop do
		if skipped then return false end
		RunService.Heartbeat:Wait()
	end
	return not skipped
end
local function say(text, pic)
	if text == spoken or not plop then return end
	spoken = text
	bubble.set(text, pic)
	lean.bubble.set(text, pic)
	plop.talk, lean.frog.talk = 0.9, 0.9
	Sound.play("frog", {volume = 0.8})
end
local function keyFor(s)
	local d = UIS.PreferredInput
	return d == Enum.PreferredInput.Touch and s.touch or d == Enum.PreferredInput.Gamepad and s.pad or s.key
end

---------------------------------------------------------------- arrows, only when you're stuck
local arrows, pointAt = {}, nil
for i = 1, 7 do
	local pair = {}
	for s = 1, 2 do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Arrow", true, false, false, false, false
		p.Material, p.Color, p.Size, p.CFrame = Enum.Material.Neon, Color3.fromRGB(255, 226, 110), V(0.45, 0.16, 1.7), C(0, 5000, 0)
		p.Parent = workspace
		pair[s] = p
	end
	arrows[i] = pair
end
local arrowsUp = false
local function drawArrows(now)
	local from = pointAt and me()
	if not from then
		if arrowsUp then for _, a in arrows do for _, p in a do p.CFrame = C(0, 5000, 0) end end arrowsUp = false end
		return
	end
	arrowsUp = true
	local wet = api.state() == "below" or api.inSea()
	local way = pointAt - from
	if not wet then way *= V(1, 0, 1) end
	local far = way.Magnitude
	for i, a in arrows do
		local d = 3 + (i - 1 + (now * 1.3) % 1) * 3.4
		if d > far - 1 or far < 4 then
			for _, p in a do p.CFrame = C(0, 5000, 0) end
		else
			local at = from + way.Unit * d
			if not wet then at = V(at.X, Puppet.ground(at, 5) + 0.35, at.Z) end
			local up = math.abs(way.Unit.Y) > 0.95 and V(1, 0, 0) or V(0, 1, 0)
			local cf = CFrame.lookAlong(at, way.Unit, up)
			a[1].CFrame = cf * C(-0.5, 0, 0.5) * A(0, math.rad(-40), 0)
			a[2].CFrame = cf * C(0.5, 0, 0.5) * A(0, math.rad(40), 0)
			local fade = math.clamp(math.min(d - 3, far - d) / 3, 0, 1)
			a[1].Transparency, a[2].Transparency = 1 - fade * 0.9, 1 - fade * 0.9
		end
	end
end

---------------------------------------------------------------- screen bits: progress, skip
local row = UI.make("Frame", {Name = "Progress", AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(7 * 52, 48), BackgroundTransparency = 1, Visible = false}, UI.root)
local function buildRow(list)
	row:ClearAllChildren()
	table.clear(ticks)
	stage = 0
	for i, kind in list do
		local f = UI.puddle(row, "Step" .. i, 42, UDim2.fromOffset((i - 0.5) * 52, 24), {AnchorPoint = Vector2.new(0.5, 0.5), Active = false})
		local grow = UI.make("UIScale", {}, f)
		local pic = Puppet.picture(f, kind, UDim2.fromOffset(36, 36), UDim2.fromOffset(3, 3))
		pic.ZIndex = 2
		local done = UI.ink(f, {Text = "✓", TextSize = 30, FontFace = UI.SIGN, TextColor3 = Color3.new(1, 1, 1), Visible = false, ZIndex = 4})
		ticks[i] = {frame = f, pic = pic, done = done, grow = grow}
	end
	row.Size, row.Visible = UDim2.fromOffset(#list * 52, 48), true
	row.Position = UDim2.new(0.5, 0, 0, -60)
	UI.tween(row, 0.5, {Position = UDim2.new(0.5, 0, 0, 14)}, Enum.EasingStyle.Back)
end
local function burst(t) -- a finished step pops like a drop hitting a puddle
	t.grow.Scale = 1.5
	UI.tween(t.grow, 0.6, {Scale = 1}, Enum.EasingStyle.Elastic)
	t.done.Rotation = -60
	UI.tween(t.done, 0.4, {Rotation = 0}, Enum.EasingStyle.Back)
	for k = 1, 2 do
		local ring = UI.make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = t.frame.Position, Size = UDim2.fromOffset(40, 40), BackgroundTransparency = 1, ZIndex = 0}, row)
		UI.round(ring)
		local line = UI.edge(ring, UI.WATER, 4)
		task.delay((k - 1) * 0.12, function()
			UI.tween(ring, 0.55, {Size = UDim2.fromOffset(84 + k * 16, 84 + k * 16)})
			UI.tween(line, 0.55, {Transparency = 1, Thickness = 1})
			task.delay(0.6, function() ring:Destroy() end)
		end)
	end
	for k = 1, 8 do
		local d = UI.drop(row, 9, t.frame.Position - UDim2.fromOffset(4, 4), k % 3 == 0 and UI.COIN or UI.WATER)
		local a = k / 8 * math.pi * 2
		d.frame.ZIndex = 5
		UI.tween(d.frame, 0.5, {Position = t.frame.Position + UDim2.fromOffset(math.cos(a) * 46 - 4, math.sin(a) * 36 + 10)})
		task.delay(0.42, function() d.frame:Destroy() end)
	end
end
local function mark(i) -- i is what you're doing now, everything before it is done
	for k, t in ticks do
		local done, now = k < i, k == i
		t.done.Visible, t.pic.Visible = done, not done
		t.pic.ImageTransparency = now and 0 or 0.35
		t.frame.BackgroundColor3, t.frame.BackgroundTransparency = done and UI.WATER or UI.MIST, now and 0 or done and 0 or 0.35
		t.frame.UIStroke.Color, t.frame.UIStroke.Thickness = now and UI.COIN or UI.INK, now and 5 or 2.5
		if done and k >= stage and stage > 0 then burst(t) end
		if now and k ~= stage then t.grow.Scale = 0.6 UI.tween(t.grow, 0.5, {Scale = 1.12}, Enum.EasingStyle.Back) elseif not done then t.grow.Scale = now and 1.12 or 1 end
	end
	stage = i
end
local function buildSkip()
	if skipButton then return end
	skipButton = UI.puddle(UI.gui, "Skip", 42, UDim2.new(1, -18, 0, 64), {AnchorPoint = Vector2.new(1, 0), Size = UDim2.fromOffset(96, 42), ZIndex = 30})
	UI.ink(skipButton, {Text = "Skip", FontFace = UI.SIGN, TextSize = 24, ZIndex = 31})
	skipButton.Activated:Connect(function() if G.active then skipped = true Sound.play("click") end end)
end

---------------------------------------------------------------- Plop on your screen: he hops in from the corner, talks, points, cheers, and hops off again
lean = {on = false, force = false}
do
	local f = UI.make("Frame", {Name = "Lean", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0), Size = UDim2.fromOffset(440, 400), BackgroundTransparency = 1, ZIndex = 12, Visible = false}, UI.root)
	lean.frame = f
	local floor = UI.box(f, {AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(150, 372), Size = UDim2.fromOffset(190, 34), BackgroundColor3 = UI.WATER, BackgroundTransparency = 0.35, ZIndex = 12}) -- his own little puddle
	UI.round(floor)
	local ring = UI.make("Frame", {AnchorPoint = Vector2.new(0.5, 0.5), Position = floor.Position, Size = UDim2.fromOffset(60, 12), BackgroundTransparency = 1, ZIndex = 13}, f)
	UI.round(ring)
	local line = UI.edge(ring, Color3.new(1, 1, 1), 3, 1)
	local view = UI.make("ViewportFrame", {Name = "Plop", Position = UDim2.fromOffset(-30, 60), Size = UDim2.fromOffset(360, 340), BackgroundTransparency = 1, Ambient = Color3.fromRGB(176, 182, 194), LightColor = Color3.new(1, 1, 1), LightDirection = V(-0.8, -1.6, 1.2), ZIndex = 14}, f)
	view.CurrentCamera = UI.make("Camera", {FieldOfView = 30, CFrame = CFrame.lookAt(V(0, 4.2, -14.6), V(0, 3, 0))}, view)
	local holder = UI.make("Frame", {Position = UDim2.fromOffset(110, -14), Size = UDim2.fromOffset(300, 100), BackgroundTransparency = 1, ZIndex = 16}, f)
	lean.bubble = Puppet.bubbleFrame(holder, UI, 260)
	lean.bubble.left(48)
	local frog = Puppet.new("Plop", V(0, 0, 0), 0.3, "hop", 1, view)
	lean.frog, lean.left = frog, 0
	local OFF = V(9, -7, 0)
	frog.pos = OFF
	local function ripple()
		ring.Size, line.Transparency = UDim2.fromOffset(60, 12), 0
		UI.tween(ring, 0.5, {Size = UDim2.fromOffset(210, 44)})
		UI.tween(line, 0.5, {Transparency = 1})
	end
	frog.onLand = function(p)
		if p.Y > -1 then
			ripple()
			Sound.play("pop", {pitch = 0.6, volume = 0.5})
			Sound.play("splash", {pitch = 1.8, volume = 0.16})
		end
	end
	function lean.show(on)
		if lean.on == on then return end
		lean.on = on
		if on then
			f.Visible = true
			frog.pos, frog.hop = OFF, {from = OFF, to = V(0, 0, 0), t = 0, dur = 0.62, high = 4.4}
			frog.gesture, lean.hello = "wave", 1.7
			floor.Size = UDim2.fromOffset(20, 6)
			UI.tween(floor, 0.5, {Size = UDim2.fromOffset(190, 34)}, Enum.EasingStyle.Back)
			holder.Position = UDim2.fromOffset(110, 40)
			UI.tween(holder, 0.5, {Position = UDim2.fromOffset(110, -14)}, Enum.EasingStyle.Back)
		else
			frog.hop = {from = frog.pos, to = OFF, t = 0, dur = 0.5, high = 3.4}
			lean.left = 0.5
			UI.tween(floor, 0.4, {Size = UDim2.fromOffset(0, 0)})
		end
		holder.Visible = on
	end
	local hopAt = 0
	function lean.update(dt, now)
		if not f.Visible then return end
		if not lean.on then
			lean.left -= dt
			if lean.left <= 0 then f.Visible = false return end
		else
			lean.hello = math.max(0, (lean.hello or 0) - dt)
			local g = plop and plop.gesture or "idle"
			if lean.hello <= 0 then frog.gesture = g end
			-- he looks at you while he talks, and turns to what he's pointing at
			local side = frog.gesture == "point" and 1.15 or 0.3 + 0.12 * math.sin(now * 0.7)
			frog.face = side
			frog.watch = frog.gesture == "point" and frog.talk <= 0 and V(-20, 4, -6) or V(-1.5, 3.4 + 0.3 * math.sin(now * 0.9), -16)
			if frog.gesture == "cheer" and now > hopAt and not frog.hop then hopAt = now + 0.75 frog:jump(2.2) end
		end
		frog:update(dt)
	end
end

local function arrive(at, swims)
	if not plop then
		plop = Puppet.new("Plop", at, 0, "hop")
		plop.onLand = function(p) if me() and (p - me()).Magnitude < 60 then Sound.play("pop", {pitch = 0.55, volume = 0.35}) end end
		bubble = Puppet.bubble(plop, UI, 3.4)
		local click = Instance.new("ClickDetector")
		click.MaxActivationDistance, click.Parent = 45, plop.root
		plop.root.CanQuery = true
		click.MouseClick:Connect(function()
			if G.active then say(pick(TICKLE), "frog") plop:jump(1.6) end
		end)
	end
	plop.pos, plop.swims, plop.vel, plop.goal, plop.hop = at, swims, Vector3.zero, nil, nil
	local d = me() and me() - at
	if d then plop.face = Puppet.facing(d) plop.yaw = plop.face end
end
local function leave()
	if plop then plop:destroy() bubble.gui:Destroy() end
	plop, bubble, spoken = nil, nil, nil
	lean.force = false
	lean.show(false)
end
local function cheer(time)
	plop.gesture = "cheer"
	plop:jump(2.6)
	say(pick(CHEER))
	Sound.tune({0, 4, 7, 12}, 0.07, 0.9)
	local ok = wait(time or 1)
	if plop then plop.gesture = "idle" end
	return ok
end

local function wave(t)
	if not plop then return end
	plop.gesture = "wave"
	task.delay(t, function() if plop and plop.gesture == "wave" then plop.gesture = "idle" end end)
end

-- one step. o: goal() where to go, done() when it's finished, tick(dt) extra behaviour, busy() true while you're clearly doing it
local function run(id, o)
	if skipped then return false end
	local s = STEP[id]
	say(s[1], s[2])
	if plop then plop.move = nil end
	G.hint = keyFor(s)
	local idle, stuck, nags, lost, patience, best, last = 0, 0, 0, 0, 6, nil, nil
	if id == "umbrella" then UI.pulse(true) end
	while true do
		local dt = RunService.Heartbeat:Wait()
		if skipped or o.done() then break end
		local at = me()
		if at and plop then
			G.hint = o.hint and o.hint(at) or keyFor(s)
			if o.tick then o.tick(dt, at) end
			local goal = o.goal and o.goal()
			if goal then
				local d = (goal - at).Magnitude
				if last and (last - at).Magnitude > 20 then best = nil end -- you just crossed into the other world
				last = at
				lost = best and d > best + 16 and lost + dt or 0
				if not best or d < best - 1.5 then best, idle, stuck = d, 0, 0
				elseif lost > 0.4 then
					best, lost = d, 0
					say(api.inSea() and api.state() == "street" and id ~= "down" and NOPE.sea or NOPE.far, s[2])
					wave(1.6)
				end
			end
			if o.busy and o.busy() then idle, stuck = 0, 0 end
			idle, stuck = idle + dt, stuck + dt
			if idle > patience then -- nag kindly: other words and a wave, less and less often
				nags += 1
				idle, patience = 0, math.min(patience * 1.5, 24)
				say(s.nag[(nags - 1) % #s.nag + 1], s[2])
				if not o.points then wave(1.8) end
			end
			pointAt = stuck > 9 and goal or nil
		end
	end
	pointAt, G.hint = nil, nil
	if id == "umbrella" then UI.pulse(false) end
	if plop then plop.gesture = "idle" end
	return not skipped
end

-- he goes ahead and waits for you
local function lead(to, gap)
	local called = false
	return function(_, at)
		plop.watch = at + V(0, 1.5, 0)
		local mine, yours = flat(plop.pos, to), flat(at, to)
		if mine > 1.6 and (flat(plop.pos, at) < (gap or 15) or mine > yours) then
			plop.goal, called = to, false
			if plop.gesture == "wave" then plop.gesture = "idle" end
		else
			plop.goal = nil
			if not plop.hop then
				plop:turn(at)
				if mine > 1.6 and not called then called = true wave(2) say(WAIT_UP, "frog") end
			end
		end
	end
end
local function beside(dist, side, up) -- a spot near you when swimming
	local cam = workspace.CurrentCamera.CFrame
	local look = (cam.LookVector * V(1, 0, 1)).Unit
	return me() + look * dist + cam.RightVector * side + V(0, up, 0)
end

---------------------------------------------------------------- first visit
local function story()
	local home = World.Home
	local pud
	for _, p in World.puddles do if p.isle == home and p.n == 1 then pud = p end end
	local rim = pud.up.Position

	local at = me()
	local cam = workspace.CurrentCamera.CFrame
	local look = (cam.LookVector * V(1, 0, 1)).Unit
	local spot = at + look * 9 + cam.RightVector * 3
	local from = at + look * 24 + cam.RightVector * 16
	arrive(V(from.X, Puppet.ground(from, 10), from.Z), false)
	lean.force = true
	say(HELLO[1], HELLO[2])
	if not wait(2) then return end
	lean.force = false
	if not wait(0.35) then return end
	Weather.crown(plop.pos + V(0, 0.4, 0), 0.7, 4)
	Sound.play("splash", {volume = 0.6, pitch = 1.3})
	plop:jump(3)
	plop.goal = spot
	for _ = 1, 40 do if flat(plop.pos, spot) < 2 or not wait(0.05) then break end end
	plop.goal = nil
	plop:turn(me())
	plop.gesture = "wave"
	if not wait(1) then return end
	plop.gesture = "idle"

	mark(1)
	api.noDive(true)
	if not run("umbrella", {done = api.held, tick = function(_, p) plop.watch = p plop:turn(p) end}) then return end
	if not cheer(0.9) then return end

	mark(2)
	api.noDive(false)
	local below = function() return api.state() == "below" end
	local side = (me() - rim) * V(1, 0, 1)
	local edge = rim + CFrame.Angles(0, math.rad(148), 0) * side.Unit * (pud.up:GetAttribute("Radius") + 2.8) -- far side, so you see him when you look at the puddle
	local go = lead(edge)
	if not run("follow", {goal = function() return rim end, tick = go, done = function() return below() or me() ~= nil and flat(me(), rim) < 13 end}) then return end

	local fish
	local function near() return fish.pos end
	while not api.tired() do
		if not below() then -- first time, or you popped back out
			mark(3)
			if plop.swims then arrive(V(edge.X, Puppet.ground(edge, 6), edge.Z), false) end
			if not run("jump", {goal = function() return rim end, points = true, done = below, tick = function(_, p)
				if flat(plop.pos, edge) > 2 then plop.goal = edge else plop.goal = nil plop:turn(rim) plop.gesture = "point" end
				plop.watch = p
			end}) then return end
			if not wait(0.6) then return end
		end
		if not (fish and fish.model.Parent) and below() then
			arrive(beside(9, -4, 1), true)
			fish = api.tameFish(beside(17, 7, 2.5)) -- off to the side, or your own head hides it
			if not cheer(0.8) then return end
		end
		mark(4)
		if not api.hooked() and not run("hook", {points = true, goal = near, done = function() return api.hooked() ~= nil or not below() end, tick = function(_, p)
			plop.goal = fish.pos + (p - fish.pos).Unit * 4 + V(0, 2.4, 0)
			plop:turn(fish.pos)
			plop.gesture, plop.watch = "point", fish.pos
		end}) then return end
		if not api.hooked() then continue end
		mark(5)
		local rest = false
		if not run("pull", {busy = function() return api.pulling() end, done = function() return api.tired() or not api.hooked() or not below() end, tick = function(_, p)
			plop.goal = beside(7, -7, 1) -- ahead of you and off to the side, so he never blocks the view
			plop.watch = fish.pos
			if api.grip() < 34 and api.pulling() and not rest then rest = true say(NOPE.rest, "pull")
			elseif api.grip() > 74 and rest then rest = false say(NOPE.again, "pull") end
		end}) then return end
	end
	if not cheer(0.7) then return end

	mark(6)
	local out = pud.down.Position
	if not run("up", {points = true, goal = function() return out end, done = function() return not below() end, tick = function(_, p)
		plop.goal = p:Lerp(out, 0.5) + V(-3, -2, 2)
		plop.watch = p
		plop.gesture = (plop.pos - out).Magnitude < 16 and "cheer" or "idle"
	end}) then return end

	-- back on land: the catch, then the boat
	if not wait(0.25) then return end
	local p = me()
	local by = p + V(-4, 0, 4)
	arrive(V(by.X, Puppet.ground(by, 6), by.Z), false)
	api.noDive(true)
	plop.gesture = "cheer"
	say(CAUGHT[1], CAUGHT[2])
	Sound.tune({0, 4, 7, 12, 16}, 0.08)
	if not wait(1.5) then return end
	mark(7)
	plop.gesture = "idle"
	api.gift(true)
	local pier = home.dock:GetAttribute("Stand")
	local perch = pier + ((pier - p) * V(1, 0, 1)).Unit * 5 -- he waits a little further on, so you don't stand in each other
	if not run("boat", {goal = function() return pier end, tick = lead(perch, 18), done = function() return api.riding() or me() ~= nil and flat(me(), pier) < 12 end}) then return end
	if not api.riding() and not run("hop", {points = true, goal = api.boatAt, done = api.riding, hint = function(q) return api.boatAt() and (api.boatAt() - q).Magnitude > 19 and "Walk up to your boat" end, tick = function(_, q)
		if flat(plop.pos, perch) > 2.5 then plop.goal = perch else plop.goal = nil end
		if api.boatAt() then plop:turn(api.boatAt()) end
		plop.gesture, plop.watch = "point", q
	end}) then return end
	mark(8)
	api.coins(GIFT)
	Sound.tune({0, 4, 7, 12, 16, 19}, 0.08)
	plop.gesture = "point"
	say(TOWN[1], TOWN[2])
	if not wait(2.8) then return true end
	plop.gesture = "wave"
	say(BYE[1], BYE[2])
	wait(1.7)
	return true
end

---------------------------------------------------------------- second visit: diving in the sea
local function lesson()
	local at = me()
	arrive(V(at.X, 0, at.Z) + V(6, -3, 0), true)
	Sound.play("splash")
	Weather.crown(V(plop.pos.X, 0.3, plop.pos.Z), 0.8, 5)
	say(BACK[1], BACK[2])
	if not wait(1.6) then return end
	-- a chest close by, so there's always something to find
	local chest
	for k = 1, 40 do
		local a, d = rng:NextNumber(0, 6.28), 12 + k * 0.8
		local f = World.floor(at.X + math.cos(a) * d, at.Z + math.sin(a) * d)
		if f and f.Y < -14 and f.Y > -64 then chest = World.bury(f.X, f.Z, 25) if chest then break end end
	end
	if not chest then return true end
	mark(1)
	local function gone() return not me() or flat(me(), chest.at) > 190 end
	local function stay(_, p) plop.goal = V(p.X, -2.6, p.Z) + V(7, 0, 3) plop.watch = p plop:turn(p) end
	if api.riding() and not run("out", {done = function() return not api.riding() or gone() end, tick = stay}) or gone() then return end
	mark(2)
	if not run("down", {goal = function() return chest.at end, done = function() return gone() or me().Y < math.max(-12, chest.at.Y + 14) end, tick = function(_, p)
		plop.goal = p:Lerp(chest.at, 0.4) + V(0, 1, 3)
		plop.watch = p
		if (plop.pos - p).Magnitude < 9 and plop.gesture == "idle" then plop.gesture = "point" end
	end}) or gone() then return end
	mark(3)
	if not run("chest", {points = true, goal = function() return chest.at end, done = function() return gone() or chest.open end, tick = function(_, p)
		plop.goal = chest.at + V(3.5, 1.6, 2)
		if (plop.pos - chest.at).Magnitude < 6 then plop:turn(chest.at) plop.gesture = "point" end
		plop.watch = p
	end}) or gone() then return end
	if not cheer(0.9) then return end
	mark(4)
	if not run("air", {done = function() return gone() or not api.under() end, goal = function() return V(me().X, 0, me().Z) end, tick = function(_, p)
		plop.goal = V(p.X + 4, math.min(p.Y + 7, -2.6), p.Z + 3)
		plop.watch = p
	end}) then return end
	mark(5)
	say(BYE2[1], BYE2[2])
	plop.gesture = "wave"
	wait(1.8)
	return true
end

---------------------------------------------------------------- start, finish
local function begin(list, what)
	if G.active then return end
	G.active, skipped, spoken = true, false, nil
	buildRow(list)
	buildSkip()
	skipButton.Visible = true
	api.calm(true)
	api.noShops(true)
	task.spawn(function()
		local ok, r = pcall(what)
		if not ok then warn("Tutorial stopped: " .. tostring(r)) end
		if plop and me() and (plop.pos - me()).Magnitude < 80 and not lean.on then
			Sound.play("splash", {volume = 0.7})
			Weather.crown(plop.pos + V(0, 0.5, 0), 0.7, 4)
		end
		leave()
		pointAt, G.hint = nil, nil
		row.Visible, skipButton.Visible = false, false
		UI.pulse(false)
		api.noDive(false)
		api.noShops(false)
		G.active = false
		api.calm(false)
		G.over(what == story and ok and r == true)
	end)
end
function G.over(finished)
	if not G.finished then
		G.finished = true
		UI.focus(false)
		if not finished then -- skipping must not hurt: same boat, same coins
			api.gift(false)
			api.coins(GIFT)
			UI.shout("You got a boat and " .. GIFT .. " coins!")
		end
	end
end
function G.start(a)
	api = a
	UI.focus(true)
	begin(ORDER, story)
end
function G.none(a) -- no tutorial: just hand over the gift
	api = a
	G.over(false)
end
function G.again(a, dived) -- you know all this already: no tutorial, no second gift
	api, G.finished, G.taught = a, true, dived == true
	UI.focus(false)
end
function G.dive()
	if G.active or G.taught or not G.finished then return end
	G.taught = true
	begin({"boat", "down", "chest", "air"}, lesson)
end
function G.bonk() if G.active and plop then say(pick(BONK), "frog") end end
function G.jumped() if G.active and plop and not plop.swims and me() and flat(plop.pos, me()) < 26 then plop:jump() end end
function G.update(dt, now)
	drawArrows(now)
	lean.update(dt, now)
	if not plop then return end
	local inside = (lean.force or UI.anyOpen() ~= nil or api.riding()) and true or false
	lean.show(inside)
	if plop.model.Parent == nil and not inside or plop.model.Parent ~= nil and inside then plop:show(not inside) end
	bubble.gui.Enabled = not inside
	if not inside then plop:update(dt) end
end
if UI.gui:FindFirstChild("Curtain") then -- behind the loading screen everybody already stands in place, so their shapes are ready when it lifts
	buildRow(ORDER)
	lean.frame.Visible, lean.left, lean.frog.pos = true, 99, V(0, 0, 0)
	lean.frog:update(0.01)
end
function G.ready() lean.frame.Visible, row.Visible = false, false end
return G
