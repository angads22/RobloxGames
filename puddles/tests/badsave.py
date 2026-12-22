# what can go wrong while the game opens your save
import sys
import uitest
from uitest import *
w=sys.argv[1]
SAVED='''{User_1 = {bag = {}, boats = {Driftwood = true, Upbrella = true}, coins = 500, done = {gift = true, tutorial = true}, isles = {Maple = true}, umbrella = "Reef", umbrellas = {Old = true, Reef = true}}}'''
PRE={'fail':'STORE.fail = 99 STORE.data = '+SAVED,'slow':'STORE.wait = 14 STORE.data = '+SAVED,'lag':'LAG = 0.4 STORE.data = '+SAVED,'silent':'SILENT = true STORE.data = '+SAVED,'unpublished':'UNPUBLISHED = true','late':'STORE.wait = 55 STORE.data = '+SAVED}
old=uitest.client
def client():
    L=old(); L.execute(PRE[w]); return L
uitest.client=client
import play
if w=='silent': # the save script never answers
    play.x('local f = METHODS local r = game:GetService("ReplicatedStorage") NOANSWER = true')
from play1 import *
x('''for k = 1, 120 do if not UI.gui:FindFirstChild("Curtain") then break end STEP(0.5) end print("curtain gone at", os.clock()) STEP(0.2) print("card:", UI.root.Arrive.Visible, UI.root.Arrive:GetChildren()[1].Text, "|", UI.root.Arrive:GetChildren()[2].Text) STEP(1) print("tutorial:", Guide.active, "coins", UI.root.Corner.Coins.Text)''')
if w=='fail':
    x('''UI.gui.Skip.Activated:Fire() STEP(4) print("after skipping: coins", UI.root.Corner.Coins.Text) STORE.fail = 0 STEP(200) game:GetService("Players").PlayerRemoving:Fire(PLAYER) STEP(2) print("the real save:", SHOW(STORE.data.User_1))''')
if w=='late': x('STEP(40) print("later: coins", UI.root.Corner.Coins.Text, "tutorial", Guide.active) UI.gui.Skip.Activated:Fire() STEP(4) print("then: coins", UI.root.Corner.Coins.Text, SHOW(Boat.have))')
if w=='lag':
    x('''local PPS = game:GetService("ProximityPromptService")
    for _, i in ipairs(World.isles) do if i.key == "Home" then PPS.PromptTriggered:Fire(i.prompt) end end STEP(0.5) local b = UI.root.Boats.Board
    HRP.CFrame = CFrame.new(-78, 9, 20) STEP(0.3) b.Thumb3.Activated:Fire() STEP(0.2) print("boat 3:", b.Buy.Text) b.Buy.Activated:Fire() for k = 1, 12 do STEP(0.1) if workspace.Fleet:GetChildren()[1] then print("bought and out after", k / 10, "s:", workspace.Fleet:GetChildren()[1].Name) break end end STEP(3) print("coins", UI.root.Corner.Coins.Text)
    -- a cheater's screen: thinks it has more than it has
    local S = require(PLAYER.PlayerScripts.PuddleSave) World.onChest(5000, Vector3.new(0, -20, 0)) STEP(0.2) print("screen says", UI.root.Big.Text) STEP(3) print("server corrected it to", UI.root.Corner.Coins.Text)
    PPS.PromptTriggered:Fire(workspace.World.Town:FindFirstChild("ShopPrompt", true)) STEP(0.5) b = UI.root.Shop.Board
    for i = 1, 3 do b["Thumb" .. i].Activated:Fire() STEP(0.05) b.Buy.Activated:Fire() STEP(0.05) end STEP(2) for i = 1, 3 do b["Thumb" .. i].Activated:Fire() STEP(0.05) print("umbrella", i, b.Buy.Text) end print("coins", UI.root.Corner.Coins.Text)''')
