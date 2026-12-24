# All plants next to each other, to check them before they go to Studio.  WHAT=trees or small
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from kit import *
s = start(int(os.environ.get('SAMPLES', 24)))
import trees as T
W = os.environ.get('WHAT', 'trees'); x = 0; big = W == 'trees'
if big: items = [(T.tree('giant_a'), 66), (T.tree('giant_b'), 42), (T.tree('palm_a'), 30), (T.tree('palm_b'), 26), (T.tree('fir_b'), 24), (T.tree('fir_b', True), 24), (T.tree('giant_a', True), 66)]
else: items = [(T.banana('banana', 1), 15), (T.split('split', 2), 9), (T.vines('vines', 3), 9), (T.reeds('reeds', 4), 8), (T.rhodo('rhodo', 4), 10), (T.bush('bush_c', 3, 4.6, 4.2, 50, ('broad1',), (2.4, 3.4), 14), 10), (T.ferns('fern_a', 1, [(0, 0, 1.0), (3.1, 1.2, 0.8), (1.0, -2.9, 0.7)]), 9), (T.cover('cover_c', 3, white=5, yellow=0), 10)]
for o, w in items:
    for q in o: q.location = (x + w / 2, 0, 15 if q.name == 'vines' else 0); q.data.calc_loop_triangles(); say(q.name, len(q.data.loop_triangles))
    x += w
B = Build(); B.add([(-200, -100, 0), (x + 200, -100, 0), (x + 200, 200, 0), (-200, 200, 0)], [(0, 1, 2, 3)], np.zeros((4, 2)), (0.10, 0.12, 0.05)); B.obj('G', paint('G', 1.0)); sun((0.5, 0.65, -0.6), 4.6, (1, 0.92, 0.78)); sky(0.9, (0.55, 0.72, 0.95))
c = bpy.data.cameras.new('Cam'); c.lens = 50; c.clip_end = 2000; o = bpy.data.objects.new('Cam', c); d = x * 1.42; h = 34 if big else 6; o.location = (x / 2, -d, h * (1.15 if big else 1.6)); o.rotation_euler = (Vector((x / 2, 0, h)) - o.location).to_track_quat('-Z', 'Y').to_euler(); s.collection.objects.link(o); s.camera = o
s.render.film_transparent = False; s.render.resolution_x, s.render.resolution_y = 1500, 480 if big else 420; s.view_settings.view_transform = 'AgX'; s.view_settings.look = 'AgX - Medium High Contrast'; s.view_settings.exposure = 0.3; s.cycles.use_denoising = True; s.cycles.transparent_max_bounces = 32; s.render.filepath = os.path.join(OUT, 'lineup_' + W + '.png'); bpy.ops.render.render(write_still=True); say('done')
