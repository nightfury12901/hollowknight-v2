"""The Fallen Giant over the Sanctuary: a colossus gone to stone, lying along the south ridge with a sword through his chest.
An anatomical body (MakeHuman, CC0) is laid down and posed, joined to the mountain he fell on, broken up as rock, and lit once
(shade and sun are kept in the vertex colours, because the game's shadows do not reach so far).
  blender -b --factory-startup --python build_giant.py -- [preview dir]
Metres. The viewer stands at +y and looks towards -y; his head is to the viewer's right."""
import bpy, sys, os, math
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE + "/people")
import human as H
ROOT = os.path.abspath(HERE + "/../.."); OUT = ROOT + "/assets/environments/giant/"
QUICK = "--quick" in sys.argv
SUN = np.array([-.70, .42, .56]); SUN /= np.linalg.norm(SUN)          # the light he is painted in: low, from the viewer's right and a little before him
unit = lambda v: np.asarray(v, float) / max(1e-9, np.linalg.norm(v))
def between(a, b): return np.array(Vector(unit(a)).rotation_difference(Vector(unit(b))).to_matrix())
def about(ax, deg): return np.array(Matrix.Rotation(math.radians(deg), 3, Vector(unit(ax))))
bpy.ops.wm.read_factory_settings(use_empty=True)

# ---------------------------------------------------------------- noise, for whole arrays at once
def _h(i): i = i.astype(np.int64); n = (i[..., 0] * 374761393 + i[..., 1] * 668265263 + i[..., 2] * 2147483647) & 0xffffffff; n = ((n ^ (n >> 13)) * 1274126177) & 0xffffffff; return ((n ^ (n >> 16)) & 0xffff) / 65535.
def vn(p):
    i = np.floor(p); f = p - i; f = f * f * (3 - 2 * f); r = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                w = (f[..., 0] if a else 1 - f[..., 0]) * (f[..., 1] if b else 1 - f[..., 1]) * (f[..., 2] if c else 1 - f[..., 2]); r = r + w * _h(i + np.array([a, b, c]))
    return r
def fbm(p, o=4):
    s, a = 0, .5
    for _ in range(o): s = s + a * vn(p); p = p * 2.03 + 11.3; a *= .5
    return s
def ridge(p, o=4):
    s, a = 0, .5
    for _ in range(o): s = s + a * (1 - np.abs(vn(p) * 2 - 1)); p = p * 2.07 + 7.7; a *= .5
    return s

# ---------------------------------------------------------------- the man
M = "macrodetails/"; mac = {M + "caucasian-male-young": .65, M + "caucasian-male-old": .35, M + "universal-male-young-maxmuscle-averageweight": .65, M + "universal-male-old-maxmuscle-averageweight": .35, M + "proportions/male-young-averagemuscle-averageweight-idealproportions": .5}
h = H.Human(mac, {"chin/chin-prominent-incr": .8} if os.path.exists(H.D + "/targets/chin/chin-prominent-incr.target.gz") else {})
co = h.co(); names, W = h.weight_table(); body = set(h.groups["body"].tolist())
J = {}
def at(d):
    s = d.get("strategy")
    return co[h.groups[d["cube_name"]]].mean(0) if s == "CUBE" else co[d["vertex_index"]] if s == "VERTEX" else co[d["vertex_indices"]].mean(0) if s == "MEAN" else np.array(d["default_position"])
for n, b in h.rig.items(): J[n] = (np.array(at(b["head"])), np.array(at(b["tail"])), b["parent"] or None)
order = []
while len(order) < len(J): order += [n for n in J if n not in order and (J[n][2] is None or J[n][2] in order)]
CH = {"pelvis": "spine_01", "spine_01": "spine_02", "spine_02": "spine_03", "spine_03": "neck_01", "neck_01": "head"}
for q in "lr": CH.update({f"clavicle_{q}": f"upperarm_{q}", f"upperarm_{q}": f"lowerarm_{q}", f"lowerarm_{q}": f"hand_{q}", f"hand_{q}": f"middle_01_{q}", f"thigh_{q}": f"calf_{q}", f"calf_{q}": f"foot_{q}", f"foot_{q}": f"ball_{q}"})
def rdir(n): return (J[CH[n]][0] if n in CH else J[n][1]) - J[n][0]
def lie(lift, roll):
    """How a man on his back stands in the world: head to -x, face up, `lift` raised, rolled towards the viewer."""
    a = math.radians(lift); ax = np.array([-math.cos(a), 0, math.sin(a)]); f = about(ax, -roll) @ np.array([math.sin(a), 0, math.cos(a)]); y = -f; return np.stack([np.cross(y, ax), y, ax], 1)
BASE = {"pelvis": lie(6, 10), "spine_01": lie(18, 16), "spine_02": lie(30, 18), "spine_03": lie(24, 20), "neck_01": lie(-4, 28), "head": lie(-26, 34)}
AIM = {"thigh_l": (.52, .22, .82), "calf_l": (.42, .10, -.90), "foot_l": (.92, .2, -.32), "thigh_r": (.86, -.30, .42), "calf_r": (.80, -.05, -.60), "foot_r": (.85, -.1, .5),
       "upperarm_l": (-.50, .84, -.02), "lowerarm_l": (-.30, .62, -.72), "hand_l": (-.05, .30, -.95)}
S = 192.0; K_ = S / 137.
def pose(aim, curl):
    R, P = {}, {}
    for n in order:
        p = J[n][2]; r = R[p] if p else np.eye(3); P[n] = P[p] + r @ (J[n][0] - J[p][0]) if p else J[n][0].copy()
        if n in BASE: r = BASE[n]
        if aim.get(n) is not None: r = between(r @ rdir(n), aim[n]) @ r
        for f, c in curl.items():
            if n.startswith(f) and n.endswith(c[2]): r = about(c[0], c[1]) @ r
        R[n] = r
    return R, P
R, P = pose(AIM, {})
wound = P["spine_03"] + R["spine_03"] @ np.array([.0, -.13, .10])       # the breastbone
blade_ax = unit((-.20, .06, 1.))                                        # up the blade, to the hilt
grip = wound + blade_ax * .235
sh = P["upperarm_r"]; L1 = np.linalg.norm(rdir("upperarm_r")); L2 = np.linalg.norm(rdir("lowerarm_r")); palm = np.linalg.norm(rdir("hand_r")) * .92
tgt = grip + unit((.35, -.90, .0)) * palm; d = tgt - sh; D = min(np.linalg.norm(d), (L1 + L2) * .985); u = unit(d); c = (L1 ** 2 + D ** 2 - L2 ** 2) / (2 * L1 * D); el = np.array((.25, -.85, .55)); el = unit(el - u * (el @ u))
elbow = sh + u * L1 * c + el * L1 * math.sqrt(max(0, 1 - c * c)); AIM.update(upperarm_r=elbow - sh, lowerarm_r=sh + u * D - elbow, hand_r=grip - (sh + u * D))
cu = {f"{f}_0{i}": (blade_ax, a, "_r") for f in ("index", "middle", "ring", "pinky") for i, a in ((1, 46), (2, 58), (3, 40))}
cu.update({f"thumb_0{i}": (blade_ax, -24, "_r") for i in (2, 3)})
R, P = pose(AIM, cu)
Q = np.zeros_like(co)
for j, n in enumerate(names): Q += W[:, j:j + 1] * ((co - J[n][0]) @ R[n].T + P[n])
print("GI arm reach", np.linalg.norm(d) / (L1 + L2), "wound", wound)
faces = [f for f in h.faces if all(i in body for i in f)]
O = wound.copy(); W2 = lambda p: (np.asarray(p) - O) * S          # the wound is the origin
man, used = H.mesh("man", W2(Q), faces)
_n = np.empty(len(man.data.vertices) * 3); man.data.vertices.foreach_get("normal", _n); _w = {n: W[used, j] for j, n in enumerate(names)}      # a heavier man than any man
_fat = sum(_w[n] * k for n, k in {"spine_01": 5.5, "spine_02": 7.5, "spine_03": 8.5, "pelvis": 6, "neck_01": 4.5, "head": 1.2, "thigh_l": 6.5, "thigh_r": 6.5, "calf_l": 5, "calf_r": 5, "foot_l": 3.5, "foot_r": 3.5, "clavicle_l": 7, "clavicle_r": 7, "upperarm_l": 6, "upperarm_r": 6, "lowerarm_l": 4.6, "lowerarm_r": 4.6, "hand_l": 2, "hand_r": 2}.items())
man.data.vertices.foreach_set("co", (W2(Q)[used] + _n.reshape(-1, 3) * .62 * K_ * _fat[:, None]).ravel()); man.data.update()

def look(d, tag):
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; w = bpy.data.worlds.get("w") or bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.10, .13, .2, 1); l = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); l.data.energy = 2.6; sc.collection.objects.link(l); l.rotation_euler = Vector((-.8, .35, .5)).to_track_quat("Z", "Y").to_euler()
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.clip_end = 3000; sc.render.resolution_x = 1100; sc.render.resolution_y = 700; sc.view_settings.view_transform = "Standard"
    for i, (p, q, f) in enumerate([((0, 470, -110), (-10, 0, 40), 30), ((-60, 330, 20), (-20, 0, 10), 30), ((220, 260, 160), (0, 0, 0), 30), ((-95, 170, 30), (-70, 0, 10), 28)]):
        cam.location = p; cam.data.lens = f; cam.rotation_euler = (Vector(q) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); sc.render.filepath = f"{d}/{tag}_{i}.png"; bpy.ops.render.render(write_still=True)
if "--man" in sys.argv: look(sys.argv[-1], "gi"); sys.exit()
# ---------------------------------------------------------------- hair, beard and a broken circlet of rock, so the head reads
def blob(name, c, r, n=3):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=n, radius=1); o = bpy.context.object; o.name = name; X = np.array([v.co for v in o.data.vertices]); X = X * r + c; o.data.vertices.foreach_set("co", X.ravel()); return o
hd = P["head"]; hx = lambda v: W2(hd + R["head"] @ np.array(v)); parts = [man]
for i, (v, r) in enumerate([((0, .045, .13), 11.2), ((0, .075, .07), 10.5), ((.0, .085, .0), 8.5), ((0, -.088, -.005), 4.2), ((0, -.104, -.04), 4.4), ((.006, -.116, -.08), 3.8), ((-.004, -.124, -.118), 2.8)]): parts.append(blob(f"hair{i}", hx(v), r * K_))
pv = lambda v: W2(P["pelvis"] + R["pelvis"] @ np.array(v))
for i, (v, r) in enumerate([((x, y, z), 9.0) for x in (-.15, -.08, 0, .08, .15) for y, z in ((-.085, .02), (-.075, -.05), (.03, -.02))]): parts.append(blob(f"cloth{i}", pv(v), r * K_))
# ---------------------------------------------------------------- the mountain he lies on
low = W2(Q[sorted(body)]); nx, ny = 230, 120; xs = np.linspace(-420, 420, nx); ys = np.linspace(-230, 190, ny); gx, gy = np.meshgrid(xs, ys, indexing="ij")
bed = np.interp(gx, [-420, -260, -150, -60, 40, 130, 230, 420], [-200, -168, -112, -52, -40, -56, -92, -180])
pt = np.stack([gx, gy, gx * 0], -1); g = bed - 62 * np.clip((gy - 22) / 78, 0, 2.2) ** 1.1 - 34 * np.clip((-gy - 40) / 120, 0, 2) + (18 + 50 * np.clip(np.abs(gx + 10) / 150 - .6, 0, 1)) * (ridge(pt / 95. + 3.1, 4) - .55) + 12 * (ridge(pt / 34. + 9.1, 3) - .5)
v = np.stack([gx, gy, g], -1).reshape(-1, 3); vb = v.copy(); vb[:, 2] = -330; idx = lambda i, j: i * ny + j; F = []; n0 = len(v)
for i in range(nx - 1):
    for j in range(ny - 1): a, b, c_, d_ = idx(i, j), idx(i + 1, j), idx(i + 1, j + 1), idx(i, j + 1); F += [(a, b, c_, d_), (n0 + a, n0 + d_, n0 + c_, n0 + b)]
rim = [idx(i, 0) for i in range(nx)] + [idx(nx - 1, j) for j in range(1, ny)] + [idx(i, ny - 1) for i in range(nx - 2, -1, -1)] + [idx(0, j) for j in range(ny - 2, 0, -1)]
for a, b in zip(rim, rim[1:] + rim[:1]): F.append((b, a, n0 + a, n0 + b))
me = bpy.data.meshes.new("hill"); me.from_pydata(np.concatenate([v, vb]).tolist(), [], F); hill = bpy.data.objects.new("hill", me); bpy.context.collection.objects.link(hill); parts.append(hill)

def only(*o):
    bpy.ops.object.select_all(action="DESELECT")
    for x in o: x.select_set(True)
    bpy.context.view_layer.objects.active = o[0]
def mod(o, t, **k):
    m = o.modifiers.new("m", t)
    for a, b in k.items(): setattr(m, a, b)
    only(o); bpy.ops.object.modifier_apply(modifier="m")
def pts(o): X = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("co", X); return X.reshape(-1, 3)
def nor(o): X = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get("normal", X); return X.reshape(-1, 3)
def put(o, X): o.data.vertices.foreach_set("co", X.astype(np.float32).ravel()); o.data.update()
only(*parts); bpy.ops.object.join(); G = bpy.context.object; G.name = "giant"
mod(G, "REMESH", mode="VOXEL", voxel_size=1.5); print("GI voxels", len(G.data.vertices))
mod(G, "SMOOTH", factor=.5, iterations=2)
X = pts(G); bv = BVHTree.FromPolygons([tuple(p) for p in W2(Q)], faces); near = np.array([(bv.find_nearest(Vector(p))[3] or 99) for p in X]); flesh = np.clip(1 - near / 11, 0, 1); head = np.clip(1.25 - np.linalg.norm(X - hx((0, -.02, .06)), axis=1) / 33, 0, 1)
N = nor(G); amp = (1 - .80 * head) * (1 - .74 * flesh)
X = X + N * (amp * ((ridge(X * [1, 1, .30] / 52., 4) - .52) * 30 * (1 - flesh) + (ridge(X / 46., 3) - .52) * 9 + (ridge(X * [1, 1, .5] / 17. + 4, 3) - .5) * 4.5))[:, None]; put(G, X); N = nor(G)
step = X[:, 2] / 7.5 + fbm(X / 60.) * 5; fr = step - np.floor(step)                                   # beds of rock, worn back between
X = X + N * ((1 - .75 * head) * (np.where(fr > .82, -1.3, .3) * (1 - flesh) + (ridge(X / 7.5 + 2, 2) - .5) * 1.7))[:, None]
crack = np.clip(.055 - np.abs(fbm(X / 30. + 40, 3) - .5), 0, 1) / .055; X -= N * (crack * 2.6 * (1 - .5 * head))[:, None]; put(G, X)
cut = X[:, 2] < -240
import bmesh
bm = bmesh.new(); bm.from_mesh(G.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v, c in zip(bm.verts, cut) if c], context="VERTS"); bm.to_mesh(G.data); bm.free()
nt = sum(len(p.vertices) - 2 for p in G.data.polygons); mod(G, "DECIMATE", ratio=min(1, 150000 / nt)); print("GI giant tris", len(G.data.polygons), "from", nt)

# ---------------------------------------------------------------- the sword. Length along +z from the wound
def grid(rings, close=True):
    n = len(rings[0]); v = [p for r in rings for p in r]; f = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(rings) - 1) for j in range(n)]
    f += [tuple(range(n))[::-1], tuple(range((len(rings) - 1) * n, len(rings) * n))]; return v, f
def add(name, vf): me = bpy.data.meshes.new(name); me.from_pydata([tuple(map(float, p)) for p in vf[0]], [], vf[1]); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); return o
def blade(z):       # broad, hollow down the middle, thick at the shoulders
    w = np.interp(z, [-70, -20, 60, 96], [10, 13.5, 15.5, 17]); t = 3.4; return [(x * w, y * t, z) for x, y in [(-1, 0), (-.82, .42), (-.36, .92), (-.26, .38), (0, .30), (.26, .38), (.36, .92), (.82, .42), (1, 0), (.82, -.42), (.36, -.92), (.26, -.38), (0, -.30), (-.26, -.38), (-.36, -.92), (-.82, -.42)]]
def tube(path, rx, ry, n=20, tw=0.):
    path = np.array(path, float); T = np.gradient(path, axis=0); out = []
    for i, (p, t) in enumerate(zip(path, T)):
        t = unit(t); a = unit(np.cross(t, (0, 1, 0)) if abs(t[1]) < .9 else np.cross(t, (1, 0, 0))); b = np.cross(t, a); out.append([p + a * rx[i] * math.cos(q + tw * i) * (1 + .05 * math.cos(6 * q)) + b * ry[i] * math.sin(q + tw * i) for q in np.linspace(0, 2 * math.pi, n, endpoint=False)])
    return grid(out)
sw = [add("blade", grid([blade(z) for z in np.linspace(-70, 96, 60)]))]
t = np.linspace(-1, 1, 61); gp = np.stack([t * 47, t * 0, 104 + 13 * np.abs(t) ** 2.2 - 9 * np.exp(-(t / .2) ** 2)], 1); r = 5.2 + 4.2 * np.exp(-(t / .22) ** 2) + 4.6 * np.exp(-((np.abs(t) - .95) / .07) ** 2); sw.append(add("guard", tube(gp, r * 1.05, r * .92)))
lt = np.linspace(0, 1, 30); sw.append(add("langet", tube(np.stack([lt * 0, lt * 0, 76 + lt * 30], 1), 5 + 12 * lt ** 1.4, 4 + 4 * lt)))         # the hilt reaches down over the blade
k = np.linspace(0, 1, 70); sw.append(add("hold", tube(np.stack([k * 0, k * 0, 108 + k * 58], 1), 5.6 + .7 * np.sin(k * 62) - .9 * np.abs(k - .5), 5.0 + .7 * np.sin(k * 62), 24)))
a = np.linspace(0, math.pi, 24); sw.append(add("pommel", tube(np.stack([a * 0, a * 0, 173 - 10 * np.cos(a)], 1), 10.5 * np.sin(a) + .4, 9 * np.sin(a) + .4)))
only(*sw); bpy.ops.object.join(); K = bpy.context.object; K.name = "sword"; mod(K, "REMESH", mode="VOXEL", voxel_size=.62); X = pts(K); N = nor(K); hilt = np.clip((X[:, 2] - 72) / 10, 0, 1)
swirl = np.sin(X[:, 2] * .62 + np.arctan2(X[:, 1], X[:, 0]) * 3 + fbm(X / 14.) * 7); X = X + N * (hilt * .75 * swirl * (X[:, 2] < 122) + (fbm(X / 5., 3) - .5) * .9 - np.clip(.05 - np.abs(fbm(X / 22. + 5, 3) - .5), 0, 1) * 14 * (.4 + hilt))[:, None]
edge = np.abs(X[:, 0]) > np.interp(X[:, 2], [-70, -20, 60, 96], [10, 13.5, 15.5, 17]) * .82; X[:, 0] -= np.sign(X[:, 0]) * edge * (X[:, 2] < 74) * np.clip(fbm(X * [0, 0, 1] / 6., 3) - .55, 0, 1) * 16          # notched
turn = 1.06 * between((0, 0, 1), blade_ax) @ about((0, 0, 1), 14); X = (X * [1.27, 1.27, 1.06]) @ turn.T; put(K, X)
nt = sum(len(p.vertices) - 2 for p in K.data.polygons); mod(K, "DECIMATE", ratio=min(1, 34000 / nt)); print("GI sword tris", len(K.data.polygons))

# ---------------------------------------------------------------- shade and sun, once
def tri(o): o.data.calc_loop_triangles(); return [tuple(p) for p in pts(o)], [tuple(t.vertices) for t in o.data.loop_triangles]
A, B = tri(G), tri(K); al = BVHTree.FromPolygons(A[0] + B[0], A[1] + [tuple(i + len(A[0]) for i in t) for t in B[1]])
rng = np.random.default_rng(3); dirs = rng.normal(size=(12, 3)); dirs /= np.linalg.norm(dirs, axis=1)[:, None]
for o, isgiant in ((G, 1), (K, 0)):
    for p in o.data.polygons: p.use_smooth = True
    X, N = pts(o), nor(o); ao = np.zeros(len(X)); sun = np.zeros(len(X)); s = Vector(SUN)
    for i, (p, n) in enumerate(zip(X, N) if not QUICK else ()):
        q = Vector(p + n * 1.2); c = 0
        for d in dirs:
            if d @ n < 0: d = -d
            hit = al.ray_cast(q, Vector(d), 70)[3]; c += 1 if hit is None else (hit / 70) ** 1.5
        ao[i] = c / len(dirs); sun[i] = 0 if N[i] @ SUN < -.15 or al.ray_cast(q, s)[0] is not None else 1
    # the sun's edge is soft at this distance
    E = np.empty(len(o.data.edges) * 2, np.int64); o.data.edges.foreach_get("vertices", E); E = E.reshape(-1, 2); dg = np.maximum(np.bincount(E.ravel(), minlength=len(X)), 1)
    for _ in range(3): t = np.zeros(len(X)); np.add.at(t, E[:, 0], sun[E[:, 1]]); np.add.at(t, E[:, 1], sun[E[:, 0]]); sun = .5 * sun + .5 * t / dg
    at_ = o.data.color_attributes.new("Color", "FLOAT_COLOR", "POINT"); kind = np.clip((ridge(X / 24. + 60, 3) - .45) * 3, 0, 1); at_.data.foreach_set("color", np.stack([ao, sun, kind, np.ones(len(X))], 1).astype(np.float32).ravel()); m = bpy.data.materials.new("giant_rock" if isgiant else "giant_sword"); o.data.materials.clear(); o.data.materials.append(m); o.data.color_attributes.active_color = at_; print("GI ao", ao.mean(), "sun", sun.mean())
bpy.ops.wm.save_as_mainfile(filepath=OUT + "giant.blend")
only(G, K); bpy.ops.export_scene.gltf(filepath=OUT + "giant.glb", export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_animations=False); print("GI DONE")
if "--" in sys.argv and len(sys.argv) > sys.argv.index("--") + 1:
    look(sys.argv[-1], "gi")
