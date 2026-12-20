"""Vareth forest v2: tree families and root pieces built as real tube meshes in Blender.

  blender -b --factory-startup --python tools/blender/build_vareth_forest.py -- [out_dir] [blend_dir]

Out: assets/environment/vareth/trees/*.glb; sources: assets/blender_sources/vareth/forest/*.blend.

Why a v2: the v1 trees were curve sweeps with ivy-leaf cards (smooth tubes, giant plastic leaves).
Here every limb is a bmesh tube with:
  - bark UVs at a constant texel density (u wraps the girth in whole tiles, v runs with the grain,
    BARK_TILE metres per tile) for the scanned bark (Mobile Trees trunk + normal);
  - gnarled cross-sections (low-frequency radius noise) and buttress flutes at the trunk foot;
  - recursive branching (trunk -> limbs -> boughs -> twigs) with forks, droop and wander;
  - canopy of leafy-branchlet cards (the Mobile Trees branchlet atlas, one branchlet per card,
    stem at the card's bottom centre), anchored on twig ends and along boughs.
Families: giant (3), elder beech (hero), tall-narrow (2), twisted-old (2), mid (2), young,
part-dead, dead, corrupted (2, blackened bark, sparse withered leaves, black growth wrapping the
trunk, a few fissure glows). Root pieces keep the v1 names (root_arch, root_bridge, root_wall,
root_climb, root_tangle, root_sigil) so locations need no changes; root_wall is now a curtain of
roots grown down over a gateway, not crossed tubes.

Material names (bound in Godot by vareth_kit): v_bark_uv, v_bark_uv_dark, v_branchlet, v_branchlet_gold,
v_branchlet_wither, v_corrupt_uv, v_scar, v_glow_violet, v_glow_amber (distinct from the v1 names, whose
leaves use atlas UVs in UV2).
Blender +Y = Godot -Z. Origin: trunk base centre at ground level (z = 0).
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector, noise

ARGS = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = ARGS[0] if len(ARGS) > 0 else os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "trees")
BLEND = ARGS[1] if len(ARGS) > 1 else os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth", "forest")
os.makedirs(OUT, exist_ok=True)
os.makedirs(BLEND, exist_ok=True)
BARK_TILE = 1.6          # metres of bark per texture tile, around and along


# ------------------------------------------------------------------------------------ basics ---
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mat(name, rgb, emit=None):
    m = bpy.data.materials.get(name)
    if m is None:
        m = bpy.data.materials.new(name)
        m.use_nodes = True
        p = m.node_tree.nodes["Principled BSDF"]
        p.inputs["Base Color"].default_value = (*rgb, 1.0)
        p.inputs["Roughness"].default_value = 0.9
        if emit:
            p.inputs["Emission Color"].default_value = (*emit, 1.0)
            p.inputs["Emission Strength"].default_value = 4.0
    return m


class Builder:
    """Collects tube and card geometry into one bmesh with material slots and one UV layer."""

    def __init__(self, name):
        self.name = name
        self.bm = bmesh.new()
        self.uv = self.bm.loops.layers.uv.new("UVMap")
        self.mats = []

    def slot(self, m):
        if m not in self.mats:
            self.mats.append(m)
        return self.mats.index(m)

    def tube(self, pts, radii, m, ring=10, seed=0.0, gnarl=0.1, flutes=0, flute_amp=0.0, flute_len=0.0, cap=True):
        """Sweeps a ring along pts. Parallel-transport frames; constant texel UVs."""
        si = self.slot(m)
        n = len(pts)
        if n < 2:
            return
        tangents = []
        for i in range(n):
            a = pts[max(0, i - 1)]
            b = pts[min(n - 1, i + 1)]
            tangents.append((b - a).normalized())
        ref = Vector((0, 0, 1)) if abs(tangents[0].z) < 0.9 else Vector((1, 0, 0))
        nrm = tangents[0].cross(ref).normalized()
        frames = []
        for i in range(n):
            t = tangents[i]
            nrm = (nrm - t * nrm.dot(t)).normalized()
            frames.append((nrm.copy(), t.cross(nrm).normalized()))
        u_tiles = max(1, round(2 * math.pi * radii[0] / BARK_TILE))
        rings = []
        vlen = 0.0
        for i in range(n):
            if i > 0:
                vlen += (pts[i] - pts[i - 1]).length
            nn, bb = frames[i]
            r = radii[i]
            ring_verts = []
            for k in range(ring + 1):
                th = math.tau * k / ring
                kk = k % ring
                thk = math.tau * kk / ring
                g = 1.0 + gnarl * noise.noise(Vector((math.cos(thk) * 1.3 + seed, math.sin(thk) * 1.3, vlen * 0.35 + seed)))
                if flutes and vlen < flute_len:
                    f = (1.0 - vlen / flute_len) ** 2
                    g += flute_amp * f * max(0.0, math.cos(thk * flutes)) ** 3
                off = (nn * math.cos(thk) + bb * math.sin(thk)) * r * g
                ring_verts.append((pts[i] + off, (k / ring * u_tiles, vlen / BARK_TILE)))
            rings.append(ring_verts)
        bv = [[self.bm.verts.new(p) for p, _ in rv] for rv in rings]
        for i in range(n - 1):
            for k in range(ring):
                quad = [bv[i][k], bv[i][k + 1], bv[i + 1][k + 1], bv[i + 1][k]]
                uvs = [rings[i][k][1], rings[i][k + 1][1], rings[i + 1][k + 1][1], rings[i + 1][k][1]]
                try:
                    f = self.bm.faces.new(quad)
                except ValueError:
                    continue
                f.material_index = si
                f.smooth = True
                for loop, uvc in zip(f.loops, uvs):
                    loop[self.uv].uv = uvc
        if cap and radii[-1] > 0.0:
            tip = self.bm.verts.new(pts[-1] + tangents[-1] * radii[-1] * 1.5)
            for k in range(ring):
                try:
                    f = self.bm.faces.new([bv[-1][k], bv[-1][k + 1], tip])
                except ValueError:
                    continue
                f.material_index = si
                f.smooth = True
                for loop, uvc in zip(f.loops, [rings[-1][k][1], rings[-1][k + 1][1], (rings[-1][k][1][0], rings[-1][k][1][1] + 0.3)]):
                    loop[self.uv].uv = uvc

    def card(self, base, out, size, m, rng, roll=None):
        """One branchlet card: stem (bottom centre) at base, growing along out."""
        si = self.slot(m)
        up = out.normalized()
        side = up.cross(Vector((0, 0, 1)))
        if side.length < 0.05:
            side = Vector((1, 0, 0))
        side.normalize()
        side = Matrix.Rotation(rng.uniform(-math.pi, math.pi) if roll is None else roll, 3, up) @ side
        w = size * 0.5
        c = [base - side * w, base + side * w, base + side * w + up * size, base - side * w + up * size]
        vs = [self.bm.verts.new(p) for p in c]
        f = self.bm.faces.new(vs)
        f.material_index = si
        flip = rng.random() < 0.5
        for loop, (u, v) in zip(f.loops, [(0, 0), (1, 0), (1, 1), (0, 1)]):
            loop[self.uv].uv = ((1 - u) if flip else u, v)

    def box(self, center, size, m, rot=None):
        si = self.slot(m)
        mtx = Matrix.Translation(center) @ (rot.to_4x4() if rot else Matrix.Identity(4)) @ Matrix.Diagonal((*size, 1))
        res = bmesh.ops.create_cube(self.bm, size=1.0, matrix=mtx)
        for v in res["verts"]:
            for f in v.link_faces:
                f.material_index = si

    def ball(self, center, r, m, squash=(1, 1, 1)):
        si = self.slot(m)
        mtx = Matrix.Translation(center) @ Matrix.Diagonal((r * squash[0], r * squash[1], r * squash[2], 1))
        res = bmesh.ops.create_icosphere(self.bm, subdivisions=1, radius=1.0, matrix=mtx)
        for v in res["verts"]:
            for f in v.link_faces:
                f.material_index = si
                f.smooth = True

    def finish(self):
        me = bpy.data.meshes.new(self.name)
        self.bm.normal_update()
        self.bm.to_mesh(me)
        self.bm.free()
        for m in self.mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        col = bpy.data.collections.new(self.name)
        bpy.context.scene.collection.children.link(col)
        col.objects.link(ob)
        return ob


def export(name, ob):
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(BLEND, name + ".blend"))
    bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, name + ".glb"), export_format="GLB", use_selection=False, export_apply=True, export_yup=True)
    print("VARETH_FOREST", name, "tris", tris)


# ------------------------------------------------------------------------------------ shapes ---
def path(start, direction, length, n, wander, rng, droop=0.0, seed=0.0, curl=0.0):
    pts = [start.copy()]
    d = direction.normalized()
    step = length / (n - 1)
    p = start.copy()
    for i in range(1, n):
        w = Vector((noise.noise(Vector((seed, i * 0.7, 1.3))), noise.noise(Vector((i * 0.7, seed, 2.1))), noise.noise(Vector((3.3, seed, i * 0.7))) * 0.5))
        d = (d + w * wander + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)) * wander * 0.3 - Vector((0, 0, droop))).normalized()
        if curl:
            d = Matrix.Rotation(curl, 3, Vector((0, 0, 1))) @ d
        p = p + d * step
        pts.append(p.copy())
    return pts


def taper(r0, r1, n, power=1.0):
    return [r0 + (r1 - r0) * ((i / (n - 1)) ** power) for i in range(n)]


class Spec:
    def __init__(self, **kw):
        self.height = 30.0
        self.trunk_r = 1.5
        self.trunk_frac = 0.55      # where the crown starts (fraction of height)
        self.lean = 0.06
        self.wander = 0.05
        self.limbs = 7
        self.limb_len = 0.38        # fraction of height
        self.limb_rise = (0.4, 1.0)
        self.boughs = 3
        self.twigs = 3
        self.droop = 0.03
        self.cards = 1.0            # canopy density multiplier
        self.card_size = 3.2
        self.flutes = 6
        self.flute_amp = 0.55
        self.gnarl = 0.12
        self.leaf = "v_branchlet"
        self.bark = "v_bark_uv"
        self.bare = 0.0             # fraction of limbs without leaves
        self.corrupt = False
        self.crown_spread = 1.0
        self.fork = False
        self.__dict__.update(kw)


def tree(name, seed, s):
    reset()
    rng = random.Random(seed)
    B = Builder(name)
    bark = mat(s.bark, (0.22, 0.17, 0.13))
    leaf = mat(s.leaf, (0.25, 0.4, 0.16))
    black = mat("v_corrupt_uv", (0.03, 0.02, 0.03))
    glow_v = mat("v_glow_violet", (0.3, 0.1, 0.5), emit=(0.6, 0.2, 0.9))
    glow_a = mat("v_glow_amber", (0.5, 0.3, 0.1), emit=(1.0, 0.6, 0.2))
    H = s.height
    trunk_h = H * s.trunk_frac
    lean = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0)).normalized() * s.lean
    n_tr = max(8, int(trunk_h / 1.6))
    tpts = path(Vector((0, 0, -0.8)), Vector((0, 0, 1)) + lean, trunk_h + 0.8, n_tr, s.wander, rng, seed=seed * 0.37)
    trad = [s.trunk_r * (1.18 - 0.5 * (i / (n_tr - 1)) ** 0.8) for i in range(n_tr)]
    B.tube(tpts, trad, bark, ring=14 if s.trunk_r > 1.0 else 10, seed=seed, gnarl=s.gnarl, flutes=s.flutes, flute_amp=s.flute_amp, flute_len=min(trunk_h * 0.35, s.trunk_r * 4.0), cap=False)
    # Buttress roots: wide flaring fins diving into the soil, between the flutes.
    for i in range(s.flutes):
        a = math.tau * (i + 0.5 * 0) / s.flutes + rng.uniform(-0.2, 0.2)
        out = Vector((math.cos(a), math.sin(a), 0))
        r = s.trunk_r
        p0 = Vector((0, 0, r * rng.uniform(1.0, 1.8)))
        pts = [p0, p0 + out * r * 0.9 + Vector((0, 0, -r * 0.6)), p0 + out * r * 1.9 + Vector((0, 0, -r * 1.2)), p0 + out * r * 3.0 + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), -r * 1.7 - 0.3)),
               p0 + out * r * 4.2 + Vector((0, 0, -r * 2.0 - 0.8))]
        B.tube(pts, [r * 0.55, r * 0.42, r * 0.3, r * 0.18, r * 0.07], bark, ring=8, seed=seed + i, gnarl=0.15)
    # Crown: limbs from the upper trunk, then boughs, then twigs; cards at twig tips and along boughs.
    anchors = []
    top = tpts[-1]
    limb_starts = []
    for i in range(s.limbs):
        f = 0.55 + 0.45 * (i / max(1, s.limbs - 1))
        idx = min(n_tr - 1, int(f * (n_tr - 1)))
        limb_starts.append(idx)
    if s.fork:
        limb_starts[-1] = n_tr - 1
        limb_starts[-2] = n_tr - 1
    for i, idx in enumerate(limb_starts):
        base = tpts[idx]
        a = math.tau * i / s.limbs * 1.618 + rng.uniform(-0.3, 0.3)
        d = Vector((math.cos(a) * s.crown_spread, math.sin(a) * s.crown_spread, rng.uniform(*s.limb_rise)))
        ll = H * s.limb_len * rng.uniform(0.8, 1.15) * (1.15 - 0.4 * (idx / n_tr))
        n_l = 7
        lpts = path(base, d, ll, n_l, 0.22, rng, droop=s.droop, seed=seed + i * 3.1)
        r0 = trad[idx] * rng.uniform(0.42, 0.55)
        B.tube(lpts, taper(r0, r0 * 0.18, n_l, 0.9), bark, ring=8, seed=seed + i, gnarl=0.1)
        bare = rng.random() < s.bare
        for b in range(s.boughs):
            k = 2 + int((n_l - 3) * (b + 0.5) / s.boughs)
            bb = lpts[min(k, n_l - 1)]
            bd = (d.normalized() + Vector((rng.uniform(-0.9, 0.9), rng.uniform(-0.9, 0.9), rng.uniform(0.0, 0.8)))).normalized()
            blen = ll * rng.uniform(0.4, 0.6)
            bpts = path(bb, bd, blen, 5, 0.3, rng, droop=s.droop * 1.5, seed=seed + i * 7 + b)
            br = r0 * (0.55 - 0.08 * b)
            B.tube(bpts, taper(br, br * 0.15, 5), bark, ring=6, seed=seed + b, gnarl=0.08)
            for t in range(s.twigs):
                tk = 1 + t % 3
                tb = bpts[min(tk + 1, 4)]
                td = (bd + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(0.1, 0.9)))).normalized()
                tpts2 = path(tb, td, blen * rng.uniform(0.35, 0.55), 3, 0.35, rng, seed=seed + t + b * 5 + i)
                B.tube(tpts2, [br * 0.4, br * 0.22, br * 0.06], bark, ring=5, gnarl=0.0)
                if not bare:
                    anchors.append((tpts2[-1], td))
                    anchors.append((tpts2[1], td))
            if not bare:
                anchors.append((bpts[-1], bd))
                anchors.append((bpts[3], bd))
        if not bare:
            anchors.append((lpts[-1], d.normalized()))
    # Leader at the top of narrow trees.
    if s.crown_spread < 0.8:
        lpts = path(top, Vector((0, 0, 1)), H * (1.0 - s.trunk_frac) * 0.9, 6, 0.08, rng, seed=seed + 99)
        B.tube(lpts, taper(trad[-1] * 0.8, 0.05, 6), bark, ring=8, seed=seed)
        for p in lpts[1:]:
            anchors.append((p, Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), 0.4)).normalized()))
    # Canopy cards: each anchor carries a small spray of branchlet cards.
    per = max(1, int(round(3 * s.cards)))
    for (p, d) in anchors:
        for c in range(per + rng.randint(0, 1)):
            out = (d * 0.6 + Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-0.2, 1.0)))).normalized()
            size = s.card_size * rng.uniform(0.75, 1.25)
            B.card(p + Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(-0.4, 0.2))) * size * 0.4, out, size, leaf, rng)
    # Corruption: black growth wrapping the trunk and a few small fissure glows.
    if s.corrupt:
        for k in range(5):
            a0 = rng.uniform(0, math.tau)
            pts = []
            for j in range(14):
                z = 0.2 + j * trunk_h * 0.06
                ang = a0 + j * 0.45
                rr = s.trunk_r * (1.12 - 0.4 * (z / trunk_h)) + 0.08
                pts.append(Vector((math.cos(ang) * rr, math.sin(ang) * rr, z)))
            B.tube(pts, taper(s.trunk_r * 0.16, 0.03, 14), black, ring=6, gnarl=0.2, seed=seed + k)
        for k in range(4):
            z = rng.uniform(0.6, trunk_h * 0.6)
            ang = rng.uniform(0, math.tau)
            rr = s.trunk_r * (1.1 - 0.45 * z / trunk_h)
            B.ball(Vector((math.cos(ang) * rr, math.sin(ang) * rr, z)), s.trunk_r * 0.09, glow_v if k % 2 == 0 else glow_a, squash=(0.6, 0.6, 2.2))
    ob = B.finish()
    export(name, ob)


# ------------------------------------------------------------------------------------ roots ----
def root_piece(name, seed, kind):
    reset()
    rng = random.Random(seed)
    B = Builder(name)
    bark = mat("v_bark_uv", (0.22, 0.17, 0.13))
    scar = mat("v_scar", (0.8, 0.75, 0.62))
    black = mat("v_corrupt_uv", (0.03, 0.02, 0.03))
    leaf = mat("v_branchlet", (0.25, 0.4, 0.16))

    def strand(pts, r0, r1, m=bark, ring=9, g=0.14):
        B.tube(pts, taper(r0, r1, len(pts), 0.8), m, ring=ring, seed=rng.uniform(0, 50), gnarl=g)

    if kind == "arch":          # great root arching over a path (span ~14 m, ~7 m high), braided
        for k in range(4):
            o = rng.uniform(-0.7, 0.7)
            pts = [Vector((-7.2, o, -1.6)), Vector((-6.2, o * 0.6, 1.5)), Vector((-4.2, o, 5.0)), Vector((-1.0, -o * 0.5, 7.0 + k * 0.3)),
                   Vector((2.5, o, 6.6)), Vector((5.0, -o * 0.4, 3.8)), Vector((6.6, o, 0.8)), Vector((7.2, o * 0.3, -1.6))]
            strand(pts, 1.15 - k * 0.22, 0.75 - k * 0.15, ring=10)
        for k in range(10):
            x = rng.uniform(-4.5, 4.5)
            z = 6.5 - abs(x) * 0.55
            pts = path(Vector((x, rng.uniform(-0.5, 0.5), z)), Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), -1)), rng.uniform(1.5, 3.5), 4, 0.25, rng, seed=k)
            strand(pts, 0.12, 0.02, ring=5, g=0.0)
    elif kind == "bridge":      # a fallen root grown across a gap (17 m), flat walkable crown
        pts = [Vector((-8.6, 0, -1.1)), Vector((-6.2, 0, 0.1)), Vector((-2.0, 0.2, 0.45)), Vector((2.0, -0.2, 0.45)), Vector((6.2, 0, 0.1)), Vector((8.6, 0, -1.1))]
        strand(pts, 1.35, 1.15, ring=12, g=0.08)
        for sd in (-1, 1):
            spts = [Vector((-7.2, sd * 0.95, -0.6)), Vector((-3.0, sd * 1.15, -0.05)), Vector((1.0, sd * 0.95, 0.05)), Vector((5.0, sd * 1.2, -0.25)), Vector((7.6, sd * 0.85, -0.9))]
            strand(spts, 0.5, 0.35, ring=8)
        for k in range(8):
            x = rng.uniform(-6, 6)
            pts = path(Vector((x, rng.uniform(-1, 1), -0.4)), Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), -1)), rng.uniform(1.0, 2.5), 4, 0.3, rng, seed=k)
            strand(pts, 0.18, 0.02, ring=5, g=0.0)
    elif kind == "wall":        # strangler roots (v3): a braided mass 7.5 m tall and ~8 m across.
        # v2 was a straight horizontal lintel with vertical strands hanging from it, which read as a
        # table on stilts. Here the strands spiral round each other, flare into buttress roots
        # that run out along the ground, and thin out and part at the top: grown, not hung.
        n = 7
        for k in range(n):
            a0 = math.tau * k / n + rng.uniform(-0.25, 0.25)
            twist = rng.uniform(1.2, 2.0) * (1 if k % 2 else -1)
            top = rng.uniform(6.2, 7.8)
            pts = []
            for j in range(10):
                t = j / 9
                z = -0.7 + t * (top + 0.7)
                rad = 2.9 * (1 - t) ** 2.6 + 0.45 + 1.4 * max(0.0, t - 0.7) ** 1.4
                ang = a0 + t * twist
                pts.append(Vector((math.cos(ang) * rad * 1.45 + rng.uniform(-0.12, 0.12), math.sin(ang) * rad * 0.7 + rng.uniform(-0.1, 0.1), z)))
            strand(pts, rng.uniform(0.42, 0.62), rng.uniform(0.05, 0.12), m=black if k == 3 else bark, ring=9, g=0.16)
        # Buttress feet running out along the ground and diving under it.
        for k in range(9):
            a = math.tau * k / 9 + rng.uniform(-0.3, 0.3)
            d = Vector((math.cos(a) * 1.4, math.sin(a) * 0.8, 0)).normalized()
            p0 = Vector((d.x * 1.8, d.y * 1.0, 0.6))
            pts = [p0, p0 + d * 1.2 + Vector((0, 0, -0.35)), p0 + d * 2.4 + Vector((rng.uniform(-0.4, 0.4), rng.uniform(-0.4, 0.4), -0.6)),
                   p0 + d * 3.4 + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), -1.0))]
            strand(pts, rng.uniform(0.3, 0.45), 0.05, ring=7, g=0.1)
        # Thin aerial roots dropping from the upper braid, at different lengths.
        for k in range(8):
            a = rng.uniform(0, math.tau)
            z0 = rng.uniform(4.0, 6.5)
            start = Vector((math.cos(a) * 1.2, math.sin(a) * 0.6, z0))
            pts = path(start, Vector((math.cos(a) * 0.4, math.sin(a) * 0.3, -1)), rng.uniform(1.8, 4.2), 5, 0.22, rng, seed=k + 40)
            strand(pts, 0.1, 0.02, ring=5, g=0.0)
    elif kind == "climb":       # a vertical root with pale bark scars where hands go (6.5 m)
        pts = [Vector((0, 0, -0.6)), Vector((0.25, 0.1, 1.5)), Vector((-0.15, 0.0, 3.2)), Vector((0.12, -0.1, 5.0)), Vector((0.0, 0.05, 6.8))]
        strand(pts, 0.6, 0.32, ring=10)
        for side in (-1, 1):
            spts = [Vector((side * 0.5, 0.2, -0.4)), Vector((side * 0.65, 0.25, 2.0)), Vector((side * 0.45, 0.2, 4.4)), Vector((side * 0.3, 0.1, 6.0))]
            strand(spts, 0.25, 0.1, ring=7)
        for h in range(8):
            z = 0.45 + h * 0.74
            B.box(Vector((0.0, -0.46, z)), (0.42, 0.1, 0.09), scar, rot=Matrix.Rotation(rng.uniform(-0.2, 0.2), 3, "Y"))
    elif kind == "tangle":      # surface roots spreading round a ruin base (6 m), partly buried
        for k in range(8):
            a = math.tau * k / 8 + rng.uniform(-0.3, 0.3)
            d = Vector((math.cos(a), math.sin(a), 0))
            pts = [Vector((0, 0, 0.55)), d * 1.4 + Vector((0, 0, 0.35)), d * 2.8 + Vector((rng.uniform(-0.6, 0.6), rng.uniform(-0.6, 0.6), 0.05)),
                   d * 4.2 + Vector((rng.uniform(-0.8, 0.8), rng.uniform(-0.8, 0.8), -0.15)), d * 5.4 + Vector((0, 0, -0.6))]
            strand(pts, rng.uniform(0.38, 0.55), 0.06, ring=8)
    elif kind == "against_gravity":     # roots climbing up and curling into a Crown sigil (corruption tell)
        for k in range(5):
            a = math.tau * k / 5
            pts = [Vector((math.cos(a) * 2.5, math.sin(a) * 2.5, -0.6))]
            for j in range(1, 8):
                ang = a + j * 0.55
                rr = 2.5 - j * 0.28
                pts.append(Vector((math.cos(ang) * rr, math.sin(ang) * rr, j * 1.0)))
            strand(pts, 0.38, 0.06, m=black if k % 2 else bark, ring=8)
    ob = B.finish()
    export(name, ob)


# ------------------------------------------------------------------------------------ main -----
FAMILIES = [
    ("giant_a", 11, Spec(height=34, trunk_r=1.9, limbs=8, flutes=7, cards=1.1)),
    ("giant_b", 23, Spec(height=40, trunk_r=2.3, limbs=9, flutes=8, cards=1.0, limb_len=0.36)),
    ("giant_c", 29, Spec(height=36, trunk_r=2.0, limbs=7, flutes=6, cards=1.0, lean=0.14, fork=True, crown_spread=1.2)),
    ("elder_beech", 37, Spec(height=50, trunk_r=3.4, limbs=11, flutes=9, flute_amp=0.7, cards=1.0, card_size=3.8, leaf="v_branchlet_gold", limb_len=0.34, crown_spread=1.25)),
    ("tall_a", 43, Spec(height=26, trunk_r=0.55, trunk_frac=0.62, limbs=6, limb_len=0.22, limb_rise=(0.7, 1.4), crown_spread=0.55, flutes=4, flute_amp=0.4, cards=0.9, card_size=2.6)),
    ("tall_b", 47, Spec(height=23, trunk_r=0.48, trunk_frac=0.58, limbs=6, limb_len=0.24, limb_rise=(0.8, 1.6), crown_spread=0.6, flutes=4, flute_amp=0.4, cards=0.9, card_size=2.4)),
    ("twisted_a", 59, Spec(height=17, trunk_r=0.95, trunk_frac=0.4, wander=0.22, lean=0.35, limbs=6, limb_len=0.55, limb_rise=(0.1, 0.6), droop=0.06, gnarl=0.22, flutes=5, cards=0.9, card_size=2.6, crown_spread=1.4)),
    ("twisted_b", 61, Spec(height=14, trunk_r=0.8, trunk_frac=0.35, wander=0.28, lean=0.25, limbs=5, limb_len=0.6, limb_rise=(0.0, 0.5), droop=0.08, gnarl=0.25, flutes=5, cards=0.85, card_size=2.4, crown_spread=1.5, fork=True)),
    ("mid_a", 41, Spec(height=20, trunk_r=0.75, limbs=6, flutes=5, cards=1.0, card_size=2.6)),
    ("mid_b", 53, Spec(height=16, trunk_r=0.55, limbs=5, flutes=4, lean=0.18, cards=1.0, card_size=2.4)),
    ("young", 67, Spec(height=9, trunk_r=0.26, limbs=5, boughs=2, twigs=2, flutes=3, flute_amp=0.3, card_size=1.8, cards=1.1)),
    ("partdead_a", 71, Spec(height=24, trunk_r=1.1, limbs=7, bare=0.55, bark="v_bark_uv", flutes=6, cards=0.8, card_size=2.8, gnarl=0.18)),
    ("dead_blackened", 79, Spec(height=18, trunk_r=0.8, limbs=6, bare=1.0, bark="v_bark_uv_dark", flutes=5, gnarl=0.2)),
    ("corrupt_a", 83, Spec(height=22, trunk_r=1.2, limbs=6, bare=0.5, bark="v_bark_uv_dark", leaf="v_branchlet_wither", wander=0.16, lean=0.2, flutes=6, gnarl=0.28, corrupt=True, cards=0.6, card_size=2.6, droop=0.07)),
    # Region pass: species with their own silhouettes (not resized copies of one tree).
    ("oak_wide", 101, Spec(height=19, trunk_r=1.3, trunk_frac=0.3, limbs=8, limb_len=0.62, limb_rise=(0.05, 0.45), crown_spread=1.9, droop=0.05, gnarl=0.2, flutes=7, flute_amp=0.65, cards=1.15, card_size=3.0, wander=0.12)),
    ("beech_lean", 103, Spec(height=27, trunk_r=0.9, trunk_frac=0.5, lean=0.42, limbs=6, limb_len=0.34, crown_spread=1.0, flutes=5, cards=1.0, card_size=2.8, wander=0.08)),
    ("snag_broken", 107, Spec(height=13, trunk_r=1.15, trunk_frac=0.85, limbs=3, limb_len=0.2, bare=1.0, flutes=7, flute_amp=0.7, gnarl=0.3, bark="v_bark_uv")),
    ("coppice", 109, Spec(height=15, trunk_r=0.42, trunk_frac=0.25, limbs=7, limb_len=0.5, limb_rise=(0.9, 1.6), crown_spread=1.1, flutes=3, cards=1.1, card_size=2.4, fork=True, wander=0.15)),
    ("column_ash", 113, Spec(height=31, trunk_r=0.62, trunk_frac=0.72, limbs=7, limb_len=0.16, limb_rise=(0.9, 1.7), crown_spread=0.45, flutes=4, cards=1.2, card_size=2.4)),
    ("buttress_giant", 127, Spec(height=44, trunk_r=2.8, trunk_frac=0.58, limbs=9, limb_len=0.33, flutes=10, flute_amp=0.95, gnarl=0.16, cards=1.05, card_size=3.6, crown_spread=1.15)),
    ("corrupt_b", 89, Spec(height=16, trunk_r=0.9, limbs=5, bare=0.7, bark="v_bark_uv_dark", leaf="v_branchlet_wither", wander=0.25, lean=0.3, flutes=5, gnarl=0.3, corrupt=True, cards=0.5, card_size=2.4, droop=0.09, fork=True)),
]

if __name__ == "__main__":
    only = [a for a in ARGS[2:]] if len(ARGS) > 2 else []
    for name, seed, spec in FAMILIES:
        if not only or name in only:
            tree(name, seed, spec)
    for nm, sd, kd in [("root_arch", 3, "arch"), ("root_bridge", 5, "bridge"), ("root_wall", 7, "wall"), ("root_climb", 9, "climb"),
                       ("root_tangle", 13, "tangle"), ("root_sigil", 17, "against_gravity")]:
        if not only or nm in only:
            root_piece(nm, sd, kd)
    print("VARETH_FOREST_DONE")
