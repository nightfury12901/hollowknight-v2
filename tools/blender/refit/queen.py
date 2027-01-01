"""The statue over the Guardian's hall: "IVORAE // The Faceless Queen" by 6 (CC-BY 4.0), made light enough for a game and stood on
its feet at the old colossus' height. Her marble stays; the crown stays gold.
  blender -b --factory-startup --python queen.py"""
import bpy, os, sys, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from refit import SRC, ROOT, take, setco, only, grade
H = 18.6; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/ivorae__the_faceless_queen/scene.gltf"); ms = [o for o in bpy.data.objects if o.type == "MESH"]
only(*ms); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.join() if len(ms) > 1 else None; o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
import bmesh; b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-6); b.to_mesh(o.data); b.free()
n = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new("d", "DECIMATE"); m.ratio = 150000 / n; bpy.ops.object.modifier_apply(modifier="d"); P = take(o); k = H / np.ptp(P[:, 2]); c = np.array([np.median(P[:, 0]), np.median(P[:, 1]), P[:, 2].min()]); setco(o, (P - c) * k)
for p in o.data.polygons: p.use_smooth = True
o.name = "GuardianStatue"; P = take(o); print("QN tris", n, "->", len(o.data.polygons), P.min(0).round(2), P.max(0).round(2), [m.name for m in o.data.materials])
for m in o.data.materials:
    m.name = "guardian_marble"; done = {}
    for l in m.node_tree.links:
        i = l.from_node
        if i.type == "TEX_IMAGE" and i.image and not i.image.name.startswith("t_"): key = i.image.name; done[key] = done.get(key) or grade(i, None, 2048, i.image.colorspace_settings.name == "sRGB"); i.image = done[key]
bpy.ops.export_scene.gltf(filepath=f"{ROOT}/assets/environments/sanctuary_monuments/guardian_queen.glb", export_format="GLB", export_yup=True, export_image_format="JPEG", export_jpeg_quality=90, export_animations=False); print("QN DONE")
