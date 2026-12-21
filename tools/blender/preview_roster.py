"""Model sheet for a roster GLB: four views at rest plus action frames, one PNG per cell.

  blender -b --factory-startup --python tools/blender/preview_roster.py -- <glb> <out_dir> [height]

Cells: front, three-quarter, side, back (Idle frame 1), then Attack1 strike, Attack2 strike,
Special strike, Stagger, Death end. A turntable-style sheet for checking silhouette, anatomy,
weights and poses before the model goes into the game.
"""
import math
import os
import sys

import bpy

a = sys.argv[sys.argv.index("--") + 1:]
glb, out = a[0], a[1]
height = float(a[2]) if len(a) > 2 else 2.0
os.makedirs(out, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
arm = next(o for o in bpy.context.scene.objects if o.type == "ARMATURE")
scn = bpy.context.scene
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
scn.collection.objects.link(cam)
cam.data.type = "ORTHO"
cam.data.ortho_scale = height * 1.35
scn.camera = cam
key = bpy.data.objects.new("key", bpy.data.lights.new("key", "SUN"))
scn.collection.objects.link(key)
key.rotation_euler = (math.radians(55), 0, math.radians(35))
key.data.energy = 3.5
rim = bpy.data.objects.new("rim", bpy.data.lights.new("rim", "SUN"))
scn.collection.objects.link(rim)
rim.rotation_euler = (math.radians(60), 0, math.radians(200))
rim.data.energy = 2.0
w = bpy.data.worlds.new("w")
scn.world = w
w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.16, 0.16, 0.19, 1)
r = scn.render
r.engine = "BLENDER_EEVEE"
r.resolution_x = 520
r.resolution_y = 620
r.film_transparent = False

clips = {}
if arm.animation_data:
    for t in arm.animation_data.nla_tracks:
        for s in t.strips:
            clips[s.name] = s.action
            t.mute = True


def set_clip(name, frac):
    if name not in clips:
        return False
    act = clips[name]
    arm.animation_data.action = act
    if hasattr(arm.animation_data, "action_slot") and len(act.slots) > 0:
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    scn.frame_set(int(round(f0 + (f1 - f0) * frac)))
    return True


def shoot(name, yaw_deg, dist=12.0):
    y = math.radians(yaw_deg)
    cam.location = (math.sin(y) * dist, math.cos(y) * dist, height * 0.5)
    cam.rotation_euler = (math.radians(90), 0, math.radians(180) - y)
    r.filepath = os.path.join(out, name + ".png")
    bpy.ops.render.render(write_still=True)


set_clip("Idle", 0.0)
shoot("a_front", 0)
shoot("b_three_q", 35)
shoot("c_side", 90)
shoot("d_back", 180)
for i, (clip, frac, yaw) in enumerate((("Attack1", 0.25, 30), ("Attack1", 0.4, 30), ("Attack2", 0.4, 60), ("Special", 0.4, 30), ("Stagger", 0.3, 30), ("Death", 1.0, 60), ("Walk", 0.25, 90), ("Leap", 0.4, 90))):
    if set_clip(clip, frac):
        shoot("e%d_%s_%d" % (i, clip.lower(), int(frac * 100)), yaw)
print("PREVIEW_DONE", out)
