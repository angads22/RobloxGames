from play import *
import run
L.globals().REALBODY=run.REALBODY
x('''
local Rig = {} Rig.__index = Rig
function Rig.new(c)
	local r = setmetatable({held = false, kick = 0, stride = 0, char = c, torso = c.Torso, hrp = c.HumanoidRootPart, G = {a = 0}, wet = {x = 0}, out = {}, joints = {}}, Rig)
	for _, j in ipairs({"Root", "Head", "RArm", "LArm", "RLeg", "LLeg"}) do r.out[j], r.joints[j] = {0, 0, 0, 0, 0, 0}, {motor = {}, into = CFrame.new(), out = CFrame.new()} end
	return r
end
function Rig:hold(on) self.held = on end
function Rig:update(dt, act) self.kick = self.kick + dt * 6 * act.speed self.stride = self.stride + dt * 8 * act.speed self.mode = act.mode end
function Rig:swim() end function Rig:shelter() end function Rig:cut() end function Rig:setGear() end function Rig:bump() end function Rig:redraw() end
SAID = {}
local snd = setmetatable({scale = function(k) return k end, play = function(n) COUNT = COUNT or {} COUNT[n] = (COUNT[n] or 0) + 1 end}, {__index = function(t, k) local f = function() end rawset(t, k, f) return f end})
JUNGLE = {ready = true, calls = {}, on = false} -- the plants. A test says when the forest stands, and can look at what was asked for
local function asked(k) JUNGLE.calls[k] = (JUNGLE.calls[k] or 0) + 1 end
local plants = setmetatable({Q = {}, prepare = function(view, tiny) asked(tiny and "tiny" or "prepare") return JUNGLE.ready end, awake = function() return JUNGLE.on end, stands = function() return JUNGLE.on and JUNGLE.ready end,
	start = function() asked("start") JUNGLE.on = true end, stop = function() asked("stop") JUNGLE.on = false end}, {__index = function(t, k) local f = function() JUNGLE.calls[k] = (JUNGLE.calls[k] or 0) + 1 end rawset(t, k, f) return f end})
JUNGLE.Q = plants.Q
STUBS = {PuddleRig = not REALBODY and Rig or nil, PuddleSound = snd, PuddleJungle = plants}
for _, n in ipairs({"BoatServer", "PoseServer"}) do
	local s = Instance.new("Script") s.Name = n s.Parent = game:GetService("ServerScriptService")
	require(s)
end
PLAYER.Character = BODY(Vector3.new(-34, 9, 36))
workspace.CurrentCamera.CFrame = CFrame.lookAt(Vector3.new(-34, 12, 48), Vector3.new(-34, 9, 36))
print("puddles", nil)
local G = require(PLAYER.PlayerScripts.PuddleGuide)
local first = G.start
G.start = function(a) API = a first(a) end
G.none = (function(old) return function(a) API = a old(a) end end)(G.none)
task.spawn(function() require(PLAYER.PlayerScripts.PuddleCore) end)
STEP(6.2)
World = require(PLAYER.PlayerScripts.PuddleWorld) Guide = require(PLAYER.PlayerScripts.PuddleGuide) Fish = require(PLAYER.PlayerScripts.PuddleFish) Boat = require(PLAYER.PlayerScripts.PuddleBoat) UI = require(PLAYER.PlayerScripts.PuddleUI)
print("isles", #World.isles, "puddles", #World.puddles, "holes", #World.holes, "chests", #World.chests, "guide on", Guide.active)
''')
x('''
HRP = PLAYER.Character.HumanoidRootPart
LASTSAID = nil
function talk() local s = Guide.hint return s end
function flat(a, b) return ((a - b) * Vector3.new(1, 0, 1)).Magnitude end
function aimAt(p, v) local d = p - HRP.Position if not v then d = d * Vector3.new(1, 0, 1) end if d.Magnitude > 0.1 then BOT.look = d.Unit end end
-- one tick of the player: looks at what the game shows and does it
local input = game:GetService("ReplicatedStorage").PuddleInput
local core = {}
TICK = 0
function saying() local g = PLAYER.PlayerGui:FindFirstChild("Says") if g and g.Enabled then for _, d in ipairs(g:GetDescendants()) do if d:IsA("TextLabel") and #d.Text > 2 then return d.Text end end end return nil end
function lean() local l = UI.root.Lean if l.Visible then for _, d in ipairs(l:GetDescendants()) do if d._c == "TextLabel" and #d.Text > 2 then return d.Text end end end end
''')
