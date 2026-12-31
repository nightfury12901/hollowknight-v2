"""blender -b --factory-startup --python look.py -- file.glb out_prefix clip:frac:yaw:pitch:cx,cy,cz:dist ...  : big stills of one model"""
import bpy, sys, math
from mathutils import Vector
a = sys.argv[sys.argv.index("--") + 1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=a[0]); s = bpy.context.scene; arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
for o in bpy.data.objects:
    if o.name.startswith("Ico"): o.hide_render = True
s.render.engine = "BLENDER_EEVEE"; s.render.resolution_x = 760; s.render.resolution_y = 560; s.render.image_settings.file_format = "JPEG"; s.eevee.taa_render_samples = 12
w = bpy.data.worlds.new("w"); s.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground"); bg.inputs[0].default_value = (.40, .48, .62, 1)
L = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); s.collection.objects.link(L); L.data.energy = 4; L.rotation_euler = (.8, .2, .5)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); s.collection.objects.link(cam); s.camera = cam; cam.data.clip_end = 500
for t in arm.animation_data.nla_tracks: t.mute = True
for i, q in enumerate(a[2:]):
    c, f, y, p, o, d = q.split(":"); A = next(x for x in bpy.data.actions if x.name.split("_Arm")[0] == c); arm.animation_data.action = A; arm.animation_data.action_slot = A.slots[0]; s.frame_set(int(A.frame_range[0] + (A.frame_range[1] - A.frame_range[0]) * float(f)))
    y, p = math.radians(float(y)), math.radians(float(p)); v = Vector((math.sin(y) * math.cos(p), math.cos(y) * math.cos(p), math.sin(p))); cam.location = Vector(map(float, o.split(","))) + v * float(d); cam.rotation_euler = (-v).to_track_quat("-Z", "Y").to_euler(); s.render.filepath = f"{a[1]}_{i}.jpg"; bpy.ops.render.render(write_still=True)
