# visit 1: tutorial, shopping, islands. visit 2: a new game that opens the save of visit 1
import sys,json
import uitest,tempfile,os
KEEP=os.path.join(tempfile.gettempdir(),'puddles_save.txt')
from uitest import *
import subprocess
if len(sys.argv)>1 and sys.argv[1]=='back':
    keep=open(KEEP).read()
    old=uitest.client
    def client():
        L=old(); L.execute('STORE.data = '+keep); return L
    uitest.client=client
    from play1 import *
    print('opened:',L.eval('SHOW(STORE.data)'))
    x('''for k = 1, 40 do if not UI.gui:FindFirstChild("Curtain") then break end STEP(0.5) end print("curtain gone at", os.clock()) print("card:", UI.root.Arrive:GetChildren()[1].Text, "|", UI.root.Arrive:GetChildren()[2].Text)
    STEP(1)
    local seen = {} for _, i in ipairs(World.isles) do if i.seen then seen[#seen + 1] = i.key end end
    print("tutorial running:", Guide.active, "coins", UI.root.Corner.Coins.Text, "seen:", table.concat(seen, " "), "boats:", SHOW(Boat.have), "boat in the water:", #workspace.Fleet:GetChildren())
    local n = 0 for i = 2, 8 do local f = UI.root.Hotbar["Catch" .. i] if f:FindFirstChildOfClass("ViewportFrame") then n = n + 1 end end print("catches shown:", n, "corner visible:", UI.root.Corner.Visible)
    local PPS = game:GetService("ProximityPromptService")
    PPS.PromptTriggered:Fire(workspace.World.Town:FindFirstChild("ShopPrompt", true)) STEP(0.5) local b = UI.root.Shop.Board
    for i = 1, 3 do b["Thumb" .. i].Activated:Fire() STEP(0.1) print("umbrella", i, b.Buy.Text) end UI.closeAll()
    for _, i in ipairs(World.isles) do if i.key == "Home" then PPS.PromptTriggered:Fire(i.prompt) end end STEP(0.5) b = UI.root.Boats.Board
    for i = 1, 3 do b["Thumb" .. i].Activated:Fire() STEP(0.1) print("boat", i, b.Buy.Text) end
    HRP.CFrame = CFrame.new(-78, 9, 20) STEP(0.3) b.Thumb1.Activated:Fire() STEP(0.1) b.Buy.Activated:Fire() STEP(2) print("in the water:", workspace.Fleet:GetChildren()[1] and workspace.Fleet:GetChildren()[1].Name)
    local c0 = UI.root.Corner.Coins.Text HRP.CFrame = CFrame.new(World.shore(World.Maple)) STEP(4) print("maple again:", c0, "->", UI.root.Corner.Coins.Text, UI.root.Arrive:GetChildren()[2].Text)
    HRP.CFrame = CFrame.new(World.shore(World.Keys)) STEP(4) print("keys, new:", c0, "->", UI.root.Corner.Coins.Text, UI.root.Arrive:GetChildren()[2].Text)
    STEP(1) print("server says:", SHOW(STORE.data.User_1)) game:GetService("Players").PlayerRemoving:Fire(PLAYER) STEP(1) print("saved:", SHOW(STORE.data.User_1), "lock", STORE.data.User_1.lock)''')
else:
    from bot import *
    for k in range(16):
        if not x('STEP(3)') or not L.eval('Guide.active'): break
    show('tutorial done'); x('BOTON = false')
    x('''STEP(2) print("server:", SHOW(STORE.data.User_1))
    local G = require(game:GetService("ReplicatedStorage").PuddleGoods)
    -- some riches the honest way: catches told to the server like the game does
    local S = require(PLAYER.PlayerScripts.PuddleSave)
    for k = 1, 4 do S.tell("catch", "Stormray", 40) STEP(5) end S.tell("sell") STEP(2) print("coins", UI.root.Corner.Coins.Text)
    local PPS = game:GetService("ProximityPromptService")
    PPS.PromptTriggered:Fire(workspace.World.Town:FindFirstChild("ShopPrompt", true)) STEP(0.5) local b = UI.root.Shop.Board
    b.Thumb2.Activated:Fire() STEP(0.2) b.Buy.Activated:Fire() STEP(2) print("umbrella 2:", b.Buy.Text, "coins", UI.root.Corner.Coins.Text) b.Thumb3.Activated:Fire() STEP(0.2) print("umbrella 3:", b.Buy.Text) b.Buy.Activated:Fire() STEP(1) print(UI.root.Big.Text, b.Buy.Text) UI.closeAll()
    if Boat.riding then local h = PLAYER.Character.Humanoid h.SeatPart.Occupant = nil h.Sit = false end
    for _, i in ipairs(World.isles) do if i.key == "Home" then PPS.PromptTriggered:Fire(i.prompt) end end STEP(0.5) b = UI.root.Boats.Board
    HRP.CFrame = CFrame.new(-78, 9, 20) STEP(0.3) b.Thumb2.Activated:Fire() STEP(0.2) print("boat 2:", b.Buy.Text) b.Buy.Activated:Fire() STEP(2) print("coins", UI.root.Corner.Coins.Text, "boat out:", workspace.Fleet:GetChildren()[1].Name)
    for _, k in ipairs({"Maple", "Town"}) do HRP.CFrame = CFrame.new(World.shore(World[k])) STEP(4) print(k, UI.root.Corner.Coins.Text, UI.root.Arrive:GetChildren()[2].Text) end
    STEP(3) print("server:", SHOW(STORE.data.User_1)) game:GetService("Players").PlayerRemoving:Fire(PLAYER) STEP(1) print("saved:", SHOW(STORE.data.User_1), "lock", STORE.data.User_1.lock)''')
    L.execute('function LIT(v) if type(v) == "table" then local o = {} for k, q in pairs(v) do o[#o + 1] = "[" .. (type(k) == "string" and ("%q"):format(k) or k) .. "] = " .. LIT(q) end return "{" .. table.concat(o, ", ") .. "}" end return type(v) == "string" and ("%q"):format(v) or tostring(v) end')
    open(KEEP,'w').write(L.eval('LIT(STORE.data)'))
