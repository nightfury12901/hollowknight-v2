"""Review pictures of a finished character .blend: blender -b x.blend --python shots.py -- <out dir> <name,name|all> [pose json]"""
import bpy, sys, math, json
from mathutils import Vector, Euler, Quaternion
i = sys.argv.index("--"); out, want = sys.argv[i + 1], sys.argv[i + 2]; pose = json.load(open(sys.argv[i + 3])) if len(sys.argv) > i + 3 else None
sc = bpy.context.scene; sc.render.engine = "BLENDER_EEVEE"; sc.view_settings.view_transform = "AgX"; sc.view_settings.look = "AgX - Medium High Contrast"
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; w.node_tree.nodes["Background"].inputs[0].default_value = (.11, .12, .14, 1)
def light(p, e, s, c, t=(0, 0, 1.1)):
    l = bpy.data.lights.new("l", "AREA"); l.energy = e; l.size = s; l.color = c; o = bpy.data.objects.new("l", l); o.location = p; bpy.context.collection.objects.link(o); o.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler()
light((-2.2, -2.4, 3), 230, 1.2, (1, .92, .82)); light((2.8, -1.6, 1.8), 70, 2, (.74, .85, 1)); light((1.4, 2.6, 2.6), 210, .8, (.8, .9, 1)); light((-1.9, 2.4, 2), 170, 1, (1, .9, .8))
me = bpy.data.meshes.new("f"); me.from_pydata([(-6, -6, 0), (6, -6, 0), (6, 6, 0), (-6, 6, 0)], [], [(0, 1, 2, 3)]); fl = bpy.data.objects.new("f", me); bpy.context.collection.objects.link(fl); m = bpy.data.materials.new("f"); m.use_nodes = True; m.node_tree.nodes["Principled BSDF"].inputs[0].default_value = (.09, .095, .10, 1); m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .8; me.materials.append(m)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.lens = 85
arm = next(o for o in sc.objects if o.type == "ARMATURE")
if pose:
    for b, (x, y, z) in pose.items(): p = arm.pose.bones[b]; p.rotation_mode = "XYZ"; p.rotation_euler = [math.radians(v) for v in (x, y, z)]
H = 1.72
V = {"front": ((0, -5.4, 1.15), (0, 0, .94), (640, 1080)), "back": ((0, 5.4, 1.15), (0, 0, .94), (640, 1080)), "side": ((5.4, 0, 1.15), (0, 0, .94), (640, 1080)), "threeq": ((-3.5, -4.1, 1.3), (0, 0, .94), (640, 1080)),
    "face": ((-.35, -1.35, H), (0, -.02, H - .02), (760, 900)), "face_side": ((-1.1, -.85, H + .03), (0, 0, H - .02), (760, 900)), "head_back": ((.85, 1.2, H + .12), (0, 0, H - .02), (760, 900)), "chest": ((-.7, -1.9, 1.5), (0, 0, 1.26), (760, 900)), "pauldron": ((1.75, -.75, 1.7), (.12, 0, 1.36), (760, 900)), "hand": ((-1.35, -.9, 1.3), (-.55, -.18, 1.12), (760, 900)), "boots": ((-.9, -2, .5), (0, 0, .27), (760, 900))}
for n in (V if want == "all" else want.split(",")):
    p, t, r = V[n]; cam.location = p; cam.rotation_euler = (Vector(t) - Vector(p)).to_track_quat("-Z", "Y").to_euler(); sc.render.resolution_x, sc.render.resolution_y = r; sc.render.filepath = f"{out}/{n}.png"; bpy.ops.render.render(write_still=True)
