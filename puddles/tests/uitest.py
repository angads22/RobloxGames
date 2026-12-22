from transpile import convert
from lupa import lua54
import run
def client():
    L=lua54.LuaRuntime(unpack_returned_tuples=True)
    for f in ('roblox','uimock','store'): L.execute(run.here(f+'.lua'))
    L.globals().SRC=L.table_from({k:convert(run.read(k).replace('end).CFrame *= C(0, 0.5, 0.5) * A(rad(9), 0, 0)','end)\n\tm.Hat.CFrame *= C(0, 0.5, 0.5) * A(rad(9), 0, 0)')) for k in run.MODS})
    L.execute(run.here('setup.lua').replace('local kit = Instance','kit = Instance'))
    L.execute(run.here('client.lua'))
    return L
