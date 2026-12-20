"""Rootbound Monarch v3, step 1: prepare the base mesh.

Base: "Forest Guardian Golem - PNG to STL - Snapshapy" by Bram Mishra (Sketchfab, CC-BY-4.0),
extracted unchanged to hollowknight_stage1_wip/_work/golem_src/ (the inbox zip stays untouched).

  blender -b --factory-startup --python tools/blender/monarch_golem_prep.py -- <src scene.gltf> <out.blend> [target_tris]

Joins the 9 vertex-limited pieces, welds their seams, drops the unused UV sets, decimates to the
target (default 60k tris), turns it to face Blender +Y (Godot -Z), scales it to 4.4 m with the feet
on z = 0, and prints height slices (x extents per z band) used to place the skeleton.
"""
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

a = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = a[0], a[1]
TARGET = int(a[2]) if len(a) > 2 else 60000
HEIGHT = 4.4

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for o in meshes:
    mw = o.matrix_world.copy()
    o.parent = None
    o.matrix_world = mw
bpy.ops.object.select_all(action="DESELECT")
for o in meshes:
    o.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
bpy.ops.object.join()
ob = bpy.context.view_layer.objects.active
ob.name = "MonarchBody"
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for o in list(bpy.context.scene.objects):
    if o != ob:
        bpy.data.objects.remove(o, do_unlink=True)
while len(ob.data.uv_layers) > 1:
    ob.data.uv_layers.remove(ob.data.uv_layers[-1])
bm = bmesh.new()
bm.from_mesh(ob.data)
bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0004)
bm.to_mesh(ob.data)
bm.free()
tris0 = sum(len(p.vertices) - 2 for p in ob.data.polygons)
mod = ob.modifiers.new("dec", "DECIMATE")
mod.ratio = min(1.0, TARGET / max(1, tris0))
mod.use_collapse_triangulate = True
bpy.ops.object.modifier_apply(modifier="dec")
# Face +Y, feet on the ground, 4.4 m tall.
ob.data.transform(Matrix.Rotation(1.5707963, 4, "Z"))   # the scan faces +X; turn it to +Y
vs = [v.co for v in ob.data.vertices]
mn = Vector((min(v.x for v in vs), min(v.y for v in vs), min(v.z for v in vs)))
mx = Vector((max(v.x for v in vs), max(v.y for v in vs), max(v.z for v in vs)))
s = HEIGHT / (mx.z - mn.z)
ob.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))))
ob.data.update()
tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
print("PREP tris", tris0, "->", tris)
vs = [v.co for v in ob.data.vertices]
print("PREP bbox", [round(min(getattr(v, k) for v in vs), 2) for k in "xyz"], [round(max(getattr(v, k) for v in vs), 2) for k in "xyz"])
# Slices: per 0.2 m band, the x runs of geometry (gaps show where arms separate from the torso).
for i in range(23):
    z0, z1 = i * 0.2, i * 0.2 + 0.2
    xs = sorted(round(v.x, 1) for v in vs if z0 <= v.z < z1)
    if not xs:
        continue
    runs = []
    start = prev = xs[0]
    for x in xs[1:]:
        if x - prev > 0.15:
            runs.append((start, prev))
            start = x
        prev = x
    runs.append((start, prev))
    ys = [v.y for v in vs if z0 <= v.z < z1]
    print("SLICE z=%.1f runs=%s y=[%.2f,%.2f]" % (z0, runs, min(ys), max(ys)))
bpy.ops.wm.save_as_mainfile(filepath=OUT)
