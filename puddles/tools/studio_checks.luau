-- Run this in Studio (edit mode). It prints a check number for every script, to compare with git: python3 tools/check.py <text file>
local function check(s) local c = 0 for i = 1, #s do c = (c * 31 + s:byte(i)) % 1000003 end return c end
local out = {}
for _, root in {game:GetService("ServerScriptService"), game:GetService("ReplicatedStorage"), game:GetService("ServerStorage"), game:GetService("StarterPlayer").StarterPlayerScripts} do
	for _, d in root:GetChildren() do
		if d:IsA("LuaSourceContainer") and not d.Name:find("Backup") then table.insert(out, d.Name .. " " .. check(d.Source)) end
	end
end
print("\n" .. table.concat(out, "\n"))
return table.concat(out, "\n")
