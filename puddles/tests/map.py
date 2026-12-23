# the names above the islands when you're at sea, and the map in 3D
from bot import *
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end if UI.gui:FindFirstChild("Skip") then UI.gui.Skip.Activated:Fire() end STEP(4)')
x('''
V = Vector3.new GOOD, BAD = 0, 0
Other = require(PLAYER.PlayerScripts.PuddleOther) Names = require(PLAYER.PlayerScripts.PuddleNames) Chart = require(PLAYER.PlayerScripts.PuddleChart)
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
function put(p) HRP.CFrame = CFrame.new(p) end
function names() local l, n = {}, 0 if UI.gui.IslandNames.Visible then for _, f in ipairs(UI.gui.IslandNames:GetChildren()) do if f:IsA("Frame") and f.Visible then l[f.Name] = f n = n + 1 end end end return l, n end
board = UI.root.Map.Board chart = board.Chart
function mouse(x, y, k, z) return {UserInputType = Enum.UserInputType[k], Position = V(x, y, z or 0)} end
function click(title) -- on its name on the map
	for _, d in ipairs(chart.Names:GetChildren()) do if d:IsA("TextLabel") and d.Text == title and d.Visible then
		local p, a, s = d.Position, chart.AbsolutePosition, chart.AbsoluteSize local x, y = a.X + p.X.Scale * s.X, a.Y + (p.Y.Scale - 8 / 394) * s.Y
		chart.Touch.InputBegan:Fire(mouse(x, y, "MouseButton1")) game:GetService("UserInputService").InputEnded:Fire(mouse(x, y, "MouseButton1")) return true
	end end
end
function face(b, at, to) local d = to - at Boat.heading = math.atan(-d.X, -d.Z) b.PrimaryPart.CFrame = CFrame.new(at) * CFrame.Angles(0, Boat.heading, 0) BOT.look = (d * V(1, 0, 1)).Unit * 0.98 + V(0, -0.2, 0) end
put(V(-34, 8, 36)) STEP(1.5)''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
t('on land',r'''local l, n = names() test("no names on land", n == 0, n)''')
t('at sea',r'''
put(V(-78, 9, 20)) STEP(1) b = workspace.Fleet:GetChildren()[1] b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) test("riding", Boat.riding) face(b, V(-250, 0.2, 60), World.Town.at) STEP(2)
local l, n = names() test("Port Mizzle is ahead", l.Town ~= nil and l.Town.Title.Text == "Port Mizzle", n) test("a new island", l.Town and l.Town.Note.Text:match("^New island, %d+ m") ~= nil, l.Town and l.Town.Note.Text)
local seen = {} for k = 0, 11 do local a = k * math.pi / 6 face(b, V(100, 0.2, 200), V(100 + math.sin(a) * 99, 0.2, 200 + math.cos(a) * 99)) STEP(0.6) for key in pairs((names())) do seen[key] = true end end
local miss = {} for _, i in ipairs(World.isles) do if not seen[i.key] then table.insert(miss, i.key) end end if not seen.Jungle then table.insert(miss, "Jungle") end test("look around: every island has its name, the jungle, too", #miss <= 1 and seen.Jungle, table.concat(miss, " "))
local worst for k = 0, 11 do local a = k * math.pi / 6 face(b, V(100, 0.2, 200), V(100 + math.sin(a) * 99, 0.2, 200 + math.cos(a) * 99)) STEP(1) local l = names() local view = workspace.CurrentCamera.ViewportSize for _, p in pairs(l) do for _, q in pairs(l) do if p ~= q then local dx, dy = math.abs(p.Position.X.Scale - q.Position.X.Scale) * view.X, math.abs(p.Position.Y.Scale - q.Position.Y.Scale) * view.Y
	local s, z = p.UIScale.Scale, q.UIScale.Scale if dx < (#p.Title.Text * s + #q.Title.Text * z) * 4 and dy < 46 * math.min(s, z) then worst = p.Name .. " on " .. q.Name .. " " .. dx .. " " .. dy end end end end end test("no name on top of another", worst == nil, worst)
face(b, V(-150, 0.2, 60), World.Town.at) STEP(4) local view, k = workspace.CurrentCamera.ViewportSize, UI.root.UIScale.Scale local function spot() local f = names().Town if not f then return end local y = f.Position.Y.Scale * view.Y return y - 50 * f.UIScale.Scale, y, math.abs(f.Position.X.Scale - 0.5) * view.X end
local card, big = UI.root.Arrive, UI.root.Big
UI.arrive("Port Mizzle", "New island! +10 coins") UI.shout("Wanted: 2 x Emberkoi") STEP(1.5) local H = view.Y / k local function y(p) return p.Y.Scale * H + p.Y.Offset end test("a shout goes under the title card", y(big.Position) >= y(card.Position) + 92, ("card %.0f, shout %.0f"):format(y(card.Position), y(big.Position)))
STEP(5) test("and back up when the card is gone", math.abs(y(big.Position) - 0.17 * H) < 1, y(big.Position))
local top, low, x = spot() test("it's in the middle of the screen", top ~= nil and x < 90, x) UI.shout("+8 coins!") STEP(1.2) top, low = spot() test("a shout has its place to itself", low < view.Y * 0.17 + 2 or top > view.Y * 0.17 + 44 * k, ("%.0f to %.0f, the shout %.0f to %.0f"):format(top, low, view.Y * 0.17, view.Y * 0.17 + 46 * k))
face(b, World.Town.at + V(World.Town.r + 40, 0.2, 0), World.Town.at) STEP(2) test("right in front of it the name is gone", not names().Town)''')
t('the map',r'''
face(b, V(-250, 0.2, 60), World.Town.at) STEP(1) UI.openMap(true) STEP(1.5) test("it opens", UI.mapOpen() and chart.World.Visible) test("the flat one is hidden", not chart.You.Visible and not chart.Boat.Visible) test("the picture fills the window", chart.Size.X.Offset == 600 and chart.World.Visible and not chart.Info.Visible)
test("how many you know", chart.Found.Text == "1 of 12 found" or chart.Found.Text == "2 of 12 found", chart.Found.Text) local w = chart.World test("every island is there", w:FindFirstChild("Home") and w:FindFirstChild("Jungle") and w:FindFirstChild("Keys") and w:FindFirstChild("Sea") and true)
local c = 0 for _, m in ipairs(w:GetChildren()) do if m.Name == "Cloud" then c = c + 1 end end test("clouds over what you don't know", c >= 9 * 4 + 5, c) local o = chart.Moving test("you're on it", o.You:GetPivot().Position.X < -40 and o.You:GetPivot().Position.X > -56, tostring(o.You:GetPivot().Position)) test("your boat, too", o.Boat:GetPivot().Position.Y > -1)
test("nothing that moves is in the big picture", not w:FindFirstChild("You") and not w:FindFirstChild("Boat") and not w:FindFirstChild("Dot") and not w:FindFirstChild("Arrow")) local l = 0 for _, d in ipairs(chart.Names:GetChildren()) do if d.Visible then l = l + 1 end end test("names on the map", l >= 10, l)
test("the tip", chart.Tip.Visible)''')
t('turn it, come closer',r'''
local UIS, T, cam, at = game:GetService("UserInputService"), chart.Touch, chart.World.CurrentCamera, mouse
local l0 = cam.CFrame.LookVector T.InputBegan:Fire(at(50, 50, "MouseButton1")) UIS.InputChanged:Fire(at(120, 50, "MouseMovement")) UIS.InputEnded:Fire(at(120, 50, "MouseButton1")) STEP(1) local l1 = cam.CFrame.LookVector test("drag: it turns", math.abs(l1.X - l0.X) > 0.15, tostring(l1)) test("nothing picked", not chart.Info.Visible) test("the tip is gone", not chart.Tip.Visible)
local p0 = cam.CFrame.Position T.InputChanged:Fire(at(50, 50, "MouseWheel", 1)) T.InputChanged:Fire(at(50, 50, "MouseWheel", 1)) STEP(1) local p1 = cam.CFrame.Position test("scroll: closer", p1.Y < p0.Y * 0.8, p0.Y .. " -> " .. p1.Y) for k = 1, 12 do T.InputChanged:Fire(at(50, 50, "MouseWheel", -1)) end STEP(1.5) test("and back out", math.abs(cam.CFrame.Position.Y - p0.Y) < 6, cam.CFrame.Position.Y)''')
t('show me the way',r'''
test("Lantern Keys has a name on the map", click("Lantern Keys")) STEP(1) test("a click picks an island", chart.Info.Visible and chart.Info.Title.Text == "Lantern Keys", chart.Info.Title.Text) test("not found yet", chart.Info.Note.Text:match("^Not found yet%. %d+ m away") ~= nil, chart.Info.Note.Text)
chart.Info.Go.Activated:Fire() STEP(1) test("the map closes", not UI.mapOpen()) test("it's your goal", Names.goal == "Lantern Keys") local l = names() test("its name is golden, also behind you", l.Keys and l.Keys.Title.TextColor3 == UI.COIN, l.Keys and l.Keys.Title.Text) test("with an arrow at the side", l.Keys and l.Keys.Title.Text:match("[<>]") ~= nil, l.Keys and l.Keys.Title.Text)
UI.openMap(true) STEP(1) local d = 0 for _, p in ipairs(chart.Moving:GetChildren()) do if p.Name == "Dot" and p.Position.Y > 0 then d = d + 1 end end test("dots on the map lead there", d > 4, d) UI.closeAll() STEP(0.5)
face(b, V(-92, 0.2, 20), V(-92, 0.2, 60)) STEP(0.5) BOT.jump = true STEP(0.5) BOT.jump = false STEP(1) put(V(-34, 8, 36)) STEP(2) test("back on land", not Boat.riding) local l, n = names() test("on land you only see that one", n == 1 and l.Keys ~= nil, n) put(World.Keys.at + V(0, 30, 0)) STEP(2.5) test("there: not your goal any more", Names.goal == nil, Names.goal) STEP(1) local _, n = names() test("and no names", n == 0, n)
UI.openMap(true) STEP(3) test("found: the clouds are gone", World.Keys.seen and chart.Found.Text:match("^[23] of 12") ~= nil, chart.Found.Text) local c = 0 for _, v in ipairs({chart.World, chart.Moving}) do for _, m in ipairs(v:GetChildren()) do if m.Name == "Cloud" and ((m:GetPivot().Position - chart.World.Keys:GetPivot().Position) * V(1, 0, 1)).Magnitude < 14 then c = c + 1 end end end test("over it", c == 0, c) UI.closeAll() STEP(0.4)
UI.openMap(true) STEP(0.5) click("The Jungle") STEP(1) chart.Info.Go.Activated:Fire() STEP(0.5) UI.openMap(true) STEP(0.5) click("The Jungle") STEP(0.5) test("again: stop showing", chart.Info.Go.Text == "Stop showing", chart.Info.Go.Text) chart.Info.Go.Activated:Fire() test("no goal", Names.goal == nil) UI.closeAll() STEP(0.5)''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
