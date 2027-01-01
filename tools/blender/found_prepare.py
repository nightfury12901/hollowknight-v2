"""Free models from Sketchfab (CC-BY) and Poly Haven (CC0) made ready for the two far regions.
  blender -b --python tools/blender/found_prepare.py -- <unpacked folder> <out folder> <job> [job ...]
Every job reads <unpacked>/<name>/*.gltf and writes <out>/fd_<something>.glb: real metres, standing on y=0, few triangles,
textures no larger than asked. Who made what: assets/environments/found/CREDITS.md."""
import bpy, sys, glob, os, math, tempfile
import mathutils
from mathutils import Vector, Matrix
A = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT, JOBS = A[0], A[1], A[2:]

def load(n):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    g = glob.glob("%s/%s/*.gltf" % (SRC, n))
    if g: bpy.ops.import_scene.gltf(filepath=g[0])
    else: scan(n)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere"): bpy.data.objects.remove(o)
    return [o for o in bpy.data.objects if o.type == "MESH"]

def scan(n):      # a Megascans FBX with its pictures beside it: occlusion, roughness and metal go in one, as glTF wants
    bpy.ops.import_scene.fbx(filepath=glob.glob("%s/%s/*.fbx" % (SRC, n))[0])
    p = lambda k: glob.glob("%s/%s/*_%s.jpg" % (SRC, n, k))[0]
    m = bpy.data.materials.new(n); m.use_nodes = True; nt = m.node_tree; b = nt.nodes["Principled BSDF"]; b.inputs["Metallic"].default_value = 0
    def tex(k, raw):
        q = nt.nodes.new("ShaderNodeTexImage"); q.image = bpy.data.images.load(p(k)); q.image.colorspace_settings.name = "Non-Color" if raw else "sRGB"; return q
    nt.links.new(tex("BaseColor", False).outputs[0], b.inputs["Base Color"]); nt.links.new(tex("Roughness", True).outputs[0], b.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap"); nt.links.new(tex("Normal", True).outputs[0], nm.inputs["Color"]); nt.links.new(nm.outputs[0], b.inputs["Normal"])
    for o in bpy.data.objects:
        if o.type == "MESH": o.data.materials.clear(); o.data.materials.append(m)

def flat(ms):      # no parents, no transforms
    for o in ms:
        m = o.matrix_world.copy(); o.parent = None; o.data = o.data.copy(); o.data.transform(m); o.matrix_world = Matrix.Identity(4); o.modifiers.clear()
    for o in list(bpy.data.objects):
        if o.type != "MESH": bpy.data.objects.remove(o)

def join(ms, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in ms: o.select_set(True)
    bpy.context.view_layer.objects.active = ms[0]
    if len(ms) > 1: bpy.ops.object.join()
    o = bpy.context.view_layer.objects.active; o.name = o.data.name = name
    return o

def box(o):
    vs = [v.co for v in o.data.vertices]
    return Vector((min(v[i] for v in vs) for i in range(3))), Vector((max(v[i] for v in vs) for i in range(3)))

def seat(o, size=None, axis=None):      # stand it on the ground in the middle, `size` metres along its longest side (or an axis)
    lo, hi = box(o); d = hi - lo
    s = 1.0 if size is None else size / (max(d) if axis is None else d[axis])
    o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))))

def thin(o, n):
    t = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if t > n:
        bpy.context.view_layer.objects.active = o
        m = o.modifiers.new("d", "DECIMATE"); m.ratio = n / t; m.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier="d")

def cut(o, bad):      # take away the faces whose middle is `bad`
    import bmesh
    b = bmesh.new(); b.from_mesh(o.data)
    bmesh.ops.delete(b, geom=[f for f in b.faces if bad(f.calc_center_median())], context="FACES")
    b.to_mesh(o.data); b.free()

def shrink(px):
    for im in bpy.data.images:
        if im.size[0] > px or im.size[1] > px:
            k = px / max(im.size); im.scale(max(1, int(im.size[0] * k)), max(1, int(im.size[1] * k)))

def save(name, objs=None, anim=False, px=1024):
    shrink(px)
    bpy.ops.object.select_all(action="DESELECT")
    for o in (objs or bpy.data.objects): o.select_set(True)
    p = "%s/fd_%s.glb" % (OUT, name)
    bpy.ops.export_scene.gltf(filepath=p, use_selection=True, export_format="GLB", export_image_format="JPEG" , export_jpeg_quality=88, export_animations=anim, export_apply=not anim, export_animation_mode="ACTIONS")
    t = sum(len(q.vertices) - 2 for o in (objs or bpy.data.objects) if o.type == "MESH" for q in o.data.polygons)
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in (objs or bpy.data.objects):
        if o.type == "MESH":
            a, b = box(o); lo = Vector(map(min, lo, a)); hi = Vector(map(max, hi, b))
    print("FD", name, t, "tris", [round(x, 2) for x in hi - lo], round(os.path.getsize(p) / 1e6, 1), "MB")

def one(src, name, size, n, px=1024, axis=None, bad=None, spin=0.0, drop=()):
    ms = [o for o in load(src) if not any(m and m.name in drop for m in o.data.materials)]
    flat(ms); o = join(ms, name)
    if bad: seat(o); cut(o, bad(o))
    seat(o, size, axis)
    if spin: o.data.transform(Matrix.Rotation(math.radians(spin), 4, "Z"))
    thin(o, n)
    save(name, [o], px=px)

def pieces(src, name, scale, group=None, unit=False, n=4000):      # many things in one file, each its own mesh
    ms = load(src); flat(ms); out = []
    for i, o in enumerate(ms):
        lo, hi = box(o)
        if unit: seat(o, 1.0)
        else: seat(o); o.data.transform(Matrix.Scale(scale, 4))
        thin(o, n); o.name = o.data.name = "%s_%02d" % (name, i)
        a, b = box(o); print("   ", o.name, [round(x, 2) for x in b - a], len(o.data.polygons), [m.name for m in o.data.materials])
        out.append(o)
    save(name, out)

def cliff(_):
    ms = load("coastal_cliff_01"); flat(ms); o = join(ms, "cliff"); seat(o)
    import bmesh
    lo, hi = box(o); w = (hi.x - lo.x) / 3
    for k in range(3):
        c = o.copy(); c.data = o.data.copy(); bpy.context.scene.collection.objects.link(c); c.name = c.data.name = "cliff_%s" % "abc"[k]
        x0 = lo.x + w * k; cut(c, lambda f: f.x < x0 - .5 or f.x > x0 + w + .5); seat(c); thin(c, 9000)
        save("cliff_" + "abc"[k], [c], px=2048)

def animated(src, name, size, n, keep, px=1024):
    ms = load(src); arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    for o in ms:
        if len(o.data.polygons) > n:
            bpy.context.view_layer.objects.active = o
            m = o.modifiers.new("d", "DECIMATE"); m.ratio = n / len(o.data.polygons)
            while o.modifiers.find("d") > 0: bpy.ops.object.modifier_move_up(modifier="d")
            bpy.ops.object.modifier_apply(modifier="d")
    save(name, None, anim=True, px=px)

def bell(o):
    lo, hi = box(o); h = hi.z - lo.z
    r = {}
    for v in o.data.vertices:
        k = int((v.co.z - lo.z) / h * 24); r.setdefault(k, []).append(max(abs(v.co.x), abs(v.co.y)))
    print("   bell widths", [round(max(r[k]), 2) for k in sorted(r)])
    return lambda c: c.z > lo.z + h * 0.80 or max(abs(c.x), abs(c.y)) > 1.75 and c.z > lo.z + h * .5

def diver(o):
    lo, hi = box(o); h = hi.z - lo.z
    return lambda c: c.z < lo.z + h * 0.235 and (c.xy.length > h * 0.17) or c.z < lo.z + h * 0.17

J = {
    "rowboat": lambda: one("old_rowboat", "rowboat", 4.6, 6000),
    "cart": lambda: one("dirty_broken_cart", "cart", 3.6, 4000),
    "grindstone": lambda: one("medieval_grindstone", "grindstone", 1.5, 3000),
    "bellow": lambda: one("medieval_bellow", "bellow", 3.4, 7300),
    "hammer": lambda: one("cross_pein_hammer", "hammer", 0.42, 2200, 512),
    "lavarock": lambda: one("dark_rock_with_lava", "lavarock", 2.0, 5000),
    "monk": lambda: one("hooded_figure_statue", "monk", 5.2, 19900, 2048, axis=2),
    "queen": lambda: one("gothic_statue", "queen", 4.6, 28000, 2048, axis=2),
    "icefall": lambda: one("ice_cliff_uhupbgxfa", "icefall", 12.0, 15000, 2048, axis=2),
    "icewall": lambda: one("ice_cliff_veipbcmcb", "icewall", 12.0, 13000, 2048, axis=2),
    "tundra": lambda: one("large_tundra_rock_formation", "tundra", 36.9, 4300, 2048),
    "blocks": lambda: one("namaqualand_cliff_01", "blocks", 8.3, 12000, 2048),
    "crack": lambda: one("namaqualand_cliff_02", "crack", 20.2, 16000, 2048),
    "face_a": lambda: one("rock_face_01", "face_a", 4.95, 9000, 2048),
    "face_b": lambda: one("rock_face_02", "face_b", 2.7, 9000, 2048),
    "bell": lambda: one("bell_near_udzo_monastery", "bell", 2.0, 12000, bad=bell, axis=2),
    "diver": lambda: one("deep_sea_diver", "diver", 1.95, 16000, bad=diver, axis=2),
    "helmet": lambda: one("rusty_diving_helmet_-_4096px2", "helmet", 0.46, 9000),
    "crown": lambda: one("king_gustav_vasas_helmet_with_a_gilt_crown", "crown", 0.5, 14000),
    "throne": lambda: one("medieval_gothic_wooden_throne", "throne", 3.0, 18000, axis=2),
    "tubes": lambda: one("coral_piece", "tubes", 1.0, 5000, drop=("planes",)),
    "shore": lambda: one("coast_land_rocks_02", "shore", 10.4, 14000, 2048),
    "pinnace": lambda: one("ship_pinnace", "pinnace", 39.8, 70000, drop=("ship_pinnace_sails",)),
    "corals": lambda: pieces("soft_coral_set", "corals", 1.0, unit=True, n=1400),
    "tools": lambda: pieces("medieval_tools_set", "tools", 0.8),
    "cliff": lambda: cliff(0),
    "hound": lambda: animated("hell_hound", "hound", 1, 9000, None),
    "shark": lambda: animated("animated_frilled_shark", "shark", 1, 9000, None),
    "angler": lambda: animated("zorag_-_mutant_angler_fish_-_rigged_and_animated", "angler", 1, 9000, None),
}
for j in JOBS:
    try: J[j]()
    except Exception as e:
        import traceback; traceback.print_exc(); print("FD FAIL", j, e)
