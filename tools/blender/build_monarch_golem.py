"""Rootbound Monarch v3, step 2: customise the prepared golem into the Monarch, rig it, animate it.

  blender -b --factory-startup --python tools/blender/build_monarch_golem.py -- [out.glb] [--renders DIR]

Input: assets/blender_sources/vareth/monarch/golem_base.blend (from monarch_golem_prep.py).
Output: assets/characters/vareth/monarch_v3.glb and assets/blender_sources/vareth/monarch/monarch_v3.blend.
The current boss model (monarch.glb) is not touched; CharacterModel switches only after testing.

Base mesh: "Forest Guardian Golem - PNG to STL - Snapshapy" by Bram Mishra, CC-BY-4.0 (credit in
CREDITS.md). What makes it the Rootbound Monarch (Boss Bible + overhaul brief):
  - the stock shoulder trees are cut away;
  - left (+X) shoulder: a monumental pauldron of broken civic architecture (slab, column drum,
    broken capital, bronze band, voussoirs);
  - right (-X) shoulder: a living crown of twisting roots with a few restrained corruption nodules;
  - asymmetric arms: the right arm is bound in spiralling roots that end in long root talons; the
    left arm is stone with bronze bracers and a carved slab shield;
  - head: broken bronze Crown circlet with spikes, root horns sweeping back, bronze brow plate;
  - chest: the exposed Growth core (bronze frame, sap-gold heart, roots parting round it);
  - back: a fragment of a broken arch fused into the shoulders; roots bind the shins and splay
    into the ground; a few blackened blight roots on the root-arm side;
  - the scan's texture is regraded (deeper moss, warmer stone) and its glyphs become carved
    channels with a restrained emerald emission map.
Rig: 21 bones (root, hips, spine, chest, neck, head, shoulder/upperarm/forearm/hand L+R,
thigh/shin/foot L+R). Body weights: distance-to-bone falloff with region rules (fists stay on the
arms, never the thighs); added parts are rigidly bound to their bone.
Clips (the boss code plays these names): Idle, Walk, Sweep, Erupt, Stagger, Climb, Hurt, Death,
Attack, Grab, RootSlam, Phase.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.normpath(os.path.join(HERE, "..", ".."))
argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RENDERS = None
if "--renders" in argv:
    RENDERS = argv[argv.index("--renders") + 1]
    argv = argv[:argv.index("--renders")]
OUT = argv[0] if argv else os.path.join(ROOT, "assets", "characters", "vareth", "monarch_v3.glb")
TEX = os.path.join(ROOT, "assets", "characters", "vareth", "monarch_tex")
BLEND_IN = os.path.join(ROOT, "assets", "blender_sources", "vareth", "monarch", "golem_base.blend")
BLEND_OUT = os.path.join(ROOT, "assets", "blender_sources", "vareth", "monarch", "monarch_v3.blend")

bpy.ops.wm.open_mainfile(filepath=BLEND_IN)
body = bpy.data.objects["MonarchBody"]

# Helpers: character rig/clip/export (Sanctuary + Vareth builders) and the forest tube Builder.
_src = open(os.path.join(HERE, "build_vareth_characters.py"), encoding="utf-8").read()
_src = _src[: _src.rindex("run()")]
exec(compile(_src, "build_vareth_characters.py", "exec"))
_argv = sys.argv
sys.argv = ["blender"]
FOREST = {"__name__": "forest_lib", "__file__": os.path.join(HERE, "build_vareth_forest.py")}
exec(compile(open(FOREST["__file__"], encoding="utf-8").read(), FOREST["__file__"], "exec"), FOREST)
sys.argv = _argv
Builder = FOREST["Builder"]
rng = random.Random(1203)


# ------------------------------------------------------------------------------------ materials --
def img(name):
    return bpy.data.images.load(os.path.join(TEX, name), check_existing=True)


def pbr(name, albedo=None, normal=None, color=(0.5, 0.5, 0.5), rough=0.85, metal=0.0, emit=None, emit_tex=None, emit_strength=1.0, mr_tex=None):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    if albedo:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img(albedo)
        nt.links.new(t.outputs["Color"], p.inputs["Base Color"])
    else:
        p.inputs["Base Color"].default_value = (*color, 1.0)
    if normal:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img(normal)
        t.image.colorspace_settings.name = "Non-Color"
        nm = nt.nodes.new("ShaderNodeNormalMap")
        nt.links.new(t.outputs["Color"], nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], p.inputs["Normal"])
    if mr_tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img(mr_tex)
        t.image.colorspace_settings.name = "Non-Color"
        sep = nt.nodes.new("ShaderNodeSeparateColor")
        nt.links.new(t.outputs["Color"], sep.inputs["Color"])
        nt.links.new(sep.outputs["Green"], p.inputs["Roughness"])
        nt.links.new(sep.outputs["Blue"], p.inputs["Metallic"])
    if emit_tex:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img(emit_tex)
        nt.links.new(t.outputs["Color"], p.inputs["Emission Color"])
        p.inputs["Emission Strength"].default_value = emit_strength
    elif emit:
        p.inputs["Emission Color"].default_value = (*emit, 1.0)
        p.inputs["Emission Strength"].default_value = emit_strength
    return m


M_BODY = pbr("monarch_body", "monarch_body_albedo.png", "monarch_body_normal.png", mr_tex="monarch_body_metallicRoughness.png",
             emit_tex="monarch_body_emission.png", emit_strength=0.8)
M_STONE = pbr("monarch_stone", "stone_albedo.png", "stone_normal.png", mr_tex="stone_mr.png")
M_BARK = pbr("monarch_bark", "bark_albedo.png", "bark_normal.png", rough=0.92)
M_BRONZE = pbr("monarch_bronze", "bronze_albedo.png", mr_tex="bronze_mr.png")
M_VERD = pbr("monarch_verdigris", "verdigris_albedo.png", mr_tex="verdigris_mr.png")
M_CORE = pbr("monarch_core", color=(0.22, 0.24, 0.08), rough=0.3, emit=(0.7, 0.78, 0.32), emit_strength=0.4)
M_VIOLET = pbr("monarch_blight_violet", color=(0.1, 0.03, 0.15), rough=0.4, emit=(0.55, 0.22, 0.85), emit_strength=0.3)
M_AMBER = pbr("monarch_blight_amber", color=(0.16, 0.08, 0.02), rough=0.4, emit=(1.0, 0.55, 0.18), emit_strength=0.25)
M_BLIGHT = pbr("monarch_blight", color=(0.035, 0.028, 0.032), rough=0.5)
M_MOSS = pbr("monarch_moss", "moss_albedo.png", "moss_normal.png", mr_tex="moss_mr.png")
M_STONE_DK = pbr("monarch_stone_dark", "stone_albedo_dark.png", "stone_normal.png", mr_tex="stone_mr.png")
M_GEM = pbr("monarch_gem", color=(0.04, 0.2, 0.12), rough=0.15, emit=(0.24, 0.82, 0.52), emit_strength=0.35)
body.data.materials.clear()
body.data.materials.append(M_BODY)

# ------------------------------------------------------------------------- 1. trim the stock trees --
bm = bmesh.new()
bm.from_mesh(body.data)
cut = [f for f in bm.faces if all(v.co.z > 3.72 and (v.co.x < -0.42 or v.co.x > 0.42) for v in f.verts)]
bmesh.ops.delete(bm, geom=cut, context="FACES")
loose = [v for v in bm.verts if not v.link_faces]
bmesh.ops.delete(bm, geom=loose, context="VERTS")
bm.to_mesh(body.data)
bm.free()
print("MONARCH trimmed faces", len(cut))

# ------------------------------------------------------------------------------------ 2. skeleton --
BONES = {
    "root": ((0, 0, 0), (0, 0.4, 0), None),
    "hips": ((0, 0, 1.35), (0, 0, 1.8), "root"),
    "spine": ((0, 0, 1.8), (0, 0.02, 2.5), "hips"),
    "chest": ((0, 0.02, 2.5), (0, 0.04, 3.3), "spine"),
    "neck": ((0, 0.05, 3.35), (0, 0.08, 3.62), "chest"),
    "head": ((0, 0.08, 3.62), (0, 0.12, 4.15), "neck"),
    "shoulder_l": ((0.35, 0.0, 3.2), (0.95, 0.0, 3.25), "chest"),
    "upperarm_l": ((1.05, 0.0, 3.15), (1.22, 0.02, 2.4), "shoulder_l"),
    "forearm_l": ((1.22, 0.02, 2.4), (1.27, 0.08, 1.78), "upperarm_l"),
    "hand_l": ((1.27, 0.08, 1.78), (1.27, 0.14, 1.3), "forearm_l"),
    "shoulder_r": ((-0.35, 0.0, 3.2), (-0.95, 0.0, 3.25), "chest"),
    "upperarm_r": ((-1.05, 0.0, 3.15), (-1.22, 0.02, 2.4), "shoulder_r"),
    "forearm_r": ((-1.22, 0.02, 2.4), (-1.27, 0.08, 1.78), "upperarm_r"),
    "hand_r": ((-1.27, 0.08, 1.78), (-1.27, 0.14, 1.3), "forearm_r"),
    "thigh_l": ((0.82, 0.0, 1.35), (0.9, 0.04, 0.75), "hips"),
    "shin_l": ((0.9, 0.04, 0.75), (0.92, 0.0, 0.16), "thigh_l"),
    "foot_l": ((0.92, 0.0, 0.16), (0.95, 0.55, 0.05), "shin_l"),
    "thigh_r": ((-0.82, 0.0, 1.35), (-0.9, 0.04, 0.75), "hips"),
    "shin_r": ((-0.9, 0.04, 0.75), (-0.92, 0.0, 0.16), "thigh_r"),
    "foot_r": ((-0.92, 0.0, 0.16), (-0.95, 0.55, 0.05), "shin_r"),
}
arm = make_armature("Monarch", BONES)
SEG = {k: (Vector(v[0]), Vector(v[1])) for k, v in BONES.items() if k != "root"}


def seg_dist(p, a, b):
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / max(1e-9, ab.length_squared)))
    return (p - (a + ab * t)).length


def candidates(p):
    side = "l" if p.x > 0 else "r"
    if abs(p.x) > 1.05 and p.z > 1.32 and p.z < 3.0:
        c = ["upperarm_" + side, "forearm_" + side, "hand_" + side]
        if p.z > 2.85:
            c.append("shoulder_" + side)
        return c
    if p.z < 1.42 and abs(p.x) > 0.22 and abs(p.x) < 1.15 or p.z < 0.9:
        c = ["thigh_" + side, "shin_" + side, "foot_" + side]
        if p.z > 1.15:
            c.append("hips")
        return c
    if abs(p.x) > 1.0 and p.z < 3.0:
        c = ["upperarm_" + side, "forearm_" + side, "hand_" + side]
        if p.z > 2.85:
            c.append("shoulder_" + side)
        return c
    c = ["hips", "spine", "chest", "neck", "head", "shoulder_l", "shoulder_r"]
    if abs(p.x) > 0.8 and p.z > 2.6:
        c.append("upperarm_" + side)   # only the shoulder cap follows the arm, never the torso side
    return c


def skin_body(ob):
    groups = {n: ob.vertex_groups.new(name=n) for n in SEG}
    for v in ob.data.vertices:
        p = v.co
        ws = []
        for n in candidates(p):
            d = seg_dist(p, *SEG[n])
            ws.append((1.0 / (d + 0.06) ** 6, n))
        ws.sort(reverse=True)
        ws = ws[:2]
        tot = sum(w for w, _ in ws)
        for w, n in ws:
            if w / tot > 0.02:
                groups[n].add([v.index], w / tot, "REPLACE")


skin_body(body)

# ------------------------------------------------------------------------------ 3. added parts --
parts = []


def bind_rigid(ob, bone_of):
    """bone_of: bone name, or a function (local Vector) -> bone name per vertex."""
    groups = {}
    for v in ob.data.vertices:
        n = bone_of if isinstance(bone_of, str) else bone_of(ob.matrix_world @ v.co)
        if n not in groups:
            groups[n] = ob.vertex_groups.new(name=n)
        groups[n].add([v.index], 1.0, "REPLACE")
    parts.append(ob)


def tubes(name, strands, mat, bone_of, ring=8):
    b = Builder(name)
    for pts, r0, r1 in strands:
        n = len(pts)
        b.tube([Vector(p) for p in pts], [r0 + (r1 - r0) * i / (n - 1) for i in range(n)], mat, ring=ring, seed=rng.uniform(0, 40), gnarl=0.16)
    ob = b.finish()
    bind_rigid(ob, bone_of)
    return ob


HARD = []   # hard-surface parts: flat shaded (chipped stone and cast bronze read wrong when smoothed)


def _apply(ob):
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)


def _box_uv(bm, scale=1.6):
    # Always the "UVMap" layer: a mesh built from scratch would otherwise get a layer named
    # "Float2", which joining into the body drops (the piece then samples one texel: flat colour).
    uv = bm.loops.layers.uv.get("UVMap") or bm.loops.layers.uv.new("UVMap")
    for f in bm.faces:
        n = f.normal
        ax = max(range(3), key=lambda i: abs(n[i]))
        a, b = [(1, 2), (0, 2), (0, 1)][ax]
        for lp in f.loops:
            lp[uv].uv = (lp.vert.co[a] / scale, lp.vert.co[b] / scale)


def _chip(bm, rnd, n, depth):
    """Knock n chips off the piece: cut a corner or edge region away with a jittered plane and cap it."""
    for _ in range(n):
        vs = list(bm.verts)
        if len(vs) < 8:
            return
        c = sum((v.co for v in vs), Vector()) / len(vs)
        v = rnd.choice(vs)
        dv = v.co - c
        if dv.length < 1e-4:
            continue
        nrm = (dv.normalized() + Vector((rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45), rnd.uniform(-0.45, 0.45)))).normalized()
        ext = max(x.co.dot(nrm) for x in vs)
        co = nrm * (ext - rnd.uniform(*depth))
        res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=nrm, clear_outer=True)
        cut = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
        if len(cut) >= 3:
            try:
                bmesh.ops.contextual_create(bm, geom=cut)
            except Exception:
                bmesh.ops.holes_fill(bm, edges=cut, sides=0)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])


def _carve(bm, axis_n, thick, depth):
    """Inset the faces that face axis_n and sink them: a carved panel with a raised border."""
    faces = [f for f in bm.faces if f.normal.dot(axis_n) > 0.85 and f.calc_area() > 0.02]
    if faces:
        bmesh.ops.inset_region(bm, faces=faces, thickness=thick, depth=-depth)


def _moss_chance(f, moss):
    """Moss gathers on ledges, bevels and broken chips; a whole broad face of it reads as paint,
    so large faces take it rarely."""
    return moss if f.calc_area() < 0.06 else moss * 0.2


def stone(size, loc, rot, mat=None, chips=3, chip_depth=(0.04, 0.1), carve=None, moss=0.55, bevel=0.05, seed=0):
    """A worked stone block: bevelled, chipped, optionally carved, moss on its upward faces."""
    rnd = random.Random(seed or rng.random())
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=(0, 0, 0))
    ob = bpy.context.active_object
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    bmesh.ops.scale(bm_, vec=Vector(size), verts=bm_.verts)
    bmesh.ops.bevel(bm_, geom=bm_.edges[:], offset=bevel * rnd.uniform(0.6, 1.4), segments=2, affect="EDGES", profile=0.6)
    if carve is not None:
        _carve(bm_, Vector(carve[0]), carve[1], carve[2])
    _chip(bm_, rnd, chips, chip_depth)
    for v in bm_.verts:
        v.co += Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))) * 0.006
    bm_.to_mesh(ob.data)
    bm_.free()
    ob.rotation_euler = rot
    ob.location = loc
    _apply(ob)
    ob.data.materials.append(mat or (M_STONE if rnd.random() < 0.6 else M_STONE_DK))
    ob.data.materials.append(M_MOSS)
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    for f in bm_.faces:
        if f.normal.z > 0.62 and rnd.random() < _moss_chance(f, moss):
            f.material_index = 1
    _box_uv(bm_)
    bm_.to_mesh(ob.data)
    bm_.free()
    HARD.append(ob)
    return ob


def wedge(inner, outer, depth, height, loc, rot, seed=0, chips=2):
    """A voussoir: a trapezoid prism (narrow inner face, wide outer face), bevelled and chipped."""
    rnd = random.Random(seed or rng.random())
    me = bpy.data.meshes.new("vous")
    ob = bpy.data.objects.new("vous", me)
    bpy.context.collection.objects.link(ob)
    bm_ = bmesh.new()
    h = height * 0.5
    d = depth * 0.5
    pts = [(-inner * 0.5, -d, -h), (inner * 0.5, -d, -h), (outer * 0.5, -d, h), (-outer * 0.5, -d, h)]
    vs = [bm_.verts.new(p) for p in pts] + [bm_.verts.new((p[0], d, p[2])) for p in pts]
    for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0)):
        bm_.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces[:])
    bmesh.ops.bevel(bm_, geom=bm_.edges[:], offset=0.025, segments=2, affect="EDGES", profile=0.6)
    _carve(bm_, Vector((0.0, 1.0, 0.0)), 0.035, 0.015)
    _carve(bm_, Vector((0.0, -1.0, 0.0)), 0.035, 0.015)
    _chip(bm_, rnd, chips, (0.03, 0.08))
    bm_.to_mesh(me)
    bm_.free()
    ob.rotation_euler = rot
    ob.location = loc
    _apply(ob)
    ob.data.materials.append(M_STONE_DK if rnd.random() < 0.7 else M_STONE)
    ob.data.materials.append(M_MOSS)
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    for f in bm_.faces:
        if f.normal.z > 0.62 and rnd.random() < _moss_chance(f, 0.5):
            f.material_index = 1
    _box_uv(bm_)
    bm_.to_mesh(ob.data)
    bm_.free()
    HARD.append(ob)
    return ob


def band(R, thick, width, loc, rot, mat=None, seg=28, rivets=8, gap=None):
    """A cast bronze band: rectangular profile ring, rivet heads round its outer face, optional break."""
    mat = mat or M_BRONZE
    me = bpy.data.meshes.new("band")
    ob = bpy.data.objects.new("band", me)
    bpy.context.collection.objects.link(ob)
    bm_ = bmesh.new()
    prof = [(R - thick * 0.5, -width * 0.5), (R + thick * 0.5, -width * 0.5), (R + thick * 0.5, width * 0.5), (R - thick * 0.5, width * 0.5)]
    rings = []
    for i in range(seg):
        a = math.tau * i / seg
        if gap is not None and abs(math.atan2(math.sin(a - gap[0]), math.cos(a - gap[0]))) < gap[1]:
            rings.append(None)
            continue
        rings.append([bm_.verts.new((math.cos(a) * r, math.sin(a) * r, z)) for r, z in prof])
    for i in range(seg):
        r0, r1 = rings[i], rings[(i + 1) % seg]
        if r0 is None or r1 is None:
            continue
        for k in range(4):
            bm_.faces.new([r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k]])
    for i in range(seg):   # cap the broken ends
        if rings[i] is not None and (rings[(i + 1) % seg] is None or rings[i - 1] is None):
            bm_.faces.new(rings[i])
    bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces[:])
    for k in range(rivets):
        a = math.tau * (k + 0.5) / rivets
        if gap is not None and abs(math.atan2(math.sin(a - gap[0]), math.cos(a - gap[0]))) < gap[1] + 0.15:
            continue
        res = bmesh.ops.create_cone(bm_, cap_ends=True, segments=6, radius1=thick * 0.55, radius2=thick * 0.3, depth=thick * 0.5,
                                    matrix=Matrix.Translation((math.cos(a) * (R + thick * 0.6), math.sin(a) * (R + thick * 0.6), 0.0)) @ Matrix.Rotation(math.atan2(math.sin(a), math.cos(a)), 4, "Z") @ Matrix.Rotation(math.pi * 0.5, 4, "Y"))
    bm_.to_mesh(me)
    bm_.free()
    ob.rotation_euler = rot
    ob.location = loc
    _apply(ob)
    ob.data.materials.append(mat)
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    _box_uv(bm_, 0.4)
    bm_.to_mesh(ob.data)
    bm_.free()
    HARD.append(ob)
    return ob


def column_drum(r, h, loc, rot, flutes=12, seed=0):
    """A fluted column drum, its top broken off along a jagged slanted break."""
    rnd = random.Random(seed or rng.random())
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=h, vertices=flutes * 2, location=(0, 0, 0))
    ob = bpy.context.active_object
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    side = [v for v in bm_.verts]
    for v in side:
        a = math.atan2(v.co.y, v.co.x)
        k = round(a / (math.tau / (flutes * 2)))
        if k % 2:
            v.co.x *= 0.88
            v.co.y *= 0.88
    bmesh.ops.subdivide_edges(bm_, edges=[e for e in bm_.edges if abs(e.verts[0].co.z - e.verts[1].co.z) > h * 0.5], cuts=3)
    res = bmesh.ops.bisect_plane(bm_, geom=bm_.verts[:] + bm_.edges[:] + bm_.faces[:], plane_co=(0, 0, h * 0.3), plane_no=Vector((0.35, 0.15, 1.0)).normalized(), clear_outer=True)
    cut = [e for e in res["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
    if cut:
        f = bmesh.ops.contextual_create(bm_, geom=cut)["faces"]
        for k in range(2):   # a jagged break: two irregular inset rings, each knocked up or down
            if not f:
                break
            res = bmesh.ops.inset_region(bm_, faces=f, thickness=r * 0.22, depth=0.0)
            for v in {v for fc in f for v in fc.verts}:
                v.co += Vector((rnd.uniform(-0.02, 0.02), rnd.uniform(-0.02, 0.02), rnd.uniform(-0.06, 0.07)))
    _chip(bm_, rnd, 2, (0.02, 0.06))
    bm_.to_mesh(ob.data)
    bm_.free()
    ob.rotation_euler = rot
    ob.location = loc
    _apply(ob)
    ob.data.materials.append(M_STONE)
    ob.data.materials.append(M_MOSS)
    bm_ = bmesh.new()
    bm_.from_mesh(ob.data)
    for f in bm_.faces:
        if f.normal.z > 0.7 and rnd.random() < 0.6:
            f.material_index = 1
    _box_uv(bm_)
    bm_.to_mesh(ob.data)
    bm_.free()
    HARD.append(ob)
    return ob


def spike(base, d, length, r, mat, broken=False):
    """A four-sided tapered crown spike, slightly bent; broken ones end in a flat snapped top."""
    d = d.normalized()
    me = bpy.data.meshes.new("spike")
    ob = bpy.data.objects.new("spike", me)
    bpy.context.collection.objects.link(ob)
    bm_ = bmesh.new()
    q = d.to_track_quat("Z", "Y")
    rings = []
    steps = 3
    L = length * 0.55 if broken else length
    top_r = r * 0.45 if broken else 0.0
    for i in range(steps + 1):
        t = i / steps
        rr = r + (top_r - r) * t
        c = Vector((0.0, 0.0, L * t)) + Vector((0.0, -0.06 * t * t, 0.0))
        rings.append([bm_.verts.new(q @ (c + Vector((math.cos(a) * rr, math.sin(a) * rr, 0.0))) + base) for a in (0.785, 2.356, 3.927, 5.498)])
    for i in range(steps):
        for k in range(4):
            bm_.faces.new([rings[i][k], rings[i][(k + 1) % 4], rings[i + 1][(k + 1) % 4], rings[i + 1][k]])
    bm_.faces.new(rings[0][::-1])
    bm_.faces.new(rings[-1])
    bmesh.ops.recalc_face_normals(bm_, faces=bm_.faces[:])
    _box_uv(bm_, 0.4)
    bm_.to_mesh(me)
    bm_.free()
    ob.data.materials.append(mat)
    HARD.append(ob)
    return ob


def gem(p, r, mat):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=r, location=p)
    o = bpy.context.active_object
    o.scale = (1.0, 0.6, 1.25)
    _apply(o)
    o.data.materials.append(mat)
    HARD.append(o)
    return o


def ball(p, r, mat, scale=(1, 1, 1), subdiv=2):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=subdiv, radius=r, location=p)
    o = bpy.context.active_object
    o.scale = scale
    _apply(o)
    o.data.materials.append(mat)
    return o


def arm_bone(side):
    def f(p):
        if p.z > 2.4:
            return "upperarm_" + side
        if p.z > 1.78:
            return "forearm_" + side
        return "hand_" + side
    return f


def leg_bone(side):
    def f(p):
        if p.z > 0.75:
            return "thigh_" + side
        if p.z > 0.2:
            return "shin_" + side
        return "foot_" + side
    return f


# 3a. Left shoulder: a layered pauldron of broken civic architecture. Three overlapping lames
# stepping down and out (each with a carved border and its own chips), a bronze trim band, a fallen
# fluted column drum strapped across the top, its broken capital beside it, voussoirs behind.
SL = Vector((1.12, 0.0, 3.45))
for i, (sz, off, tilt) in enumerate((((1.0, 0.95, 0.2), (0.02, 0.0, 0.06), -0.34),
                                     ((0.92, 0.9, 0.18), (0.24, 0.0, -0.16), -0.62),
                                     ((0.78, 0.84, 0.16), (0.42, 0.0, -0.4), -0.92))):
    bind_rigid(stone(sz, SL + Vector(off), (0.04 * (i - 1), tilt, 0.0), carve=((0, 0, 1), 0.05, 0.02), chips=3 + i, seed=11 + i), "shoulder_l")
bind_rigid(band(0.5, 0.035, 0.08, SL + Vector((0.18, 0.0, -0.08)), (0.0, math.pi * 0.5 - 0.6, 0.0), rivets=7, gap=(2.2, 0.5)), "shoulder_l")
DR = SL + Vector((-0.08, -0.22, 0.32))
bind_rigid(column_drum(0.19, 0.78, DR, (0.0, 1.2, 0.35), seed=21), "shoulder_l")
for t in (-0.18, 0.2):   # bronze straps lashing the drum down
    bind_rigid(band(0.205, 0.03, 0.06, DR + Vector((math.cos(0.35) * t, math.sin(0.35) * t, -math.sin(0.37) * t * 0.6)), (0.0, 1.2, 0.35), rivets=4), "shoulder_l")
CAP = SL + Vector((0.32, -0.38, 0.36))
bind_rigid(stone((0.5, 0.5, 0.09), CAP + Vector((0.0, 0.0, 0.07)), (0.25, -0.3, 0.5), chips=4, chip_depth=(0.04, 0.09), moss=0.7, seed=31), "shoulder_l")   # abacus
bpy.ops.mesh.primitive_cone_add(radius1=0.15, radius2=0.23, depth=0.11, vertices=16, location=CAP + Vector((0.02, 0.02, -0.02)), rotation=(0.25, -0.3, 0.5))   # echinus
o = bpy.context.active_object
_apply(o)
o.data.materials.append(M_STONE)
HARD.append(o)
bind_rigid(o, "shoulder_l")
for i in range(4):   # wedge voussoirs of a broken arch resting along the back of the pauldron
    a = math.radians(38 + i * 21)
    bind_rigid(wedge(0.2, 0.28, 0.32, 0.22, SL + Vector((0.42 - math.cos(a) * 0.5, -0.46, 0.06 + math.sin(a) * 0.5)), (0.0, -(a - math.pi * 0.5), 0.0), seed=41 + i), "shoulder_l")

# 3b. Right shoulder: a living crown of twisting roots, two restrained blight nodules.
SR = Vector((-1.12, 0.0, 3.5))
crown = []
for k in range(5):
    a = math.tau * k / 5 + 0.3
    out = Vector((math.cos(a) * 0.5 - 0.35, math.sin(a) * 0.55, 1.0)).normalized()
    pts = [SR + Vector((math.cos(a) * 0.32, math.sin(a) * 0.32, -0.1))]
    d = out
    for j in range(5):
        d = (d + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0.1))).normalized()
        pts.append(pts[-1] + d * rng.uniform(0.18, 0.28))
    crown.append((pts, 0.1, 0.02))
    tw = pts[3] + Vector((rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), 0.25))
    crown.append(([pts[3], (pts[3] + tw) * 0.5 + Vector((0, 0, 0.05)), tw], 0.05, 0.01))
tubes("RootCrown", crown, M_BARK, "shoulder_r")
for p, m in ((SR + Vector((-0.2, 0.25, 0.55)), M_VIOLET), (SR + Vector((0.18, -0.2, 0.75)), M_AMBER)):
    bind_rigid(ball(p, 0.08, m, (0.8, 0.8, 1.5)), "shoulder_r")

# 3c. Right arm: bound in spiralling roots, ending in hooked root talons. Each talon has a knuckle
# knot at its root, a blackened hardened tip, and two still wear corroded bronze rings (the warden's
# old gauntlet, grown through).
A0 = Vector(BONES["upperarm_r"][0])
A1 = Vector(BONES["forearm_r"][0])
A2 = Vector(BONES["hand_r"][0])
A3 = Vector(BONES["hand_r"][1])
spirals = []
for k in range(5):
    ph = math.tau * k / 5
    pts = []
    for j in range(14):
        t = j / 13
        c = A0.lerp(A1, t * 2) if t < 0.5 else A1.lerp(A2, (t - 0.5) * 2)
        ang = ph + t * 4.2
        rr = 0.43 + 0.04 * math.sin(j + k)
        pts.append(c + Vector((math.cos(ang) * rr, math.sin(ang) * rr, 0.0)))
    spirals.append((pts, 0.085, 0.055))
tubes("RootArm", spirals, M_BARK, arm_bone("r"))
talons, tips = [], []
for k in range(4):
    a = math.radians(-45 + k * 30)
    base = A3 + Vector((math.sin(a) * 0.25, 0.12 + math.cos(a) * 0.12, 0.14))
    d = Vector((math.sin(a) * 0.3, 0.4, -1.0)).normalized()
    pts = [base]
    for j in range(7):
        d = (d + Vector((0.0, 0.17 + 0.05 * j, 0.06 * j))).normalized()   # the hook tightens toward the tip
        pts.append(pts[-1] + d * (0.17 if k in (1, 2) else 0.15))
    talons.append((pts[:6], 0.1, 0.03))
    tips.append((pts[5:], 0.032, 0.004))
    bind_rigid(ball(base + Vector((0.0, 0.0, 0.03)), 0.075, M_BARK, (1.0, 1.0, 0.8), subdiv=1), "hand_r")
    if k in (1, 3):
        bind_rigid(band(0.085, 0.022, 0.04, pts[2], (0.0, 0.0, 0.0), mat=M_VERD, seg=12, rivets=0), "hand_r")
tubes("RootTalons", talons, M_BARK, "hand_r")
tubes("TalonTips", tips, M_BLIGHT, "hand_r", ring=6)
blight = []
for k in range(3):
    pts = [A0 + Vector((0.3, 0.2 * k - 0.2, 0.1)), A0 + Vector((0.65, 0.25 * k - 0.25, -0.35)), Vector((-0.5, 0.45 - 0.15 * k, 2.6 - 0.2 * k))]
    blight.append((pts, 0.06, 0.02))
tubes("Blight", blight, M_BLIGHT, lambda p: "chest" if p.x > -0.85 else "upperarm_r")
for p, m in ((A1 + Vector((0.2, 0.42, 0.1)), M_VIOLET), (A1 + Vector((-0.3, -0.38, -0.2)), M_VIOLET), (A2 + Vector((0.0, 0.45, 0.05)), M_AMBER)):
    bind_rigid(ball(p, 0.07, m), arm_bone("r"))

# 3d. Left arm: stone, two riveted bronze bracers, and a layered slab shield on the outer forearm:
# a chipped back slab (one corner broken away), a raised rim, a sunk panel, the wardens' six-petal
# star in verdigris round a bronze boss.
L1 = Vector(BONES["forearm_l"][0])
L2 = Vector(BONES["hand_l"][0])
for t in (0.22, 0.62):
    bind_rigid(band(0.47, 0.05, 0.12, L1.lerp(L2, t), (0.08, 0.0, 0.0), seg=28, rivets=9), "forearm_l")
SC = L1.lerp(L2, 0.45) + Vector((0.46, 0.05, 0.0))
bind_rigid(stone((0.15, 0.74, 0.88), SC, (0.0, 0.08, 0.0), carve=((1, 0, 0), 0.07, 0.03), chips=5, chip_depth=(0.05, 0.16), moss=0.3, seed=51), "forearm_l")
bind_rigid(band(0.27, 0.035, 0.05, SC + Vector((0.09, 0.0, 0.0)), (0.0, math.pi * 0.5, 0.0), mat=M_VERD, seg=24, rivets=6), "forearm_l")
for k in range(6):
    a = math.tau * k / 6
    p = SC + Vector((0.095, math.sin(a) * 0.13, math.cos(a) * 0.13))
    bind_rigid(ball(p, 0.07, M_VERD, (0.25, 0.42, 1.0), subdiv=1), "forearm_l")   # petal, scaled below
    o = parts[-1]
    o.rotation_euler = (a, 0.0, 0.0)
    o.location = p
    _apply(o)
bpy.ops.mesh.primitive_cone_add(radius1=0.06, radius2=0.015, depth=0.06, vertices=8, location=SC + Vector((0.11, 0.0, 0.0)), rotation=(0.0, math.pi * 0.5, 0.0))
o = bpy.context.active_object
_apply(o)
o.data.materials.append(M_BRONZE)
HARD.append(o)
bind_rigid(o, "forearm_l")

# 3e. Head: a broken bronze Crown circlet (riveted band, a snapped gap over the right brow), four-
# sided spikes (one snapped short), two emerald gems set at the front, root horns, a grooved brow plate.
HC = Vector((0.03, 0.12, 4.02))
bind_rigid(band(0.36, 0.04, 0.1, HC, (0.12, 0.0, 0.0), seg=32, rivets=10, gap=(math.radians(60), 0.32)), "head")
for k in range(7):
    a = math.tau * k / 7 + 0.2
    if abs(math.atan2(math.sin(a - math.radians(60)), math.cos(a - math.radians(60)))) < 0.45:
        continue
    p = HC + Vector((math.cos(a) * 0.37, math.sin(a) * 0.37, 0.04))
    out = Vector((math.cos(a) * 0.28, math.sin(a) * 0.28, 1.0))
    bind_rigid(spike(p, out, 0.42 if k % 2 else 0.3, 0.06, M_BRONZE, broken=(k == 4)), "head")
for x in (-0.12, 0.12):
    bind_rigid(gem(HC + Vector((x, 0.36, 0.0)), 0.035, M_GEM), "head")
horns = []
for s in (1, -1):
    horns.append(([HC + Vector((s * 0.3, -0.05, -0.12)), HC + Vector((s * 0.62, -0.25, 0.1)), HC + Vector((s * 0.85, -0.6, 0.38)), HC + Vector((s * 0.88, -0.95, 0.5))], 0.11, 0.015))
tubes("RootHorns", horns, M_BARK, "head")
bind_rigid(stone((0.55, 0.12, 0.13), HC + Vector((0.0, 0.32, -0.18)), (0.25, 0.0, 0.0), mat=M_BRONZE, carve=((0, 1, 0), 0.025, 0.012), chips=1, chip_depth=(0.01, 0.03), moss=0.0, bevel=0.02, seed=61), "head")

# 3f. Chest: the exposed Growth core. A riveted outer frame, a thinner inner ring, six tapered
# brackets between them, three bronze claws gripping a faceted sap-gold core; roots part round it.
CC = Vector((0.0, 0.64, 2.95))
FR = (math.pi * 0.5, 0.0, 0.0)
bind_rigid(band(0.29, 0.06, 0.1, CC, FR, seg=28, rivets=10), "chest")
bind_rigid(band(0.19, 0.03, 0.06, CC + Vector((0.0, 0.02, 0.0)), FR, mat=M_VERD, seg=20, rivets=0), "chest")
for k in range(6):
    a = math.tau * k / 6 + 0.26
    p = CC + Vector((math.cos(a) * 0.24, 0.03, math.sin(a) * 0.24))
    bind_rigid(stone((0.1, 0.05, 0.035), p, (0.0, -a, 0.0), mat=M_BRONZE, chips=0, moss=0.0, bevel=0.01, seed=70 + k), "chest")
for k in range(3):
    a = math.tau * k / 3 + 0.5
    base = CC + Vector((math.cos(a) * 0.19, 0.02, math.sin(a) * 0.19))
    bind_rigid(spike(base, Vector((-math.cos(a), 0.9, -math.sin(a))), 0.17, 0.03, M_BRONZE), "chest")
o = ball(CC + Vector((0.0, -0.04, 0.0)), 0.15, M_CORE, (1.0, 0.9, 1.08), subdiv=2)
bm_ = bmesh.new()
bm_.from_mesh(o.data)
rr = random.Random(5)
for v in bm_.verts:   # facet it: an irregular crystal of hardened sap rather than a smooth bulb
    v.co *= rr.uniform(0.9, 1.08)
bm_.to_mesh(o.data)
bm_.free()
HARD.append(o)
bind_rigid(o, "chest")
parting = []
for k in range(8):
    a = math.tau * k / 8 + 0.2
    d = Vector((math.cos(a), 0.0, math.sin(a)))
    parting.append(([CC + d * 0.34, CC + d * 0.56 + Vector((0, -0.05, 0)), CC + d * 0.8 + Vector((0, -0.15, 0))], 0.065, 0.02))
tubes("CoreRoots", parting, M_BARK, "chest")

# 3g. Back: a broken arch fused into the shoulders: wedge voussoirs, the keystone missing.
for i in range(5):
    a = math.radians(20 + i * 30)
    if i == 4:
        continue   # the missing voussoir: the arch is broken
    p = Vector((math.cos(a) * 1.0, -0.62, 2.7 + math.sin(a) * 0.95))
    bind_rigid(wedge(0.3, 0.46, 0.55, 0.34, p, (0.0, -(a - math.pi * 0.5), 0.0), seed=80 + i, chips=3), "chest")

# 3h. Legs: roots binding the shins and splaying into the ground.
for side, sx in (("l", 1), ("r", -1)):
    K = Vector(BONES["shin_" + side][0])
    F = Vector(BONES["shin_" + side][1])
    binds = []
    for k in range(4):
        ph = math.tau * k / 4 + 0.4
        pts = []
        for j in range(8):
            t = j / 7
            c = K.lerp(F, t)
            ang = ph + t * 2.6
            pts.append(c + Vector((math.cos(ang) * 0.46, math.sin(ang) * 0.46, 0.12)))
        out = Vector((math.cos(ph + 2.6), math.sin(ph + 2.6), 0.0))
        pts.append(Vector((pts[-1].x, pts[-1].y, 0.05)) + out * 0.25)
        pts.append(Vector((pts[-1].x, pts[-1].y, -0.05)) + out * 0.3)
        binds.append((pts, 0.09, 0.02))
    tubes("LegRoots_" + side, binds, M_BARK, leg_bone(side))

# ------------------------------------------------------------------------- 4. join, skin, export --
for o in [body] + parts:
    flat = o in HARD
    for p in o.data.polygons:
        p.use_smooth = not flat
N_BODY = len(body.data.vertices)   # the scan body comes first in the joined mesh
bpy.ops.object.select_all(action="DESELECT")
for o in parts:
    o.select_set(True)
body.select_set(True)
bpy.context.view_layer.objects.active = body
bpy.ops.object.join()
body = bpy.context.view_layer.objects.active
body.name = "Monarch"
body.parent = arm
md = body.modifiers.new("Armature", "ARMATURE")
md.object = arm
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
print("MONARCH tris", tris, "bones", len(arm.data.bones), "materials", len(body.data.materials))


def K(**bones):
    return bones


clips = {
    "Idle": (72, {1: K(chest=(-2, 0, 0), head=(0, 0, 0), upperarm_l=(3, 0, 0), upperarm_r=(-3, 0, 0), root={"loc": (0, 0, 0)}),
                  36: K(chest=(3, 0, 0), head=(-4, 0, 4), upperarm_l=(-3, 0, 0), upperarm_r=(4, 0, 0), root={"loc": (0, 0, -0.04)}),
                  72: K(chest=(-2, 0, 0), head=(0, 0, 0), upperarm_l=(3, 0, 0), upperarm_r=(-3, 0, 0), root={"loc": (0, 0, 0)})}, True),
    "Walk": (48, {1: K(thigh_l=(22, 0, 0), thigh_r=(-18, 0, 0), shin_l=(-5, 0, 0), shin_r=(-30, 0, 0), upperarm_l=(-14, 0, 0), upperarm_r=(12, 0, 0), hips=(0, 0, 4), spine=(0, 4, 0), root={"loc": (0, 0, 0)}),
                  12: K(thigh_l=(5, 0, 0), thigh_r=(0, 0, 0), shin_l=(-10, 0, 0), shin_r=(-45, 0, 0), root={"loc": (0, 0, -0.1)}),
                  24: K(thigh_l=(-18, 0, 0), thigh_r=(22, 0, 0), shin_l=(-30, 0, 0), shin_r=(-5, 0, 0), upperarm_l=(12, 0, 0), upperarm_r=(-14, 0, 0), hips=(0, 0, -4), spine=(0, -4, 0), root={"loc": (0, 0, 0)}),
                  36: K(thigh_l=(0, 0, 0), thigh_r=(5, 0, 0), shin_l=(-45, 0, 0), shin_r=(-10, 0, 0), root={"loc": (0, 0, -0.1)}),
                  48: K(thigh_l=(22, 0, 0), thigh_r=(-18, 0, 0), shin_l=(-5, 0, 0), shin_r=(-30, 0, 0), upperarm_l=(-14, 0, 0), upperarm_r=(12, 0, 0), hips=(0, 0, 4), spine=(0, 4, 0), root={"loc": (0, 0, 0)})}, True),
    # The root arm (right) winds back and up, then sweeps across the front.
    # Animation events (added in Godot by monarch_boss.gd; frame f is at (f - 1) / 24 s):
    #   Sweep sweep_on 25 / sweep_off 31, Attack hit_on 19 / hit_off 23, RootSlam slam 29 / hit_off 32,
    #   Grab grab_on 20 / grab_off 26, Erupt erupt 22, Phase roar 20. Keep these in step with EVENTS there.
    "Sweep": (48, {1: K(spine=(0, 0, 0), upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), head=(0, 0, 0)),
                   12: K(spine=(0, 10, 0), upperarm_r=(-20, 0, 40), forearm_r=(15, 0, 0), head=(0, -6, 0)),
                   22: K(spine=(0, 20, 0), upperarm_r=(-38, 0, 78), forearm_r=(32, 0, 0), head=(0, -12, 0)),
                   25: K(spine=(0, 8, 0), upperarm_r=(10, 0, 70), forearm_r=(20, 0, 0), head=(0, -4, 0)),
                   27: K(spine=(0, -10, 0), upperarm_r=(55, 0, 45), forearm_r=(12, 0, 0), head=(0, 8, 0)),
                   30: K(spine=(0, -22, 0), upperarm_r=(78, 0, 18), forearm_r=(8, 0, 0), head=(0, 14, 0)),
                   38: K(spine=(0, -20, 0), upperarm_r=(70, 0, 15), forearm_r=(10, 0, 0), head=(0, 12, 0)),
                   48: K(spine=(0, 0, 0), upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), head=(0, 0, 0))}, False),
    # Both arms rise overhead and slam the ground: the eruption.
    "Erupt": (44, {1: K(upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), spine=(0, 0, 0), thigh_l=(0, 0, 0), thigh_r=(0, 0, 0), shin_l=(0, 0, 0), shin_r=(0, 0, 0), root={"loc": (0, 0, 0)}),
                   16: K(upperarm_l=(165, 0, -10), upperarm_r=(165, 0, 10), spine=(10, 0, 0), root={"loc": (0, 0, 0.12)}),
                   22: K(upperarm_l=(55, 0, 0), upperarm_r=(55, 0, 0), spine=(-32, 0, 0), thigh_l=(28, 0, 0), thigh_r=(28, 0, 0), shin_l=(-45, 0, 0), shin_r=(-45, 0, 0), root={"loc": (0, 0, -0.45)}),
                   30: K(upperarm_l=(50, 0, 0), upperarm_r=(50, 0, 0), spine=(-30, 0, 0), thigh_l=(26, 0, 0), thigh_r=(26, 0, 0), shin_l=(-42, 0, 0), shin_r=(-42, 0, 0), root={"loc": (0, 0, -0.42)}),
                   44: K(upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), spine=(0, 0, 0), thigh_l=(0, 0, 0), thigh_r=(0, 0, 0), shin_l=(0, 0, 0), shin_r=(0, 0, 0), root={"loc": (0, 0, 0)})}, False),
    "RootSlam": (52, {1: K(upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)}),
                      14: K(upperarm_r=(120, 0, 10), forearm_r=(40, 0, 0), spine=(6, 8, 0), root={"loc": (0, 0, 0.03)}),
                      24: K(upperarm_r=(172, 0, 15), forearm_r=(20, 0, 0), spine=(10, 10, 0), root={"loc": (0, 0, 0.06)}),
                      27: K(upperarm_r=(100, 0, 8), forearm_r=(8, 0, 0), spine=(-12, 0, 0), root={"loc": (0, 0, -0.1)}),
                      29: K(upperarm_r=(45, 0, 0), forearm_r=(0, 0, 0), spine=(-28, -8, 0), root={"loc": (0, 0, -0.3)}),
                      40: K(upperarm_r=(47, 0, 0), forearm_r=(0, 0, 0), spine=(-26, -8, 0), root={"loc": (0, 0, -0.28)}),
                      52: K(upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)})}, False),
    # Staggered: down on one knee, the core exposed (the boss code doubles damage here).
    "Stagger": (50, {1: K(thigh_l=(0, 0, 0), shin_l=(0, 0, 0), thigh_r=(0, 0, 0), shin_r=(0, 0, 0), spine=(0, 0, 0), head=(0, 0, 0), upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), root={"loc": (0, 0, 0)}),
                     12: K(thigh_l=(80, 0, 0), shin_l=(-95, 0, 0), thigh_r=(-5, 0, 0), shin_r=(-70, 0, 0), spine=(-24, 0, 0), head=(-18, 0, 0), upperarm_l=(18, 0, -8), upperarm_r=(25, 0, 10), root={"loc": (0, 0, -0.82)}),
                     32: K(thigh_l=(78, 0, 0), shin_l=(-93, 0, 0), thigh_r=(-5, 0, 0), shin_r=(-68, 0, 0), spine=(-20, 0, 4), head=(-12, 0, 6), upperarm_l=(14, 0, -8), upperarm_r=(30, 0, 10), root={"loc": (0, 0, -0.8)}),
                     50: K(thigh_l=(80, 0, 0), shin_l=(-95, 0, 0), thigh_r=(-5, 0, 0), shin_r=(-70, 0, 0), spine=(-24, 0, 0), head=(-18, 0, 0), upperarm_l=(18, 0, -8), upperarm_r=(25, 0, 10), root={"loc": (0, 0, -0.82)})}, True),
    "Climb": (40, {1: K(upperarm_l=(170, 0, 0), upperarm_r=(100, 0, 0), spine=(-14, 0, 0), thigh_l=(40, 0, 0), thigh_r=(0, 0, 0)),
                   20: K(upperarm_l=(100, 0, 0), upperarm_r=(170, 0, 0), spine=(-14, 0, 0), thigh_l=(0, 0, 0), thigh_r=(40, 0, 0)),
                   40: K(upperarm_l=(170, 0, 0), upperarm_r=(100, 0, 0), spine=(-14, 0, 0), thigh_l=(40, 0, 0), thigh_r=(0, 0, 0))}, True),
    "Hurt": (16, {1: K(spine=(0, 0, 0), head=(0, 0, 0)), 5: K(spine=(12, 0, 6), head=(16, 0, -8)), 16: K(spine=(0, 0, 0), head=(0, 0, 0))}, False),
    "Attack": (36, {1: K(upperarm_l=(0, 0, 0), forearm_l=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)}),
                    10: K(upperarm_l=(90, 0, -10), forearm_l=(40, 0, 0), spine=(6, -6, 0)),
                    16: K(upperarm_l=(135, 0, -12), forearm_l=(30, 0, 0), spine=(10, -10, 0), root={"loc": (0, 0, 0.03)}),
                    19: K(upperarm_l=(60, 0, -4), forearm_l=(10, 0, 0), spine=(-12, 6, 0)),
                    21: K(upperarm_l=(38, 0, 0), forearm_l=(0, 0, 0), spine=(-20, 8, 0), root={"loc": (0, 0, -0.12)}),
                    28: K(upperarm_l=(40, 0, 0), forearm_l=(0, 0, 0), spine=(-18, 8, 0), root={"loc": (0, 0, -0.1)}),
                    36: K(upperarm_l=(0, 0, 0), forearm_l=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)})}, False),
    "Grab": (46, {1: K(upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), hand_r=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)}),
                  14: K(upperarm_r=(-25, 0, 25), forearm_r=(35, 0, 0), hand_r=(0, 0, 0), spine=(10, 12, 0)),
                  18: K(upperarm_r=(40, 0, 0), forearm_r=(20, 0, 0), spine=(0, 0, 0)),
                  21: K(upperarm_r=(95, 0, -5), forearm_r=(8, 0, 0), hand_r=(-25, 0, 0), spine=(-14, -10, 0), root={"loc": (0, 0, -0.05)}),
                  26: K(upperarm_r=(90, 0, -5), forearm_r=(25, 0, 0), hand_r=(50, 0, 0), spine=(-12, -8, 0), root={"loc": (0, 0, -0.05)}),
                  34: K(upperarm_r=(80, 0, -5), forearm_r=(30, 0, 0), hand_r=(45, 0, 0), spine=(-8, -6, 0)),
                  46: K(upperarm_r=(0, 0, 0), forearm_r=(0, 0, 0), hand_r=(0, 0, 0), spine=(0, 0, 0), root={"loc": (0, 0, 0)})}, False),
    # Phase transition: the Monarch rears back and spreads its arms.
    "Phase": (60, {1: K(spine=(0, 0, 0), head=(0, 0, 0), upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), root={"loc": (0, 0, 0)}),
                   20: K(spine=(18, 0, 0), head=(28, 0, 0), upperarm_l=(20, 0, -65), upperarm_r=(20, 0, 65), root={"loc": (0, 0, 0.1)}),
                   45: K(spine=(16, 0, 0), head=(24, 0, 0), upperarm_l=(18, 0, -60), upperarm_r=(18, 0, 60), root={"loc": (0, 0, 0.1)}),
                   60: K(spine=(0, 0, 0), head=(0, 0, 0), upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), root={"loc": (0, 0, 0)})}, False),
    "Death": (80, {1: K(thigh_l=(0, 0, 0), shin_l=(0, 0, 0), thigh_r=(0, 0, 0), shin_r=(0, 0, 0), spine=(0, 0, 0), hips=(0, 0, 0), head=(0, 0, 0), upperarm_l=(0, 0, 0), upperarm_r=(0, 0, 0), root={"loc": (0, 0, 0)}),
                   20: K(thigh_l=(80, 0, 0), shin_l=(-95, 0, 0), thigh_r=(75, 0, 0), shin_r=(-95, 0, 0), spine=(-15, 0, 0), head=(-20, 0, 0), upperarm_l=(10, 0, 0), upperarm_r=(10, 0, 0), root={"loc": (0, 0, -1.05)}),
                   50: K(thigh_l=(80, 0, 0), shin_l=(-95, 0, 0), thigh_r=(75, 0, 0), shin_r=(-95, 0, 0), spine=(-45, 0, 0), hips=(-30, 0, 0), head=(-30, 0, 10), upperarm_l=(40, 0, -20), upperarm_r=(45, 0, 20), root={"loc": (0, 0, -1.25)}),
                   80: K(thigh_l=(80, 0, 0), shin_l=(-95, 0, 0), thigh_r=(75, 0, 0), shin_r=(-95, 0, 0), spine=(-50, 0, 0), hips=(-40, 0, 0), head=(-35, 0, 12), upperarm_l=(45, 0, -25), upperarm_r=(50, 0, 25), root={"loc": (0, 0, -1.35)})}, False),
}
# Phase 2: hanging on the great trunk. Both hands grip the bark overhead, the legs brace, it
# breathes (two slow breaths a loop), shifts its weight from leg to leg, the root talons clench and
# pull against the trunk, and it turns its head down to watch the floor.
clips["Cling"] = (96, {
    1: K(upperarm_l=(150, 0, -18), upperarm_r=(156, 0, 18), forearm_l=(30, 0, 0), forearm_r=(28, 0, 0), hand_r=(0, 0, 0), spine=(-10, 0, 0), chest=(-2, 0, 0),
         head=(12, 0, 0), hips=(0, 0, 4), thigh_l=(38, 0, 6), thigh_r=(30, 0, -6), shin_l=(-55, 0, 0), shin_r=(-45, 0, 0), root={"loc": (0.04, 0, 0)}),
    24: K(upperarm_l=(152, 0, -18), upperarm_r=(150, 0, 16), forearm_l=(32, 0, 0), forearm_r=(42, 0, 0), hand_r=(18, 0, 0), spine=(-12, 0, 0), chest=(3, 0, 0),
          head=(18, 0, 14), hips=(0, 0, 1), thigh_l=(36, 0, 6), thigh_r=(33, 0, -6), shin_l=(-52, 0, 0), shin_r=(-48, 0, 0), root={"loc": (0.02, 0, 0.04)}),
    48: K(upperarm_l=(156, 0, -18), upperarm_r=(150, 0, 18), forearm_l=(28, 0, 0), forearm_r=(30, 0, 0), hand_r=(0, 0, 0), spine=(-9, 0, 0), chest=(-2, 0, 0),
          head=(22, 0, -20), hips=(0, 0, -4), thigh_l=(30, 0, 6), thigh_r=(38, 0, -6), shin_l=(-45, 0, 0), shin_r=(-55, 0, 0), root={"loc": (-0.04, 0, 0)}),
    72: K(upperarm_l=(150, 0, -16), upperarm_r=(154, 0, 18), forearm_l=(40, 0, 0), forearm_r=(26, 0, 0), hand_r=(-12, 0, 0), spine=(-12, 0, 0), chest=(3, 0, 0),
          head=(14, 0, -6), hips=(0, 0, -1), thigh_l=(33, 0, 6), thigh_r=(36, 0, -6), shin_l=(-48, 0, 0), shin_r=(-52, 0, 0), root={"loc": (-0.02, 0, 0.04)}),
    96: K(upperarm_l=(150, 0, -18), upperarm_r=(156, 0, 18), forearm_l=(30, 0, 0), forearm_r=(28, 0, 0), hand_r=(0, 0, 0), spine=(-10, 0, 0), chest=(-2, 0, 0),
          head=(12, 0, 0), hips=(0, 0, 4), thigh_l=(38, 0, 6), thigh_r=(30, 0, -6), shin_l=(-55, 0, 0), shin_r=(-45, 0, 0), root={"loc": (0.04, 0, 0)}),
}, True)


def ground_clip(name, contact_from):
    """Moves the root so the body never passes below the floor: at each key the lowest point of
    the deformed stone body is lifted to z=0, and from `contact_from` on
    (kneeling, lying) it is also lowered to touch it."""
    length, keys, loop = clips[name]
    used = sorted({b for pose in keys.values() for b in pose})
    # The scan body only: the added roots and talons may dig into the soil, the stone may not.
    rest_ok = [v.index for v in body.data.vertices if v.index < N_BODY and v.co.z > 0.06]
    arm.animation_data_create()
    arm.animation_data.action = None
    last = {}
    for f in sorted(keys):
        pose = keys[f]
        for b in used:
            if b in pose:
                last[b] = pose[b]
            spec = last.get(b, (0, 0, 0))
            pb = arm.pose.bones[b]
            pb.rotation_euler = (0, 0, 0)
            pb.location = (0, 0, 0)
            if isinstance(spec, dict):
                if "rot" in spec:
                    pb.rotation_euler = [math.radians(x) for x in spec["rot"]]
                if "loc" in spec:
                    pb.location = spec["loc"]
            else:
                pb.rotation_euler = [math.radians(x) for x in spec]
        dg = bpy.context.evaluated_depsgraph_get()
        dg.update()
        ev = body.evaluated_get(dg)
        me = ev.to_mesh()
        mw = ev.matrix_world
        low = min((mw @ me.vertices[i].co).z for i in rest_ok)
        ev.to_mesh_clear()
        root = pose.get("root", {"loc": (0, 0, 0)})
        lx, ly, lz = root["loc"]
        shift = -low if (low < 0.0 or f >= contact_from) else 0.0
        if abs(shift) > 0.005:
            pose["root"] = {"loc": (lx, ly, lz + shift)}
            last["root"] = pose["root"]
            if "root" not in used:
                used.append("root")
        print("GROUND %s f%d lowest %.3f -> root z %.3f" % (name, f, low, pose.get("root", {"loc": (0, 0, 0)})["loc"][2]))
    for pb in arm.pose.bones:
        pb.rotation_euler = (0, 0, 0)
        pb.location = (0, 0, 0)


ground_clip("Death", 20)
ground_clip("Stagger", 12)
for name, (length, keys, loop) in clips.items():
    clip(arm, name, length, keys, loop=loop)

bpy.ops.wm.save_as_mainfile(filepath=BLEND_OUT)
export(OUT, [arm, body])

# ------------------------------------------------------------------------ 5. verification renders --
if RENDERS:
    os.makedirs(RENDERS, exist_ok=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    sc.render.resolution_x, sc.render.resolution_y = 560, 700
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.9
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    sc.collection.objects.link(cam)
    sc.camera = cam
    sun = bpy.data.objects.new("sun", bpy.data.lights.new("sun", "SUN"))
    sun.data.energy = 3.5
    sun.rotation_euler = (0.9, 0.1, 0.5)
    sc.collection.objects.link(sun)
    fill = bpy.data.objects.new("fill", bpy.data.lights.new("fill", "SUN"))
    fill.data.energy = 1.6
    fill.rotation_euler = (1.1, 0.0, math.pi)
    sc.collection.objects.link(fill)

    def shot(tag, ang, clip_name=None, frame=1):
        arm.animation_data.action = bpy.data.actions[clip_name] if clip_name else None
        for t in arm.animation_data.nla_tracks:
            t.mute = True
        if clip_name is None:
            for pb in arm.pose.bones:
                pb.rotation_euler = (0, 0, 0)
                pb.location = (0, 0, 0)
        sc.frame_set(frame)
        r = math.radians(ang)
        cam.location = Vector((math.cos(r) * 9.0, math.sin(r) * 9.0, 3.2))
        cam.rotation_euler = (Vector((0, 0, 2.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(RENDERS, tag + ".png")
        bpy.ops.render.render(write_still=True)

    def close(tag, target, dist, ang, elev):
        arm.animation_data.action = None
        for t in arm.animation_data.nla_tracks:
            t.mute = True
        for pb in arm.pose.bones:
            pb.rotation_euler = (0, 0, 0)
            pb.location = (0, 0, 0)
        sc.frame_set(1)
        r = math.radians(ang)
        tg = Vector(target)
        cam.location = tg + Vector((math.cos(r) * dist, math.sin(r) * dist, elev))
        cam.rotation_euler = (tg - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.filepath = os.path.join(RENDERS, tag + ".png")
        bpy.ops.render.render(write_still=True)

    close("cu_pauldron", (1.3, 0.0, 3.6), 2.6, 40, 0.8)
    close("cu_crown_core", (0.0, 0.4, 3.5), 2.8, 90, 0.2)
    close("cu_shield", (1.6, 0.1, 2.0), 2.4, 20, 0.3)
    close("cu_talons", (-1.3, 0.3, 1.2), 2.2, 120, 0.2)
    close("cu_back", (0.0, -0.6, 3.3), 3.2, 255, 0.6)
    shot("rest_front", 90)
    shot("rest_q", 50)
    shot("rest_side", 0)
    shot("rest_back", 270)
    shot("sweep_14", 70, "Sweep", 14)
    shot("sweep_20", 70, "Sweep", 20)
    shot("erupt_16_side", 0, "Erupt", 16)
    shot("sweep_14_top", 90, "Sweep", 14)
    shot("erupt_16", 60, "Erupt", 16)
    shot("erupt_22", 60, "Erupt", 22)
    shot("stagger", 60, "Stagger", 20)
    shot("walk_12", 20, "Walk", 1)
    shot("death_20", 0, "Death", 20)
    shot("death_50", 0, "Death", 50)
    shot("death_80", 20, "Death", 80)
    shot("cling_1", 300, "Cling", 1)
    shot("cling_48", 300, "Cling", 48)
print("MONARCH_V3_DONE", OUT)
