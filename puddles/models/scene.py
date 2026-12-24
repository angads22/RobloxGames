# A test picture: does it look like the photos? Same kind of view as the one with the logs over the stream
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
s = start(int(os.environ.get('SAMPLES', 40)))
import trees as T
from trees import RECT, mat, baked
R = random = __import__('random').Random(4)
def copy(objs, x, y, z=0.0, turn=0.0, size=1.0, tilt=(0, 0)):
    for o in objs:
        c = bpy.data.objects.new(o.name, o.data); c.matrix_world = Matrix.Translation((x, y, z)) @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Rotation(tilt[0], 4, 'X') @ Matrix.Rotation(tilt[1], 4, 'Y') @ Matrix.Diagonal((size, size, size, 1)); s.collection.objects.link(c)
def hide(objs): 
    for o in objs: o.hide_render = True
def land(x, y): # a stream runs from the front left to the back right
    d = (x - 2 - y * 0.42 + 3.5 * np.sin(y * 0.07)); bank = smooth(4.5, 15, np.abs(d)); hill = smooth(10, 90, d) * 13 + smooth(10, 90, -d) * 9
    return -2.6 + bank * 3.4 + hill + 0.9 * np.sin(x * 0.11 + 1) * np.sin(y * 0.09) * bank + 0.25 * np.sin(x * 0.7) * np.sin(y * 0.6 + 1) * bank, d
def z(x, y): return float(land(np.array(float(x)), np.array(float(y)))[0])
n = 260; gy, gx = np.mgrid[0:n, 0:n] / (n - 1); X, Y = (gx - 0.5) * 190, gy * 230 - 22; H, D = land(X, Y); k = (np.arange(n - 1)[:, None] * n + np.arange(n - 1)[None]).ravel(); g = Nodes('Ground'); uv = g.node('Mapping', {'Vector': g.node('TexCoord').outputs['UV'], 'Scale': (1, 1, 1)}).outputs[0]
def tex(name, data=False): return g.node('TexImage', {'Vector': uv}, image=T.img(name, data)).outputs[0]
w1 = g.step(0.42, 0.60, g.noise(0.10, 5, 0.6)); wet = g.node('SeparateColor', {'Color': g.node('VertexColor', layer_name='Col').outputs[0]}).outputs; c = g.mix(w1, tex('floor_color'), tex('grass_color')); c = g.mix(wet[0], c, tex('path_color')); nm = g.mix(w1, tex('floor_normal', True), tex('grass_normal', True)); g.finish(c, rough=0.92, normal=g.node('NormalMap', {'Color': nm, 'Strength': 1.0}).outputs[0])
B = Build(); B.add(np.dstack([X, Y, H]).reshape(-1, 3), [], np.dstack([X / 9, Y / 9]).reshape(-1, 2), np.dstack([smooth(9, 5, np.abs(D))] * 3).reshape(-1, 3)); B.f = np.stack([k, k + 1, k + n + 1, k + n], 1).tolist(); B.obj('Ground', g.mat)
w = Nodes('Water'); co = w.node('TexCoord').outputs['Object']; foam = w.step(0.50, 0.66, w.noise(0.55, 8, 0.72, w.node('Mapping', {'Vector': co, 'Rotation': (0, 0, -1.17), 'Scale': (0.35, 1.5, 1)}).outputs[0], 1.2)); bm = w.node('Bump', {'Height': w.noise(1.6, 5, 0.6, co), 'Strength': 0.5, 'Distance': 0.3}).outputs[0]; b = w.node('BsdfPrincipled', {'Base Color': w.mix(foam, (0.012, 0.030, 0.028), (0.75, 0.80, 0.80)), 'Roughness': w.m('MULTIPLY_ADD', foam, 0.6, 0.05), 'Normal': bm}); w.t.links.new(b.outputs[0], w.node('OutputMaterial').inputs[0]); B = Build(); B.add([(-95, -30, -1.35), (95, -30, -1.35), (95, 208, -1.35), (-95, 208, -1.35)], [(0, 1, 2, 3)], np.zeros((4, 2))); B.obj('Stream', w.mat)
F = [T.fir('fir_a', 1), T.fir('fir_b', 2, 66, 9.0, 0.10, 1.1), T.fir('fir_c', 3, 90, 11.5, 0.22, 1.6)]; [hide(f) for f in F]; say('firs', [sum(len(o.data.polygons) for o in f) * 2 for f in F])
spots = [(-20, 40), (-31, 62), (19, 56), (33, 47), (-13, 86), (30, 84), (8, 118), (-36, 100), (-48, 78), (50, 78), (44, 110), (24, 134), (-8, 142), (-28, 134), (62, 128), (-60, 122), (-44, 152), (38, 160), (8, 170), (-18, 176), (58, 172), (-66, 160), (-29, 26), (41, 28)] + [(R.uniform(-110, 110), R.uniform(150, 205)) for _ in range(34)]
for i, (x, y) in enumerate(spots): copy(F[i % 3], x + R.uniform(-3, 3), y + R.uniform(-3, 3), z(x, y) - 0.4, R.uniform(0, 6.28), R.uniform(0.85, 1.15), (R.gauss(0, .02), R.gauss(0, .02)))
L1, B1 = [baked('log1')], [baked('boulder1')]; hide(L1); hide(B1)
copy(L1, 3, 22, 1.3, 0.30, 1.0, (0.4, 0.10)); copy(L1, 9, 36, 2.6, -0.42, 1.25, (2.2, -0.05)); copy(L1, -9, 9, 1.4, 1.35, 0.72, (4.0, 0.06)); copy(L1, 22, 60, 2.0, 0.9, 1.1, (1.0, 0.12))
for x, y, q, t in ((-7, 27, 1.0, 0.4), (15, 13, 0.85, 2.2), (-13, 17, 0.75, 4.0), (13, 45, 1.2, 1.1), (4, 57, 0.9, 3.0), (20, 26, 0.7, 5.1), (-3, 44, 0.6, 0.2), (8, 9.5, 0.42, 2.9), (-4, 13, 0.36, 1.7), (28, 40, 1.3, 2.0), (-22, 33, 1.1, 5.7)): copy(B1, x, y, z(x, y) + 1.3 * q, t, q, (R.gauss(0, .15), R.gauss(0, .15)))
BU = [T.bush('bush_a', 1), T.bush('bush_b', 2, 3.4, 5.6, 44, ('broad2',), (2.2, 3.2)), T.bush('bush_c', 3, 4.6, 4.2, 50, ('broad1',), (2.4, 3.4), 14), T.rhodo('rhodo', 4)]; [hide(b) for b in BU]; say('bushes', [len(b[0].data.polygons) * 2 for b in BU])
for i in range(190):
    y = R.uniform(24, 170); x = R.uniform(-30 - y * 0.6, 30 + y * 0.6); d = abs(float(land(np.array(x), np.array(y))[1]))
    if d > 13: copy(BU[i % 4], x, y, z(x, y) - 0.2, R.uniform(0, 6.28), R.uniform(0.8, 1.7) * (1.0 if y < 60 else 1.6))
copy(BU[3], 17, 9, z(17, 9) - 0.2, 2.0, 0.95)
FE, CO = [T.ferns('fern_a', 1, [(0, 0, 1.0), (3.1, 1.2, 0.8), (1.0, -2.9, 0.7)]), T.ferns('fern_b', 2, [(0, 0, 1.15)])], [T.cover('cover_a', 1), T.cover('cover_b', 2, yellow=5, grass=14), T.cover('cover_c', 3, white=5, yellow=0)]; [hide(f) for f in FE + CO]; say('ferns', [len(f[0].data.polygons) * 2 for f in FE], 'cover', [len(f[0].data.polygons) * 2 for f in CO]); put_n = 0
for i in range(2600):
    y = R.uniform(-14, 95) if i % 3 else R.uniform(-14, 30); x = R.uniform(-30 - y * 0.55, 30 + y * 0.55); d = abs(float(land(np.array(x), np.array(y))[1]))
    if d < 8.0: continue
    gz = np.array([z(x + 1, y) - z(x - 1, y), z(x, y + 1) - z(x, y - 1)]) / 2; tilt = (math.atan(gz[1]), -math.atan(gz[0]))
    if i % 9 == 0: copy(FE[i // 9 % 2], x, y, z(x, y), 0, R.uniform(0.7, 1.25), tilt)
    elif i % 9 < 6: copy(CO[i % 3], x, y, z(x, y) - 0.05, 0, R.uniform(0.75, 1.15), tilt)
    put_n += 1
say('placed', put_n)
sd = Vector((0.62, 0.55, -0.62)); sun(sd, 5.0, (1.0, 0.91, 0.76), 0.012)
t = s.world.node_tree; t.nodes.clear(); N = t.nodes; out = N.new('ShaderNodeOutputWorld'); bg = N.new('ShaderNodeBackground'); t.links.new(bg.outputs[0], out.inputs[0]); tc = N.new('ShaderNodeTexCoord'); sx = N.new('ShaderNodeSeparateXYZ'); t.links.new(tc.outputs['Generated'], sx.inputs[0]); rr = N.new('ShaderNodeValToRGB'); t.links.new(sx.outputs[2], rr.inputs[0]); e = rr.color_ramp.elements; e[0].position, e[0].color = 0.0, (0.72, 0.80, 0.86, 1); e[1].position, e[1].color = 0.7, (0.085, 0.235, 0.56, 1); q = e.new(0.25); q.color = (0.27, 0.50, 0.80, 1); no = N.new('ShaderNodeTexNoise'); no.inputs['Scale'].default_value, no.inputs['Detail'].default_value, no.inputs['Roughness'].default_value = 2.6, 9, 0.58; mp = N.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1, 1, 2.4); t.links.new(tc.outputs['Generated'], mp.inputs[0]); t.links.new(mp.outputs[0], no.inputs['Vector']); mr = N.new('ShaderNodeMapRange'); mr.inputs[1].default_value, mr.inputs[2].default_value = 0.50, 0.66; t.links.new(no.outputs[0], mr.inputs[0]); mx = N.new('ShaderNodeMix'); mx.data_type = 'RGBA'; ins = [i for i in mx.inputs if i.enabled]; t.links.new(mr.outputs[0], ins[0]); t.links.new(rr.outputs[0], ins[1]); ins[2].default_value = (0.95, 0.96, 0.98, 1); t.links.new([o for o in mx.outputs if o.enabled][0], bg.inputs[0]); bg.inputs[1].default_value = 0.85
c = bpy.data.cameras.new('Cam'); c.lens, c.clip_end = 27, 800; o = bpy.data.objects.new('Cam', c); o.location = (-6.0, -16.0, z(-6, -16) + 7.6); o.rotation_euler = (Vector((3.5, 30, 8.0)) - o.location).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o
s.render.film_transparent = False; s.render.resolution_x, s.render.resolution_y = 1280, 720; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Medium High Contrast'; s.view_settings.exposure = 0.25; s.cycles.use_denoising = True; s.cycles.transparent_max_bounces = 24
m = bpy.context.view_layer; s.render.filepath = os.path.join(OUT, 'scene_test.png'); say('rendering'); bpy.ops.render.render(write_still=True); say('done')
