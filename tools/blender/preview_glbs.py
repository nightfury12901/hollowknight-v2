"""Renders a lineup of GLBs (workbench) for a quick shape check.
blender -b --factory-startup --python preview_glbs.py -- <out.png> <glb> [<glb> ...]"""
import bpy, sys, math
from mathutils import Vector
argv = sys.argv[sys.argv.index("--") + 1:]
out, files = argv[0], argv[1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
x = 0.0
maxh = 1.0
for f in files:
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=f)
    new = [o for o in bpy.data.objects if o not in before and o.type == "MESH"]
    mn = Vector((1e9,) * 3); mx = Vector((-1e9,) * 3)
    for o in new:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c); mn = Vector(map(min, mn, w)); mx = Vector(map(max, mx, w))
    width = mx.x - mn.x
    for o in [o for o in bpy.data.objects if o not in before and o.parent is None]:
        o.location.x += x - mn.x
    x += width + 2.0
    maxh = max(maxh, mx.z)
scn = bpy.context.scene
scn.render.engine = "BLENDER_WORKBENCH"
scn.display.shading.light = "STUDIO"; scn.display.shading.color_type = "MATERIAL"
scn.display.shading.show_cavity = True
scn.render.resolution_x, scn.render.resolution_y = 1600, 700
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); scn.collection.objects.link(cam); scn.camera = cam
cam.data.type = "ORTHO"; cam.data.ortho_scale = max(x, maxh * 2.4)
side = -1 if "--back" in sys.argv else 1
cam.location = (x / 2, 60 * side, maxh * 0.5); cam.rotation_euler = (math.radians(90), 0, math.radians(180 if side > 0 else 0))
scn.render.filepath = out
bpy.ops.render.render(write_still=True)
print("PREVIEW", out)
