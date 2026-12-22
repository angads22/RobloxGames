-- Low-poly building helpers: everything is made of flat triangles and blocks.
local LP = {}
local V = Vector3.new

function LP.block(parent, name, size, cf, color, mat)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = name, size, cf, color, mat or Enum.Material.SmoothPlastic, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- solid triangle, t thick, with its face on a-b-c and its body behind it (away from `out`)
function LP.tri(parent, name, a, b, c, t, out, color, mat)
	local ab, ac, bc = b - a, c - a, c - b
	local abd, acd, bcd = ab:Dot(ab), ac:Dot(ac), bc:Dot(bc)
	if abd > acd and abd > bcd then c, a = a, c elseif acd > bcd and acd > abd then a, b = b, a end
	ab, ac, bc = b - a, c - a, c - b
	local right = ac:Cross(ab)
	if right.Magnitude < 1e-4 then return {} end
	right = right.Unit
	local up, back = bc:Cross(right).Unit, bc.Unit
	local h = math.abs(ab:Dot(up))
	local shift = right * (right:Dot(out) >= 0 and -t / 2 or t / 2)
	local made = {}
	for _, w in {{math.abs(ab:Dot(back)), CFrame.fromMatrix((a + b) / 2 + shift, right, up, back)}, {math.abs(ac:Dot(back)), CFrame.fromMatrix((a + c) / 2 + shift, -right, up, -back)}} do
		if w[1] > 0.01 and h > 0.01 then
			local p = Instance.new("WedgePart")
			p.Name, p.Size, p.CFrame, p.Color, p.Material, p.Anchored = name, V(t, h, w[1]), w[2], color, mat or Enum.Material.SmoothPlastic, true
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			p.Parent = parent
			table.insert(made, p)
		end
	end
	return made
end

function LP.shade(color, amount)
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * (1 + amount), 0, 1))
end

-- merge parts into one, keeping each piece's colour; falls back to welding
function LP.merge(parts, name, fidelity)
	local first = table.remove(parts, 1)
	local ok, u = pcall(first.UnionAsync, first, parts, fidelity or Enum.CollisionFidelity.Box, Enum.RenderFidelity.Precise)
	if ok and u then
		u.UsePartColor, u.SmoothingAngle, u.Anchored, u.Name = false, 0, true, name
		for _, p in parts do p:Destroy() end
		first:Destroy()
		return u, true
	end
	table.insert(parts, 1, first)
	return nil, false, u
end

return LP
