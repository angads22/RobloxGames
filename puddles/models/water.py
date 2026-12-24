# White water: streaks for the falls, foam, mist and light rays. Only numbers, no Blender scene needed
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
n = 1024
def pic(name, rgb, a): save(name, np.dstack([np.broadcast_to(np.asarray(rgb, np.float32), a.shape + (3,)) if np.ndim(rgb) == 1 else rgb, a]))
long, thin, clump = fbm(n, 1, 26, 1.3, 2.0), fbm(n, 2, 110, 5, 1.6), fbm(n, 3, 5, 3, 2.2)
s = long * 0.62 + thin * 0.38 + clump * 0.55; a = smooth(-0.95, 1.35, s); shade = np.clip(0.80 + 0.20 * smooth(-0.5, 1.5, thin + long * 0.6), 0, 1)
pic('w_fall', np.dstack([shade * 0.955, shade * 0.985, shade]), np.clip(a ** 1.15, 0, 1)); say('fall', a.mean())
a2 = smooth(0.35, 1.9, long * 0.5 + thin * 0.65 + clump * 0.4); pic('w_spray', (1, 1, 1), a2); say('spray', a2.mean())
w = (fbm(n, 4, 4, 4, 2) * 0.30, fbm(n, 5, 4, 4, 2) * 0.30); f1, f2, _ = cells(n, 6, 9, w); g1, g2, _ = cells(n, 7, 24, w); lace = np.maximum(1 - smooth(0.02, 0.22, f2 - f1), 0.75 * (1 - smooth(0.02, 0.26, g2 - g1))); patch = smooth(-0.9, 1.2, fbm(n, 8, 5, 5, 2)); pic('w_foam', (1, 1, 1), np.clip(lace * (0.25 + 0.9 * patch) + smooth(1.0, 2.2, fbm(n, 9, 12, 12, 2)) * 0.8, 0, 1)); say('foam')
# mist: 4 x 4 pictures of one slowly turning puff
q = 256; y, x = (np.mgrid[0:q, 0:q] + 0.5) / q * 2 - 1; r = np.hypot(x, y); sheet = np.zeros((n, n), np.float32); A, B = fbm(q, 10, 2.6, 2.6, 2.4), fbm(q, 11, 2.6, 2.6, 2.4); C, D = fbm(q, 12, 7, 7, 2.0), fbm(q, 13, 7, 7, 2.0)
for i in range(16):
    t = i / 16 * math.tau; f = (A * math.cos(t) + B * math.sin(t)) * 0.75 + (C * math.cos(t * 2) + D * math.sin(t * 2)) * 0.3; v = np.clip(smooth(0.98, 0.1, r + f * 0.16) * (0.62 + 0.26 * f), 0, 1) * smooth(1.0, 0.8, r); row, col = 3 - i // 4, i % 4; sheet[row * q:(row + 1) * q, col * q:(col + 1) * q] = v
pic('w_mist', (1, 1, 1), sheet); say('mist', sheet.mean())
q = 256; y, x = (np.mgrid[0:q, 0:q] + 0.5) / q * 2 - 1; r = np.hypot(x, y); pic('w_dot', (1, 1, 1), np.clip(smooth(1, 0, r) ** 2.2, 0, 1))
save('sheet_water', np.hstack([np.array([0.10, 0.20, 0.22]) * (1 - i[::2, ::2, 3:]) + i[::2, ::2, :3] * i[::2, ::2, 3:] for i in (load(os.path.join(OUT, k + '.png')) for k in ('w_fall', 'w_spray', 'w_foam', 'w_mist'))]))
