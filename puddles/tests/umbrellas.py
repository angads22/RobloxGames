# all twelve umbrellas: the shop has room for them, you can buy and swap them, the fine ones glow
from bot import *
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end UI.gui.Skip.Activated:Fire() STEP(4)')
x('''
GOOD, BAD = 0, 0
Goods = require(game:GetService("ReplicatedStorage").PuddleGoods) Save = require(PLAYER.PlayerScripts.PuddleSave) LIST = Goods.UMBRELLAS
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
function coins() return tonumber((UI.root.Corner.Coins.Text:gsub(",", ""))) end
function mine() local n, core = 0, nil for _, d in ipairs(workspace:GetChildren()) do if d.Name == "Core" then n = n + 1 if d:FindFirstChildOfClass("PointLight") then core = core or d end end end return n, core end
shop = UI.root.Shop board = shop.Board''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
t('the list',r'''
test("twelve", #LIST == 12, #LIST) local keys, odd = {}, nil
for i, u in ipairs(LIST) do
	if keys[u.key] then odd = u.key .. " twice" end keys[u.key] = true
	if #u.rows ~= 3 or #u.paint ~= 2 or #u.about > 60 then odd = u.key .. " rows, paint or a long text" end
	local r, p, a = u.rows[1], u.rows[2], u.rows[3]
	if r[3] ~= tostring(u.reach) or p[3] ~= "x" .. u.pull or a[3] ~= ("%d s"):format(math.floor(40 * u.air + 0.5)) then odd = u.key .. " shows other numbers than it has" end
	for _, w in ipairs({r, p, a}) do if w[2] < 1 or w[2] > 5 then odd = u.key .. " drops" end end
	for j, v in ipairs(LIST) do if v.reach > u.reach and v.rows[1][2] < r[2] or v.pull > u.pull and v.rows[2][2] < p[2] or v.air > u.air and v.rows[3][2] < a[2] then odd = v.key .. " is better than " .. u.key .. " but has fewer drops" end end
end test("every one has what the shop needs, and it's true", odd == nil, odd)
test("the first three keep their keys", LIST[1].key == "Old" and LIST[2].key == "Reef" and LIST[3].key == "Storm")
for i, u in ipairs(LIST) do for j, v in ipairs(LIST) do if v.price > u.price and v.reach <= u.reach and v.pull <= u.pull and v.air <= u.air then odd = v.key .. " costs more than " .. u.key .. " but does nothing better" end end end test("paying more gets you something", odd == nil, odd)''')
t('the shelf',r'''
local wide, high, spots, odd = shop.Size.X.Offset - 60, shop.Size.Y.Offset - 100, {}, nil
for i = 1, #LIST do local p = board["Thumb" .. i].Position local X, Y = p.X.Offset, p.Y.Offset if X < 8 or X + 60 > wide - 8 or Y < 316 or Y + 66 > high then odd = i .. " outside " .. X .. " " .. Y end
	for j, q in pairs(spots) do if math.abs(q[1] - X) < 70 and math.abs(q[2] - Y) < 70 then odd = i .. " on " .. j end end spots[i] = {X, Y} end test("twelve next to each other, none outside", odd == nil, odd)
local function at(i) return spots[i][2] * 1000 + spots[i][1] end for i, u in ipairs(LIST) do for j, v in ipairs(LIST) do if u.price < v.price and at(i) > at(j) then odd = u.key .. " after " .. v.key end end end test("the cheapest first", odd == nil, odd)''')
t('buying',r'''
game:GetService("ProximityPromptService").PromptTriggered:Fire(workspace.World.Town:FindFirstChild("ShopPrompt", true)) STEP(0.5) test("the shop opens", UI.anyOpen() == "Shop") board.Thumb12.Activated:Fire() STEP(0.3) test("too expensive at first", board.Buy.Text:match("coins short") ~= nil, board.Buy.Text) board.Buy.Activated:Fire() STEP(0.5) test("so you don't get it", board.Buy.Text:match("coins short") ~= nil)
for k = 1, 9 do Save.tell("catch", "Old Trenchlight", 160) STEP(6.5) end Save.tell("sell") STEP(4) local c = coins() test("rich", c >= 1700, c)
board.Thumb12.Activated:Fire() STEP(0.3) test("you can buy it now", board.Buy.Text == "Buy for 1500", board.Buy.Text) board.Buy.Activated:Fire() STEP(5) test("bought", coins() == c - 1500 and board.Buy.Text == "In your hand", coins() .. " " .. board.Buy.Text)
local n, core = mine() test("one open, one closed", n == 2, n) test("it glows", core ~= nil) local s = core and core:FindFirstChildOfClass("ParticleEmitter") test("only where you see it", core and core:FindFirstChildOfClass("PointLight").Enabled == (core.Transparency < 1))
c = coins() board.Thumb4.Activated:Fire() STEP(0.3) board.Buy.Activated:Fire() STEP(5) test("the leaf, too", coins() == c - 90 and board.Buy.Text == "In your hand", board.Buy.Text) local n, core = mine() test("this one doesn't glow", n == 2 and core == nil, n)
board.Thumb1.Activated:Fire() STEP(0.3) test("the old one is still yours", board.Buy.Text == "Use this one", board.Buy.Text) board.Buy.Activated:Fire() STEP(1) board.Thumb12.Activated:Fire() STEP(0.3) test("and so is the golden one", board.Buy.Text == "Use this one", board.Buy.Text) board.Buy.Activated:Fire() STEP(1)
UI.closeAll() STEP(1) HRP.CFrame = CFrame.new(-34, 8, 36) STEP(1)''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
