"""Exports each tree of the Fab 'Fir trees pack' .blend (LOD0 only) as its own GLB.
blender -b --factory-startup --disable-autoexec <pack.blend> --python export_fir_pack.py -- <out_dir> [--tex=2048]
Godot generates LODs on import; the pack's billboards are not used."""
import bpy, sys, os, json
argv = sys.argv[sys.argv.index("--") + 1:]
out = os.path.abspath(argv[0]); tex = 2048
for a in argv[1:]:
    if a.startswith("--tex="): tex = int(a[6:])
os.makedirs(out, exist_ok=True)
lod0 = [o for o in bpy.data.objects if o.type == "MESH" and o.name.endswith("_LOD0")]
for img in bpy.data.images:
    if img.size[0] > tex or img.size[1] > tex:
        f = tex / max(img.size)
        img.scale(int(img.size[0] * f), int(img.size[1] * f)); img.pack()
report = []
for o in lod0:
    group = (o.parent.name if o.parent else o.name).lower().replace(" ", "_")
    bpy.ops.object.select_all(action="DESELECT")
    mw = o.matrix_world.copy()
    o.parent = None; o.matrix_world = mw
    loc = o.location.copy(); o.location = (0, 0, 0)
    bpy.context.view_layer.update()
    zs = [ (o.matrix_world @ v.co).z for v in o.data.vertices ]
    o.location.z -= min(zs)
    o.select_set(True); bpy.context.view_layer.objects.active = o
    path = os.path.join(out, "fir_" + group + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True)
    report.append([os.path.basename(path), len(o.data.polygons), [round(d, 2) for d in o.dimensions]])
    o.location = loc
print("FIR_EXPORT " + json.dumps(report))
