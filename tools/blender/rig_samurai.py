"""Rig the static Death Samurai scan (assets/megascans/characters/death_samurai.glb) for the
Corrupted Sentinel boss: a 19-bone humanoid skeleton fitted to the A-pose, distance-based
skinning restricted per body region (armour plates are separate shells, so heat weighting is
unreliable), exported as death_samurai_rigged.glb. The source GLB is not modified.

    blender -b --factory-startup --python tools/blender/rig_samurai.py -- <in.glb> <out.glb>
"""
import bpy, sys, math
from mathutils import Vector

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
meshes = [o for o in bpy.context.scene.objects if o.type == 'MESH']

# Blender space: Z up, the figure faces +Y, its right side is +X. Height 1.952 m.
# name: (head, tail, parent)
B = {
    "hips":        ((0, 0, 0.88), (0, 0, 1.05), None),
    "spine":       ((0, 0, 1.05), (0, 0, 1.28), "hips"),
    "chest":       ((0, 0, 1.28), (0, 0, 1.50), "spine"),
    "neck":        ((0, 0, 1.50), (0, 0, 1.62), "chest"),
    "head":        ((0, 0, 1.62), (0, 0, 1.95), "neck"),
}
for s, sx in (("R", 1.0), ("L", -1.0)):
    B["shoulder." + s] = ((0.07 * sx, 0, 1.47), (0.22 * sx, 0, 1.50), "chest")
    B["upper_arm." + s] = ((0.22 * sx, 0, 1.50), (0.50 * sx, 0, 1.27), "shoulder." + s)
    B["forearm." + s] = ((0.50 * sx, 0, 1.27), (0.62 * sx, 0, 1.10), "upper_arm." + s)
    B["hand." + s] = ((0.62 * sx, 0, 1.10), (0.68 * sx, 0, 1.01), "forearm." + s)
    B["thigh." + s] = ((0.12 * sx, 0, 0.90), (0.13 * sx, 0, 0.40), "hips")
    B["shin." + s] = ((0.13 * sx, 0, 0.40), (0.13 * sx, 0, 0.09), "thigh." + s)
    B["foot." + s] = ((0.13 * sx, 0, 0.09), (0.13 * sx, 0.14, 0.02), "shin." + s)

arm_data = bpy.data.armatures.new("SentinelRig")
arm = bpy.data.objects.new("SentinelRig", arm_data)
bpy.context.scene.collection.objects.link(arm)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.mode_set(mode='EDIT')
for name, (h, t, p) in B.items():
    eb = arm_data.edit_bones.new(name)
    eb.head, eb.tail = Vector(h), Vector(t)
    eb.align_roll(Vector((0, 1, 0)))           # bone Z axis points forward
for name, (h, t, p) in B.items():
    if p:
        arm_data.edit_bones[name].parent = arm_data.edit_bones[p]
        arm_data.edit_bones[name].use_connect = False
bpy.ops.object.mode_set(mode='OBJECT')

def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(ab.length_squared, 1e-9)))
    return (p - (a + ab * t)).length

def region_bones(p):
    """Bones allowed to influence a point, by body region (prevents arm/torso/leg cross-talk)."""
    ax = abs(p.x)
    side = "R" if p.x >= 0 else "L"
    if p.z > 1.56 and ax < 0.26:
        return ["head", "neck"]
    if p.z > 1.0 and ax > 0.30:
        return ["upper_arm." + side, "forearm." + side, "hand." + side, "shoulder." + side]
    if p.z > 1.0 and ax > 0.18:
        return ["shoulder." + side, "upper_arm." + side, "chest", "spine"]
    if p.z >= 0.86:
        return ["hips", "spine", "chest", "neck", "thigh.R", "thigh.L"]
    return ["thigh." + side, "shin." + side, "foot." + side, "hips"]

segs = {n: (Vector(h), Vector(t)) for n, (h, t, p) in B.items()}
total = 0
for o in meshes:
    mw = o.matrix_world.copy()
    groups = {n: o.vertex_groups.new(name=n) for n in B}
    for v in o.data.vertices:
        p = mw @ v.co
        cands = region_bones(p)
        ws = []
        for n in cands:
            d = seg_dist(p, *segs[n])
            ws.append((1.0 / (d + 0.03) ** 4, n))
        ws.sort(reverse=True)
        ws = ws[:2]
        s = sum(w for w, _ in ws)
        for w, n in ws:
            groups[n].add([v.index], w / s, 'REPLACE')
        total += 1
    o.parent = arm
    o.matrix_world = mw
    mod = o.modifiers.new("Armature", 'ARMATURE')
    mod.object = arm

print("RIG_SAMURAI verts=", total, "bones=", len(B))
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_skins=True, export_animations=False,
                          use_selection=False, export_yup=True)
print("RIG_SAMURAI_DONE", OUT)
