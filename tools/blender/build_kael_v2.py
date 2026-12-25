"""Kael Varyn, overhaul pass: sculpted head with short dark hair, a thrown-back cowl and a torn cape.

  blender -b --factory-startup --python tools/blender/build_kael_v2.py -- [preview.png]

The rigged body (kael_upper_body_rig_prototype.glb) is untouched: in game its hood is clipped by
kael_skin.gdshader above HOOD_CUT and these parts ride the chest bone (scripts/character/kael_look.gd).
Model space: 1.0 tall, Blender front = -Y (glTF +Z).
"""
import math
import os
import random
import sys

import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import sculpt as sc
from sculpt import Grid, S, U, cone, cut, ell, fbm, noise, sstep, torus

ROOT = os.path.join(HERE, "..", "..")
OUT = os.path.join(ROOT, "assets", "characters", "kael_v2_parts.glb")
SRC = os.path.join(ROOT, "assets", "blender_sources", "kael_v2")
K = 0.122                           # one head height in model units
AT = np.array([0.016, -0.106, 0.874])   # chin height, centre of the skull
HOOD_CUT = 0.866


def mat(n, hexcol, rough=.7):
    m = bpy.data.materials.new(n)
    m.use_nodes = True
    c = [int(hexcol[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    b = m.node_tree.nodes["Principled BSDF"]
    b.inputs["Base Color"].default_value = (*[q ** 2.2 for q in c], 1)
    b.inputs["Roughness"].default_value = rough
    return m


def place(ob):
    co = np.empty(len(ob.data.vertices) * 3)
    ob.data.vertices.foreach_get("co", co)
    ob.data.vertices.foreach_set("co", (co.reshape(-1, 3) * K + AT).ravel())
    ob.data.update()
    return ob


def head():
    g = Grid((-.5, -.62, -.42), (.5, .62, 1.1), .0135)
    x, y, z = p = g.p
    m = (np.abs(x), y, z)
    d = S(ell(p, (0, .07, .63), (.345, .43, .37)), ell(p, (0, -.13, .40), (.265, .28, .37)), .12)
    d = S(d, ell(p, (0, -.14, .16), (.20, .21, .13)), .09)
    d = S(d, cone(m, (.24, .03, .27), (.09, -.27, .07), .06, .06), .07)     # jaw line
    d = S(d, ell(p, (0, -.31, .065), (.08, .065, .055)), .06)
    d = S(d, ell(m, (.19, -.25, .385), (.085, .08, .05)), .07)              # cheekbones
    d = cut(d, ell(m, (.125, -.43, .475), (.085, .075, .05)), .05)
    d = S(d, cone(p, (0, -.385, .53), (0, -.475, .355), .022, .036), .035)
    d = S(d, ell(m, (.034, -.44, .335), (.03, .035, .022)), .02)
    d = S(d, ell(m, (.115, -.37, .545), (.115, .05, .026)), .04)            # brow
    d = S(d, ell(p, (0, -.395, .222), (.078, .038, .016)), .018)
    d = S(d, ell(p, (0, -.388, .19), (.066, .04, .02)), .018)
    d = np.maximum(d, -(np.hypot((z - .206) * 5, 0 * z) - .022) if False else d)
    d = S(d, ell(m, (.345, .05, .44), (.035, .085, .115)), .03)
    d = S(d, cone(p, (0, .05, .15), (0, .09, -.42), .185, .235), .08)
    lid = ell(m, (.124, -.335, .5), (.075, .06, .024))
    d = S(d, lid, .015)
    eye = ell(m, (.122, -.322, .475), (.062, .062, .05))
    brow = cone(m, (.04, -.415, .55), (.2, -.35, .572), .021, .012)
    f = U(d, eye, brow)

    def pick(P):
        e = sc.sample(eye, g.lo, g.res, P) < .006
        iris = np.hypot(np.abs(P[:, 0]) - .118, P[:, 2] - .476) < .024
        b = sc.sample(brow, g.lo, g.res, P) < .013
        lips = (np.abs(P[:, 2] - .206) < .032) & (np.abs(P[:, 0]) < .07) & (P[:, 1] < -.37)
        return np.where(b, 3, np.where(e & iris, 2, np.where(e, 1, np.where(lips, 4, 0))))
    return place(sc.to_object("KaelHead", g, f, [mat("kael_face", "#c79372"), mat("kael_eye", "#e8e4dc", .2), mat("kael_iris", "#3a6a86", .2),
                                                 mat("kael_brow", "#1c1512"), mat("kael_lip", "#a86a58")], pick, 15000, .01, .35))


def hair():
    """Short, wind-tossed: overlapping tapered locks swept back from an off-centre parting."""
    rs = random.Random(8)
    g = Grid((-.68, -.74, .02), (.68, .8, 1.24), .0155)
    x, y, z = p = g.p
    cap = ell(p, (0, .10, .64), (.392, .48, .42))
    face = S(ell(p, (0, -.42, .3), (.33, .36, .40)), ell(p, (0, -.1, .08), (.6, .36, .25)), .05)
    d = cut(cap, face, .04)
    d = cut(d, ell((np.abs(x), y, z), (.4, -.02, .38), (.12, .11, .17)), .03)
    for i in range(118):
        # Root on the scalp; flow = away from the crown, dragged back, gravity toward the tip.
        a = rs.uniform(-math.pi, math.pi)
        e = rs.uniform(.12, 1.45)
        n = np.array([math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e)])
        front = -n[1]
        if n[2] < .42 and front > .15:
            continue
        r0 = np.array([0, .09, .66]) + n * np.array([.36, .44, .385])
        fl = np.array([n[0] * .9 + (.25 if n[0] > -.1 else -.25), .75 - .2 * front, -.35 - .5 * (1 - n[2])])
        L = rs.uniform(.2, .34)
        if front > .35 and n[2] < .9:       # fringe, falling across the brow
            fl = np.array([n[0] * .7 + rs.uniform(.1, .5), -.55, -.55])
            L = rs.uniform(.17, .27)
        if n[1] > .45 and n[2] < .45:       # nape
            fl = np.array([n[0] * .3, .35, -1])
            L = rs.uniform(.24, .36)
        fl = fl - n * (fl @ n) * .75
        fl /= np.linalg.norm(fl)
        q0, q1 = r0, r0 + fl * L * .5 + n * L * .20
        q2 = q1 + (fl * .9 + np.array([rs.uniform(-.25, .25), 0, -.3])) * L * .55 + n * rs.uniform(-.03, .06)
        w = rs.uniform(.05, .078)
        lk = S(cone(p, q0, q1, w, w * .8), cone(p, q1, q2, w * .8, .008), .02)
        d = S(d, lk, .012)
    strand = np.sin(np.arctan2(x, y - .1) * 46 + z * 16 + 5 * noise(x, y, z, .3, 3)) * .006
    return place(sc.to_object("KaelHair", g, d + strand, [mat("kael_hair", "#2a1e1a", .5)], None, 17000, .01, .3))


def cowl():
    """The hood lies thrown back in folds round the neck."""
    g = Grid((-1.0, -.8, -.85), (1.0, 1.15, .32), .024)
    x, y, z = p = g.p
    t = np.arctan2(x, y)
    zc = -.20 + .17 * np.cos(t) - .05 * np.cos(2 * t)
    R = .50 + .07 * np.cos(t)
    r = np.hypot(x / 1.08, y - .08)
    tw = .11 + .035 * np.cos(t)
    d = np.hypot((r - R), (z - zc) / 1.25) - tw
    for k, (dr, dz, w) in enumerate(((.13, -.14, .105), (.05, -.27, .12), (.21, -.29, .09))):
        d = S(d, np.hypot(r - R - dr + .03 * np.sin(t * 3 + k * 2), (z - zc - dz + .04 * np.sin(t * 2 + k)) / 1.2) - w, .035)
    pouch = ell(p, (0, .66, -.22), (.42, .24, .33))
    pouch = cut(pouch, ell(p, (0, .55, .04), (.31, .22, .24)), .05)
    d = S(d, pouch, .09)
    d = d + .02 * np.sin((z - .12 * np.cos(t)) * 26 + 1.6 * np.sin(t * 2) + 2.5 * noise(x, y, z, .7, 6)) + (noise(x, y, z, .6, 9) - .5) * .05
    clasp = ell(p, (.0, -.55, -.38), (.085, .05, .085))
    d = U(d, clasp)
    return place(sc.to_object("KaelCowl", g, d, [mat("kael_cloth", "#7a1518", .9), mat("kael_gold", "#d09a3c", .35)],
                              lambda P: np.where(sc.sample(clasp, g.lo, g.res, P) < .012, 1, 0), 12000, .01, .4))


def cape():
    """Shoulder to calf. UV y runs from the fixed yoke down; the shader moves and tears it."""
    nu, nv = 34, 40
    V, UV, Fc = [], [], []
    for j in range(nv + 1):
        v = j / nv
        for i in range(nu + 1):
            u = i / nu
            t = math.radians((u - .5) * 2 * (92 - 26 * min(1, v * 2.2)))
            drop = v ** .92
            q = min(1, v / .08)
            rx = .11 + .072 * q + .05 * v
            ry = .045 + .065 * q + .125 * v ** 1.3
            fold = 1 + (.075 * math.sin(u * 27 + 1.2 * math.sin(v * 3)) + .03 * math.sin(u * 51)) * min(1, v * 2.4)
            sh = .05 * (abs(math.sin(t)) ** 2) * (1 - min(1, v * 4))    # shoulders lift the yoke's ends
            V.append((.01 + math.sin(t) * rx * fold, -.058 + math.cos(t) * ry * fold, (.842 - sh * q - .62 * drop)))
            UV.append((u, v))
    for j in range(nv):
        for i in range(nu):
            a = j * (nu + 1) + i
            Fc.append((a, a + nu + 1, a + nu + 2, a + 1))
    me = bpy.data.meshes.new("KaelCape")
    me.from_pydata(V, [], Fc)
    uv = me.uv_layers.new(name="UVMap")
    for l in me.loops:
        q = UV[l.vertex_index]
        uv.data[l.index].uv = (q[0], 1 - q[1])      # glTF flips V back
    me.materials.append(mat("kael_cape", "#7a1518", .9))
    me.polygons.foreach_set("use_smooth", [True] * len(Fc))
    ob = bpy.data.objects.new("KaelCape", me)
    bpy.context.scene.collection.objects.link(ob)
    n = me.polygons[len(Fc) // 2].normal
    print("CAPE normal", tuple(n))
    return ob


bpy.ops.wm.read_factory_settings(use_empty=True)
parts = [head(), hair(), cowl(), cape()]
os.makedirs(SRC, exist_ok=True)
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, "kael_v2_parts.blend"))
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = parts[0]
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", use_selection=True, export_yup=True, export_animations=False, export_vertex_color="ACTIVE")
print("KAEL_V2", [(o.name, sum(len(q.vertices) - 2 for q in o.data.polygons)) for o in parts], os.path.getsize(OUT) // 1024, "kb")

args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if args:
    from mathutils import Vector
    bpy.ops.import_scene.gltf(filepath=os.path.join(ROOT, "assets", "characters", "kael_upper_body_rig_prototype.glb"))
    for o in list(bpy.data.objects):
        if o.name.startswith("Ico"):
            bpy.data.objects.remove(o)
    body = next(o for o in bpy.data.objects if o.name.startswith("Kael_Rigged"))
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(body.data)
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z > HOOD_CUT] if max(v.co.z for v in bm.verts) > .9 and max(v.co.y for v in bm.verts) < .6 else [v for v in bm.verts if v.co.y > HOOD_CUT], context="VERTS")
    bm.to_mesh(body.data)
    s = bpy.context.scene
    w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.6, .65, .75, 1)
    cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.type = "ORTHO"
    sun = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN")); sun.data.energy = 3.5; sun.data.color = (1, .88, .7); s.collection.objects.link(sun)
    s.render.engine = "BLENDER_EEVEE"; s.render.resolution_x = s.render.resolution_y = 560
    for i, (yaw, zc, sc_) in enumerate(((0, .92, .3), (40, .92, .3), (90, .92, .3), (165, .92, .34), (180, .5, 1.1), (140, .5, 1.1), (30, .5, 1.1))):
        r = math.radians(yaw); cam.data.ortho_scale = sc_
        cam.location = Vector((math.sin(r) * 2, -math.cos(r) * 2 - .08, zc)); cam.rotation_euler = (math.pi / 2, 0, r); sun.rotation_euler = (math.radians(55), 0, r + .7)
        s.render.filepath = "%s_%d.png" % (args[0], i); bpy.ops.render.render(write_still=True)
