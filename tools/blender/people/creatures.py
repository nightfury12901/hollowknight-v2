"""The beasts, golems and stone champions, sculpted onto the skeletons and clips they already fight with.
blender -b --factory-startup --python tools/blender/people/creatures.py -- <name> <texture size> <out dir> [look]"""
import sys, os, time, math, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from sculpt import *
from mathutils import Vector
import surfaces, bake as BK
import bestiary
A_ = sys.argv[sys.argv.index("--") + 1:]; NAME, TEX, OUT = A_[0], int(A_[1]), os.path.abspath(A_[2]); LOOK = "look" in A_[3:]; os.makedirs(OUT, exist_ok=True); T0 = time.time(); SP = bestiary.ALL[NAME]; ROOT = os.path.normpath(os.path.join(HERE, "../../.."))
def say(*a): print("CR", *a, "%.0fs" % (time.time() - T0), flush=True)

arm = None; bones = {}
if SP.get("rig"):
    bpy.ops.import_scene.gltf(filepath=f"{ROOT}/{SP['rig']}"); arm = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    grip = None
    for o in list(bpy.data.objects):
        if o.type != "MESH": continue
        if "hand_r" in o.vertex_groups:      # where the old weapon ran, end to end
            gi = o.vertex_groups["hand_r"].index; w0 = np.array(arm.matrix_world @ arm.data.bones["hand_r"].head_local); P = np.array([o.matrix_world @ v.co for v in o.data.vertices if any(g.group == gi and g.weight > .98 for g in v.groups)])
            if len(P): D = P - P.mean(0); ax = np.linalg.svd(D, full_matrices=False)[2][0]; x = D @ ax; m = P.mean(0) - ax * x.mean(); grip = (P[x.argmin()], P[x.argmax()])
        bpy.data.objects.remove(o)
    bones = {b.name: (np.array(arm.matrix_world @ b.head_local), np.array(arm.matrix_world @ b.tail_local)) for b in arm.data.bones}
elif SP.get("skeleton"):      # a skeleton of its own: {name: (head, tail, parent)}
    arm = bpy.data.objects.new("Armature", bpy.data.armatures.new("Armature")); bpy.context.collection.objects.link(arm); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT"); bones = {n: (np.array(v[0]), np.array(v[1])) for n, v in SP["skeleton"].items()}
    for n, (a, b, p) in SP["skeleton"].items():
        e = arm.data.edit_bones.new(n); e.head, e.tail = a.tolist(), b.tolist()
        if p: e.parent = arm.data.edit_bones[p]
    bpy.ops.object.mode_set(mode="OBJECT")
else: bones = SP["bones"]
s = Sculpt(bones, SP.get("seed", 5)); s.grip = grip if SP.get("rig") else None; s.v2 = NAME.endswith("_v2"); s.blend = SP.get("blend", .035 * max(1, SP["h"] / 2)); SP["make"](s); H = SP["cell"]; V, Q = s.solid(H); say("SOLID", len(V), "ops", len(s.ops), "parts", len(s.parts))


def me(name, V, F):
    m = bpy.data.meshes.new(name); m.from_pydata(V.tolist() if len(V) < 5e4 else V, [], F if isinstance(F, list) else F.tolist()); m.validate(); m.polygons.foreach_set("use_smooth", [True] * len(m.polygons)); o = bpy.data.objects.new(name, m); bpy.context.collection.objects.link(o); return o
def normals(o): n = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("normal", n); return n.reshape(-1, 3)
def coords(o): n = np.empty(len(o.data.vertices) * 3, np.float32); o.data.vertices.foreach_get("co", n); return n.reshape(-1, 3).astype(float)
def setco(o, P): o.data.vertices.foreach_set("co", np.asarray(P, np.float32).reshape(-1)); o.data.update()


def colours(P, N, mats, idx, curv, seed):
    """Colour, roughness, metal and light for every point; the moss that settles on what faces up."""
    n = len(P); C = np.zeros((n, 3)); R = np.zeros(n); M = np.zeros(n); E = np.zeros((n, 3)); D = np.zeros(n); big = vnoise(P * 2.2, seed + 40); mid = vnoise(P * 9, seed + 41); fine = vnoise(P * 40, seed + 42); K = np.zeros(n)
    for j, m in enumerate(mats):
        i = np.where(idx == j)[0]
        if not len(i): continue
        p = s.paint[m]; a, b = np.array(lin(p["a"])), np.array(lin(p["b"])); f = np.clip(.5 + SP.get("blotch", .32) * big[i] + SP.get("blotch", .32) * .95 * mid[i] + .18 * fine[i], 0, 1)[:, None]; c = b + (a - b) * f; r = p["r"] + .08 * mid[i]; h = np.full(len(i), .7)
        if p["cut"]: kd, dep, sc = p["cut"]; h = cut(kd, P[i], N[i], sc, seed); D[i] = dep * (h - .7); c = c * (1 - .72 * ss(.62, .22, h))[:, None]; K[i] = h
        if "wear" in p: w = ss(.10, .42, curv[i] + .10 * mid[i])[:, None] * .75; c = c * (1 - w) + np.array(lin(p["wear"])) * w; r = r - .12 * w[:, 0] * (1 + p.get("m", 0))
        c = c * (1 - .72 * ss(-.10, -.50, curv[i]))[:, None]
        if m == "iron" or m == "bronze": ru = ss(.05, .5, big[i] * .5 + mid[i] * .6 + ss(-.02, -.3, curv[i]) * .5)[:, None] * .8; c = c * (1 - ru) + np.array(lin("#57361f" if m == "iron" else "#3f5b4c")) * ru; r = r + .25 * ru[:, 0]; M[i] = p.get("m", 0) * (1 - .8 * ru[:, 0])
        else: M[i] = p.get("m", 0)
        if p.get("lit"): E[i] = np.array(lin(p.get("light", s.light))) * (1. if m == "eye" else np.clip(.35 + .75 * (.5 + .5 * vnoise(P[i] * 26, seed + 9)), .1, 1.2)[:, None]); D[i] *= 1
        C[i] = c; R[i] = r
    if s.moss:
        ok = np.isin(idx, [j for j, m in enumerate(mats) if m in ("bark", "darkbark", "stone", "darkstone", "root", "wood")]); g = ss(.25, .95, N[:, 2]) * ss(-.15, .35, big + .5 * mid + s.moss - .5) * ok; g = np.maximum(g, ss(.2, .6, vnoise(P * 3, seed + 60) + s.moss * .8 - .8) * ss(-.1, .4, N[:, 2]) * ok * .8); p = s.paint["moss"]; f = np.clip(.5 + .5 * fine, 0, 1)[:, None]; c = np.array(lin(p["b"])) * (1 - f) + np.array(lin(p["a"])) * f; g3 = g[:, None]; C = C * (1 - g3) + c * g3; R = R * (1 - g) + .97 * g; M *= 1 - g; D = D * (1 - g) + g * (.006 + .010 * cut("moss", P, N, 34, seed))
    if s.tint is not None: C = s.tint(P, N, C, idx, mats, mid)
    vein = SP.get("veins")
    if vein: c, sc, amt, wh = vein; q = P + .06 * np.stack([vnoise(P * 5, seed + i) for i in (71, 72, 73)], 1); v = np.abs(vnoise(q * sc, seed + 70)); g = ss(.045, .010, v) * ss(.0, .35, vnoise(P * 2.1, seed + 77) + amt) * wh(P, N) * (E.sum(1) == 0); E += g[:, None] * np.array(lin(c)); C *= (1 - .8 * ss(.10, .03, v) * wh(P, N))[:, None]; D -= .006 * g
    dust = ss(.35, .0, P[:, 2] / SP["h"] * 2.2) * .35 * (.5 + .5 * big); C = C * (1 - dust[:, None]) + np.array(lin("#6b5d4a")) * dust[:, None] * .8
    return np.clip(C, 0, 1), np.clip(R, .1, 1), np.clip(M, 0, 1), E, D


def curvature(P, N, edges, it=2):
    L = np.zeros_like(P); c = np.zeros(len(P)); a, b = edges.T
    for x in range(3): L[:, x] = np.bincount(a, P[b, x], len(P)) + np.bincount(b, P[a, x], len(P))
    c = np.bincount(a, minlength=len(P)) + np.bincount(b, minlength=len(P)); L = L / np.maximum(c, 1)[:, None] - P; k = -(L * N).sum(1)
    for _ in range(it): k = .4 * k + .6 * (np.bincount(a, k[b], len(P)) + np.bincount(b, k[a], len(P))) / np.maximum(c, 1)
    return k
def edges_of(o): e = np.empty(len(o.data.edges) * 2, np.int32); o.data.edges.foreach_get("vertices", e); return e.reshape(-1, 2)
def attr(o, n, a, kind="FLOAT_COLOR"):
    x = o.data.attributes.new(n, kind, "POINT")
    if kind == "FLOAT": x.data.foreach_set("value", np.asarray(a, np.float32))
    else: x.data.foreach_set("color", np.concatenate([a, np.ones((len(a), 1))], 1).astype(np.float32).reshape(-1))


# the fine body: shaped, then worked with bark, stone or hide
hi = me("hi", V, Q); P = coords(hi); ed = edges_of(hi)
for _ in range(SP.get("smooth", 1)):
    L = np.stack([np.bincount(ed[:, 0], P[ed[:, 1], x], len(P)) + np.bincount(ed[:, 1], P[ed[:, 0], x], len(P)) for x in range(3)], 1) / np.maximum(np.bincount(ed.reshape(-1), minlength=len(P)), 1)[:, None]; P = P * .5 + L * .5
setco(hi, P); lo_src = hi.data.copy(); N = normals(hi).astype(float); idx, mats, _ = s.info(P); names = sorted(set(mats)); idx = np.array([names.index(m) for m in mats])[idx]; cv = curvature(P, N, ed) / H * 6; col, rr, mm, em, dd = colours(P, N, names, idx, np.clip(cv, -1, 1), s.seed); setco(hi, P + N * (dd * SP.get("relief", 1.))[:, None]); P = coords(hi); N = normals(hi).astype(float)
cv2 = np.clip(curvature(P, N, ed, 1) / H * 5, -1, 1); col = col * (1 - .55 * ss(-.05, -.5, cv2))[:, None] * (1 + .30 * ss(.05, .5, cv2))[:, None]; attr(hi, "col", col); attr(hi, "rme", np.stack([rr, mm, 0 * mm], 1)); attr(hi, "emi", em); say("PAINTED", len(P))

# parts: the same mesh in both, painted per point
pv, pf, pi, pw = [], [], [], []; n = 0; pm = sorted({p[2] for p in s.parts})
for v, f, m, w in s.parts: pv.append(v); pf += [[i + n for i in q] for q in f]; pi.append(np.full(len(v), pm.index(m))); pw.append(w); n += len(v)
parts = None
if n:
    parts = me("parts", np.concatenate(pv), pf); p_, n_ = coords(parts), normals(parts).astype(float); c, r, m, e, _ = colours(p_, n_, pm, np.concatenate(pi), np.zeros(n), s.seed + 3); attr(parts, "col", c); attr(parts, "rme", np.stack([r, m, 0 * m], 1)); attr(parts, "emi", e); pw = np.concatenate(pw)


def material():
    """Reads what was painted; adds the last fine grain."""
    m = bpy.data.materials.new("sculpt"); m.use_nodes = True; g = surfaces.G(m); bs = g.n["Principled BSDF"]; co = g.add("TexCoord").outputs["Object"]; c = g.add("Attribute", attribute_name="col").outputs["Color"]; r = g.add("SeparateColor"); g.link(g.add("Attribute", attribute_name="rme").outputs["Color"], r.inputs[0]); e = g.add("Attribute", attribute_name="emi").outputs["Color"]
    f1 = g.noise(co, 90 / SP.get("grain", 1.), 4, .65); f2 = g.noise(co, 260 / SP.get("grain", 1.), 3, .6); f = g.math("ADD", g.math("MULTIPLY", f1, .6), g.math("MULTIPLY", f2, .4)); c = g.mix(1., c, g.mix(g.ramp(f, .30, .70), (.52, .52, .52), (1.45, 1.42, 1.38)), "MULTIPLY"); ao = g.add("AmbientOcclusion", samples=8); ao.inputs["Distance"].default_value = .12 * SP["h"] / 2; c = g.mix(g.math("MULTIPLY", g.math("SUBTRACT", 1., g.ramp(ao.outputs["AO"], .10, .85)), .65), c, (.010, .008, .006)); g.link(c, bs.inputs["Base Color"])
    rr = g.add("Clamp"); g.link(g.math("ADD", r.outputs[0], g.math("MULTIPLY", g.math("SUBTRACT", f, .5), .30)), rr.inputs[0]); rr.inputs[1].default_value = .08; g.link(rr.outputs[0], bs.inputs["Roughness"]); g.link(r.outputs[1], bs.inputs["Metallic"]); g.link(e, bs.inputs["Emission Color"]); bs.inputs["Emission Strength"].default_value = SP.get("glow", 3.) if LOOK else 1.; m["lit"] = 1
    bp = g.add("Bump"); bp.inputs["Distance"].default_value = .004 * SP.get("grain", 1.); bp.inputs["Strength"].default_value = .8; g.link(f, bp.inputs["Height"]); g.link(bp.outputs[0], bs.inputs["Normal"]); return m
if "warp" in SP:       # a last change of proportion, after everything has been painted and weighed
    if parts: setco(parts, SP["warp"](p_, pw, s.nm))
    P0 = P; P = SP["warp"](P, s.info(P)[2], s.nm); setco(hi, P); N = normals(hi).astype(float)
mat = material()
for o in (hi, parts):
    if o: o.data.materials.append(mat)

# fur
fur_obs = []
for wh, n, L_, w_, comb, colr, lift, nme in s.cards:
    rng = np.random.default_rng(len(fur_obs) + 11); pr = np.clip(wh(P, N), 0, None); pr = pr / pr.sum(); k = rng.choice(len(P), n, p=pr); STR = os.path.join(ROOT, "assets/blender_sources/kael_v3/hair_strands.png"); im = bpy.data.images.load(STR, check_existing=False); W_, H_ = im.size; px = np.empty(W_ * H_ * 4, np.float32); im.pixels.foreach_get(px); px = px.reshape(H_, W_, 4)[::max(1, H_ // 512), ::max(1, H_ // 512)].copy(); mk = px[..., 3] > .5; lu = px[..., :3].mean(-1); lu = (np.maximum(lu, .02) / lu[mk].mean()) ** .8; cc = np.array([int(colr[i:i + 2], 16) / 255 for i in (1, 3, 5)]); px[..., :3] = np.clip(cc * lu[..., None], 0, 1); im2 = bpy.data.images.new(f"{NAME}_{nme}", px.shape[1], px.shape[0], alpha=True); im2.alpha_mode = "CHANNEL_PACKED"; im2.pixels.foreach_set(px.astype(np.float32).reshape(-1)); im2.filepath_raw = f"{OUT}/{NAME}_{nme}.png"; im2.file_format = "PNG"; im2.save()
    fv, ff, fu, fn = [], [], [], []; sg = 3; wts = s.info(P[k])[2]; ws = []
    for a, i in enumerate(k):
        p, no = P[i], N[i]; c = np.asarray(comb(p) if callable(comb) else comb, float); c = c - no * (c @ no); c = c / max(np.linalg.norm(c), 1e-6) + rng.normal(0, .18, 3); d = c + no * lift * rng.uniform(.6, 1.4); d /= np.linalg.norm(d); l = L_ * rng.uniform(.6, 1.25); sd = np.cross(d, no); sd = sd / max(np.linalg.norm(sd), 1e-6) + no * rng.normal(0, .3); q = p - no * .004; cl = rng.integers(4); b = len(fv)
        for j in range(sg + 1):
            t = j / sg
            for e in (-1, 1): fv.append(q + sd * e * w_ * (1 - .55 * t)); fu.append(((cl + .02 + .48 * (e + 1)) / 4, .01 + .97 * t)); v = no + d * .2 + sd * e * .25; fn.append(v / np.linalg.norm(v)); ws.append(wts[a])
            if j: x = b + 2 * j; ff.append([x - 2, x - 1, x + 1, x])
            d = d + np.array([0, 0, -.22]) - no * .10; d /= np.linalg.norm(d); q = q + d * l / sg
    o = me(nme, np.array(fv), ff); uv = o.data.uv_layers.new(name="UVMap"); li = np.empty(len(o.data.loops), np.int32); o.data.loops.foreach_get("vertex_index", li); uv.data.foreach_set("uv", np.array(fu, np.float32)[li].reshape(-1)); o.data.normals_split_custom_set_from_vertices([tuple(x) for x in fn]); fm = bpy.data.materials.new(f"{NAME}_hair_{nme}"); fm.use_nodes = True; g = surfaces.G(fm); t = g.add("TexImage"); t.image = im2; bs = g.n["Principled BSDF"]; bs.inputs["Roughness"].default_value = .85; bs.inputs["Specular IOR Level"].default_value = .15; g.link(t.outputs[0], bs.inputs["Base Color"]); g.link(t.outputs[1], bs.inputs["Alpha"]); o.data.materials.append(fm); fur_obs.append((o, np.array(ws)))

if "extra" in SP: fur_obs += SP["extra"](s, OUT, LOOK)
if LOOK:
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.20, .21, .24, 1); sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = -.2; h = SP["h"]; lo_, hi_ = P.min(0), P.max(0); mid = (lo_ + hi_) / 2; R = np.linalg.norm(hi_ - lo_) * .5
    for p, e, z, c in (((2, 2.5, 3), 300, 1.5, (1, .93, .84)), ((-2.6, 1.5, 2), 120, 2, (.75, .85, 1)), ((-1.2, -2.6, 2.6), 220, 1, (.8, .9, 1)), ((1.8, -2.4, 2), 170, 1.5, (1, .9, .8))): l = bpy.data.lights.new("l", "AREA"); l.energy = e * R * R; l.size = z * R; l.color = c; o = bpy.data.objects.new("l", l); o.location = mid + np.array(p) * R * .8; o.rotation_euler = (Vector(mid) - o.location).to_track_quat("-Z", "Y").to_euler(); bpy.context.collection.objects.link(o)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 70; hd = SP["face"]
    for i, (d, t, k, r) in enumerate((((.0, 1, .12), mid, SP.get('far', 3.6), (560, 700)), ((.8, .75, .2), mid, SP.get('far', 3.6), (760, 700)), ((-.6, -.9, .3), mid, SP.get('far', 3.6), (700, 700)), ((.45, 1, .12), hd[:3], hd[3] / R, (640, 700)))): d = np.array(d) / np.linalg.norm(d); cam.location = np.array(t) + d * R * k; cam.rotation_euler = (Vector(t) - cam.location).to_track_quat("-Z", "Y").to_euler(); sc.render.resolution_x, sc.render.resolution_y = r; sc.render.filepath = f"{OUT}/{NAME}_{i}.png"; bpy.ops.render.render(write_still=True)
    say("LOOK DONE", "parts tris", sum(len(f) - 2 for f in pf)); sys.exit()

# ------------------------------------------------------------------------------------------------ the game's body
def only(*o): bpy.ops.object.select_all(action="DESELECT"); [x.select_set(True) for x in o]; bpy.context.view_layer.objects.active = o[-1]
lo = bpy.data.objects.new("lo", lo_src); bpy.context.collection.objects.link(lo); setco(lo, P0 if "warp" in SP else P); only(lo); nt = sum(len(p.vertices) - 2 for p in lo.data.polygons); md = lo.modifiers.new("d", "DECIMATE"); md.ratio = min(1, SP["tris"] / nt); bpy.ops.object.modifier_apply(modifier="d"); LP = coords(lo); W = s.info(LP)[2]; e = edges_of(lo); cn = np.maximum(np.bincount(e.reshape(-1), minlength=len(LP)), 1)[:, None]
for _ in range(SP.get("soften", 2)): W = .5 * W + .5 * np.stack([np.bincount(e[:, 0], W[e[:, 1], x], len(LP)) + np.bincount(e[:, 1], W[e[:, 0], x], len(LP)) for x in range(W.shape[1])], 1) / cn
def bind(o, W):
    W = W.copy(); k = np.argsort(-W, 1)[:, 4:]; np.put_along_axis(W, k, 0, 1); W[W < .02] = 0; W /= np.maximum(W.sum(1, keepdims=True), 1e-9)
    for j, n in enumerate(s.nm):
        i = np.where(W[:, j] > 0)[0]
        if not len(i): continue
        g = o.vertex_groups.new(name=n); v = np.round(W[i, j], 2)
        for x in np.unique(v): g.add(i[v == x].tolist(), float(x), "REPLACE")
if arm: bind(lo, W)
if "warp" in SP: setco(lo, SP["warp"](LP, W, s.nm))
srcs = [hi]
if parts:
    lp = parts.copy(); lp.data = parts.data.copy(); bpy.context.collection.objects.link(lp)
    if arm: bind(lp, pw)
    only(lp, lo); bpy.ops.object.join(); srcs.append(parts)
only(lo); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=.0018, area_weight=.3, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0018, rotate=True); bpy.ops.object.mode_set(mode="OBJECT"); md = lo.modifiers.new("t", "TRIANGULATE"); bpy.ops.object.modifier_apply(modifier="t")
lo.data.materials.clear(); t = bpy.data.materials.new("target"); t.use_nodes = True; lo.data.materials.append(t); lo.data.polygons.foreach_set("material_index", [0] * len(lo.data.polygons)); BK.gpu(8); im = {}; say("UNWRAPPED", len(lo.data.polygons)); img_n = t.node_tree.nodes.new("ShaderNodeTexImage"); t.node_tree.nodes.active = img_n; only(*srcs, lo); lit = em.sum() > 0 or (n and any(s.paint[p].get("lit") for p in pm))
for what in ("color", "orm", "normal") + (("emit",) if lit else ()):
    i = bpy.data.images.new(f"{NAME}_{what}", TEX, TEX, alpha=False); i.colorspace_settings.name = "sRGB" if what in ("color", "emit") else "Non-Color"; img_n.image = i; u = surfaces.tap(mat, what) if what != "normal" else None; bpy.ops.object.bake(type="NORMAL" if what == "normal" else "EMIT", margin=8, use_clear=True, use_selected_to_active=True, cage_extrusion=.02 * SP["h"] / 2, max_ray_distance=.06 * SP["h"] / 2)
    if u: u()
    i.filepath_raw = f"{OUT}/{NAME}_{what}.png"; i.file_format = "PNG"; i.save(); im[what] = i
lo.data.materials.clear(); lo.data.materials.append(BK.final(NAME + "_body", im, SP.get("glow", 3.))); [bpy.data.objects.remove(o) for o in srcs]; say("BAKED")
for a in [x.name for x in lo.data.attributes if x.name in ("col", "rme", "emi")]: lo.data.attributes.remove(lo.data.attributes[a])
lo.name = "body"; out = [lo] + [o for o, _ in fur_obs]
if arm:
    for o, w in fur_obs: bind(o, w)
    inv = arm.matrix_world.inverted()
    for o in out: o.data.transform(inv); o.parent = arm; md = o.modifiers.new("Armature", "ARMATURE"); md.object = arm
    for tr in (arm.animation_data.nla_tracks if arm.animation_data else []): tr.mute = False
if "animate" in SP: SP["animate"](arm)
if "after" in SP: out = SP["after"](s, out, bones) or out
bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/{NAME}.blend"); bpy.ops.object.select_all(action="DESELECT")
for o in out + ([arm] if arm else []): o.select_set(True)
p = f"{OUT}/{NAME}.glb"; bpy.ops.export_scene.gltf(filepath=p, use_selection=True, export_format="GLB", export_yup=True, export_apply=False, export_animations=bool(arm), export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=True, export_tangents=False, export_image_format="AUTO")
d = open(p, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n])
for m in j["materials"]:
    if "_hair_" in m["name"]: m["alphaMode"] = "MASK"; m["alphaCutoff"] = .34; m["doubleSided"] = True
q = json.dumps(j, separators=(",", ":")).encode(); q += b" " * (-len(q) % 4); r = d[20 + n:]; open(p, "wb").write(d[:8] + struct.pack("<I", 20 + len(q) + len(r)) + struct.pack("<I", len(q)) + d[16:20] + q + r)
print("CAST DONE", NAME, "tris", sum(len(p.vertices) - 2 for o in out for p in o.data.polygons), "clips", [(a["name"], round(max(j["accessors"][x["input"]]["max"][0] for x in a["samplers"]), 2)) for a in j.get("animations", [])]); say("END")
