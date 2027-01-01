# The boots the first Kael mended: one pair, old brown leather, turned cuffs, a strap, a stitched welt and a heel.
# blender -b --factory-startup --python tools/blender/build_boots.py -- assets/props/old_boots.glb
import bpy, bmesh, math, sys
from mathutils import Vector, noise
out = sys.argv[sys.argv.index("--") + 1]
bpy.ops.wm.read_factory_settings(use_empty=True)
def mat(n, c, r):
    m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*c, 1); b.inputs["Roughness"].default_value = r; return m
HIDE, DARK, SOLE, STEEL = mat("hide", (.085, .043, .020), .62), mat("dark", (.035, .019, .011), .75), mat("sole", (.022, .015, .011), .85), mat("buckle", (.32, .27, .18), .4)
def loft(rings, m, seg=36, cap=True, crease=0.):
    bm = bmesh.new(); vs = []
    for ring in rings: vs.append([bm.verts.new(p) for p in ring])
    for a, b in zip(vs, vs[1:]):
        for i in range(seg): bm.faces.new((a[i], a[(i + 1) % seg], b[(i + 1) % seg], b[i]))
    if cap: bm.faces.new(vs[-1]); 
    bm.normal_update(); me = bpy.data.meshes.new("b"); bm.to_mesh(me); bm.free()
    for f in me.polygons: f.use_smooth = True
    me.materials.append(m); o = bpy.data.objects.new("b", me); bpy.context.collection.objects.link(o); return o
def oval(c, u, v, ru, rv, n=36, sq=2.0, f=None):
    r = []
    for i in range(n):
        a = math.tau * i / n; x, y = math.cos(a), math.sin(a); k = (abs(x) ** sq + abs(y) ** sq) ** (-1 / sq)
        p = c + u * (x * k * ru) + v * (y * k * rv); r.append(p if f is None else f(p, a))
    return r
def boot(side):
    parts = []; X, Y, Z = Vector((1, 0, 0)), Vector((0, 1, 0)), Vector((0, 0, 1))
    def worn(p, a):   # folds at the ankle, dents
        z = p.z; amp = .0055 * math.exp(-((z - .125) / .045) ** 2) + .0028
        d = Vector((p.x, p.y - (.035 if z > .1 else 0), 0)); d = d.normalized() if d.length > 1e-5 else X
        return p + d * (amp * math.sin(z * 210 + 2.2 * math.sin(a * 2 + side)) + .004 * noise.noise(p * 22 + Vector((side * 3, 0, 0))))
    # foot: along -y (the toe), rings standing up; then the shaft
    foot = []
    for i in range(23):   # from the toe back to the heel
        t = i / 22; y = -.195 + .275 * t
        w = .047 * (1 - (max(0, .30 - t) / .30) ** 2.3) ** .5 if t < .30 else .047 - .013 * math.sin(min(1, (t - .30) / .45) * math.pi) + (-.004 if t > .8 else 0)
        if t > .92: w *= (1 - ((t - .92) / .08) ** 2 * .55)
        h = .030 + .034 * min(1, t / .42) ** .8 + .042 * max(0, min(1, (t - .40) / .3))
        w = max(w, .014); h = max(h * (.62 + .38 * min(1, (t / .16)) ** .5), .012)
        x = side * .010 * math.cos(t * 2.4)
        foot.append(oval(Vector((x, y, .022 + h * .5)), X, Z, w, h * .5, sq=2.35, f=worn))
    parts.append(loft([[foot[0][0].lerp(foot[0][18], .5)] * 36] and foot, HIDE))
    shaft = []
    for i in range(30):
        t = i / 29; z = .075 + .215 * t; lean = .010 * math.sin(side * 1.7 + t * 2)
        shaft.append(oval(Vector((lean, .030 + .006 * t, z - (.012 * t * side * .3))), X, Y, .046 + .012 * t ** 1.4, .052 + .012 * t ** 1.2, f=worn))
    parts.append(loft(shaft, HIDE, cap=False))
    inner = [oval(Vector((.010 * math.sin(side * 1.7 + 2), .036, z)), X, Y, r, r + .006, f=worn) for z, r in ((.290, .053), (.270, .046), (.22, .037), (.17, .034))]
    parts.append(loft(inner, DARK))
    cuff = []
    for k, (dz, g) in enumerate([(.0, -.003), (.006, .003), (.003, .009), (-.012, .011), (-.040, .012), (-.047, .009), (-.046, .003)]):
        cuff.append(oval(Vector((.010 * math.sin(side * 1.7 + 2), .036, .288 + dz)), X, Y, .056 + g, .062 + g, f=lambda p, a: p + Vector((0, 0, .006 * math.sin(a * 2 + side) + .003 * math.sin(a * 7)))))
    parts.append(loft(cuff, DARK, cap=False))
    welt = lambda z, g: [Vector((side * .010 * math.cos((i / 48 if i < 24 else (47 - i) / 48) * 4.8), 0, 0)) for i in range(0)]
    def outline(z, g, n=36):
        r = []
        for i in range(n):
            a = math.tau * i / n; y = -.058 + math.sin(a) * (.140 + g); t = (y + .198) / .28
            w = (.050 - .014 * math.sin(max(0, min(1, (t - .32) / .45)) * math.pi)); r.append(Vector((side * .010 * math.cos(t * 2.4) + math.cos(a) * (w + g) * (1.0 if abs(math.cos(a)) > .2 else 1.0), y, z)))
        return r
    parts.append(loft([outline(.008, .002), outline(.010, .006), outline(.019, .006), outline(.021, .000)], SOLE))
    heel = [[Vector((p.x * .92, max(p.y, .012), z)) for p in outline(z, .002)] for z in (.0, .010)]
    parts.append(loft(heel, SOLE))
    strap = [oval(Vector((0, .016, .108)), X, (Y * .86 - Z * .36).normalized(), .052 + g, .062 + g) for g in ()]
    def band(w, g): return oval(Vector((0, .012, .112 + w)), X, (Y * .90 - Z * .30).normalized(), .0525 + g, .064 + g)
    parts.append(loft([band(-.010, .001), band(-.009, .005), band(.009, .005), band(.010, .001)], DARK, cap=False))
    bpy.ops.mesh.primitive_torus_add(major_radius=.012, minor_radius=.0022, location=(side * .058, .010, .113), rotation=(0, math.pi / 2, 0), major_segments=20, minor_segments=8)
    b = bpy.context.object; b.data.materials.append(STEEL); parts.append(b)
    for o in parts:
        o.select_set(True)
    bpy.context.view_layer.objects.active = parts[0]; bpy.ops.object.join(); o = bpy.context.object
    o.location = (side * .075, side * .012, 0); o.rotation_euler = (0, 0, side * .16); o.name = "Boot"; bpy.ops.object.select_all(action="DESELECT"); return o
bs = [boot(-1), boot(1)]
for o in bs: o.select_set(True)
bpy.context.view_layer.objects.active = bs[0]; bpy.ops.object.join()
bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode="OBJECT")
bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_apply=True)
# a look at it
sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE" if "BLENDER_EEVEE" in [e.identifier for e in type(sc.render).bl_rna.properties["engine"].enum_items] else "BLENDER_EEVEE_NEXT"
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); sc.collection.objects.link(cam); cam.location = (.55, -.65, .5); cam.rotation_euler = (Vector((0, -.03, .12)) - cam.location).to_track_quat("-Z", "Y").to_euler(); cam.data.lens = 60; sc.camera = cam
for p, e in (((1, -1, 1.5), 40), ((-1.5, -.3, .8), 15)):
    l = bpy.data.objects.new("l", bpy.data.lights.new("l", "AREA")); l.data.energy = e; l.location = p; l.rotation_euler = (-Vector(p)).to_track_quat("-Z", "Y").to_euler(); sc.collection.objects.link(l)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.2, .2, .22, 1)
sc.render.resolution_x, sc.render.resolution_y = 800, 600; sc.render.filepath = sys.argv[-1]; bpy.ops.render.render(write_still=True)
