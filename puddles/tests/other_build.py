# builds the other worlds in the stand-in and lists what came out
from play import *
x('''local O = require(game:GetService("ServerStorage").WorldOther) print(O.all())
for _, w in ipairs(workspace.Worlds:GetChildren()) do local t = {} for _, d in ipairs(w:GetDescendants()) do t[d.Name] = (t[d.Name] or 0) + 1 end local s = w.Name .. ": " local k = {} for n, c in pairs(t) do k[#k + 1] = n .. " " .. c end table.sort(k) print(s .. table.concat(k, ", ")) end''')
