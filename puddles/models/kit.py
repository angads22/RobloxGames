# Helpers for making the jungle's models in Blender without its window:
#   KIT_OUT=/some/folder /Applications/Blender.app/Contents/MacOS/Blender -b -P plants.py
# 1 Blender unit = 1 stud. Everything here is made from scratch, nothing is downloaded.
import bpy, math, os, json, time
import numpy as np
from mathutils import Vector, Matrix

OUT = os.environ.get('KIT_OUT', os.path.join(os.path.dirname(os.path.abspath(__file__)), 'out'))
os.makedirs(OUT, exist_ok=True)
T0 = time.time()
def say(*a): print('KIT %5.1fs' % (time.time() - T0), *a, flush=True)

def start(samples=48):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s = bpy.context.scene
    s.render.engine = 'CYCLES'
    try:
        p = bpy.context.preferences.addons['cycles'].preferences
        p.compute_device_type = 'METAL'
        p.get_devices()
        for d in p.devices: d.use = d.type == 'METAL'
        s.cycles.device = 'GPU'
    except Exception as e: say('no graphics chip:', e)
    s.cycles.samples, s.cycles.use_denoising = samples, False
    s.cycles.max_bounces, s.cycles.diffuse_bounces, s.cycles.transparent_max_bounces, s.cycles.tile_size = 4, 2, 12, 1024 # small on purpose: this has to run next to Studio on 8 GB
    s.view_settings.view_transform, s.view_settings.look = 'Standard', 'None'
    s.render.image_settings.file_format, s.render.image_settings.color_mode = 'PNG', 'RGBA'
    w = bpy.data.worlds.new('World'); s.world = w
    w.use_nodes = True
    return s

# ------------------------------------------------------------ pictures (row 0 is the bottom)
def load(path):
    i = bpy.data.images.load(path, check_existing=False)
    w, h = i.size
    a = np.empty(w * h * 4, np.float32); i.pixels.foreach_get(a)
    bpy.data.images.remove(i)
    return a.reshape(h, w, 4)
def save(name, a, data=False):
    h, w = a.shape[:2]
    if a.shape[2] == 3: a = np.dstack([a, np.ones((h, w), np.float32)])
    i = bpy.data.images.new(name, w, h, alpha=True)
    i.colorspace_settings.name = 'Non-Color' if data else 'sRGB'
    i.pixels.foreach_set(np.clip(a, 0, 1).astype(np.float32).ravel())
    i.filepath_raw, i.file_format = os.path.join(OUT, name + '.png'), 'PNG'
    i.save()
    return i
def bleed(a, rounds=24): # colour runs on under the see-through part, so leaf edges don't get a dark line
    rgb, m = a[..., :3].copy(), a[..., 3] > 0.35
    mean = rgb[m].mean(0) if m.any() else np.array([0.2, 0.3, 0.1])
    rgb[~m] = 0
    have = m.astype(np.float32)
    for _ in range(rounds):
        s, n = np.zeros_like(rgb), np.zeros_like(have)
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (-1, -1), (1, -1), (-1, 1)):
            s += np.roll(rgb * have[..., None], (dy, dx), (0, 1)); n += np.roll(have, (dy, dx), (0, 1))
        new = (have == 0) & (n > 0)
        rgb[new] = s[new] / n[new][:, None]
        have[new] = 1
    rgb[have == 0] = mean
    out = a.copy(); out[..., :3] = rgb
    return out

# ------------------------------------------------------------ noise that repeats without a seam
def smooth(a, b, x): t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def fbm(n, seed, fx=3.0, fy=3.0, beta=2.0, low=0.0): # cloudy noise from waves. fx, fy: how many bumps fit in the picture
    r = np.random.default_rng(seed)
    y, x = np.fft.fftfreq(n)[:, None] * n, np.fft.rfftfreq(n)[None, :] * n
    k = np.sqrt((x / fx) ** 2 + (y / fy) ** 2)
    amp = 1 / (1 + k ** beta) * (k > low)
    amp[0, 0] = 0
    a = np.fft.irfft2(amp * np.exp(1j * r.uniform(0, math.tau, k.shape)), s=(n, n))
    return (a / a.std()).astype(np.float32)
def cells(n, seed, k, warp=None): # distance to the nearest and second nearest of k x k points, and which one it is
    r = np.random.default_rng(seed)
    px, py, own = r.random((k, k)), r.random((k, k)), r.random((k, k))
    y, x = np.mgrid[0:n, 0:n] / n * k
    if warp is not None: x, y = x + warp[0], y + warp[1]
    cx, cy = np.floor(x).astype(int), np.floor(y).astype(int)
    f1, f2, who = np.full((n, n), 9.0), np.full((n, n), 9.0), np.zeros((n, n))
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            i, j = (cy + dy) % k, (cx + dx) % k
            d = np.hypot(cx + dx + px[i, j] - x, cy + dy + py[i, j] - y)
            near = d < f1
            f2 = np.where(near, f1, np.minimum(f2, d)); who = np.where(near, own[i, j], who); f1 = np.where(near, d, f1)
    return f1, f2, who
def bumps(h, strong): # height picture -> normal picture
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strong; dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strong
    l = np.sqrt(dx * dx + dy * dy + 1)
    return np.dstack([-dx / l * .5 + .5, -dy / l * .5 + .5, 1 / l * .5 + .5]).astype(np.float32)
def ramp(x, stops): # stops: (place, (r, g, b)) as seen on screen
    p = [s[0] for s in stops]
    return np.dstack([np.interp(x, p, [s[1][c] for s in stops]) for c in range(3)])

# ------------------------------------------------------------ shapes
class Build:
    def __init__(s): s.v, s.f, s.uv, s.c, s.n, s.k = [], [], [], [], [], 0
    def add(s, v, f, uv, c=(1, 1, 1), n=None):
        v = np.asarray(v, float).reshape(-1, 3)
        s.v.append(v); s.f += [tuple(i + s.k for i in q) for q in f]; s.uv.append(np.asarray(uv, float).reshape(-1, 2))
        c = np.asarray(c, float); s.c.append(np.tile(c, (len(v), 1)) if c.ndim == 1 else c)
        s.n.append(np.asarray(n, float) if n is not None else np.zeros((len(v), 3)))
        s.k += len(v)
    def obj(s, name, mat, normals=False, soft=True):
        me = bpy.data.meshes.new(name)
        v, uv, c = np.concatenate(s.v), np.concatenate(s.uv), np.concatenate(s.c)
        me.from_pydata(v.tolist(), [], s.f)
        li = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', li)
        me.uv_layers.new(name='UVMap').data.foreach_set('uv', uv[li].astype(np.float32).ravel())
        a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT')
        a.data.foreach_set('color', np.hstack([c, np.ones((len(c), 1))]).astype(np.float32).ravel())
        me.materials.append(mat)
        me.polygons.foreach_set('use_smooth', [soft] * len(me.polygons))
        me.update()
        if normals:
            n = np.concatenate(s.n); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
            me.normals_split_custom_set_from_vertices(n.tolist())
        o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
        return o
def unit(a): a = np.asarray(a, float); return a / max(np.linalg.norm(a), 1e-9)
def leaf(B, p, d, up, L, W, col, prof, seg=8, bend=0.15, fold=0.2, tip=None): # one leaf with a middle vein. uv = (-1..1 across, 0..1 along)
    p, d, up = np.asarray(p, float), unit(d), unit(up)
    side = np.cross(d, up); v, uv, c = [], [], []
    for i in range(seg + 1):
        t = i / seg; m = p + d * L * t - up * bend * L * t * t; w = W * prof(t) / 2
        v += [m - side * w + up * fold * w, m, m + side * w + up * fold * w]; uv += [(-1, t), (0, t), (1, t)]
        k = np.asarray(col) if tip is None else np.asarray(col) * (1 - t) + np.asarray(tip) * t
        c += [k, k, k]
    B.add(v, [q for i in range(seg) for q in ((i * 3, i * 3 + 3, i * 3 + 4, i * 3 + 1), (i * 3 + 1, i * 3 + 4, i * 3 + 5, i * 3 + 2))], uv, np.array(c))
def tube(B, pts, rad, sides=8, tile=(1, 8), c=(1, 1, 1), shape=None, close=True): # a branch or trunk along pts. shape(angle, t, pos) makes it uneven
    pts = [np.asarray(p, float) for p in pts]; n = len(pts); v, uv, nr = [], [], []
    ref = np.array([1.0, 0, 0]) if abs(unit(pts[-1] - pts[0])[0]) < 0.8 else np.array([0, 1.0, 0])
    run = 0
    for i, p in enumerate(pts):
        d = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]); a = unit(np.cross(d, ref)); b = np.cross(d, a); ref = np.cross(a, d) if False else ref
        if i: run += np.linalg.norm(p - pts[i - 1])
        for k in range(sides + 1):
            t = k / sides * math.tau; o = a * math.cos(t) + b * math.sin(t)
            r = rad[i] * (shape(t, i / (n - 1), p) if shape else 1)
            v.append(p + o * r); nr.append(o); uv.append((k / sides * tile[0], run / tile[1]))
    s1 = sides + 1
    f = [(i * s1 + k, i * s1 + k + 1, (i + 1) * s1 + k + 1, (i + 1) * s1 + k) for i in range(n - 1) for k in range(sides)]
    B.add(v, f, uv, c, nr)
    if close:
        d = unit(pts[-1] - pts[-2]); top = [v[(n - 1) * s1 + k] for k in range(sides)]
        B.add(top + [pts[-1] + d * rad[-1] * 0.3], [(k, (k + 1) % sides, sides) for k in range(sides)], [(0.5 + 0.1 * math.cos(k), 0.5 + 0.1 * math.sin(k)) for k in range(sides)] + [(0.5, 0.5)], c, [d] * (sides + 1))

def card(B, pts, up, W, rect, fold=0.0, normal=None, shade=None, along='x', flip=False): # a leaf or branch picture on a bent strip. fold > 0: edges up, < 0: edges down
    pts = [np.asarray(p, float) for p in pts]; n = len(pts); x0, y0, x1, y1 = rect; v, uv, nr, c = [], [], [], []; run = [0.0]
    for i in range(1, n): run.append(run[-1] + np.linalg.norm(pts[i] - pts[i - 1]))
    for i, p in enumerate(pts):
        d = unit(pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]); u = up(i / (n - 1)) if callable(up) else np.asarray(up, float); side = unit(np.cross(d, u)); u = unit(np.cross(side, d)); w = (W(i / (n - 1)) if callable(W) else W) / 2; t = run[i] / run[-1]
        for k in (-1, 0, 1):
            q = p + side * w * k + (u * fold * w if k else 0); v.append(q); a, b = t, (k + 1) / 2
            if along == 'x': uv.append((x0 + (x1 - x0) * a, y1 + (y0 - y1) * b if not flip else y0 + (y1 - y0) * b))
            else: uv.append((x0 + (x1 - x0) * (b if not flip else 1 - b), y0 + (y1 - y0) * a))
            nr.append(normal(q, u) if normal else unit(u + side * k * -fold)); s = shade(q, t, k) if shade else 1.0; c.append((s, s, s))
    f = [q for i in range(n - 1) for q in ((i * 3, i * 3 + 1, i * 3 + 4, i * 3 + 3), (i * 3 + 1, i * 3 + 2, i * 3 + 5, i * 3 + 4))]
    B.add(v, f, uv, np.array(c), nr)
def arc(p, a, elev, L, seg, bend, wob=0.0): # points of a stem that leaves p towards angle a, starting at `elev` and turning by `bend` along the way
    p = np.asarray(p, float); out = [p]
    for i in range(seg): e = elev + bend * (i + 0.5) / seg; b = a + wob * i; p = p + np.array([math.cos(b) * math.cos(e), math.sin(b) * math.cos(e), math.sin(e)]) * L / seg; out.append(p)
    return out

# ------------------------------------------------------------ noise in space
_G = np.random.default_rng(1).normal(size=(256, 3)); _G /= np.linalg.norm(_G, axis=1, keepdims=True); _P = np.random.default_rng(2).permutation(256)
def noise3(p, seed=0):
    i = np.floor(p).astype(np.int64); f = p - i; u = f * f * f * (f * (f * 6 - 15) + 10); out = np.zeros(len(p))
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                g = _G[_P[(_P[(_P[(i[:, 0] + dx + seed * 17) & 255] + i[:, 1] + dy) & 255] + i[:, 2] + dz) & 255]]; d = (g * (f - (dx, dy, dz))).sum(1)
                out += d * (u[:, 0] if dx else 1 - u[:, 0]) * (u[:, 1] if dy else 1 - u[:, 1]) * (u[:, 2] if dz else 1 - u[:, 2])
    return out * 1.6
def fbm3(p, seed=0, octaves=4, gain=0.5, ridge=False):
    out, a = np.zeros(len(p)), 1.0
    for o in range(octaves): n = noise3(p * 2.03 ** o, seed + o * 5); out += a * ((1 - np.abs(n) * 2) if ridge else n); a *= gain
    return out
def cells3(p, seed=0): # like cells(), but in space: broken stone has edges like that
    i = np.floor(p).astype(np.int64); f1, f2, who = np.full(len(p), 9.0), np.full(len(p), 9.0), np.zeros(len(p))
    for dx in (-1, 0, 1):
        for dy in (-1, 0, 1):
            for dz in (-1, 0, 1):
                h = _P[(_P[(_P[(i[:, 0] + dx + seed * 13) & 255] + i[:, 1] + dy) & 255] + i[:, 2] + dz) & 255]; c = i + (dx, dy, dz) + 0.5 + _G[h] * 0.42; d = np.linalg.norm(p - c, axis=1)
                near = d < f1; f2 = np.where(near, f1, np.minimum(f2, d)); who = np.where(near, h / 255.0, who); f1 = np.where(near, d, f1)
    return f1, f2, who
def uvmesh(name, v, quads, uvq): # corners know their own place on the picture, so seams need no extra points
    me = bpy.data.meshes.new(name); me.from_pydata(np.asarray(v).tolist(), [], np.asarray(quads).tolist()); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uvq, np.float32).ravel()); me.polygons.foreach_set('use_smooth', [True] * len(me.polygons)); me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def mesh(name, v, f, mat=None, col=None, uv=None, soft=True):
    me = bpy.data.meshes.new(name); f = np.asarray(f); me.from_pydata(np.asarray(v).tolist(), [], f.tolist()); me.polygons.foreach_set('use_smooth', [soft] * len(me.polygons))
    if col is not None: a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.hstack([col, np.ones((len(col), 4 - col.shape[1]))]).astype(np.float32).ravel())
    if uv is not None: li = np.empty(len(me.loops), np.int32); me.loops.foreach_get('vertex_index', li); me.uv_layers.new(name='UVMap').data.foreach_set('uv', np.asarray(uv)[li].astype(np.float32).ravel())
    if mat: me.materials.append(mat)
    me.update(); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o); return o
def verts(o): v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('co', v); return v.reshape(-1, 3).astype(float)
def normals(o): v = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get('normal', v); return v.reshape(-1, 3).astype(float)
def put(o, v): o.data.vertices.foreach_set('co', np.asarray(v, np.float32).ravel()); o.data.update()
def only(o):
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
def thin(o, tris): # fewer triangles
    o.data.calc_loop_triangles(); n = len(o.data.loop_triangles)
    if n > tris: only(o); m = o.modifiers.new('Less', 'DECIMATE'); m.ratio = tris / n; bpy.ops.object.modifier_apply(modifier=m.name)
def unwrap(o, angle=62, margin=0.012):
    only(o); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(angle), island_margin=margin, scale_to_bounds=False); bpy.ops.uv.pack_islands(margin=margin); bpy.ops.object.mode_set(mode='OBJECT')
def bake(high, low, size, reach, samples=24): # photographs the detailed model onto the simple one: colour (with soft shadows in the cracks), direction, roughness
    s = bpy.context.scene; s.render.engine = 'CYCLES'; keep = s.cycles.samples; s.cycles.samples = 1; out = {}
    n = Nodes('Bake_' + low.name); t = n.node('TexImage'); b = n.node('BsdfPrincipled'); n.t.links.new(b.outputs[0], n.node('OutputMaterial').inputs[0]); low.data.materials.clear(); low.data.materials.append(n.mat); n.t.nodes.active = t; t.select = True
    bpy.ops.object.select_all(action='DESELECT'); high.select_set(True); low.select_set(True); bpy.context.view_layer.objects.active = low; bk = s.render.bake; bk.use_pass_direct = bk.use_pass_indirect = False; bk.use_pass_color = True
    for kind in ('DIFFUSE', 'NORMAL', 'ROUGHNESS', 'AO'):
        i = bpy.data.images.new('b_' + kind, size, size, alpha=False, float_buffer=kind == 'NORMAL'); i.colorspace_settings.name = 'sRGB' if kind == 'DIFFUSE' else 'Non-Color'; t.image = i; s.cycles.samples = samples if kind == 'AO' else 1
        bpy.ops.object.bake(type=kind, use_selected_to_active=True, cage_extrusion=reach, max_ray_distance=reach * 2.5, margin=12, use_clear=True); a = np.empty(size * size * 4, np.float32); i.pixels.foreach_get(a); out[kind] = a.reshape(size, size, 4)[..., :3].copy(); bpy.data.images.remove(i)
    s.cycles.samples = keep; return out

# ------------------------------------------------------------ materials
class Nodes:
    def __init__(s, name): s.mat = bpy.data.materials.new(name); s.mat.use_nodes = True; s.t = s.mat.node_tree; s.t.nodes.clear()
    def put(s, sock, x):
        if hasattr(x, 'is_output'): s.t.links.new(x, sock)
        else:
            if sock.type == 'RGBA' and hasattr(x, '__len__') and len(x) == 3: x = (*x, 1)
            sock.default_value = x
    def node(s, kind, inp={}, **props):
        n = s.t.nodes.new('ShaderNode' + kind)
        for k, v in props.items(): setattr(n, k, v)
        for k, v in inp.items(): s.put(n.inputs[k], v)
        return n
    def m(s, op, a, b=0.0, c=None):
        n = s.t.nodes.new('ShaderNodeMath'); n.operation = op
        s.put(n.inputs[0], a); s.put(n.inputs[1], b)
        if c is not None: s.put(n.inputs[2], c)
        return n.outputs[0]
    def step(s, lo, hi, x): n = s.node('MapRange', {'Value': x, 'From Min': lo, 'From Max': hi}, interpolation_type='SMOOTHSTEP'); return n.outputs[0]
    def mix(s, k, a, b, how='MIX'):
        n = s.t.nodes.new('ShaderNodeMix'); n.data_type, n.blend_type = 'RGBA', how
        i = [q for q in n.inputs if q.enabled]; s.put(i[0], k); s.put(i[1], a); s.put(i[2], b)
        return [q for q in n.outputs if q.enabled][0]
    def noise(s, scale, detail=4.0, rough=0.55, at=None, dist=0.0):
        n = s.node('TexNoise', {'Scale': scale, 'Detail': detail, 'Roughness': rough, 'Distortion': dist}); s.put(n.inputs['Vector'], at or s.node('TexCoord').outputs['Object']); return n.outputs[0]
    def finish(s, color=None, emit=False, rough=0.8, normal=None):
        out = s.node('OutputMaterial')
        b = s.node('Emission', {'Color': color}) if emit else s.node('BsdfPrincipled', {'Base Color': color, 'Roughness': rough})
        if normal is not None and not emit: s.put(b.inputs['Normal'], normal)
        s.t.links.new(b.outputs[0], out.inputs['Surface'])
        return s.mat
def paint(name, rough=0.7): # uses the colours stored in the mesh
    n = Nodes(name); return n.finish(n.node('VertexColor', layer_name='Col').outputs[0], rough=rough)
def look_normal(cut=None): # colours everything by which way it faces, seen from the camera
    n = Nodes('Normals'); g = n.node('NewGeometry').outputs['Normal']
    t = n.node('VectorTransform', {'Vector': g}, vector_type='NORMAL', convert_from='WORLD', convert_to='CAMERA').outputs[0]
    x = n.node('SeparateXYZ', {'Vector': t}).outputs
    c = n.node('CombineXYZ', {'X': n.m('MULTIPLY_ADD', x[0], 0.5, 0.5), 'Y': n.m('MULTIPLY_ADD', x[1], 0.5, 0.5), 'Z': n.m('MULTIPLY_ADD', x[2], -0.5, 0.5)}).outputs[0]
    if cut is None: return n.finish(c, emit=True)
    t = n.node('TexImage', image=cut); mx = n.node('MixShader', {'Fac': n.m('GREATER_THAN', t.outputs[1], 0.4)}); n.t.links.new(n.node('BsdfTransparent').outputs[0], mx.inputs[1]); n.t.links.new(n.node('Emission', {'Color': c}).outputs[0], mx.inputs[2]); n.t.links.new(mx.outputs[0], n.node('OutputMaterial').inputs[0]); return n.mat

# ------------------------------------------------------------ photos
def sky(strength, color=(1, 1, 1)):
    b = bpy.context.scene.world.node_tree.nodes.get('Background')
    if b is None:
        t = bpy.context.scene.world.node_tree; b = t.nodes.new('ShaderNodeBackground'); o = t.nodes.new('ShaderNodeOutputWorld'); t.links.new(b.outputs[0], o.inputs[0])
    b.inputs[0].default_value, b.inputs[1].default_value = (*color, 1), strength
def sun(direction, strength, color=(1, 1, 1), soft=0.03):
    l = bpy.data.lights.new('Sun', 'SUN'); l.energy, l.color, l.angle = strength, color, soft
    o = bpy.data.objects.new('Sun', l); o.rotation_mode = 'QUATERNION'; o.rotation_quaternion = Vector(direction).to_track_quat('-Z', 'Y')
    bpy.context.scene.collection.objects.link(o); return o
def top_view(cx, cy, w, h, px): # straight down, returns colour and direction pictures
    s = bpy.context.scene
    c = bpy.data.cameras.new('Top'); c.type, c.ortho_scale, c.clip_end = 'ORTHO', max(w, h), 100
    o = bpy.data.objects.new('Top', c); o.location = (cx, cy, 20); s.collection.objects.link(o); s.camera = o
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = int(px * w / max(w, h)), int(px * h / max(w, h)), 100
    s.render.film_transparent = True
    out = []
    for normal in (False, True):
        s.view_settings.view_transform = 'Raw' if normal else 'Standard'
        bpy.context.view_layer.material_override = look_normal() if normal else None
        keep = s.cycles.samples; s.cycles.samples = 16 if normal else keep
        s.render.filepath = os.path.join(OUT, '_shot.png'); bpy.ops.render.render(write_still=True)
        s.cycles.samples = keep
        out.append(load(s.render.filepath))
    bpy.context.view_layer.material_override = None; s.view_settings.view_transform = 'Standard'
    bpy.data.objects.remove(o)
    return out
def side_view(objs, wide, tall, px): # straight from the front, for the flat trees far away
    s = bpy.context.scene; c = bpy.data.cameras.new('Side'); c.type, c.ortho_scale, c.clip_end = 'ORTHO', max(wide, tall), 500; o = bpy.data.objects.new('Side', c); o.location, o.rotation_euler = (0, -200, tall / 2), (math.pi / 2, 0, 0); s.collection.objects.link(o); s.camera = o
    s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage, s.render.film_transparent = round(px * wide / max(wide, tall)), round(px * tall / max(wide, tall)), 100, True; out = []
    for normal in (False, True):
        s.view_settings.view_transform = 'Raw' if normal else 'Standard'; keep = {}
        if normal: # keep the holes between the leaves
            for q in objs:
                m = q.data.materials[0]; keep[q.name] = m; t = [n for n in m.node_tree.nodes if n.type == 'TEX_IMAGE'][0].image; q.data.materials[0] = look_normal(t if m.get('shade') and m.name[:4] != 'bark' else None)
        s.render.filepath = os.path.join(OUT, '_side.png'); bpy.ops.render.render(write_still=True); out.append(load(s.render.filepath))
        for q in objs:
            if normal: q.data.materials[0] = keep[q.name]
    s.view_settings.view_transform = 'Standard'; bpy.data.objects.remove(o); return out
def clear():
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    for me in list(bpy.data.meshes): bpy.data.meshes.remove(me)

# ------------------------------------------------------------ finished materials, export
def pbr(name, color, normal=None, rough=0.7, cut=False, shade=False):
    n = Nodes(name); t = n.node('TexImage', image=color)
    b = n.node('BsdfPrincipled', {'Base Color': n.mix(1.0, t.outputs[0], n.node('VertexColor', layer_name='Col').outputs[0], 'MULTIPLY') if shade else t.outputs[0]}); o = n.node('OutputMaterial'); n.t.links.new(b.outputs[0], o.inputs[0])
    if hasattr(rough, 'size'):
        r = n.node('TexImage', image=rough); g = n.node('SeparateColor', {'Color': r.outputs[0]}); n.put(b.inputs['Roughness'], g.outputs[1])
    else: b.inputs['Roughness'].default_value = rough
    if normal: n.put(b.inputs['Normal'], n.node('NormalMap', {'Color': n.node('TexImage', image=normal).outputs[0]}).outputs[0])
    if cut: n.put(b.inputs['Alpha'], n.m('GREATER_THAN', t.outputs[1], 0.4))
    n.mat.use_backface_culling = False; n.mat['shade'] = shade
    return n.mat
def export(name, objs, plain=()): # one .glb, and a list with sizes and where each foot stands. plain = names of pictures to leave out, because Roblox already has them
    info = {}
    if plain:
        for o in objs:
            k = o.data.materials[0].name
            if k not in plain: continue
            q = bpy.data.materials.get('x_' + k) or bpy.data.materials.new('x_' + k); o['mat'] = k; o.data.materials.clear(); o.data.materials.append(q)
    for m in {o.data.materials[0] for o in objs if o.data.materials[0].name[:2] != 'x_'}: # the picture goes straight into the colour, the shade travels in the mesh
        t = m.node_tree; b = next(q for q in t.nodes if q.type == 'BSDF_PRINCIPLED'); c = b.inputs['Base Color'].links
        if m.get('shade') and c: t.links.new(next(q for q in t.nodes if q.type == 'TEX_IMAGE').outputs[0], b.inputs['Base Color'])
    for o in objs:
        v = np.array([o.matrix_world @ x.co for x in o.data.vertices]); lo, hi = v.min(0), v.max(0); s, c = hi - lo, (hi + lo) / 2
        o.data.calc_loop_triangles()
        info[o.name] = {'size': [round(float(q), 3) for q in (s[0], s[2], s[1])], 'mid': [round(float(q), 3) for q in (c[0], c[2], -c[1])], 'tris': len(o.data.loop_triangles), 'mat': o.get('mat', o.data.materials[0].name)}
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    path = os.path.join(OUT, name + '.glb')
    bpy.ops.export_scene.gltf(filepath=path, export_format='GLB', use_selection=True, export_apply=True, export_yup=True, export_normals=True, export_tangents=False, export_materials='EXPORT', export_vertex_color='ACTIVE', export_cameras=False, export_lights=False)
    json.dump(info, open(os.path.join(OUT, name + '.json'), 'w'), indent=1)
    say(name, len(objs), 'models,', sum(i['tris'] for i in info.values()), 'triangles, %.1f MB' % (os.path.getsize(path) / 1e6))
    return info
