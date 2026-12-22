from bot import *
import sys
w=sys.argv[1]
if w=='skipmid': # skip while waiting between steps, then play on
    x('STEP(8)'); show('before'); x('UI.gui.Skip.Activated:Fire() STEP(1)'); show('after skip'); x('STEP(4)'); show('later')
elif w=='skipfight': # skip while holding a fish underwater
    x('STEP(13.4)'); show('before'); x('UI.gui.Skip.Activated:Fire() BOTON = false STEP(1)'); show('after skip'); x('STEP(12)'); show('later'); 
elif w=='idle':
    x('BOTON = false'); 
    for k in range(9): x('STEP(10) note("plop", saying() or lean())'); 
    log(); show('idle 90 s')
elif w=='wrong':
    x('STEP(8.4) BOTON = false BOT.look = Vector3.new(1, 0, 0.2).Unit BOT.move = BOT.look')
    for k in range(20): x('STEP(0.5) note("plop", saying() or lean())')
    log(); show('walked away')
elif w=='die':
    x('STEP(9)'); show('before')
    x('''PLAYER.Character.Humanoid.Health = 0 PLAYER.Character.Humanoid.Died:Fire() STEP(2) PLAYER.Character:Destroy()
    local b = BODY(Vector3.new(-34, 9, 36)) PLAYER.Character = b HRP = b.HumanoidRootPart PLAYER.CharacterAdded:Fire(b)''')
    for k in range(16):
        if not x('STEP(3)') or not L.eval('Guide.active'): break
    log(); show('after dying')
elif w=='all':
    for k in range(16):
        if not x('STEP(3)') or not L.eval('Guide.active'): break
    show('tutorial done')
