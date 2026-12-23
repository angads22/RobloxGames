-- Port Mizzle comes alive: people who walk around and chat, the clock that shows when the rain stops, the bell, the waterfall.
-- Everything here is in the town's own coordinates: x points towards home, y is up.
local Town = {}
local V, C, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local function get(n) return require(script.Parent:WaitForChild(n)) end
local Puppet, UI, Sound, World, Weather = get("PuddlePuppet"), get("PuddleUI"), get("PuddleSound"), get("PuddleWorld"), get("PuddleWeather")
local kit = game:GetService("ReplicatedStorage"):WaitForChild("LowPolyKit")
local rng = Random.new()
local isle = World.Town
local T = isle and isle.folder:GetAttribute("Frame") or C()

---------------------------------------------------------------- who lives here
-- at = where they stand (look = what they face), or route = where they walk. say = 1 to 5 words each. note = how high their voice is
local SQUARE = V(80, 5, 15) -- the big puddle
local PEOPLE = {
	{kit = "Brolly", at = V(58, 6.7, 33.4), look = V(58, 6, 0), note = -5, pic = "umbrella", say = {"Umbrellas! Best in town!", "Bigger brolly, deeper dives!", "Fell in the sea? OPEN it!"}},
	{kit = "Crumb", at = V(58, 6.7, -40.2), look = V(58, 6, 0), note = -9, say = {"Fresh bread! Slightly damp!", "Rain's good for crusts!", "Try the soggy buns!"}},
	{kit = "Scales", at = V(90, 6.7, -40.2), look = V(90, 6, 0), note = 1, pic = "fish", say = {"Pennyfins swim right below!", "Stormrays pay the best!", "Trenchlight! In the BLUE HOLES!"}},
	{kit = "Captain", at = V(145.5, 3.65, -2.6), look = V(152, 4, 16), note = -7, pic = "boat", say = {"Need a boat? Ask here!", "Never trust the sea!", "Sail safe, friend!"}},
	{kit = "Tock", at = V(-86.5, 28.4, 7.4), look = V(-60, 20, 0), note = -2, say = {"Blue means rain!", "Bell rings? Get OUT!", "Yellow means sunshine!"}},
	{kit = "Hazel", route = {V(107.5, 5, -84), V(107.5, 5, -40), V(107.5, 5, -6), V(107.5, 5, 20)}, brolly = "teal", note = 4, speed = 5.5, say = {"Lovely weather! So wet!", "Never look in a barrel!", "All water goes SOMEWHERE!"}},
	{kit = "Posty", route = {V(13.6, 17, 24), V(13.6, 17, 3), V(19, 17, 0), V(43, 5, 0), V(56, 5, 1), V(95, 5, 1.5), V(95, 5, -30)}, brolly = "yellow", note = -4, speed = 7, say = {"Soggy letters! Coming through!", "Post! Only a bit wet!", "Rain, hail or puddle!"}},
	{kit = "Pip", ring = 0, size = 0.72, note = 12, pic = "splash", say = {"Splash! Splash! SPLASH!", "There's a town DOWN there!", "Watch me jump!"}},
	{kit = "Dab", ring = 2.6, size = 0.68, note = 9, pic = "splash", say = {"Quack! I mean... hi!", "Last one in!", "Wait for me!"}},
}
local HAND = C(1.04, 1.05, 0) * A(rad(-72), 0, 0) -- keeps an umbrella upright in a raised hand
local REPLY = { -- what they say when you do one of your moves next to them (see PuddleMoves)
	Wave = {"Hello, hello!", "Hi there!", "Lovely to see you!"}, Cheer = {"Hooray!", "What are we cheering for?"}, Dance = {"I know this one!", "Nice moves!", "Everybody dance!"},
	Robot = {"Beep boop!", "Is it... a machine?"}, Flip = {"WOW! Do it again!", "How do you DO that?"}, Twirl = {"Very elegant!", "Mind my hat!"},
	Sit = {"Long day, huh?", "Mind the wet bench!"}, Nap = {"Shhh! Sleeping!", "Right here? Really?"}, Flop = {"Is that a FISH?", "Quick! Get some water!"},
}

local shown, bubble, talker, talkUntil, nextTalk = false, nil, nil, 0, 0
local function wake()
	shown = true
	for _, p in PEOPLE do
		if not p.who then
			local start = p.at or p.route and p.route[1] or SQUARE + V(math.cos(p.ring) * 11.8, 0.6, math.sin(p.ring) * 11.8)
			p.who = Puppet.new("Folk_" .. p.kit, T * start, 0, p.ring and "hop" or "walk", p.size)
			local w = p.who
			w.speed = p.speed or 6
			if p.look then w:turn(T * p.look) w.yaw = w.face end
			p.step, p.dir, p.wait, p.line, p.quiet = 1, 1, rng:NextNumber(0, 3), 0, 0
			if p.brolly then
				local u = kit["Hand_" .. p.brolly]:Clone()
				u.Anchored = true
				w.extra, w.extraAt, p.cover = nil, HAND * C(u:GetAttribute("Mid")), u
			end
			if p.ring then
				w.onLand = function(at)
					if p.wet and p.near and p.near < 70 then
						Weather.crown(at + V(0, 0.15, 0), 0.22, 1.6)
						if p.near < 34 then Sound.play("splash", {volume = 0.16, pitch = 1.7}) end
					end
				end
			end
		else
			p.who:show(true)
		end
	end
	if not bubble then
		bubble = Puppet.bubble(PEOPLE[1].who, UI, 3.6)
		bubble.gui.Name = "TownSays"
		bubble.gui.Enabled = false
	end
end
local function sleep()
	shown, talker = false, nil
	for _, p in PEOPLE do if p.who then p.who:show(false) end end
	if bubble then bubble.gui.Enabled = false end
end
local function hush() talker = nil bubble.gui.Enabled = false end
local function chat(p, now, raining, words)
	if not words then p.line = p.line % #p.say + 1 end
	talker, talkUntil, p.quiet = p, now + 3.4, now + 9
	bubble.gui.Adornee = p.who.root
	bubble.gui.StudsOffsetWorldSpace = V(0, (p.cover and raining and 5.4 or 3.7) * (p.size or 1), 0)
	bubble.gui.Enabled = true
	bubble.set(words or p.say[p.line], not words and p.pic or nil)
	p.who.talk = 0.9
	if not p.who.holding then p.who.gesture = "wave" task.delay(1.5, function() if p.who.gesture == "wave" then p.who.gesture = "idle" end end) end
	local n = p.note
	Sound.tune({n, n + 3, n + 1, n + 5}, 0.075, 0.45) -- everyone has their own little voice
end

local CLOSE = 26 -- from here they see what you're doing
local function react(move, now, raining)
	local best
	for _, p in PEOPLE do
		if p.near and p.near < CLOSE then
			if not best or p.near < best.near then best = p end
			local w, g = p.who, move == "Wave" and "wave" or (move == "Cheer" or move == "Flip") and "cheer" or nil
			if g and not w.holding then
				task.delay(rng:NextNumber(0.2, 0.6), function()
					w.gesture = g
					task.wait(1.9)
					if w.gesture == g then w.gesture = "idle" end
				end)
			end
		end
	end
	if best then
		chat(best, now, raining, REPLY[move][rng:NextInteger(1, #REPLY[move])])
		nextTalk = now + 5
	end
end
local function walk(p, dt)
	local w = p.who
	p.wait -= dt
	if p.wait > 0 then w.goal = nil return end
	if p.ring then
		p.ring += 0.5
		w.goal = T * (SQUARE + V(math.cos(p.ring) * 11.8, 0, math.sin(p.ring) * 11.8))
		p.wait = 0.55
		return
	end
	local to = T * p.route[p.step]
	w.goal = to
	if ((to - w.pos) * V(1, 0, 1)).Magnitude < 1.2 then
		if p.step == #p.route then p.dir = -1 elseif p.step == 1 then p.dir = 1 end
		if p.step == 1 or p.step == #p.route or rng:NextNumber() < 0.25 then p.wait = rng:NextNumber(1.5, 4) end
		p.step += p.dir
	end
end

---------------------------------------------------------------- the rain clock, the bell, the waterfall
local hands, bells, falls = {}, {}, {}
if isle then
	for _, d in isle.top:WaitForChild("Props"):GetChildren() do
		if d.Name == "ClockHand" then
			local h = d:GetAttribute("Hub")
			table.insert(hands, {p = d, hub = h, rel = h:ToObjectSpace(d.CFrame)})
		elseif d.Name == "Bell" then
			table.insert(bells, {p = d, cf = d.CFrame})
		end
	end
	if #bells > 0 then
		local at = C(bells[1].cf.Position + V(0, 3.4, 0)) * T.Rotation
		for _, b in bells do b.at, b.rel = at, at:ToObjectSpace(b.cf) end
	end
	local folder = Instance.new("Folder")
	folder.Name, folder.Parent = "TownWater", workspace
	for i = 1, 9 do
		local s = Instance.new("Part")
		s.Anchored, s.CanCollide, s.CanQuery, s.CanTouch, s.CastShadow = true, false, false, false, false
		s.Material, s.Color, s.Transparency = Enum.Material.SmoothPlastic, Color3.fromRGB(238, 250, 255), 0.25
		s.Size, s.CFrame, s.Parent = V(0.3, rng:NextNumber(1.6, 3.4), rng:NextNumber(0.4, 1)), C(0, 5000, 0), folder
		falls[i] = {p = s, z = 48.4 + i * 0.58, t = rng:NextNumber(), v = rng:NextNumber(0.9, 1.3)}
	end
end
local angle, rang, ringing = 0, true, 99
local seen -- the move you were doing a moment ago
local TAU = math.pi * 2

-- sky = {rain, storm, dry, gap, out = you're above water, move = what you're doing, busy = don't talk to me now}
function Town.update(dt, now, pos, sky)
	if not isle then return end
	local away = isle.away or 999
	local raining = sky.rain > 0
	if shown and away > 190 then sleep() elseif not shown and away < 150 then wake() end

	-- the clock: the hand goes once around per storm, the yellow part is the dry break
	local want = raining and (1 - sky.rain / sky.storm) * 11 / 12 or 11 / 12 + (1 - sky.dry / sky.gap) / 12
	angle += ((want - angle + 0.5) % 1 - 0.5) * math.min(1, dt * 3)
	if away < 420 then for _, h in hands do h.p.CFrame = h.hub * A(0, 0, angle * TAU) * h.rel end end
	if raining and sky.rain > 12 then rang = false
	elseif raining and sky.rain <= 10 and not rang then -- ten seconds left: everyone out
		rang, ringing = true, 0
		if away < 260 then for k = 0, 2 do task.delay(k * 1.05, Sound.play, "bell", {volume = 0.75 * math.clamp(1 - away / 300, 0.2, 1), pitch = 0.9}) end end
	end
	if ringing < 6 then
		ringing += dt
		local swing = math.sin(ringing * 5.6) * 0.5 * math.max(0, 1 - ringing / 6)
		for _, b in bells do b.p.CFrame = b.at * A(0, 0, swing) * b.rel end
	end
	if away < 110 then
		for _, f in falls do
			f.t = (f.t + dt * f.v) % 1
			f.p.CFrame = T * C(20.9 + f.t * 0.5, 12.2 - 12.4 * f.t ^ 1.5, f.z)
		end
	end
	if sky.move ~= seen then
		seen = sky.move
		if shown and seen and REPLY[seen] and sky.out and not sky.busy then react(seen, now, raining) end
	end
	if not shown then return end

	local best, bestD
	local party = (seen == "Dance" or seen == "Robot") and sky.out and not sky.busy
	for _, p in PEOPLE do
		local w = p.who
		local d = (w.pos - pos).Magnitude
		p.near, p.wet = d, raining
		if p.cover then
			w.holding = raining
			w.extra = raining and p.cover or nil
			if p.cover.Parent ~= (raining and w.model or nil) then p.cover.Parent = raining and w.model or nil end
		end
		local reach = p.at and 15 or 11
		if party and d < CLOSE and not w.hop then -- they join in
			w.goal, w.watch = nil, pos + V(0, 1.5, 0)
			w:turn(pos)
			if not w.move then w:act("dance") end
		elseif d < reach and not (sky.busy or not sky.out) then
			if not bestD or d < bestD then best, bestD = p, d end
			w.watch = pos + V(0, 1.5, 0)
			if p.route and talker == p then w.goal = nil w:turn(pos) else if p.route or p.ring then walk(p, dt) else w:turn(pos) end end
		else
			w.watch = nil
			if p.at then w:turn(T * p.look) else walk(p, dt) end
		end
		w:update(dt)
	end
	if talker and (now > talkUntil or talker.near > 24 or sky.busy or not sky.out) then hush() end
	if not talker and best and now > nextTalk and now > best.quiet then
		nextTalk = now + 1.2
		chat(best, now, raining)
	end
end
return Town
