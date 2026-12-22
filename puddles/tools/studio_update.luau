-- Run this in Studio (edit mode: command bar or your Studio tool). It puts the scripts from GitHub into the place.
-- As it is, it only says what it would change. Read that, then set WRITE = true and run it again. Scripts that aren't in git are left alone.
-- Studio has to be allowed to fetch: File > Experience Settings > Security > Allow HTTP Requests. The game doesn't need it, so turn it off again afterwards.
local BRANCH, WRITE = "main", false
local REPO = "angads22/RobloxGames"

local Http, Editor, History = game:GetService("HttpService"), game:GetService("ScriptEditorService"), game:GetService("ChangeHistoryService")
local HOME = {server = game:GetService("ServerScriptService"), shared = game:GetService("ReplicatedStorage"), build = game:GetService("ServerStorage"), client = game:GetService("StarterPlayer").StarterPlayerScripts}
local CLASS = {[""] = "ModuleScript", [".client"] = "LocalScript", [".server"] = "Script"}
local function ask(path) return Http:JSONDecode(Http:GetAsync("https://api.github.com/repos/" .. REPO .. path)) end

local sha = ask("/commits/" .. BRANCH).sha -- everything from one commit, even if somebody pushes meanwhile
local out, known, same, todo = {BRANCH .. " at " .. sha:sub(1, 7)}, {}, 0, {}
for _, f in ask("/git/trees/" .. sha .. "?recursive=1").tree do
	local where, name, kind = f.path:match("^puddles/src/(%a+)/(%w+)(.-)%.luau$")
	if where and HOME[where] and CLASS[kind] then
		known[name] = true
		local new, s = Http:GetAsync("https://raw.githubusercontent.com/" .. REPO .. "/" .. sha .. "/" .. f.path), HOME[where]:FindFirstChild(name)
		if s and not s:IsA(CLASS[kind]) then table.insert(out, name .. ": there is a " .. s.ClassName .. " with that name, look at it yourself")
		elseif s and s.Source == new then same += 1
		else
			table.insert(todo, {s = s, new = new, name = name, class = CLASS[kind], home = HOME[where]})
			table.insert(out, name .. (s and ": different" or ": new"))
		end
	end
end
for _, home in HOME do
	for _, d in home:GetChildren() do
		if d:IsA("LuaSourceContainer") and not known[d.Name] and not d.Name:find("Backup") then table.insert(out, d.Name .. ": only in Studio, left alone") end
	end
end
table.insert(out, same .. " are the same already")
if WRITE and #todo > 0 then
	History:SetWaypoint("before the scripts from git") -- Undo brings you back here
	for _, t in todo do
		local s = t.s
		if not s then
			s = Instance.new(t.class)
			s.Name, s.Parent = t.name, t.home
		end
		Editor:UpdateSourceAsync(s, function() return t.new end)
		if s.Source ~= t.new then table.insert(out, t.name .. ": WRONG, the change didn't stick (is somebody editing it?)") end
	end
	History:SetWaypoint("scripts from git")
end
table.insert(out, #todo == 0 and "nothing to do" or #todo .. (WRITE and " written" or " would change. Set WRITE = true to do it"))
print("\n" .. table.concat(out, "\n"))
return table.concat(out, "\n")
