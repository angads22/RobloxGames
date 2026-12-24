# Draws the jungle island from its formula (src/shared/JungleMap.luau), without Studio: a map from above and a look from the camp.
# python3 tools/jungle_map.py [studs per pixel] [out folder]     Needs: pip install lupa numpy pillow
import os, sys, time
import numpy as np
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)) + '/'
sys.path.insert(0, HERE + '../tests')
import transpile
from lupa.lua54 import LuaRuntime
STEP = float(sys.argv[1]) if len(sys.argv) > 1 else 4
OUT = sys.argv[2] if len(sys.argv) > 2 else HERE + 'out'
os.makedirs(OUT, exist_ok=True)
lua = LuaRuntime(unpack_returned_tuples=True)
# the same noise Roblox has (Ken Perlin's table)
lua.execute('''
local p = {151,160,137,91,90,15,131,13,201,95,96,53,194,233,7,225,140,36,103,30,69,142,8,99,37,240,21,10,23,190,6,148,247,120,234,75,0,26,197,62,94,252,219,203,117,35,11,32,57,177,33,88,237,149,56,87,174,20,125,136,171,168,68,175,74,165,71,134,139,48,27,166,77,146,158,231,83,111,229,122,60,211,133,230,220,105,92,41,55,46,245,40,244,102,143,54,65,25,63,161,1,216,80,73,209,76,132,187,208,89,18,169,200,196,135,130,116,188,159,86,164,100,109,198,173,186,3,64,52,217,226,250,124,123,5,202,38,147,118,126,255,82,85,212,207,206,59,227,47,16,58,17,182,189,28,42,223,183,170,213,119,248,152,2,44,154,163,70,221,153,101,155,167,43,172,9,129,22,39,253,19,98,108,110,79,113,224,232,178,185,112,104,218,246,97,228,251,34,242,193,238,210,144,12,191,179,162,241,81,51,145,235,249,14,239,107,49,192,214,31,181,199,106,157,184,84,204,176,115,121,50,45,127,4,150,254,138,236,205,93,222,114,67,29,24,72,243,141,128,195,78,66,215,61,156,180}
local P = {} for i = 0, 511 do P[i] = p[(i & 255) + 1] end
local G = {[0]={1,1,0},{-1,1,0},{1,-1,0},{-1,-1,0},{1,0,1},{-1,0,1},{1,0,-1},{-1,0,-1},{0,1,1},{0,-1,1},{0,1,-1},{0,-1,-1},{1,1,0},{0,-1,1},{-1,1,0},{0,-1,-1}}
local floor = math.floor
local function g(h, x, y, z) local t = G[h & 15] return t[1] * x + t[2] * y + t[3] * z end
math.noise = function(x, y, z)
	y, z = y or 0, z or 0
	local fx, fy, fz = floor(x), floor(y), floor(z)
	local X, Y, Z = fx & 255, fy & 255, fz & 255
	x, y, z = x - fx, y - fy, z - fz
	local u, v, w = x * x * x * (x * (x * 6 - 15) + 10), y * y * y * (y * (y * 6 - 15) + 10), z * z * z * (z * (z * 6 - 15) + 10)
	local a = (P[X] + Y) & 255
	local aa, ab = (P[a] + Z) & 255, (P[a + 1] + Z) & 255
	local b = (P[X + 1] + Y) & 255
	local ba, bb = (P[b] + Z) & 255, (P[b + 1] + Z) & 255
	local x1, y1, z1 = x - 1, y - 1, z - 1
	local q, r = g(P[aa], x, y, z), g(P[ab], x, y1, z)
	local la, lb = q + u * (g(P[ba], x1, y, z) - q), r + u * (g(P[bb], x1, y1, z) - r)
	q, r = g(P[aa + 1], x, y, z1), g(P[ab + 1], x, y1, z1)
	local lc, ld = q + u * (g(P[ba + 1], x1, y, z1) - q), r + u * (g(P[bb + 1], x1, y1, z1) - r)
	local m = la + v * (lb - la)
	return m + w * (lc + v * (ld - lc) - m)
end
math.clamp = function(x, a, b) return x < a and a or x > b and b or x end
math.atan2 = function(y, x) return math.atan(y, x) end
math.round = function(x) return floor(x + 0.5) end
function __iter(t) local i = 0 return function() i = i + 1 if t[i] ~= nil then return i, t[i] end end end -- only lists in there
Vector3 = {new = function(x, y, z) return {X = x or 0, Y = y or 0, Z = z or 0} end}
''')
got = lua.eval('string.format("%.6f %.6f %.6f %.6f %.6f", math.noise(0.31, 5.13, 0.77), math.noise(-1.27, 2.7, 3.91), math.noise(12.345, 8.7, -7.89), math.noise(100.51, 31.7, 45.25), math.noise(-0.4, 0.37, -300.6))')
assert all(abs(float(a) - b) < 1e-4 for a, b in zip(got.split(), (0.027166, 0.424516, -0.278827, -0.110989, -0.083882))), got # what Studio says
M = lua.execute(transpile.convert(open(HERE + '../src/shared/JungleMap.luau').read()))
lua.globals().M = M
scan = lua.eval('''function(x0, z, step, n)
	local o = {}
	for i = 0, n - 1 do
		local x = x0 + i * step
		local h, near, which, path, d = M.ground(x, z)
		local f = d > 12 and h > 2.5 and M.forest(x, z, near, path) or 0
		o[#o + 1] = h o[#o + 1] = near < 0 and which and which.level or -99 o[#o + 1] = path o[#o + 1] = d o[#o + 1] = f
	end
	return o
end''')
R = 760
n = int(2 * R / STEP)
t = time.time()
rows = []
for j in range(n):
	rows.append(list(scan(-R, -R + j * STEP, STEP, n).values()))
A = np.array(rows, float).reshape(n, n, 5)
H, W, P, D, F = (A[..., k] for k in range(5))
print('%d x %d samples in %.1f s' % (n, n, time.time() - t))
wet = (W > -90) & (W > H)
sea = (H < 0) & ~wet
land = ~sea & ~wet
print('highest %.0f, land %.0f %% of the square, about %.0f x %.0f studs' % (H.max(), land.mean() * 100, STEP * np.any(~sea, 0).sum(), STEP * np.any(~sea, 1).sum()))
gz, gx = np.gradient(H, STEP)
slope = np.hypot(gx, gz)
light = np.clip((0.55 * -gx + 0.45 * -gz + 1.0) / np.sqrt(1 + slope ** 2), 0, 1.8)
col = np.zeros((n, n, 3))
def paint(mask, c): col[mask] = c
paint(land, (118, 148, 78))
paint(land & (F > 0.35), (64, 104, 54))
paint(land & (F > 0.75), (44, 82, 44))
paint(land & (slope > 0.95), (128, 122, 112))
paint(land & (H > 175) & (slope < 1.5), (238, 242, 248))
paint(land & (D < 60) & (H < 6), (226, 208, 160))
paint(land & (P < 5), (150, 112, 74))
img = col * light[..., None]
img[wet] = (64, 150, 170)
deep = np.clip(-H / 27, 0, 1)
img[sea] = ((1 - deep)[..., None] * np.array((90, 190, 200)) + deep[..., None] * np.array((30, 110, 160)))[sea]
im = Image.fromarray(np.clip(img, 0, 255).astype('uint8'))
k = max(1, round(1000 / n))
im = im.resize((n * k, n * k), Image.BILINEAR)
d = ImageDraw.Draw(im)
def at(x, z): return ((x + R) / STEP * k, (z + R) / STEP * k)
def mark(x, z, s, c=(255, 255, 255)):
	a, b = at(x, z)
	d.ellipse((a - 4, b - 4, a + 4, b + 4), fill=c, outline=(0, 0, 0))
	d.text((a + 7, b - 6), s, fill=(255, 255, 255), stroke_width=2, stroke_fill=(0, 0, 0))
for name in ('CAMP', 'GATE', 'TOWER', 'MEADOW', 'PEAK', 'BRIDGE', 'REST'): mark(M[name].x, M[name].z, name.lower())
for f in M.FALLS.values(): mark(f.x, f.z, 'fall ' + f.key, (120, 220, 255))
for s in range(-700, 701, 100):
	a, b = at(s, s)
	d.text((a, 2), str(s), fill=(255, 255, 0)); d.text((2, b), str(s), fill=(255, 255, 0))
im.save(OUT + '/jungle_map.png')
# a cut from south to north through the camp and the big fall
ground = lua.eval('function(x, z) local h, near, w = M.ground(x, z) return h, near < 0 and w and w.level or -99 end')
def cut(name, a, b, m=500):
	c = Image.new('RGB', (1000, 360), (200, 225, 240)); q = ImageDraw.Draw(c)
	L = np.hypot(b[0] - a[0], b[1] - a[1])
	for i in range(1000):
		u = i / 999
		h, w = ground(a[0] + (b[0] - a[0]) * u, a[1] + (b[1] - a[1]) * u)
		y = lambda v: 330 - v * 1000 / L
		if w > h: q.line((i, y(w), i, y(h)), fill=(70, 150, 200))
		elif h < 0: q.line((i, y(0), i, y(h)), fill=(40, 120, 170))
		q.line((i, y(h), i, 360), fill=(110, 90, 70) if h < 175 else (240, 240, 250))
	c.save(OUT + '/' + name)
cut('jungle_cut.png', (64, 640), (-46, -640))
