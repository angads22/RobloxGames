-- the screen part of the stand-in: UDim2, signals, a virtual clock, tweens and gui defaults
local unpack = table.unpack
local UM, DM, V2M = {}, {}, {}
UDim = {new = function(s, o) return setmetatable({Scale = s or 0, Offset = o or 0}, DM) end}
DM.__index = DM
UDim2 = {}
UDim2.new = function(a, b, c, d) if type(a) == "table" then return setmetatable({X = a, Y = b}, UM) end return setmetatable({X = UDim.new(a, b), Y = UDim.new(c, d)}, UM) end
UDim2.fromScale = function(x, y) return UDim2.new(x, 0, y, 0) end
UDim2.fromOffset = function(x, y) return UDim2.new(0, x, 0, y) end
UM.__index = function(s, k) if k == "Width" then return s.X elseif k == "Height" then return s.Y end return UM[k] end
UM.__add = function(a, b) return UDim2.new(a.X.Scale + b.X.Scale, a.X.Offset + b.X.Offset, a.Y.Scale + b.Y.Scale, a.Y.Offset + b.Y.Offset) end
UM.__sub = function(a, b) return UDim2.new(a.X.Scale - b.X.Scale, a.X.Offset - b.X.Offset, a.Y.Scale - b.Y.Scale, a.Y.Offset - b.Y.Offset) end
UM.__eq = function(a, b) return a.X.Scale == b.X.Scale and a.X.Offset == b.X.Offset and a.Y.Scale == b.Y.Scale and a.Y.Offset == b.Y.Offset end
UM.Lerp = function(a, b, t) local function l(p, q) return p + (q - p) * t end return UDim2.new(l(a.X.Scale, b.X.Scale), l(a.X.Offset, b.X.Offset), l(a.Y.Scale, b.Y.Scale), l(a.Y.Offset, b.Y.Offset)) end
Vector2 = {new = function(x, y) return setmetatable({X = x or 0, Y = y or 0}, V2M) end}
V2M.__index = function(s, k) if k == "Magnitude" then return math.sqrt(s.X ^ 2 + s.Y ^ 2) elseif k == "Unit" then local m = s.Magnitude return Vector2.new(s.X / m, s.Y / m) end return V2M[k] end
V2M.Dot = function(a, b) return a.X * b.X + a.Y * b.Y end
V2M.__add = function(a, b) return Vector2.new(a.X + b.X, a.Y + b.Y) end
V2M.__sub = function(a, b) return Vector2.new(a.X - b.X, a.Y - b.Y) end
V2M.__mul = function(a, b) if type(b) == "number" then return Vector2.new(a.X * b, a.Y * b) elseif type(a) == "number" then return Vector2.new(a * b.X, a * b.Y) end return Vector2.new(a.X * b.X, a.Y * b.Y) end
V2M.__div = function(a, b) return Vector2.new(a.X / b, a.Y / b) end
V2M.Lerp = function(a, b, t) return Vector2.new(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t) end
Vector2.zero, Vector2.one = Vector2.new(0, 0), Vector2.new(1, 1)
local typeof0 = typeof
function typeof(x) local m = getmetatable(x) return m == UM and "UDim2" or m == DM and "UDim" or m == V2M and "Vector2" or typeof0(x) end
NumberSequence = {new = function(a, b) return {a, b} end}
NumberSequenceKeypoint = {new = function(...) return {...} end}
NumberRange = {new = function(a, b) return {Min = a, Max = b or a} end}
ColorSequence = {new = function(a, b) return {a, b} end}
Font = {new = function(f, w) return {Family = f, Weight = w} end}
Rect = {new = function(...) return {...} end}
Ray = {new = function(o, d) return {Origin = o, Direction = d} end}
Region3 = {new = function(...) return {...} end}

-- signals
local SM = {}
SM.__index = SM
function SIGNAL() return setmetatable({list = {}}, SM) end
local function go(co, ...) local ok, e = coroutine.resume(co, ...) if not ok then ERRORS[#ERRORS + 1] = debug.traceback(co, tostring(e)) end end
ERRORS = {}
local function call(f, ...) if type(f) == "thread" then go(f, ...) return f end local co = coroutine.create(f) go(co, ...) return co end
function SM.Connect(s, f) local c = {f = f, Connected = true} function c.Disconnect() c.Connected = false for i, q in ipairs(s.list) do if q == c then table.remove(s.list, i) break end end end s.list[#s.list + 1] = c return c end
function SM.Once(s, f) local c c = s:Connect(function(...) c:Disconnect() f(...) end) return c end
function SM.Wait(s) if not coroutine.isyieldable() then return end local co = coroutine.running() local c c = s:Connect(function(...) c:Disconnect() go(co, ...) end) return coroutine.yield() end
function SM.Fire(s, ...) for _, c in ipairs({unpack(s.list)}) do if c.Connected then call(c.f, ...) end end end

-- the clock
local now, timers, tweens = 0, {}, {}
os.clock = function() return now end
time, tick = os.clock, os.clock
task = {}
function task.wait(t) if not coroutine.isyieldable() then return t or 0 end local co = coroutine.running() timers[#timers + 1] = {at = now + (t or 0), co = co, from = now} return coroutine.yield() end
function task.spawn(f, ...) return call(f, ...) end
function task.defer(f, ...) return call(f, ...) end
function task.delay(t, f, ...) local a = {...} local e = {at = now + (t or 0), f = function() f(unpack(a)) end} timers[#timers + 1] = e return e end
function task.cancel(e) for i, q in ipairs(timers) do if q == e or q.co == e then table.remove(timers, i) break end end end
wait, spawn, delay = task.wait, task.spawn, task.delay

-- easing
local E = {}
function E.Linear(t) return t end
function E.Quad(t) return t * t end function E.Cubic(t) return t ^ 3 end function E.Quart(t) return t ^ 4 end function E.Quint(t) return t ^ 5 end
function E.Sine(t) return 1 - math.cos(t * math.pi / 2) end
function E.Exponential(t) return t == 0 and 0 or 2 ^ (10 * t - 10) end
function E.Circular(t) return 1 - math.sqrt(1 - t * t) end
function E.Back(t) return 2.70158 * t ^ 3 - 1.70158 * t * t end
function E.Elastic(t) return t == 0 and 0 or t == 1 and 1 or -2 ^ (10 * t - 10) * math.sin((t * 10 - 10.75) * 2 * math.pi / 3) end
function E.Bounce(t) t = 1 - t local n, d = 7.5625, 2.75 local r if t < 1 / d then r = n * t * t elseif t < 2 / d then t = t - 1.5 / d r = n * t * t + 0.75 elseif t < 2.5 / d then t = t - 2.25 / d r = n * t * t + 0.9375 else t = t - 2.625 / d r = n * t * t + 0.984375 end return 1 - r end
local function ease(style, dir, t)
	local f = E[style] or E.Quad
	if dir == "In" then return f(t) elseif dir == "Out" then return 1 - f(1 - t) end
	return t < 0.5 and f(t * 2) / 2 or 1 - f(2 - t * 2) / 2
end
TweenInfo = {new = function(t, s, d, n, r, w) return {Time = t or 1, Style = s and s.Name or "Quad", Dir = d and d.Name or "Out", Count = n or 0, Rev = r, Delay = w or 0} end}
local function lerp(a, b, t) if type(a) == "number" then return a + (b - a) * t end return a:Lerp(b, t) end

-- gui defaults
local rgb = Color3.fromRGB
local OBJ = function() return {Size = UDim2.new(), Position = UDim2.new(), AnchorPoint = Vector2.new(), BackgroundColor3 = rgb(163, 162, 165), BackgroundTransparency = 0, BorderSizePixel = 1, Visible = true, ZIndex = 1, Rotation = 0, ClipsDescendants = false, LayoutOrder = 0, Active = false, Selectable = false, AutoButtonColor = true} end
local TXT = {Text = "Label", TextSize = 14, TextColor3 = rgb(27, 42, 53), TextTransparency = 0, TextStrokeTransparency = 1, TextWrapped = false, TextScaled = false, MaxVisibleGraphemes = -1, RichText = false}
local IMG = {Ambient = rgb(200, 200, 200), LightColor = rgb(140, 140, 140), LightDirection = Vector3.new(-1, -1, -1), ImageTransparency = 0, ImageColor3 = Color3.new(1, 1, 1)}
local GUI = {Frame = {}, TextLabel = TXT, TextButton = TXT, TextBox = TXT, ImageLabel = IMG, ImageButton = IMG, ViewportFrame = IMG, ScrollingFrame = {}, CanvasGroup = {GroupTransparency = 0}, BillboardGui = {Enabled = true}, SurfaceGui = {Enabled = true}, ScreenGui = {Enabled = true}}
local MORE = {UIScale = {Scale = 1}, UIStroke = {Thickness = 1, Color = Color3.new(), Transparency = 0, Enabled = true}, UICorner = {CornerRadius = UDim.new(0, 8)}, UIGradient = {Rotation = 0, Enabled = true}, Sound = {Volume = 0.5, PlaybackSpeed = 1, IsPlaying = false, TimePosition = 0, Looped = false, TimeLength = 1, IsLoaded = true}, Camera = {FieldOfView = 70, CFrame = CFrame.new()}, PointLight = {Brightness = 1, Range = 8, Enabled = true}, ProximityPrompt = {ActionText = "Interact", ObjectText = "", HoldDuration = 0, Enabled = true, MaxActivationDistance = 10, UIOffset = Vector2.new()}, ParticleEmitter = {Enabled = true, Rate = 20}, Attachment = {}, Humanoid = {Health = 100, MaxHealth = 100, WalkSpeed = 16, JumpPower = 50, JumpHeight = 7.2, HipHeight = 2, PlatformStand = false, AutoRotate = true, Sit = false, SeatPart = false, MoveDirection = Vector3.zero, Jump = false}}
local old = Instance.new
Instance.new = function(class, parent)
	local i = old(class)
	local p = i._p
	if GUI[class] then for k, v in pairs(OBJ()) do p[k] = v end for k, v in pairs(GUI[class]) do p[k] = v end end
	if MORE[class] then for k, v in pairs(MORE[class]) do p[k] = v end end
	if parent then i.Parent = parent end
	return i
end
MORE.LinearVelocity = {Enabled = true, VectorVelocity = Vector3.zero, MaxForce = 0}
MORE.AlignOrientation = {Enabled = true, CFrame = CFrame.new(), Responsiveness = 10, MaxTorque = 0}
MORE.Highlight = {Enabled = true}
MORE.Beam = {Enabled = true, Width0 = 1, Width1 = 1}
MORE.Attachment = {CFrame = CFrame.new(), Position = Vector3.zero, WorldPosition = Vector3.zero}
MORE.InputAction = {Enabled = true}
MORE.ClickDetector = {MaxActivationDistance = 32}
function MORE_DEFAULTS() end
local EVENTS = {}
for w in ("TouchPinch Activated InputBegan InputEnded InputChanged MouseEnter MouseLeave MouseButton1Click MouseButton1Down MouseButton1Up Changed ChildAdded ChildRemoved DescendantAdded DescendantRemoving AncestryChanged Destroying Triggered PromptShown PromptHidden PromptButtonHoldBegan PromptButtonHoldEnded Ended Loaded MouseClick Touched TouchEnded CharacterAdded CharacterRemoving PlayerAdded PlayerRemoving RenderStepped Heartbeat Stepped PreRender PreAnimation PreSimulation PostSimulation StateChanged Died Seated Jumping FreeFalling Running Swimming OnClientEvent OnServerEvent Event JumpRequest LastInputTypeChanged TouchTap TouchTapInWorld WindowFocused WindowFocusReleased Stopped KeyframeReached DescendantRemoved GamepadConnected Pressed Released PromptTriggered Loaded"):gmatch("%S+") do EVENTS[w] = true end
local IMT = getmetatable(old("Folder"))
local idx, nidx = IMT.__index, IMT.__newindex
IMT.__index = function(s, k)
	if EVENTS[k] then local e = rawget(s, "_ev") if not e then e = {} rawset(s, "_ev", e) end if not e[k] then e[k] = SIGNAL() end return e[k] end
	if k == "AbsoluteSize" then return Vector2.new(100, 100) elseif k == "AbsolutePosition" then return Vector2.new(0, 0) end
	return idx(s, k)
end
IMT.__newindex = function(s, k, v)
	local before = s._p[k]
	nidx(s, k, v)
	local ps = rawget(s, "_ps")
	if ps and ps[k] and before ~= v then ps[k]:Fire() end
end
local F = {}
function F.GetPropertyChangedSignal(s, k) local ps = rawget(s, "_ps") if not ps then ps = {} rawset(s, "_ps", ps) end if not ps[k] then ps[k] = SIGNAL() end return ps[k] end
function F.GetAttributeChangedSignal(s, k) return F.GetPropertyChangedSignal(s, "@" .. k) end
-- tags. Like Roblox: whoever listens hears it when something gets one, and when it's gone
local tags, destroy, clone = {}, old("Folder").Destroy, old("Folder").Clone
local function tag(n) if not tags[n] then tags[n] = {on = {}, added = SIGNAL(), removed = SIGNAL()} end return tags[n] end
function F.AddTag(s, n) local t = tag(n) if not t.on[s] then t.on[s] = true t.added:Fire(s) end end
function F.HasTag(s, n) return tag(n).on[s] == true end
function F.GetTagged(_, n) local r = {} for s in pairs(tag(n).on) do r[#r + 1] = s end return r end
function F.GetInstanceAddedSignal(_, n) return tag(n).added end
function F.GetInstanceRemovedSignal(_, n) return tag(n).removed end
function F.Clone(s) local c = clone(s) for n, t in pairs(tags) do if t.on[s] then c:AddTag(n) end end return c end -- a copy has them too
function F.Destroy(s) destroy(s) for _, t in pairs(tags) do if t.on[s] then t.on[s] = nil t.removed:Fire(s) end end end
function F.GetServerTimeNow() return 1766400000 + os.clock() end
METHODS(F)

-- services
local TS = game:GetService("TweenService")
rawset(TS, "_m", {Create = function(_, i, info, goal)
	local tw = {i = i, info = info, goal = goal, Completed = SIGNAL()}
	function tw.Play() for k in pairs(goal) do assert(i[k] ~= nil, "tween: " .. i.Name .. " (" .. i.ClassName .. ") has no " .. k) for _, o in ipairs(tweens) do if o.i == i and o.goal[k] ~= nil and o ~= tw then o.skip = o.skip or {} o.skip[k] = true end end end tw.t, tw.from, tw.skip, tw.on = -info.Delay, nil, nil, true for n, o in ipairs(tweens) do if o == tw then table.remove(tweens, n) break end end tweens[#tweens + 1] = tw end
	function tw.Cancel() tw.on = false for n, o in ipairs(tweens) do if o == tw then table.remove(tweens, n) break end end end
	tw.Pause = tw.Cancel
	return tw
end})
RUN = game:GetService("RunService")
rawset(RUN, "_m", {IsClient = function() return true end, IsStudio = function() return true end, IsServer = function() return false end, IsRunning = function() return true end, BindToRenderStep = function(_, n, _, f) BOUND = BOUND or {} BOUND[n] = f end, UnbindFromRenderStep = function(_, n) if BOUND then BOUND[n] = nil end end})
function STEP(total, dt)
	dt = dt or 1 / 60
	local stop = now + total
	while now < stop - 1e-9 do
		now = now + dt
		local due = {}
		for i = #timers, 1, -1 do if timers[i].at <= now then table.insert(due, 1, table.remove(timers, i)) end end
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, e in ipairs(due) do if e.co then go(e.co, now - e.from) else call(e.f) end end
		for i = #tweens, 1, -1 do
			local t = tweens[i]
			t.t = t.t + dt
			if t.t >= 0 then
				if not t.from then t.from = {} for k in pairs(t.goal) do t.from[k] = t.i[k] end end
				local n = t.t / math.max(t.info.Time, 1e-6)
				local lap = math.floor(n)
				local done = t.info.Count >= 0 and n >= (t.info.Count + 1) * (t.info.Rev and 2 or 1)
				local k = done and 1 or n - lap
				if t.info.Rev then k = done and 0 or lap % 2 == 1 and 1 - k or k end
				local e = ease(t.info.Style, t.info.Dir, k)
				for prop, goal in pairs(t.goal) do if not (t.skip and t.skip[prop]) then t.i[prop] = lerp(t.from[prop], goal, e) end end
				if done then table.remove(tweens, i) t.on = false t.Completed:Fire() end
			end
		end
		RUN.PreRender:Fire(dt)
		RUN.RenderStepped:Fire(dt)
		if BOUND then for _, f in pairs(BOUND) do call(f, dt) end end
		RUN.PreSimulation:Fire(dt) RUN.Stepped:Fire(now, dt)
		RUN.Heartbeat:Fire(dt) RUN.PostSimulation:Fire(dt)
	end
end
local UIS = game:GetService("UserInputService")
UIS._p.PreferredInput, UIS._p.TouchEnabled, UIS._p.MouseEnabled, UIS._p.KeyboardEnabled, UIS._p.GamepadEnabled = Enum.PreferredInput.KeyboardAndMouse, false, true, true, false
rawset(UIS, "_m", {GetStringForKeyCode = function(_, k) return k and k.Name or "E" end, IsKeyDown = function(_, k) return KEYS and KEYS[k.Name] or false end, IsMouseButtonPressed = function() return MOUSE or false end, GetMouseLocation = function() return Vector2.new(600, 400) end, GetConnectedGamepads = function() return {} end, IsGamepadButtonDown = function() return false end, GetGamepadState = function() return {} end, GetLastInputType = function() return Enum.UserInputType.Keyboard end})
local players = game:GetService("Players")
PLAYER = Instance.new("Player", players)
PLAYER._p.Name, PLAYER._p.UserId = "Tester", 1
players._p.LocalPlayer = PLAYER
Instance.new("PlayerGui", PLAYER).Name = "PlayerGui"
Instance.new("PlayerScripts", PLAYER).Name = "PlayerScripts"
local cam = Instance.new("Camera", workspace)
cam.Name, cam.ViewportSize, cam.CFrame, cam.FieldOfView = "Camera", Vector2.new(1227, 797), CFrame.new(0, 12, 20), 70
workspace._p.CurrentCamera = cam

-- write the screen out
local function esc(s) return '"' .. tostring(s):gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"' end
local function col(c) return ("[%.3f,%.3f,%.3f]"):format(c.R, c.G, c.B) end
local function ud(u) return ("[%.4f,%.2f,%.4f,%.2f]"):format(u.X.Scale, u.X.Offset, u.Y.Scale, u.Y.Offset) end
local function node(i)
	local p = i._p
	local o = {'"c":' .. esc(i._c), '"n":' .. esc(p.Name)}
	local function add(k, v) o[#o + 1] = '"' .. k .. '":' .. v end
	if GUI[i._c] then
		add("size", ud(p.Size)) add("pos", ud(p.Position)) add("anchor", ("[%.3f,%.3f]"):format(p.AnchorPoint.X, p.AnchorPoint.Y))
		add("bg", col(p.BackgroundColor3)) add("bt", ("%.3f"):format(p.BackgroundTransparency)) add("z", p.ZIndex) add("rot", ("%.2f"):format(p.Rotation)) add("vis", tostring(p.Visible)) add("clip", tostring(p.ClipsDescendants))
		if p.Text then
			local shown = p.Text
			if p.MaxVisibleGraphemes >= 0 then local n = 0 shown = "" for ch in p.Text:gmatch("[%z\1-\127\194-\244][\128-\191]*") do n = n + 1 if n > p.MaxVisibleGraphemes then break end shown = shown .. ch end end
			add("text", esc(shown)) add("ts", ("%.2f"):format(p.TextSize)) add("tc", col(p.TextColor3)) add("tt", ("%.3f"):format(p.TextTransparency)) add("wrap", tostring(p.TextWrapped))
			add("ax", esc(p.TextXAlignment and p.TextXAlignment.Name or "Center")) add("ay", esc(p.TextYAlignment and p.TextYAlignment.Name or "Center")) add("font", esc(p.FontFace and p.FontFace.Family or "?"))
		end
		if i._c == "ViewportFrame" then
			local cam = p.CurrentCamera
			add("amb", col(p.Ambient)) add("lc", col(p.LightColor)) add("ld", ("[%.3f,%.3f,%.3f]"):format(p.LightDirection.X, p.LightDirection.Y, p.LightDirection.Z)) add("it", ("%.3f"):format(p.ImageTransparency))
			if cam then
				local r, q = cam._p.CFrame.r, cam._p.CFrame.p
				add("fov", cam._p.FieldOfView)
				local t = {q.X, q.Y, q.Z} for k = 1, 9 do t[#t + 1] = r[k] end
				for k, v in ipairs(t) do t[k] = ("%.4f"):format(v) end
				add("cam", "[" .. table.concat(t, ",") .. "]")
			end
			local parts = {}
			for _, d in ipairs(i:GetDescendants()) do if d:IsA("BasePart") and (d._p.Transparency or 0) < 0.99 then
				for _, e in ipairs(PIECES(d, d._p.CFrame, d._p.Size)) do
					local L, at, c = e[2], e[3], (not d._pieces or d._p.UsePartColor) and d._p.Color or e[4]
					parts[#parts + 1] = ('["%s",%.3f,%.3f,%.3f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.3f,%.3f,%.3f,%.2f]'):format(e[1], at.X, at.Y, at.Z, L[1], L[2], L[3], L[4], L[5], L[6], L[7], L[8], L[9], c.R, c.G, c.B, d._p.Transparency or 0)
				end
			end end
			add("parts", "[" .. table.concat(parts, ",") .. "]")
		end
	elseif i._c == "UIScale" then add("scale", ("%.4f"):format(p.Scale))
	elseif i._c == "UIStroke" then add("t", ("%.2f"):format(p.Thickness)) add("color", col(p.Color)) add("tr", ("%.3f"):format(p.Transparency)) add("mode", esc(p.ApplyStrokeMode and p.ApplyStrokeMode.Name or "Contextual")) add("join", esc(p.LineJoinMode and p.LineJoinMode.Name or "Round"))
	elseif i._c == "UICorner" then add("r", ("[%.3f,%.2f]"):format(p.CornerRadius.Scale, p.CornerRadius.Offset))
	elseif i._c == "UIGradient" then add("grad", ("%.1f"):format(p.Rotation))
	else return nil end
	local kids = {}
	if i._c ~= "ViewportFrame" or true then for _, k in ipairs(i._k) do local s = node(k) if s then kids[#kids + 1] = s end end end
	add("kids", "[" .. table.concat(kids, ",") .. "]")
	return "{" .. table.concat(o, ",") .. "}"
end
function SCREEN() local o = {} for _, g in ipairs(PLAYER.PlayerGui:GetChildren()) do if g._c == "ScreenGui" and g._p.Enabled then o[#o + 1] = node(g) end end return "[" .. table.concat(o, ",") .. "]" end
