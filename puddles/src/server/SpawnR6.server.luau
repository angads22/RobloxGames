-- Spawns everyone as R6 (blocky, one-piece arms and legs) wearing their own avatar.
-- Animations are driven by PuddleRig on the client, so the default Animate script is left out.
local Players = game:GetService("Players")
local StarterPlayer = game:GetService("StarterPlayer")
Players.CharacterAutoLoads = false

local function outfit(player)
	for _ = 1, 3 do
		local ok, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserIdAsync(math.max(player.UserId, 1)) end)
		if ok and desc then return desc end
		task.wait(0.5)
	end
	return Instance.new("HumanoidDescription")
end

local function spawnPlayer(player)
	local desc = outfit(player)
	local ok, char = pcall(function() return Players:CreateHumanoidModelFromDescriptionAsync(desc, Enum.HumanoidRigType.R6) end)
	if not ok then
		char = Players:CreateHumanoidModelFromDescriptionAsync(Instance.new("HumanoidDescription"), Enum.HumanoidRigType.R6)
	end
	if not player.Parent then char:Destroy() return end
	char.Name = player.Name
	local animate = char:FindFirstChild("Animate")
	if animate then animate:Destroy() end
	for _, s in StarterPlayer.StarterCharacterScripts:GetChildren() do s:Clone().Parent = char end
	local hum = char:WaitForChild("Humanoid")
	hum.DisplayName = player.DisplayName
	hum.WalkSpeed, hum.UseJumpPower, hum.JumpHeight = StarterPlayer.CharacterWalkSpeed, false, StarterPlayer.CharacterJumpHeight
	for _, p in char:GetDescendants() do if p:IsA("BasePart") then p.Anchored = false end end
	local at = workspace:FindFirstChildOfClass("SpawnLocation")
	char:PivotTo((at and at.CFrame or CFrame.new(0, 10, 0)) + Vector3.new(0, 3.5, 0))
	local old = player.Character
	player.Character = char
	char.Parent = workspace
	if old then old:Destroy() end
	local again = false
	local function respawn()
		if again then return end
		again = true
		task.wait(Players.RespawnTime)
		if player.Parent and player.Character == char then spawnPlayer(player) end
	end
	hum.Died:Connect(respawn)
	char.AncestryChanged:Connect(function(_, parent) if not parent then respawn() end end)
end

Players.PlayerAdded:Connect(spawnPlayer)
for _, p in Players:GetPlayers() do task.spawn(spawnPlayer, p) end
