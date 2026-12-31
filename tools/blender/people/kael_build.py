"""Kael Varyn, final model: body, face, hair, outfit, textures, skeleton. Run:
blender -b --factory-startup --python tools/blender/people/kael_build.py -- <texture size> <out dir>"""
import sys, os, time, math
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import bpy; bpy.ops.wm.read_factory_settings(use_empty=True)
from kael_outfit import *
from kael_body import MACROS, FACE
from hair import tied
import kael_outfit, surfaces
from skin import make_head, SKIN_KAEL
TEX, OUT = int(sys.argv[-2]), os.path.abspath(sys.argv[-1]); os.makedirs(OUT, exist_ok=True); T0 = time.time()
#SKIN = MH + "/skins02_cc0/skins/mindfront_aksel_skin/Aksel_Skin_"; SKIN2 = SYS + "/skins/middleage_caucasian_male/middleage_lightskinned_male_diffuse.png"
h, b, parts, (CG, CC) = build(); names = b.names; print("shapes %.0fs" % (time.time() - T0))

# -- skeleton, with sockets and cape bones -------------------------------------------------------------------
arm = h.armature("KaelRig"); bpy.context.view_layer.objects.active = arm; bpy.ops.object.mode_set(mode="EDIT"); eb = arm.data.edit_bones
CAPE = []
for c, cn in enumerate("lcr"):
    u = (0.8, 0, -0.8)[c]; j = round((u + 1) / 2 * (CG.shape[1] - 1)); prev = eb["spine_03"]
    for k in range(5):
        v = lambda t: CG[min(CG.shape[0] - 1, round(np.clip(t, 0, 1) * (CG.shape[0] - 1))), j]
        e = eb.new(f"cape_{cn}_{k + 1}"); e.head = v(k / 5); e.tail = v((k + 1) / 5); e.parent = prev; e.use_connect = k > 0; e.roll = 0; prev = e; CAPE.append(e.name)
for q in "lr":        # sword and off-hand sockets, in the palm
    H = eb["hand_" + q]; mid = eb["middle_01_" + q]; pk, ix = eb["pinky_01_" + q].head, eb["index_01_" + q].head; pal = (ix - pk).normalized(); f = (mid.head - H.head).normalized(); n = pal.cross(f).normalized() * (1 if q == "l" else -1)
    th = (eb["thumb_02_" + q].head - H.head); n = n if n.dot(th) > 0 else -n
    e = eb.new("grip_" + q); e.head = H.head.lerp(mid.head, .82) + n * .027; e.tail = e.head + pal * .08; e.parent = H; e.use_connect = False
bpy.ops.object.mode_set(mode="OBJECT")
allnames = names + CAPE

# -- game mesh: every part thinned to what the camera can see ---------------------------------------------------
KEEP = {"trousers": .30, "sleeve": .30, "coat": .20, "coat_lap": .26, "coat_trim": .4, "trim_": .4, "glove": .32, "mantle": .42, "skirt_trim": .5, "skirt_": .60, "bracer_l": .28, "bracer_r": .28, "bracer_trim": .35, "bracer_strap": .35, "vambrace_": .5, "vambrace_rim": .4, "cop": .7, "gaunt": .5, "gaunt_rim": .4,
    "boot_l": .34, "boot_r": .34, "boot_foot": .6, "boot_strap": .4, "boot_cuff": .4, "greave": .4, "armwrap": .35, "toecap": .8, "belt": .34, "belt_low": .7, "harness": .36, "harness_ring": 1, "pauldron_": .62, "pauldron_rim": .5, "knee": .62, "sole": .8, "boot_buckle": .6, "bracer_buckle": .4, "cuirass_": .24, "cuirass_rim": .36, "hood": .6, "tabard": .8, "fingers": .30}
mats = {k: surfaces.make(k) for k in surfaces.SURF}; obs = []; tri = 0; report = []
for n, (s, m) in parts.items():
    if not s.faces: print("EMPTY", n); continue
    if not np.isfinite(s.P).all(): raise SystemExit("BROKEN PART " + n)
    ob, used = mesh(n, s.P, s.faces, mat=mats[m]); skin(ob, names, s.W[used]); E = (s.E if s.E is not None else np.full(len(s.P), 9.))[used]
    ob.vertex_groups.new(name="_edge"); g = ob.vertex_groups["_edge"]
    for i, e in enumerate(E): g.add([i], float(min(1, e / .03)), "REPLACE")
    O_ = kael_outfit.ORN.get(n)
    if O_ is not None:
        O_ = np.asarray(O_)[used]
        for q_, nme in enumerate(("_ou", "_ov")):
            g2 = ob.vertex_groups.new(name=nme)
            for i, e in enumerate(O_[:, q_]): g2.add([i], float(e), "REPLACE")
    k = max((q for q in KEEP if n.startswith(q)), key=len, default=None); r = KEEP[k] if k else 1.0
    if r < 1:
        md = ob.modifiers.new("d", "DECIMATE"); md.ratio = r; md.use_collapse_triangulate = True; bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier="d")
    t = sum(len(p.vertices) - 2 for p in ob.data.polygons); tri += t; report.append((t, n)); obs.append(ob)
    g = ob.vertex_groups["_edge"]; a = ob.data.attributes.new("edge", "FLOAT", "POINT"); gi = g.index
    a.data.foreach_set("value", [next((x.weight for x in v.groups if x.group == gi), 0.0) for v in ob.data.vertices]); ob.vertex_groups.remove(g)
    for nme in ("_ou", "_ov"):
        g2 = ob.vertex_groups.get(nme)
        if g2 is None: continue
        a = ob.data.attributes.new(nme[1:], "FLOAT", "POINT"); a.data.foreach_set("value", [next((x.weight for x in v.groups if x.group == g2.index), 0.0) for v in ob.data.vertices])
    for nme in ("_ou", "_ov"):
        if ob.vertex_groups.get(nme): ob.vertex_groups.remove(ob.vertex_groups[nme])
print("OUTFIT TRIS", tri, sorted(report)[::-1][:14])
# cape
G2 = grid(CG, np.zeros(CG.shape[:2] + (1,))); cw = np.concatenate([np.zeros((len(G2.P), len(names))), CC.reshape(-1, 15)], 1); cv = np.repeat(np.linspace(0, 1, CG.shape[0]), CG.shape[1]); hold = ss(.10, 0, cv)[:, None]; cw *= 1 - hold; cw[:, names.index("spine_03")] += hold[:, 0]
G2.W = cw; G2.E = None; cs_ = G2.thick(.0035, back=True); cape, used = mesh("cape", cs_.P, cs_.faces, mat=mats["crimson"]); skin(cape, allnames, cs_.W[used]); a = cape.data.attributes.new("edge", "FLOAT", "POINT"); a.data.foreach_set("value", np.minimum(1, cs_.E / .03)); co_ = kael_outfit.capeorn(np.tile(np.linspace(0, 1, CG.shape[1]), CG.shape[0]), np.repeat(np.linspace(1, 0, CG.shape[0]), CG.shape[1])); co_ = np.concatenate([co_, co_ * 0])[np.array(used)]
for q_, nme in enumerate(("ou", "ov")): a = cape.data.attributes.new(nme, "FLOAT", "POINT"); a.data.foreach_set("value", co_[:, q_].astype(np.float32))
obs.append(cape)
bpy.ops.object.select_all(action="DESELECT")
for o in obs: o.select_set(True)
bpy.context.view_layer.objects.active = obs[0]; bpy.ops.object.join(); outfit = bpy.context.object; outfit.name = "KaelOutfit"
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=math.radians(62), island_margin=.0012, area_weight=.3, scale_to_bounds=False); bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale(); bpy.ops.uv.pack_islands(margin=.0014, rotate=True); bpy.ops.object.mode_set(mode="OBJECT")
print("uv %.0fs" % (time.time() - T0))

# -- head ------------------------------------------------------------------------------------------------------------
EX = "expression/units/caucasian/"
b0 = Body(h, 0); b1 = b      # the face keeps the base mesh's own edge flow; clothes were cut from the finer one
def face(extra): d = dict(FACE); d.update(extra); return Body(Human(MACROS, d), 0).P
keys = {"blink": face({EX + "eye-left-closure": 1, EX + "eye-right-closure": 1}), "effort": face({EX + "eyebrows-left-down": .8, EX + "eyebrows-right-down": .8, EX + "eye-left-slit": .45, EX + "eye-right-slit": .45, EX + "nose-compression": .35, EX + "mouth-retraction": .45, EX + "mouth-compression": .4}),
    "pain": face({EX + "eye-left-closure": .7, EX + "eye-right-closure": .7, EX + "eyebrows-left-inner-up": .4, EX + "eyebrows-right-inner-up": .4, EX + "mouth-open": .35, EX + "mouth-retraction": .6, EX + "nose-left-elevation": .4, EX + "nose-right-elevation": .4}), "talk": face({EX + "mouth-open": .5}),
    "grief": face({EX + "eyebrows-left-inner-up": .85, EX + "eyebrows-right-inner-up": .85, EX + "eye-left-closure": .28, EX + "eye-right-closure": .28, EX + "mouth-depression": .55, EX + "mouth-compression": .25}),
    "stern": face({EX + "eyebrows-left-down": .65, EX + "eyebrows-right-down": .55, EX + "eye-left-slit": .35, EX + "eye-right-slit": .30, EX + "mouth-compression": .55, EX + "nose-compression": .15})}
head, hu, cen = make_head(h, b0, b, SKIN_KAEL, keys, "KaelHead"); names = b.names; dst = head.data.uv_layers["UVMap"]

# -- baking --------------------------------------------------------------------------------------------------------------
sc = bpy.context.scene; sc.render.engine = "CYCLES"; pr = bpy.context.preferences.addons["cycles"].preferences
for kind in ("OPTIX", "CUDA"):
    try:
        pr.compute_device_type = kind; pr.get_devices()
        for dv in pr.devices: dv.use = dv.type == kind
        sc.cycles.device = "GPU"; break
    except Exception as e: print("no", kind, e)
sc.cycles.samples = 12; sc.cycles.use_denoising = False
def bake(ob, tag, size):
    res = {}; bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob; ms = [s.material for s in ob.material_slots]
    for what in ("color", "orm", "normal"):
        img = bpy.data.images.new(f"{tag}_{what}", size, size, alpha=False, float_buffer=False); img.colorspace_settings.name = "sRGB" if what == "color" else "Non-Color"; nodes = []; undo = []
        for mt in ms: n = mt.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; mt.node_tree.nodes.active = n; nodes.append((mt, n))
        if what != "normal": undo = [surfaces.tap(mt, what) for mt in ms]
        bpy.ops.object.bake(type="NORMAL" if what == "normal" else "EMIT", margin=12, use_clear=True)
        for u in undo: u()
        for mt, n in nodes: mt.node_tree.nodes.remove(n)
        img.filepath_raw = f"{OUT}/{tag}_{what}.png"; img.file_format = "PNG"; img.save(); res[what] = img; print("  baked", tag, what, "%.0fs" % (time.time() - T0))
    return res
def final(tag, im_, sss=False):
    m = bpy.data.materials.new(tag); m.use_nodes = True; g = surfaces.G(m); bs = g.n["Principled BSDF"]; t = {}
    for w in im_: n = g.add("TexImage"); n.image = im_[w]; t[w] = n
    g.link(t["color"].outputs[0], bs.inputs["Base Color"]); s = g.add("SeparateColor"); g.link(t["orm"].outputs[0], s.inputs[0]); g.link(s.outputs[1], bs.inputs["Roughness"]); g.link(s.outputs[2], bs.inputs["Metallic"]); n = g.add("NormalMap"); g.link(t["normal"].outputs[0], n.inputs[1]); g.link(n.outputs[0], bs.inputs["Normal"]); return m
for o in (outfit,): md = o.modifiers.new("tri", "TRIANGULATE"); md.keep_custom_normals = True; bpy.context.view_layer.objects.active = o; bpy.ops.object.modifier_apply(modifier="tri")
def rot(ob, tag, size):
    """The fragment's road through him, in uv space: red = the vein, green = how far along it lies (0 left hand, .6 shoulder, 1 the eyes)."""
    P_ = np.empty(len(ob.data.vertices) * 3, np.float32); ob.data.vertices.foreach_get("co", P_); P_ = P_.reshape(-1, 3); arm_ = {g.index for g in ob.vertex_groups if g.name.endswith("_l") and g.name.startswith(("upperarm", "lowerarm", "hand", "thumb", "index", "middle", "ring", "pinky"))}; wa = np.array([sum(x.weight for x in v.groups if x.group in arm_) for v in ob.data.vertices])
    sh, ti = np.array(b.sh["l"]), np.array(b.wr["l"]) * 1.0; ti = ti + (ti - np.array(b.el["l"])) * .55; ax = ti - sh; u_ = np.clip(((P_ - sh) @ ax) / (ax @ ax), 0, 1); ey = np.array([.02, sh[1] - .12, b.J("l-eye")[2]]); far = .60 + .40 * np.linalg.norm(P_ - sh, axis=1) / np.linalg.norm(ey - sh); o = np.where(wa > .5, .60 * (1 - u_), np.where(P_[:, 2] < sh[2] - .22, 2., far)); at = ob.data.attributes.new("rot", "FLOAT", "POINT"); at.data.foreach_set("value", np.clip(o / 1.2, 0, 1).astype(np.float32))
    m = bpy.data.materials.new("rot"); m.use_nodes = True; g = surfaces.G(m); co = g.add("TexCoord").outputs["Object"]; ad = g.add("VectorMath", operation="ADD"); cx = g.add("CombineXYZ"); [g.link(g.math("MULTIPLY", g.noise(co, 26, 4, .65, v_), .05), cx.inputs[i]) for i, v_ in enumerate(((1, 1, 1), (1.3, .9, 1.1), (.8, 1.2, 1.3)))]; g.link(co, ad.inputs[0]); g.link(cx.outputs[0], ad.inputs[1]); tot = None
    wide = 1.9 if "outfit" in tag else 1.
    for sc_, w_, k_ in ((19, .055 * wide, 1.), (46, .085 * wide, .55)):
        v = g.add("TexVoronoi", feature="DISTANCE_TO_EDGE"); v.inputs["Scale"].default_value = sc_; g.link(ad.outputs[0], v.inputs["Vector"]); f = g.math("MULTIPLY", g.math("SUBTRACT", 1.0, g.ramp(v.outputs[0], 0, w_)), k_); tot = f if tot is None else g.math("MAXIMUM", tot, f)
    tot = g.math("MULTIPLY", tot, g.ramp(g.noise(co, 13, 3, .6), .34, .60)); c = g.add("CombineColor"); g.link(tot, c.inputs[0]); g.link(g.add("Attribute", attribute_name="rot").outputs["Fac"], c.inputs[1]); e = g.add("Emission"); g.link(c.outputs[0], e.inputs[0]); g.link(e.outputs[0], next(n for n in g.n if n.type == "OUTPUT_MATERIAL").inputs[0])
    img = bpy.data.images.new(tag, size, size, alpha=False); img.colorspace_settings.name = "Non-Color"; n = m.node_tree.nodes.new("ShaderNodeTexImage"); n.image = img; m.node_tree.nodes.active = n; keep = [s.material for s in ob.material_slots]
    for s in ob.material_slots: s.material = m
    bpy.ops.object.select_all(action="DESELECT"); ob.select_set(True); bpy.context.view_layer.objects.active = ob; bpy.ops.object.bake(type="EMIT", margin=8, use_clear=True); img.filepath_raw = f"{OUT}/{tag}.png"; img.file_format = "PNG"; img.save()
    for s, x in zip(ob.material_slots, keep): s.material = x
    ob.data.attributes.remove(ob.data.attributes["rot"])
rot(outfit, "kael_outfit_rot", max(1024, TEX // 2)); rot(head, "kael_skin_rot", max(1024, TEX // 2))
oi = bake(outfit, "kael_outfit", TEX); hi_ = bake(head, "kael_skin", TEX)
outfit.data.materials.clear(); outfit.data.materials.append(final("kael_outfit", oi)); outfit.data.polygons.foreach_set("material_index", [0] * len(outfit.data.polygons)); head.data.materials.clear(); head.data.materials.append(final("kael_skin", hi_)); head.data.uv_layers.remove(head.data.uv_layers["src"])
for ob in (outfit, head):
    for a in [x.name for x in ob.data.attributes if x.name in ("edge", "hair", "beard", "red", "ou", "ov", "socket", "lip")]: ob.data.attributes.remove(ob.data.attributes[a])

# -- eyes, lashes, brows, hair ---------------------------------------------------------------------------------------------
def tex(n, p, r, a=False, tint=None):
    m = bpy.data.materials.new(n); m.use_nodes = True; g = surfaces.G(m); q = g.n["Principled BSDF"]; q.inputs["Roughness"].default_value = r; t = g.add("TexImage"); t.image = bpy.data.images.load(os.path.abspath(p)); g.link(t.outputs[0], q.inputs["Base Color"])
    if a: g.link(t.outputs[1], q.inputs["Alpha"])
    return m
hw = np.zeros((1, len(names))); hw[0, names.index("head")] = 1; small = []
kh = {k: None for k in keys}; H2 = {k: Human(MACROS, {**FACE, **x}) for k, x in {"blink": {EX + "eye-left-closure": 1, EX + "eye-right-closure": 1}, "effort": {EX + "eyebrows-left-down": .8, EX + "eyebrows-right-down": .8, EX + "eye-left-slit": .45, EX + "eye-right-slit": .45}}.items()}
for n, p, t, r in (("kael_eyes", "/eyes/high-poly/high-poly.mhclo", SYS + "/eyes/materials/grey_eye.png", .07), ("kael_brows", "/eyebrows/eyebrow009/eyebrow009.mhclo", SYS + "/eyebrows/eyebrow009/eyebrow009.png", .7), ("kael_lashes", "/eyelashes/eyelashes01/eyelashes01.mhclo", SYS + "/eyelashes/eyelashes01/eyelashes01.png", .7)):
    c, vt, f, fu, tie = h.fit(SYS + p)
    if n == "kael_eyes":      # the clear cornea shell is left out: the gloss does its work
        im_ = bpy.data.images.load(os.path.abspath(t)); W_, H_ = im_.size; px = np.array(im_.pixels[:]).reshape(H_, W_, -1); ok = [i for i, q in enumerate(fu) if np.mean([px[int(np.clip(vt[a][1], 0, .999) * H_), int(np.clip(vt[a][0], 0, .999) * W_), 3] for a in q]) > .5]; print("eye faces", len(f), len(ok)); f = [f[i] for i in ok]; fu = [fu[i] for i in ok]
        px[..., :3] *= np.array([.40, .37, .36]); ei = bpy.data.images.new("kael_eye_color", W_, H_, alpha=False); ei.pixels = px.reshape(-1).tolist(); t = OUT + "/kael_eye_color.png"; ei.filepath_raw = t; ei.file_format = "PNG"; ei.save()
        lum = px[..., :3].mean(2) / .38; iris = bpy.data.images.new("kael_iris", W_, H_, alpha=False); im2 = np.ones_like(px); im2[..., :3] = np.clip((.62 - lum) / .25, 0, 1)[..., None] * np.clip((lum - .10) / .10, 0, 1)[..., None]; iris.pixels = im2.reshape(-1).tolist(); iris.filepath_raw = OUT + "/kael_iris.png"; iris.file_format = "PNG"; iris.save()
    if n == "kael_brows":     # as dark as his hair
        im_ = bpy.data.images.load(os.path.abspath(t)); px = np.array(im_.pixels[:]).reshape(-1, 4); px[:, :3] *= np.array([.36, .32, .30]); ei = bpy.data.images.new("kael_brow_color", *im_.size, alpha=True); ei.alpha_mode = "CHANNEL_PACKED"; ei.pixels = px.reshape(-1).tolist(); t = OUT + "/kael_brow_color.png"; ei.filepath_raw = t; ei.file_format = "PNG"; ei.save()
    ob, u = mesh(n, c, f, vt, fu, tex(n, t, r, n != "kael_eyes")); skin(ob, names, np.repeat(hw, len(u), 0)); small.append(ob)
    if n != "kael_eyes":
        ob.shape_key_add(name="Basis")
        for k in H2: sk = ob.shape_key_add(name=k); sk.data.foreach_set("co", H2[k].fit(SYS + p)[0][u].reshape(-1)); sk.value = 0
hs = tied(b, seed=4); hob, hu_ = mesh("kael_hair", hs.P, hs.faces, hs.uv, hs.faces, tex("kael_hair", os.path.join(HERE, "../../../assets/blender_sources/kael_v3/hair_strands.png"), .72, True)); at_ = hob.data.color_attributes.new("Color", "BYTE_COLOR", "POINT"); at_.data.foreach_set("color", np.stack([hs.streak, 0 * hs.streak, 0 * hs.streak, 1 + 0 * hs.streak], 1).astype(np.float32).reshape(-1)); hob.data.color_attributes.active_color = at_; hob.data.normals_split_custom_set_from_vertices([tuple(x) for x in hs.hn]); skin(hob, names, hs.W); small.append(hob)
for ob in [outfit, head] + small: ob.parent = arm; md = ob.modifiers.new("Armature", "ARMATURE"); md.object = arm
for ob in [outfit, head] + small: print("TRIS %-14s %6d" % (ob.name, sum(len(p.vertices) - 2 for p in ob.data.polygons)))
print("BONES", len(arm.data.bones)); bpy.ops.wm.save_as_mainfile(filepath=OUT + "/kael_v3.blend"); print("BUILD DONE %.0fs" % (time.time() - T0))
