"""Monumental Sanctuary architecture and statuary, built headless in Blender and exported as GLB.

  blender --background --factory-startup --python tools/blender/build_sanctuary_monuments.py -- <out_dir>

Pieces (metres, +Y forward in Blender = -Z forward in Godot):
  founder_planted / founder_raised / founder_kneel  ~9-10 m founders of the Order with an 8 m blade.
      The blade is its own object named "Blade" so the game can light it when the puzzle is right.
  founder_pedestal       carved octagonal plinth (3.6 m across) with a relief band.
  guardian_colossus      ~19 m hooded, chained, oath-bound guardian; a crown of seven blades behind.
  order_bell             lathe-turned bell (1 m) with crown loops and an inscription band.
  gothic_arch            pointed masonry arch of voussoir blocks (6 m span, 10 m tall).
  order_column           ribbed column with base and capital (12 m).
  buttress               stepped flying-buttress pier (10 m).

Design for the ASCII pass: large readable silhouettes, carved breaks (joints, folds, bands) at a
scale of 0.2-0.6 m so the glyph grid catches them, no sub-cell noise.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector


def lin(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c)


def material(name, color, rough=0.85, metal=0.0, emit=None, strength=0.0):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    if not m.use_nodes:
        m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*lin(color), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*lin(emit), 1.0)
        b.inputs["Emission Strength"].default_value = strength
    return m


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


class MB:
    """Mesh builder: accumulates parts into one bmesh with material slots."""

    def __init__(self):
        self.bm = bmesh.new()
        self.mats = []

    def mi(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def _merge(self, tmp, matrix, mat, smooth=False):
        bmesh.ops.transform(tmp, matrix=matrix, verts=tmp.verts)
        idx = self.mi(mat)
        remap = {}
        for v in tmp.verts:
            remap[v] = self.bm.verts.new(v.co)
        for f in tmp.faces:
            try:
                nf = self.bm.faces.new([remap[v] for v in f.verts])
            except ValueError:
                continue
            nf.material_index = idx
            nf.smooth = smooth
        tmp.free()

    def box(self, size, loc, mat, rot=(0, 0, 0)):
        t = bmesh.new()
        bmesh.ops.create_cube(t, size=1.0)
        m = Matrix.Translation(loc) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*size, 1))
        self._merge(t, m, mat)

    def lathe(self, profile, loc, mat, segs=16, fold=None, rot=(0, 0, 0), scale=(1, 1, 1), smooth=True, cap=True):
        """profile: [(radius, z)] bottom->top. fold(theta, z) -> radius multiplier (robe folds)."""
        t = bmesh.new()
        rings = []
        for (r, z) in profile:
            ring = []
            for i in range(segs):
                a = 2 * math.pi * i / segs
                rr = r * (fold(a, z) if fold else 1.0)
                ring.append(t.verts.new((rr * math.cos(a), rr * math.sin(a), z)))
            rings.append(ring)
        for k in range(len(rings) - 1):
            a, b = rings[k], rings[k + 1]
            for i in range(segs):
                j = (i + 1) % segs
                t.faces.new([a[i], a[j], b[j], b[i]])
        if cap:
            if profile[0][0] > 1e-4:
                t.faces.new(list(reversed(rings[0])))
            if profile[-1][0] > 1e-4:
                t.faces.new(rings[-1])
        m = Matrix.Translation(loc) @ Euler([math.radians(x) for x in rot]).to_matrix().to_4x4() @ Matrix.Diagonal((*scale, 1))
        self._merge(t, m, mat, smooth)

    def limb(self, p0, p1, r0, r1, mat, segs=10):
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        length = d.length
        t = bmesh.new()
        bmesh.ops.create_cone(t, cap_ends=True, segments=segs, radius1=r0, radius2=r1, depth=length)
        q = Vector((0, 0, 1)).rotation_difference(d.normalized())
        m = Matrix.Translation((p0 + p1) * 0.5) @ q.to_matrix().to_4x4()
        self._merge(t, m, mat, True)

    def ball(self, r, loc, mat, scale=(1, 1, 1), segs=12, rings=8):
        t = bmesh.new()
        bmesh.ops.create_uvsphere(t, u_segments=segs, v_segments=rings, radius=r)
        self._merge(t, Matrix.Translation(loc) @ Matrix.Diagonal((*scale, 1)), mat, True)

    def torus(self, R, r, loc, mat, rot=(0, 0, 0), segs=12, sides=6):
        t = bmesh.new()
        rings = []
        for i in range(segs):
            a = 2 * math.pi * i / segs
            ring = []
            for j in range(sides):
                b = 2 * math.pi * j / sides
                rr = R + r * math.cos(b)
                ring.append(t.verts.new((rr * math.cos(a), rr * math.sin(a), r * math.sin(b))))
            rings.append(ring)
        for i in range(segs):
            a, b2 = rings[i], rings[(i + 1) % segs]
            for j in range(sides):
                k = (j + 1) % sides
                t.faces.new([a[j], b2[j], b2[k], a[k]])
        m = Matrix.Translation(loc) @ Euler([math.radians(x) for x in rot]).to_matrix().to_4x4()
        self._merge(t, m, mat, True)

    def prism(self, outline, depth, loc, mat, rot=(0, 0, 0)):
        """Extrude a 2D outline [(x, z)] along Y by depth."""
        t = bmesh.new()
        front = [t.verts.new((x, -depth / 2, z)) for (x, z) in outline]
        back = [t.verts.new((x, depth / 2, z)) for (x, z) in outline]
        t.faces.new(front)
        t.faces.new(list(reversed(back)))
        n = len(outline)
        for i in range(n):
            j = (i + 1) % n
            t.faces.new([front[i], back[i], back[j], front[j]])
        bmesh.ops.recalc_face_normals(t, faces=t.faces)
        m = Matrix.Translation(loc) @ Euler([math.radians(x) for x in rot]).to_matrix().to_4x4()
        self._merge(t, m, mat)

    def build(self, name):
        me = bpy.data.meshes.new(name)
        bmesh.ops.recalc_face_normals(self.bm, faces=self.bm.faces)
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(name, me)
        bpy.context.scene.collection.objects.link(ob)
        return ob


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True, export_animations=False, export_materials="EXPORT")
    print("EXPORTED", os.path.basename(path), os.path.getsize(path))


# ------------------------------------------------------------------------------------------------
# Parts
# ------------------------------------------------------------------------------------------------
def robe_fold(depth=0.07, count=9, start=0.0, end=99.0):
    def f(a, z):
        if z < start or z > end:
            return 1.0
        return 1.0 + depth * math.sin(a * count + z * 0.6) + depth * 0.5 * math.sin(a * count * 2.3 + 1.7)
    return f


def sword(mb_blade, mb_hilt, base, length, width, steel, bronze, tilt=(0, 0, 0)):
    """A blade standing point-down at `base` (the tip) rising +Z, with crossguard, grip, pommel.
    `tilt` (deg) rotates the whole sword about the tip. Returns the pommel point."""
    rot = Euler([math.radians(a) for a in tilt]).to_matrix().to_4x4()
    tip = Vector(base)
    def P(x, y, z):
        return tip + (rot @ Vector((x, y, z)))
    # Blade: diamond section tapering to the point, with a fuller groove line.
    blade_len = length * 0.78
    w, th = width, width * 0.18
    sec = [(w / 2, 0), (0, th), (-w / 2, 0), (0, -th)]
    t = bmesh.new()
    rings = []
    for (s, z) in [(0.0, 0.0), (0.55, blade_len * 0.12), (0.92, blade_len * 0.5), (1.0, blade_len)]:
        rings.append([t.verts.new((x * s, y * s, z)) for (x, y) in sec])
    for k in range(len(rings) - 1):
        for i in range(4):
            j = (i + 1) % 4
            t.faces.new([rings[k][i], rings[k][j], rings[k + 1][j], rings[k + 1][i]])
    t.faces.new(rings[-1])
    mb_blade._merge(t, Matrix.Translation(tip) @ rot, steel)
    # Crossguard (swept), grip and pommel.
    g = blade_len
    mb_hilt.box((w * 3.4, th * 3.2, w * 0.42), P(0, 0, g + w * 0.21), bronze, rot=tilt)
    for side in (-1, 1):
        mb_hilt.box((w * 0.5, th * 3.0, w * 0.5), P(side * w * 1.85, 0, g + w * 0.45), bronze, rot=tilt)
    grip = length * 0.17
    mb_hilt.limb(P(0, 0, g + w * 0.42), P(0, 0, g + w * 0.42 + grip), w * 0.22, w * 0.2, bronze, 8)
    mb_hilt.ball(w * 0.42, P(0, 0, g + w * 0.42 + grip + w * 0.3), bronze, segs=8, rings=6)
    return P(0, 0, g + w * 0.42 + grip)


def figure(mb, h, stone, dark, pose="planted", hood=True, chains=None, accent=None):
    """A robed founder ~h tall standing at the origin facing +Y. Returns (hand_point, sword_tilt)."""
    s = h / 9.0
    fold = robe_fold(0.075, 9, 0.0, 4.6 * s)
    kneel = pose == "kneel"
    if kneel:
        # Kneeling: a low wide robe mass, torso upright, one knee forward.
        mb.lathe([(1.9 * s, 0), (1.95 * s, 0.4 * s), (1.6 * s, 1.6 * s), (1.15 * s, 2.6 * s), (0.95 * s, 3.2 * s)], (0, -0.2 * s, 0), stone, 18, fold)
        mb.ball(0.75 * s, (0.5 * s, 1.2 * s, 1.4 * s), stone, scale=(1.0, 1.4, 0.8))
        top = 3.2 * s
    else:
        # Standing robe: a flared hem, narrowing to the waist, with deep folds.
        mb.lathe([(1.55 * s, 0), (1.62 * s, 0.35 * s), (1.35 * s, 1.6 * s), (1.05 * s, 3.4 * s), (0.86 * s, 4.8 * s)], (0, 0, 0), stone, 20, fold)
        top = 4.8 * s
    # Belt, torso and cape mass.
    mb.lathe([(0.9 * s, 0), (0.92 * s, 0.35 * s)], (0, 0, top - 0.1 * s), dark, 16)
    mb.lathe([(0.88 * s, 0), (1.0 * s, 1.1 * s), (1.08 * s, 1.9 * s), (0.7 * s, 2.35 * s)], (0, 0, top + 0.25 * s), stone, 16, robe_fold(0.04, 7))
    chest_top = top + 2.35 * s
    # Cape falling behind from the shoulders.
    mb.prism([(-1.2 * s, 0), (1.2 * s, 0), (1.05 * s, chest_top - 0.2 * s), (-1.05 * s, chest_top - 0.2 * s)], 0.25 * s, (0, -0.75 * s, 0.05 * s), stone)
    # Shoulders / pauldrons.
    for side in (-1, 1):
        mb.ball(0.5 * s, (side * 0.95 * s, 0, chest_top - 0.25 * s), stone, scale=(1.2, 1.0, 0.75))
    # Mantle: a capelet over the shoulders, so the silhouette is a cloaked figure, not a pawn.
    mb.lathe([(1.45 * s, 0), (1.3 * s, 0.35 * s), (0.85 * s, 0.85 * s), (0.45 * s, 1.05 * s)], (0, 0, chest_top - 0.75 * s), stone, 16, robe_fold(0.06, 8), scale=(1.0, 0.85, 1.0))
    # Head and hood: a peaked hood hanging forward over a dark face-void (reads as shadow in ASCII).
    hz = chest_top + 0.55 * s
    if hood:
        mb.lathe([(0.66 * s, 0.0), (0.72 * s, 0.45 * s), (0.62 * s, 0.95 * s), (0.34 * s, 1.35 * s), (0.05 * s, 1.75 * s)], (0, -0.05 * s, hz - 0.45 * s), stone, 14, robe_fold(0.05, 6), scale=(0.92, 1.1, 1.0), rot=(-10, 0, 0))
        mb.ball(0.44 * s, (0, 0.42 * s, hz + 0.15 * s), dark, scale=(0.95, 0.55, 1.2), segs=10, rings=6)
        # The hood's front edge: a raised lip framing the void.
        mb.torus(0.5 * s, 0.07 * s, (0, 0.52 * s, hz + 0.15 * s), stone, rot=(90, 0, 0), segs=14, sides=5)
    else:
        mb.ball(0.42 * s, (0, 0.05 * s, hz + 0.2 * s), stone, scale=(0.9, 1.0, 1.15))
    if accent is not None and hood:
        mb.torus(0.62 * s, 0.045 * s, (0, 0.05 * s, hz + 0.55 * s), accent, rot=(-10, 0, 0), segs=16, sides=5)
    # Arms reach to a two-handed grip in front of the chest.
    sh_z = chest_top - 0.35 * s
    if pose == "salute":
        hand = Vector((0, 1.0 * s, chest_top - 0.55 * s))
        tilt = (180, 0, 0)
    elif kneel:
        hand = Vector((0, 1.55 * s, top + 0.75 * s))
        tilt = (0, 0, 0)
    else:
        hand = Vector((0, 1.15 * s, chest_top - 0.6 * s))
        tilt = (0, 0, 0)
    for side in (-1, 1):
        sh = Vector((side * 0.98 * s, 0.05 * s, sh_z))
        el = Vector((side * 0.85 * s, 0.6 * s, (sh_z + hand.z) * 0.5 - 0.1 * s))
        mb.limb(sh, el, 0.34 * s, 0.3 * s, stone, 10)
        mb.limb(el, hand + Vector((side * 0.2 * s, -0.05 * s, 0)), 0.3 * s, 0.24 * s, stone, 10)
        mb.ball(0.24 * s, hand + Vector((side * 0.18 * s, 0, side * 0.12 * s)), stone, scale=(1.0, 1.2, 0.9), segs=8, rings=6)
        if chains is not None:
            mb.torus(0.32 * s, 0.07 * s, el + (hand - el) * 0.8, chains, rot=(90, 0, 0), segs=10, sides=5)
            # Broken chain links hanging from the shackle.
            for k in range(4):
                mb.torus(0.16 * s, 0.045 * s, el + (hand - el) * 0.8 + Vector((side * 0.1 * s, 0, -0.35 * s * (k + 1))), chains, rot=(0 if k % 2 else 90, 90, 0), segs=8, sides=4)
    return hand, tilt


def pommel_length(hand_z, width):
    """Sword length whose pommel-grip sits at hand_z when the tip rests on the ground."""
    return (hand_z - 0.42 * width - 0.05) / 0.95


def founder(out, pose, name):
    reset()
    stone = material("stone_bone", "#b8ad98", 0.9)
    dark = material("stone_shadow", "#3a3430", 0.95)
    steel = material("blade_iron", "#8c9098", 0.45, 0.6)
    bronze = material("bronze_old", "#9a7038", 0.5, 0.7)
    body = MB()
    hand, tilt = figure(body, 9.0, stone, dark, pose)
    blade = MB()
    hilt = MB()
    w = 0.62
    if pose == "salute":
        L = 6.2
        tip_z = hand.z + 0.78 * L + 0.42 * w + 0.085 * L
        sword(blade, hilt, Vector((0, hand.y + 0.05, tip_z)), L, w, steel, bronze, tilt=(180, 0, 0))
    else:
        L = pommel_length(hand.z, w)
        sword(blade, hilt, Vector((0, hand.y + 0.05, 0.05)), L, w, steel, bronze)
    export(os.path.join(out, name + ".glb"), [body.build("Founder"), hilt.build("Hilt"), blade.build("Blade")])


def pedestal(out):
    reset()
    stone = material("stone_bone", "#a89c86", 0.92)
    dark = material("stone_shadow", "#4a4238", 0.95)
    mb = MB()
    # Octagonal tiers: a stepped base, a carved drum, a cornice.
    mb.lathe([(2.05, 0), (2.05, 0.35)], (0, 0, 0), dark, 8, rot=(0, 0, 22.5))
    mb.lathe([(1.85, 0), (1.85, 0.3)], (0, 0, 0.35), stone, 8, rot=(0, 0, 22.5))
    mb.lathe([(1.6, 0), (1.55, 1.0)], (0, 0, 0.65), stone, 8, rot=(0, 0, 22.5))
    mb.lathe([(1.62, 0), (1.62, 0.1)], (0, 0, 1.1), dark, 8, rot=(0, 0, 22.5))   # relief band groove
    mb.lathe([(1.72, 0), (1.85, 0.3)], (0, 0, 1.65), stone, 8, rot=(0, 0, 22.5))
    # Relief: seven small blade glyphs around the drum (the Order's mark), one per face but the front.
    for i in range(8):
        a = math.radians(i * 45.0 + 90.0)
        if i == 0:
            continue
        p = Vector((math.cos(a) * 1.6, math.sin(a) * 1.6, 1.15))
        mb.box((0.1, 0.08, 0.62), p, dark, rot=(0, 0, math.degrees(a) + 90))
        mb.box((0.34, 0.08, 0.08), p + Vector((0, 0, 0.18)), dark, rot=(0, 0, math.degrees(a) + 90))
    # Front face (+Y): an inscription panel recess for the founder's name (text added in Godot).
    mb.box((1.3, 0.1, 0.62), (0, 1.5, 1.15), dark)
    export(os.path.join(out, "founder_pedestal.glb"), [mb.build("Pedestal")])


def colossus(out):
    reset()
    stone = material("stone_colossus", "#9ea39a", 0.9)
    dark = material("stone_shadow", "#24262a", 0.95)
    iron = material("iron_chain", "#4a4c52", 0.5, 0.8)
    steel = material("blade_iron", "#9aa0a8", 0.4, 0.65)
    bronze = material("bronze_old", "#a8782e", 0.45, 0.75)
    gold = material("oath_gold", "#ffd27a", 0.3, 0.0, "#ffc65a", 3.0)
    body = MB()
    hand, _t = figure(body, 19.0, stone, dark, "planted", hood=True, chains=iron, accent=gold)
    hilt = MB()
    blade = MB()
    sword(blade, hilt, Vector((0, hand.y + 0.1, 0.05)), pommel_length(hand.z, 1.25), 1.25, steel, bronze)
    # A crown of seven blades behind the head: the Order's seven, fanned in a half-ring.
    crown = MB()
    s = 19.0 / 9.0
    hz = (4.8 + 2.35 + 0.55) * s
    for i in range(7):
        a = math.radians(-60 + i * 20.0)
        base = Vector((math.sin(a) * 2.2, -1.2 * s, hz + math.cos(a) * 2.2 - 0.6))
        sword(crown, crown, base, 3.2, 0.26, steel, bronze, tilt=(0, math.degrees(a), 0))
    crown.torus(2.25, 0.12, (0, -1.2 * s, hz - 0.6), gold, rot=(90, 0, 0), segs=28, sides=6)
    export(os.path.join(out, "guardian_colossus.glb"), [body.build("Colossus"), hilt.build("Hilt"), blade.build("Blade"), crown.build("Crown")])


def bell(out):
    reset()
    bronze = material("bell_bronze", "#b0823c", 0.38, 0.85)
    dark = material("bell_band", "#5a3e1a", 0.6, 0.7)
    mb = MB()
    prof = [(0.5, 0.0), (0.52, 0.04), (0.47, 0.12), (0.38, 0.35), (0.33, 0.62), (0.32, 0.8), (0.27, 0.92), (0.12, 0.98), (0.0, 1.0)]
    mb.lathe(prof, (0, 0, 0), bronze, 24, cap=False)
    # Inner wall so the mouth reads dark, not hollow.
    inner = [(r * 0.86, z * 0.94) for (r, z) in prof[1:-1]]
    mb.lathe(list(reversed(inner)), (0, 0, 0.02), dark, 20, cap=False)
    mb.lathe([(0.355, 0), (0.355, 0.07)], (0, 0, 0.5), dark, 24)     # inscription band
    mb.lathe([(0.485, 0), (0.49, 0.035)], (0, 0, 0.1), dark, 24)     # lip ridge
    for i in range(3):
        mb.torus(0.09, 0.025, (0, 0, 1.05), bronze, rot=(90, 0, i * 60), segs=10, sides=5)
    mb.limb((0, 0, 0.3), (0, 0, 0.0), 0.04, 0.03, dark, 6)           # clapper rod
    mb.ball(0.075, (0, 0, 0.02), dark, segs=8, rings=6)
    export(os.path.join(out, "order_bell.glb"), [mb.build("Bell")])


def gothic_arch(out):
    reset()
    stone = material("stone_arch", "#9a9284", 0.9)
    dark = material("stone_joint", "#4e483f", 0.95)
    mb = MB()
    span, spring, depth = 6.0, 5.5, 1.6
    # Piers with base mouldings and capitals.
    for side in (-1, 1):
        x = side * (span / 2 + 0.6)
        mb.box((1.2, depth, spring), (x, 0, spring / 2), stone)
        mb.box((1.5, depth + 0.3, 0.45), (x, 0, 0.22), dark)
        mb.box((1.45, depth + 0.2, 0.35), (x, 0, spring - 0.1), dark)
    # Pointed (equilateral) arch: each half is an arc of radius = span centred on the opposite
    # springing point; voussoirs sit radially with alternating stone and dark joints.
    r = span
    n = 9
    for side in (-1, 1):
        cx = -side * span / 2          # left half (side -1) is centred on the right springing point
        for i in range(n):
            if side < 0:
                th = math.radians(180.0 - (i + 0.5) * 60.0 / n)
            else:
                th = math.radians((i + 0.5) * 60.0 / n)
            length = r * math.radians(60.0 / n) + 0.04
            pos = (cx + (r + 0.6) * math.cos(th), 0, spring + (r + 0.6) * math.sin(th))
            mb.box((1.2, depth, length), pos, stone if i % 2 == 0 else dark, rot=(0, -math.degrees(th), 0))
    # Keystone.
    mb.box((0.9, depth + 0.2, 1.4), (0, 0, spring + r * math.sin(math.radians(60)) + 0.7), dark)
    export(os.path.join(out, "gothic_arch.glb"), [mb.build("GothicArch")])


def column(out):
    reset()
    stone = material("stone_column", "#a49c8c", 0.9)
    dark = material("stone_joint", "#4e483f", 0.95)
    mb = MB()
    h = 12.0
    mb.lathe([(1.0, 0), (1.0, 0.4), (0.85, 0.55), (0.82, 0.9)], (0, 0, 0), dark, 12)
    rib = lambda a, z: 1.0 + 0.07 * (1 if int(a / (2 * math.pi) * 16) % 2 == 0 else -1)
    mb.lathe([(0.7, 0), (0.66, h * 0.5), (0.62, h - 2.0)], (0, 0, 0.9), stone, 16, rib)
    for k in range(1, 6):
        mb.lathe([(0.72, 0), (0.72, 0.12)], (0, 0, 0.9 + k * (h - 2.9) / 6), dark, 16)   # drum joints
    mb.lathe([(0.62, 0), (0.95, 0.7), (1.15, 1.0), (1.15, 1.25)], (0, 0, h - 1.1), dark, 12)
    export(os.path.join(out, "order_column.glb"), [mb.build("Column")])


def buttress(out):
    reset()
    stone = material("stone_arch", "#8e877a", 0.92)
    dark = material("stone_joint", "#4e483f", 0.95)
    mb = MB()
    # Stepped pier, wider at the foot, with set-offs and a gabled cap.
    steps = [(2.2, 1.8, 3.0), (1.8, 1.6, 3.0), (1.4, 1.4, 3.0)]
    z = 0.0
    for (w, d, hh) in steps:
        mb.box((w, d, hh), (0, -d / 2 + 0.9, z + hh / 2), stone)
        mb.prism([(-w / 2, 0), (w / 2, 0), (w / 2, 0.35), (-w / 2, 0.0)], d, (0, -d / 2 + 0.9, z + hh), dark, rot=(0, 0, 0))
        z += hh
    mb.prism([(-0.8, 0), (0.8, 0), (0, 1.2)], 1.4, (0, 0.2, z), stone)
    export(os.path.join(out, "buttress.glb"), [mb.build("Buttress")])


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    out = argv[0] if argv else os.path.join(os.getcwd(), "assets", "environments", "sanctuary_monuments")
    os.makedirs(out, exist_ok=True)
    random.seed(7)
    founder(out, "planted", "founder_planted")
    founder(out, "salute", "founder_raised")
    founder(out, "kneel", "founder_kneel")
    pedestal(out)
    colossus(out)
    bell(out)
    gothic_arch(out)
    column(out)
    buttress(out)
    print("SANCTUARY_MONUMENTS_DONE", out)


if __name__ == "__main__" and not os.environ.get("SANCTUARY_KIT_IMPORT"):
    main()
