# Trees, bushes, ferns, flowers, grass and vines. First every branch and leaf is modelled and photographed from above, then the plants are put together from those pictures
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
import random
start(40); sky(1.05)
WIDE = {'conifer': 1024, 'jungle': 2048, 'ground': 2048}; RECT, SHEET = {}, {n: [np.zeros((1024, w, 4), np.float32), np.full((1024, w, 3), (0.5, 0.5, 1), np.float32)] for n, w in WIDE.items()}
DO = os.environ.get('ONLY', 'conifer,jungle,ground').split(',') # ONLY=conifer redoes just that sheet
def shot(sheet, key, x, y, w, h, wide, tall, gain=1.0):
    if sheet not in DO: clear(); return
    c, n = top_view(wide / 2, tall / 2, wide, tall, max(w, h)); c = c[:h, :w]; n = n[:h, :w]
    c[..., :3] *= gain; m = 1 if key not in ('ivy',) else 0
    c = bleed(c); a = (c[..., 3:] > 0.2); SHEET[sheet][0][y:y + h, x:x + w] = c; SHEET[sheet][1][y:y + h, x:x + w] = np.where(a, n[..., :3], (0.5, 0.5, 1))
    q = 1.5; W = WIDE[sheet]; RECT[key] = ((x + q) / W, (y + q) / 1024, (x + w - q) / W, (y + h - q) / 1024); op = c[..., 3] > 0.5; say(key, 'filled %.0f%%, brightness %.2f' % (op.mean() * 100, c[op][:, :3].mean())); clear()
def leafmat(name, veins=9, slant=0.8, rib=(0.22, 0.30, 0.09), ribs=0.6, side=0.3, rough=0.5):
    n = Nodes(name); c = n.node('VertexColor', layer_name='Col').outputs[0]; uv = n.node('SeparateXYZ', {'Vector': n.node('TexCoord').outputs['UV']}).outputs
    ac = n.m('ABSOLUTE', uv[0]); mid = n.m('SUBTRACT', 1.0, n.step(0.02, 0.12, ac)); wave = n.m('SINE', n.m('MULTIPLY', n.m('SUBTRACT', n.m('MULTIPLY', uv[1], float(veins)), n.m('MULTIPLY', ac, slant)), math.tau))
    c = n.mix(n.m('MULTIPLY', n.step(0.55, 0.05, n.noise(55, 3))[0:1][0] if False else n.step(0.35, 0.7, n.noise(38, 3)), 0.35), c, (0.45, 0.6, 0.3), 'MULTIPLY')
    c = n.mix(n.m('MULTIPLY', n.step(0.80, 1.0, wave), side), c, rib); c = n.mix(n.m('MULTIPLY', mid, ribs), c, rib); return n.finish(c, rough=rough)
def tint(R, dark, lite, k=None): k = R.random() if k is None else k; return np.array(dark) * (1 - k) + np.array(lite) * k
def stick(B, a, b, r0, r1, c): tube(B, [a, ((np.array(a) + b) / 2), b], [r0, (r0 + r1) / 2, r1], 5, c=c)
LANCE, OVAL = (lambda t: math.sin(math.pi * min(t ** 0.72, 1)) ** 0.85), (lambda t: math.sin(math.pi * min(t ** 0.85, 1)) ** 0.7)
BOARD = lambda t: math.sin(math.pi * min(max(t, 0.02) ** 0.6, 1)) ** 0.6
# ---------------------------------------------------------------- pictures
def fir(seed, droop):
    R, G, B, W = random.Random(seed), np.random.default_rng(seed), Build(), Build(); dark, lite = np.array((0.030, 0.066, 0.020)), np.array((0.165, 0.235, 0.062))
    def twig(p, ang, L, ln, z, step=0.0043):
        n = max(3, int(L / step)); t = (np.arange(n) + G.random(n) * 0.7) / n; d0 = np.array([math.cos(ang), math.sin(ang)]); base = np.array(p) + np.outer(t * L, d0)
        for s in (-1, 1):
            a = ang + s * np.radians(60 - 26 * t + G.normal(0, 7, n)); l = ln * (1 - 0.45 * t ** 3) * G.uniform(0.7, 1.15, n); d = np.stack([np.cos(a), np.sin(a)], 1); q = np.stack([-np.sin(a), np.cos(a)], 1) * 0.0023
            zz = z + G.uniform(-0.006, 0.008, n); roll = G.uniform(-0.0022, 0.0022, n); v = np.zeros((n, 4, 3)); v[:, 0, :2] = base; v[:, 1, :2] = base + d * (l * 0.45)[:, None] + q; v[:, 2, :2] = base + d * l[:, None]; v[:, 3, :2] = base + d * (l * 0.45)[:, None] - q
            v[:, :, 2] = zz[:, None]; v[:, 1, 2] += roll; v[:, 3, 2] -= roll; k = np.clip(G.uniform(0, 0.75, n) + 0.55 * t ** 4, 0, 1.2)[:, None]; c = dark * (1 - k) + lite * k; c = np.stack([c * 0.55, c, c * 1.3, c], 1)
            B.add(v.reshape(-1, 3), [(i * 4, i * 4 + 1, i * 4 + 2, i * 4 + 3) for i in range(n)], np.zeros((n * 4, 2)), c.reshape(-1, 3))
        e = base[-1]; stick(W, (p[0], p[1], z - 0.004), (e[0], e[1], z - 0.004), 0.0035 if L > 0.5 else 0.002, 0.001, (0.075, 0.042, 0.022))
    twig((0.0, 0.25), 0, 0.975, 0.03, 0.03)
    for i in range(27):
        t = 0.03 + 0.93 * (i + R.uniform(-0.3, 0.3)) / 27; s = 1 if i % 2 else -1; L = min(0.28, (0.29 * min(1, max(t, 0.01) / 0.2) ** 0.55 * min(1, (1 - t) / 0.74) ** 0.85 + 0.012) * R.choice((0.55, 0.8, 0.95, 1.0, 1.08)) * R.uniform(0.9, 1.05)); a = s * math.radians(60 - 20 * t + R.uniform(-5, 5)); p = (t * 0.975, 0.25); twig(p, a, L, 0.027, R.uniform(0, 0.02))
        m = max(2, int(L / 0.040))
        for j in range(m):
            u = 0.12 + 0.8 * j / m; q = (p[0] + math.cos(a) * L * u, p[1] + math.sin(a) * L * u); twig(q, a + (1 if j % 2 else -1) * math.radians(R.uniform(34, 50)), L * 0.42 * (1 - u * 0.7) * R.uniform(0.7, 1.1), 0.023, R.uniform(0, 0.03))
    B.obj('Needles', paint('Needles', 0.55)); W.obj('Wood', paint('Wood', 0.9))
def broad(seed, dark, lite, n=60, size=0.17):
    R, B, W = random.Random(seed), Build(), Build(); tw = []
    for i in range(9):
        a = math.radians(90 + (i - 4) * 19 + R.uniform(-6, 6)); L = R.uniform(0.62, 0.8) * (1 - abs(i - 4) * 0.05); s = np.array([0.5, 0.06, 0.0]); e = s + np.array([math.cos(a), math.sin(a), 0]) * L; e[0] = min(max(e[0], 0.08), 0.92); e[1] = min(e[1], 0.9); tw.append((s, e)); stick(W, s, e, 0.007, 0.002, (0.09, 0.055, 0.03))
    for i in range(n):
        s, e = tw[i % 9]; t = R.uniform(0.18, 1.0); p = s + (e - s) * t; p[2] = R.uniform(0.0, 0.14); d = unit(e - s); a = math.atan2(d[1], d[0]) + (1 if R.random() < 0.5 else -1) * R.uniform(0.35, 1.25) * (1.1 - t * 0.7); l = size * R.uniform(0.75, 1.2); k = p[2] / 0.14 * 0.6 + R.random() * 0.4; c = tint(R, dark, lite, k)
        q = p + np.array([math.cos(a), math.sin(a), 0]) * l; 
        if 0.01 < q[0] < 0.99 and 0.01 < q[1] < 0.985: leaf(B, p, (math.cos(a), math.sin(a), R.uniform(-0.1, 0.25)), (R.gauss(0, 0.3), R.gauss(0, 0.3), 1), l, l * R.uniform(0.4, 0.5), c, OVAL, 8, 0.12, 0.18, c * 1.12)
    B.obj('Leaves', leafmat('Broad')); W.obj('Wood', paint('Wood', 0.9))
def flower(B, R, p, up, r, n, base, tip, wide=0.85, cup=0.0):
    up = unit(up); a0 = R.uniform(0, math.tau); x = unit(np.cross(up, (0.3, 1, 0.2))); y = np.cross(up, x)
    for k in range(n):
        a = a0 + k / n * math.tau; leaf(B, p, x * math.cos(a) + y * math.sin(a) + up * cup, up - (x * math.cos(a) + y * math.sin(a)) * cup, r, r * wide, np.array(base) * R.uniform(0.85, 1.1), lambda t: (math.sin(math.pi * min(t ** 1.5 * 0.86 + 0.02, 1)) ** 0.6), 6, 0.25, 0.1, np.array(tip) * R.uniform(0.9, 1.05))
def fern_frond():
    R, B, W = random.Random(5), Build(), Build(); stick(W, (0, 0.156, 0.01), (0.985, 0.156, 0.01), 0.004, 0.001, (0.12, 0.13, 0.03))
    for i in range(38):
        t = 0.05 + 0.94 * i / 38; L = 0.148 * min(1, (t * 5.5) ** 0.6) * (1 - t) ** 0.55 * 1.12 + 0.006
        for s in (-1, 1):
            a = s * math.radians(76 - 24 * t); p = np.array([t * 0.985, 0.156, 0.012]); d = np.array([math.cos(a), math.sin(a), 0]); m = max(3, int(L / 0.0098)); base = tint(R, (0.045, 0.115, 0.014), (0.12, 0.235, 0.034)); stick(W, p, p + d * L, 0.0014, 0.0005, (0.10, 0.15, 0.03))
            for j in range(m):
                u = (j + 0.6) / m; l = 0.0235 * (1 - u) ** 0.55 * min(1, L / 0.1 + 0.25) + 0.002
                for q in (-1, 1): b = a + q * math.radians(66); leaf(B, p + d * L * u, (math.cos(b), math.sin(b), 0), (R.gauss(0, 0.12), R.gauss(0, 0.12), 1), l, 0.0105, base * R.uniform(0.85, 1.15), OVAL, 3, 0.1, 0.2)
    B.obj('Leaflets', paint('Leaflets', 0.55)); W.obj('Wood', paint('Wood', 0.7))
def palm_frond():
    R, B, W = random.Random(6), Build(), Build(); tube(W, [(0, 0.156, 0.01), (0.5, 0.156, 0.012), (0.97, 0.156, 0.01)], [0.0075, 0.005, 0.0015], 6, c=(0.24, 0.25, 0.07))
    for i in range(66):
        t = 0.07 + 0.92 * i / 66; L = 0.26 * min(1, (t * 4) ** 0.5) * (1 - t * 0.72)
        for s in (-1, 1): a = s * math.radians(38 - 22 * t + R.uniform(-3, 3)); L2 = min(L, 0.148 / max(abs(math.sin(a)), 0.05)); c = tint(R, (0.045, 0.105, 0.016), (0.135, 0.225, 0.04)); leaf(B, (t * 0.96, 0.156, 0.012 + R.uniform(0, 0.012)), (math.cos(a), math.sin(a), 0), (0, s * 0.5 + R.gauss(0, 0.2), 1), min(L2, (0.99 - t * 0.96) / max(math.cos(a), 0.1)), 0.0125, c, lambda t: (1 - t) ** 0.45 * min(1, t * 9 + 0.35), 7, 0.05, 0.35, c * 1.2)
    B.obj('Leaflets', paint('Leaflets', 0.5)); W.obj('Wood', paint('Wood', 0.6))
def banana_leaf():
    R, B, W = random.Random(8), Build(), Build(); tube(W, [(0, 0.125, 0.014), (0.5, 0.125, 0.016), (0.98, 0.125, 0.012)], [0.009, 0.006, 0.002], 6, c=(0.33, 0.38, 0.13))
    for s in (-1, 1):
        x = 0.05
        while x < 0.965:
            w = R.choice([0.018, 0.03, 0.045, 0.07]); x2 = min(x + w, 0.975); half = lambda t: 0.117 * max(0.0, math.sin(math.pi * min(max((t - 0.045) / 0.935, 0), 1) ** 0.86)) ** 0.52
            n, v, c, sl = 7, [], [], 0.05; droop = R.uniform(-0.01, 0.03); base = tint(R, (0.055, 0.135, 0.018), (0.115, 0.225, 0.034)); m = max(2, int(w / 0.0035))
            for i in range(m + 1):
                X = x + (x2 - x) * i / m; sl = 0.055 * (1 - X) ** 0.5
                for j in range(n + 1): u = j / n; g = R.uniform(0.93, 1.07); v.append((X + sl * u * u, 0.125 + s * half(X) * u, 0.012 - droop * u * u + 0.004 * math.sin(i * 1.7))); c.append(base * (0.86 + 0.28 * (i % 2)) * (1.15 - 0.2 * u) * g)
            B.add(v, [(i * (n + 1) + j, (i + 1) * (n + 1) + j, (i + 1) * (n + 1) + j + 1, i * (n + 1) + j + 1) for i in range(m) for j in range(n)], np.zeros((len(v), 2)), np.array(c)); x = x2 + (R.choice([0, 0.0, 0.004, 0.009]) if x > 0.2 else 0)
    B.obj('Blade', paint('Blade', 0.45)); W.obj('Rib', paint('Rib', 0.5))
def monstera():
    n = 768; y, x = (np.mgrid[0:n, 0:n] + 0.5) / n; px, py = 0.5, 0.315; dx, dy = x - px, y - py
    th = np.degrees(np.abs(np.arctan2(dx, dy))); rad = np.hypot(dx, dy); q = np.linspace(0, 180, 181)
    edge = np.interp(q, [0, 8, 25, 50, 80, 110, 135, 155, 170, 180], [0.67, 0.60, 0.515, 0.475, 0.465, 0.44, 0.395, 0.335, 0.225, 0.07]); edge = np.convolve(np.pad(edge, 6, 'edge'), np.ones(13) / 13, 'valid')
    on = rad < np.interp(th, q, edge); vein = np.full((n, n), 9.0); R = random.Random(9); ax = np.abs(dx); vy = [-0.03, 0.0, 0.07, 0.15, 0.235, 0.325, 0.42, 0.51]; ang = [152, 116, 92, 76, 64, 53, 42, 32]
    def curve(y0, a0, L, bend=16): 
        p = np.array([0.0, py + y0]); out = [p.copy()]
        for i in range(36): a = math.radians(a0 - bend * i / 36); p = p + np.array([math.sin(a), math.cos(a)]) * L / 36; out.append(p.copy())
        return np.array(out)
    side = np.where(dx < 0, 1, 0)
    for s in (0, 1):
        for i, (v0, a0) in enumerate(zip(vy, ang)):
            pts = curve(v0 + R.uniform(-0.008, 0.008), a0 + R.uniform(-3, 3), 0.62)
            for j, (X, Y) in enumerate(pts): d = np.hypot(ax - X, y - Y) / (1.15 - j / 60); vein = np.where(side == s, np.minimum(vein, d), vein)
            if i < len(vy) - 1: # the slit between this vein and the next one
                pts = curve((v0 + vy[i + 1]) / 2 + 0.008, (a0 + ang[i + 1]) / 2, 0.66); first = R.randint(12, 16) if i else 17
                for j in range(first, 37): X, Y = pts[j]; w = 0.0055 + 0.030 * max(0, (j - first) / 24) ** 1.5 + (0.006 if j < first + 3 else 0); on &= ~((np.hypot(ax - X, y - Y) < w) & (side == s))
                if 1 <= i <= 5: # a hole close to the middle
                    X, Y = pts[R.randint(5, 7)]; a = math.radians((a0 + ang[i + 1]) / 2); u, w = (ax - X) * math.sin(a) + (y - Y) * math.cos(a), (ax - X) * math.cos(a) - (y - Y) * math.sin(a); on &= ~(((u / 0.034) ** 2 + (w / 0.013) ** 2 < 1) & (side == s))
    mid = ax < (0.008 * np.clip(1.15 - (y - py) / 0.6, 0.3, 1.2)); rib = np.maximum(smooth(0.0065, 0.002, vein), mid * 1.0); fold = np.clip(vein / 0.05, 0, 1) ** 0.7; tone = fbm(n, 77, 5, 5, 2) * 0.05 + fbm(n, 78, 60, 60, 1.5) * 0.03
    c = np.array((0.10, 0.27, 0.085)) * (0.8 + 0.42 * fold + tone)[..., None]; c = c * (1 - 0.75 * rib[..., None]) + np.array((0.36, 0.48, 0.20)) * 0.75 * rib[..., None]; stalk = (ax < 0.009) & (y < py); c[stalk] = (0.28, 0.40, 0.14); on |= stalk
    i = save('_monstera', np.dstack([c, on.astype(np.float32)])); n2 = 220; yy, xx = np.mgrid[0:n2, 0:n2] / (n2 - 1); h = (fold * 0.03 - rib * 0.006 - 0.09 * ax ** 1.6)[(yy * (n - 1)).astype(int), (xx * (n - 1)).astype(int)]
    B = Build(); k = (np.arange(n2 - 1)[:, None] * n2 + np.arange(n2 - 1)[None]).ravel(); B.add(np.dstack([xx, yy, h]).reshape(-1, 3), [], np.dstack([xx, yy]).reshape(-1, 2)); B.f = np.stack([k, k + 1, k + n2 + 1, k + n2], 1).tolist()
    m = Nodes('Monstera'); t = m.node('TexImage', image=i); b = m.node('BsdfPrincipled', {'Base Color': t.outputs[0], 'Alpha': t.outputs[1], 'Roughness': 0.35}); m.t.links.new(b.outputs[0], m.node('OutputMaterial').inputs[0]); B.obj('Blade', m.mat)
def ivy():
    R, B, W = random.Random(10), Build(), Build(); pts = [np.array([0.25 + 0.05 * math.sin(i * 1.1), i / 11, 0.0]) for i in range(12)]; tube(W, pts, [0.006] * 12, 5, c=(0.10, 0.07, 0.035)); pt2 = [np.array([0.25 + 0.09 * math.cos(i * 0.9 + 1), i / 11, 0.0]) for i in range(12)]; tube(W, pt2, [0.004] * 12, 5, c=(0.08, 0.08, 0.03))
    for i in range(74):
        y = R.uniform(0.0, 0.97); x = 0.25 + R.uniform(-0.085, 0.085); a = math.radians(-90 + R.choice([-1, 1]) * R.uniform(5, 85)); l = R.uniform(0.07, 0.125); c = tint(R, (0.026, 0.07, 0.014), (0.10, 0.19, 0.035)); z = R.uniform(0.0, 0.08)
        for k, q in ((0, 1.0), (-0.75, 0.72), (0.75, 0.72)):
            e = (x + math.cos(a + k) * l * q, y + math.sin(a + k) * l * q)
            if 0.01 < e[0] < 0.49 and 0.005 < e[1] < 0.995: leaf(B, (x, y, z), (math.cos(a + k), math.sin(a + k), 0), (R.gauss(0, 0.25), R.gauss(0, 0.25), 1), l * q, l * q * 0.8, c, OVAL, 6, 0.1, 0.15, c * 1.1)
    B.obj('Leaves', leafmat('Ivy', 4, 0.5, (0.3, 0.36, 0.16), 0.5, 0.2)); W.obj('Wood', paint('Wood', 0.9))
def tuft(seed, n, cols, wide, tall=(0.55, 0.96), width=0.011, flowers=0, spread=0.34):
    R, B, F = random.Random(seed), Build(), Build()
    for i in range(n):
        x, h = 0.5 + R.uniform(-1, 1) * spread * 0.55, R.uniform(*tall); lean = (x - 0.5) * 0.9 + R.uniform(-1, 1) * wide; edge = R.uniform(0.36, 0.47); lean = min(max(lean, (0.5 - edge - x) / h), (0.5 + edge - x) / h); c = np.array(R.choice(cols)) * R.uniform(0.7, 1.25); seg = 9; v, cc = [], []; z = R.uniform(0, 0.08); curl = R.uniform(0.2, 0.9)
        for k in range(seg + 1):
            t = k / seg; X = x + lean * (t * (1 - curl) + curl * t * t) * h; Y = 0.004 + h * (t - 0.16 * abs(lean) * t * t * 1.6); X = min(max(X, 0.01), 0.99); w = width * (1 - t ** 2.2) * (0.7 + 0.3 * min(1, t * 5)) + 0.0006; v += [(X - w, Y, z), (X, Y, z + w * 0.8), (X + w, Y, z)]; q = c * (0.4 + 0.75 * t); cc += [q, q * 1.15, q]
        B.add(v, [q for k in range(seg) for q in ((k * 3, k * 3 + 1, k * 3 + 4, k * 3 + 3), (k * 3 + 1, k * 3 + 2, k * 3 + 5, k * 3 + 4))], np.zeros((len(v), 2)), np.array(cc))
    for i in range(flowers):
        x, y = 0.5 + R.uniform(-0.40, 0.40), R.uniform(0.5, 0.92); s = np.array([0.5 + (x - 0.5) * 0.35, 0.01, 0.09]); m = (s + (x, y, 0.09)) / 2 + (R.uniform(-0.03, 0.03), 0.05, 0); tube(B, [s, m, (x, y, 0.09)], [0.0035, 0.003, 0.0025], 4, c=(0.10, 0.16, 0.035)); flower(F, R, (x, y, 0.10), (R.uniform(-0.5, 0.5), R.uniform(0.0, 0.7), 1), R.uniform(0.045, 0.062), 5, (0.80, 0.78, 0.55), (0.93, 0.93, 0.90)); tube(F, [(x, y, 0.10), (x, y, 0.125)], [0.009, 0.006], 6, c=(0.75, 0.5, 0.04))
    B.obj('Blades', paint('Blades', 0.6)); 
    if flowers: F.obj('Flowers', paint('Flowers', 0.6))
DK, LT = (0.022, 0.058, 0.011), (0.115, 0.205, 0.030)
fir(21, 0); shot('conifer', 'fir1', 0, 512, 1024, 512, 1.0, 0.5, 1.12); fir(22, 0); shot('conifer', 'fir2', 0, 0, 1024, 512, 1.0, 0.5, 1.12)
broad(31, DK, LT, 150, 0.17); shot('jungle', 'broad1', 0, 512, 512, 512, 1, 1, 1.1); broad(32, (0.035, 0.08, 0.012), (0.17, 0.25, 0.035), 190, 0.135); shot('jungle', 'broad2', 512, 512, 512, 512, 1, 1, 1.1)
B = Build(); leaf(B, (0.01, 0.125, 0), (1, 0, 0), (0, 0, 1), 0.98, 0.235, (0.034, 0.080, 0.024), LANCE, 24, 0.0, 0.15, (0.045, 0.10, 0.028)); B.obj('Leaf', leafmat('Rhodo', 15, 0.9, (0.33, 0.38, 0.14), 0.85, 0.25, 0.35)); shot('jungle', 'rhodo', 0, 384, 512, 128, 1, 0.25, 1.15)
R, B, F = random.Random(41), Build(), Build()
for ring, n in ((0.0, 1), (0.2, 6), (0.355, 12)):
    for k in range(n): a = k / n * math.tau + ring * 9; q = np.array([0.5 + math.cos(a) * ring, 0.5 + math.sin(a) * ring, 0.36 - ring * 0.6]); up = np.array([math.cos(a) * ring * 2.2, math.sin(a) * ring * 2.2, 1]); flower(F, R, q, up, 0.135, 5, (0.62, 0.055, 0.19), (0.93, 0.50, 0.66), 0.95, 0.25); [tube(B, [q, q + unit(up) * 0.09 + (R.uniform(-0.03, 0.03), R.uniform(-0.03, 0.03), 0)], [0.0022, 0.0035], 4, c=(0.85, 0.72, 0.55)) for _ in range(5)]
F.obj('Petals', leafmat('Petals', 3, 0.2, (0.95, 0.72, 0.82), 0.45, 0.0, 0.6)); B.obj('Stamens', paint('Stamens')); shot('jungle', 'truss', 512, 256, 256, 256, 1, 1)
R, B, F = random.Random(42), Build(), Build()
for k in range(120): a, r = R.uniform(0, math.tau), 0.45 * R.random() ** 0.5; flower(F, R, (0.5 + math.cos(a) * r, 0.5 + math.sin(a) * r, 0.2 - r * 0.3 + R.uniform(0, 0.04)), (math.cos(a) * r, math.sin(a) * r, 1), 0.052, 5, (0.70, 0.72, 0.52), (0.90, 0.91, 0.86))
F.obj('Petals', paint('Petals')); shot('jungle', 'umbel', 512, 0, 256, 256, 1, 1)
monstera(); shot('jungle', 'monstera', 0, 0, 384, 384, 1, 1, 1.2); ivy(); shot('jungle', 'ivy', 768, 0, 256, 512, 0.5, 1.0, 1.1)
R, B = random.Random(43), Build()
for k in range(3): a = math.radians(90 + 120 * k); c = np.array((0.10, 0.215, 0.03)); leaf(B, (0.5, 0.47, 0), (math.cos(a), math.sin(a), 0), (0, 0, 1), 0.46, 0.50, c, lambda t: math.sin(min(t * 1.18, 1) * math.pi / 2) ** 0.75 * (1 if t < 0.82 else (1 - (t - 0.82) * 2.6)), 12, 0, 0.12, c * 1.3)
B.obj('Leaf', leafmat('Clover', 6, 0.7, (0.30, 0.42, 0.13), 0.6, 0.25)); shot('ground', 'clover', 1024, 0, 192, 192, 1, 1)
F = Build(); flower(F, R, (0.5, 0.5, 0), (0, 0, 1), 0.46, 5, (0.80, 0.50, 0.01), (0.90, 0.68, 0.02)); tube(F, [(0.5, 0.5, 0), (0.5, 0.5, 0.1)], [0.1, 0.07], 8, c=(0.5, 0.28, 0.01)); F.obj('Petals', paint('Petals')); shot('ground', 'yellow', 1216, 0, 192, 192, 1, 1)
F = Build(); flower(F, R, (0.5, 0.5, 0), (0, 0, 1), 0.46, 5, (0.80, 0.80, 0.55), (0.93, 0.93, 0.91)); tube(F, [(0.5, 0.5, 0), (0.5, 0.5, 0.1)], [0.08, 0.06], 8, c=(0.75, 0.5, 0.03)); F.obj('Petals', paint('Petals')); shot('ground', 'white', 1408, 0, 192, 192, 1, 1)
fern_frond(); shot('ground', 'fern', 1024, 192, 1024, 320, 1.0, 0.3125, 1.1); palm_frond(); shot('jungle', 'palm', 1024, 640, 1024, 320, 1.0, 0.3125, 1.1); banana_leaf(); shot('jungle', 'banana', 1024, 320, 1024, 256, 1.0, 0.25, 1.1)
GR = [(0.13, 0.22, 0.03), (0.20, 0.30, 0.045), (0.08, 0.16, 0.02), (0.27, 0.34, 0.07)]
tuft(51, 120, GR, 0.5); shot('ground', 'tuft1', 0, 512, 512, 512, 1, 1); tuft(52, 80, GR, 0.75, (0.35, 0.85), 0.014); shot('ground', 'tuft2', 512, 512, 512, 512, 1, 1); tuft(53, 46, GR, 0.6, (0.3, 0.7), 0.010, 13); shot('ground', 'white5', 0, 0, 512, 512, 1, 1); tuft(54, 46, [(0.10, 0.17, 0.03), (0.17, 0.22, 0.05), (0.24, 0.23, 0.08)], 0.3, (0.7, 0.98), 0.013); shot('ground', 'reed', 512, 0, 512, 512, 1, 1)
def mat(seed, n, flowers, r=(0.055, 0.098)): # a mat of clover from above
    R, B, F, W = random.Random(seed), Build(), Build(), Build()
    for i in range(n):
        a, d = R.uniform(0, math.tau), 0.455 * R.random() ** 0.62; q = R.uniform(*r) * (1.1 - d * 0.6); x, y = 0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d; x, y = min(max(x, q + .004), .996 - q), min(max(y, q + .004), .996 - q); z = R.uniform(0.02, 0.16); b = R.uniform(0, math.tau); up = (R.gauss(0, 0.22), R.gauss(0, 0.22), 1); c = tint(R, (0.05, 0.13, 0.018), (0.145, 0.27, 0.042), z / 0.16 * 0.6 + R.random() * 0.4)
        tube(W, [(0.5 + (x - 0.5) * 0.45, 0.5 + (y - 0.5) * 0.45, 0), (x, y, z)], [0.0028, 0.002], 4, c=(0.10, 0.15, 0.03))
        for k in range(3): leaf(B, (x, y, z), (math.cos(b + k * 2.094), math.sin(b + k * 2.094), 0.05), up, q, q * 1.08, c * R.uniform(0.93, 1.07), lambda t: math.sin(min(t * 1.18, 1) * math.pi / 2) ** 0.75 * (1 if t < 0.82 else (1 - (t - 0.82) * 2.6)), 7, 0.08, 0.16, c * 1.25)
    for i in range(flowers): a, d = R.uniform(0, math.tau), 0.38 * R.random() ** 0.5; q = (0.5 + math.cos(a) * d, 0.5 + math.sin(a) * d, 0.2); flower(F, R, q, (R.gauss(0, .3), R.gauss(0, .3), 1), R.uniform(0.042, 0.055), 5, (0.80, 0.50, 0.01), (0.92, 0.70, 0.03)); tube(F, [q, (q[0], q[1], 0.225)], [0.012, 0.008], 6, c=(0.55, 0.30, 0.01))
    B.obj('Leaves', leafmat('Mat', 6, 0.7, (0.32, 0.44, 0.15), 0.55, 0.2)); W.obj('Wood', paint('Wood'))
    if flowers: F.obj('Flowers', paint('Flowers', 0.6))
mat(61, 92, 9); shot('ground', 'mat1', 1024, 512, 512, 512, 1, 1, 1.05); mat(62, 105, 0); shot('ground', 'mat2', 1536, 512, 512, 512, 1, 1, 1.05)
R, B = random.Random(63), Build() # small leafy plant from above
for k in range(26): a = k * 2.4; L = 0.16 + 0.30 * (1 - k / 26); c = tint(R, (0.045, 0.115, 0.02), (0.13, 0.24, 0.04), k / 26); leaf(B, (0.5, 0.5, 0.004 * k), (math.cos(a), math.sin(a), 0.1), (R.gauss(0, .15), R.gauss(0, .15), 1), L, L * 0.46, c, OVAL, 8, 0.1, 0.2, c * 1.15)
B.obj('Leaves', leafmat('Weed', 7, 0.7, (0.3, 0.4, 0.14), 0.6, 0.3)); shot('ground', 'weed', 1600, 0, 192, 192, 1, 1)
IMG = {}
for n, (c, d) in SHEET.items():
    if n not in DO: continue
    IMG[n] = (save('p_' + n + '_color', c), save('p_' + n + '_normal', d, True))
j = os.path.join(OUT, 'rect.json'); old = json.load(open(j)) if os.path.exists(j) else {}; json.dump({**old, **RECT}, open(j, 'w'))
save('sheet_plants', np.hstack([np.where(c[::2, ::2, 3:] > 0.4, c[::2, ::2, :3], (0.55, 0.62, 0.7)) for n, (c, _) in SHEET.items() if n in DO]))
say('pictures done')
