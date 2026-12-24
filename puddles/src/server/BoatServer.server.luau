-- Boats live on the server so other players will see them later. Each player has one boat out at a time and drives it themselves.
local Players, RS = game:GetService("Players"), game:GetService("ReplicatedStorage")
local boats = RS:WaitForChild("Boats")
local Saves = require(script.Parent:WaitForChild("PlayerSaves")) -- (this also starts the saving)
local ask = Instance.new("RemoteFunction")
ask.Name, ask.Parent = "BoatRemote", RS
local fleet = Instance.new("Folder")
fleet.Name, fleet.Parent = "Fleet", workspace
local mine, last = {}, {}

local function scrap(player)
	local b = mine[player]
	if b then b:Destroy() end
	mine[player] = nil
end
ask.OnServerInvoke = function(player, name, cf)
	if name == "aboard" then -- you came back out of the sea: into your seat
		local b, c = mine[player], player.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if not b or not b.Parent or not hum or hum.Health <= 0 or b.Seat.Occupant then return nil end
		b.Seat:Sit(hum)
		return b
	end
	if typeof(name) ~= "string" or typeof(cf) ~= "CFrame" or cf ~= cf then return nil end
	local now = os.clock()
	if now - (last[player] or 0) < 0.6 then return nil end
	last[player] = now
	local src = boats:FindFirstChild(name)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local p = cf.Position
	if not src or not Saves.hasBoat(player, name) or not root or (root.Position - p).Magnitude > 160 or math.abs(p.X) > 1500 or math.abs(p.Z) > 1500 then return nil end
	scrap(player)
	local b = src:Clone()
	b:SetAttribute("Owner", player.UserId)
	local _, yaw = cf:ToOrientation()
	b:PivotTo(CFrame.new(p.X, 0.2, p.Z) * CFrame.Angles(0, yaw, 0))
	local hull = b.PrimaryPart
	local mid = Instance.new("Attachment")
	mid.Name, mid.Parent = "Mid", hull
	local push = Instance.new("LinearVelocity")
	push.Name, push.Attachment0, push.MaxForce, push.VectorVelocity, push.Parent = "Push", mid, 1e6, Vector3.zero, hull
	local turn = Instance.new("AlignOrientation")
	turn.Name, turn.Mode, turn.Attachment0, turn.MaxTorque, turn.Responsiveness, turn.CFrame, turn.Parent = "Turn", Enum.OrientationAlignmentMode.OneAttachment, mid, 1e8, 16, CFrame.Angles(0, yaw, 0), hull
	local hop = Instance.new("ProximityPrompt")
	hop.Name, hop.ActionText, hop.ObjectText, hop.MaxActivationDistance, hop.RequiresLineOfSight, hop.HoldDuration = "HopIn", "Hop in", b:GetAttribute("Title"), 20, false, 0
	hop.Parent = b.Seat
	hop.Triggered:Connect(function(who)
		local c = who.Character
		local hum = c and c:FindFirstChildOfClass("Humanoid")
		if who == player and hum and hum.Health > 0 and not b.Seat.Occupant then b.Seat:Sit(hum) end
	end)
	b.Seat:GetPropertyChangedSignal("Occupant"):Connect(function() hop.Enabled = b.Seat.Occupant == nil end)
	b.Seat.CanTouch = false -- you choose to sit, you don't fall into the seat
	b.Parent = fleet
	hull:SetNetworkOwner(player)
	mine[player] = b
	return b
end
Players.PlayerRemoving:Connect(function(p) scrap(p) last[p] = nil end)
