-- Umbrellas: room for all of them in the shop, and what the finer ones do besides looking good (fx in PuddleGoods): a light to see by, and sparkles.
local G = {}
local UI = require(script.Parent:WaitForChild("PuddleUI"))
local ROW = 6 -- this many next to each other

function G.shelf(list) -- PuddleUI puts them all in one row. Here they get two, the cheapest first
	local window, order = UI.root:WaitForChild("Shop"), {}
	for i in list do order[i] = i end
	table.sort(order, function(a, b) return list[a].price < list[b].price end)
	window.Size = UDim2.fromOffset(660, 500 + 84 * ((#list - 1) // ROW))
	for n, i in order do
		local inRow = math.min(ROW, #list - (n - 1) // ROW * ROW)
		window.Board["Thumb" .. i].Position = UDim2.fromOffset(270 + ((n - 1) % ROW - (inRow - 1) / 2) * 92, 326 + (n - 1) // ROW * 84)
	end
end

function G.dress(item, openU, stick) -- you've taken another umbrella into your hand
	if item.face then -- the models look backwards, so the shop shows you their face. In your hand they look ahead
		local function turn(c) if c:IsA("Motor6D") then c.C1 = CFrame.Angles(0, math.pi, 0) end end
		for _, c in openU:GetChildren() do turn(c) end
		openU.ChildAdded:Connect(turn) -- you get a new joint with every new body
	end
	local fx, list = item.fx, {}
	if not fx then return end
	local function light(parent, range, bright)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = fx.light, range, bright, false, parent
		table.insert(list, {l, parent})
	end
	light(openU, 24, 1.3)
	light(stick, 14, 1)
	if fx.spark then
		local e = Instance.new("ParticleEmitter")
		e.Name, e.Rate, e.Lifetime, e.Speed, e.SpreadAngle, e.Acceleration = "Sparkles", 7, NumberRange.new(0.7, 1.4), NumberRange.new(0.2, 0.8), Vector2.new(180, 180), Vector3.new(0, -1.6, 0)
		e.Size = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.25, 0.3), NumberSequenceKeypoint.new(1, 0)})
		e.Color, e.LightEmission, e.Rotation, e.RotSpeed, e.Parent = ColorSequence.new(fx.spark), 0.9, NumberRange.new(0, 360), NumberRange.new(-90, 90), openU
		table.insert(list, {e, openU})
	end
	for _, e in list do -- only the one you can see
		local function look() e[1].Enabled = e[2].Transparency < 1 end
		e[2]:GetPropertyChangedSignal("Transparency"):Connect(look)
		look()
	end
end
return G
