# The plants themselves, put together from the pictures plants.py took. Every function gives back the finished pieces
from kit import *
import random
RECT = json.load(open(os.path.join(OUT, 'rect.json')))
_I, _M = {}, {}
def img(name, data=False):
    if name not in _I: _I[name] = bpy.data.images.load(os.path.join(OUT, name + '.png')); _I[name].colorspace_settings.name = 'Non-Color' if data else 'sRGB'
    return _I[name]
def orm(k): # roughness the way .glb files want it: green = rough, blue = metal (none)
    f = os.path.join(OUT, k + '_orm.png'); src = os.path.join(OUT, k + '_rough.png')
    if not os.path.exists(f) or os.path.getmtime(f) < os.path.getmtime(src): a = load(src); a[..., 0], a[..., 2] = 1, 0; save(k + '_orm', a[..., :3], True)
    return img(k + '_orm', True)
def mat(k):
    if k not in _M:
        if k in ('conifer', 'jungle', 'ground', 'far'): _M[k] = pbr(k, img('p_' + k + '_color'), img('p_' + k + '_normal', True), 0.62, True, True)
        elif k in ('monarch', 'morpho'): _M[k] = pbr(k, img(k + '_color'), img(k + '_normal', True), 0.55, True)
        else: _M[k] = pbr(k, img(k + '_color'), img(k + '_normal', True), orm(k), False, k.startswith('bark'))
    return _M[k]
def baked(name): # a rock or log from rocks.py
    d = np.load(os.path.join(OUT, name + '.npz')); me = bpy.data.meshes.new(name); me.from_pydata(d['v'].tolist(), [], d['tri'].tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', d['uv'].astype(np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.materials.append(mat(name)); me.update()
    o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def frond(B, p, a, elev, bend, L, W, rect, seg=5, fold=0.25, dark=0.45, soft=0.5, flip=False, roll=0.0): # a leaf that rises and bends over
    pts = arc(p, a, elev, L, seg, bend); f = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-math.sin(a), math.cos(a), 0])
    def up(t): e = elev + bend * t; return -f * math.sin(e) + np.array([0, 0, math.cos(e)]) + s * roll
    card(B, pts, up, W, rect, fold, lambda q, u: unit(u * (1 - soft) + np.array([0, 0, 1.0]) * soft), lambda q, t, k: dark + (1 - dark) * min(1, t * 1.6), flip=flip)
def tuft(B, R, x, y, z, h, w, key, planes=2, sway=0.12): # grass: standing pictures that cross
    a0 = R.uniform(0, math.pi)
    for i in range(planes):
        a = a0 + i * math.pi / planes + R.gauss(0, 0.12); n = np.array([math.cos(a), math.sin(a), 0]); d = n * R.uniform(-sway, sway) * h * 2
        card(B, [(x, y, z - 0.05), np.array([x, y, z + h * 0.55]) + d * 0.35, np.array([x, y, z + h]) + d], n, w, RECT[key], 0.0, lambda q, u: unit(u * 0.25 + np.array([0, 0, 1.0])), lambda q, t, k: 0.45 + 0.55 * min(1, t * 1.5), 'y', R.random() < 0.5)

def fir(name, seed, H=78.0, R0=10.5, bare=0.15, trunk=1.35, droop=1.0, dense=1.0, low=False): # tall and slim, branches hanging
    R = random.Random(seed); W, C = Build(), Build(); lx, ly, ph = R.gauss(0, 0.010), R.gauss(0, 0.010), R.uniform(0, 6)
    def axis(h): return np.array([lx * h + 0.30 * math.sin(h * 0.07 + ph) * min(1, h / 20), ly * h + 0.30 * math.cos(h * 0.06 + ph) * min(1, h / 20), h])
    def rad(h): return trunk * (1 - h / H) ** 0.82 + 0.07 + trunk * 0.62 * math.exp(-h / 1.7)
    hs = [-1.2, 0, 0.8, 1.8, 3.6, 8] + [H * k for k in (0.2, 0.34, 0.48, 0.62, 0.76, 0.88, 0.97)]
    if low: hs, dense = [-1.2, 1.2, 8, H * 0.5, H * 0.96], 0.56
    tube(W, [axis(h) for h in hs], [rad(max(h, 0)) for h in hs], 6 if low else 12, (2, 8), close=not low, shape=lambda t, i, p: 1 + 0.24 * math.exp(-max(p[2], 0) / 1.6) * math.sin(5 * t + ph) + 0.03 * math.sin(3 * t + p[2]))
    def reach(h): t = min(max((h - H * bare) / (H * (1 - bare)), 0), 1); return R0 * (1 - t) ** 0.80 * (0.5 + 0.5 * min(1, t / 0.14)) + 0.8
    def shade(q, t, k): d = math.hypot(*(q - axis(q[2]))[:2]) / reach(min(max(q[2], H * bare), H)); return (0.50 + 0.50 * smooth(0.04, 0.70, d)) * (0.86 + 0.14 * min(1, q[2] / H * 1.3))
    def nrm(q, u): o = q - axis(q[2]); o[2] = 0; return unit(unit(o) * 0.75 + np.array([0, 0, 0.62]) + u * 0.35)
    for i in range(0 if low else 9): h = R.uniform(H * 0.05, H * (bare + 0.05)); a = R.uniform(0, math.tau); p = axis(h); d = np.array([math.cos(a), math.sin(a), R.uniform(-0.3, 0.15)]); tube(W, [p + d * rad(h) * 0.7, p + d * (rad(h) + R.uniform(0.7, 2.6))], [0.11, 0.03], 4, (1, 8), c=(0.6, 0.6, 0.6))
    h = H * bare
    while h < H - 1.0:
        t = (h - H * bare) / (H * (1 - bare)); n = 7 if t < 0.4 else 6 if t < 0.8 else 5; a0 = R.uniform(0, math.tau)
        for j in range(n):
            a = a0 + j / n * math.tau + R.gauss(0, 0.22); L = reach(h) * R.choice((0.55, 0.8, 0.95, 1.0, 1.08, 1.18)) * R.uniform(0.9, 1.08); e = math.radians((-8 * droop + 56 * t ** 1.6) + R.gauss(0, 8)); b = math.radians((-38 * droop) * (1 - t) ** 0.7 + R.gauss(2, 8)); p = axis(h + R.uniform(-0.6, 0.6)); f = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-f[1], f[0], 0]); roll = R.gauss(0, 0.20)
            def up(q, e=e, b=b, f=f, s=s, roll=roll): z = e + b * q; return -f * math.sin(z) + np.array([0, 0, math.cos(z)]) + s * roll
            card(C, arc(p + f * rad(h) * 0.5, a, e, L, 1 if low else 3 if L > 4.5 else 2, b, R.gauss(0, 0.05)), up, L * 0.66 * R.uniform(0.85, 1.12) * (1.42 if low else 1), RECT['fir1' if R.random() < 0.5 else 'fir2'], -0.46, nrm, shade, flip=R.random() < 0.5)
            if not low and L > 2.8 and R.random() < 0.9: # a second one hanging under it fills the tree from the side
                a2, q = a + R.choice((-1, 1)) * R.uniform(0.18, 0.42), p + f * L * R.uniform(0.08, 0.24) - (0, 0, 0.25); f2 = np.array([math.cos(a2), math.sin(a2), 0]); s2 = np.array([-f2[1], f2[0], 0]); r2 = R.choice((-1, 1)) * R.uniform(0.5, 1.0); e2 = e - math.radians(R.uniform(10, 24))
                card(C, arc(q, a2, e2, L * 0.70, 2, b), lambda t, e2=e2, f2=f2, s2=s2, r2=r2: -f2 * math.sin(e2) + np.array([0, 0, math.cos(e2)]) + s2 * r2, L * 0.54, RECT['fir2'], -0.35, nrm, shade, flip=R.random() < 0.5)
        for j in range(2 if low else 4): # dark twigs close to the trunk, so you can't look straight through the tree
            a = a0 + (j + 0.5) / (2 if low else 4) * math.tau; f = np.array([math.cos(a), math.sin(a), 0]); s = np.array([-f[1], f[0], 0]); k = min(reach(h) * 0.62, 5.6); q = axis(h) + f * rad(h) * 0.6; card(C, [q + (0, 0, k * 0.30), q + f * k * 0.80 - (0, 0, k * 0.52)], f * 0.5 + np.array([0, 0, 0.9]) + s * R.gauss(0, 0.3), k * 0.95, RECT['fir1'], -0.2, nrm, lambda q, t, k: 0.40 + 0.16 * t, flip=R.random() < 0.5)
        h += (2.15 * (1 - t) + 0.72) * R.uniform(0.85, 1.15) / dense
    for i in range(3): a = i * 2.1 + ph; n = np.array([math.cos(a), math.sin(a), 0]); card(C, [axis(H - 3.6), axis(H - 1.5), axis(H + 0.6)], n, 1.7, RECT['fir1'], 0, nrm, None)
    return [W.obj(name + '_trunk', mat('bark'), True), C.obj(name + '_crown', mat('conifer'), True)]
def ferns(name, seed, spots, size=3.4): # some ferns close together
    R, B = random.Random(seed), Build()
    for x, y, k in spots:
        n = R.randint(10, 13); a0 = R.uniform(0, math.tau)
        for j in range(n): L = size * k * R.uniform(0.72, 1.12); frond(B, (x, y, -0.05), a0 + j / n * math.tau + R.gauss(0, 0.16), math.radians(R.uniform(50, 76)), -math.radians(R.uniform(72, 112)), L, L * 0.36, RECT['fern'], 5, 0.22, 0.35, 0.45)
        for j in range(3): L = size * k * 0.62; frond(B, (x, y, 0), R.uniform(0, math.tau), math.radians(R.uniform(72, 84)), -math.radians(R.uniform(30, 60)), L, L * 0.32, RECT['fern'], 3, 0.3, 0.5, 0.45)
    return [B.obj(name, mat('ground'), True)]
def cover(name, seed, r=5.0, mats=34, grass=9, yellow=12, weeds=5, white=0, tall=1.0): # a piece of forest floor full of clover, grass and flowers
    R, B = random.Random(seed), Build(); up = np.array([0, 0, 1.0])
    def spot(e=0.62): a, d = R.uniform(0, math.tau), r * R.random() ** e; return math.cos(a) * d, math.sin(a) * d, d / r
    for i in range(mats):
        x, y, d = spot(); a = R.uniform(0, math.tau); w = R.uniform(1.9, 2.9) * (1.15 - 0.45 * d); z = R.uniform(0.16, 0.62) * (1.1 - 0.75 * d) * tall; f = np.array([math.cos(a), math.sin(a), R.gauss(0, 0.13)]); p = np.array([x, y, z]); u = np.array([R.gauss(0, 0.16) + x / r * 0.22, R.gauss(0, 0.16) + y / r * 0.22, 1]); card(B, [p - f * w / 2, p + (0, 0, 0.09), p + f * w / 2], u, w, RECT['mat1' if i % 5 < 2 and yellow else 'mat2'], -0.10, lambda q, n: unit(n + up * 1.5), lambda q, t, k, z=z: 0.62 + 0.38 * min(1, z / 0.4))
    for i in range(grass): x, y, d = spot(0.5); h = R.uniform(0.9, 1.9) * tall; tuft(B, R, x, y, 0, h, h * R.uniform(0.95, 1.2), R.choice(('tuft1', 'tuft2')))
    for i in range(white): x, y, d = spot(0.5); h = R.uniform(1.2, 1.9) * tall; tuft(B, R, x, y, 0, h, h, 'white5')
    for i in range(yellow): x, y, d = spot(); w = R.uniform(0.24, 0.36); p = np.array([x, y, R.uniform(0.55, 0.98) * tall]); a = R.uniform(0, math.tau); f = np.array([math.cos(a), math.sin(a), 0]); card(B, [p - f * w / 2, p + f * w / 2], (R.gauss(0, .3), R.gauss(0, .3), 1), w, RECT['yellow'], 0.1, lambda q, n: up)
    for i in range(weeds): x, y, d = spot(); w = R.uniform(1.0, 1.7); p = np.array([x, y, R.uniform(0.2, 0.5)]); card(B, [p - (w / 2, 0, 0), p + (0, 0, 0.05), p + (w / 2, 0, 0)], (R.gauss(0, .2), R.gauss(0, .2), 1), w, RECT['weed'], 0.22, lambda q, n: unit(n + up))
    return [B.obj(name, mat('ground'), True)]

def bush(name, seed, r=4.2, h=4.6, n=46, key=('broad1', 'broad2'), size=(2.6, 3.8), flowers=0): # a round shrub
    R, B = random.Random(seed), Build(); mid = np.array([0, 0, h * 0.30])
    for i in range(n):
        a, e = i * 2.39996 + R.gauss(0, 0.2), math.asin(min(1, max(-0.25, -0.2 + 1.2 * (i + 0.5) / n))); d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); w = R.uniform(*size); k = R.uniform(0.35, 0.68); q = mid + d * (r * k, r * k, h * 0.70 * k); t = unit(d + np.array([R.gauss(0, 0.28), R.gauss(0, 0.28), 0.35 + R.gauss(0, 0.2)])); u = unit(np.cross(t, unit(np.array([R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)]))))
        card(B, [q - t * w * 0.30, q + t * w * 0.30, q + t * w * 0.66], u, w, RECT[R.choice(key)], 0.18, lambda p, n: unit(unit(p - mid) + n * 0.25 + np.array([0, 0, 0.25])), lambda p, t, j: 0.40 + 0.60 * smooth(0.30, 0.95, np.linalg.norm((p - mid) / (r, r, h * 0.7))), 'y', R.random() < 0.5)
    for i in range(flowers): a, e = R.uniform(0, math.tau), math.asin(R.uniform(0.0, 1.0)); d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); q = mid + d * (r * 0.97, r * 0.97, h * 0.70); x = unit(np.cross(d, (0.2, 0.3, 1))); w = R.uniform(0.9, 1.3); card(B, [q - x * w / 2, q + d * w * 0.16, q + x * w / 2], d, w, RECT['umbel'], -0.25, lambda p, n: unit(d + n))
    return [B.obj(name, mat('jungle'), True)]
def rhodo(name, seed, r=4.0, h=4.8, n=26): # big dark leaves in stars, with a ball of pink flowers in the middle of some
    R, B = random.Random(seed), Build(); mid = np.array([0, 0, h * 0.28])
    for i in range(n):
        a, e = i * 2.39996 + R.gauss(0, 0.2), math.asin(min(0.99, max(0.0, 0.02 + (i + 0.5) / n))); d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); q = mid + d * (r, r, h * 0.72) * R.uniform(0.78, 1.0); up = unit(d + np.array([0, 0, 0.45])); x = unit(np.cross(up, (0.3, 0.2, 1))); y = np.cross(up, x)
        for j in range(9): b = j / 9 * math.tau + R.gauss(0, 0.12); o = x * math.cos(b) + y * math.sin(b); L = R.uniform(1.25, 1.75); lift = R.uniform(0.05, 0.42); card(B, [q, q + o * L * 0.5 + up * lift * L * 0.5, q + o * L + up * (lift * 0.35 - 0.10) * L], unit(up - o * lift), L * 0.30, RECT['rhodo'], 0.16, lambda p, n: unit(n + up * 0.6), lambda p, t, k: 0.55 + 0.45 * t)
        if i % 3 != 1: w = R.uniform(1.25, 1.6); [card(B, [q + up * z - o * w / 2, q + up * (z + lift), q + up * z + o * w / 2], up, w, RECT['truss'], -0.30, lambda p, n: unit(p - q + up * 0.3)) for z, lift, o in ((0.28, 0.30, x), (0.36, 0.32, unit(x + y)))]
    for i in range(16): a = i * 2.4; e = math.radians(R.uniform(5, 60)); d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); q = mid + d * (r, r, h * 0.7) * 0.5; card(B, [q - d * 1.4, q + d * 1.4], unit(np.cross(d, (R.gauss(0, 1), R.gauss(0, 1), 1))), 2.6, RECT['broad1'], 0.1, lambda p, n: unit(p - mid), lambda p, t, k: 0.42, 'y')
    return [B.obj(name, mat('jungle'), True)]

def stalk(B, pts, rad, rect, sides=6, shade=0.8): # a green stem that takes its colour from the middle of a leaf picture
    x0, y0, x1, y1 = rect; n0 = B.k; tube(B, pts, rad, sides, (1, 1), c=(shade,) * 3, close=False); uv = B.uv[-1]; m = (y0 + y1) / 2; uv[:, 1] = np.clip(uv[:, 1] / max(uv[:, 1].max(), 1e-6), 0, 1); B.uv[-1] = np.stack([x0 + (x1 - x0) * (0.12 + 0.6 * uv[:, 1]), m + (y1 - y0) * 0.10 * (np.abs(uv[:, 0] * 2 - 1) - 0.5)], 1)
def strand(B, R, top, L, w=1.3, planes=2): # a hanging vine
    x, y, z = top; a0 = R.uniform(0, 3.1); sx, sy = R.gauss(0, 0.04), R.gauss(0, 0.04); n = max(1, round(L / (w * 2)))
    for i in range(n):
        for k in range(planes): a = a0 + k * 1.57 + i * 0.5; h0, h1 = L * i / n, L * (i + 1) / n; q = np.array([x, y, z]); card(B, [q + (sx * h1, sy * h1, -h1 - 0.15), q + (sx * h0, sy * h0, -h0)], (math.cos(a), math.sin(a), 0), w * (1 - 0.35 * i / n), RECT['ivy'], 0, lambda p, u: unit(u + np.array([0, 0, 0.7])), None, 'y', R.random() < 0.5)
def puff(C, R, c, r, n, size, mid, squash=0.62, keys=('broad1', 'broad2'), seg=2): # a ball of leafy twigs
    c = np.asarray(c, float); ax = np.array([r, r, r * squash])
    for i in range(n):
        a, e = i * 2.39996 + R.gauss(0, 0.25), math.asin(min(1, max(-0.8, -0.55 + 1.55 * (i + 0.5) / n))); d = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)]); w = size * R.uniform(0.8, 1.2); q = c + d * ax * R.uniform(0.42, 0.72); t = unit(d + np.array([R.gauss(0, 0.32), R.gauss(0, 0.32), 0.12 + R.gauss(0, 0.2)])); u = unit(np.cross(t, unit(np.array([R.gauss(0, 1), R.gauss(0, 1), R.gauss(0, 1)]))))
        pts = [q - t * w * 0.35, q + t * w * 0.20, q + t * w * 0.62 - (0, 0, w * 0.06)] if seg == 2 else [q - t * w * 0.35, q + t * w * 0.62]
        card(C, pts, u, w, RECT[R.choice(keys)], 0.2, lambda p, n: unit(unit(p - c) * 0.8 + unit(p - mid) * 0.5 + n * 0.2 + np.array([0, 0, 0.3])), lambda p, t, j: (0.42 + 0.58 * smooth(0.35, 1.0, np.linalg.norm((p - c) / ax))) * (0.72 + 0.28 * smooth(-0.6, 0.5, (p[2] - c[2]) / ax[2])), 'y', R.random() < 0.5)
def giant(name, seed, H=74.0, R0=30.0, trunk=2.5, fins=5, limbs=7, vines=9, leaves=('broad1', 'broad2'), low=False): # the big jungle tree with board roots and an umbrella crown
    R = random.Random(seed); W, C = Build(), Build(); ph = R.uniform(0, 6); Ht = H * 0.60; lean = (R.gauss(0, 0.03), R.gauss(0, 0.03))
    def axis(h): return np.array([lean[0] * h + 0.7 * math.sin(h * 0.06 + ph) * min(1, h / 15), lean[1] * h + 0.7 * math.cos(h * 0.05 + ph) * min(1, h / 15), h])
    def rad(h): return trunk * (0.55 + 0.45 * (1 - h / Ht) ** 0.8) if h < Ht else trunk * 0.5
    hs = [-2, 0, 1.2, 3, 5.5, 9] + [9 + (Ht - 9) * q for q in (0.2, 0.42, 0.7, 1)] if not low else [-2, 1.5, 8, Ht]
    tube(W, [axis(h) for h in hs], [rad(max(h, 0)) for h in hs], 24 if not low else 7, (2, 9), shape=lambda t, i, p: 1 + (1.7 if not low else 0.7) * math.exp(-max(p[2], 0) / 4.6) * max(0, math.cos((t * fins + ph) * 1.0)) ** 1.7 + 0.05 * math.sin(3 * t + p[2] * 0.2), close=False)
    puffs = []; mid = axis(Ht) + (0, 0, H * 0.05)
    for i in range(limbs):
        a = i / limbs * math.tau + R.gauss(0, 0.22) + ph; h = Ht * R.uniform(0.74, 1.0); L = R0 * R.uniform(0.62, 0.92); e = math.radians(R.uniform(24, 46)); pts = arc(axis(h), a, e, L, 4 if not low else 2, math.radians(R.uniform(-8, 14)), R.gauss(0, 0.10)); r0 = trunk * R.uniform(0.30, 0.42); tube(W, pts, [r0 * (1 - 0.72 * j / (len(pts) - 1)) for j in range(len(pts))], 7 if not low else 4, (1, 9), close=False); puffs.append((pts[-1], R.uniform(7.0, 9.5)))
        for j in range(2):
            q = pts[-2 if low else 2 + j]; a2 = a + (1 if j else -1) * R.uniform(0.5, 1.0); L2 = R0 * R.uniform(0.26, 0.42); p2 = arc(q, a2, math.radians(R.uniform(22, 55)), L2, 2 if not low else 1, 0.1)
            if not low: tube(W, p2, [r0 * 0.42, r0 * 0.28, r0 * 0.12], 5, (1, 9), close=False)
            puffs.append((p2[-1], R.uniform(5.5, 8.0)))
        if vines and not low and i % 2 == 0: [strand(C, R, pts[k] - (0, 0, r0 * 0.4), R.uniform(9, 22), 1.5) for k in (2, 3)]
    for i in range(4): a = i * 1.6 + ph; puffs.append((mid + (math.cos(a) * R0 * 0.24, math.sin(a) * R0 * 0.24, H * 0.13 + R.uniform(0, 3)), R.uniform(7.5, 9.5)))
    puffs.append((mid + (0, 0, H * 0.21), 8.5)); k = R0 / 30.0
    for c, r in puffs: puff(C, R, c, r * (k ** 0.6), 7 if low else 17, (8.6 if low else 6.0) * k ** 0.4, mid, 0.60, leaves, 1 if low else 2)
    if vines and not low: [strand(C, R, axis(h) + (math.cos(q) * rad(h) * 1.02, math.sin(q) * rad(h) * 1.02, 0), h * R.uniform(0.5, 0.9), 1.7, 1) for h, q in ((Ht * 0.8, 1.0), (Ht * 0.6, 3.4), (Ht * 0.5, 5.0))]
    return [W.obj(name + '_trunk', mat('barkgrey'), True), C.obj(name + '_crown', mat('jungle'), True)]
def palm(name, seed, H=27.0, lean=0.22, n=17, L=11.5, low=False):
    R = random.Random(seed); W, C = Build(), Build(); a = R.uniform(0, 6.28); f = np.array([math.cos(a), math.sin(a), 0]); pt = lambda t: f * lean * H * t ** 1.8 + np.array([0, 0, H * t]); m = 4 if low else 11
    tube(W, [pt(-0.04)] + [pt(i / m) for i in range(m + 1)], [1.15] + [0.98 * math.exp(-i / m * 7) + 0.62 - 0.14 * i / m for i in range(m + 1)], 5 if low else 9, (1, 3.2), shape=lambda t, i, p: 1 + 0.05 * math.sin(p[2] * 4.4), close=False); top = pt(1.0)
    for i in range(10 if low else n):
        k = (i + 0.5) / (10 if low else n); q = i * 2.39996 + R.gauss(0, 0.1); el = math.radians(80 - 92 * k + R.gauss(0, 5)); l = L * R.uniform(0.86, 1.1) * (0.8 + 0.2 * math.sin(k * 3.1)); frond(C, top + (math.cos(q) * 0.3, math.sin(q) * 0.3, 0.2 - k * 0.5), q, el, -math.radians(R.uniform(62, 88)), l, l * 0.34 * (1.25 if low else 1), RECT['palm'], 3 if low else 7, -0.42, 0.55, 0.45, R.random() < 0.5, R.gauss(0, 0.2))
    return [W.obj(name + '_trunk', mat('barkgrey'), True), C.obj(name + '_crown', mat('jungle'), True)]
def banana(name, seed, stems=((0, 0, 1.0), (2.2, 1.0, 0.78), (-1.3, 1.8, 0.62))):
    R, B = random.Random(seed), Build()
    for x, y, k in stems:
        h = 6.2 * k; top = np.array([x + R.gauss(0, 0.3), y + R.gauss(0, 0.3), h]); stalk(B, [(x, y, -0.4), (x, y, h * 0.5), top], [0.52 * k, 0.40 * k, 0.24 * k], RECT['banana'], 8, 0.72); n = 8
        for i in range(n): q = i * 2.39996 + R.gauss(0, 0.15); t = i / n; l = 8.4 * k * R.uniform(0.8, 1.1); frond(B, top - (0, 0, t * 0.5), q, math.radians(82 - 34 * t + R.gauss(0, 4)), -math.radians(R.uniform(58, 112) * (0.6 + 0.4 * t)), l, l * 0.27, RECT['banana'], 7, 0.20, 0.62, 0.4, R.random() < 0.5, R.gauss(0, 0.25))
    return [B.obj(name, mat('jungle'), True)]
def split(name, seed, n=11, size=3.1): # monstera: big leaves with slits on long stems
    R, B = random.Random(seed), Build()
    for i in range(n):
        a = i * 2.39996; k = (i + 0.5) / n; h = R.uniform(1.6, 3.9) * (1.15 - 0.6 * k); o = R.uniform(0.5, 1.5) + 1.9 * k; base = np.array([math.cos(a) * 0.3, math.sin(a) * 0.3, 0]); f = np.array([math.cos(a), math.sin(a), 0]); p = f * o + (0, 0, h); stalk(B, [base, base + f * o * 0.35 + (0, 0, h * 0.65), p], [0.075, 0.06, 0.045], RECT['banana'], 4, 0.7); w = size * R.uniform(0.75, 1.15); e = math.radians(R.uniform(-50, -12)); d = f * math.cos(e) + np.array([0, 0, math.sin(e)]); u = -f * math.sin(e) + np.array([0, 0, math.cos(e)]); s0 = p - d * w * 0.315; card(B, [s0 + d * w * 0.10, s0 + d * w * 0.45 + u * 0.10, s0 + d * w * 0.98 - u * 0.12 * w], u + np.array([R.gauss(0, .15), R.gauss(0, .15), 0]), w, (RECT['monstera'][0], RECT['monstera'][1] + 0.0375, RECT['monstera'][2], RECT['monstera'][3]), -0.16, lambda q, v: unit(v + np.array([0, 0, 0.6])), lambda q, t, j, h=h: 0.55 + 0.45 * min(1, h / 3), 'y')
    return [B.obj(name, mat('jungle'), True)]
def vines(name, seed, wide=7.0, n=8, L=(6, 15)):
    R, B = random.Random(seed), Build(); [strand(B, R, ((i / (n - 1) - 0.5) * wide + R.gauss(0, 0.2), R.gauss(0, 0.35), 0), R.uniform(*L), R.uniform(1.3, 2.0), 1) for i in range(n)]; return [B.obj(name, mat('jungle'), True)]
def reeds(name, seed, n=13, r=3.2):
    R, B = random.Random(seed), Build()
    for i in range(n): a, d = R.uniform(0, 6.28), r * R.random() ** 0.6; h = R.uniform(2.6, 4.8) * (1.1 - 0.4 * d / r); tuft(B, R, math.cos(a) * d, math.sin(a) * d, 0, h, h * 0.8, 'reed' if i % 4 else 'tuft1')
    return [B.obj(name, mat('ground'), True)]
FAR = {'fir_a': (0, 0, 320, 1024), 'fir_b': (320, 0, 320, 1024), 'fir_c': (640, 0, 320, 1024), 'giant_a': (960, 320, 704, 704), 'giant_b': (1664, 534, 384, 490), 'palm_a': (960, 0, 320, 320)}
TREES = {'fir_a': (fir, 1, 78, 10.5, 0.15, 1.35), 'fir_b': (fir, 2, 62, 9.0, 0.08, 1.1), 'fir_c': (fir, 3, 92, 11.5, 0.22, 1.6), 'giant_a': (giant, 4, 74, 30, 2.5), 'giant_b': (giant, 5, 45, 18, 1.35, 4, 5, 0, ('broad2',)), 'palm_a': (palm, 6, 27, 0.22), 'palm_b': (palm, 7, 19, 0.38, 15, 10)}
def tree(k, low=False): f, seed, *a = TREES[k]; return f(k + ('_low' if low else ''), seed, *a, low=low)
def snap_far(): # photographs every tree for the flat ones far away
    c, d, size = np.zeros((1024, 2048, 4), np.float32), np.full((1024, 2048, 3), (0.5, 0.5, 1), np.float32), {}; sky(1.05); bpy.context.scene.cycles.transparent_max_bounces = 256; bpy.context.scene.cycles.max_bounces = 6
    for k, (x, y, w, h) in FAR.items():
        o = tree(k); v = np.vstack([verts(q) for q in o]); tall = v[:, 2].max() + 0.6; wide = max(tall * w / h, 2 * np.abs(v[:, 0]).max() + 0.5); tall = wide * h / w; a, b = side_view(o, wide, tall, max(w, h)); a, b = a[:h, :w], b[:h, :w]; a = bleed(a); m = a[..., 3:] > 0.3; c[y:y + h, x:x + w] = a; d[y:y + h, x:x + w] = np.where(m, b[..., :3], (0.5, 0.5, 1)); size[k] = (float(wide), float(tall)); say('far', k, size[k]); [bpy.data.objects.remove(q) for q in o]
    save('p_far_color', c); save('p_far_normal', d, True); json.dump(size, open(os.path.join(OUT, 'far.json'), 'w'))
def far(k): # two pictures that cross
    x, y, w, h = FAR[k]; wide, tall = json.load(open(os.path.join(OUT, 'far.json')))[k]; q = 2; rect = ((x + q) / 2048, (y + 1) / 1024, (x + w - q) / 2048, (y + h - q) / 1024); B = Build()
    for a in (0.0, math.pi / 2): n = np.array([math.cos(a), math.sin(a), 0]); card(B, [(0, 0, -0.5), (0, 0, tall * 0.5), (0, 0, tall)], n, wide, rect, 0, lambda p, u: unit(u * 0.12 + np.array([p[0], p[1], 0]) / wide * 1.1 + np.array([0, 0, 0.75])), None, 'y')
    return B.obj(k + '_far', mat('far'), True)
