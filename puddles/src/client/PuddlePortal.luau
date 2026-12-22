-- A puddle you can see through: draws the world on the other side onto the water,
-- with your upside-down reflection, the fish swimming under it, and raindrop rings on top.
local Portal = {}
Portal.__index = Portal
local V, WHITE = Vector3.new, Color3.new(1, 1, 1)
local player = game:GetService("Players").LocalPlayer
local WIDE = math.tan(math.rad(55))
local holder = Instance.new("Folder")
holder.Name, holder.Parent = "PuddleWindows", workspace

local function mirrored(cf, plane)
	local p, m = cf.Position, V(1, -1, 1)
	return CFrame.fromMatrix(V(p.X, 2 * plane - p.Y, p.Z), cf.RightVector * m, -(cf.UpVector * m), -cf.LookVector * m) * CFrame.Angles(0, 0, math.pi)
end

-- cfg: part (the logic puddle), side (1 seen from above, -1 from below), content, offset, rim, water, light, ambient
function Portal.new(cfg)
	local self = setmetatable(cfg, Portal)
	self.center = cfg.part.Position
	self.back = V(0, cfg.side, 0)
	self.right, self.top = V(0, 0, 1), V(cfg.side, 0, 0)
	self.r, self.rings, self.next, self.fish = -1, {}, 0, {}

	local w = Instance.new("Part")
	w.Name, w.Anchored, w.CanCollide, w.CanQuery, w.CanTouch, w.Transparency, w.CastShadow = "Window", true, false, false, false, 1, false
	w.Size, w.Position, w.Parent = V(1, 0.05, 1), self.center - self.back * 0.05, holder
	self.window = w
	local gui = Instance.new("SurfaceGui")
	gui.Name, gui.Adornee, gui.Face = "PuddleWindow", w, cfg.side == 1 and Enum.NormalId.Top or Enum.NormalId.Bottom
	gui.SizingMode, gui.PixelsPerStud, gui.LightInfluence, gui.ResetOnSpawn, gui.Active = Enum.SurfaceGuiSizingMode.PixelsPerStud, 20, 0, false, false
	gui.Parent = player:WaitForChild("PlayerGui")
	self.gui = gui
	local clip = Instance.new("Frame")
	clip.Size, clip.ClipsDescendants, clip.BorderSizePixel, clip.BackgroundColor3 = UDim2.fromScale(1, 1), true, 0, cfg.water
	clip.Parent = gui
	self.clip = clip
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency, view.AnchorPoint, view.Ambient, view.LightColor, view.LightDirection = 1, Vector2.new(0.5, 0.5), cfg.ambient, WHITE, cfg.light
	view.Parent = clip
	self.view = view
	self.cam = Instance.new("Camera")
	self.cam.Parent, view.CurrentCamera = view, self.cam
	local tint = Instance.new("Frame")
	tint.Size, tint.BackgroundColor3, tint.BackgroundTransparency, tint.BorderSizePixel, tint.ZIndex = UDim2.fromScale(1, 1), cfg.water, 0.7, 0, 2
	tint.Parent = clip
	self.tint = tint
	for i = 1, 18 do
		local f = Instance.new("Frame")
		f.BackgroundTransparency, f.AnchorPoint, f.Visible, f.ZIndex = 1, Vector2.new(0.5, 0.5), false, 3
		Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
		local s = Instance.new("UIStroke", f)
		s.Color = WHITE
		f.Parent = clip
		self.rings[i] = {frame = f, stroke = s, life = 0}
	end

	-- copy only what sits past the water line
	self.leaves = {}
	local plane = self.center.Y + cfg.offset.Y
	-- keep it light: skip tiny bits and anything too far off to notice in a puddle
	local function worth(p)
		local d = V(p.Position.X - self.center.X, 0, p.Position.Z - self.center.Z).Magnitude
		local big = math.max(p.Size.X, p.Size.Y, p.Size.Z)
		if p.Name == "Ledge" or p.Name == "Drip" or p.Name == "Jar" or p.Name == "Step" or p.Name == "Pebble" then return false end
		if math.abs(p.Position.Y - plane) > 48 then return d < 17 and big > 2 end -- reef, straight below
		return big > 2.4 and d - big / 2 < 44
	end
	for _, root in cfg.content do
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and not p:GetAttribute("Fine") and not p.Parent:GetAttribute("Fine") and worth(p) then
				local cf, z = p.CFrame, p.Size / 2
				local half = math.abs(cf.RightVector.Y) * z.X + math.abs(cf.UpVector.Y) * z.Y + math.abs(cf.LookVector.Y) * z.Z
				local near, far = (p.Position.Y - plane) * cfg.side + half, (p.Position.Y - plane) * cfg.side - half
				local flat = p:IsA("WedgePart") and math.abs(cf.RightVector.Y) > 0.99
				if far < -0.8 and (flat or near < 0.7) then -- skip anything lying level with the water: from above you look past it
					local c = p:Clone()
					c:ClearAllChildren()
					if near >= 0.7 then -- trim cliffs that poke through the surface
						c.Size = V(-far, p.Size.Y, p.Size.Z)
						c.Position = V(p.Position.X, plane + far / 2 * cfg.side, p.Position.Z)
					end
					c.Parent = view
					if p.Name == "Leaf" or p.Name == "Spin" then table.insert(self.leaves, {c, p}) end
				end
			end
		end
	end
	if cfg.rim then self.rimBase, self.rimScale = cfg.part:GetAttribute("Radius"), cfg.rim:GetScale() end
	return self
end

function Portal:destroy() self.gui:Destroy() self.window:Destroy() end

-- your reflection: a copy of your avatar (and umbrella) flipped under the water
function Portal:setMe(char, extra)
	if self.me then self.me:Destroy() end
	self.pairs = {}
	if not char then return end
	local was = char.Archivable
	char.Archivable = true
	local src = {}
	for _, d in char:GetDescendants() do if d:IsA("BasePart") then d:SetAttribute("_pi", #src + 1) table.insert(src, d) end end
	local c = char:Clone()
	char.Archivable = was
	for _, d in c:GetDescendants() do
		if d:IsA("BasePart") then
			local s = src[d:GetAttribute("_pi")]
			d.Anchored = true
			if s and s.Transparency < 1 then table.insert(self.pairs, {d, s}) end
		elseif d:IsA("LuaSourceContainer") or d:IsA("Constraint") or d:IsA("JointInstance") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	for _, d in src do d:SetAttribute("_pi", nil) end
	local h = c:FindFirstChildOfClass("Humanoid")
	if h then h.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None end
	c.Parent = self.view
	self.me = c
	if extra then
		for _, e in extra do
			local u = e:Clone()
			u:ClearAllChildren()
			u.Anchored, u.Parent = true, c
			table.insert(self.pairs, {u, e, true})
		end
	end
end

function Portal:ripple(offset, size, life)
	self.next = self.next % #self.rings + 1
	local r = self.rings[self.next]
	r.life, r.total, r.size = life, life, size
	r.x, r.y = offset:Dot(self.right), offset:Dot(self.top)
end
function Portal:burst()
	for i = 1, 4 do
		task.delay((i - 1) * 0.13, function() self:ripple(Vector3.zero, self.r * (2.4 - i * 0.2), 1.1) end)
	end
end

-- r: open radius, wet: 0-1 rain strength, warn: about to close, deep: draw moving things too
function Portal:update(dt, now, eye, r, wet, warn, deep, creatures)
	local rel = eye - self.center
	local d = rel:Dot(self.back)
	local open = r > 0.3 and d > 0.1
	self.gui.Enabled = open
	if math.abs(r - self.r) > 0.04 or (r == 0) ~= (self.r == 0) then
		self.r = r
		local s = math.max(r * 2.08, 0.1)
		self.window.Size = V(s, 0.05, s)
		if self.rim then
			self.rim:ScaleTo(math.max(r / self.rimBase, 0.03) * self.rimScale)
			self.rim:FindFirstChildWhichIsA("BasePart", true).Transparency = r > 0.3 and 0 or 1
		end
	end
	if not open then return end
	local h = self.window.Size.X / 2
	local x, y = rel:Dot(self.right), rel:Dot(self.top)
	local E = h + math.max(math.abs(x), math.abs(y))
	local show = deep and E / h < 9 -- only the puddle you are near draws the other world
	self.view.Visible = show
	self.tint.BackgroundColor3 = warn and Color3.fromRGB(255, 90, 100) or self.water
	self.tint.BackgroundTransparency = warn and 0.5 or 0.56
	-- redraw at half rate: cheap, and invisible under the ripples
	self.beat = (self.beat or 0) + 1
	local draw = show and self.beat % 2 == 0
	if draw then
		-- look straight through the water from your eye, with a gentle sway
		local tan, k = E / d, 1
		if tan > WIDE then k, tan = WIDE / tan, WIDE end
		self.view.Size, self.view.Position = UDim2.fromScale(E / h, E / h), UDim2.fromScale(0.5 + x / (2 * h), 0.5 - y / (2 * h))
		self.cam.FieldOfView = math.deg(2 * math.atan(tan))
		local sway = 0.12 + wet * 0.16
		local p = eye + self.offset + V(math.sin(now * 2.1 + self.center.X) * sway, 0, math.cos(now * 2.7) * sway)
		local a, b, c = self.right * k, self.top * k, self.back
		self.cam.CFrame = CFrame.new(p.X, p.Y, p.Z, a.X, b.X, c.X, a.Y, b.Y, c.Y, a.Z, b.Z, c.Z)
	end
	local plane = self.center.Y
	if draw then
		if self.beat % 4 == 0 then for _, q in self.leaves do q[1].CFrame = q[2].CFrame end end
		if self.me then
			for _, q in self.pairs do
				local m = mirrored(q[2].CFrame, plane)
				q[1].CFrame = m + self.offset
				if q[3] then q[1].Transparency, q[1].Size = q[2].Transparency, q[2].Size end
			end
		end
		local seen = {}
		for _, c in creatures or {} do
			seen[c.model] = true
			local f = self.fish[c.model]
			if not f then
				f = {}
				for _, q in c.model:GetChildren() do
					if q:IsA("BasePart") then
						local n = q:Clone()
						n:ClearAllChildren()
						n.Parent = self.view
						f[q] = n
					end
				end
				self.fish[c.model] = f
			end
			for q, n in f do n.CFrame = q.CFrame end
		end
		for m, f in self.fish do
			if not seen[m] then
				for _, n in f do n:Destroy() end
				self.fish[m] = nil
			end
		end
	end
	if wet > 0 and math.random() < dt * (3 + wet * h * 2.2) then
		local t, q = math.random() * math.pi * 2, math.sqrt(math.random()) * h * 0.92
		self:ripple(V(math.cos(t) * q, 0, math.sin(t) * q), 1.4 + math.random() * 2.2, 0.7 + math.random() * 0.4)
	end
	for _, g in self.rings do
		g.frame.Visible = g.life > 0
		if g.life > 0 then
			g.life -= dt
			local a = 1 - math.max(g.life, 0) / g.total
			local z = g.size * (1 - (1 - a) ^ 2) / (2 * h)
			g.frame.Size, g.frame.Position = UDim2.fromScale(z, z), UDim2.fromScale(0.5 + g.x / (2 * h), 0.5 - g.y / (2 * h))
			g.stroke.Transparency, g.stroke.Thickness = 0.15 + 0.85 * a, 0.5 + (g.size > 6 and 3 or 1.5) * (1 - a)
		end
	end
end

return Portal
