# the fish book (PuddleBook)
from bot import *
x('''
GOOD, BAD = 0, 0
S = PLAYER.PlayerScripts Book = require(S.PuddleBook) Save = require(S.PuddleSave) Goods = require(game:GetService("ReplicatedStorage").PuddleGoods) V = Vector3.new
function test(what, ok, more) if ok then GOOD = GOOD + 1 else BAD = BAD + 1 end print((ok and "  ok     " or "  WRONG  ") .. what .. (more ~= nil and "  (" .. tostring(more) .. ")" or "")) end
local shout = UI.shout UI.shout = function(m, c) SHOUT = m return shout(m, c) end
f, button = UI.root.Book, UI.MapButton.Parent.BookButton board, side = f.Board, f.Board.Side KINDS = 0 for _ in pairs(Goods.FISH) do KINDS = KINDS + 1 end
function cells() local l = {} for _, c in ipairs(board:GetChildren()) do if c:FindFirstChild("Count") then l[#l + 1] = c end end return l end
function fish(name, kg) Save.tell("catch", name, kg) STEP(0.3) end
KEY = game:GetService("ReplicatedStorage").PuddleInput.Book
''')
def t(name,code):
    print(name)
    if not x(code): L.execute('BAD = BAD + 1')
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end')
t('in the tutorial','test("no button yet", not button.Visible) KEY.Pressed:Fire() test("and no book", not f.Visible)')
x('UI.gui.Skip.Activated:Fire() STEP(6)')
t('an empty book','''
test("there's the button", button.Visible) button.Activated:Fire() STEP(1) test("open", f.Visible and UI.anyOpen() == "Book", UI.anyOpen()) test("every fish has its place", #cells() == KINDS and Goods.BOOK[#Goods.BOOK][1] == KINDS, #cells() .. " of " .. KINDS)
test("nothing in it", board.Total.Text == "0 of 28 kinds", board.Total.Text) test("a shadow", side.Title.Text == "???" and side.Caught.Text == "Not caught yet" and side.Fish.ImageColor3.R < 0.2, side.Title.Text) local bad, over for _, c in ipairs(cells()) do c.Activated:Fire() if #side.Home.Text < 8 or side.Title.Text ~= "???" or not c:FindFirstChild("Fish") then bad = c.Name end if c.Position.X.Offset + 64 > 516 or c.Position.Y.Offset + 64 > 384 then over = c.Name end end test("each one says where it lives", bad == nil, bad) test("all of them inside", over == nil, over)
for name, home in pairs({["Puddle Perch"] = "Under many islands", Stormray = "Under many islands, but there are only a few", Pennyfin = "Under Port Mizzle", ["Crown Ray"] = "Under the Sunken Court", Voidray = "In the blue holes out at sea", Sunscale = "In the Skyfall. It flies!", Soapfin = "In the Big Bath", Moonlamp = "In the Upfall"}) do board[name].Activated:Fire() if side.Home.Text ~= home then test(name, false, side.Home.Text) end end
KEY.Pressed:Fire() STEP(0.3) test("J closes it", not f.Visible and UI.anyOpen() == nil)''')
t('the first fish','''
fish("Puddle Perch", 1.23) test("news over the button", button.News.Visible and button.Dot.Visible, button.News.Text) STEP(4) test("not for long", not button.News.Visible and button.Dot.Visible) KEY.Pressed:Fire() STEP(0.5) test("it opens at the new one", side.Title.Text == "Puddle Perch", side.Title.Text) test("how many", side.Caught.Text == "Caught once" and board["Puddle Perch"].Count.Text == "x1", side.Caught.Text) test("how heavy", side.Best.Text == "Heaviest: 1.2 kg", side.Best.Text) test("what for", side.Worth.Text:match("^%d+ to %d+ coins$") ~= nil, side.Worth.Text)
test("in colour now", side.Fish.ImageColor3.R == 1 and board["Puddle Perch"].Fish.ImageColor3.R == 1 and board.Duskfin.Fish.ImageColor3.R < 0.2) test("one kind", board.Total.Text == "1 of 28 kinds", board.Total.Text) f.Close.Activated:Fire() STEP(0.3) test("closed, and seen", not f.Visible and not button.Dot.Visible)
STEP(6) fish("Puddle Perch", 0.6) test("no news for the second one", not button.News.Visible and not button.Dot.Visible) KEY.Pressed:Fire() STEP(0.3) test("caught twice, the heaviest stays", side.Caught.Text == "Caught 2 times" and side.Best.Text == "Heaviest: 1.2 kg", side.Caught.Text .. ", " .. side.Best.Text)''')
t('five kinds','''
local c for i, e in ipairs({{"Lanternfish", 2}, {"Duskfin", 5}, {"Pennyfin", 2}, {"Sunscale", 1}}) do STEP(6) SHOUT = nil c = Save.state.coins fish(e[1], e[2]) end test("the server pays 40", Save.state.coins - c == 40 + Goods.worth(Goods.FISH.Sunscale, 1), Save.state.coins - c) STEP(3.2) test("and tells you", SHOUT == "5 kinds in your fish book! +40 coins", SHOUT) test("the bar", math.abs(board.Track.Fill.Size.X.Scale - 5 / 28) < 0.01) STEP(6) SHOUT = nil fish("Sunscale", 1) STEP(3.2) test("only once", SHOUT == nil, SHOUT)''')
t('one window at a time','''
test("the book is open", f.Visible) UI.openMap(true) STEP(0.5) test("the map closes it", not f.Visible and UI.mapOpen()) button.Activated:Fire() STEP(0.5) test("and the other way round", f.Visible and not UI.mapOpen()) UI.MapButton.Parent.MovesButton.Activated:Fire() STEP(0.2) test("the wheel, too", not f.Visible) UI.closeAll() STEP(0.2) button.Activated:Fire() STEP(0.2) UI.closeAll() STEP(0.2) test("close everything", not f.Visible and UI.anyOpen() == nil)''')
print('PASSED',L.eval('GOOD'),'WRONG',L.eval('BAD'))
