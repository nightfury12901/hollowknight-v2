"""Builds Vareth's broadleaf trees and living-root pieces in Blender and exports GLBs.

Run headless:
  blender -b --factory-startup --python tools/blender/build_vareth_trees.py -- <out_dir>

Trees: curve-swept trunk, buttress roots and branches (UVs run along each limb, so bark grain
follows the wood), with leaf-card canopy clusters at the branch tips. Leaf cards use the scanned
English Ivy leaf atlas (Megascans) region u 0.42-0.98, v 0.02-0.75. Materials are named for the
Godot side to bind: v_bark, v_bark_dark, v_leaf, v_leaf_gold, v_scar (pale bark scars that mark
climbable roots), v_sap (pale sap glow), v_corrupt (blackened growth).
Origin of every piece: base centre on the ground. Blender +Y = Godot -Z (forward).
"""
import math
import os
import random
import sys

import bpy
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."
os.makedirs(OUT, exist_ok=True)
LEAF_U = (0.42, 0.98)
LEAF_V = (0.02, 0.75)


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (*rgb, 1.0)
    return m


def limb(pts, radii, name, material, resolution=6):
    """A swept limb through pts with per-point radius. UVs run along the curve."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 1.0
    cu.bevel_resolution = 2
    cu.use_fill_caps = True
    cu.resolution_u = resolution
    sp = cu.splines.new("NURBS")
    sp.points.add(len(pts) - 1)
    for i, (p, r) in enumerate(zip(pts, radii)):
        sp.points[i].co = (p.x, p.y, p.z, 1.0)
        sp.points[i].radius = r
    sp.use_endpoint_u = True
    sp.order_u = min(4, len(pts))
    ob = bpy.data.objects.new(name, cu)
    bpy.context.scene.collection.objects.link(ob)
    cu.materials.append(material)
    return ob


def bend_path(start, direction, length, n, wander, rng, droop=0.0):
    pts = [start.copy()]
    d = direction.normalized()
    step = length / (n - 1)
    p = start.copy()
    for i in range(1, n):
        d = (d + Vector((rng.uniform(-wander, wander), rng.uniform(-wander, wander), rng.uniform(-wander * 0.5, wander * 0.5) - droop))).normalized()
        p = p + d * step
        pts.append(p.copy())
    return pts


def leaf_cluster(center, radius, count, rng, objs, material, flat=0.65):
    """Leaf cards scattered in an ellipsoid, facing outward-ish; UVs pick a patch of the atlas."""
    import bmesh
    me = bpy.data.meshes.new("leaves")
    bm = bmesh.new()
    uv = bm.loops.layers.uv.new()
    for _ in range(count):
        while True:
            o = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1)))
            if o.length <= 1.0:
                break
        pos = center + Vector((o.x * radius, o.y * radius, o.z * radius * flat))
        size = rng.uniform(0.8, 1.2) * min(radius * 0.2, 1.1)
        normal = (pos - center + Vector((0, 0, radius * 0.6))).normalized()
        t = normal.cross(Vector((0, 0, 1)))
        if t.length < 0.01:
            t = Vector((1, 0, 0))
        t.normalize()
        rot = Matrix.Rotation(rng.uniform(0, math.tau), 3, normal)
        t = rot @ t
        b = normal.cross(t).normalized()
        corners = [pos - t * size - b * size, pos + t * size - b * size, pos + t * size + b * size, pos - t * size + b * size]
        verts = [bm.verts.new(c) for c in corners]
        f = bm.faces.new(verts)
        w = rng.uniform(0.3, 0.42)
        u0 = rng.uniform(LEAF_U[0], LEAF_U[1] - w)
        v0 = rng.uniform(LEAF_V[0], LEAF_V[1] - w)
        for loop, (du, dv) in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
            loop[uv].uv = (u0 + du * w, 1.0 - (v0 + dv * w))
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("leaves", me)
    bpy.context.scene.collection.objects.link(ob)
    me.materials.append(material)
    objs.append(ob)


def finalize(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    meshes = []
    for ob in objs:
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        if ob.type == "CURVE":
            bpy.ops.object.convert(target="MESH")
        meshes.append(bpy.context.view_layer.objects.active)
        ob.select_set(False)
    # One UV layer per part under one name, so the join keeps a single UV0 (leaf atlas UVs
    # landed in UV1 when curve and leaf layers had different names).
    for ob in bpy.context.scene.objects:
        if ob.type != "MESH":
            continue
        layers = ob.data.uv_layers
        if len(layers) == 0:
            layers.new(name="UVMap")
        while len(layers) > 1:
            layers.remove(layers[-1])
        layers[0].name = "UVMap"
    for ob in bpy.context.scene.objects:
        ob.select_set(ob.type == "MESH")
    bpy.context.view_layer.objects.active = [o for o in bpy.context.scene.objects if o.type == "MESH"][0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    bpy.ops.object.shade_smooth()
    return ob


def export(name):
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=False, export_apply=True, export_yup=True)
    tris = sum(len(p.vertices) - 2 for o in bpy.context.scene.objects if o.type == "MESH" for p in o.data.polygons)
    print("VARETH_TREE", name, "tris", tris)


def tree(name, seed, height, trunk_r, branches=6, canopy=7.0, buttress=6, leaf="v_leaf", dead=False, lean=0.08, leaves_per=60):
    reset()
    rng = random.Random(seed)
    bark = mat("v_bark_dark" if dead else "v_bark", (0.2, 0.16, 0.12))
    leafm = mat(leaf, (0.2, 0.4, 0.15))
    objs = []
    trunk_h = height * rng.uniform(0.5, 0.6)
    lean_dir = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized() * lean
    trunk_pts = bend_path(Vector((0, 0, -0.6)), Vector((0, 0, 1)) + lean_dir, trunk_h + 0.6, 7, 0.06, rng)
    radii = [trunk_r * (1.25 - 0.55 * (i / 6.0)) for i in range(7)]
    objs.append(limb(trunk_pts, radii, "trunk", bark, 8))
    # buttress roots: flaring out and diving into the ground
    for i in range(buttress):
        a = (i / buttress) * math.tau + rng.uniform(-0.25, 0.25)
        out = Vector((math.cos(a), math.sin(a), 0))
        start = Vector((0, 0, trunk_r * rng.uniform(1.4, 2.4)))
        pts = [start, start + out * trunk_r * 1.2 + Vector((0, 0, -trunk_r * 0.9)), start + out * trunk_r * 2.6 + Vector((0, 0, -trunk_r * 1.7)),
               start + out * trunk_r * 4.0 + Vector((0, 0, -trunk_r * 2.3 - 0.6))]
        objs.append(limb(pts, [trunk_r * 0.62, trunk_r * 0.42, trunk_r * 0.26, trunk_r * 0.1], "root", bark, 5))
    tips = []
    top = trunk_pts[-1]
    for i in range(branches):
        frac = 0.55 + 0.45 * (i / max(1, branches - 1))
        base = trunk_pts[int(frac * 5) + 1]
        a = (i / branches) * math.tau + rng.uniform(-0.4, 0.4)
        d = Vector((math.cos(a), math.sin(a), rng.uniform(0.5, 1.1)))
        blen = height * rng.uniform(0.28, 0.4)
        pts = bend_path(base, d, blen, 5, 0.18, rng, droop=0.04 if not dead else 0.0)
        r0 = trunk_r * rng.uniform(0.38, 0.5)
        objs.append(limb(pts, [r0 * (1 - 0.8 * k / 4.0) for k in range(5)], "branch", bark, 5))
        tips.append(pts[-1])
        # sub-branches
        for s in range(2):
            sb = pts[2 + s]
            sd = (d + Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), rng.uniform(0.2, 0.7)))).normalized()
            spts = bend_path(sb, sd, blen * 0.5, 4, 0.2, rng)
            objs.append(limb(spts, [r0 * 0.45, r0 * 0.3, r0 * 0.18, r0 * 0.06], "twig", bark, 4))
            tips.append(spts[-1])
    tips.append(top + Vector((0, 0, height * 0.12)))
    if not dead:
        for t in tips:
            leaf_cluster(t + Vector((0, 0, canopy * 0.15)), canopy * rng.uniform(0.75, 1.1), int(leaves_per * 2.4), rng, objs, leafm)
    finalize(objs, name)
    export(name)


def root_piece(name, seed, kind):
    reset()
    rng = random.Random(seed)
    bark = mat("v_bark", (0.2, 0.16, 0.12))
    scar = mat("v_scar", (0.8, 0.75, 0.62))
    corrupt = mat("v_corrupt", (0.05, 0.03, 0.06))
    objs = []
    if kind == "arch":            # a great root arching over a path (span ~12 m, 7 m high)
        for k in range(3):
            o = rng.uniform(-0.6, 0.6)
            pts = [Vector((-7, o, -1.5)), Vector((-5.5, o * 0.5, 3.5)), Vector((-2, o, 7 + k * 0.4)), Vector((2.5, -o, 6.6)), Vector((5.5, o, 3.0)), Vector((7, o * 0.3, -1.5))]
            objs.append(limb(pts, [1.1 - k * 0.25, 0.9 - k * 0.2, 0.75 - k * 0.18, 0.7 - k * 0.18, 0.85 - k * 0.2, 1.0 - k * 0.25], "arch", bark, 10))
    elif kind == "bridge":        # a fallen root grown flat across a gap (14 m), top walkable
        pts = [Vector((-8.5, 0, -1.0)), Vector((-6, 0, 0.2)), Vector((-2, 0.3, 0.5)), Vector((2, -0.3, 0.45)), Vector((6, 0, 0.2)), Vector((8.5, 0, -1.0))]
        objs.append(limb(pts, [1.3, 1.1, 1.0, 1.0, 1.1, 1.3], "bridge", bark, 10))
        for s in (-1, 1):
            spts = [Vector((-7, s * 0.9, -0.5)), Vector((-3, s * 1.1, 0.0)), Vector((1, s * 0.9, 0.1)), Vector((5, s * 1.2, -0.2)), Vector((7.5, s * 0.8, -0.8))]
            objs.append(limb(spts, [0.45, 0.35, 0.3, 0.32, 0.4], "strand", bark, 8))
    elif kind == "wall":          # interwoven roots choking a gateway (8 m wide, 7 m high)
        for k in range(9):
            y = rng.uniform(-0.4, 0.4)
            x0 = rng.uniform(-4.5, -2.5) if k % 2 == 0 else rng.uniform(2.5, 4.5)
            pts = [Vector((x0, y, -1)), Vector((x0 * 0.5 + rng.uniform(-1, 1), y, 2.5)), Vector((-x0 * 0.3, y + rng.uniform(-0.3, 0.3), 5)), Vector((-x0 * 0.9, y, 7.5))]
            objs.append(limb(pts, [0.55, 0.45, 0.4, 0.25], "wroot", bark if k % 3 else corrupt, 8))
    elif kind == "climb":         # a vertical root with pale bark scars where hands go (6 m)
        pts = [Vector((0, 0, -0.5)), Vector((0.3, 0.1, 2)), Vector((-0.2, 0, 4)), Vector((0.1, -0.1, 6.5))]
        objs.append(limb(pts, [0.55, 0.45, 0.4, 0.3], "climb", bark, 8))
        import bmesh
        for h in range(8):
            z = 0.4 + h * 0.72
            bpy.ops.mesh.primitive_cube_add(size=1, location=(0.0, -0.42, z))
            c = bpy.context.active_object
            c.scale = (0.38, 0.12, 0.09)
            c.data.materials.append(scar)
            objs.append(c)
    elif kind == "tangle":        # low tangle of surface roots around a ruin base (6 m)
        for k in range(6):
            a = rng.uniform(0, math.tau)
            d = Vector((math.cos(a), math.sin(a), 0))
            pts = [Vector((0, 0, 0.4)), d * 1.5 + Vector((0, 0, 0.3)), d * 3.2 + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.0)), d * 5 + Vector((0, 0, -0.4))]
            objs.append(limb(pts, [0.5, 0.4, 0.3, 0.12], "troot", bark, 6))
    elif kind == "against_gravity":   # roots climbing UP and curling like a Crown sigil (corruption tell)
        for k in range(5):
            a = k / 5 * math.tau
            pts = [Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, -0.5))]
            for s in range(1, 7):
                ang = a + s * 0.55
                rr = 2.5 - s * 0.32
                pts.append(Vector((math.cos(ang) * rr, math.sin(ang) * rr, s * 1.1)))
            objs.append(limb(pts, [0.35 - s2 * 0.04 for s2 in range(7)], "sroot", corrupt if k % 2 else bark, 8))
    finalize(objs, name)
    export(name)


if __name__ == "__main__":
    tree("broadleaf_giant_a", 11, 34.0, 1.9, branches=7, canopy=8.5, buttress=7)
    tree("broadleaf_giant_b", 23, 40.0, 2.3, branches=8, canopy=9.5, buttress=8)
    tree("elder_beech", 37, 50.0, 3.4, branches=9, canopy=12.0, buttress=9, leaf="v_leaf_gold", leaves_per=80)
    tree("broadleaf_mid_a", 41, 20.0, 0.75, branches=5, canopy=5.5, buttress=5)
    tree("broadleaf_mid_b", 53, 16.0, 0.55, branches=5, canopy=4.8, buttress=4, lean=0.2)
    tree("broadleaf_young", 67, 9.0, 0.28, branches=4, canopy=3.0, buttress=3, leaves_per=40)
    tree("dead_blackened", 79, 18.0, 0.8, branches=5, buttress=5, dead=True)
    for nm, sd, kd in [("root_arch", 3, "arch"), ("root_bridge", 5, "bridge"), ("root_wall", 7, "wall"), ("root_climb", 9, "climb"),
                       ("root_tangle", 13, "tangle"), ("root_sigil", 17, "against_gravity")]:
        root_piece(nm, sd, kd)
