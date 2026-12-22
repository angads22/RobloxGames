-- Rain, splashes and bubbles made from plain little shapes (no particle textures).
local W = {}
local V, rgb = Vector3.new, Color3.fromRGB
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name, folder.Parent = "Weather", workspace
local AWAY = CFrame.new(0, 5000, 0)
local function bit(shape, color, clear)
	local p = Instance.new("Part")
	p.Shape, p.Color, p.Transparency, p.Material = shape, color, clear, Enum.Material.Neon
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.CFrame = true, false, false, false, false, AWAY
	p.Parent = folder
	return p
end
local ray = RaycastParams.new()
ray.FilterType, ray.IgnoreWater = Enum.RaycastFilterType.Include, false
function W.ground(list) ray.FilterDescendantsInstances = list end

local drops, splash, foam = {}, {}, {}
for i = 1, 90 do drops[i] = {p = bit(Enum.PartType.Block, rgb(226, 240, 252), 0.45)} end
for i = 1, 44 do splash[i] = {p = bit(Enum.PartType.Block, rgb(214, 242, 252), 0.15), life = 0} end
for i = 1, 34 do foam[i] = {p = bit(Enum.PartType.Ball, rgb(225, 250, 255), 0.35)} end
local nextSplash = 0
local function fling(at, vel, size, life)
	nextSplash = nextSplash % #splash + 1
	local s = splash[nextSplash]
	s.pos, s.vel, s.life, s.total, s.size = at, vel, life, life, size
end
W.fling = fling
-- a crown of droplets, for diving in and popping out
function W.crown(at, up, r)
	for i = 1, 22 do
		local a = i / 22 * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
		local d = V(math.cos(a), 0, math.sin(a))
		fling(at + d * r * 0.35, d * rng:NextNumber(8, 17) + V(0, up * rng:NextNumber(16, 32), 0), rng:NextNumber(0.25, 0.6), rng:NextNumber(0.6, 1))
	end
end

function W.update(dt, eye, look, wet, below, onLand)
	for i, d in drops do
		if not d.pos and wet > 0 and not below and i <= 20 + 70 * wet and rng:NextNumber() < dt * 7 then
			local f = V(look.X, 0, look.Z)
			f = f.Magnitude > 0.1 and f.Unit * 22 or Vector3.zero
			local from = eye + f + V(rng:NextNumber(-38, 38), rng:NextNumber(18, 30), rng:NextNumber(-38, 38))
			local hit = workspace:Raycast(from, V(0, -90, 0), ray)
			d.pos, d.stop, d.v, d.len = from, hit and hit.Position.Y or 0, rng:NextNumber(85, 110), rng:NextNumber(1.4, 2.6)
			d.p.Size = V(0.055, d.len, 0.055)
		end
		if d.pos then
			d.pos -= V(0, d.v * dt, 0)
			if d.pos.Y <= d.stop or below then
				if not below then
					local at = V(d.pos.X, d.stop, d.pos.Z)
					if not onLand(at) and i % 3 == 0 then fling(at, V(rng:NextNumber(-3, 3), rng:NextNumber(5, 9), rng:NextNumber(-3, 3)), 0.12, 0.22) end
				end
				d.pos = nil
				d.p.CFrame = AWAY
			else
				d.p.CFrame = CFrame.new(d.pos + V(0, d.len / 2, 0))
			end
		end
	end
	for _, s in splash do
		if s.life > 0 then
			s.life -= dt
			s.vel -= V(0, 70 * dt, 0)
			s.pos += s.vel * dt
			local z = s.size * math.max(s.life / s.total, 0)
			s.p.Size = V(z, z, z)
			s.p.CFrame = s.life > 0 and CFrame.new(s.pos) * CFrame.Angles(s.life * 9, s.life * 7, 0) or AWAY
		end
	end
	for _, b in foam do
		if below then
			if not b.pos or b.pos.Y > eye.Y + 26 or (b.pos - eye).Magnitude > 55 then
				b.pos, b.v, b.z = eye + V(rng:NextNumber(-34, 34), rng:NextNumber(-26, 18), rng:NextNumber(-34, 34)), rng:NextNumber(2, 7), rng:NextNumber(0.12, 0.42)
				b.p.Size = V(b.z, b.z, b.z)
			end
			b.pos += V(math.sin(b.pos.Y * 0.8) * 0.6 * dt, b.v * dt, 0)
			b.p.CFrame = CFrame.new(b.pos)
		elseif b.pos then
			b.pos = nil
			b.p.CFrame = AWAY
		end
	end
end
return W
