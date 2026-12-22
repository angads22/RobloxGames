# The base camp: tents, lookout, rope bridge, jetty, fire, crates.  WHAT=sheets paints wood and canvas, WHAT=look shows everything
# wood = weathered boards, grain runs up the picture, 6 boards side by side. camp = canvas | rope | metal | leather, side by side. Both repeat upwards
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
from trees import mat, img
import trees as T
N = 1024
def lin(c): return np.clip(c, 0, 1) ** (1 / 2.2)
def sheets():
    y, x = np.mgrid[0:N, 0:N] / N; k = 6; col, h = np.zeros((N, N, 3)), np.zeros((N, N)); R = np.random.default_rng(3)
    for b in range(k):
        m = (np.floor(x * k) == b); u = x * k - b; wob = fbm(N, 20 + b, 1.2, 1.5) * 0.045 + fbm(N, 40 + b, 2, 5) * 0.018; ring = u + wob; kn = np.zeros((N, N)); push = np.zeros((N, N))
        for _ in range(2): kx, ky, r = R.uniform(0.25, 0.75), R.random(), R.uniform(0.035, 0.070); dy = (y - ky + 0.5) % 1 - 0.5; d = np.hypot((u - kx) / 1.0, dy * k * 0.55); push += np.sign(u - kx) * np.exp(-(d / (r * 3.2)) ** 2) * 0.10; kn = np.maximum(kn, smooth(r * 1.25, r * 0.55, d))
        ring = ring - push; g = 0.5 + 0.5 * np.sin(ring * 46 + b * 2.1); fine = fbm(N, 60 + b, 190, 5, 1.6); mid = fbm(N, 80 + b, 46, 2.5, 1.8); tone = np.clip(0.50 + 0.17 * (g - 0.5) + 0.10 * fine + 0.10 * mid + R.uniform(-0.07, 0.07), 0, 1); c = ramp(tone, ((0.15, (0.028, 0.020, 0.014)), (0.42, (0.120, 0.084, 0.056)), (0.62, (0.245, 0.182, 0.125)), (0.9, (0.40, 0.325, 0.245))))
        crack = smooth(1.75, 2.35, fbm(N, 100 + b, 70, 1.4, 1.7)) * 0.9; c = c * (1 - 0.80 * crack)[..., None]; c = c * (1 - 0.70 * kn)[..., None] + np.array([0.045, 0.024, 0.013]) * (0.70 * kn)[..., None]; e = np.minimum(u, 1 - u); c = c * (0.55 + 0.45 * smooth(0.0, 0.055, e))[..., None]; col[m] = c[m]; h[m] = (0.30 * g + 0.22 * fine * 0.5 - 1.2 * crack - 0.4 * kn + 0.5 * smooth(0, 0.05, e))[m]
    moss = smooth(0.55, 1.35, fbm(N, 7, 3, 3) + 0.45 * fbm(N, 8, 26, 26)) * 0.55; col = col * (1 - moss)[..., None] + (np.array([0.070, 0.085, 0.022]) * (0.75 + 0.45 * fbm(N, 9, 90, 90)[..., None])).clip(0.01, 1) * moss[..., None]; grey = smooth(-0.6, 1.0, fbm(N, 11, 2, 2)) * 0.35; col = col * (1 - grey)[..., None] + (col.mean(2, keepdims=True) * (1.08, 1.03, 0.97)) * grey[..., None]
    save('wood_color', lin(col)); save('wood_normal', bumps(h, 1.7), True); save('wood_rough', np.repeat((0.74 + 0.10 * moss + 0.04 * fbm(N, 12, 60, 20))[..., None], 3, 2), True)
    col, h, ro = np.zeros((N, N, 3)), np.zeros((N, N)), np.full((N, N), 0.86); u = x * N; v = y * N; wa, we = 0.5 + 0.5 * np.sin(u * math.tau / 4), 0.5 + 0.5 * np.sin(v * math.tau / 4); weave = np.where(((u // 4 + v // 4) % 2) == 0, wa, we); c = np.array([0.215, 0.190, 0.120]) * (0.80 + 0.30 * weave + 0.07 * fbm(N, 13, 200, 200))[..., None]
    stain = smooth(-0.2, 1.7, fbm(N, 14, 3, 3) + 0.4 * fbm(N, 15, 14, 14)); c = c * (1 - 0.45 * stain)[..., None] + np.array([0.082, 0.066, 0.036]) * (0.45 * stain)[..., None]; green = smooth(0.7, 1.7, fbm(N, 16, 4, 4)) * 0.45; c = c * (1 - green)[..., None] + np.array([0.066, 0.078, 0.028]) * green[..., None]; seam = np.minimum(np.abs(x - 0.01), np.abs(x - 0.35)); st = smooth(0.004, 0.002, np.abs(seam - 0.007)) * (np.sin(v * math.tau / 12) > -0.2); c = c * (1 - 0.5 * st)[..., None]; hh = 0.35 * weave + 1.4 * smooth(0.012, 0.0, seam) + 1.1 * fbm(N, 17, 9, 5); m = x < 0.70; col[m] = c[m]; h[m] = hh[m]
    for x0, x1, kind in ((0.70, 0.80, 'rope'), (0.80, 0.90, 'metal'), (0.90, 1.01, 'leather')):
        m = (x >= x0) & (x < x1); q = (x - x0) / (0.1)
        if kind == 'rope': tw = q * 3 + y * 64; s = tw - np.floor(tw); rnd = np.sin(s * math.pi) ** 0.6; c = np.array([0.33, 0.245, 0.135]) * (0.25 + 0.75 * rnd + 0.10 * fbm(N, 18, 150, 60))[..., None]; hh = rnd * 3.0; rr = 0.9
        if kind == 'metal': rust = smooth(0.0, 1.2, fbm(N, 19, 12, 12) + 0.5 * fbm(N, 21, 60, 60)); c = np.array([0.060, 0.062, 0.062]) * (1 + 0.15 * fbm(N, 22, 90, 90))[..., None] * (1 - rust)[..., None] + np.array([0.155, 0.060, 0.022]) * (0.8 + 0.25 * fbm(N, 23, 120, 120))[..., None] * rust[..., None]; hh = 0.5 * rust * fbm(N, 24, 80, 80); rr = 0.42 + 0.42 * rust
        if kind == 'leather': c = np.array([0.300, 0.052, 0.032]) * (0.80 + 0.12 * fbm(N, 25, 60, 60) + 0.10 * weave)[..., None]; hh = 0.35 * weave + 0.6 * fbm(N, 26, 8, 6); rr = 0.85
        col[m] = c[m]; h[m] = hh[m]; ro[m] = (rr if np.ndim(rr) else np.full((N, N), rr))[m]
    save('camp_color', lin(col)); save('camp_normal', bumps(h, 1.0), True); save('camp_rough', np.repeat(ro[..., None], 3, 2), True); say('sheets')

class Camp: # collects boards, poles, cloth and rope for one model
    def __init__(s, seed): s.w, s.c, s.b, s.R = Build(), Build(), Build(), np.random.default_rng(seed)
    def box(s, a, b, wide, thick, up=(0, 0, 1), B=None, strip=None, scale=8.0): # a board from a to b with slightly broken edges
        a, b = np.array(a, float), np.array(b, float); d = b - a; L = np.linalg.norm(d); d = d / L; side = unit(np.cross(d, up)); n = np.cross(side, d); e = min(0.05, thick * 0.25, wide * 0.2); B = B or s.w; k = s.R.integers(6) if strip is None else strip; v0 = s.R.random(); U0, U1 = strip if B is s.c else ((k + 0.04) / 6, (k + 0.96) / 6)
        w, t = wide / 2, thick / 2; ring = [(-w + e, t), (w - e, t), (w, t - e), (w, -t + e), (w - e, -t), (-w + e, -t), (-w, -t + e), (-w, t - e)]; per = [0]
        for i in range(8): q, r = ring[i], ring[(i + 1) % 8]; per.append(per[-1] + math.hypot(q[0] - r[0], q[1] - r[1]))
        V, F, UV = [], [], []
        for i in range(8): # every side has its own corners, so edges stay sharp
            q, r = ring[i], ring[(i + 1) % 8]; flat = i in (0, 4); u0, u1 = (U0, U1) if flat else (U0, U0 + (U1 - U0) * min(1, max(thick, 0.12) / wide)); j = len(V)
            for p, z, u in ((q, 0, u0), (r, 0, u1), (r, L, u1), (q, L, u0)): V.append(a + d * z + side * p[0] + n * p[1]); UV.append((u, v0 + z / scale))
            F.append((j + 3, j + 2, j + 1, j))
        for z in (0, L): # ends
            j = len(V)
            for p in ring: V.append(a + d * z + side * p[0] + n * p[1]); UV.append((U0 + (U1 - U0) * (0.5 + p[0] / wide * 0.9), v0 + p[1] / scale * 0.6))
            F.append(tuple(range(j, j + 8)) if z == 0 else tuple(range(j + 7, j - 1, -1)))
        B.add(V, F, UV)
    def log(s, a, b, r0, r1=None, sides=8, bark=False, seg=3): # a round pole
        a, b = np.array(a, float), np.array(b, float); L = np.linalg.norm(b - a); r1 = r1 or r0; k = s.R.integers(6); ph = s.R.uniform(0, 6); B = Build(); q = np.cross(unit(b - a), (0.3, 0.2, 1)); tube(B, [a + (b - a) * i / seg + q * math.sin(i / seg * math.pi + ph) * 0.02 * L ** 0.5 * r0 for i in range(seg + 1)], [r0 + (r1 - r0) * i / seg for i in range(seg + 1)], sides, (1, 1)); v, uv = np.concatenate(B.v), np.concatenate(B.uv); u = uv[:, 0] - np.floor(uv[:, 0]); t = np.clip((v - a) @ unit(b - a), 0, L)
        for p, r, d in ((a, r0, -1), (b, r1, 1)): # cut ends
            n = unit(b - a) * d; e1 = unit(np.cross(n, (0.31, 0.22, 0.93))); e2 = np.cross(n, e1); s.w.add([p + n * r * 0.02] + [p + (e1 * math.cos(q) + e2 * math.sin(q)) * r * 1.01 for q in np.arange(sides) / sides * math.tau], [(0, i + 1, (i + 1) % sides + 1) for i in range(sides)], [((k + 0.5) / 6, ph)] + [((k + 0.5 + 0.42 * math.cos(q)) / 6, ph + 0.05 * math.sin(q)) for q in np.arange(sides) / sides * math.tau])
        if bark: s.b.add(v, B.f, np.stack([uv[:, 0], t / 7.0], 1))
        else: s.w.add(v, B.f, np.stack([(k + 0.06 + 0.88 * np.abs(1 - 2 * np.clip(uv[:, 0], 0, 1))) / 6, ph + t / 8], 1))
    def rope(s, pts, r=0.07, sides=5): B = Build(); tube(B, pts, [r] * len(pts), sides, (1, 1)); v, uv = np.concatenate(B.v), np.concatenate(B.uv); L = np.concatenate([[0], np.cumsum([np.linalg.norm(np.subtract(pts[i + 1], pts[i])) for i in range(len(pts) - 1)])]); t = np.repeat(L, sides + 1); t = np.concatenate([t, np.full(max(0, len(v) - len(t)), L[-1])])[:len(v)]; s.c.add(v, B.f, np.stack([0.705 + 0.09 * np.clip(uv[:, 0], 0, 1), t / 4.0], 1))
    def cloth(s, f, nu, nv, u=(0.01, 0.69), v=(0, 1.0)): # a sheet: f(0..1, 0..1) = where
        P = [f(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]; s.c.add(P, [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i) for j in range(nv) for i in range(nu)], [(u[0] + (u[1] - u[0]) * i / nu, v[0] + (v[1] - v[0]) * j / nv) for j in range(nv + 1) for i in range(nu + 1)])
    def iron(s, a, b, wide, thick, up=(0, 0, 1)): s.box(a, b, wide, thick, up, s.c, (0.81, 0.89), 5.0)
    def done(s, name, bark='bark'):
        out = []
        for B, k, m in ((s.w, '_wood', 'wood'), (s.c, '_cloth', 'camp'), (s.b, '_bark', bark)):
            if B.k: o = B.obj(name + k, mat(m)); out.append(o); only(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(38)) if hasattr(bpy.ops.object, 'shade_smooth_by_angle') else None
        return out
def sag(a, b, deep, n=8): return [np.array(a, float) * (1 - i / n) + np.array(b, float) * i / n - np.array([0, 0, deep * 4 * (i / n) * (1 - i / n)]) for i in range(n + 1)]
def lashing(c, p, r=0.32, turns=3): c.rope([np.array(p) + (math.cos(t * 1.05) * r, math.sin(t * 1.05) * r, (t / (6 * turns) - 0.5) * 0.42) for t in range(6 * turns + 1)], 0.055, 4)

def tent():
    c = Camp(1); L, W, H = 13.0, 5.6, 7.6; ridge = lambda t: H - 0.42 * math.sin(t * math.pi)
    def roof(m):
        def f(u, t): z0 = ridge(t); s_ = u; x = m * (0.05 + W * s_); z = z0 * (1 - s_) + 0.25 * s_; dip = 0.55 * math.sin(s_ * math.pi) * (0.55 + 0.45 * math.sin(t * math.pi)); w = 0.07 * math.sin(t * 23 + s_ * 6) * s_; return np.array([x - m * dip * 0.6, (t - 0.5) * L + 0.10 * math.sin(s_ * 9 + t * 4), z - dip * 0.7 + w])
        return f
    for m in (1, -1): c.cloth(roof(m), 12, 14, v=(0, 1.0) if m > 0 else (0.3, 1.3))
    c.cloth(lambda u, t: np.array([(u - 0.5) * 2 * W * (1 - t) * 0.985, L / 2 - 0.10 + 0.25 * math.sin(u * 9) * (1 - t) * 0.4, ridge(1) * t * 0.985 + 0.05]), 10, 8, v=(0.1, 0.8)) # back wall
    for m in (1, -1): c.cloth(lambda u, t, m=m: np.array([m * (W * (1 - t) * (0.60 + 0.40 * u) * 0.99), -L / 2 + 0.06 - (1 - u) * (1.5 + 0.35 * math.sin(t * 8)) * (1 - t) ** 0.6 + 0.12 * math.sin(u * 16), ridge(0) * t * 0.985 + 0.05]), 8, 9, u=(0.01, 0.4)) # open flaps
    for y in (-L / 2 - 0.12, L / 2 - 0.35):
        for m in (1, -1): c.log((m * (W + 0.15), y, -0.4), (-m * 0.75, y + m * 0.18, H + 1.1), 0.17, 0.13)
        lashing(c, (0, y, H + 0.12))
    c.log((0, -L / 2 - 1.1, H + 0.12), (0, L / 2 + 0.8, H + 0.12), 0.15, 0.13)
    for m in (1, -1):
        for y in (-L * 0.42, 0, L * 0.42): e = np.array([m * (W + 3.1), y * 1.12, 0.12]); c.rope([np.array([m * W * 0.80, y, H * 0.20 + 0.25]), e], 0.045, 4); c.log(e + (m * 0.10, 0, 0.55), e - (m * 0.25, 0, 0.7), 0.10, 0.05, 6)
    c.cloth(lambda u, t: np.array([(u - 0.5) * 2 * W * 0.86, (t - 0.5) * L * 0.95, 0.10 + 0.03 * math.sin(u * 13 + t * 9)]), 4, 4, v=(0, 1.4)) # floor
    c.cloth(lambda u, t: np.array([-2.7 + (u - 0.5) * 2.7 + 0.05 * math.sin(t * 20), (t - 0.45) * 8.2, 0.16 + 0.42 * math.sin(max(0.001, min(u, 0.999)) * math.pi) ** 0.5 + 0.07 * math.sin(t * 17)]), 8, 10, u=(0.905, 0.995)); c.log((-4.0, 4.4, 0.55), (-1.4, 4.4, 0.55), 0.42, 0.42, 10) # bed
    return c.done('tent')
def tarp():
    c = Camp(2); A, D = 8.0, 6.0; top = {(-1, -1): 8.2, (1, -1): 8.6, (-1, 1): 6.4, (1, 1): 6.8}
    def f(u, t): z = sum(top[(a, b)] * (u if a > 0 else 1 - u) * (t if b > 0 else 1 - t) for a in (-1, 1) for b in (-1, 1)); e = 4 * u * (1 - u), 4 * t * (1 - t); return np.array([(u - 0.5) * 2 * A * (1 - 0.06 * e[1]), (t - 0.5) * 2 * D * (1 - 0.06 * e[0]), z - 0.95 * e[0] * e[1] - 0.25 * (e[0] * (1 - e[1]) + e[1] * (1 - e[0])) + 0.05 * math.sin(u * 21 + t * 13)])
    c.cloth(f, 16, 12, v=(0, 1.1))
    for (a, b), z in top.items(): c.log((a * (A + 0.15), b * (D + 0.12), -0.5), (a * (A + 0.05), b * (D + 0.05), z + 0.5), 0.17, 0.13); lashing(c, (a * (A + 0.06), b * (D + 0.05), z), 0.2, 2); c.rope([(a * (A + 0.05), b * (D + 0.05), z + 0.1), (a * (A + 3.4), b * (D + 2.4), 0.1)], 0.045, 4); c.log((a * (A + 3.5), b * (D + 2.5), 0.5), (a * (A + 3.2), b * (D + 2.2), -0.6), 0.1, 0.05, 6)
    return c.done('tarp')
def table():
    c = Camp(3)
    for i in range(5): c.box((-4.1 + c.R.uniform(-.12, .12), (i - 2) * 0.72, 3.05), (4.1 + c.R.uniform(-.12, .12), (i - 2) * 0.72, 3.05), 0.68, 0.18)
    for m in (1, -1):
        c.box((m * 3.0, -1.7, 2.87), (m * 3.0, 1.7, 2.87), 0.34, 0.22)
        for q in (1, -1): c.box((m * 3.0, q * 1.55, 0), (m * 3.0, -q * 1.0, 2.85), 0.32, 0.24, (1, 0, 0))
        c.box((-4.3, m * 3.0, 1.62), (4.3, m * 3.0, 1.62), 0.95, 0.18)
        for q in (1, -1): c.box((q * 3.0, m * 3.0, 0), (q * 3.0, m * 3.0, 1.55), 0.7, 0.26, (1, 0, 0))
    c.cloth(lambda u, t: np.array([-1.7 + (u - 0.5) * 3.2, (t - 0.5) * 2.1, 3.165 + 0.05 * abs(math.sin(u * 5))]), 6, 3, u=(0.05, 0.30), v=(0.2, 0.35)) # map
    return c.done('table')
def crate():
    c = Camp(4); s = 1.55
    for z in range(4):
        for m in (1, -1): h = 0.42 + z * 0.80; c.box((-s, m * s, h), (s, m * s, h), 0.74, 0.14, (0, m, 0)); c.box((m * s, -s, h), (m * s, s, h), 0.74, 0.14, (m, 0, 0))
    for i in range(4): c.box((-s - 0.02, (i - 1.5) * 0.79, 3.3), (s + 0.02, (i - 1.5) * 0.79, 3.3), 0.74, 0.14)
    for a in (1, -1):
        for b in (1, -1): c.box((a * (s + 0.09), b * (s + 0.09), 0.02), (a * (s + 0.09), b * (s + 0.09), 3.34), 0.36, 0.36, (1, 0, 0))
    for m in (1, -1): c.box((-s, m * (s + 0.13), 0.45), (s, m * (s + 0.13), 2.95), 0.44, 0.12, (0, m, 0)); c.box((m * (s + 0.13), -s, 2.95), (m * (s + 0.13), s, 0.45), 0.44, 0.12, (m, 0, 0)); c.rope([(m * (s + 0.2), -0.5, 1.9), (m * (s + 0.42), -0.3, 1.55), (m * (s + 0.42), 0.3, 1.55), (m * (s + 0.2), 0.5, 1.9)], 0.06, 5)
    return c.done('crate')
def barrel():
    c = Camp(5); n = 14; r = lambda t: 1.18 + 0.30 * math.sin(t * math.pi)
    for i in range(n):
        a0, a1 = i / n * math.tau, (i + 0.965) / n * math.tau; k = c.R.integers(6); v = c.R.random(); P, U = [], []
        for j in range(7): t = j / 6; P += [(math.cos(a) * r(t), math.sin(a) * r(t), t * 3.7) for a in (a0, a1)]; U += [((k + 0.06) / 6, v + t * 0.46), ((k + 0.94) / 6, v + t * 0.46)]
        c.w.add(P, [(j * 2, j * 2 + 1, j * 2 + 3, j * 2 + 2) for j in range(6)], U)
    for i in range(5): y = (i - 2) * 0.46; w = math.sqrt(max(0.02, 1.12 ** 2 - y * y)); c.box((-w, y, 3.52), (w, y, 3.52), 0.44, 0.12)
    for z in (0.35, 1.15, 2.55, 3.35): t = z / 3.7; B = Build(); q = r(t) + 0.03; P = [(math.cos(i / 20 * math.tau) * (q + 0.01), math.sin(i / 20 * math.tau) * (q + 0.01), z + d) for i in range(21) for d in (-0.13, 0.13)]; c.c.add(P, [(i * 2, i * 2 + 2, i * 2 + 3, i * 2 + 1) for i in range(20)], [(0.815 + 0.07 * (j % 2), j // 2 / 20) for j in range(42)])
    return c.done('barrel')
def bench():
    c = Camp(6); c.log((-4.4, 0, 1.25), (4.4, 0, 1.25), 0.95, 0.88, 12, True, 5)
    for m in (1, -1): c.log((m * 2.9, -1.3, 0.35), (m * 2.9, 1.3, 0.35), 0.52, 0.48, 9, True)
    return c.done('bench')
def fire(): # logs leaning together, a tripod with a pot. The stones round it are real boulders, made small
    c = Camp(7)
    for i in range(7): a = i / 7 * math.tau + 0.2; c.log((math.cos(a) * 1.75, math.sin(a) * 1.75, 0.10), (-math.cos(a) * 0.22, -math.sin(a) * 0.22, 1.75), 0.25, 0.19, 8, True)
    for i in range(3): a = i / 3 * math.tau + 0.6; c.log((math.cos(a) * 3.1, math.sin(a) * 3.1, -0.3), (-math.cos(a) * 0.35, -math.sin(a) * 0.35, 6.4), 0.12, 0.09, 7)
    lashing(c, (0, 0, 5.75), 0.24, 2); c.rope([(0, 0, 5.6), (0, 0, 3.75)], 0.045, 4); P, F, U = [], [], []; prof = ((0.05, 2.35), (0.62, 2.40), (0.92, 2.75), (0.95, 3.20), (0.82, 3.52), (0.90, 3.62), (0.80, 3.60), (0.74, 3.45), (0.84, 3.1), (0.6, 2.6), (0.05, 2.5)); n = 16
    for r, z in prof: P += [(math.cos(i / n * math.tau) * r, math.sin(i / n * math.tau) * r, z) for i in range(n + 1)]; U += [(0.81 + 0.08 * abs(1 - 2 * i / n), z * 0.3) for i in range(n + 1)]
    c.c.add(P, [(j * (n + 1) + i, j * (n + 1) + i + 1, (j + 1) * (n + 1) + i + 1, (j + 1) * (n + 1) + i) for j in range(len(prof) - 1) for i in range(n)], U); c.rope([(math.cos(t) * 0.86, 0, 3.5 + math.sin(t) * 0.5) for t in np.linspace(0, math.pi, 9)], 0.04, 4); return c.done('fire')
def lamp(): # a post with a lantern. The light itself is added in Studio, at (1.62, 0, 6.1)
    c = Camp(8); c.log((0, 0, -0.8), (0.12, 0, 8.4), 0.22, 0.17, 8); c.log((-0.3, 0, 7.75), (2.1, 0, 7.95), 0.12, 0.09, 7); c.log((0.05, 0, 6.6), (1.15, 0, 7.8), 0.09, 0.08, 6); lashing(c, (0.1, 0, 7.75), 0.24, 2); x = 1.62; c.rope([(x, 0, 7.85), (x, 0, 7.05)], 0.035, 4)
    for z, r in ((5.35, 0.42), (6.72, 0.42)): c.iron((x - r, 0, z), (x + r, 0, z), r * 2, 0.10)
    c.iron((x - 0.27, 0, 6.88), (x + 0.27, 0, 6.88), 0.54, 0.22)
    for a in (1, -1):
        for b in (1, -1): c.iron((x + a * 0.35, b * 0.35, 5.35), (x + a * 0.35, b * 0.35, 6.72), 0.07, 0.07, (1, 0, 0))
    return c.done('lamp')
def tower(): # platform at 20, ladder at the front
    c = Camp(9); a, b, H = 5.4, 4.2, 20.0
    for x in (1, -1):
        for y in (1, -1): c.log((x * a, y * a, -1.5), (x * b, y * b, H + 9.2), 0.50, 0.36, 9, True, 4)
    at = lambda z: a + (b - a) * z / (H + 9.2)
    for z0, z1 in ((1.2, 9.6), (9.6, 18.6)):
        for m in (1, -1):
            for q in (1, -1): p0, p1 = at(z0), at(z1); c.log((-p0 * q, m * (p0 + 0.35 * q), z0), (p1 * q, m * (p1 + 0.35 * q), z1), 0.22, 0.20, 7); c.log((m * (p0 + 0.35 * q), -p0 * q, z0), (m * (p1 + 0.35 * q), p1 * q, z1), 0.22, 0.20, 7)
    for z in (9.6, 19.2):
        p = at(z) + 0.2
        for m in (1, -1): c.log((-p - 0.9, m * p, z), (p + 0.9, m * p, z), 0.30, 0.28, 8); c.log((m * p, -p - 0.9, z + 0.3), (m * p, p + 0.9, z + 0.3), 0.30, 0.28, 8); [lashing(c, (m * p, q * p, z + 0.15), 0.62, 2) for q in (1, -1)]
    for i in range(12): x = (i - 5.5) * 1.02; c.box((x, -6.1 + c.R.uniform(-.2, .2), H), (x, 6.1 + c.R.uniform(-.2, .2), H), 0.96, 0.24)
    p = at(H + 3)
    for z in (H + 1.9, H + 3.6):
        for m in (1, -1): c.log((m * (p + .3), -p - 0.6, z), (m * (p + .3), p + 0.6, z), 0.17, 0.15, 7); c.log((-p - 0.6, p + .3, z), (p + 0.6, p + .3, z), 0.17, 0.15, 7) if m > 0 else [c.log((q * (p + 0.6), -p - .3, z), (q * 1.7, -p - .3, z), 0.17, 0.15, 7) for q in (1, -1)]
    for q in (1, -1): c.log((q * 1.7, -p - .3, H), (q * 1.7, -p - .3, H + 4.1), 0.18, 0.15, 7)
    z = H + 9.0
    for m in (1, -1): c.cloth(lambda u, t, m=m: np.array([m * (0.1 + 6.6 * u), (t - 0.5) * 13.6, z + 3.3 - 4.0 * u - 0.55 * math.sin(u * math.pi) * (0.6 + 0.4 * math.sin(t * math.pi)) + 0.10 * math.sin(t * 25) * u]), 9, 12, v=(0, 1.1)); c.log((m * at(z), -6.4, z), (m * at(z), 6.4, z), 0.20, 0.18, 7)
    c.log((0, -7.2, z + 3.2), (0, 7.2, z + 3.2), 0.18, 0.16, 7)
    for y in (-at(z), at(z)): c.log((0, y, z - 0.2), (0, y, z + 3.3), 0.18, 0.15, 7); c.log((-at(z) - 0.4, y, z), (at(z) + 0.4, y, z), 0.2, 0.18, 7)
    for m in (1, -1): c.log((m * 0.95, -9.4, -0.5), (m * 0.95, -5.6, H + 3.4), 0.17, 0.15, 7)
    for i in range(17): t = (i + 0.7) / 18.2; c.log((-1.2, -9.4 + 3.8 * t, -0.5 + (H + 3.9) * t), (1.2, -9.4 + 3.8 * t, -0.5 + (H + 3.9) * t), 0.12, 0.11, 6)
    return c.done('tower')
def bridge(L=56.0, deep=4.6): # hangs between two posts pairs, along y
    c = Camp(10); at = lambda t: np.array([0, (t - 0.5) * L, -deep * 4 * t * (1 - t)]); n = 46
    for i in range(n):
        t = (i + 0.5) / n
        if i in (17, 31): continue
        p = at(t); tw = c.R.normal(0, 0.035); c.box(p + (-2.35, tw * 2, 0.02), p + (2.35, -tw * 2, c.R.normal(0, 0.05)), 1.0, 0.17, (0, 0, 1))
    for m in (1, -1):
        c.rope([at(t) + (m * 1.95, 0, -0.16) for t in np.linspace(0, 1, 25)], 0.13, 6); top = lambda t: at(t) * (1, 1, 0.86) + np.array([m * 2.45, 0, 3.3 - 0.35 * math.sin(t * math.pi)]); c.rope([top(t) for t in np.linspace(0, 1, 25)], 0.13, 6)
        for i in range(23): t = (i + 0.5) / 23; c.rope([top(t), at(t) + (m * 2.0, 0, -0.1)], 0.045, 4); c.rope([top(t), at(min(1, t + 0.5 / 23)) + (m * 2.0, 0, -0.1)], 0.035, 4) if i % 2 else None
        for q in (1, -1): c.log((m * 2.6, q * (L / 2 + 0.3), -4.0), (m * 2.6, q * (L / 2 + 0.3), 4.6), 0.52, 0.44, 9, True); lashing(c, (m * 2.6, q * (L / 2 + 0.3), 3.3), 0.62, 3); lashing(c, (m * 2.6, q * (L / 2 + 0.3), 0.0), 0.66, 2); c.rope([(m * 2.6, q * (L / 2 + 0.3), 3.6), (m * 3.4, q * (L / 2 + 6.5), -0.6)], 0.11, 5)
    return c.done('bridge')
def dock(): # a jetty along y, top at 0
    c = Camp(11); L = 26.0
    for i in range(25): y = (i + 0.5) * L / 25; c.box((-3.5 + c.R.uniform(-.2, .2), y, 0), (3.5 + c.R.uniform(-.2, .2), y, c.R.normal(0, 0.03)), 0.96, 0.22)
    for m in (1, -1): c.log((m * 2.7, -0.6, -0.42), (m * 2.7, L + 0.4, -0.42), 0.30, 0.27, 8, False, 4)
    for i in range(5):
        for m in (1, -1): y = 1.2 + i * (L - 2.0) / 4; c.log((m * 3.05, y, -11.0), (m * 3.05, y, 1.5 + (1.2 if i == 4 else 0) + c.R.uniform(0, .5)), 0.44, 0.38, 9, True); lashing(c, (m * 3.05, y, -0.1), 0.56, 2)
    c.rope(sag((3.05, L - 0.9, 1.6), (4.6, L + 3.0, -0.9), 0.5, 6), 0.08, 5); return c.done('dock')
def canoe():
    c = Camp(12); L = 8.2
    def hull(k): # k = 0 outside, 1 inside
        def f(u, t): a = (u - 0.5) * math.pi; y = (t - 0.5) * 2; w = 1.75 * (1 - abs(y) ** 2.6) ** 0.75 + 0.03; d = 1.45 * (1 - 0.18 * abs(y) ** 3); up = 0.85 * abs(y) ** 3.2; q = 1 - 0.10 * k; return np.array([math.sin(a) * w * q, y * L * (1 - 0.012 * k), up + 1.5 - math.cos(a) ** 0.7 * d * q if math.cos(a) > 1e-6 else up + 1.5])
        return f
    for k in (0, 1): P = [hull(k)(i / 12, j / 22) for j in range(23) for i in range(13)]; c.w.add(P, [((j * 13 + i, j * 13 + i + 1, j * 13 + i + 14, j * 13 + i + 13) if k else (j * 13 + i, j * 13 + i + 13, j * 13 + i + 14, j * 13 + i + 1)) for j in range(22) for i in range(12)], [(i / 12 * 0.98 + 0.01, j / 22 * 2.0) for j in range(23) for i in range(13)])
    for m in (1, -1): c.rope([hull(0)(1 if m > 0 else 0, j / 20) + (0, 0, 0.03) for j in range(21)], 0.11, 5)
    for y in (-3.6, 0.4, 4.0): w = 1.75 * (1 - abs(y / L) ** 2.6) ** 0.75 - 0.08; c.box((-w, y, 1.32), (w, y, 1.32), 0.85, 0.14)
    c.log((-0.7, -5.2, 1.55), (0.9, 3.3, 1.65), 0.09, 0.08, 6); c.box((0.9, 3.3, 1.65), (1.25, 5.2, 1.68), 0.75, 0.10); return c.done('canoe')
def sign():
    c = Camp(13); c.log((0, 0, -1.0), (0.1, 0.05, 8.2), 0.30, 0.24, 9, True)
    for z, d, L in ((7.1, 1, 4.6), (5.7, -1, 4.2), (4.35, 1, 3.8)): c.box((-d * 0.9, -0.36, z), (d * (L - 0.9), -0.36, z + 0.12 * d), 1.12, 0.16, (0, -1, 0)); c.box((d * (L - 1.0), -0.37, z - 0.32 + 0.12 * d), (d * (L - 0.25), -0.37, z + 0.02 + 0.12 * d), 0.62, 0.15, (0, -1, 0)); c.box((d * (L - 1.0), -0.37, z + 0.36 + 0.12 * d), (d * (L - 0.25), -0.37, z + 0.02 + 0.12 * d), 0.62, 0.15, (0, -1, 0))
    return c.done('sign')
PARTS = {f.__name__: f for f in (tent, tarp, table, crate, barrel, bench, fire, lamp, tower, bridge, dock, canoe, sign)}
if __name__ == '__main__':
    start(int(os.environ.get('SAMPLES', 24))); W = os.environ.get('WHAT', 'look')
    if 'sheets' in W: sheets()
    if 'look' in W:
        spots = {'tent': (-20, 6, 0.5), 'tarp': (6, 16, 0), 'table': (6, 16, 0), 'crate': (14, 9, 0.3), 'barrel': (18.5, 9.5, 0), 'bench': (-3, 3, 0.4), 'fire': (0, -5, 0), 'lamp': (-9, 6, 0), 'tower': (33, 20, 0), 'bridge': (62, 10, 0), 'dock': (47, -14, 0), 'canoe': (15, -8, 1.1), 'sign': (-9, -8, 0)}
        for k, (x, y, r) in spots.items():
            for o in PARTS[k](): o.location = (x, y, 5 if k == 'bridge' else 1.2 if k == 'dock' else 0); o.rotation_euler = (0, 0, r); o.data.calc_loop_triangles(); say(o.name, len(o.data.loop_triangles))
        B = Build(); B.add([(-200, -100, 0), (200, -100, 0), (200, 200, 0), (-200, 200, 0)], [(0, 1, 2, 3)], np.zeros((4, 2)), (0.11, 0.075, 0.045)); B.obj('G', paint('G', 1.0)); sun((0.45, 0.6, -0.62), 4.6, (1, 0.90, 0.74)); sky(0.9, (0.55, 0.72, 0.95)); s = bpy.context.scene
        s.render.film_transparent = False; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Medium High Contrast'; s.view_settings.exposure = 0.4; s.cycles.use_denoising = True
        for i, (eye, to, lens, rx, ry) in enumerate((((2, -46, 15), (2, 8, 4), 32, 1300, 620), ((40, -52, 20), (44, 10, 9), 34, 1300, 620))): q = bpy.data.cameras.new('Cam'); q.lens = lens; o = bpy.data.objects.new('Cam', q); o.location = eye; o.rotation_euler = (Vector(to) - o.location).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o; s.render.resolution_x, s.render.resolution_y = rx, ry; s.render.filepath = os.path.join(OUT, 'camp_%d.png' % i); bpy.ops.render.render(write_still=True)
        say('done')
