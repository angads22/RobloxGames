# Ground, rock and bark pictures that repeat without a seam. The ground is real geometry (soil, leaves, twigs, stones) seen from above
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import random
N = 1024
def soil(seed, dark, light, high=0.05, size=2.0): # bumpy earth
    n = 400; a, b = fbm(n, seed, 4, 4, 2.2), fbm(n, seed + 1, 22, 22, 1.8)
    h = a * high + b * high * 0.32; y, x = np.mgrid[0:n + 1, 0:n + 1]; hh = h[y % n, x % n]
    v = np.dstack([x / n * size, y / n * size, hh]).reshape(-1, 3)
    k = smooth(-1.6, 1.8, a + b * 0.8)[y % n, x % n].reshape(-1, 1); c = np.array(dark) * (1 - k) + np.array(light) * k
    B = Build(); i = (y[:-1, :-1] * (n + 1) + x[:-1, :-1]).ravel()
    B.add(v, [], np.zeros((len(v), 2)), c); B.f = np.stack([i, i + 1, i + n + 2, i + n + 1], 1).tolist()
    B.obj('Soil', paint('Soil', 0.95)); return h
def around(x, y, r, size): return [(x + i * size, y + j * size) for i in (-1, 0, 1) for j in (-1, 0, 1) if -r < x + i * size < size + r and -r < y + j * size < size + r]
def height(h, x, y, size): n = len(h); return h[int(y / size * n) % n, int(x / size * n) % n]
def litter(R, h, count, cols, L, wide, prof, size=2.0, lift=0.02, tilt=0.35):
    B = Build()
    for q in range(count):
        x, y, a, l = R.uniform(0, size), R.uniform(0, size), R.uniform(0, math.tau), L * R.uniform(0.6, 1.3)
        z = height(h, x, y, size) + lift * R.random() + q / count * lift
        up = (R.gauss(0, tilt), R.gauss(0, tilt), 1); c = np.array(R.choice(cols)) * R.uniform(0.65, 1.3)
        for X, Y in around(x, y, l, size): leaf(B, (X, Y, z), (math.cos(a), math.sin(a), 0), up, l, l * wide, c, prof, 5, R.uniform(-0.2, 0.35), 0.25, c * 0.7)
    B.obj('Litter', paint('Litter', 0.75))
def twigs(R, h, count, size=2.0, L=0.3, col=(0.1, 0.06, 0.035)):
    B = Build()
    for _ in range(count):
        x, y, a, l = R.uniform(0, size), R.uniform(0, size), R.uniform(0, math.tau), L * R.uniform(0.3, 1.5); r = R.uniform(0.002, 0.006); z = height(h, x, y, size) + r + 0.012; w = R.gauss(0, 0.2)
        for X, Y in around(x, y, l, size): tube(B, [(X + math.cos(a + w * t) * l * t, Y + math.sin(a + w * t) * l * t, z) for t in (0, 0.35, 0.7, 1)], [r, r, r * 0.8, r * 0.4], 5, c=np.array(col) * R.uniform(0.7, 1.8))
    B.obj('Twigs', paint('Twigs', 0.9))
def stones(R, h, count, rs, cols, size=2.0, sink=0.35):
    B = Build(); g = 7
    for _ in range(count):
        x, y, r, a = R.uniform(0, size), R.uniform(0, size), R.uniform(*rs) * R.uniform(0.5, 1), R.uniform(0, math.tau); s = (R.uniform(0.75, 1.3), R.uniform(0.7, 1.1), R.uniform(0.45, 0.75)); z = height(h, x, y, size)
        off = [R.uniform(0.86, 1.12) for _ in range(99)]; c = np.array(R.choice(cols)) * R.uniform(0.7, 1.25); v, f = [], []
        for i in range(g + 1):
            for k in range(12):
                p, t = i / g * math.pi, k / 12 * math.tau; q = off[(i * 12 + k) % 99] if 0 < i < g else 1
                X, Y = math.sin(p) * math.cos(t) * r * s[0] * q, math.sin(p) * math.sin(t) * r * s[1] * q
                v.append((X * math.cos(a) - Y * math.sin(a), X * math.sin(a) + Y * math.cos(a), math.cos(p) * r * s[2]))
        f = [(i * 12 + k, (i + 1) * 12 + k, (i + 1) * 12 + (k + 1) % 12, i * 12 + (k + 1) % 12) for i in range(g) for k in range(12)]
        for X, Y in around(x, y, r * 1.5, size): B.add(np.array(v) + (X, Y, z + r * s[2] * (0.5 - sink)), f, np.zeros((len(v), 2)), c)
    B.obj('Stones', paint('Stones', 0.6))
def blades(R, h, count, L, cols, size=2.0, w=0.006): # short grass or moss, seen from above
    B = Build()
    for _ in range(count):
        x, y, a, l = R.uniform(0, size), R.uniform(0, size), R.uniform(0, math.tau), L * R.uniform(0.5, 1.4); c = np.array(R.choice(cols)) * R.uniform(0.6, 1.35); z = height(h, x, y, size); lean = R.uniform(0.35, 1.0)
        for X, Y in around(x, y, l, size):
            d = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-d[1], d[0], 0]) * w; p = np.array([X, Y, z])
            B.add([p - s, p + s, p + d * l * lean * .5 + s * .8 + (0, 0, l * .5), p + d * l * lean * .5 - s * .8 + (0, 0, l * .5), p + d * l * lean + (0, 0, l * .62)], [(0, 1, 2, 3), (3, 2, 4)], [(0, 0)] * 5, np.array([c * .45, c * .45, c, c, c * 1.25]))
    B.obj('Blades', paint('Blades', 0.7))
def trefoil(R, h, count, r, cols, size=2.0):
    B = Build()
    for _ in range(count):
        x, y, a, q = R.uniform(0, size), R.uniform(0, size), R.uniform(0, math.tau), r * R.uniform(0.6, 1.3); z = height(h, x, y, size) + R.uniform(0.02, 0.07); c = np.array(R.choice(cols)) * R.uniform(0.7, 1.25)
        for X, Y in around(x, y, q * 1.2, size):
            for k in range(3): leaf(B, (X, Y, z), (math.cos(a + k * 2.094), math.sin(a + k * 2.094), 0.1), (R.gauss(0, .15), R.gauss(0, .15), 1), q, q * 1.05, c, lambda t: math.sin(min(t * 1.25, 1) * math.pi * 0.5) ** 0.8 * (1 if t < 0.8 else 1 - (t - 0.8) * 1.2), 6, 0.1, 0.15, c * 1.15)
    B.obj('Trefoil', paint('Trefoil', 0.6))
def shoot(name, size=2.0, gain=1.0, rough=(0.95, 0.6)):
    sky(1.15); col, nrm = top_view(size / 2, size / 2, size, size, N); lum = col[..., :3].mean(2)
    save(name + '_color', flat(col[..., :3]) * gain); save(name + '_normal', nrm[..., :3], True)
    save(name + '_rough', np.repeat((rough[0] + (rough[1] - rough[0]) * np.clip(lum * 2, 0, 1))[..., None], 3, 2), True); say(name, 'brightness %.2f' % lum.mean()); clear()
def flat(c, keep=0.25, k=3.5): # takes out the big light and dark patches, which would show as a pattern when the picture repeats
    n = len(c); y, x = np.fft.fftfreq(n)[:, None] * n, np.fft.rfftfreq(n)[None, :] * n; low = np.exp(-(np.hypot(x, y) / k) ** 2); low[0, 0] = 0; out = np.empty_like(c)
    for i in range(c.shape[2]): f = np.fft.rfft2(c[..., i]); out[..., i] = c[..., i] - np.fft.irfft2(f * low, s=(n, n)) * (1 - keep)
    return np.clip(out, 0, 1)
LANCE = lambda t: math.sin(math.pi * min(t ** 0.75, 1)) ** 0.9
start(64)
if 'floor' in os.environ.get('ONLY', 'floor'):
    BROWN = [(0.16, 0.075, 0.03), (0.24, 0.12, 0.045), (0.11, 0.055, 0.028), (0.3, 0.17, 0.07), (0.075, 0.045, 0.025)]
    R = random.Random(3); h = soil(5, (0.022, 0.014, 0.009), (0.075, 0.046, 0.028), 0.03); litter(R, h, 1500, BROWN, 0.13, 0.42, LANCE); litter(R, h, 2600, [(0.13, 0.065, 0.03), (0.2, 0.1, 0.045)], 0.1, 0.05, LANCE, lift=0.03); twigs(R, h, 130); trefoil(R, h, 60, 0.035, [(0.06, 0.14, 0.02), (0.1, 0.19, 0.03)]); shoot('floor')
    R = random.Random(7); h = soil(15, (0.05, 0.03, 0.019), (0.135, 0.088, 0.056), 0.02); stones(R, h, 330, (0.008, 0.04), [(0.14, 0.11, 0.085), (0.2, 0.17, 0.14), (0.09, 0.065, 0.045)]); litter(R, h, 130, BROWN, 0.09, 0.4, LANCE); litter(R, h, 700, [(0.1, 0.055, 0.03)], 0.08, 0.05, LANCE); twigs(R, h, 40, L=0.18); shoot('path')
    R = random.Random(11); h = soil(25, (0.02, 0.025, 0.008), (0.05, 0.05, 0.02), 0.035); G = [(0.075, 0.155, 0.02), (0.12, 0.21, 0.03), (0.17, 0.25, 0.045), (0.05, 0.11, 0.018)]; blades(R, h, 26000, 0.085, G); trefoil(R, h, 420, 0.036, [(0.075, 0.17, 0.025), (0.12, 0.23, 0.035)]); litter(R, h, 60, BROWN, 0.1, 0.4, LANCE, lift=0.07); shoot('grass')
    R = random.Random(13); h = soil(35, (0.03, 0.028, 0.024), (0.09, 0.08, 0.065), 0.02); G = [(0.16, 0.15, 0.135), (0.24, 0.215, 0.18), (0.1, 0.095, 0.09), (0.2, 0.155, 0.115), (0.3, 0.28, 0.25)]; stones(R, h, 900, (0.02, 0.06), G); stones(R, h, 90, (0.07, 0.15), G); shoot('pebble', rough=(0.75, 0.35))
# rock and bark from height alone
def rock(name, seed, moss):
    big, mid, fine = fbm(N, seed, 3, 3, 2.3), fbm(N, seed + 1, 14, 14, 1.9), fbm(N, seed + 2, 90, 90, 1.4)
    w = (fbm(N, seed + 3, 4, 4, 2) * 0.35, fbm(N, seed + 4, 4, 4, 2) * 0.35); f1, f2, who = cells(N, seed + 5, 5, w); g1, g2, _ = cells(N, seed + 6, 17, (w[0] * 2, w[1] * 2))
    crack = 1 - smooth(0.0, 0.09, f2 - f1); small = 1 - smooth(0.0, 0.10, g2 - g1)
    h = big * 0.5 + mid * 0.3 + who * 1.5 + fine * 0.07 - crack * 1.3 - small * 0.28; t = smooth(-2.2, 2.6, h + fine * 0.35 + (who - 0.5))
    c = ramp(t, [(0, (0.12, 0.105, 0.09)), (0.35, (0.29, 0.265, 0.23)), (0.65, (0.44, 0.41, 0.365)), (1, (0.62, 0.59, 0.54))]); warm = smooth(0.2, 1.6, fbm(N, seed + 7, 5, 5, 1.8))[..., None]; c = c * (1 - warm * 0.5) + c * np.array([1.12, 0.92, 0.7]) * warm * 0.5
    li = smooth(1.15, 1.7, fbm(N, seed + 8, 30, 30, 1.7))[..., None]; c = c * (1 - li * 0.6) + np.array([0.66, 0.67, 0.56]) * li * 0.6
    r = 0.82 - t * 0.12
    if moss:
        k = smooth(-0.35, 0.55, fbm(N, seed + 9, 4, 4, 2.0) + mid * 0.45 + moss - 1 + (h - h.mean()) * 0.25); fuzz = fbm(N, seed + 10, 160, 160, 1.0); lump = fbm(N, seed + 11, 34, 34, 1.7)
        mc = ramp(smooth(-1.8, 1.9, fuzz * 0.75 + lump), [(0, (0.12, 0.125, 0.045)), (0.45, (0.27, 0.275, 0.085)), (0.8, (0.41, 0.395, 0.13)), (1, (0.55, 0.52, 0.23))]); c = c * (1 - k[..., None]) + mc * k[..., None]; h = h * (1 - 0.6 * k) + k * (0.5 + lump * 0.32 + fuzz * 0.24); r = r * (1 - k) + 0.96 * k
    ao = np.clip(1 - crack * 0.45, 0, 1)[..., None]; save(name + '_color', flat(c * ao)); save(name + '_normal', bumps(h, 2.6), True); save(name + '_rough', np.repeat(r[..., None], 3, 2), True); say(name)
def bark(name, seed, deep, tones, moss=0.0):
    w = fbm(N, seed, 3, 2, 2.2); a = fbm(N, seed + 1, 15, 1.5, 2.0); b = fbm(N, seed + 2, 42, 4, 1.8); f = fbm(N, seed + 3, 170, 12, 1.4); x = np.arange(N)
    sh = (w * 14).astype(int); idx = (x[None, :] + sh) % N; row = np.arange(N)[:, None]; a, b = a[row, idx], b[row, idx]
    ridge = 1 - np.minimum(np.abs(a), 1.2) / 1.2; plate = np.clip(1 - ridge ** 2.2, 0, 1) * (0.72 + 0.28 * (1 - np.clip(1 - np.abs(b), 0, 1) ** 3)); h = plate * deep + b * 0.16 + f * 0.17; t = np.clip(smooth(-0.35, deep + 0.75, h) + fbm(N, seed + 4, 7, 5, 1.8) * 0.07 + f * 0.05, 0, 1); c = ramp(t, tones); r = 0.95 - t * 0.12
    if moss:
        k = smooth(0.1, 0.9, fbm(N, seed + 5, 3, 3, 2) + b * 0.3 + moss)[..., None]; fuzz = fbm(N, seed + 6, 150, 150, 1.0); mc = ramp(smooth(-1.8, 2, fuzz + b * 0.5), [(0, (0.11, 0.115, 0.045)), (0.5, (0.26, 0.27, 0.09)), (1, (0.46, 0.44, 0.18))]); c = c * (1 - k) + mc * k; h = h * (1 - 0.4 * k[..., 0]) + k[..., 0] * (0.4 + fuzz * 0.2)
    save(name + '_color', flat(c)); save(name + '_normal', bumps(h, 3.2), True); save(name + '_rough', np.repeat(r[..., None], 3, 2), True); say(name)
rock('rock', 40, 0); rock('rockmoss', 60, 1.25)
bark('bark', 80, 1.6, [(0, (0.08, 0.05, 0.035)), (0.3, (0.24, 0.15, 0.105)), (0.65, (0.42, 0.29, 0.215)), (1, (0.60, 0.47, 0.37))])
bark('barkgrey', 90, 0.8, [(0, (0.10, 0.09, 0.07)), (0.35, (0.27, 0.245, 0.20)), (0.7, (0.42, 0.39, 0.33)), (1, (0.57, 0.545, 0.47))], 0.35)
sheet = np.vstack([np.hstack([load(os.path.join(OUT, n + '_color.png'))[::2, ::2, :3] for n in row]) for row in (('rock', 'rockmoss', 'bark', 'barkgrey'), ('floor', 'path', 'grass', 'pebble'))]); save('sheet_ground', sheet)
