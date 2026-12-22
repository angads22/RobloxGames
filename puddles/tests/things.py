from bot import *
import sys
w=sys.argv[1]
x('BOTON = false for k = 1, 60 do if UI.gui:FindFirstChild("Skip") and UI.gui.Skip.Visible then break end STEP(0.5) end UI.gui.Skip.Activated:Fire() STEP(4)')
V='Vector3.new'
if w=='shop':
    x('''EARN = function() require(PLAYER.PlayerScripts.PuddleSave).tell("catch", "Old Trenchlight", 160) STEP(6.5) end EARN() EARN()
    local PPS = game:GetService("ProximityPromptService")
    local shop = workspace.World.Town:FindFirstChild("ShopPrompt", true)
    print("town shop prompt:", shop and shop.ActionText, shop and shop.ObjectText)
    PPS.PromptTriggered:Fire(shop) STEP(1)
    print("open window:", UI.anyOpen())
    local b = UI.root.Shop.Board
    b.Thumb2.Activated:Fire() STEP(0.3) print("button says:", b.Buy.Text) b.Buy.Activated:Fire() STEP(0.5) print("then:", b.Buy.Text, "coins", UI.root.Corner.Coins.Text)
    b.Thumb3.Activated:Fire() STEP(0.3) print("button says:", b.Buy.Text) b.Buy.Activated:Fire() STEP(3) print("then:", b.Buy.Text, "coins", UI.root.Corner.Coins.Text)
    b.Thumb1.Activated:Fire() STEP(0.3) print("button says:", b.Buy.Text) b.Buy.Activated:Fire() STEP(0.5) print("then:", b.Buy.Text)
    UI.closeAll() STEP(0.5) print("open:", UI.anyOpen())
    EARN()
    for _, i in ipairs(World.isles) do if i.key == "Home" then PPS.PromptTriggered:Fire(i.prompt) end end STEP(0.5) print("open window:", UI.anyOpen())
    b = UI.root.Boats.Board
    for n = 1, 3 do b["Thumb" .. n].Activated:Fire() STEP(0.2) print("boat", n, b.Buy.Text) end
    HRP.CFrame = CFrame.new(-78, 9, 20) STEP(0.5)
    b.Thumb2.Activated:Fire() STEP(0.2) b.Buy.Activated:Fire() STEP(3) print("bought, coins", UI.root.Corner.Coins.Text, "open", UI.anyOpen(), "boat out:", workspace.Fleet:GetChildren()[1] and workspace.Fleet:GetChildren()[1].Name, #workspace.Fleet:GetChildren())''')
elif w=='sail':
    x('''HRP.CFrame = CFrame.new(-78, 9, 20) STEP(1)
    local b = workspace.Fleet:GetChildren()[1] print("boat", b and b.Name)
    b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5) print("riding", Boat.riding, "hint:", UI.root.Hint.Text)
    BOT.throttle, BOT.steer = 1, 0''')
    # steer towards each island in turn
    import math
    for key in ['Town','Court','Bonesand','Keys','Cinder','Wreck','Maple','Pinewatch','Frostbell','Mire']:
        x('''local i = World["%s"] local t = os.clock() local bumps = 0
        local goal = i.dock.Position local near = 1e9
        while os.clock() - t < 45 do
            local p = Boat.model.PrimaryPart.Position
            local d = (goal - p) * Vector3.new(1, 0, 1)
            near = math.min(near, d.Magnitude)
            if d.Magnitude < 40 then break end
            local want = math.atan(-d.X, -d.Z)
            local e = (want - Boat.heading + math.pi) %% (2 * math.pi) - math.pi
            BOT.steer = math.clamp(-e * 2, -1, 1)
            BOT.look = Vector3.new(-math.sin(Boat.heading), -0.2, -math.cos(Boat.heading)).Unit
            STEP(0.25)
            if d.Magnitude > 260 then -- jump ahead, the open sea is the same everywhere
                local to = p + d.Unit * (d.Magnitude - 250)
                Boat.model.PrimaryPart.CFrame = CFrame.new(to) * Boat.model.PrimaryPart.CFrame.Rotation
            end
        end
        print(("%%-10s closest %%.0f in %%.0f s | card: %%s / %%s | coins %%s | seen %%s | gui says %%s"):format("%s", near, os.clock() - t, UI.root.Arrive.Visible and UI.root.Arrive:GetChildren()[1].Text, UI.root.Arrive:GetChildren()[2].Text, UI.root.Corner.Coins.Text, tostring(i.seen or false), tostring(lean() or "-")))
        if Guide.active then UI.gui.Skip.Activated:Fire() STEP(0.3) end'''%(key,key))
    x('BOT.throttle = 0 UI.openMap(true) STEP(1.2) print("map:", UI.mapOpen())')
elif w=='dive':
    x('''HRP.CFrame = CFrame.new(-78, 9, 20) STEP(1)
    local b = workspace.Fleet:GetChildren()[1] b.Seat.HopIn.Triggered:Fire(PLAYER) STEP(0.5)
    -- sail somewhere with a good depth
    local spot
    for a = 0, 6.2, 0.1 do for d = 120, 330, 10 do local x, z = math.cos(a) * d, math.sin(a) * d local f = SIM.floor(x, z) local _, off = World.nearest(Vector3.new(x, 0, z)) if f < -30 and f > -48 and off > 55 and not spot then spot = Vector3.new(x, 0.2, z) end end end
    print("spot", spot, SIM.floor(spot.X, spot.Z))
    Boat.model.PrimaryPart.CFrame = CFrame.new(spot) * Boat.model.PrimaryPart.CFrame.Rotation''')
    x('''STEP(45) note("plop", lean() or saying()) print("guide", Guide.active, lean())''')
    x('''
    DIVEBOT = function()
        local h = Guide.hint or ""
        note("plop", lean() or saying()) note("hint", h) note("big", UI.root.Big.Text)
        local pos = HRP.Position
        BOT.move = Vector3.new(0, 0, 0)
        if h:match("hop out") then if not HOPAT then HOPAT = os.clock() + 1 end if os.clock() > HOPAT and Boat.riding then BOT.jump = true end return end
        BOT.jump = false
        local chest, best for _, c in ipairs(World.chests) do local d = (c.at - pos).Magnitude if not c.open and (not best or d < best) then chest, best = c, d end end
        if h:match("Look down") then aimAt(chest.at, true) BOT.move = Vector3.new(1, 0, 0)
        elseif h:match("chest") then
            if best > 6 then aimAt(chest.at + Vector3.new(0, 2, 0), true) BOT.move = Vector3.new(1, 0, 0) elseif chest.prompt then chest.prompt.Triggered:Fire(PLAYER) end
        elseif h:match("swim up") then BOT.look = Vector3.new(0.05, 1, 0).Unit BOT.move = Vector3.new(1, 0, 0) end
    end
    RUN.PreSimulation:Connect(function() DIVEBOT() end)''')
    for k in range(20):
        if not x('STEP(3)') or not L.eval('Guide.active'): break
    log(); show('lesson over')
elif w=='town':
    x('''HRP.CFrame = CFrame.new(workspace.World.Town:GetAttribute("Frame") * Vector3.new(74, 8.2, 2)) BOT.look = Vector3.new(-1, -0.2, 0).Unit
    for k = 1, 24 do
        STEP(1)
        local g = PLAYER.PlayerGui:FindFirstChild("TownSays")
        if g and g.Enabled then for _, d in ipairs(g:GetDescendants()) do if d:IsA("TextLabel") and #d.Text > 2 then note("someone", d.Text) end end end
        if k % 3 == 0 then HRP.CFrame = CFrame.new(workspace.World.Town:GetAttribute("Frame") * (({Vector3.new(58, 8.2, 24), Vector3.new(58, 8.2, -30), Vector3.new(90, 8.2, -30), Vector3.new(104, 8.2, 0), Vector3.new(142, 7, 0), Vector3.new(-80, 31, 4), Vector3.new(70, 8, 22), Vector3.new(80, 8, 28)})[k // 3])) end
    end
    local n = 0 for _, m in ipairs(workspace:GetChildren()) do if m.Name:match("^Folk_") then n = n + 1 end end print("people out:", n)''')
    log(); show('town')
elif w=='rainout':
    x('''local p for _, q in ipairs(World.puddles) do if q.isle.key == "Maple" and q.n == 1 then p = q end end
    HRP.CFrame = CFrame.new(p.up.Position + Vector3.new(0, 3.4, 0)) for k = 1, 90 do if API.state() == "below" then break end HRP.CFrame = CFrame.new(p.up.Position + Vector3.new(0, 3.4, 0)) STEP(0.1) end
    print("in", API.state()) local t = os.clock()
    while API.state() == "below" and os.clock() - t < 100 do STEP(0.5) note("big", UI.root.Big.Text) note("clock", UI.root.Corner.Rain.Text:sub(1, 3)) end
    print("washed up after", os.clock() - t, tostring(HRP.Position), "ground there", UI.root.Big.Text, "breath", UI.root.Breath.Visible) STEP(14) print("rain again?", UI.root.Corner.Rain.Text, UI.root.Big.Text)''')
    log(12)
elif w=='toys':
    x('''local i = World.Cinder HRP.CFrame = CFrame.new(i.at + Vector3.new(-24, 34, -28)) BOT.look = Vector3.new(1, -0.1, 0.3).Unit
    for k = 1, 14 do STEP(0.25) print(("%.2f"):format(os.clock()), tostring(HRP.Position - i.at), UI.root.Big.Text) end
    local s for _, p in ipairs(workspace.World.Cinder.Top.Props:GetChildren()) do if p.Name == "Steam" then s = p end end print("steam", tostring(s.Position), s.Transparency) STEP(1) print("steam", tostring(s.Position), s.Transparency)
    local f = World.Frostbell HRP.CFrame = CFrame.new(f.at + Vector3.new(34, 64, -40)) STEP(3)
    local rope for _, p in ipairs(workspace.World.Frostbell.Top.Props:GetChildren()) do if p:FindFirstChild("RingBell") then rope = p end end
    local before = rope.CFrame
    game:GetService("ProximityPromptService").PromptTriggered:Fire(rope.RingBell) STEP(0.4) print("bell moved", (rope.CFrame.p - before.p).Magnitude, UI.root.Big.Text) STEP(9) print("back in place", (rope.CFrame.p - before.p).Magnitude, "coins", UI.root.Corner.Coins.Text)
    game:GetService("ProximityPromptService").PromptTriggered:Fire(rope.RingBell) STEP(3) print("second ring, coins", UI.root.Corner.Coins.Text)''')
