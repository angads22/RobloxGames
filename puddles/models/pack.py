# Puts finished models into .glb files for Roblox.  WHAT=slice makes the first small test set
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
start(1)
import trees as T
W = os.environ.get('WHAT', 'slice').split(',')
def tile(k, i): # a small square with a ground picture on it. In Studio its pictures go into a terrain material
    o = uvmesh('g_' + k, [(i * 3, 0, 0), (i * 3 + 2, 0, 0), (i * 3 + 2, 2, 0), (i * 3, 2, 0)], [(0, 1, 2, 3)], [[(0, 0), (1, 0), (1, 1), (0, 1)]]); o.data.materials.append(T.mat(k)); return o
HAVE = ('conifer', 'jungle', 'ground', 'bark') # sheets that are on Roblox already
def camp(): import camp as C; return [o for f in C.PARTS.values() for o in f()]
FERN = [(0, 0, 1.0), (3.1, 1.2, 0.8), (1.0, -2.9, 0.7)]
SETS = {
    'ground1': lambda: [tile(k, i) for i, k in enumerate(('floor', 'path'))], 'ground2': lambda: [tile(k, i) for i, k in enumerate(('grass', 'pebble'))], 'ground3': lambda: [tile(k, i) for i, k in enumerate(('rock', 'rockmoss'))],
    'slice_fir': lambda: T.fir('fir_a', 1), 'slice_green': lambda: T.ferns('fern_a', 1, FERN) + T.cover('cover_a', 1) + T.bush('bush_b', 2, 3.4, 5.6, 44, ('broad2',), (2.2, 3.2)) + T.rhodo('rhodo', 4), 'slice_stone': lambda: [T.baked('boulder1'), T.baked('log1')],
    'trees': lambda: [o for k in T.TREES for low in (False, True) for o in T.tree(k, low)],
    'green': lambda: [T.far(k) for k in T.FAR] + T.banana('banana', 1) + T.split('split', 2) + T.vines('vines', 3) + T.reeds('reeds', 4) + T.bush('bush_a', 1, 5.0, 5.0, 46, ('broad1',), (3.0, 4.2)) + T.bush('bush_c', 3, 4.6, 4.2, 50, ('broad1',), (2.4, 3.4), 14) + T.ferns('fern_b', 2, [(0, 0, 1.15), (-3.4, 1.4, 0.85), (1.6, 3.6, 0.95), (3.8, -1.2, 0.75), (-1.2, -3.6, 0.9)], 3.8) + T.cover('cover_b', 2, 6.5, 24, 30, 5, 8) + T.cover('cover_c', 3, white=7, yellow=0),
    'stone1': lambda: [T.baked('boulder2'), T.baked('boulder3')], 'stone2': lambda: [T.baked('slab'), T.baked('log1'), T.baked('log2')], 'stone3': lambda: [T.baked('cliff1'), T.baked('cliff2'), T.baked('log3')],
    'camp': camp,
}
for w in W: clear(); T._M.clear(); print('INFO', json.dumps({w: export(w, SETS[w](), HAVE if w in ('trees', 'green', 'camp') else ())}))
