"""Builds one person or human-shaped foe from its entry in roster.py: body, face, hair, clothes, textures, skeleton, clips, GLB.
blender -b --factory-startup --python tools/blender/people/cast.py -- <name> <texture size> <out dir> [look]
look: no bake; four pictures instead (<name>_0..3.png)."""
import sys, os, time, math, glob, json, struct
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from wardrobe import *
from hair import tousled, region
import hair as _hair, surfaces, bake as B
from skin import make_head
from motion import Motion
import roster

A_ = sys.argv[sys.argv.index("--") + 1:]; NAME, TEX, OUT = A_[0], int(A_[1]), os.path.abspath(A_[2]); LOOK = "look" in A_[3:]; os.makedirs(OUT, exist_ok=True); T0 = time.time(); SP = roster.CAST[NAME]; HERE_ = os.path.dirname(os.path.abspath(__file__))
STR = os.path.join(HERE_, "../../../assets/blender_sources/kael_v3/hair_strands.png")


def macros(sex="male", old=.1, race=None, muscle=0., weight=0., ideal=.4, child=0.):
    M = "macrodetails/"; o = {}; race = race or {"caucasian": 1}
    for age, wa in (("young", (1 - old) * (1 - child)), ("old", old * (1 - child)), ("child", child)):
        if wa <= .001: continue
        for r, w in race.items(): o[f"{M}{r}-{sex}-{age}"] = o.get(f"{M}{r}-{sex}-{age}", 0) + w * wa
        for mn, wm in (("min", max(0, -muscle)), ("average", 1 - abs(muscle)), ("max", max(0, muscle))):
            for wn, ww in (("min", max(0, -weight)), ("average", 1 - abs(weight)), ("max", max(0, weight))):
                if wm * ww * wa > .001: o[f"{M}universal-{sex}-{age}-{mn}muscle-{wn}weight"] = wm * ww * wa
        if age != "child" and ideal: o[f"{M}proportions/{sex}-{age}-averagemuscle-averageweight-idealproportions"] = ideal * wa
    return o


PAIR = ["nose/nose-hump", "nose/nose-scale-horiz", "nose/nose-scale-vert", "nose/nose-width2", "nose/nose-width3", "nose/nose-point-width", "nose/nose-volume", "nose/nose-flaring", "chin/chin-width", "chin/chin-bones", "chin/chin-height", "chin/chin-prominent", "cheek/*-cheek-bones", "cheek/*-cheek-volume", "eyes/*-eye-height2", "eyes/*-eye-scale", "head/head-fat", "head/head-scale-vert", "head/head-scale-horiz", "mouth/mouth-scale-horiz", "mouth/mouth-lowerlip-volume", "mouth/mouth-upperlip-volume", "forehead/forehead-scale-vert", "ears/*-ear-scale"]
def chance_face(seed, k=.30):
    r = np.random.default_rng(seed); f = {}
    for p in PAIR:
        v = float(np.clip(r.normal(0, k), -1, 1))
        if abs(v) > .06: f[f"{p}-{'incr' if v > 0 else 'decr'}"] = abs(v)
    f[r.choice(["head/head-oval", "head/head-round", "head/head-square", "head/head-rectangular", "head/head-invertedtriangular", "head/head-triangular", "head/head-diamond"])] = float(r.uniform(.1, .35)); return f


def skin_png(L):
    if "/" in L: return CC + L
    d = SK + L; return next(p for p in sorted(glob.glob(d + "/*.png")) if "diffuse" in p.lower() or True)
from skin import CC, SK


def pixels(p): im = bpy.data.images.load(os.path.abspath(p), check_existing=False); w, h = im.size; a = np.empty(w * h * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(h, w, 4)
def save(px, name):
    h, w = px.shape[:2]; im = bpy.data.images.new(name, w, h, alpha=True); im.alpha_mode = "CHANNEL_PACKED"; im.pixels.foreach_set(np.clip(px, 0, 1).astype(np.float32).reshape(-1)); im.filepath_raw = f"{OUT}/{name}.png"; im.file_format = "PNG"; im.save(); return f"{OUT}/{name}.png"
def lin1(a): return np.where(a <= .04045, a / 12.92, ((a + .055) / 1.055) ** 2.4)


def dyed(path, col, name, size=1024, contrast=.9):
    """A hair sheet turned to another colour, its strands kept."""
    px = pixels(path); st = max(1, px.shape[0] // size); px = px[::st, ::st].copy(); m = px[..., 3] > .5; L = px[..., :3].mean(-1); L = (np.maximum(L, .02) / max(L[m].mean(), .03)) ** contrast; c = np.array([int(col[i:i + 2], 16) / 255 for i in (1, 3, 5)]); px[..., :3] = np.clip(c * L[..., None], 0, 1); px[..., 3] = px[..., 3] ** (.55 if "brow" in name else .8); return save(px, name)


def tex(n, p, r, a=False, spec=.5):
    m = bpy.data.materials.new(n); m.use_nodes = True; g = surfaces.G(m); q = g.n["Principled BSDF"]; q.inputs["Roughness"].default_value = r; q.inputs["Specular IOR Level"].default_value = spec; t = g.add("TexImage"); t.image = bpy.data.images.load(os.path.abspath(p)); g.link(t.outputs[0], q.inputs["Base Color"])
    if a: g.link(t.outputs[1], q.inputs["Alpha"])
    return m


def beard_cards(b, L, seed=9):
    """L: length m, n, fork"""
    rng = np.random.default_rng(seed); mz = b.J("mouth")[2]; ez = b.J("l-eye")[2]; hd = b.head > .5; ys = b.P[hd & (b.P[:, 2] > ez)][:, 1]; cy = (ys.min() + ys.max()) / 2; P = b.P; az = np.degrees(np.abs(np.arctan2(P[:, 0], -(P[:, 1] - cy)))); ln = np.interp(az, [0, 22, 38, 55, 75, 88], [mz + .009, mz + .007, mz - .008, mz - .002, mz + .028, ez - .016]); lip = np.exp(-(((P[:, 2] - mz) / .009) ** 2 + (P[:, 0] / .027) ** 2) ** 1.6); ok = (P[:, 2] < ln) & (az < 92) & (lip < .4) & (P[:, 2] > mz - .080) & (hd | (b.neck > .5)) & (P[:, 1] < cy + .01)
    fs = [f for f in b.faces if ok[f].all()]; ce = np.array([P[f].mean(0) for f in fs]); nn = np.array([b.N[f].mean(0) for f in fs]); ar = np.array([np.linalg.norm(np.cross(P[f[2]] - P[f[0]], P[f[-1]] - P[f[1]])) for f in fs]); n = L.get("n", 420); pk = rng.choice(len(fs), n, p=ar / ar.sum()); V, N, U, F = [], [], [], []; hw = np.zeros(len(b.names)); hw[b.names.index("head")] = 1
    for i in pk[np.argsort(ce[pk][:, 2])]:
        p = ce[i] + rng.normal(0, .002, 3); no = nn[i] / np.linalg.norm(nn[i]); a = abs(math.atan2(p[0], -(p[1] - cy))); mid = max(0, math.cos(a)) ** 2; up_ = p[2] > mz + .004 and a < .7; ln_ = min(L["length"] * (.30 + .70 * mid), .034 if up_ else 1) * rng.uniform(.7, 1.15); d = no * (.22 if up_ else .60) + np.array([math.copysign(.5, p[0]) if up_ else 0, -.15, -.75]) + rng.normal(0, .16, 3); d /= np.linalg.norm(d); q = p.copy(); w0 = rng.uniform(.004, .0075); seg = 5; cl = rng.integers(0, 4); base = len(V)
        for j in range(seg + 1):
            t = j / seg; sd = np.cross(d, no); sd /= max(np.linalg.norm(sd), 1e-6); ww = w0 * (1 - .7 * t ** 2)
            for e in (-1, 1): V.append(q + sd * e * ww); v = no * .8 + sd * e * .4; N.append(v / np.linalg.norm(v)); U.append(((cl + .02 + .48 * (e + 1)) / 4, .01 + .97 * t))
            if j: k = base + 2 * j; F.append([k - 2, k - 1, k + 1, k])
            d = d + np.array([-.35 * p[0] / .05 * L.get("taper", .5), -.02, -.42]) + rng.normal(0, .06, 3); d /= np.linalg.norm(d); q = q + d * ln_ / seg
    s = Shell(np.array(V), np.repeat(hw[None], len(V), 0), F); s.uv = np.array(U); s.hn = np.array(N); return s


# ------------------------------------------------------------------------------------------------ body and clothes
FACE = dict(SP.get("face", {}))
if "seed" in SP: FACE = {**chance_face(SP["seed"], SP.get("chance", .30)), **FACE}
MAC = macros(**SP.get("body", {})); FACE.update(SP.get("shape", {}))
def human(extra=None): h = Human(MAC, {**FACE, **(extra or {})}); return h
h = human(); hgt = h.co()[[i for i in np.unique([x for f, g in zip(h.faces, h.grp) if g == "body" for x in f])]][:, 2].max(); SC = SP["h"] / hgt
_co = Human.co
def _scaled(self): return _co(self) * SC
Human.co = _scaled
_fit = Human.fit
def _sfit(self, p): r = _fit(self, p); return (r[0] * SC,) + tuple(r[1:])
Human.fit = _sfit
L = dict(base="middleage_caucasian_male", red=.18, beard=0., tint=(1, 1, 1), beard_col=(.02, .015, .012), hair_col=(.02, .015, .012)); L.update(SP.get("skin", {})); HC = SP.get("hair", (None,)); HCOL = SP.get("haircol", "#2a1c12"); hl = mul(lin(HCOL), .55); L["hair_col"] = hl; L["beard_col"] = hl; L["base"] = skin_png(L["base"])
px = pixels(L["base"]); pq = lin1(px[::8, ::8, :3].reshape(-1, 3)); pq = pq[(pq.sum(1) > .08)]; SKC = np.median(pq, 0) * np.array(L["tint"]); surfaces.SURF["skin_body"] = dict(a=tuple(SKC), b=tuple(SKC * .72), r=.56); print("SKIN", SKC.round(3))
if HC[0] is None and HC[-1:] != ("shadow",): L["scalp"] = L.get("scalp", 0.)
surfaces.SURF["void"] = dict(a=(.004, .004, .005), b=(.002, .002, .003), r=.95)
W = Wardrobe(h, seed=SP.get("seed", 3) % 97); W.sp = SP; SP["dress"](W); b = W.b; names = b.names
print("CUT %.0fs" % (time.time() - T0), "height %.3f" % b.P[:, 2].max())

mats = {}; obs = []; tri = 0; rep = []; extra_bones = {**getattr(W, "bones", {}), **getattr(W, "xbones", {})}
allnames = names + list(extra_bones)
for n, (s, m, keep, orn) in W.out.items():
    if not np.isfinite(s.P).all(): raise SystemExit("BROKEN PART " + n)
    if m not in mats: mats[m] = surfaces.make(m)
    ob, used = mesh(n, s.P, s.faces, mat=mats[m]); WW = s.W[used]; skin(ob, names if WW.shape[1] == len(names) else (allnames + [""] * 99)[:WW.shape[1]], WW); E = (s.E if s.E is not None else np.full(len(s.P), 9.))[used]; at = {"_edge": np.minimum(1, E / .03)}
    if orn is not None: O_ = np.asarray(orn)[used]; at["_ou"], at["_ov"] = O_[:, 0], O_[:, 1]
    nt = sum(len(f) - 2 for f in s.faces)
    if keep < 1 and nt > 60:       # thinned to what the camera can see, its marks carried along
        for nme, v in at.items():
            g = ob.vertex_groups.new(name=nme)
            for i, e in enumerate(v): g.add([i], float(e), "REPLACE")
        md = ob.modifiers.new("d", "DECIMATE"); md.ratio = keep * SP.get("detail", 1.0); md.use_collapse_triangulate = True; bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier="d")
        for nme in at: gi = ob.vertex_groups[nme].index; at[nme] = np.array([next((x.weight for x in v.groups if x.group == gi), 0.0) for v in ob.data.vertices])
        for nme in list(at): ob.vertex_groups.remove(ob.vertex_groups[nme])
    for nme, v in at.items(): a = ob.data.attributes.new(nme[1:], "FLOAT", "POINT"); a.data.foreach_set("value", np.asarray(v, np.float32))
    lost = sum(not any(ob.vertex_groups[g.group].name in allnames for g in v.groups) for v in ob.data.vertices)
    if lost: print("LOOSE", n, lost, "of", len(ob.data.vertices), "nan", int(np.isnan(WW).any(1).sum()), "sum", WW.sum(1).min(), WW.sum(1).max(), WW.shape)
    t = sum(len(p.vertices) - 2 for p in ob.data.polygons); tri += t; rep.append((t, n)); obs.append(ob)
print("OUTFIT TRIS", tri, sorted(rep)[::-1][:9])

# ------------------------------------------------------------------------------------------------ head and hair
HEAD = SP.get("head", True); small = []; head = None; hw = np.zeros((1, len(names))); hw[0, names.index("head")] = 1; EX = "expression/units/caucasian/"
if HEAD:
    KEYS = {"blink": {EX + "eye-left-closure": 1, EX + "eye-right-closure": 1}, "talk": {EX + "mouth-open": .42}, **SP.get("shapes", {})}; H2 = {k: human(x) for k, x in KEYS.items()}; keys = {k: Body(q, 0).P for k, q in H2.items()}; b0 = Body(h, 0)
    head, hu, cen = make_head(h, b0, b, L, keys, "head", SP.get("neck_low", .22 if SP["h"] < 1.4 else .13) * W.k)
    if SP.get("eyes", "brown") != "none":
        c, vt, f, fu, tie = h.fit(SYS + "/eyes/high-poly/high-poly.mhclo"); q = pixels(SYS + "/eyes/materials/%s_eye.png" % SP.get("eyes", "brown")); H_, W_ = q.shape[:2]; ok = [i for i, z in enumerate(fu) if np.mean([q[int(np.clip(vt[a][1], 0, .999) * H_), int(np.clip(vt[a][0], 0, .999) * W_), 3] for a in z]) > .5]; f = [f[i] for i in ok]; fu = [fu[i] for i in ok]; q = q[::2, ::2].copy(); q[..., :3] *= SP.get("eyek", .52); q[..., 3] = 1
        ob, u = mesh("eyes", c, f, vt, fu, tex(NAME + "_eye", save(q, NAME + "_eye"), .08)); skin(ob, names, np.repeat(hw, len(u), 0)); small.append(ob)
    for kind, i in (("brow", SP.get("brows", 1)), ("lash", SP.get("lashes", 1))):
        if not i: continue
        d, st = ("eyebrows", "eyebrow%03d" % i) if kind == "brow" else ("eyelashes", "eyelashes%02d" % i); p = f"/{d}/{st}/{st}.mhclo"; c, vt, f, fu, tie = h.fit(SYS + p); png = f"{SYS}/{d}/{st}/{st}.png"; png = dyed(png, SP.get("browcol", HCOL), NAME + "_brow", 256, .3) if kind == "brow" else png
        ob, u = mesh(kind, c, f, vt, fu, tex(NAME + "_hair_" + kind, png, .8, True, .2)); skin(ob, names, np.repeat(hw, len(u), 0)); small.append(ob); ob.shape_key_add(name="Basis")
        for sn in ["blink"] + list(SP.get("shapes", {})): sk = ob.shape_key_add(name=sn); sk.data.foreach_set("co", H2[sn].fit(SYS + p)[0][u].reshape(-1)); sk.value = 0
    def cards(n, s):
        mt = bpy.data.materials.get(NAME + "_hair_cards") or tex(NAME + "_hair_cards", dyed(STR, HCOL, NAME + "_strands", 1024 if SP.get("facetex") else 512, .8), .70, True, .25); ob, _ = mesh(n, s.P, s.faces, s.uv, s.faces, mt); ob.data.normals_split_custom_set_from_vertices([tuple(x) for x in s.hn]); skin(ob, names if s.W.shape[1] == len(names) else allnames, s.W); small.append(ob)
    if HC[0] == "fn": cards("hair", HC[1](W))
    elif HC[0] == "cards": cards("hair", tousled(b, **HC[1]))
    elif HC[0]:                 # one of MakeHuman's hair pieces, dyed
        p = f"{SYS}/hair/{HC[0]}/{HC[0]}.mhclo"; c, vt, f, fu, tie = h.fit(p); png = [q for q in glob.glob(f"{SYS}/hair/{HC[0]}/*.png") if "normal" not in q][0]
        if len(HC) > 1: c = HC[1](W, c)
        ob, u = mesh("hair", c, f, vt, fu, tex(NAME + "_hair_piece", dyed(png, "#%02x%02x%02x" % tuple(int(int(HCOL[i:i + 2], 16) * .74) for i in (1, 3, 5)), NAME + "_hair", 1024, .8), .80, True, .2)); ww = np.repeat(hw, len(u), 0); low = ss(W.nz + .05, W.nz - .12, c[u][:, 2])[:, None]; back = np.zeros_like(hw); back[0, names.index("spine_03")] = 1; skin(ob, names, ww * (1 - low) + back * low); small.append(ob)
    if SP.get("beard"): cards("beard", beard_cards(b, SP["beard"]))
print("DRESSED %.0fs" % (time.time() - T0))


def join_all(obs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1: bpy.ops.object.join()
    o = bpy.context.object; o.name = name; return o


if LOOK:
    for m_ in bpy.data.materials:
        if m_.get("lit"): next(n for n in m_.node_tree.nodes if n.type == "BSDF_PRINCIPLED").inputs["Emission Strength"].default_value = SP.get("glow", 3.0)
    sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.20, .21, .24, 1); sc.view_settings.view_transform = "AgX"; sc.view_settings.exposure = -.4
    for p, e, s_, c in (((-2, -2.5, 3), 260, 1.5, (1, .93, .84)), ((2.6, -1.5, 2), 110, 2, (.75, .85, 1)), ((1.2, 2.6, 2.6), 200, 1, (.8, .9, 1)), ((-1.8, 2.4, 2), 160, 1.5, (1, .9, .8))): l = bpy.data.lights.new("l", "AREA"); l.energy = e * SP["h"]; l.size = s_; l.color = c; o = bpy.data.objects.new("l", l); o.location = p; bpy.context.collection.objects.link(o); o.rotation_euler = (Vector((0, 0, 1.1)) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 85; H = SP.get("tall", SP["h"]); e = W.ez
    for i, (p, t, r) in enumerate((((0, -3.05 * H, H * .62), (0, 0, H * .5), (520, 900)), ((-2.0 * H, -2.3 * H, H * .7), (0, 0, H * .5), (520, 900)), ((1.2 * H, 2.8 * H, H * .7), (0, 0, H * .5), (520, 900)), ((-.55 * W.k, -1.35 * W.k, e + .03), (0, 0, e - .02), (640, 900)))):
        cam.location = p; cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); sc.render.resolution_x, sc.render.resolution_y = r; sc.render.filepath = f"{OUT}/{NAME}_{i}.png"; bpy.ops.render.render(write_still=True)
    print("LOOK DONE %.0fs" % (time.time() - T0)); sys.exit()

# ------------------------------------------------------------------------------------------------ textures
outfit = join_all(obs, "outfit"); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0015, area_weight=.3, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0018, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
md = outfit.modifiers.new("tri", "TRIANGULATE"); md.keep_custom_normals = True; bpy.ops.object.modifier_apply(modifier="tri"); B.gpu(10); lit = any("glow" in surfaces.SURF[m] for m in mats)
def bake_one(o, tag, size, emit=None): im = B.bake([o], tag, size, OUT, emit, 8); o.data.materials.clear(); o.data.materials.append(B.final(tag, im, SP.get("glow", 3.0))); o.data.polygons.foreach_set("material_index", [0] * len(o.data.polygons))
bake_one(outfit, NAME + "_outfit", TEX, lit)
if head: bake_one(head, NAME + "_face", SP.get("facetex", TEX // 2)); head.data.uv_layers.remove(head.data.uv_layers["src"])
for ob in (outfit, head):
    if ob:
        for a in [x.name for x in ob.data.attributes if x.name in ("edge", "hair", "beard", "red", "ou", "ov", "socket", "lip")]: ob.data.attributes.remove(ob.data.attributes[a])
print("BAKED %.0fs" % (time.time() - T0))

# ------------------------------------------------------------------------------------------------ bones and clips
arm = h.armature("Rig"); bpy.context.view_layer.objects.active = arm
if extra_bones:
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (hd_, tl, pa) in extra_bones.items(): e = arm.data.edit_bones.new(n); e.head = hd_; e.tail = tl; e.parent = arm.data.edit_bones[pa]
    bpy.ops.object.mode_set(mode="OBJECT")
for ob in [outfit, head] + small:
    if ob: ob.parent = arm; md = ob.modifiers.new("Armature", "ARMATURE"); md.object = arm
M = Motion(arm, W.grip, W.k); M.W = W; SP["move"](M, SP); M.done(); __import__("roster_foes").write_strikes(NAME, OUT); print("CLIPS", M.made, "%.0fs" % (time.time() - T0))
arm.rotation_euler = (0, 0, math.pi)          # the game's people face -Z
bpy.context.view_layer.update(); bpy.ops.wm.save_as_mainfile(filepath=f"{OUT}/{NAME}.blend"); tot = 0
for o in bpy.data.objects: o.select_set(o == arm or o.parent == arm); tot += sum(len(p.vertices) - 2 for p in o.data.polygons) if o.type == "MESH" else 0
p = f"{OUT}/{NAME}.glb"; bpy.ops.export_scene.gltf(filepath=p, use_selection=True, export_format="GLB", export_yup=True, export_apply=False, export_animations=True, export_animation_mode="ACTIONS", export_force_sampling=False, export_optimize_animation_size=True, export_morph=True, export_morph_normal=False, export_tangents=True, export_image_format="AUTO", export_def_bones=False, export_reset_pose_bones=True)
d = open(p, "rb").read(); n = struct.unpack("<I", d[12:16])[0]; j = json.loads(d[20:20 + n])          # hair is cut out, not blended
for m in j["materials"]:
    if "_hair_" in m["name"]: m["alphaMode"] = "MASK"; m["alphaCutoff"] = .22 if "lash" in m["name"] or "brow" in m["name"] else .34; m["doubleSided"] = True
q = json.dumps(j, separators=(",", ":")).encode(); q += b" " * (-len(q) % 4); r = d[20 + n:]; open(p, "wb").write(d[:8] + struct.pack("<I", 20 + len(q) + len(r)) + struct.pack("<I", len(q)) + d[16:20] + q + r)
print("CAST DONE", NAME, "tris", tot, "bones", len(arm.data.bones), "%.0fs" % (time.time() - T0))
