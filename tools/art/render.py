# 블렌더(pip install bpy)로 액션 썸네일 장면을 그립니다
# 사용법: python render.py clash|tuna|run [샘플 수] [크기 비율] [--nomap]
import bpy, sys, json, math, random
import numpy as np
from mathutils import Vector as Vec, Matrix, noise
name = sys.argv[1]; SAMPLES = int(sys.argv[2]) if len(sys.argv) > 2 else 24; SCALE = float(sys.argv[3]) if len(sys.argv) > 3 else .5
ROOT = __file__.rsplit('/', 3)[0] if '/' in __file__ else '../..'
info = json.load(open(f'out/{name}.json')); rnd = random.Random(7)
B = lambda p: Vec((p[0], -p[2], p[1]))  # three 좌표 → 블렌더 좌표
HEADS = [B(h) for h in info['heads'][:2]]; cp = B(info['cam'])  # 얼굴 앞은 파편이 가리지 않게
bpy.ops.wm.read_factory_settings(use_empty=True)
S = bpy.context.scene; COL = S.collection
def srgb(h): return tuple(((int(h[i:i+2], 16)/255+.055)/1.055)**2.4 for i in (0, 2, 4))+(1,)

# ---------- 재질 ----------
class N:  # 노드 도우미
    def __init__(s, m): s.t = m.node_tree; s.t.nodes.clear(); s.out = s.new('ShaderNodeOutputMaterial')
    def new(s, k, **a):
        n = s.t.nodes.new(k)
        for x, v in a.items(): setattr(n, x, v)
        return n
    def link(s, a, b): s.t.links.new(a, b)
    def math(s, op, a, b=0., clamp=False):
        n = s.new('ShaderNodeMath', operation=op, use_clamp=clamp)
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: s.link(v, n.inputs[i])
        return n.outputs[0]
    def ramp(s, f, stops):
        n = s.new('ShaderNodeValToRGB'); s.link(f, n.inputs[0]); e = n.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for q, (p, c) in zip(e, stops): q.position = p; q.color = srgb(c)
        return n.outputs[0]
def material(n): m = bpy.data.materials.new(n); m.use_nodes = True; return m
def emis(c, k): m = material('fx'); n = N(m); e = n.new('ShaderNodeEmission'); e.inputs[0].default_value = srgb(c); e.inputs[1].default_value = k; n.link(e.outputs[0], n.out.inputs[0]); return m
def mesh(n, v, f, mat, uv=None):
    me = bpy.data.meshes.new(n); me.from_pydata([tuple(p) for p in v], [], f); me.update()
    if uv:
        l = me.uv_layers.new(); [setattr(l.data[i], 'uv', uv[lp.vertex_index]) for i, lp in enumerate(me.loops)]
    o = bpy.data.objects.new(n, me); COL.objects.link(o); me.materials.append(mat); return o
def noshadow(o): o.visible_shadow = False; o.visible_diffuse = False; return o

# ---------- 캐릭터 ----------
bpy.ops.import_scene.gltf(filepath=f'out/{name}.glb')
for m in bpy.data.materials:
    b = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None) if m.use_nodes else None
    if not b: continue
    if m.name.startswith('skin'): b.inputs['Subsurface Weight'].default_value = .25; b.inputs['Subsurface Radius'].default_value = (.35, .12, .06); b.inputs['Subsurface Scale'].default_value = .35; b.inputs['Roughness'].default_value = .45
    if m.name.startswith('ice'): b.inputs['Emission Color'].default_value = srgb('6fd0ff'); b.inputs['Emission Strength'].default_value = .35
for i in range(4):  # 액터 번호로 가림판을 만듭니다
    o = bpy.data.objects.get(f'actor{i}')
    if o:
        for c in o.children_recursive: c.pass_index = i+1

# ---------- 맵 ----------
def load_map(m, scale, rot, off, tint=(1, 1, 1), near=-99):
    d = json.load(open(f'{ROOT}/src/map/{m}.model.json')); v, f, c, k = [], [], [], []
    G = Matrix.Translation(B(off)) @ Matrix.Rotation(rot, 4, 'Z') @ Matrix.Scale(scale, 4)
    def walk(n):
        if n['className'].endswith('Part') and n['name'] != 'Barrier':
            q = n['properties']
            if q.get('Transparency', 0) < .6:
                x, y, z = (a/2 for a in q['Size']); C = q['CFrame']; R = Matrix((C[3:6], C[6:9], C[9:12])); P = Vec(C[:3]); s = len(v)
                P8 = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, -z), (x, y, -z), (x, y, z), (-x, y, z)]; F = [(0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)]
                if n['className'] == 'WedgePart': P8 = [(-x, -y, -z), (x, -y, -z), (x, -y, z), (-x, -y, z), (-x, y, z), (x, y, z)]; F = [(0, 1, 2, 3), (0, 4, 5, 1), (3, 2, 5, 4), (0, 3, 4), (1, 5, 2)]
                W8 = [G @ B(R @ Vec(p) + P) for p in P8]
                if min(p.y for p in W8) < near and max(p.z for p in W8) > off[1]+1.2: return [walk(h) for h in n.get('children', [])]  # 카메라 앞을 막는 조각은 뺍니다
                v.extend(W8)
                mt = q.get('Material'); kind = 2 if mt == 'Neon' or n['name'] in ('Window', 'Lamp') else 1 if mt in ('Brick', 'Cobblestone', 'Slate', 'WoodPlanks', 'RoofShingles') else 0
                for g in F: f.append([s+i for i in g]); c.append([((a/1.0)**2.2)*t for a, t in zip(q['Color'], tint)]); k.append(kind)
        for h in n.get('children', []): walk(h)
    walk(d); o = mesh(m, v, f, material('map0')); me = o.data
    a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'CORNER'); arr = []
    for p in me.polygons: arr += (list(c[p.index])+[1])*p.loop_total
    a.data.foreach_set('color', arr)
    for i in (1, 2): me.materials.append(material(f'map{i}'))
    me.polygons.foreach_set('material_index', k)
    for i, mt in enumerate(me.materials):
        n = N(mt); at = n.new('ShaderNodeVertexColor', layer_name='Col'); p = n.new('ShaderNodeBsdfPrincipled'); p.inputs['Roughness'].default_value = .75; n.link(p.outputs[0], n.out.inputs[0])
        if i == 2: p.inputs['Emission Color'].default_value = srgb('ffb347'); p.inputs['Emission Strength'].default_value = 6; continue
        tc = n.new('ShaderNodeNewGeometry'); ns = n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value = 1.3/scale; ns.inputs['Detail'].default_value = 6; n.link(tc.outputs['Position'], ns.inputs['Vector'])
        mx = n.new('ShaderNodeMix', data_type='RGBA', blend_type='MULTIPLY'); mx.inputs[0].default_value = .7; n.link(at.outputs[0], mx.inputs[6]); n.link(n.ramp(ns.outputs[0], [(.3, '9a9aa8'), (.7, 'ffffff')]), mx.inputs[7]); n.link(mx.outputs[2], p.inputs['Base Color'])
        if i == 1:
            vo = n.new('ShaderNodeTexVoronoi', distance='CHEBYCHEV'); vo.inputs['Scale'].default_value = .55/scale; n.link(tc.outputs['Position'], vo.inputs['Vector']); bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = .8; bp.inputs['Distance'].default_value = .25; n.link(vo.outputs['Distance'], bp.inputs['Height']); bp.invert = True; n.link(bp.outputs[0], p.inputs['Normal'])
    return o

# ---------- 효과 ----------
def slash(center, a, b, r0, r1, c_hot, c_mid, c_edge, k=6, segs=64, twist=0):
    """칼이 지나간 자리의 빛 궤적. a에서 b로 휘두름"""
    a, b = a.normalized(), b.normalized(); ang = a.angle(b); ax = a.cross(b).normalized(); v, f, uv = [], [], []
    for i in range(segs+1):
        t = i/segs; d = Matrix.Rotation(ang*t, 3, ax) @ a; w = math.sin(math.pi*min(1, t*.5+.0))**.6
        for j in (0, 1): v.append(center+d*(r1 if j else r1-(r1-r0)*w)); uv.append((t, j))
    for i in range(segs): f.append((2*i, 2*i+1, 2*i+3, 2*i+2))
    m = material('slash'); n = N(m); u = n.new('ShaderNodeUVMap'); sp = n.new('ShaderNodeSeparateXYZ'); n.link(u.outputs[0], sp.inputs[0])
    mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1.2, 16, 1); n.link(u.outputs[0], mp.inputs[0]); ns = n.new('ShaderNodeTexNoise'); ns.inputs['Detail'].default_value = 4; n.link(mp.outputs[0], ns.inputs[0])
    streak = n.math('MULTIPLY', n.math('SUBTRACT', ns.outputs[0], .34), 3.2, True); head = n.math('POWER', sp.outputs[0], 1.6); edge = n.math('POWER', sp.outputs[1], 1.4)
    al = n.math('MULTIPLY', n.math('MULTIPLY', head, n.math('ADD', n.math('MULTIPLY', streak, .8), n.math('POWER', sp.outputs[1], 10))), edge, True)
    e = n.new('ShaderNodeEmission'); e.inputs[1].default_value = k; n.link(n.ramp(al, [(0, c_edge), (.45, c_mid), (.95, c_hot)]), e.inputs[0]); tr = n.new('ShaderNodeBsdfTransparent'); mx = n.new('ShaderNodeMixShader'); n.link(al, mx.inputs[0]); n.link(tr.outputs[0], mx.inputs[1]); n.link(e.outputs[0], mx.inputs[2]); n.link(mx.outputs[0], n.out.inputs[0])
    return noshadow(mesh('slash', v, f, m, uv))
def shards(center, count, r, size, mats, stretch=(2, 7), toward=None, spread=1.):
    """사방으로 튀는 불똥"""
    for i in range(count):
        d = Vec((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized()
        if toward: d = (d*spread+toward).normalized()
        q = rnd.uniform(*r); p = center+d*q
        if any(((p-cp).cross(h-cp)).length/(h-cp).length < 1.25 and (p-cp).length < (h-cp).length+1 for h in HEADS): continue
        w = rnd.uniform(*size); L = w*rnd.uniform(*stretch); s = d.cross(Vec((0, 0, 1))+d*.1).normalized(); t = d.cross(s)
        v = [p-d*L, p+s*w, p+t*w, p-s*w, p-t*w, p+d*L*.6]; noshadow(mesh('sp', v, [(0, 2, 1), (0, 3, 2), (0, 4, 3), (0, 1, 4), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)], rnd.choice(mats)))
def bolt(a, b, w, mat, jit=.35, depth=5, forks=2):
    """번개"""
    pts = [a, b]; L = (b-a).length
    for k in range(depth):
        n = [pts[0]]
        for p, q in zip(pts, pts[1:]): n += [(p+q)/2+Vec((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1)))*L*jit*.5**(k+1), q]
        pts = n
    cu = bpy.data.curves.new('bolt', 'CURVE'); cu.dimensions = '3D'; cu.bevel_depth = w; cu.bevel_resolution = 2; sp = cu.splines.new('POLY'); sp.points.add(len(pts)-1)
    for i, p in enumerate(pts): sp.points[i].co = (*p, 1); sp.points[i].radius = 1-.75*i/len(pts)
    o = bpy.data.objects.new('bolt', cu); COL.objects.link(o); cu.materials.append(mat); noshadow(o)
    for _ in range(forks):
        i = rnd.randrange(len(pts)//5, len(pts)*4//5); bolt(pts[i], pts[i]+((b-a).normalized()+Vec((rnd.uniform(-1, 1), rnd.uniform(-.4, .4), rnd.uniform(-1, 1)))).normalized()*L*rnd.uniform(.2, .4), w*.55, mat, jit, depth-1, 0)
def flame(a, b, rad, cols, k=30, rise=1.2, seed=0., dens=1.):
    """a-b 선분을 감싸는 부피 불꽃"""
    pad = rad*2.6+rise; lo = Vec([min(p, q)-pad for p, q in zip(a, b)]); hi = Vec([max(p, q)+pad for p, q in zip(a, b)]); c = (lo+hi)/2
    bpy.ops.mesh.primitive_cube_add(size=1, location=c); o = bpy.context.object; o.scale = hi-lo; m = material('flame'); o.data.materials.append(m); n = N(m)
    g = n.new('ShaderNodeNewGeometry'); P = g.outputs['Position']
    def vm(op, x, y=None, sc=None):
        z = n.new('ShaderNodeVectorMath', operation=op)
        for i, val in enumerate((x, y)):
            if val is None: continue
            if isinstance(val, Vec): z.inputs[i].default_value = val
            else: n.link(val, z.inputs[i])
        if sc is not None:
            if isinstance(sc, (int, float)): z.inputs['Scale'].default_value = sc
            else: n.link(sc, z.inputs['Scale'])
        return z.outputs['Value'] if op in ('DOT_PRODUCT', 'LENGTH') else z.outputs[0]
    mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1, 1, .45); mp.inputs['Location'].default_value = (seed, seed, seed); n.link(P, mp.inputs[0]); ns = n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value = 1.5/rad**.5; ns.inputs['Detail'].default_value = 5; ns.inputs['Distortion'].default_value = .6; n.link(mp.outputs[0], ns.inputs[0])
    wob = vm('SCALE', vm('SUBTRACT', ns.outputs['Color'], Vec((.5, .5, .5))), sc=rad*2.6); Q = vm('ADD', P, wob); ab = b-a; rel = vm('SUBTRACT', Q, a); t = n.math('DIVIDE', vm('DOT_PRODUCT', rel, ab), ab.length_squared, True); near = vm('SCALE', ab*1., sc=t); dv = vm('SUBTRACT', rel, near)
    sp = n.new('ShaderNodeSeparateXYZ'); n.link(dv, sp.inputs[0]); z = sp.outputs[2]; up = n.math('MAXIMUM', z, 0.); dn = n.math('MINIMUM', z, 0.); zz = n.math('ADD', n.math('DIVIDE', up, 1+rise*1.6), dn); cb = n.new('ShaderNodeCombineXYZ'); n.link(sp.outputs[0], cb.inputs[0]); n.link(sp.outputs[1], cb.inputs[1]); n.link(zz, cb.inputs[2]); r = n.math('DIVIDE', vm('LENGTH', cb.outputs[0]), rad)
    body = n.math('SUBTRACT', 1.05, r); d = n.math('MULTIPLY', n.math('SUBTRACT', n.math('ADD', body, n.math('MULTIPLY', ns.outputs[0], .8)), .52), 1.9, True)
    vol = n.new('ShaderNodeVolumePrincipled'); vol.inputs['Color'].default_value = (.02, .01, .02, 1); n.link(n.math('MULTIPLY', d, .5*dens), vol.inputs['Density']); n.link(n.math('MULTIPLY', n.math('POWER', d, 2.2), k), vol.inputs['Emission Strength']); n.link(n.ramp(d, [(0, cols[0]), (.4, cols[1]), (.75, cols[2]), (1, cols[3])]), vol.inputs['Emission Color']); n.link(vol.outputs[0], n.out.inputs[1]); return o
def area(c, w, size, p, t, spread=None):
    l = bpy.data.lights.new('a', 'AREA'); l.color = srgb(c)[:3]; l.energy = w; l.size = size; o = bpy.data.objects.new('a', l); COL.objects.link(o); o.location = B(p); o.rotation_euler = (B(t)-B(p)).to_track_quat('-Z', 'Y').to_euler(); return o
def point(c, w, p, r=.4): l = bpy.data.lights.new('p', 'POINT'); l.color = srgb(c)[:3]; l.energy = w; l.shadow_soft_size = r; o = bpy.data.objects.new('p', l); COL.objects.link(o); o.location = B(p); return o
def sky(stops, k=1., cloud=None, sun=None):
    w = bpy.data.worlds.new('w'); S.world = w; w.use_nodes = True; t = w.node_tree; t.nodes.clear(); n = N.__new__(N); n.t = t; out = n.new('ShaderNodeOutputWorld'); g = n.new('ShaderNodeTexCoord'); sp = n.new('ShaderNodeSeparateXYZ'); n.link(g.outputs['Generated'], sp.inputs[0])
    h = n.math('ADD', n.math('MULTIPLY', sp.outputs[2], .9), .35); c = n.ramp(h, stops)
    if cloud:
        mp = n.new('ShaderNodeMapping'); mp.inputs['Scale'].default_value = (1, 1, 2.6); n.link(g.outputs['Generated'], mp.inputs[0]); ns = n.new('ShaderNodeTexNoise'); ns.inputs['Scale'].default_value = cloud[1]; ns.inputs['Detail'].default_value = 8; ns.inputs['Distortion'].default_value = .5; n.link(mp.outputs[0], ns.inputs[0]); mx = n.new('ShaderNodeMix', data_type='RGBA'); n.link(n.math('MULTIPLY', n.math('SUBTRACT', ns.outputs[0], cloud[2]), 5, True), mx.inputs[0]); n.link(c, mx.inputs[6]); mx.inputs[7].default_value = srgb(cloud[0]); c = mx.outputs[2]
    bg = n.new('ShaderNodeBackground'); bg.inputs[1].default_value = k; n.link(c, bg.inputs[0]); n.link(bg.outputs[0], out.inputs[0])

# ---------- 장면 ----------
MAP = '--nomap' not in sys.argv; tips = [(B(a), B(b)) for a, b in info['tips']]
FIRE = ('b01000', 'ff3a00', 'ff9a10', 'fff0a0'); DARK = ('1a0040', '6a10e0', 'b84cff', 'f4d8ff')
focus, fstop = 0, 0
if name == 'clash':
    sky([(0, '3a1020'), (.35, 'ff7a2a'), (.5, 'c02a6a'), (.75, '3a1a7a'), (1, '120a3a')], .55, ('ffb070', 2.2, .52))
    if MAP: load_map('Castle', .5, math.radians(28), (6, -9, -100), (1.1, .9, 1.1))
    area('fff0e0', 420, 5, (-1, 6, 10), (0, 0, 0)); area('ffe8f0', 420, 6, (0, -2, 12), (0, .5, 0)); area('ff7a20', 2200, 4, (-9, 4, -5), (-3, .5, 0)); area('9a3cff', 2600, 4, (9, 4, -5), (3, .5, 0)); area('ffd0a0', 500, 3, (0, 7, -5), (0, 0, 0))
    C = Vec((.3, -2.6, .75)); point('ffc870', 90, (.2, 1.0, 3.2), .3)
    a, b = tips[0]; flame(a+(b-a)*.12, b, .42, FIRE, 16, .8, 3)
    for i, (p, q) in enumerate(tips[1:]):
        if (q-p).length > 1.5: flame(p, q, .26, DARK, 10, .4, 9+i)
    hot = [emis('ffd070', 14), emis('ff8a20', 12), emis('fff4d0', 18)]; vio = [emis('c070ff', 12), emis('8a3cff', 12), emis('f0d8ff', 16)]
    shards(C, 90, (.5, 4.6), (.009, .026), hot, (4, 14), Vec((-.7, -.2, .3)), 1.); shards(C, 90, (.5, 4.6), (.009, .026), vio, (4, 14), Vec((.7, -.2, .3)), 1.)
    slash(B((-2.0, -.6, 1.2)), Vec((-1, .3, .35)), Vec((.62, -.05, .8)), 3.0, 5.2, 'fff2b0', 'ff8a1a', 'd02000', 5)
    slash(B((2.2, -.6, 1.2)), Vec((1, .3, .3)), Vec((-.7, -.05, .75)), 2.4, 4.4, 'f6e0ff', 'a040ff', '3a00a0', 5)
    for e in ((2.0, 4.6, .5), (-.6, 4.8, .2)): bolt(C, B(e), .03, vio[2], .3)
    focus, fstop = 9.6, .55
if name == 'tuna':
    sky([(0, 'bfeaff'), (.35, '8fdcff'), (.5, '3aa8ff'), (1, '1560e0')], .95, ('ffffff', 2.4, .5))
    if MAP: load_map('Snow', .55, math.radians(200), (0, -6.0, -42), near=22)
    area('fff4e0', 800, 4, (-4, 8, 9), (0, 0, 0)); area('ffffff', 220, 7, (2, -3, 12), (0, .5, 0)); area('ffb04a', 1500, 4, (-9, 5, -5), (-3, .5, 0)); area('40d0ff', 1900, 4, (9, 5, -5), (3, .5, 0))
    W = [emis('ffffff', 3), emis('9fe6ff', 4)]; C = B((2.6, 1.3, 1.6))
    ice = material('iceshard'); p = ice.node_tree.nodes['Principled BSDF'] if 'Principled BSDF' in ice.node_tree.nodes else None
    n = N(ice); p = n.new('ShaderNodeBsdfPrincipled'); p.inputs['Base Color'].default_value = srgb('a8ecff'); p.inputs['Roughness'].default_value = .05; p.inputs['Emission Color'].default_value = srgb('5cc8ff'); p.inputs['Emission Strength'].default_value = .5; n.link(p.outputs[0], n.out.inputs[0])
    shards(C, 60, (.9, 4.6), (.05, .17), [ice], (1.2, 2.6)); shards(C, 26, (2.5, 6.5), (.08, .2), [ice], (1, 2), Vec((-.2, -1.4, .2)), .8); shards(C, 70, (.8, 4.5), (.012, .035), W, (4, 14))
    focus, fstop = 10.8, .7
if name == 'run':
    sky([(0, '2a0a4a'), (.35, '8a1a9a'), (.5, '4a1080'), (.75, '1a0a4a'), (1, '08041a')], .6, ('e05ad0', 2.0, .54))
    if MAP: load_map('Village', .62, math.radians(200), (6, -5.6, -20), (.75, .65, 1.0))
    area('fff0e0', 460, 4, (-3, 4, 12), (-1.5, 0, 3)); area('ffe0ff', 160, 6, (3, -3, 11), (0, 0, 2)); area('ff5a20', 1500, 4, (-9, 2, -1), (-3, 0, 3)); area('b050ff', 1700, 4, (9, 5, -1), (3, 0, 1)); area('9a40ff', 9000, 7, (-10, 12, -16), (1, 4, -7)); area('ff3a80', 7000, 6, (13, 6, -14), (1, 4, -7)); area('b890ff', 1300, 6, (2, 12, 4), (1, 5, -7))
    a, b = tips[0]; flame(a+(b-a)*.1, b, .95, DARK, 7, .8, 4)
    vio = [emis('c070ff', 10), emis('8a3cff', 10), emis('ff70d0', 10)]; hot = [emis('ff9a30', 12), emis('ffd070', 12)]
    shards(B((1, 2, -5)), 90, (2, 9), (.03, .08), vio, (1, 3)); shards(B((0, -1, 2)), 90, (1.5, 7), (.012, .035), hot, (1, 5))
    for e, q in (((-7, 9, -12), (-6, -4, -10)), ((9.5, 9, -12), (8, -4, -9))): bolt(B(e), B(q), .06, emis('e0b8ff', 16), .3, 6, 4)
    for x, z, s in ((-7.5, -6, 1.1), (-5.2, -9, 1.3), (7.8, -5, 1.0)): flame(B((x-.8, -5.0, z)), B((x+.8, -5.0, z)), .9*s, FIRE, 9, 2.2, x)
    focus, fstop = 9.6, .5

# ---------- 카메라와 렌더 ----------
cd = bpy.data.cameras.new('c'); cam = bpy.data.objects.new('c', cd); COL.objects.link(cam); S.camera = cam; cam.location = B(info['cam']); cam.rotation_euler = (B(info['at'])-cam.location).to_track_quat('-Z', 'Y').to_euler()
cd.sensor_fit = 'VERTICAL'; cd.angle_y = math.radians(info['fov']); cd.dof.use_dof = True; cd.dof.focus_distance = focus; cd.dof.aperture_fstop = fstop*.12*6; cd.clip_end = 500
r = S.render; r.engine = 'CYCLES'; r.resolution_x, r.resolution_y = 1920, 1080; r.resolution_percentage = round(SCALE*100); c = S.cycles; c.samples = SAMPLES; c.use_denoising = True; c.denoiser = 'OPENIMAGEDENOISE'; c.max_bounces = 5; c.volume_bounces = 0; c.transparent_max_bounces = 24; c.sample_clamp_indirect = 4; c.adaptive_threshold = .03
for k, v in (('volume_step_rate', 2.), ('volume_max_steps', 128), ('volume_biased', True)):
    if hasattr(c, k): setattr(c, k, v)
S.view_settings.view_transform = 'Standard'; r.image_settings.file_format = 'OPEN_EXR'; r.image_settings.color_depth = '16'; r.filepath = f'//out/{name}.exr'
import os; r.filepath = os.path.abspath(f'out/{name}_beauty.exr'); bpy.ops.render.render(write_still=True)
# 캐릭터 가림판(흑백): 번호마다 다른 색으로 단색 렌더
for o in list(bpy.data.objects):
    if o.type in ('MESH', 'CURVE') and not o.pass_index: o.hide_render = True
S.world = None; cols = {1: (1, 0, 0, 1), 2: (0, 1, 0, 1), 3: (0, 0, 1, 1)}; ms = {}
for i, q in cols.items():
    m = material(f'id{i}'); n = N(m); e = n.new('ShaderNodeEmission'); e.inputs[0].default_value = q; n.link(e.outputs[0], n.out.inputs[0]); ms[i] = m
for o in bpy.data.objects:
    if o.type == 'MESH' and o.pass_index:
        if any(s.material and s.material.name.startswith('face') for s in o.material_slots): o.hide_render = True; continue
        for s in o.material_slots: s.link = 'OBJECT'; s.material = ms[o.pass_index]
c.samples = 16; c.use_denoising = False; r.filepath = os.path.abspath(f'out/{name}_mask.exr'); bpy.ops.render.render(write_still=True)
print('DONE', name)
