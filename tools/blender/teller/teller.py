"""The storyteller at the fire (RAVENYTH // The Gilded Night Empress by "6", CC BY 4.0). Her look is not touched: a skeleton is
laid inside the pose she was sculpted in, and her clips are small moves away from it. Her feet and the hem stay where they are.
  blender -b --factory-startup --python teller.py -- light.blend out.glb [preview prefix]"""
import bpy, sys, math
import numpy as np
from mathutils import Matrix, Quaternion, Vector
a = sys.argv[sys.argv.index("--") + 1:]; bpy.ops.wm.open_mainfile(filepath=a[0]); o = bpy.data.objects["body"]; o.data.materials[0].name = "ravenyth_body"
K = .97; FLOOR = -.945
J = {"root": ((.05, -.2, FLOOR), (.05, -.2, FLOOR + .2), None), "pelvis": ((.06, -.27, .14), (.08, -.27, .27), "root"), "spine_01": ((.08, -.27, .27), (.08, -.25, .39), "pelvis"), "spine_02": ((.08, -.25, .39), (.05, -.2, .52), "spine_01"),
     "spine_03": ((.05, -.2, .52), (-.03, -.17, .67), "spine_02"), "neck_01": ((-.04, -.17, .67), (-.07, -.17, .745), "spine_03"), "head": ((-.07, -.17, .745), (-.10, -.17, .93), "neck_01"),
     "upperarm_r": ((-.17, -.17, .61), (-.215, -.17, .33), "spine_03"), "lowerarm_r": ((-.215, -.17, .33), (-.25, -.21, .085), "upperarm_r"), "hand_r": ((-.25, -.21, .085), (-.24, -.22, -.06), "lowerarm_r"),
     "upperarm_l": ((.19, -.13, .60), (.285, -.17, .41), "spine_03"), "lowerarm_l": ((.285, -.17, .41), (.275, -.255, .665), "upperarm_l"), "hand_l": ((.275, -.255, .665), (.245, -.285, .80), "lowerarm_l"),
     "cape_l": ((.27, -.03, .5), (.40, .0, -.3), "spine_03"), "cape_r": ((-.27, -.03, .5), (-.34, .0, -.3), "spine_03"), "cape_b": ((0, .03, .55), (0, .08, -.3), "spine_03")}
n = len(o.data.vertices); P = np.empty(n * 3); o.data.vertices.foreach_get("co", P); P = P.reshape(-1, 3)
# the colour under every point: her hair goes with her head, whatever it lies on
img = next(x.image for x in o.data.materials[0].node_tree.nodes if x.type == "TEX_IMAGE" and x.image.colorspace_settings.name == "sRGB"); w, h = img.size; px = np.empty(w * h * 4, np.float32); img.pixels.foreach_get(px); px = px.reshape(h, w, 4)
uv = np.empty(len(o.data.loops) * 2); o.data.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 2); vi = np.empty(len(o.data.loops), np.int64); o.data.loops.foreach_get("vertex_index", vi); U = np.zeros((n, 2)); U[vi] = uv; C = px[(U[:, 1] % 1 * (h - 1)).astype(int), (U[:, 0] % 1 * (w - 1)).astype(int), :3]
hair = (C[:, 0] > .45) & (C[:, 0] - C[:, 2] > .30) & (P[:, 2] > .22) & (P[:, 0] < .16); hair |= (P[:, 2] > .76) & (np.abs(P[:, 0] + .08) < .20)
def dist(b):
    p, q = np.array(J[b][0]), np.array(J[b][1]); L = q - p; s = np.clip((P - p) @ L / (L @ L), 0, 1); return np.linalg.norm(P - p - s[:, None] * L, axis=1)
names = [b for b in J if b != "root"]; W = {b: np.zeros(n) for b in J}; z = P[:, 2]
step = lambda x, lo, hi: np.clip((x - lo) / (hi - lo), 0, 1) ** 2 * (3 - 2 * np.clip((x - lo) / (hi - lo), 0, 1))
# trunk by height
left = np.ones(n)
def take_(b, k):
    global left
    k = np.clip(k, 0, 1); W[b] += left * k; left = left * (1 - k)
arm = np.zeros(n)
for s, rad in (("l", (.075, .052, .075)), ("r", (.075, .055, .075))):      # arms first: what is inside their girth is theirs
    D = {b: dist(f"{b}_{s}") / r for b, r in zip(("upperarm", "lowerarm", "hand"), rad)}; near = np.min(list(D.values()), 0); k = 1 - step(near, 1.0, 1.75); side = P[:, 0] > .12 if s == "l" else P[:, 0] < -.10; k = k * side * ~hair
    if s == "l": k *= 1 - step(P[:, 1], -.10, -.02)
    else: k *= 1 - step(P[:, 1], -.12, -.05)
    X = {b: 1 / np.maximum(d, .05) ** 6 for b, d in D.items()}; T = sum(X.values()); arm = np.maximum(arm, k); rest = left.copy()
    for b in D: W[f"{b}_{s}"] += rest * k * X[b] / T
    left = left * (1 - k)
hk = step(z, .30, .74) * hair; W["head"] += left * hk; left = left * (1 - hk)
take_("head", step(z, .725, .765) * (np.abs(P[:, 0] + .07) < .2)); take_("neck_01", step(z, .655, .70) * (np.hypot(P[:, 0] + .05, P[:, 1] + .17) < .11))
cape = step(P[:, 1], -.14, -.06); cape = np.maximum(cape, step(np.abs(P[:, 0] - .02), .24, .30) * (z < .62)); fall = step(z, -.75, .15)      # the cloak: free in the middle, still at the hem and where it lies on her shoulders
top = step(z, .42, .58); c = cape * fall * (1 - top); wl, wr = step(P[:, 0], .08, .26), step(-P[:, 0], .08, .26); rest = left.copy()
W["cape_l"] += rest * c * wl; W["cape_r"] += rest * c * wr; W["cape_b"] += rest * c * (1 - wl - wr); left = left * (1 - c)
hem = cape * (1 - fall) * (1 - top); W["root"] += left * hem; left = left * (1 - hem)
take_("spine_03", step(z, .46, .56)); take_("spine_02", step(z, .34, .44)); take_("spine_01", step(z, .22, .32)); take_("pelvis", step(z, -.35, .18)); W["root"] += left
# smooth along the skin so that nothing tears
E = np.empty(len(o.data.edges) * 2, np.int64); o.data.edges.foreach_get("vertices", E); E = E.reshape(-1, 2); M = np.stack([W[b] for b in J], 1); deg = np.maximum(np.bincount(E.ravel(), minlength=n), 1)[:, None]
_, inv = np.unique(np.round(P, 4), axis=0, return_inverse=True); inv = inv.ravel()
for _ in range(10):
    S = np.zeros_like(M); np.add.at(S, E[:, 0], M[E[:, 1]]); np.add.at(S, E[:, 1], M[E[:, 0]]); M = .45 * M + .55 * S / deg; Q = np.zeros((inv.max() + 1, M.shape[1])); np.add.at(Q, inv, M); M = (Q / np.bincount(inv)[:, None])[inv]
M /= M.sum(1, keepdims=True)
G = [o.vertex_groups.new(name=b) for b in J]; best = np.argsort(-M, 1)[:, :4]
for i in range(n):
    t = M[i, best[i]].sum()
    for j in best[i]:
        if M[i, j] > .003: G[j].add([i], float(M[i, j] / t), "REPLACE")
# skeleton, on the ground, in metres
ad = bpy.data.armatures.new("rig"); rig = bpy.data.objects.new("rig", ad); bpy.context.collection.objects.link(rig); f = lambda p: Vector((np.array(p, float) - (.05, -.2, FLOOR)) * (-K, -K, K))      # turned round: our people look the other way
for v in o.data.vertices: v.co = f(v.co)
# a blink and a mouth that keeps up with the words: only while they are used is anything of the face moved
o.vertex_groups.remove(o.vertex_groups["cut"]) if "cut" in o.vertex_groups else None
def shape(name, Z):
    if o.data.shape_keys is None: o.shape_key_add(name="Basis")
    k = o.shape_key_add(name=name, from_mix=False); hit = np.nonzero(np.abs(Z - P[:, 2]) > 1e-6)[0]
    for i in hit: k.data[i].co.z += float((Z[i] - P[i, 2]) * K)
    print("SHAPE", name, len(hit))
Z = P[:, 2].copy(); face = (P[:, 1] < -.2)
for cx, hw, lo0, lo1, up in ((-.061, .027, .8010, .8055, .0125), (-.1325, .0175, .7875, .7925, .0145)):      # x of the eye, half its width, its lower lid at the two ends, how far it is open
    u = (P[:, 0] - cx) / hw; low = lo0 + (lo1 - lo0) * (u + 1) / 2; lens = np.sqrt(np.clip(1 - (u / 1.12) ** 2, 0, 1)); box = face & (np.abs(u) < 1.12) & (P[:, 2] > low) & (P[:, 2] < low + up + .016)
    yy = np.median(P[box, 1]); box &= P[:, 1] > yy - .007; d = P[:, 2] - low; top = up + .016; nd = np.where(d < up, d * .14, up * .14 + (d - up) / .016 * (top - up * .14)); Z[box] = (P[:, 2] + (nd - d) * lens)[box]
shape("blink", Z)
u = (P[:, 0] + .101) / .032; low = .7462; d = low - P[:, 2]; box = face & (d > 0) & (d < .05) & (np.abs(u) < 1); drop = .0075 * (1 - u ** 2) ** 1.2 * np.where(d < .018, 1, np.clip((.05 - d) / .032, 0, 1)); Z = P[:, 2].copy(); Z[box] -= drop[box]
shape("talk", Z)
bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode="EDIT")
for b, (p, q, par) in J.items():
    e = ad.edit_bones.new(b); e.head, e.tail = f(p), f(q); e.parent = ad.edit_bones[par] if par else None
bpy.ops.object.mode_set(mode="OBJECT"); o.parent = rig; m = o.modifiers.new("a", "ARMATURE"); m.object = rig
for t in o.data.materials[0].node_tree.nodes:
    if t.type == "TEX_IMAGE" and t.image and t.image.size[0] > 2048: t.image.scale(2048, 2048); t.image.pack()
# ---- clips: turns in her own axes, degrees: nod (forward +), lean (to her left +), turn (to her left +)
def turn(b, v):
    q = Quaternion((0, 0, 1), math.radians(v[2])) @ Quaternion((0, 1, 0), math.radians(-v[1])) @ Quaternion((1, 0, 0), math.radians(-v[0])); r = ad.bones[b].matrix_local.to_quaternion(); return r.inverted() @ q @ r
FPS = 30; bpy.context.scene.render.fps = FPS; rig.animation_data_create()
def clip(name, secs, keys, loop):
    """keys: {bone: [(share of the clip, (nod, lean, turn)), ...]}; breath and drift go on under all of it"""
    act = bpy.data.actions.new(name); rig.animation_data.action = act; N = int(secs * FPS)
    for fr in range(0, N + 1, 3):
        u = fr / N; t = fr / FPS; w1 = 2 * math.pi * round(secs / 4.0) / secs; w2 = 2 * math.pi * max(1, round(secs / 7.0)) / secs; br = math.sin(w1 * t); dr = math.sin(w2 * t + .6)
        base = {"spine_01": (0, .7 * dr, .6 * dr), "spine_02": (-.8 * br, .4 * dr, 0), "spine_03": (-1.1 * br, 0, 0), "neck_01": (.5 * br, -.5 * dr, 0), "head": (.7 * br, -.8 * dr, 1.4 * math.sin(w2 * t + 2)), "upperarm_l": (.5 * br, .6 * br, 0), "upperarm_r": (.4 * br, -.5 * br, 0),
                "lowerarm_l": (1.2 * math.sin(w1 * t + 1), 0, 0), "hand_l": (2 * math.sin(w1 * t + 2), 2 * dr, 0), "hand_r": (1.5 * math.sin(w1 * t + 1.5), 0, 0), "cape_l": (.8 * math.sin(w2 * t), .9 * dr, 0), "cape_r": (.7 * math.sin(w2 * t + 1), .8 * dr, 0), "cape_b": (1.0 * math.sin(w2 * t + 2), .5 * dr, 0)}
        for b in names:
            v = np.array(base.get(b, (0, 0, 0)), float); ks = keys.get(b)
            if ks:
                i = max(0, max((q for q, k in enumerate(ks) if k[0] <= u), default=0)); A = ks[i]; B = ks[min(i + 1, len(ks) - 1)]; s = 0 if B[0] <= A[0] else np.clip((u - A[0]) / (B[0] - A[0]), 0, 1); s = s * s * s * (s * (6 * s - 15) + 10); v += np.array(A[1], float) * (1 - s) + np.array(B[1], float) * s
            pb = rig.pose.bones[b]; pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = turn(b, v); pb.keyframe_insert("rotation_quaternion", frame=fr)
    act.use_fake_user = True
O = (0, 0, 0)
clip("Idle", 8, {"head": [(0, O), (.3, O), (.42, (2, 0, 9)), (.62, (2, 0, 9)), (.76, O), (1, O)]}, True)
clip("Talk", 9, {"head": [(0, O), (.12, (3, 1, 6)), (.3, (-2, -1, -4)), (.48, (4, 2, 7)), (.7, (0, -2, -6)), (.88, (3, 0, 4)), (1, O)], "spine_02": [(0, O), (.3, (1, 0, -3)), (.6, (2, 0, 4)), (1, O)],
     "lowerarm_l": [(0, O), (.12, (12, 6, -10)), (.26, (4, 0, 6)), (.45, (18, 10, -14)), (.62, (2, -4, 4)), (.8, (10, 6, -8)), (1, O)], "hand_l": [(0, O), (.14, (16, 0, -12)), (.28, (-10, 6, 8)), (.47, (22, -6, -14)), (.65, (-8, 4, 10)), (.82, (12, 0, -8)), (1, O)], "upperarm_l": [(0, O), (.45, (-6, 4, 0)), (.65, (2, 0, 0)), (1, O)],
     "lowerarm_r": [(0, O), (.35, O), (.52, (-24, 6, 0)), (.72, (-18, 4, 0)), (.92, O), (1, O)], "hand_r": [(0, O), (.35, O), (.54, (-16, 10, 0)), (.72, (-8, 6, 0)), (.92, O), (1, O)]}, True)
clip("Crown", 5, {"head": [(0, O), (.3, (-9, 0, 9)), (.8, (-9, 0, 9)), (1, O)], "spine_03": [(0, O), (.3, (-4, 0, 3)), (.8, (-4, 0, 3)), (1, O)], "upperarm_l": [(0, O), (.3, (-14, -12, 0)), (.8, (-15, -13, 0)), (1, O)], "lowerarm_l": [(0, O), (.32, (-6, -6, 0)), (.8, (-8, -6, 0)), (1, O)], "hand_l": [(0, O), (.34, (-22, -8, 0)), (.8, (-26, -8, 0)), (1, O)]}, False)
clip("Broken", 5, {"head": [(0, O), (.35, (15, 0, -5)), (.8, (17, 0, -6)), (1, O)], "neck_01": [(0, O), (.35, (6, 0, 0)), (.8, (6, 0, 0)), (1, O)], "lowerarm_l": [(0, O), (.12, (-6, 0, 0)), (.42, (34, -16, 0)), (.8, (36, -16, 0)), (1, O)], "hand_l": [(0, O), (.42, (24, 0, 10)), (.8, (26, 0, 10)), (1, O)], "spine_03": [(0, O), (.4, (5, 0, 0)), (.8, (5, 0, 0)), (1, O)]}, False)
rig.animation_data.action = None
bpy.ops.export_scene.gltf(filepath=a[1], export_format="GLB", export_animations=True, export_animation_mode="ACTIONS", export_image_format="JPEG", export_jpeg_quality=90, export_yup=True, export_morph=True, export_morph_normal=False, export_tangents=False, export_force_sampling=True)
print("TELLER", len(o.data.polygons), "faces, hair", int(hair.sum()), "arms", int((arm > .5).sum()))
if len(a) > 2:
    sc = bpy.context.scene; wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; wd.node_tree.nodes["Background"].inputs[0].default_value = (.5, .5, .55, 1); L = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); L.data.energy = 4; L.rotation_euler = (.8, .2, .5); sc.collection.objects.link(L)
    k = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(k); sc.camera = k; k.data.type = "ORTHO"; k.data.ortho_scale = 2.0; sc.render.engine = "BLENDER_EEVEE"; sc.render.resolution_x = 420; sc.render.resolution_y = 620; sc.render.image_settings.file_format = "JPEG"; sc.eevee.taa_render_samples = 6; sc.view_settings.view_transform = "Standard"; i = 0
    for c, u in (("Idle", .5), ("Talk", .14), ("Talk", .47), ("Talk", .54), ("Crown", .6), ("Broken", .6), ("Broken", .61)):
        act = bpy.data.actions[c]; rig.animation_data.action = act; rig.animation_data.action_slot = act.slots[0]; sc.frame_set(int(act.frame_range[1] * u)); yaw = math.pi + (0 if i != 6 else .9)
        k.location = (6 * math.sin(yaw), -6 * math.cos(yaw), .95); k.rotation_euler = (math.pi / 2, 0, yaw); sc.render.filepath = f"{a[2]}_{i}.jpg"; bpy.ops.render.render(write_still=True); i += 1
    k.data.ortho_scale = .3; rig.animation_data.action = None
    for pb in rig.pose.bones: pb.rotation_quaternion = (1, 0, 0, 0)
    for i, q in enumerate((("", 0), ("blink", 1), ("talk", 1))):
        for kb in o.data.shape_keys.key_blocks[1:]: kb.value = q[1] if kb.name == q[0] else 0
        k.location = (.15 * K, 6, (.775 - FLOOR) * K); k.rotation_euler = (math.pi / 2, 0, math.pi); sc.render.filepath = f"{a[2]}_f{i}.jpg"; bpy.ops.render.render(write_still=True)
