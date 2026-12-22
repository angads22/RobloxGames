# Animals: soft shapes melted into one skin, painted, photographed onto a simple model, with bones inside.  ONLY=capybara makes just that one, with two photos to check it
# y is forward, z is up, 1 = 1 stud. Every bone is only a joint: it has no turn of its own, so in the game X turns it up and down, Y left and right.
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
start(16); ONLY = os.environ.get('ONLY', 'capybara').split(',')
def A(*x): return np.array(x, float)

class Body:
    def __init__(s, k=0.09): s.seg, s.k, s.dug, s.joint = [], k, [], {}
    def add(s, pts, bones, col, both=False, flat=(1, 1, 1)): # pts: (x, y, z, thickness) one after the other. bones: one per piece between them
        bones = bones.split(); pts = [A(*p) for p in pts]; pts = pts * 2 if len(pts) == 1 else pts
        for m, t in ((1, 'R'), (-1, 'L')) if both else ((1, ''),):
            for i in range(len(pts) - 1): a, b = pts[i] * (m, 1, 1, 1), pts[i + 1] * (m, 1, 1, 1); s.seg.append((a[:3], b[:3], a[3], b[3], 1 / A(*flat), bones[min(i, len(bones) - 1)] + t, A(*col)))
        return s
    def dig(s, pts, r, deep, col, both=False, rough=None): # a groove or hole (deep > 0) or a bump, with its own colour
        pts = [A(*p) for p in pts]; pts = pts * 2 if len(pts) == 1 else pts
        for m in (1, -1) if both else (1,): s.dug.append(([p * (m, 1, 1) for p in pts], r, deep, None if col is None else A(*col), rough))
        return s
    def bones(s, **j): # name=(x, y, z, parent). A name ending in _ is made twice, left and right
        for n, (x, y, z, up) in j.items():
            for m, t in ((1, 'R'), (-1, 'L')) if n[-1] == '_' else ((1, ''),): s.joint[n.rstrip('_') + t] = (A(x * m, y, z), up and (up.rstrip('_') + t if up[-1] == '_' else up))
        return s
    def each(s, p): # how far every point is from every piece
        out = np.empty((len(p), len(s.seg)))
        for i, (a, b, ra, rb, q, _, _) in enumerate(s.seg): pa, ba = (p - a) * q, (b - a) * q; l = ba @ ba; t = np.clip(pa @ ba / l, 0, 1) if l > 1e-9 else np.zeros(len(p)); out[:, i] = np.linalg.norm(pa - t[:, None] * ba, axis=1) - (ra + t * (rb - ra))
        return out
    def dist(s, p):
        out = np.empty(len(p))
        for i in range(0, len(p), 60000): e = s.each(p[i:i + 60000]); m = e.min(1); out[i:i + 60000] = m - s.k * np.log(np.exp(-(e - m[:, None]) / s.k).sum(1))
        return out
def chain(p, pts): # distance to a line through points, and how far along it
    best, along, n = np.full(len(p), 1e9), np.zeros(len(p)), len(pts) - 1
    for i in range(n): a, b = pts[i], pts[i + 1]; ba = b - a; l = ba @ ba; t = np.clip((p - a) @ ba / l, 0, 1) if l > 1e-9 else np.zeros(len(p)); d = np.linalg.norm(p - a - t[:, None] * ba, axis=1); along = np.where(d < best, (i + t) / n, along); best = np.minimum(best, d)
    return best, along
def dense(pts, n=7): return np.array([pts[i] + (pts[i + 1] - pts[i]) * k / n for i in range(len(pts) - 1) for k in range(n)] + [pts[-1]])
def skin(f, lo, hi, step): # a shape you can only ask "how far away?" becomes a mesh of squares
    n = np.ceil((hi - lo) / step).astype(int) + 1; ax = [lo[i] + np.arange(n[i]) * step for i in range(3)]; D = f(np.stack(np.meshgrid(*ax, indexing='ij'), -1).reshape(-1, 3)).reshape(n); S = D < 0
    cor = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)]; cut = lambda a, c: a[c[0]:n[0] - 1 + c[0], c[1]:n[1] - 1 + c[1], c[2]:n[2] - 1 + c[2]]; c = sum(cut(S, q).astype(int) for q in cor); on = (c > 0) & (c < 8); idx = np.full(on.shape, -1); idx[on] = np.arange(on.sum()); cell = np.argwhere(on).astype(float); pos, cnt = np.zeros((len(cell), 3)), np.zeros(len(cell))
    for q in cor:
        for a in range(3):
            if q[a] == 0: w = list(q); w[a] = 1; da, db = cut(D, q)[on], cut(D, w)[on]; x = (da < 0) != (db < 0); t = np.where(x, da / np.where(x, da - db, 1), 0); e = np.tile(np.array(q, float), (len(cell), 1)); e[:, a] += t; pos += e * x[:, None]; cnt += x
    v, F = lo + (cell + pos / cnt[:, None]) * step, []
    for a in range(3):
        b, c = (a + 1) % 3, (a + 2) % 3; s0, s1 = [slice(1, -1)] * 3, [slice(1, -1)] * 3; s0[a], s1[a] = slice(0, -1), slice(1, None); x = S[tuple(s0)] != S[tuple(s1)]; out = S[tuple(s0)][x]; g = np.argwhere(x); g[:, b] += 1; g[:, c] += 1; q = []
        for db, dc in ((-1, -1), (0, -1), (0, 0), (-1, 0)): h = g.copy(); h[:, b] += db; h[:, c] += dc; q.append(idx[h[:, 0], h[:, 1], h[:, 2]])
        q = np.stack(q, 1); q[~out] = q[~out][:, ::-1]; F.append(q)
    return v, np.vstack(F)
def snap(B, v, n=3): # exactly onto the shape
    for _ in range(n): d = B.dist(v); e = 0.004; g = np.stack([(B.dist(v + np.eye(3)[i] * e) - d) / e for i in range(3)], 1); v = v - g * (d / np.maximum((g * g).sum(1), 0.2))[:, None]
    return v, g / np.linalg.norm(g, axis=1, keepdims=True)
def coat(name, flow, fur, scale=(30, 3.0)): # Col = the colours, Aux: r = rough, g = how much hair. Hair is long thin noise that lies along flow
    n = Nodes(name); co = n.node('TexCoord').outputs['Object']; col = n.node('VertexColor', layer_name='Col').outputs[0]; ax = n.node('SeparateColor', {'Color': n.node('VertexColor', layer_name='Aux').outputs[0]}).outputs
    f = unit(A(*flow)); rot = Vector((1, 0, 0)).rotation_difference(Vector(f)).inverted().to_euler(); al = n.node('Mapping', {'Vector': co, 'Rotation': tuple(rot)}).outputs[0]; al = n.node('Mapping', {'Vector': al, 'Scale': (scale[1], scale[0], scale[0])}).outputs[0]
    h = n.m('ADD', n.m('MULTIPLY', n.noise(1.0, 5, 0.62, al, 0.25), 0.62), n.m('MULTIPLY', n.noise(2.3, 4, 0.6, al), 0.38)); k = n.m('MULTIPLY', ax[1], fur); c = n.mix(k, col, n.mix(1.0, col, n.node('ValToRGB', {'Fac': n.step(0.30, 0.72, h)}).outputs[0], 'MULTIPLY')); c = n.mix(n.m('MULTIPLY', k, 0.55), c, n.mix(1.0, c, (1.9, 1.85, 1.75), 'MULTIPLY'))
    return n.finish(c, rough=ax[0], normal=n.node('Bump', {'Height': h, 'Strength': n.m('MULTIPLY', ax[1], 0.55), 'Distance': 0.05}).outputs[0])
def creature(name, B, paint_it, step=0.055, tris=3600, size=1024, flow=(0, -1, -0.25), fur=0.75, hair=(30, 3.0), more=2, pad=0.35):
    pts = np.array([q for g in B.seg for q in (g[0] - g[2] / g[4], g[0] + g[2] / g[4], g[1] - g[3] / g[4], g[1] + g[3] / g[4])]); v, f = skin(B.dist, pts.min(0) - pad, pts.max(0) + pad, step); v, _ = snap(B, v); lo = mesh(name, v, f)
    hi = lo.copy(); hi.data = lo.data.copy(); hi.name = name + '_hi'; bpy.context.scene.collection.objects.link(hi); only(hi); m = hi.modifiers.new('More', 'SUBSURF'); m.levels = m.render_levels = more; bpy.ops.object.modifier_apply(modifier=m.name); v, n = snap(B, verts(hi), 2); e = B.each(v); m = e.min(1, keepdims=True); w = np.exp(-(e - m) / 0.045); w /= w.sum(1, keepdims=True); col = w @ np.stack([g[6] for g in B.seg]); aux = np.tile(A(0.78, 1.0, 0), (len(v), 1))
    who = np.array([g[5] if g[5] in B.joint else g[5][:-1] for g in B.seg]); part = lambda *k: w[:, [any(b.startswith(q) for q in k) for b in who]].sum(1)
    col, up, aux = paint_it(v, n, col, aux, part) # up: how far every point goes in or out
    for pts, r, deep, c, rough in B.dug:
        d, _ = chain(v, list(snap(B, dense(pts), 6)[0])); k = np.exp(-(d / r) ** 2); up = up - deep * k # first onto the skin, wherever that ended up
        if c is not None: k2 = smooth(1.25, 0.75, d / r) if rough is not None else k; col = col * (1 - k2)[:, None] + c * k2[:, None]
        if rough is not None: aux[:, 0] = aux[:, 0] * (1 - k2) + rough * k2; aux[:, 1] *= 1 - k2
    put(hi, v + n * up[:, None])
    for k, a in (('Col', col), ('Aux', aux)): q = hi.data.color_attributes.new(k, 'FLOAT_COLOR', 'POINT'); q.data.foreach_set('color', np.hstack([np.clip(a, 0, 4), np.ones((len(a), 1))]).astype(np.float32).ravel())
    hi.data.materials.clear(); hi.data.materials.append(coat(name + '_coat', flow, fur, hair)); say(name, len(v), 'points')
    lv = verts(lo); d2 = np.empty(len(lv)); from_hi = v + n * up[:, None]; from mathutils.kdtree import KDTree; t = KDTree(len(v)); [t.insert(q, i) for i, q in enumerate(v)]; t.balance(); near = [t.find(q)[1] for q in lv]; put(lo, from_hi[near]); thin(lo, tris); unwrap(lo, 66, 0.006)
    P = bake(hi, lo, size, 0.05 * max(1, step / 0.055), 16); ao = np.clip(P['AO'][..., :1], 0, 1); save(name + '_color', P['DIFFUSE'] * (0.42 + 0.58 * ao)); save(name + '_normal', P['NORMAL'], True); save(name + '_rough', P['ROUGHNESS'], True); bpy.data.objects.remove(hi)
    e = B.each(verts(lo)); names = list(B.joint); W = np.zeros((len(e), len(names))) # every point follows the bones of the shapes it's made of
    for i, b in enumerate(who): W[:, names.index(b)] = np.maximum(W[:, names.index(b)], np.exp(-(e[:, i] - e.min(1)) / (B.k * 1.5)))
    o = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, o, 0, 1); W[W < 0.02] = 0; W /= W.sum(1, keepdims=True); rig(name, lo, B, names, W); say(name, len(lo.data.polygons), 'triangles,', len(names), 'bones')
def rig(name, lo, B, names, W):
    arm = bpy.data.armatures.new(name + '_bones'); a = bpy.data.objects.new(name + '_rig', arm); bpy.context.scene.collection.objects.link(a); only(a); bpy.ops.object.mode_set(mode='EDIT'); r = arm.edit_bones.new('Root'); r.head, r.tail = (0, 0, 0), (0, 0.2, 0)
    for n in names: b = arm.edit_bones.new(n); p, up = B.joint[n]; b.head, b.tail = p, p + A(0, 0.2, 0); b.parent = arm.edit_bones[up or 'Root']
    bpy.ops.object.mode_set(mode='OBJECT'); m = lo.modifiers.new('Bones', 'ARMATURE'); m.object = a; lo.parent = a
    for i, n in enumerate(names):
        g = lo.vertex_groups.new(name=n)
        for j in np.nonzero(W[:, i])[0]: g.add([int(j)], float(W[j, i]), 'REPLACE')
    from trees import mat; lo.data.materials.clear(); lo.data.materials.append(mat(name))
    np.savez(os.path.join(OUT, name + '_joints.npz'), names=names, at=np.array([B.joint[n][0] for n in names])); DONE.append((name, lo, a))
DONE = []
def pack(name): # .glb with the bones
    objs = [q for n, lo, a in DONE for q in (lo, a)]; bpy.ops.object.select_all(action='DESELECT'); [o.select_set(True) for o in objs]; path = os.path.join(OUT, 'a_' + name + '.glb')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_yup=True, export_normals=True, export_tangents=False, export_materials='EXPORT', export_skins=True, export_animations=False, export_def_bones=False, export_rest_position_armature=True, export_cameras=False, export_lights=False)
    lo = objs[0]; v = verts(lo); a, b = v.min(0), v.max(0); s, c = b - a, (a + b) / 2; json.dump({'size': [round(float(q), 3) for q in (s[0], s[2], s[1])], 'mid': [round(float(q), 3) for q in (c[0], c[2], -c[1])], 'tris': len(lo.data.polygons)}, open(path[:-4] + '.json', 'w')); say(name, '%.1f MB' % (os.path.getsize(path) / 1e6))

# ------------------------------------------------------------ the animals
def capybara():
    fur, dark, light = (0.190, 0.098, 0.044), (0.070, 0.038, 0.022), (0.27, 0.160, 0.080); B = Body(0.09)
    B.add([(0, -1.50, 1.28, 0.62), (0, -0.75, 1.27, 0.82), (0, 0.10, 1.27, 0.84), (0, 0.72, 1.36, 0.70)], 'Body', fur, flat=(0.94, 1, 1.02)).add([(0, 0.80, 1.50, 0.62), (0, 1.35, 1.84, 0.50)], 'Neck', fur)
    B.add([(0, 1.45, 1.92, 0.46), (0, 1.85, 1.93, 0.40), (0, 2.26, 1.84, 0.36)], 'Head', fur, flat=(0.90, 1, 1)).add([(0, 2.28, 1.80, 0.34), (0, 2.42, 1.80, 0.31)], 'Head', dark, flat=(0.92, 1, 1)).add([(0, 1.60, 1.64, 0.34), (0, 2.28, 1.52, 0.25)], 'Head', light, flat=(0.9, 1, 1)).add([(0.20, 1.72, 1.80, 0.26)], 'Head', fur, True)
    B.add([(0.30, 1.42, 2.28, 0.085), (0.37, 1.36, 2.42, 0.075)], 'Head', dark, True).add([(0.31, 1.80, 2.13, 0.082)], 'Head', dark, True)
    B.add([(0.40, 0.70, 1.00, 0.33), (0.43, 0.62, 0.58, 0.185), (0.43, 0.70, 0.17, 0.135)], 'ArmA ArmB', fur, True).add([(0.43, 0.74, 0.11, 0.115), (0.43, 1.00, 0.085, 0.085)], 'ArmB', dark, True).add([(0.36, 0.78, 0.09, 0.07), (0.30, 1.02, 0.07, 0.055)], 'ArmB', dark, True).add([(0.50, 0.78, 0.09, 0.07), (0.57, 1.00, 0.07, 0.055)], 'ArmB', dark, True)
    B.add([(0.42, -1.10, 1.02, 0.50), (0.50, -0.92, 0.62, 0.27), (0.50, -1.28, 0.34, 0.15), (0.50, -1.22, 0.14, 0.13)], 'LegA LegB LegB', fur, True).add([(0.50, -1.22, 0.10, 0.11), (0.50, -0.88, 0.085, 0.085)], 'LegB', dark, True).add([(0.44, -1.12, 0.09, 0.07), (0.37, -0.88, 0.07, 0.055)], 'LegB', dark, True)
    B.dig([(0.40, 1.74, 2.20), (0.40, 1.92, 2.18)], 0.085, 0.03, (0.055, 0.030, 0.018), True).dig([(0.40, 1.83, 2.19)], 0.066, -0.055, (0.004, 0.003, 0.002), True, 0.05).dig([(0.11, 2.80, 1.98), (0.16, 2.72, 1.92)], 0.036, 0.06, (0.008, 0.005, 0.004), True).dig([(0, 2.80, 1.62), (0.20, 2.60, 1.60), (0.36, 2.20, 1.64), (0.40, 1.95, 1.72)], 0.026, 0.045, (0.016, 0.009, 0.006), True).dig([(0.38, 1.46, 2.40)], 0.05, 0.05, (0.035, 0.02, 0.015), True)
    B.bones(Body=(0, -0.3, 1.3, None), Neck=(0, 0.75, 1.45, 'Body'), Head=(0, 1.35, 1.85, 'Neck'), ArmA_=(0.40, 0.68, 1.05, 'Body'), ArmB_=(0.43, 0.62, 0.56, 'ArmA_'), LegA_=(0.42, -1.10, 1.05, 'Body'), LegB_=(0.50, -0.96, 0.60, 'LegA_'))
    def look(v, n, c, a, part):
        g = fbm3(v * 1.3, 3, 4); c = c * (1 + g * 0.35)[:, None]; belly = smooth(0.1, -0.75, n[:, 2]) * smooth(1.5, 0.7, v[:, 2]); c = c * (1 - belly * 0.35)[:, None] + A(0.33, 0.21, 0.11) * (belly * 0.35)[:, None]; top = smooth(0.2, 0.95, n[:, 2]); c = c * (1 - top * 0.22)[:, None]; a[:, 1] = 1 - smooth(0.25, 0.02, v[:, 2]) * 0.8 - smooth(2.42, 2.6, v[:, 1]) * 0.8; a[:, 0] = 0.80; return c, fbm3(v * 3.2, 5, 4) * 0.022, a
    creature('capybara', B, look)
def jaguar():
    fur, pale = (0.50, 0.255, 0.075), (0.66, 0.56, 0.42); B = Body(0.085)
    B.add([(0, -1.42, 1.78, 0.46), (0, -0.60, 1.66, 0.50), (0, 0.25, 1.66, 0.54), (0, 0.86, 1.74, 0.55)], 'Hips Body Body', fur, flat=(0.80, 1, 1)).add([(0, 0.95, 1.90, 0.47), (0, 1.52, 2.20, 0.37)], 'Neck', fur, flat=(0.92, 1, 1))
    B.add([(0, 1.66, 2.32, 0.36), (0, 1.88, 2.34, 0.30)], 'Head', fur).add([(0, 1.98, 2.26, 0.215), (0, 2.24, 2.19, 0.185)], 'Head', fur, flat=(1.12, 1, 0.9)).add([(0, 1.90, 2.08, 0.18), (0, 2.18, 2.06, 0.135)], 'Head', pale).add([(0.19, 1.80, 2.20, 0.19)], 'Head', fur, True).add([(0.10, 2.22, 2.16, 0.125)], 'Head', pale, True).add([(0.21, 1.58, 2.60, 0.115), (0.25, 1.55, 2.70, 0.085)], 'Head', fur, True, (1, 0.6, 1))
    B.add([(0.27, 0.86, 1.74, 0.36), (0.36, 0.72, 1.20, 0.235), (0.36, 0.82, 0.62, 0.155), (0.36, 0.84, 0.22, 0.125)], 'ArmA ArmB ArmB', fur, True).add([(0.36, 0.90, 0.13, 0.145), (0.36, 1.10, 0.10, 0.125)], 'ArmB', pale, True, (1.15, 1, 0.85))
    B.add([(0.27, -1.36, 1.62, 0.41), (0.35, -1.05, 1.08, 0.255), (0.35, -1.48, 0.62, 0.135), (0.35, -1.42, 0.24, 0.110)], 'LegA LegB LegB', fur, True).add([(0.35, -1.36, 0.13, 0.130), (0.35, -1.12, 0.10, 0.120)], 'LegB', pale, True, (1.15, 1, 0.85))
    tail = [(0, -1.78, 1.92, 0.15), (0, -2.35, 1.55, 0.115), (0, -2.85, 1.05, 0.105), (0, -3.35, 0.90, 0.100), (0, -3.78, 1.12, 0.085)]; B.add(tail, 'TailA TailB TailC TailC', fur)
    B.dig([(0.26, 2.02, 2.44), (0.16, 2.12, 2.38)], 0.062, 0.02, (0.015, 0.010, 0.006), True).dig([(0.235, 2.05, 2.43)], 0.046, -0.028, (0.42, 0.26, 0.03), True, 0.06).dig([(0.235, 2.08, 2.43)], 0.020, 0.0, (0.002, 0.002, 0.002), True, 0.05).dig([(0, 2.44, 2.28), (0.06, 2.42, 2.30)], 0.048, -0.012, (0.14, 0.045, 0.035), True, 0.35).dig([(0, 2.44, 2.20), (0, 2.42, 2.10), (0.12, 2.34, 2.08), (0.22, 2.12, 2.10)], 0.020, 0.028, (0.02, 0.011, 0.008), True)
    B.bones(Body=(0, 0.1, 1.7, None), Hips=(0, -0.6, 1.7, 'Body'), Neck=(0, 0.95, 1.9, 'Body'), Head=(0, 1.55, 2.25, 'Neck'), ArmA_=(0.30, 0.84, 1.65, 'Body'), ArmB_=(0.36, 0.72, 1.18, 'ArmA_'), LegA_=(0.30, -1.34, 1.6, 'Hips'), LegB_=(0.35, -1.06, 1.06, 'LegA_'), TailA=(0, -1.75, 1.92, 'Hips'), TailB=(0, -2.35, 1.55, 'TailA'), TailC=(0, -2.85, 1.05, 'TailB'))
    def look(v, n, c, a, part):
        limb = np.clip(part('Arm', 'Leg') * smooth(1.75, 1.15, v[:, 2]) + part('Head', 'Tail') + part('Neck') * 0.25, 0, 1); w = v + np.stack([noise3(v * 2.2, q) for q in (1, 2, 3)], 1) * 0.07; f, _, who = cells3(w * (3.5, 3.1, 3.5), 4); f = f + noise3(v * 6, 7) * 0.06; ring = smooth(0.23, 0.28, f) * smooth(0.49, 0.43, f) * smooth(-0.50, -0.26, noise3(v * 6.4, 9)); inner = smooth(0.27, 0.20, f); dot = smooth(0.10, 0.07, f) * (who > 0.45); f2, _, _ = cells3(w * 6.6, 8); small = smooth(0.38, 0.29, f2 + noise3(v * 9, 3) * 0.05)
        under = np.clip(smooth(-0.05, -0.75, n[:, 2]) * (1 - part('Head') * 0.4) + smooth(0.55, 0.95, np.abs(n[:, 0])) * smooth(0.0, -0.1, v[:, 0] * n[:, 0]) * part('Arm', 'Leg'), 0, 1); c = c * (1 - under)[:, None] + A(0.70, 0.62, 0.48) * under[:, None]; c = c * (1 + fbm3(v * 1.7, 5, 3) * 0.22)[:, None]; c = c * (1 - 0.18 * smooth(0.3, 0.95, n[:, 2]))[:, None]; b = 1 - limb; c = c * (1 - 0.30 * inner * b * (1 - under))[:, None]
        k = np.clip(np.maximum(ring, dot) * b + small * limb * (1 - smooth(1.85, 2.05, v[:, 1]) * 0.75), 0, 1) * (1 - 0.15 * under); d, t = chain(v, [A(*q[:3]) for q in tail]); band = smooth(0.35, 0.6, np.sin(t * 58)) * smooth(0.45, 0.6, t) * part('TailB', 'TailC'); k = np.maximum(k, np.maximum(band, smooth(0.93, 0.97, t) * part('TailC'))); c = c * (1 - k)[:, None] + A(0.010, 0.007, 0.005) * k[:, None]; a[:, 0] = 0.72; a[:, 1] = 0.75; return c, fbm3(v * 3.4, 6, 3) * 0.012, a
    creature('jaguar', B, look, 0.050, 3800, 1024, (0, -1, -0.2), 0.45, (34, 4.0))
def crocodile():
    top, belly = (0.070, 0.064, 0.030), (0.40, 0.35, 0.20); B = Body(0.10)
    B.add([(0, -2.0, 0.80, 0.78), (0, -0.6, 0.80, 0.96), (0, 0.9, 0.80, 0.96), (0, 2.0, 0.80, 0.74)], 'Body', top, flat=(1.05, 1, 0.68)).add([(0, 2.1, 0.80, 0.70), (0, 2.9, 0.80, 0.60)], 'Neck', top, flat=(1.0, 1, 0.72))
    B.add([(0, 3.0, 0.82, 0.60), (0, 3.7, 0.80, 0.50)], 'Head', top, flat=(1.05, 1, 0.66)).add([(0, 3.8, 0.76, 0.42), (0, 4.8, 0.68, 0.29), (0, 5.55, 0.68, 0.29)], 'Head', top, flat=(1.0, 1, 0.52)).add([(0, 5.62, 0.76, 0.15)], 'Head', top).add([(0.27, 3.52, 1.08, 0.155)], 'Head', top, True).add([(0.30, 3.05, 1.02, 0.15), (0.36, 2.80, 0.98, 0.12)], 'Head', top, True)
    B.add([(0, 3.1, 0.56, 0.52), (0, 3.9, 0.50, 0.38), (0, 5.50, 0.46, 0.235)], 'Jaw', belly, flat=(1.02, 1, 0.42))
    tail = [(0, -2.1, 0.80, 0.70), (0, -3.6, 0.72, 0.50), (0, -5.2, 0.62, 0.34), (0, -6.8, 0.52, 0.18), (0, -8.0, 0.46, 0.07)]; B.add(tail, 'TailA TailB TailC TailD', top, flat=(0.80, 1, 1.0))
    B.add([(0.70, 1.55, 0.72, 0.34), (1.22, 1.35, 0.52, 0.225), (1.42, 1.72, 0.20, 0.155)], 'ArmA ArmB', top, True).add([(0.70, -1.65, 0.72, 0.40), (1.28, -1.45, 0.52, 0.270), (1.45, -1.90, 0.22, 0.175)], 'LegA LegB', top, True)
    for x0, y0, dy in ((1.42, 1.72, 1), (1.45, -1.90, 1)):
        for q in (-0.45, -0.12, 0.22, 0.55): B.add([(x0, y0, 0.14, 0.085), (x0 + math.sin(q) * 0.42 + 0.10, y0 + math.cos(q) * 0.42, 0.07, 0.05)], 'ArmB' if y0 > 0 else 'LegB', top, True)
    B.dig([(0.43, 3.60, 1.14)], 0.085, -0.035, (0.36, 0.25, 0.03), True, 0.06).dig([(0.46, 3.60, 1.19), (0.46, 3.60, 1.09)], 0.022, 0.0, (0.002, 0.002, 0.002), True, 0.05).dig([(0.07, 5.68, 0.92)], 0.034, 0.05, (0.006, 0.005, 0.004), True)
    B.bones(Body=(0, 0, 0.8, None), Neck=(0, 2.1, 0.8, 'Body'), Head=(0, 3.0, 0.8, 'Neck'), Jaw=(0, 3.2, 0.62, 'Head'), TailA=(0, -2.1, 0.8, 'Body'), TailB=(0, -3.6, 0.72, 'TailA'), TailC=(0, -5.2, 0.62, 'TailB'), TailD=(0, -6.8, 0.52, 'TailC'), ArmA_=(0.72, 1.55, 0.72, 'Body'), ArmB_=(1.22, 1.35, 0.52, 'ArmA_'), LegA_=(0.72, -1.65, 0.72, 'Body'), LegB_=(1.28, -1.45, 0.52, 'LegA_'))
    def look(v, n, c, a, part):
        below = smooth(0.10, -0.55, n[:, 2]) * (1 - part('Head')); c = c * (1 - below)[:, None] + A(*belly) * below[:, None]; f1, f2, who = cells3(v * (4.4, 4.0, 4.6), 3); g = smooth(0.13, 0.0, f2 - f1) * (1 - part('Head', 'Jaw') * 0.35); up = 0.030 * smooth(0.0, 0.35, f2 - f1) - 0.012
        band = smooth(0.1, 0.6, np.sin(v[:, 1] * 3.3 + noise3(v * 1.1, 6) * 2.4)) * (1 - below); c = c * (1 - band * 0.55)[:, None]; c = c * (0.72 + 0.62 * who)[:, None]; mud = smooth(-0.05, 0.45, fbm3(v * 0.9, 12, 4)); c = c * (1 - mud * 0.45)[:, None] + A(0.115, 0.115, 0.045) * (mud * 0.45)[:, None]
        r, y = v[:, 0] / 0.235, v[:, 1] / 0.34; ix, iy = np.floor(r + 0.5), np.floor(y); fx, fy = r - ix, y - iy; back = smooth(0.35, 0.75, n[:, 2]) * part('Body', 'Tail', 'Neck') * smooth(3.6, 3.2, np.abs(r)) * smooth(-6.4, -5.6, v[:, 1]); plate = np.exp(-(fx / 0.30) ** 2) * np.clip(1.25 - np.abs(fy - 0.35) * 2.0, 0, 1); rim = smooth(0.40, 0.50, np.maximum(np.abs(fx), np.abs(fy - 0.5))); up = up * (1 - back) + back * (0.105 * plate - 0.02 * rim); g = g * (1 - back) + back * rim * 0.8; c = c * (1 + back * (plate - 0.45) * 0.55)[:, None]
        ty = (-v[:, 1] - 2.2) * 2.05; crest = np.exp(-(v[:, 0] / 0.075) ** 2) * smooth(0.25, 0.8, n[:, 2]) * part('TailB', 'TailC', 'TailD'); tooth = np.clip(1 - np.abs((ty - np.floor(ty)) - 0.35) * 1.7, 0, 1); up = up + crest * tooth * 0.25; c = c * (1 - 0.72 * g)[:, None]
        jaw = np.exp(-((v[:, 2] - 0.585 - 0.03 * np.sin(v[:, 1] * 5.0)) / 0.045) ** 2) * smooth(3.25, 3.5, v[:, 1]); up = up - jaw * 0.05; c = c * (1 - jaw * 0.9)[:, None]; tz = v[:, 1] * 4.6; q = tz - np.floor(tz); fang = smooth(0.30, 0.18, np.abs(q - 0.5) + np.abs(v[:, 2] - 0.60) * 2.6) * smooth(3.5, 3.7, v[:, 1]) * smooth(0.15, 0.4, np.abs(n[:, 0]) + np.clip(n[:, 1], 0, 1)); c = c * (1 - fang)[:, None] + A(0.62, 0.55, 0.38) * fang[:, None]; up = up + fang * 0.035
        a[:, 0] = 0.36 + 0.20 * g; a[:, 1] = 0; return c, up + fbm3(v * 7, 9, 3) * 0.006, a
    creature('crocodile', B, look, 0.085, 4200, 1024, more=2)
def elephant():
    skin_, pink = (0.150, 0.128, 0.108), (0.205, 0.158, 0.132); B = Body(0.17)
    B.add([(0, -2.75, 5.75, 1.75), (0, -1.1, 5.75, 2.05), (0, 0.8, 5.80, 2.05), (0, 2.0, 5.95, 1.65)], 'Hips Body Body', skin_, flat=(0.93, 1, 1.02)).add([(0, 2.2, 6.6, 1.45), (0, 3.2, 7.1, 1.25)], 'Neck', skin_)
    B.add([(0, 3.4, 7.2, 1.25), (0, 3.95, 6.7, 1.05)], 'Head', skin_).add([(0.42, 3.75, 7.95, 0.62)], 'Head', skin_, True).add([(0.62, 3.7, 6.2, 0.72)], 'Head', skin_, True).add([(0, 3.5, 5.6, 0.55), (0, 4.0, 5.15, 0.30)], 'Head', skin_)
    trunk = [(0, 4.55, 6.5, 0.66), (0, 5.05, 5.4, 0.52), (0, 5.20, 4.1, 0.41), (0, 5.25, 2.9, 0.33), (0, 5.45, 1.9, 0.27), (0, 5.95, 1.45, 0.23)]; B.add(trunk, 'TrunkA TrunkB TrunkC TrunkD TrunkD', skin_)
    B.add([(0.66, 4.25, 5.80, 0.17), (0.80, 4.95, 5.05, 0.13), (0.84, 5.75, 4.72, 0.085), (0.76, 6.55, 4.95, 0.01)], 'Head', (0.60, 0.51, 0.36), True)
    for (x, y, z, r) in ((1.50, 3.00, 7.35, 1.15), (1.78, 2.55, 6.60, 1.35), (1.85, 2.45, 5.60, 1.05), (1.80, 2.75, 4.75, 0.60)): B.add([(x, y, z, r)], 'Ear', pink, True, (0.21, 1, 1))
    B.add([(0.98, 1.95, 4.9, 1.02), (1.02, 1.85, 3.3, 0.68), (1.02, 1.95, 1.7, 0.60), (1.02, 1.98, 0.42, 0.66)], 'ArmA ArmB ArmB', skin_, True).add([(1.02, 2.15, 0.22, 0.60)], 'ArmB', skin_, True, (1, 1, 0.6)); B.add([(0.92, -2.75, 5.0, 1.30), (1.02, -2.35, 3.2, 0.78), (1.02, -2.85, 1.7, 0.55), (1.02, -2.80, 0.42, 0.62)], 'LegA LegB LegB', skin_, True).add([(1.02, -2.62, 0.22, 0.57)], 'LegB', skin_, True, (1, 1, 0.6))
    B.add([(0, -4.35, 6.2, 0.22), (0, -4.75, 5.0, 0.12), (0, -4.80, 3.6, 0.085)], 'Tail', skin_).add([(0, -4.80, 3.5, 0.13), (0, -4.82, 2.95, 0.10)], 'Tail', (0.02, 0.017, 0.014))
    B.dig([(1.10, 4.30, 6.75)], 0.30, 0.10, (0.075, 0.062, 0.052), True).dig([(1.10, 4.38, 6.75)], 0.115, -0.05, (0.020, 0.010, 0.004), True, 0.05).dig([(0, 4.35, 4.95), (0.45, 4.3, 5.25), (0.75, 3.9, 5.6)], 0.10, 0.10, (0.05, 0.04, 0.034), True)
    B.bones(Body=(0, 0, 5.8, None), Hips=(0, -1.6, 5.8, 'Body'), Neck=(0, 2.1, 6.5, 'Body'), Head=(0, 3.2, 7.0, 'Neck'), TrunkA=(0, 4.45, 6.6, 'Head'), TrunkB=(0, 5.05, 5.4, 'TrunkA'), TrunkC=(0, 5.20, 4.1, 'TrunkB'), TrunkD=(0, 5.25, 2.9, 'TrunkC'), Ear_=(1.15, 3.55, 6.8, 'Head'), ArmA_=(0.95, 1.95, 5.1, 'Body'), ArmB_=(1.02, 1.85, 3.2, 'ArmA_'), LegA_=(0.92, -2.70, 5.2, 'Hips'), LegB_=(1.02, -2.35, 3.1, 'LegA_'), Tail=(0, -4.3, 6.2, 'Hips'))
    def look(v, n, c, a, part):
        w = v + np.stack([noise3(v * 0.9, q) for q in (1, 2, 3)], 1) * 0.35; f1, f2, who = cells3(w * (2.0, 2.6, 1.5), 5); e1, e2, _ = cells3(w * (5.2, 5.6, 4.4), 6); g = np.maximum(smooth(0.11, 0.0, f2 - f1), 0.6 * smooth(0.10, 0.0, e2 - e1)) * smooth(-0.55, 0.15, noise3(v * 0.7, 8)); d, t = chain(v, [A(*q[:3]) for q in trunk]); ring = (0.5 + 0.5 * np.sin(t * 150 + noise3(v * 2, 3) * 1.5)) ** 3 * part('Trunk'); g = np.maximum(g * (1 - 0.6 * part('Trunk')), ring * 0.8); tusk = smooth(0.30, 0.42, c[:, 0]) * part('Head'); g = g * (1 - tusk)
        dust = smooth(-0.1, 0.5, fbm3(v * 0.45, 9, 4)); c = c * (1 - dust * 0.5 * (1 - tusk))[:, None] + A(0.215, 0.150, 0.095) * (dust * 0.5 * (1 - tusk))[:, None]; sp = smooth(0.20, 0.50, noise3(v * 5.5, 4)) * smooth(-0.1, 0.4, noise3(v * 0.8, 14)) * (part('Ear') + part('TrunkA', 'TrunkB') * 0.6); c = c * (1 - sp * 0.6)[:, None] + A(0.42, 0.27, 0.22) * (sp * 0.6)[:, None]; low = smooth(1.3, 0.2, v[:, 2]); c = c * (1 - low * 0.35)[:, None] + A(0.16, 0.10, 0.06) * (low * 0.35)[:, None]; nail = part('ArmB', 'LegB') * smooth(0.55, 0.40, v[:, 2]) * smooth(0.10, 0.18, v[:, 2]) * smooth(0.35, 0.6, n[:, 1]) * smooth(0.2, 0.55, np.abs(np.sin(np.arctan2(v[:, 0] - np.sign(v[:, 0]) * 1.02, 1.0) * 9.0))); c = c * (1 - nail * 0.7)[:, None] + A(0.36, 0.30, 0.24) * (nail * 0.7)[:, None]
        c = c * (1 - 0.55 * g)[:, None]; a[:, 0] = 0.86 - 0.45 * tusk; a[:, 1] = 0; return c, -0.055 * g + fbm3(v * 1.6, 11, 4) * 0.045 * (1 - tusk), a
    creature('elephant', B, look, 0.135, 5200, 1024, more=2, pad=0.8)
def macaw(name='macaw', red=(0.62, 0.020, 0.012), yel=(0.72, 0.42, 0.015), blu=(0.015, 0.075, 0.42), ivory=(0.68, 0.62, 0.50), breast=None):
    blk = (0.012, 0.011, 0.012); B = Body(0.035)
    B.add([(0, -0.55, -0.02, 0.20), (0, -0.10, 0.0, 0.31), (0, 0.32, 0.08, 0.31)], 'Body', red).add([(0, 0.45, 0.14, 0.27), (0, 0.70, 0.27, 0.235)], 'Neck', red).add([(0, 0.86, 0.36, 0.235)], 'Head', red).add([(0, 0.99, 0.42, 0.150)], 'Head', red).add([(0.135, 0.965, 0.27, 0.105)], 'Head', (0.72, 0.68, 0.62), True)
    B.add([(0, 1.08, 0.35, 0.135), (0, 1.26, 0.27, 0.105), (0, 1.35, 0.12, 0.070), (0, 1.34, -0.02, 0.030)], 'Head', ivory, flat=(0.78, 1, 1)).add([(0, 1.05, 0.16, 0.10), (0, 1.16, 0.09, 0.065)], 'Head', blk, flat=(0.85, 1, 1))
    for i in range(7): q = (i - 3) / 3; L = 2.5 - 0.85 * abs(q); B.add([(q * 0.10, -0.60, -0.04 - abs(q) * 0.03, 0.085), (q * 0.20, -0.60 - L * 0.6, -0.10 - abs(q) * 0.05, 0.085), (q * 0.24, -0.60 - L, -0.13 - abs(q) * 0.06, 0.03)], 'Tail', red if abs(q) < 0.5 else blu, flat=(1, 1, 0.24))
    for i in range(11): # the long feathers at the hand, then the ones along the arm
        t = i / 10; a = math.radians(4 + 84 * t ** 0.85); L = 1.62 - 0.62 * t; x0, y0 = 1.62 - 0.52 * t, 0.36 - 0.16 * t; B.add([(x0, y0, 0.20, 0.075), (x0 + math.cos(a) * L * 0.6, y0 - math.sin(a) * L * 0.6, 0.18, 0.105), (x0 + math.cos(a) * L, y0 - math.sin(a) * L, 0.15, 0.040)], 'WingB', blu, True, (1, 1, 0.20))
    for i in range(8): x0 = 1.08 - 0.115 * i; B.add([(x0, 0.22, 0.20, 0.08), (x0 - 0.02, -0.40, 0.17, 0.105), (x0 - 0.05, -0.86 + 0.02 * i, 0.14, 0.045)], 'WingA', blu, True, (1, 1, 0.20))
    for i in range(10): x0 = 1.90 - 0.18 * i; B.add([(x0, 0.36, 0.225, 0.085), (x0 - 0.03, -0.04 + 0.05 * (x0 > 1.2), 0.215, 0.085)], 'WingB' if x0 > 1.12 else 'WingA', yel, True, (1, 1, 0.26))
    B.add([(0.12, 0.30, 0.16, 0.13), (0.60, 0.40, 0.23, 0.115), (1.15, 0.46, 0.24, 0.10), (1.72, 0.44, 0.23, 0.07)], 'WingA WingA WingB', red, True, (1, 1, 0.75)).add([(0.12, -0.42, -0.24, 0.05), (0.13, -0.72, -0.26, 0.04)], 'Body', blk, True)
    B.dig([(0.24, 0.96, 0.38)], 0.040, -0.012, (0.62, 0.52, 0.16), True, 0.05).dig([(0.25, 0.965, 0.38)], 0.020, -0.004, (0.002, 0.002, 0.002), True, 0.04)
    B.bones(Body=(0, 0, 0, None), Neck=(0, 0.42, 0.12, 'Body'), Head=(0, 0.72, 0.27, 'Neck'), Tail=(0, -0.55, -0.02, 'Body'), WingA_=(0.16, 0.25, 0.17, 'Body'), WingB_=(1.12, 0.42, 0.23, 'WingA_'))
    def look(v, n, c, a, part):
        wing = part('Wing', 'Tail'); y = v[:, 1] * 9 + np.abs(((v[:, 0] * 6) % 1) - 0.5) * 2.5; rows = np.abs(((v[:, 1] * 7.5 + noise3(v * 2.5, 2) * 0.6) % 1) - 0.5) * 2; ix = (v[:, 0] * 8 + np.floor(v[:, 1] * 7.5) * 0.5) % 1; scale_ = smooth(0.55, 1.0, rows) * (1 - wing); barb = 0.5 + 0.5 * np.sin((v[:, 1] * 0.75 - np.abs(v[:, 0]) * 0.65) * 62); c = c * (1 - 0.22 * barb * wing - 0.35 * scale_)[:, None]; c = c * (1 + fbm3(v * 2.2, 5, 3) * 0.25)[:, None]; tip = part('Tail') * smooth(-1.9, -2.6, v[:, 1]); c = c * (1 - tip)[:, None] + A(0.02, 0.10, 0.45) * tip[:, None]; und = part('Wing') * smooth(-0.2, -0.7, n[:, 2]); c = c * (1 - und * 0.45)[:, None] + A(0.40, 0.09, 0.02) * (und * 0.45)[:, None]; bare = smooth(0.42, 0.55, c[:, 1]) * part('Head') * smooth(1.03, 0.98, v[:, 1]); ln = smooth(0.7, 0.95, np.sin(v[:, 2] * 85 + v[:, 1] * 30)) * bare; c = c * (1 - ln * 0.6)[:, None]; bk = part('Head') * smooth(1.02, 1.10, v[:, 1])
        if breast: fr = np.clip(smooth(0.25, -0.35, n[:, 2]) * part('Body', 'Neck') + part('Wing', 'Tail') * smooth(-0.1, -0.6, n[:, 2]), 0, 1); c = c * (1 - fr)[:, None] + A(*breast) * fr[:, None]
        a[:, 0] = 0.62 - 0.32 * bk; a[:, 1] = 0.55 * (1 - bk) * (1 - bare); return c, -0.010 * scale_ + 0.006 * barb * wing, a
    creature(name, B, look, 0.030, 3400, 1024, (0, -1, 0), 0.40, (34, 5.0), more=1, pad=0.12)
def inside(px, py, poly): # which points lie inside an outline, and how far from it they are
    n = len(poly); d, hit = np.full(px.shape, 9.0), np.zeros(px.shape, bool)
    for i in range(n): (x0, y0), (x1, y1) = poly[i], poly[(i + 1) % n]; ex, ey = x1 - x0, y1 - y0; t = np.clip(((px - x0) * ex + (py - y0) * ey) / (ex * ex + ey * ey + 1e-12), 0, 1); d = np.minimum(d, np.hypot(px - x0 - t * ex, py - y0 - t * ey)); hit ^= ((y0 > py) != (y1 > py)) & (px < (x1 - x0) * (py - y0) / (y1 - y0 + 1e-12) + x0)
    return hit, d
def round_(pts, n=14): # a smooth closed outline through a few points
    p = np.array(pts, float); m = len(p); out = []
    for i in range(m):
        a, b, c, d = p[i - 1], p[i], p[(i + 1) % m], p[(i + 2) % m]
        for k in range(n): t = k / n; out.append(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out
def wings(name, base, deep, edge, dots, size=512): # one side's two wings, x from the body outwards, y forward
    y, x = np.mgrid[0:size, 0:size] / size; fore = round_([(0.02, 0.56), (0.22, 0.72), (0.52, 0.90), (0.86, 0.985), (0.965, 0.93), (0.90, 0.76), (0.76, 0.60), (0.60, 0.50), (0.30, 0.47)]); hind = round_([(0.02, 0.52), (0.28, 0.53), (0.55, 0.50), (0.70, 0.38), (0.69, 0.22), (0.54, 0.07), (0.34, 0.035), (0.16, 0.13), (0.05, 0.32)])
    i1, d1 = inside(x, y, fore); i2, d2 = inside(x, y, hind); alpha = (i1 | i2).astype(float); dn = np.dstack([fbm(size, q, 5, 5) for q in (3, 4)]) * 0.004; dist = np.where(i1, d1, d2); vein = np.full(x.shape, 9.0)
    for org, ends, own in (((0.05, 0.56), ((0.86, 0.97), (0.93, 0.86), (0.86, 0.74), (0.76, 0.62), (0.62, 0.52), (0.40, 0.485)), i1), ((0.05, 0.47), ((0.60, 0.48), (0.69, 0.36), (0.68, 0.22), (0.58, 0.10), (0.42, 0.05), (0.26, 0.07), (0.13, 0.18)), i2)):
        for e in ends: q, _ = chain(np.stack([x.ravel() + dn[..., 0].ravel(), y.ravel() + dn[..., 1].ravel(), 0 * x.ravel()], 1), [A(*org, 0), (A(*org, 0) + A(*e, 0)) / 2 + A(-0.012, 0.014, 0), A(*e, 0)]); vein = np.minimum(vein, np.where(own, q.reshape(x.shape), 9.0))
    k = np.clip(np.hypot(x - 0.05, y - 0.52) / 0.85, 0, 1); c = A(*base) * (1 - k)[..., None] + A(*deep) * k[..., None]; c = c * (1 + 0.09 * fbm(size, 7, 40, 40)[..., None] + 0.10 * fbm(size, 8, 5, 5)[..., None]); rim = smooth(edge + 0.012, edge, dist + 0.006 * fbm(size, 9, 9, 9)); tip = smooth(0.70, 0.76, x + 0.35 * (y - 0.80)) * i1; dark = np.clip(np.maximum(np.maximum(rim, smooth(0.0075, 0.0045, vein)), tip * 0.96), 0, 1); c = c * (1 - dark)[..., None] + A(0.022, 0.015, 0.012) * dark[..., None]
    for ring, r in ((edge * 0.30, 0.0085), (edge * 0.68, 0.0070)):
        for poly, own in ((fore, i1), (hind, i2)):
            P = np.array(poly); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); cen = P.mean(0)
            for t in np.arange(0.14, 0.90, 0.031 if dots else 9): j = min(np.searchsorted(L, t * L[-1]), len(P) - 1); q = P[j] + (cen - P[j]) / np.linalg.norm(cen - P[j]) * ring; w = smooth(r, r * 0.6, np.hypot(x - q[0], y - q[1])) * own; c = c * (1 - w)[..., None] + A(0.86, 0.82, 0.74) * w[..., None]
    body = (x < 0.03) & (y < 0.03); c[body] = (0.02, 0.016, 0.014); alpha[body] = 1; return bleed(np.dstack([np.clip(c, 0, 1) ** (1 / 2.2), alpha]).astype(np.float32))
def butterfly(name='monarch', base=(0.80, 0.27, 0.030), deep=(0.66, 0.16, 0.012), edge=0.052, dots=True):
    save(name + '_color', wings(name, base, deep, edge, dots)); save(name + '_normal', np.tile(np.float32([.5, .5, 1]), (8, 8, 1)), True); save(name + '_rough', np.full((8, 8, 3), 0.62 if dots else 0.34, np.float32), True); G, W, k = Build(), [], 0
    for m in (1, -1):
        g = [(0.045 + i / 3 * 0.92, (-0.468, 0.0, 0.5)[j]) for j in range(3) for i in range(4)]; G.add([(m * x, y, 0.05 + 0.05 * math.sin(x * 2.6)) for x, y in g], [q if m > 0 else q[::-1] for j in range(2) for i in range(3) for q in ((j * 4 + i, j * 4 + i + 1, j * 4 + i + 5, j * 4 + i + 4),)], [((x - 0.045) / 0.92, y + 0.5) for x, y in g]); W += [[0, 1, 0] if m > 0 else [0, 0, 1]] * len(g)
    T = Build(); tube(T, [(0, -0.42, 0.0), (0, -0.30, 0.01), (0, -0.05, 0.02), (0, 0.12, 0.03), (0, 0.22, 0.03), (0, 0.30, 0.04)], [0.008, 0.034, 0.040, 0.060, 0.046, 0.030], 6); v = np.concatenate(T.v); G.add(v, T.f, np.full((len(v), 2), 0.012)); W += [[1, 0, 0]] * len(v)
    for m in (1, -1): G.add([(m * 0.012, 0.31, 0.05), (m * 0.024, 0.31, 0.05), (m * 0.11, 0.56, 0.13)], [(0, 1, 2)], np.full((3, 2), 0.012)); W += [[1, 0, 0]] * 3
    lo = G.obj(name, paint('p')); B = Body(); B.bones(Body=(0, 0, 0.03, None), WingR=(0.045, 0, 0.05, 'Body'), WingL=(-0.045, 0, 0.05, 'Body')); thin(lo, 9999); only(lo); m = lo.modifiers.new('T', 'TRIANGULATE'); bpy.ops.object.modifier_apply(modifier=m.name); rig(name, lo, B, ['Body', 'WingR', 'WingL'], np.array(W, float)); say(name, len(lo.data.polygons), 'triangles')
ALL = {'capybara': capybara, 'jaguar': jaguar, 'crocodile': crocodile, 'elephant': elephant, 'macaw': macaw, 'macaw2': lambda: macaw('macaw2', (0.012, 0.155, 0.50), (0.015, 0.22, 0.20), (0.010, 0.060, 0.36), (0.030, 0.028, 0.030), (0.72, 0.36, 0.012)), 'monarch': butterfly, 'morpho': lambda: butterfly('morpho', (0.010, 0.22, 0.78), (0.004, 0.09, 0.52), 0.060, False)}
def preview():
    for i, (n, lo, a) in enumerate(DONE): a.location = (0, 0, 0)
    s = bpy.context.scene; o = DONE[0][1]; v = verts(o); c, r = (v.min(0) + v.max(0)) / 2, np.linalg.norm(v.max(0) - v.min(0)); g = Build(); g.add([(-60, -60, 0), (60, -60, 0), (60, 60, 0), (-60, 60, 0)], [(0, 1, 2, 3)], np.zeros((4, 2)), (0.10, 0.12, 0.06)); g.obj('G', paint('G', 1.0)); sun((-0.5, -0.55, -0.7), 4.2, (1, 0.94, 0.82)); sky(0.9, (0.6, 0.75, 0.95)); s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Medium High Contrast'; s.view_settings.exposure = 0.4; s.render.film_transparent = False; s.cycles.use_denoising = True; s.cycles.samples = 32; s.render.resolution_x, s.render.resolution_y = 900, 640
    for k, d in enumerate(((1.0, 0.75, 0.32), (1.0, -0.05, 0.10))): q = bpy.data.cameras.new('C'); q.lens = 60; e = bpy.data.objects.new('C', q); e.location = c + unit(A(*d)) * r * 1.75; e.rotation_euler = (Vector(c) - e.location).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(e); s.camera = e; s.render.filepath = os.path.join(OUT, 'a_%s_%d.png' % (DONE[0][0], k)); bpy.ops.render.render(write_still=True)
if os.environ.get('PACK'): # several animals in one file:  PACK=animals1 ONLY=capybara,jaguar
    for k in ONLY: ALL[k]()
    pack(os.environ['PACK'])
else:
    for k in ONLY: clear(); DONE.clear(); ALL[k](); pack(k); preview()
