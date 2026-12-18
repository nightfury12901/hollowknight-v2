"""Builds the Last Sanctuary's rigged characters in Blender and exports them as GLB.

Run headless (no UI needed):
  blender --background --factory-startup --python tools/blender/build_sanctuary_characters.py -- <out_dir>

Each character is a low-poly, hard-edged mesh made for the ASCII renderer: readable silhouettes,
few large value planes, emissive accents for the glyph pass. Every mesh part is rigidly skinned
to one bone of a small humanoid armature, so the clips deform cleanly with no weight painting.
Animations are keyed per pose bone and pushed to NLA tracks; the glTF exporter writes one
animation per track, named after the track (Idle, Talk, Attack, Hurt, Yield, Walk, Death).

Convention: the model faces Blender +Y, which the glTF exporter turns into -Z, Godot's forward.
"""
import math
import os
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

FPS = 24


# ------------------------------------------------------------------------------------------------
# Scene helpers
# ------------------------------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scn = bpy.context.scene
    scn.render.fps = FPS
    scn.frame_start = 1
    scn.frame_end = 48


def material(name, color, rough=0.8, metal=0.0, emit=None, emit_strength=0.0):
    mat = bpy.data.materials.new(name)
    if hasattr(mat, "use_nodes") and not mat.use_nodes:
        mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (*color, 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if emit is not None:
        bsdf.inputs["Emission Color"].default_value = (*emit, 1.0)
        bsdf.inputs["Emission Strength"].default_value = emit_strength
    return mat


def hexc(h):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    # Principled colours are linear.
    return tuple((c / 12.92) if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


class MeshBuilder:
    """Accumulates primitive parts into one mesh, remembering each vertex's bone."""

    def __init__(self):
        self.bm = bmesh.new()
        self.vert_bone = []
        self.mats = []

    def _mat_index(self, mat):
        if mat not in self.mats:
            self.mats.append(mat)
        return self.mats.index(mat)

    def _add(self, tmp, matrix, bone, mat):
        bmesh.ops.transform(tmp, matrix=matrix, verts=tmp.verts)
        idx = self._mat_index(mat)
        remap = {}
        for v in tmp.verts:
            nv = self.bm.verts.new(v.co)
            remap[v] = nv
            self.vert_bone.append(bone)
        for f in tmp.faces:
            nf = self.bm.faces.new([remap[v] for v in f.verts])
            nf.material_index = idx
            nf.smooth = False
        tmp.free()
        self.bm.verts.ensure_lookup_table()

    def box(self, size, loc, bone, mat, rot=(0, 0, 0)):
        tmp = bmesh.new()
        bmesh.ops.create_cube(tmp, size=1.0)
        m = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1.0))
        self._add(tmp, m, bone, mat)

    def cone(self, r1, r2, depth, loc, bone, mat, segs=8, rot=(0, 0, 0), scale=(1, 1, 1)):
        """r1 = bottom radius, r2 = top radius, axis +Z centred on loc."""
        tmp = bmesh.new()
        bmesh.ops.create_cone(tmp, cap_ends=True, segments=segs, radius1=r1, radius2=r2, depth=depth)
        m = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1.0))
        self._add(tmp, m, bone, mat)

    def ball(self, r, loc, bone, mat, scale=(1, 1, 1), segs=8, rings=6):
        tmp = bmesh.new()
        bmesh.ops.create_uvsphere(tmp, u_segments=segs, v_segments=rings, radius=r)
        m = Matrix.Translation(loc) @ Matrix.Diagonal((*scale, 1.0))
        self._add(tmp, m, bone, mat)

    def ring(self, r_major, r_minor, loc, bone, mat, rot=(90, 0, 0), segs=16):
        tmp = bmesh.new()
        # A torus from a swept square section: cheap and crisp.
        verts = []
        sec = [(r_minor, r_minor), (-r_minor, r_minor), (-r_minor, -r_minor), (r_minor, -r_minor)]
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring = []
            for (dx, dz) in sec:
                rr = r_major + dx
                ring.append(tmp.verts.new((rr * math.cos(a), rr * math.sin(a), dz)))
            verts.append(ring)
        for i in range(segs):
            a, b = verts[i], verts[(i + 1) % segs]
            for j in range(4):
                tmp.faces.new([a[j], b[j], b[(j + 1) % 4], a[(j + 1) % 4]])
        m = Matrix.Translation(loc) @ Euler([math.radians(x) for x in rot]).to_matrix().to_4x4()
        self._add(tmp, m, bone, mat)

    def build(self, name, arm_obj):
        me = bpy.data.meshes.new(name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for mat in self.mats:
            me.materials.append(mat)
        obj = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(obj)
        groups = {}
        for i, bone in enumerate(self.vert_bone):
            if bone not in groups:
                groups[bone] = obj.vertex_groups.new(name=bone)
            groups[bone].add([i], 1.0, "REPLACE")
        obj.parent = arm_obj
        mod = obj.modifiers.new("Armature", "ARMATURE")
        mod.object = arm_obj
        return obj


# Humanoid bone layout (head, tail) in metres; characters scale it with `h` (height factor).
def humanoid_bones(h, stoop=0.0):
    s = h
    return {
        "root": ((0, 0, 0), (0, 0.25 * s, 0), None),
        "hips": ((0, 0, 0.95 * s), (0, 0, 1.15 * s), "root"),
        "spine": ((0, 0, 1.15 * s), (0, 0.02 + stoop * 0.5, 1.4 * s), "hips"),
        "chest": ((0, 0.02 + stoop * 0.5, 1.4 * s), (0, 0.04 + stoop, 1.62 * s), "spine"),
        "head": ((0, 0.04 + stoop, 1.66 * s), (0, 0.04 + stoop, 1.95 * s), "chest"),
        "upper_arm.L": ((0.24 * s, stoop, 1.56 * s), (0.30 * s, stoop, 1.26 * s), "chest"),
        "forearm.L": ((0.30 * s, stoop, 1.26 * s), (0.32 * s, stoop + 0.04, 0.98 * s), "upper_arm.L"),
        "hand.L": ((0.32 * s, stoop + 0.04, 0.98 * s), (0.33 * s, stoop + 0.06, 0.86 * s), "forearm.L"),
        "upper_arm.R": ((-0.24 * s, stoop, 1.56 * s), (-0.30 * s, stoop, 1.26 * s), "chest"),
        "forearm.R": ((-0.30 * s, stoop, 1.26 * s), (-0.32 * s, stoop + 0.04, 0.98 * s), "upper_arm.R"),
        "hand.R": ((-0.32 * s, stoop + 0.04, 0.98 * s), (-0.33 * s, stoop + 0.06, 0.86 * s), "forearm.R"),
        "thigh.L": ((0.11 * s, 0, 0.95 * s), (0.12 * s, 0.02, 0.5 * s), "hips"),
        "shin.L": ((0.12 * s, 0.02, 0.5 * s), (0.12 * s, 0, 0.06 * s), "thigh.L"),
        "thigh.R": ((-0.11 * s, 0, 0.95 * s), (-0.12 * s, 0.02, 0.5 * s), "hips"),
        "shin.R": ((-0.12 * s, 0.02, 0.5 * s), (-0.12 * s, 0, 0.06 * s), "thigh.R"),
    }


def make_armature(name, bones):
    arm = bpy.data.armatures.new(name + "_Rig")
    obj = bpy.data.objects.new(name + "_Rig", arm)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    made = {}
    for bname, (head, tail, parent) in bones.items():
        eb = arm.edit_bones.new(bname)
        eb.head = Vector(head)
        eb.tail = Vector(tail)
        made[bname] = eb
    for bname, (_h, _t, parent) in bones.items():
        if parent:
            made[bname].parent = made[parent]
            made[bname].use_connect = False
    bpy.ops.object.mode_set(mode="OBJECT")
    for pb in obj.pose.bones:
        pb.rotation_mode = "XYZ"
    return obj


# ------------------------------------------------------------------------------------------------
# Animation helpers
# ------------------------------------------------------------------------------------------------
def clip(arm_obj, name, length, keys, loop=True):
    """keys: {frame: {bone: (rx, ry, rz) degrees | ("loc", x, y, z)}}. Bones not named at a key
    hold rest pose at frame 1 and at the end, so every clip starts and ends cleanly."""
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    act = bpy.data.actions.new(name)
    arm_obj.animation_data.action = act
    used = set()
    for f, pose in keys.items():
        for b in pose:
            used.add(b)
    # Rest the used bones first so unkeyed channels do not inherit another clip.
    for frame in sorted(keys.keys()):
        for b in used:
            pb = arm_obj.pose.bones[b]
            spec = keys[frame].get(b)
            pb.rotation_euler = Euler((0, 0, 0))
            pb.location = Vector((0, 0, 0))
            if spec is None:
                # Hold: interpolate from neighbours, so do not key this bone here.
                continue
            if isinstance(spec, dict):
                if "rot" in spec:
                    pb.rotation_euler = Euler([math.radians(a) for a in spec["rot"]])
                if "loc" in spec:
                    pb.location = Vector(spec["loc"])
                pb.keyframe_insert("rotation_euler", frame=frame)
                pb.keyframe_insert("location", frame=frame)
            else:
                pb.rotation_euler = Euler([math.radians(a) for a in spec])
                pb.keyframe_insert("rotation_euler", frame=frame)
    if loop:
        for fc in _fcurves(act):
            fc.modifiers.new("CYCLES")
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, int(min(keys.keys())), act)
    strip.name = name
    arm_obj.animation_data.action = None
    act.use_fake_user = True
    return act


def _fcurves(act):
    # Blender 4.4+ slotted actions keep curves in layers/strips/channelbags.
    if hasattr(act, "layers") and len(act.layers) > 0:
        out = []
        for layer in act.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out.extend(bag.fcurves)
        return out
    return list(act.fcurves)


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=path,
        export_format="GLB",
        use_selection=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_force_sampling=True,
        export_frame_step=1,
        export_skins=True,
        export_apply=False,
        export_yup=True,
        export_materials="EXPORT",
    )
    print("EXPORTED", path, os.path.getsize(path), "bytes")


# ------------------------------------------------------------------------------------------------
# Characters
# ------------------------------------------------------------------------------------------------
def build_ilyra(out):
    reset_scene()
    h = 1.2   # ~2.3 m: the last Guardian is taller than Kael
    arm = make_armature("Ilyra", humanoid_bones(h))
    robe = material("ilyra_robe", hexc("#c9b48a"), 0.65, 0.0, hexc("#8a6a2a"), 0.25)
    under = material("ilyra_under", hexc("#6e5a3a"), 0.85)
    bronze = material("ilyra_bronze", hexc("#b08a48"), 0.35, 0.85)
    skin = material("ilyra_face", hexc("#d8c2a8"), 0.7)
    gold = material("ilyra_glow", hexc("#ffd27a"), 0.3, 0.0, hexc("#ffc65a"), 4.0)
    mb = MeshBuilder()
    s = h
    # Long robe skirt (hips) split front/back so a stride shows, plus a wide hem.
    mb.cone(0.58 * s, 0.30 * s, 0.95 * s, (0, 0, 0.5 * s), "hips", robe, segs=10)
    mb.cone(0.64 * s, 0.56 * s, 0.1 * s, (0, 0, 0.06 * s), "hips", under, segs=10)
    # Torso and cuirass.
    mb.cone(0.30 * s, 0.36 * s, 0.32 * s, (0, 0, 1.27 * s), "spine", robe, segs=8)
    mb.box((0.62 * s, 0.36 * s, 0.32 * s), (0, 0.04 * s, 1.5 * s), "chest", bronze)
    mb.box((0.3 * s, 0.08 * s, 0.5 * s), (0, 0.22 * s, 1.36 * s), "chest", gold)   # sun sigil plate
    # Pauldrons.
    for side, bone in ((1, "upper_arm.L"), (-1, "upper_arm.R")):
        mb.ball(0.16 * s, (side * 0.32 * s, 0.0, 1.58 * s), bone, bronze, scale=(1.3, 1.1, 0.8), segs=6, rings=4)
        mb.cone(0.11 * s, 0.09 * s, 0.32 * s, (side * 0.29 * s, 0, 1.4 * s), bone, robe, segs=6)
        mb.cone(0.13 * s, 0.08 * s, 0.3 * s, (side * 0.31 * s, 0.02, 1.12 * s), "forearm." + ("L" if side > 0 else "R"), robe, segs=6)
        mb.ball(0.07 * s, (side * 0.33 * s, 0.05, 0.94 * s), "hand." + ("L" if side > 0 else "R"), skin, segs=6, rings=4)
    # Hooded head with a circlet; the face is a pale plane the ASCII pass picks out.
    mb.ball(0.15 * s, (0, 0.06 * s, 1.8 * s), "head", skin, scale=(0.9, 1.0, 1.15), segs=8, rings=6)
    mb.cone(0.24 * s, 0.04 * s, 0.5 * s, (0, -0.02 * s, 1.86 * s), "head", robe, segs=8, scale=(1, 1.1, 1))
    mb.ring(0.16 * s, 0.018 * s, (0, 0.05 * s, 1.9 * s), "head", gold, rot=(0, 0, 0), segs=12)
    # Halo behind the head (chest bone, so it stays steady while she nods).
    mb.ring(0.5 * s, 0.035 * s, (0, -0.32 * s, 1.95 * s), "chest", gold, rot=(90, 0, 0), segs=18)
    # Glaive in the right hand: long haft, crescent blade.
    hand = "hand.R"
    hx, hy = -0.33 * s, 0.1
    mb.box((0.07, 0.07, 2.2 * s), (hx, hy, 1.35 * s), hand, bronze)
    mb.box((0.06, 0.34 * s, 0.6 * s), (hx, hy + 0.1, 2.45 * s), hand, gold, rot=(18, 0, 0))
    mb.ball(0.09 * s, (hx, hy, 2.1 * s), hand, gold, segs=6, rings=4)
    body = mb.build("Ilyra", arm)

    clip(arm, "Idle", 48, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.L": (0, 0, 6), "forearm.L": (-20, 0, 0)},
        25: {"chest": (3, 0, 0), "head": (-3, 0, 0), "upper_arm.L": (2, 0, 8), "forearm.L": (-26, 0, 0)},
        48: {"chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.L": (0, 0, 6), "forearm.L": (-20, 0, 0)},
    })
    clip(arm, "Talk", 48, {
        1: {"upper_arm.L": (0, 0, 6), "forearm.L": (-20, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0)},
        12: {"upper_arm.L": (-40, 0, 25), "forearm.L": (-60, 0, 0), "head": (-6, 8, 0), "chest": (2, 4, 0)},
        30: {"upper_arm.L": (-30, 0, 35), "forearm.L": (-40, 0, 10), "head": (4, -6, 0), "chest": (0, -3, 0)},
        48: {"upper_arm.L": (0, 0, 6), "forearm.L": (-20, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0)},
    })
    clip(arm, "Attack", 24, {
        1: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0), "hips": (0, 0, 0)},
        8: {"upper_arm.R": (-150, 0, -30), "forearm.R": (-20, 0, 0), "chest": (-8, -30, 0), "hips": (0, -10, 0)},
        14: {"upper_arm.R": (-40, 0, 40), "forearm.R": (-10, 0, 0), "chest": (14, 35, 0), "hips": (0, 12, 0)},
        24: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0), "hips": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Hurt", 16, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0)},
        5: {"chest": (-16, 0, 6), "head": (-12, 0, 0)},
        16: {"chest": (0, 0, 0), "head": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Yield", 36, {
        1: {"root": {"loc": (0, 0, 0)}, "thigh.L": (0, 0, 0), "shin.L": (0, 0, 0), "thigh.R": (0, 0, 0), "chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.R": (0, 0, 0)},
        24: {"root": {"loc": (0, 0, -0.45)}, "thigh.L": (-80, 0, 0), "shin.L": (90, 0, 0), "thigh.R": (10, 0, 0), "chest": (20, 0, 0), "head": (20, 0, 0), "upper_arm.R": (-30, 0, 0)},
        36: {"root": {"loc": (0, 0, -0.45)}, "thigh.L": (-80, 0, 0), "shin.L": (90, 0, 0), "thigh.R": (10, 0, 0), "chest": (22, 0, 0), "head": (24, 0, 0), "upper_arm.R": (-30, 0, 0)},
    }, loop=False)
    export(os.path.join(out, "ilyra.glb"), [arm, body])


def build_joric(out):
    reset_scene()
    h = 0.95
    arm = make_armature("Joric", humanoid_bones(h, stoop=0.03))
    coat = material("joric_coat", hexc("#5a4632"), 0.95)
    apron = material("joric_apron", hexc("#b49a74"), 0.9)
    red = material("joric_sash", hexc("#8a2a22"), 0.85)
    skin = material("joric_face", hexc("#c8a68a"), 0.75)
    beard = material("joric_beard", hexc("#d8d2c4"), 0.9)
    iron = material("joric_iron", hexc("#4a4a52"), 0.5, 0.8)
    lamp = material("joric_lamp", hexc("#ffb060"), 0.4, 0.0, hexc("#ff9a40"), 5.0)
    mb = MeshBuilder()
    s = h
    # Stocky build: wide barrel torso, short legs in boots.
    for side, t, sh in ((1, "thigh.L", "shin.L"), (-1, "thigh.R", "shin.R")):
        mb.cone(0.14 * s, 0.12 * s, 0.48 * s, (side * 0.13 * s, 0, 0.72 * s), t, coat, segs=6)
        mb.box((0.2 * s, 0.3 * s, 0.5 * s), (side * 0.13 * s, 0.03, 0.26 * s), sh, iron)
    mb.cone(0.42 * s, 0.46 * s, 0.6 * s, (0, 0, 1.22 * s), "spine", coat, segs=10)
    mb.box((0.95 * s, 0.5 * s, 0.32 * s), (0, 0.02, 1.62 * s), "chest", coat)
    mb.box((0.62 * s, 0.06, 0.82 * s), (0, 0.26 * s, 1.08 * s), "spine", apron)
    mb.box((0.9 * s, 0.52 * s, 0.1 * s), (0, 0, 1.02 * s), "hips", red)
    # Arms: thick, bare forearms.
    for side, ua, fa, hd in ((1, "upper_arm.L", "forearm.L", "hand.L"), (-1, "upper_arm.R", "forearm.R", "hand.R")):
        mb.cone(0.15 * s, 0.13 * s, 0.34 * s, (side * 0.33 * s, 0, 1.42 * s), ua, coat, segs=6)
        mb.cone(0.12 * s, 0.1 * s, 0.3 * s, (side * 0.35 * s, 0.03, 1.12 * s), fa, skin, segs=6)
        mb.ball(0.08 * s, (side * 0.36 * s, 0.05, 0.92 * s), hd, skin, segs=6, rings=4)
    # Head: bald dome, big beard, brow.
    mb.ball(0.17 * s, (0, 0.06, 1.88 * s), "head", skin, scale=(1, 1, 1.05), segs=8, rings=6)
    mb.cone(0.17 * s, 0.05 * s, 0.32 * s, (0, 0.13, 1.7 * s), "head", beard, segs=6, rot=(180, 0, 0))
    mb.box((0.3 * s, 0.06, 0.05 * s), (0, 0.2 * s, 1.95 * s), "head", beard)
    # Lantern hanging from the left hand, ledger satchel on the right hip.
    mb.box((0.04, 0.04, 0.22 * s), (0.37 * s, 0.06, 0.78 * s), "hand.L", iron)
    mb.box((0.2 * s, 0.2 * s, 0.26 * s), (0.37 * s, 0.06, 0.58 * s), "hand.L", lamp)
    mb.box((0.26 * s, 0.12 * s, 0.24 * s), (-0.42 * s, 0.02, 0.95 * s), "hips", apron)
    body = mb.build("Joric", arm)

    clip(arm, "Idle", 48, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0), "forearm.L": (-10, 0, 0)},
        24: {"chest": (2, 0, -2), "head": (-2, 4, 0), "forearm.L": (-14, 0, 0)},
        48: {"chest": (0, 0, 0), "head": (0, 0, 0), "forearm.L": (-10, 0, 0)},
    })
    clip(arm, "Talk", 40, {
        1: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0)},
        10: {"upper_arm.R": (-50, 0, -20), "forearm.R": (-70, 0, 0), "head": (-8, -6, 0), "chest": (3, -5, 0)},
        22: {"upper_arm.R": (-35, 0, -35), "forearm.R": (-50, 20, 0), "head": (5, 5, 0), "chest": (0, 3, 0)},
        40: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "head": (0, 0, 0), "chest": (0, 0, 0)},
    })
    export(os.path.join(out, "joric.glb"), [arm, body])


def build_oathbroken(out):
    reset_scene()
    h = 1.3
    arm = make_armature("OathBroken", humanoid_bones(h, stoop=0.18))
    plate = material("ob_plate", hexc("#3a3448"), 0.55, 0.7, hexc("#6a2cb0"), 0.25)
    cloth = material("ob_cloth", hexc("#141019"), 0.95)
    rust = material("ob_crown", hexc("#8f8aa0"), 0.6, 0.6)
    eye = material("ob_eye", hexc("#d070ff"), 0.2, 0.0, hexc("#d070ff"), 8.0)
    blade = material("ob_blade", hexc("#b8c0d0"), 0.3, 0.85, hexc("#8a60c0"), 0.6)
    core = material("ob_core", hexc("#6a2cb0"), 0.4, 0.0, hexc("#a040ff"), 3.0)
    mb = MeshBuilder()
    s = h
    st = 0.18
    # Legs in greaves under a torn tabard.
    for side, t, sh in ((1, "thigh.L", "shin.L"), (-1, "thigh.R", "shin.R")):
        mb.cone(0.13 * s, 0.11 * s, 0.46 * s, (side * 0.12 * s, 0.01, 0.73 * s), t, plate, segs=6)
        mb.cone(0.12 * s, 0.09 * s, 0.46 * s, (side * 0.12 * s, 0.01, 0.28 * s), sh, plate, segs=6)
        mb.box((0.16 * s, 0.32 * s, 0.08 * s), (side * 0.12 * s, 0.06, 0.04 * s), sh, plate)
    mb.box((0.46 * s, 0.06, 0.7 * s), (0, 0.18 * s, 0.75 * s), "hips", cloth, rot=(-6, 0, 0))
    mb.box((0.46 * s, 0.06, 0.6 * s), (0, -0.18 * s, 0.8 * s), "hips", cloth, rot=(6, 0, 0))
    # Hunched cuirass with a cracked violet core.
    mb.cone(0.3 * s, 0.38 * s, 0.32 * s, (0, st * 0.4, 1.27 * s), "spine", plate, segs=8)
    mb.box((0.74 * s, 0.42 * s, 0.36 * s), (0, st + 0.02, 1.5 * s), "chest", plate, rot=(-14, 0, 0))
    mb.ball(0.1 * s, (0, st + 0.26 * s, 1.44 * s), "chest", core, segs=6, rings=4)
    # Spiked pauldrons.
    for side in (1, -1):
        bone = "upper_arm.L" if side > 0 else "upper_arm.R"
        mb.ball(0.2 * s, (side * 0.36 * s, st, 1.6 * s), bone, plate, scale=(1.2, 1.1, 0.8), segs=6, rings=4)
        mb.cone(0.07 * s, 0.0, 0.34 * s, (side * 0.46 * s, st - 0.04, 1.78 * s), bone, rust, segs=4, rot=(0, side * 30, 0))
    # Long arms (they hang below the knee: the wrongness reads at a distance).
    for side, ua, fa, hd in ((1, "upper_arm.L", "forearm.L", "hand.L"), (-1, "upper_arm.R", "forearm.R", "hand.R")):
        mb.cone(0.1 * s, 0.09 * s, 0.36 * s, (side * 0.31 * s, st, 1.4 * s), ua, cloth, segs=6)
        mb.cone(0.11 * s, 0.08 * s, 0.36 * s, (side * 0.33 * s, st + 0.04, 1.1 * s), fa, plate, segs=6)
        mb.box((0.12 * s, 0.14 * s, 0.18 * s), (side * 0.33 * s, st + 0.06, 0.88 * s), hd, plate)
    # Helm: visor slit eyes, broken crown of uneven spikes.
    mb.box((0.3 * s, 0.34 * s, 0.34 * s), (0, st + 0.06, 1.82 * s), "head", plate)
    for side in (1, -1):
        mb.ball(0.035 * s, (side * 0.07 * s, st + 0.23 * s, 1.84 * s), "head", eye, segs=6, rings=4)
    for i, (x, hgt, tilt) in enumerate(((-0.13, 0.28, -20), (-0.05, 0.16, -5), (0.04, 0.34, 4), (0.12, 0.12, 25))):
        mb.cone(0.04 * s, 0.0, hgt * s, (x * s, st + 0.05, (2.0 + hgt * 0.5) * s), "head", rust, segs=4, rot=(0, tilt, 0))
    # Greatsword in the right hand, notched oath-blade.
    hx, hy = -0.34 * s, st + 0.1
    mb.box((0.06, 0.06, 0.3 * s), (hx, hy, 0.88 * s), "hand.R", rust)
    mb.box((0.36 * s, 0.08, 0.05), (hx, hy, 0.75 * s), "hand.R", rust)
    # Blade held point-down and forward, so the tip clears the ground.
    mb.box((0.1 * s, 0.03, 1.3 * s), (hx, hy + 0.53 * s, 0.38 * s), "hand.R", blade, rot=(55, 0, 0))
    body = mb.build("OathBroken", arm)

    clip(arm, "Idle", 40, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.L": (0, 0, 4)},
        20: {"chest": (5, 0, 3), "head": (6, -8, 4), "upper_arm.L": (-6, 0, 8)},
        40: {"chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.L": (0, 0, 4)},
    })
    clip(arm, "Walk", 24, {
        1: {"thigh.L": (25, 0, 0), "shin.L": (-10, 0, 0), "thigh.R": (-25, 0, 0), "shin.R": (-30, 0, 0), "upper_arm.L": (-20, 0, 0), "chest": (0, 6, 0)},
        12: {"thigh.L": (-25, 0, 0), "shin.L": (-30, 0, 0), "thigh.R": (25, 0, 0), "shin.R": (-10, 0, 0), "upper_arm.L": (20, 0, 0), "chest": (0, -6, 0)},
        24: {"thigh.L": (25, 0, 0), "shin.L": (-10, 0, 0), "thigh.R": (-25, 0, 0), "shin.R": (-30, 0, 0), "upper_arm.L": (-20, 0, 0), "chest": (0, 6, 0)},
    })
    clip(arm, "Attack", 28, {
        1: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0), "upper_arm.L": (0, 0, 0)},
        12: {"upper_arm.R": (-165, 0, -10), "forearm.R": (-30, 0, 0), "chest": (-18, 0, 0), "upper_arm.L": (-140, 0, 10)},
        17: {"upper_arm.R": (-20, 0, 0), "forearm.R": (0, 0, 0), "chest": (28, 0, 0), "upper_arm.L": (-10, 0, 0)},
        28: {"upper_arm.R": (0, 0, 0), "forearm.R": (0, 0, 0), "chest": (0, 0, 0), "upper_arm.L": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Hurt", 14, {
        1: {"chest": (0, 0, 0), "head": (0, 0, 0)},
        4: {"chest": (-20, 0, -8), "head": (-16, 0, 0)},
        14: {"chest": (0, 0, 0), "head": (0, 0, 0)},
    }, loop=False)
    clip(arm, "Death", 40, {
        1: {"root": {"loc": (0, 0, 0)}, "thigh.L": (0, 0, 0), "thigh.R": (0, 0, 0), "shin.L": (0, 0, 0), "shin.R": (0, 0, 0), "chest": (0, 0, 0), "head": (0, 0, 0), "upper_arm.R": (0, 0, 0)},
        18: {"root": {"loc": (0, 0, -0.55)}, "thigh.L": (-85, 0, 0), "thigh.R": (-85, 0, 0), "shin.L": (95, 0, 0), "shin.R": (95, 0, 0), "chest": (25, 0, 0), "head": (20, 0, 0), "upper_arm.R": (-10, 0, 0)},
        40: {"root": {"loc": (0, 0, -0.62)}, "thigh.L": (-85, 0, 0), "thigh.R": (-85, 0, 0), "shin.L": (95, 0, 0), "shin.R": (95, 0, 0), "chest": (48, 0, 0), "head": (35, 0, 0), "upper_arm.R": (-10, 0, 0)},
    }, loop=False)
    export(os.path.join(out, "oathbroken.glb"), [arm, body])


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if argv else os.path.join(os.getcwd(), "assets", "characters", "sanctuary")
    os.makedirs(out, exist_ok=True)
    build_ilyra(out)
    build_joric(out)
    build_oathbroken(out)
    print("SANCTUARY_CHARACTERS_DONE", out)


main()
