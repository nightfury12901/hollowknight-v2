"""What the Gate-Breaker wears and carries: the gates he has broken. Body file untouched; writes a gear GLB on the same
skeleton and repainted skins (war paint, scars, dirt, old blood) that gate_breaker.gd puts on him.
blender -b --python gate_breaker_gear.py -- <gate_breaker_v3.glb> <out folder>"""
import bpy, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, Quaternion
from mathutils.bvhtree import BVHTree
src, out = sys.argv[sys.argv.index("--") + 1:][:2]
random.seed(7); rng = np.random.default_rng(7)
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=src); sc = bpy.context.scene
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); body = next(o for o in bpy.data.objects if o.type == "MESH" and o.parent)
if arm.animation_data: arm.animation_data_clear()
arm.data.pose_position = "REST"; bpy.context.view_layer.update()
ev = body.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); MW = body.matrix_world
V = [MW @ v.co for v in ev.vertices]; F = [tuple(p.vertices) for p in ev.polygons]; bvh = BVHTree.FromPolygons(V, F)
GN = {g.index: g.name for g in body.vertex_groups}; W = [{GN[g.group]: g.weight for g in v.groups if g.weight > 0.01} for v in body.data.vertices]
def weights(p):
    _, _, fi, _ = bvh.find_nearest(p); f = F[fi]; w = {}; tot = 0
    for i in f:
        k = 1 / ((V[i] - p).length + 1e-3); tot += k
        for n, x in W[i].items(): w[n] = w.get(n, 0) + x * k
    return {n: x / tot for n, x in w.items()}

# --- Gear: every piece is (verts, faces, material, weights) in rest space ------------------------------------------
P = []      # (co list, faces, mat, [weights per vert])
def add(co, fs, mat, w=None): P.append((co, fs, mat, [w if w else weights(c) for c in co]))
def one(p): return weights(p)
def link(c, t, n, L, wd, r, mat, w):
    t = t.normalized(); n = (n - t * n.dot(t)).normalized(); s = t.cross(n); co = []; fs = []; A, B = 14, 6
    for i in range(A):
        a = 2 * math.pi * i / A; x, y = math.cos(a), math.sin(a); mid = t * (x * wd * .5 + math.copysign(L * .5 - wd * .5, x) * min(1, abs(x) * 3)) + s * y * wd * .5; o = (t * x + s * y).normalized()
        for j in range(B):
            b = 2 * math.pi * j / B; co.append(c + mid + o * math.cos(b) * r + n * math.sin(b) * r)
    for i in range(A):
        for j in range(B): fs.append((i * B + j, ((i + 1) % A) * B + j, ((i + 1) % A) * B + (j + 1) % B, i * B + (j + 1) % B))
    add(co, fs, mat, w)
def chain(pts, L=.115, wd=.075, r=.0135, mat="iron", w=None):
    d = [0]
    for a, b in zip(pts, pts[1:]): d.append(d[-1] + (b[0] - a[0]).length)
    st = L * .72; n = int(d[-1] / st)
    for k in range(n + 1):
        s = k * st; i = max(0, min(len(pts) - 2, next((q for q in range(len(d) - 1) if d[q + 1] >= s), len(pts) - 2))); u = (s - d[i]) / max(1e-6, d[i + 1] - d[i])
        p = pts[i][0].lerp(pts[i + 1][0], u); t = pts[i + 1][0] - pts[i][0]; nn = pts[i][1].lerp(pts[i + 1][1], u).normalized()
        q = Quaternion(t.normalized(), math.radians(38 if k % 2 else -38)); link(p + nn * (.022), t, q @ nn, L, wd, r, mat, w or one(p))
def onto(c, d, far=1.5):      # from outside, along -d, onto the body
    h = bvh.ray_cast(c + d * far, -d); return (h[0], h[1]) if h[0] else None
def tube(a, b, ra, rb, mat, w=None, n=8, bend=None, segs=5, sq=False):
    t = (b - a).normalized(); u = t.orthogonal().normalized(); s = t.cross(u); co = []; fs = []; n = 4 if sq else n
    for i in range(segs + 1):
        k = i / segs; c = a.lerp(b, k) + (bend * math.sin(k * math.pi) if bend else Vector()); r = ra + (rb - ra) * k
        for j in range(n): an = 2 * math.pi * (j + .5) / n; co.append(c + (u * math.cos(an) + s * math.sin(an)) * r)
    for i in range(segs):
        for j in range(n): fs.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    fs += [tuple(range(n))[::-1], tuple(range(segs * n, segs * n + n))]; add(co, fs, mat, w)
# the chain he dragged a gate down with: from the bare shoulder (his right, +x) round the ribs on the other side
c = Vector((0.03, .33, 0)); ring = []
for i in range(48):
    a = 2 * math.pi * i / 48; d = Vector((math.cos(a), math.sin(a), 0)); z = 2.62 + .33 * math.cos(a); h = onto(Vector((c.x, c.y, z)), d)
    if h and (h[0] - Vector((c.x, c.y, z))).length < .62: ring.append((h[0] + h[1] * .012, h[1]))
ring.append(ring[0]); chain(ring)
print("CHAIN", len(ring), [tuple(round(x, 2) for x in r[0]) for r in ring[::8]])
ch = {"chest": 1.0}
# torn portcullis on his back
by = min(p.y for p in V if 2.4 < p.z < 2.8 and abs(p.x) < .25) - .07
for i, x in enumerate((-.27, -.09, .09, .27)):
    top, bot = 3.12 + (.16, .30, .05, .24)[i], 2.12 + (.12, -.05, .16, .02)[i]
    tube(Vector((x, by - .015, bot)), Vector((x * 1.15, by - .05 - .04 * (i % 2), top)), .026, .024, "iron", ch, sq=True, bend=Vector((.03 * (-1) ** i, -.03, 0)))
    tube(Vector((x * 1.15, by - .05 - .04 * (i % 2), top)), Vector((x * 1.2, by - .06, top + .17)), .034, .002, "iron", ch, sq=True, segs=1)
for z, x0, x1 in ((2.38, -.36, .33), (2.66, -.33, .38), (2.93, -.40, .22)):
    tube(Vector((x0, by - .04, z)), Vector((x1, by - .045, z + .03)), .024, .024, "iron", ch, sq=True, bend=Vector((0, 0, .02)))
    for x in (-.27, -.09, .09, .27): tube(Vector((x, by - .05, z + .012)), Vector((x, by - .095, z + .012)), .024, .012, "bright", ch, segs=1)
for s in (-1, 1):      # held on by rope over the shoulders
    pts = []
    for k in range(9):
        a = math.pi * (1.42 - 1.0 * k / 8); d = Vector((0, math.cos(a) * -1, math.sin(a))).normalized() if False else None
# spikes hammered through the shoulder plate (his left)
for (x, y, z), L in zip(((-.42, .42, 3.05), (-.53, .33, 2.98), (-.50, .52, 2.96), (-.62, .42, 2.88)), (.26, .22, .20, .24)):
    d = (Vector((x, y, z)) - Vector((-.25, .42, 2.66))).normalized(); h = onto(Vector((-.25, .42, 2.66)), d)
    if h: tube(h[0] - d * .04, h[0] + d * L, .036, .003, "iron", one(h[0]), sq=True, segs=2); tube(h[0] - d * .01, h[0] + d * .025, .055, .045, "bright", one(h[0]), segs=1)
# teeth round his neck
nk = Vector((0, .42, 2.93)); tp = []
for i in range(13):
    a = math.radians(-78 + 156 * i / 12); d = Vector((math.sin(a), math.cos(a), 0)); h = onto(nk + Vector((0, 0, -.16 * math.cos(a) ** 2)), d, .7)
    if h: tp.append((h[0] + h[1] * .012, h[1])); L = .055 + .055 * math.cos(a); dn = (Vector((0, 0, -1)) + h[1] * .35).normalized(); tube(h[0] + h[1] * .015, h[0] + h[1] * .015 + dn * L, .016, .002, "bone", one(h[0]), segs=3, bend=h[1] * .01)
for a, b in zip(tp, tp[1:]): tube(a[0], b[0], .009, .009, "leather", None, segs=1, n=6)
# broken manacles on both forearms, a length of chain still on the right one
for q, sx in (("L", -1), ("R", 1)):
    b = arm.data.bones["upper_arm." + q]; a0, a1 = arm.matrix_world @ b.head_local, arm.matrix_world @ b.tail_local; m = a0.lerp(a1, .80); t = (a1 - a0).normalized(); u = t.orthogonal().normalized(); s = t.cross(u); co = []; fs = []; N = 28; w = {"upper_arm." + q: 1.0}
    prof = ((-.045, .012), (-.045, .030), (-.03, .036), (.03, .036), (.045, .030), (.045, .012))
    for i in range(N):
        an = 2 * math.pi * i / N; d = u * math.cos(an) + s * math.sin(an); h = bvh.ray_cast(m + d * .5, -d); r = min(.26, max(.12, (h[0] - m).length if h[0] else .16))
        co += [m + d * (r + e) + t * z for z, e in prof]
    k = len(prof)
    for i in range(N):
        for j in range(k): fs.append((i * k + j, i * k + (j + 1) % k, ((i + 1) % N) * k + (j + 1) % k, ((i + 1) % N) * k + j))
    add(co, fs, "iron", w)
# keys of the gates, and short chains, from the belt
for x, L in ((.33, .30), (.24, .22), (-.31, .34)):
    h = onto(Vector((0, .1, 2.18)), Vector((x, .36, 0)).normalized())
    if h:
        p = h[0] + h[1] * .03; w = {"hips": 1.0}; chain([(p, h[1]), (p - Vector((0, 0, L)), h[1])], .075, .05, .009, "bright", w); e = p - Vector((0, 0, L + .05))
        tube(e, e - Vector((0, 0, .17)), .014, .012, "bright", w, segs=1); tube(e - Vector((0, 0, .12)), e - Vector((0, 0, .12)) + h[1].cross(Vector((0, 0, 1))) * .06, .012, .012, "bright", w, segs=1, sq=True); tube(e - Vector((0, 0, .16)), e - Vector((0, 0, .16)) + h[1].cross(Vector((0, 0, 1))) * .075, .012, .012, "bright", w, segs=1, sq=True)
MATS = {"iron": ((.085, .062, .05, 1), .62, .75), "bright": ((.30, .27, .24, 1), .42, .9), "bone": ((.62, .53, .38, 1), .55, 0), "leather": ((.06, .035, .02, 1), .8, 0)}
co, fs, mi, ws = [], [], [], []; names = list(MATS)
for c_, f_, m_, w_ in P: b0 = len(co); co += c_; fs += [tuple(i + b0 for i in f) for f in f_]; mi += [names.index(m_)] * len(f_); ws += w_
me = bpy.data.meshes.new("gear"); me.from_pydata([arm.matrix_world.inverted() @ c for c in co], [], fs); me.polygons.foreach_set("material_index", mi); me.polygons.foreach_set("use_smooth", [True] * len(fs))
for n, (col, ro, mt) in MATS.items():
    m = bpy.data.materials.new("gear_" + n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]; b.inputs["Base Color"].default_value = col; b.inputs["Roughness"].default_value = ro; b.inputs["Metallic"].default_value = mt; me.materials.append(m)
import bmesh
bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
uv = me.uv_layers.new(name="UVMap")
for p in me.polygons:
    for li in p.loop_indices: v = me.vertices[me.loops[li].vertex_index].co; uv.data[li].uv = (v.x * 2 + v.y, v.z * 2)
ob = bpy.data.objects.new("gear", me); sc.collection.objects.link(ob); ob.parent = arm
for n in {n for w in ws for n in w}: ob.vertex_groups.new(name=n)
for i, w in enumerate(ws):
    for n, x in w.items(): ob.vertex_groups[n].add([i], x, "REPLACE")
ob.modifiers.new("a", "ARMATURE").object = arm; ob.modifiers.new("e", "EDGE_SPLIT").split_angle = math.radians(40)
print("GEAR", len(co), "verts", len(fs), "faces")

# --- Skin: where each texel lies on him, then paint by hand ----------------------------------------------------------
sc.render.engine = "CYCLES"; sc.cycles.samples = 1; sc.cycles.device = "CPU"; N = 2048
for o in bpy.data.objects: o.select_set(o is body)
bpy.context.view_layer.objects.active = body; imgs = []; old = []
for i, m in enumerate(body.data.materials):
    nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); l = b.inputs["Base Color"].links[0].from_node
    while l.type != "TEX_IMAGE": l = next(k.links[0].from_node for k in l.inputs if k.links)
    im = l.image.copy(); im.scale(N, N); a = np.empty(N * N * 4, np.float32); im.pixels.foreach_get(a); old.append(a.reshape(N, N, 4))
    t = bpy.data.images.new("pos%d" % i, N, N, float_buffer=True, alpha=True); t.colorspace_settings.name = "Non-Color"; n = nt.nodes.new("ShaderNodeTexImage"); n.image = t; nt.nodes.active = n; imgs.append(t)
sc.render.bake.margin = 6; sc.render.bake.use_clear = True; bpy.ops.object.bake(type="POSITION")
def ns(p, f, s):      # value noise in the body's own space
    q = p * f + s; i = np.floor(q); u = q - i; u = u * u * (3 - 2 * u); r = 0
    for dx in (0, 1):
        for dy in (0, 1):
            for dz in (0, 1):
                h = np.sin((i[..., 0] + dx) * 127.1 + (i[..., 1] + dy) * 311.7 + (i[..., 2] + dz) * 74.7) * 43758.5453; h -= np.floor(h)
                r = r + h * (u[..., 0] if dx else 1 - u[..., 0]) * (u[..., 1] if dy else 1 - u[..., 1]) * (u[..., 2] if dz else 1 - u[..., 2])
    return r
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
band = lambda x, c, w, e: 1 - ss(w - e, w + e, np.abs(x - c))
SC = []
for _ in range(34):
    v = rng.integers(len(V)); p = V[v]
    if p.z > 2.35 and abs(p.y - .3) < .6: d = Vector(rng.normal(size=3)).normalized(); d.z *= .6; SC.append((np.array(p), np.array(p + d * float(rng.uniform(.10, .30))), float(rng.uniform(.005, .011))))
for k in range(5): SC.append((np.array((-.28 + .05 * k, by + .07, 2.72 - .03 * k)), np.array((.22 + .05 * k, by + .07, 2.45 - .02 * k)), .010))      # the lash
SC += [(np.array((.13, .72, 3.33)), np.array((.05, .74, 3.02)), .009)]      # across the eye
for i, t in enumerate(imgs):
    a = np.empty(N * N * 4, np.float32); t.pixels.foreach_get(a); p = a.reshape(N, N, 4)[..., :3].astype(np.float64); C = old[i][..., :3].copy(); x, y, z = p[..., 0], p[..., 1], p[..., 2]
    has = np.abs(p).sum(-1) > 1e-4; L = C.mean(-1); n1, n2, n3 = ns(p, 9, 3.1), ns(p, 38, 17.0), ns(p, 120, 5.0); rag = .55 * n2 + .45 * n3
    red_ = C[..., 0] - C[..., 2]; skin = ss(.17, .25, L) * ss(.03, .07, red_) * np.maximum(ss(2.40, 2.46, z), ss(.36, .42, np.abs(x)) * ss(2.26, 2.32, z)) * has
    if i == 0: print("SKIN", float(skin.mean()), [float(v) for v in np.percentile(p[has], [1, 50, 99], axis=0).ravel()])
    def lay(c, m): C[:] = C * (1 - m[..., None]) + np.array(c) * m[..., None]
    C *= (1 + .28 * (n1 - .5) * skin + .22 * (n3 - .5) * skin)[..., None]; lay((.36, .13, .11), .30 * skin * ss(.55, .8, ns(p, 5, 40.0)))
    lift = 1 + .22 * skin; C *= lift[..., None]
    for A, B, w in SC:
        d = B - A; u = np.clip(((p - A) @ d) / (d @ d), 0, 1); q = np.linalg.norm(p - A - u[..., None] * d, axis=-1) + .006 * (n2 - .5); tp_ = .4 + .6 * np.sin(np.pi * np.clip(u, .02, .98))
        lay((.33, .12, .10), .75 * skin * (1 - ss(w * 1.2, w * 2.8, q)) * tp_); lay((.78, .60, .52), .9 * skin * (1 - ss(w * .4, w * .9, q)) * tp_)
    front = ss(.50, .58, y); dry = ss(.30, .52, rag + .12)
    # ash over the lower face, soot round the eyes, three red fingers back over the skull
    lay((.74, .71, .64), .80 * skin * dry * front * ss(2.94, 2.99, z) * (1 - ss(3.14, 3.17, z)))
    lay((.035, .03, .03), .93 * skin * ss(.2, .4, rag + .15) * front * band(z + .015 * (n1 - .5), 3.20, .045, .012))
    for s in (-1, 1): lay((.035, .03, .03), .9 * skin * front * band(x + .01 * (n2 - .5), .085 * s, .017, .005) * ss(3.02, 3.06, z) * (1 - ss(3.19, 3.2, z)))
    for s in (-.07, 0, .07): lay((.27, .022, .018), .88 * skin * dry * band(x + .012 * (n1 - .5), s, .020, .006) * ss(3.25, 3.27, z))
    # a gate, struck through, on the bare side of his chest
    cx = ss(.40, .48, y) * ss(2.42, 2.45, z) * (1 - ss(2.80, 2.83, z)); wob = .02 * (n1 - .5)
    for s in (.04, .13, .22, .31): lay((.62, .58, .51), .86 * skin * dry * cx * band(x + wob, s, .017, .005))
    for s in (2.52, 2.70): lay((.62, .58, .51), .86 * skin * dry * cx * band(z + wob, s, .017, .005) * ss(-.02, .0, x) * (1 - ss(.35, .37, x)))
    lay((.29, .02, .015), .92 * skin * dry * cx * band((z - 2.62) - 1.0 * (x - .17) + wob, 0, .034, .008) * ss(-.04, -.01, x) * (1 - ss(.38, .41, x)))
    for s in (2.42, 2.50, 2.58): lay((.29, .02, .015), .85 * skin * dry * ss(.37, .41, np.abs(x)) * band(z + wob, s, .020, .006))      # one ring for each wall
    # dirt from the ground up, old blood on the fur and the hands
    lay((.10, .075, .05), has * .62 * ss(.35, .75, n1 * .6 + rag * .4 + .35 * (1 - ss(0., 1.4, z))) * (1 - ss(.8, 2.3, z) * .7))
    lay((.16, .012, .01), has * .85 * ss(.60, .70, .6 * n1 + .4 * rag + .10 * ss(1.0, 1.4, z) * (1 - ss(1.9, 2.2, z))) * ss(1.0, 1.15, z) * (1 - ss(2.25, 2.35, z)))
    C = np.clip(C, 0, 1); im = bpy.data.images.new("paint%d" % i, N, N, alpha=False); im.pixels.foreach_set(np.dstack([C, np.ones((N, N))]).astype(np.float32).ravel()); im.filepath_raw = os.path.join(out, "gate_breaker_paint_%d.png" % i); im.file_format = "PNG"; im.save()
arm.data.pose_position = "POSE"
for o in list(bpy.data.objects):
    if o not in (arm, ob): bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=os.path.join(out, "gate_breaker_gear.glb"), export_format="GLB", export_animations=False, export_apply=False, export_def_bones=False, export_rest_position_armature=True)
print("WROTE")
