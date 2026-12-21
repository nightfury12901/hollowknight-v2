"""Vareth architecture kit (the old civic works the forest grew over, and Hearthward's timber).

blender -b --factory-startup --python build_vareth_arch.py
Writes assets/vareth/arch/*.glb. Material names are bound to Vareth materials in vareth_kit.gd:
v_civic (pale mossy civic stone), v_slate (green-black slate), v_copper (verdigris), timber,
timber_dark, shingle, v_cloth, v_lamp, v_scar. Blocks are bevelled individual stones so the
silhouettes read as masonry, not boxes. Moving parts (gears, wheels, seals) are separate GLBs.
"""
import bpy, bmesh, math, os, random
from mathutils import Vector, Matrix, Euler

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "vareth", "arch")
os.makedirs(OUT, exist_ok=True)
MATS = {}


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATS.clear()


def mat(name, col=(0.5, 0.5, 0.5)):
    if name not in MATS:
        m = bpy.data.materials.new(name)
        m.diffuse_color = (*col, 1.0)
        MATS[name] = m
    return MATS[name]


def box(size, loc, m, rot=(0, 0, 0), bevel=0.04, name="b"):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    if bevel > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=min(bevel, min(size) * 0.3), segments=1, affect="EDGES")
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = Euler(rot)
    me.materials.append(mat(m))
    return ob


def cyl(r, h, loc, m, verts=16, rot=(0, 0, 0), r2=None, name="c"):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=verts, radius1=r, radius2=r if r2 is None else r2, depth=h)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    ob.location = loc
    ob.rotation_euler = Euler(rot)
    me.materials.append(mat(m))
    return ob


def torus(R, r, loc, m, rot=(0, 0, 0), seg=32, name="t"):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, major_segments=seg, minor_segments=8, location=loc, rotation=rot)
    ob = bpy.context.active_object
    ob.data.materials.append(mat(m))
    return ob


def arch_ring(cx, cz, span, depth, thick, m, y=0.0, blocks=13, rng=None, key=True):
    """Semicircular arch of voussoirs in the XZ plane (Blender Z up), centred at (cx, y, cz)."""
    r_in = span * 0.5
    r_mid = r_in + thick * 0.5
    for i in range(blocks):
        a0 = math.pi * i / blocks
        a1 = math.pi * (i + 1) / blocks
        a = (a0 + a1) * 0.5
        chord = 2.0 * r_mid * math.sin((a1 - a0) * 0.5) - 0.03
        px = cx + math.cos(a) * r_mid
        pz = cz + math.sin(a) * r_mid
        sag = rng.uniform(-0.03, 0.03) if rng else 0.0
        big = 1.18 if (key and i == blocks // 2) else 1.0
        box((thick * big, depth * big, chord), (px, y, pz + sag), m, rot=(0, -(math.pi * 0.5 - a) + math.pi * 0.5 - math.pi * 0.5, 0), bevel=0.05)
        bpy.context.scene.collection.objects[-1].rotation_euler = Euler((0, -a + math.pi * 0.5 - math.pi * 0.5, 0))
        ob = bpy.context.scene.collection.objects[-1]
        ob.rotation_euler = Euler((0, -(a - math.pi * 0.5), 0))


def coursed_pier(x, z0, z1, w, d, m, y=0.0, course=0.6, rng=None):
    z = z0
    i = 0
    while z < z1 - 0.01:
        h = min(course, z1 - z)
        jitter = rng.uniform(-0.04, 0.04) if rng else 0.0
        box((w + jitter, d + jitter, h - 0.03), (x, y, z + h * 0.5), m, bevel=0.05)
        z += h
        i += 1


def finalize(name):
    bpy.ops.object.select_all(action="DESELECT")
    obs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    # flat-ish shading with auto smooth look: keep hard block edges
    for p in ob.data.polygons:
        p.use_smooth = False
    path = os.path.join(OUT, name + ".glb")
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, export_yup=True)
    tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
    print("VARETH_ARCH", name, "tris", tris)


# ======================================================================================= pieces ==
def aqueduct_bay():
    """One 12 m bay of the Overgrown Aqueduct: two piers, lower arch, upper arcade, channel on top.
    Origin at ground centre of the bay; the channel deck top is at 17.0 m; bay runs along X."""
    reset()
    rng = random.Random(11)
    W = 12.0
    D = 3.2
    for sx in (-1, 1):
        coursed_pier(sx * W * 0.5, 0.0, 9.0, 2.4, D + 0.4, "v_civic", rng=rng, course=0.7)
        box((2.9, D + 0.9, 0.5), (sx * W * 0.5, 0, 9.2), "v_slate", bevel=0.06)          # impost
        coursed_pier(sx * W * 0.5, 9.45, 14.0, 1.8, D, "v_civic", rng=rng, course=0.6)
        box((2.4, D + 0.6, 0.4), (sx * W * 0.5, 0, 14.2), "v_slate", bevel=0.05)
    arch_ring(0.0, 9.45 - 0.0, W - 2.4, D, 1.1, "v_civic", rng=rng, blocks=15)
    # spandrel fill above the big arch (stepped, so the arch rings stay readable)
    for i, (w, z) in enumerate([(3.0, 13.3), (2.0, 12.0)]):
        for sx in (-1, 1):
            box((w, D - 0.2, 1.6 if i == 0 else 1.2), (sx * (W * 0.5 - 1.2 - w * 0.5), 0, z), "v_civic", bevel=0.05)
    # upper arcade: two small arches per bay
    for sx in (-1, 1):
        cx = sx * W * 0.25
        coursed_pier(cx - sx * 0.0, 14.4, 15.2, 0.8, D - 0.3, "v_civic", rng=rng, course=0.4)
        arch_ring(cx, 14.4, W * 0.5 - 2.2, D - 0.3, 0.55, "v_civic", rng=rng, blocks=9, key=False)
    box((1.0, D - 0.2, 1.3), (0.0, 0, 15.0), "v_civic", bevel=0.05)
    # channel: floor slab, two walls, copper lining strip
    box((W + 0.02, D + 0.8, 0.5), (0, 0, 16.4), "v_slate", bevel=0.05)
    for sy in (-1, 1):
        box((W + 0.02, 0.45, 1.1), (0, sy * (D * 0.5 + 0.18), 17.1), "v_civic", bevel=0.05)
    box((W, D - 0.3, 0.06), (0, 0, 16.68), "v_copper", bevel=0.0)
    # cornice blocks
    for i in range(6):
        x = -W * 0.5 + W * (i + 0.5) / 6.0
        for sy in (-1, 1):
            box((W / 6.0 - 0.05, 0.3, 0.25), (x, sy * (D * 0.5 + 0.45), 16.25), "v_slate", bevel=0.03)
    finalize("aqueduct_bay")


def aqueduct_broken():
    """A bay whose upper arcade and channel fell; rubble at the foot."""
    reset()
    rng = random.Random(12)
    W = 12.0
    D = 3.2
    for sx in (-1, 1):
        top = 9.0 if sx < 0 else 6.6
        coursed_pier(sx * W * 0.5, 0.0, top, 2.4, D + 0.4, "v_civic", rng=rng, course=0.7)
    box((2.9, D + 0.9, 0.5), (-W * 0.5, 0, 9.2), "v_slate", bevel=0.06)
    # half the arch, ending in mid air
    r_in = (W - 2.4) * 0.5
    for i in range(6):
        a = math.pi * (i + 0.5) / 15.0 + math.pi * 0.0
        a = math.pi - a
        px = math.cos(a) * (r_in + 0.55)
        pz = 9.45 + math.sin(a) * (r_in + 0.55)
        b = box((1.1, D, 2.0 * (r_in + 0.55) * math.sin(math.pi / 30.0) - 0.03), (px, 0, pz), "v_civic", bevel=0.05)
        b.rotation_euler = Euler((0, -(a - math.pi * 0.5), 0))
    for i in range(14):
        s = rng.uniform(0.5, 1.2)
        box((s * 1.3, s, s * 0.7), (rng.uniform(-3, 6), rng.uniform(-3, 3), s * 0.3), "v_civic", rot=(rng.random(), rng.random(), rng.random()), bevel=0.06)
    finalize("aqueduct_broken")


def column_capital():
    """Fluted Vareth column with a leaf capital; 6 m, origin at base."""
    reset()
    box((1.6, 1.6, 0.5), (0, 0, 0.25), "v_slate", bevel=0.06)
    cyl(0.68, 0.3, (0, 0, 0.62), "v_civic", verts=24)
    cyl(0.55, 4.4, (0, 0, 2.97), "v_civic", verts=20, r2=0.5)
    for i in range(12):
        a = math.tau * i / 12.0
        box((0.08, 0.08, 4.2), (math.cos(a) * 0.53, math.sin(a) * 0.53, 2.95), "v_civic", rot=(0, 0, a), bevel=0.02)
    # capital: flared drum, leaf tongues, abacus
    cyl(0.5, 0.7, (0, 0, 5.5), "v_civic", verts=24, r2=0.78)
    for i in range(8):
        a = math.tau * i / 8.0
        box((0.36, 0.1, 0.7), (math.cos(a) * 0.72, math.sin(a) * 0.72, 5.45), "v_copper", rot=(0.35 * math.sin(a), -0.35 * math.cos(a), a + math.pi * 0.5), bevel=0.03)
    box((1.8, 1.8, 0.32), (0, 0, 6.0), "v_slate", bevel=0.05)
    finalize("column_capital")


def door_frame():
    """Monumental civic doorway (opening 4 x 6 m) in a wall piece 10 x 9 x 2 m; origin floor centre; faces +Y."""
    reset()
    rng = random.Random(21)
    for sx in (-1, 1):
        coursed_pier(sx * 3.5, 0.0, 9.0, 3.0, 2.0, "v_civic", rng=rng, course=0.75)
        box((0.5, 2.3, 6.2), (sx * 2.25, 0, 3.1), "v_slate", bevel=0.05)   # jamb
    arch_ring(0.0, 6.0, 4.5, 2.1, 0.8, "v_civic", rng=rng, blocks=11)
    box((4.2, 1.9, 1.4), (0, 0, 8.3), "v_civic", bevel=0.05)
    box((10.4, 2.4, 0.5), (0, 0, 9.25), "v_slate", bevel=0.05)
    # Crown roundel over the keystone
    torus(0.55, 0.09, (0, -1.15, 8.0), "v_copper", rot=(math.pi * 0.5, 0, 0))
    finalize("door_frame")


def rootbound_gate_frame():
    """Frame of the Rootbound Gate: two great piers with mechanism housings, lintel, gear axles.
    The leaves, gears and counterweights are separate. Opening 6 m wide, 8 m tall; faces +Y."""
    reset()
    rng = random.Random(31)
    for sx in (-1, 1):
        coursed_pier(sx * 5.0, 0.0, 11.0, 4.0, 4.0, "v_slate", rng=rng, course=0.9)
        # mechanism housing: copper-banded box on the outer face with a round port for the gear
        box((2.6, 1.2, 3.4), (sx * 5.0, -2.5, 5.0), "v_civic", bevel=0.08)
        for z in (3.5, 6.5):
            box((2.7, 1.3, 0.18), (sx * 5.0, -2.5, z), "v_copper", bevel=0.02)
        torus(0.9, 0.12, (sx * 5.0, -3.15, 5.0), "v_copper", rot=(math.pi * 0.5, 0, 0))
        # counterweight shaft
        box((1.4, 1.4, 0.3), (sx * 7.4, 0, 11.2), "v_slate", bevel=0.04)
    box((14.0, 4.4, 1.6), (0, 0, 11.8), "v_slate", bevel=0.08)
    for i in range(7):
        box((1.6, 0.25, 0.9), (-5.4 + i * 1.8, -2.3, 12.0), "v_civic", bevel=0.03)
    torus(1.2, 0.16, (0, -2.3, 12.2), "v_copper", rot=(math.pi * 0.5, 0, 0))
    box((0.2, 0.2, 0.2), (0, -2.5, 12.2), "v_lamp", bevel=0.0)
    finalize("rootbound_gate_frame")


def gate_leaf():
    """One leaf of the Rootbound Gate: timber-and-copper, 3 x 8 m, hinge on its -X edge, origin at the hinge foot."""
    reset()
    for i in range(5):
        box((3.0 / 5.0 - 0.04, 0.45, 8.0), (0.3 + i * 0.6, 0, 4.0), "timber_dark", bevel=0.03)
    for z in (1.2, 4.0, 6.8):
        box((3.05, 0.55, 0.3), (1.5, 0, z), "v_copper", bevel=0.03)
    box((0.3, 0.6, 8.0), (2.85, 0, 4.0), "v_copper", bevel=0.03)
    finalize("gate_leaf")


def gear(name, r, teeth, thick):
    reset()
    cyl(r, thick, (0, 0, 0), "v_copper", verts=max(16, teeth * 2), rot=(math.pi * 0.5, 0, 0))
    cyl(r * 0.25, thick + 0.25, (0, 0, 0), "v_slate", verts=12, rot=(math.pi * 0.5, 0, 0))
    for i in range(teeth):
        a = math.tau * i / teeth
        box((0.18 * r + 0.08, thick * 0.9, 0.22 * r + 0.06), (math.cos(a) * (r + 0.06 * r + 0.04), 0, math.sin(a) * (r + 0.06 * r + 0.04)), "v_copper", rot=(0, -a, 0), bevel=0.01)
    for i in range(4):
        a = math.tau * i / 4.0 + 0.4
        box((r * 0.7, thick * 1.05, r * 0.12), (math.cos(a) * r * 0.45, 0, math.sin(a) * r * 0.45), "v_slate", rot=(0, -a, 0), bevel=0.01)
    finalize(name)


def counterweight():
    reset()
    box((1.2, 1.2, 1.6), (0, 0, -0.8), "v_slate", bevel=0.08)
    box((1.3, 1.3, 0.2), (0, 0, -0.1), "v_copper", bevel=0.02)
    cyl(0.06, 6.0, (0, 0, 3.0), "v_copper", verts=6)
    finalize("counterweight")


def waterwheel():
    """Waterwheel, 7 m diameter, axle along Y; origin at the axle centre."""
    reset()
    R = 3.5
    for sy in (-0.7, 0.7):
        torus(R, 0.14, (0, sy, 0), "timber_dark", rot=(math.pi * 0.5, 0, 0), seg=40)
        for i in range(8):
            a = math.tau * i / 8.0
            box((R * 2.0, 0.16, 0.18), (0, sy, 0), "timber_dark", rot=(0, a, 0), bevel=0.02)
    for i in range(20):
        a = math.tau * i / 20.0
        box((0.08, 1.6, 0.8), (math.cos(a) * (R + 0.2), 0, math.sin(a) * (R + 0.2)), "timber", rot=(0, -a, 0), bevel=0.02)
    cyl(0.45, 2.2, (0, 0, 0), "v_copper", verts=12, rot=(math.pi * 0.5, 0, 0))
    finalize("waterwheel")


def sluice_frame():
    """Sluice housing over a 4 m channel: two posts, a geared lintel, a wheel crank; gate panel separate."""
    reset()
    for sx in (-1, 1):
        box((0.9, 1.2, 5.2), (sx * 2.45, 0, 2.6), "v_slate", bevel=0.06)
    box((6.0, 1.4, 0.8), (0, 0, 5.4), "v_civic", bevel=0.06)
    torus(0.55, 0.06, (2.45, -0.8, 4.2), "v_copper", rot=(math.pi * 0.5, 0, 0))
    for i in range(4):
        a = math.tau * i / 4.0
        box((1.0, 0.06, 0.06), (2.45, -0.8, 4.2), "v_copper", rot=(0, a, 0), bevel=0.0)
    finalize("sluice_frame")


def sluice_panel():
    reset()
    for i in range(4):
        box((4.0, 0.3, 0.8), (0, 0, 0.4 + i * 0.82), "timber_dark", bevel=0.03)
    for sx in (-1.6, 0.0, 1.6):
        box((0.16, 0.36, 3.3), (sx, 0, 1.65), "v_copper", bevel=0.02)
    finalize("sluice_panel")


def seal_plinth():
    """One of the Three Living Seals: a round plinth with a rotating crown disc (separate)."""
    reset()
    cyl(1.6, 0.5, (0, 0, 0.25), "v_slate", verts=24)
    cyl(1.25, 1.0, (0, 0, 1.0), "v_civic", verts=24, r2=1.1)
    for i in range(6):
        a = math.tau * i / 6.0
        box((0.2, 0.2, 1.4), (math.cos(a) * 1.35, math.sin(a) * 1.35, 0.9), "v_copper", bevel=0.02)
    finalize("seal_plinth")


def seal_disc():
    reset()
    cyl(1.05, 0.22, (0, 0, 0), "v_slate", verts=32)
    torus(0.85, 0.06, (0, 0, 0.12), "v_copper")
    for i in range(7):
        a = math.tau * i / 7.0
        box((0.08, 0.5, 0.06), (math.cos(a) * 0.55, math.sin(a) * 0.55, 0.12), "v_copper", rot=(0, 0, a), bevel=0.0)
    box((0.22, 0.9, 0.1), (0, 0.6, 0.14), "v_scar", bevel=0.02)   # the pointer: pale like a bark scar
    finalize("seal_disc")


def crown_sigil():
    """The Crown symbol: a ring with seven spikes, the ring broken at the top."""
    reset()
    bpy.ops.mesh.primitive_torus_add(major_radius=1.0, minor_radius=0.1, major_segments=40, minor_segments=8, rotation=(math.pi * 0.5, 0, 0))
    ob = bpy.context.active_object
    ob.data.materials.append(mat("v_copper"))
    for i in range(7):
        a = math.pi * 0.15 + (math.pi * 0.7) * i / 6.0
        cyl(0.1, 0.7, (math.cos(a) * 1.3, 0, math.sin(a) * 1.3), "v_copper", verts=6, r2=0.0, rot=(0, math.pi * 0.5 - a, 0))
    finalize("crown_sigil")


def relief_panel():
    """Wall relief: the founding of Vareth's water works; framed slab 4 x 2.6 m, faces +Y."""
    reset()
    rng = random.Random(41)
    box((4.2, 0.5, 2.8), (0, 0, 1.4), "v_civic", bevel=0.06)
    box((3.6, 0.2, 2.2), (0, -0.3, 1.4), "v_slate", bevel=0.02)
    # figures: simple raised forms carrying a channel; waves along the bottom
    for i in range(4):
        x = -1.3 + i * 0.85
        box((0.35, 0.16, 0.9), (x, -0.42, 1.25), "v_civic", bevel=0.05)
        cyl(0.15, 0.16, (x, -0.42, 1.85), "v_civic", verts=10, rot=(math.pi * 0.5, 0, 0))
    box((3.2, 0.16, 0.18), (0, -0.44, 2.15), "v_copper", bevel=0.02)
    for i in range(9):
        cyl(0.18, 0.12, (-1.6 + i * 0.4, -0.42, 0.55), "v_copper", verts=10, rot=(math.pi * 0.5, 0, 0))
    finalize("relief_panel")


def timber_house(name, w, d, h, seed):
    """Hearthward dwelling: stone footing, timber frame with plank infill, steep shingle roof,
    porch on +Y, one window port; origin at floor centre."""
    reset()
    rng = random.Random(seed)
    box((w + 0.6, d + 0.6, 0.8), (0, 0, 0.1), "v_civic", bevel=0.08)
    # planks
    n = int(w / 0.45)
    for side in (-1, 1):
        for i in range(n):
            x = -w * 0.5 + (i + 0.5) * w / n
            if side > 0 and abs(x) < 0.7:
                continue   # door
            box((w / n - 0.03, 0.12, h), (x, side * d * 0.5, 0.5 + h * 0.5), "timber" if rng.random() < 0.7 else "timber_dark", bevel=0.015)
    m = int(d / 0.45)
    for side in (-1, 1):
        for i in range(m):
            y = -d * 0.5 + (i + 0.5) * d / m
            box((0.12, d / m - 0.03, h), (side * w * 0.5, y, 0.5 + h * 0.5), "timber", bevel=0.015)
    # frame posts and beams
    for sx in (-1, 1):
        for sy in (-1, 1):
            box((0.3, 0.3, h + 0.4), (sx * w * 0.5, sy * d * 0.5, 0.5 + h * 0.5), "timber_dark", bevel=0.03)
    for sy in (-1, 1):
        box((w + 0.5, 0.3, 0.3), (0, sy * d * 0.5, 0.5 + h), "timber_dark", bevel=0.03)
    # door lintel and planked door
    box((1.6, 0.3, 0.25), (0, d * 0.5 + 0.05, 2.7), "timber_dark", bevel=0.03)
    box((1.2, 0.1, 2.1), (0, d * 0.5 + 0.02, 1.55), "timber_dark", bevel=0.02)
    # roof: two shingled planes + ridge
    pitch = 0.75
    run = w * 0.5 + 0.7
    rise = run * math.tan(pitch)
    for sx in (-1, 1):
        rows = 7
        for r in range(rows):
            t = (r + 0.5) / rows
            x = sx * run * (1.0 - t)
            z = 0.5 + h + 0.2 + rise * t
            box((run / rows * 1.25 / math.cos(pitch), d + 1.6, 0.12), (x, 0.0, z), "shingle", rot=(0, sx * pitch, 0), bevel=0.02)
    box((0.35, d + 1.7, 0.35), (0, 0, 0.5 + h + 0.25 + rise), "timber_dark", bevel=0.03)
    # gable fill
    for sy in (-1, 1):
        for r in range(5):
            t = (r + 0.5) / 5.0
            box((w * (1.0 - t) + 0.1, 0.1, rise / 5.0), (0, sy * d * 0.5, 0.5 + h + rise * t), "timber", bevel=0.01)
    # porch: deck, two posts, lamp
    box((w * 0.7, 1.6, 0.18), (0, d * 0.5 + 0.9, 0.45), "timber_dark", bevel=0.02)
    for sx in (-1, 1):
        box((0.18, 0.18, 2.6), (sx * w * 0.3, d * 0.5 + 1.55, 1.75), "timber_dark", bevel=0.02)
    box((w * 0.7, 0.2, 0.2), (0, d * 0.5 + 1.55, 3.0), "timber_dark", bevel=0.02)
    box((0.22, 0.22, 0.3), (w * 0.3, d * 0.5 + 1.55, 2.6), "v_lamp", bevel=0.02)
    # window port with cloth
    box((0.9, 0.16, 0.7), (side * 0 + w * 0.28, d * 0.5 + 0.04, 2.0), "v_cloth", bevel=0.02)
    finalize(name)


def palisade_segment():
    """6 m of sharpened stakes lashed to two rails; origin at ground centre; runs along X."""
    reset()
    rng = random.Random(51)
    for i in range(16):
        x = -3.0 + (i + 0.5) * 6.0 / 16.0
        h = rng.uniform(3.6, 4.3)
        cyl(0.17, h, (x, 0, h * 0.5 - 0.3), "timber_dark" if i % 3 else "timber", verts=7)
        cyl(0.17, 0.5, (x, 0, h - 0.3 + 0.25), "timber", verts=7, r2=0.0)
    for z in (1.0, 2.6):
        box((6.1, 0.14, 0.18), (0, -0.2, z), "timber", bevel=0.02)
    finalize("palisade_segment")


def walkway():
    """Raised plank walkway, 4 m long x 1.6 m wide, deck at 2.4 m, posts and rope rails; along X."""
    reset()
    for i in range(10):
        box((0.38, 1.6, 0.08), (-2.0 + (i + 0.5) * 0.4, 0, 2.4), "timber" if i % 2 else "timber_dark", bevel=0.01)
    for sy in (-1, 1):
        box((4.0, 0.14, 0.2), (0, sy * 0.72, 2.28), "timber_dark", bevel=0.02)
        for sx in (-1, 1):
            cyl(0.1, 3.6, (sx * 1.9, sy * 0.72, 1.8), "timber_dark", verts=7)
        cyl(0.03, 4.0, (0, sy * 0.72, 3.4), "v_cloth", verts=5, rot=(0, math.pi * 0.5, 0))
    finalize("walkway")


def watch_platform():
    """Watch platform on four legs, 7 m deck, ladder on -Y, beacon brazier."""
    reset()
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.18, 7.6, (sx * 1.5, sy * 1.5, 3.8), "timber_dark", verts=8)
    for z in (2.5, 5.0):
        for sx in (-1, 1):
            box((0.12, 3.2, 0.14), (sx * 1.5, 0, z), "timber", rot=(0.5, 0, 0), bevel=0.01)
    for i in range(9):
        box((3.6, 0.38, 0.1), (0, -1.6 + i * 0.4, 7.4), "timber", bevel=0.01)
    for sx in (-1, 1):
        box((0.1, 3.6, 0.9), (sx * 1.8, 0, 7.9), "timber_dark", bevel=0.01)
    box((3.6, 0.1, 0.9), (0, 1.8, 7.9), "timber_dark", bevel=0.01)
    # ladder
    for sx in (-0.35, 0.35):
        box((0.08, 0.08, 7.5), (sx, -1.9, 3.75), "timber_dark", bevel=0.0)
    for i in range(18):
        box((0.7, 0.06, 0.06), (0, -1.9, 0.3 + i * 0.4), "timber", bevel=0.0)
    cyl(0.5, 0.5, (0.9, 0.9, 7.75), "v_slate", verts=10, r2=0.65)
    finalize("watch_platform")


def canopy_monolith():
    """The canopy monolith that Hearthward sheltered under: a tapering slab of carved slate, 16 m,
    split by a root; Crown sigil carved near the top; origin at ground centre."""
    reset()
    rng = random.Random(61)
    z = 0.0
    for i in range(10):
        h = 1.6
        w = 4.2 - i * 0.18
        box((w + rng.uniform(-0.1, 0.1), 2.2 - i * 0.06, h - 0.05), (rng.uniform(-0.05, 0.05), 0, z + h * 0.5), "v_slate", bevel=0.08)
        z += h
    box((3.0, 0.3, 0.3), (0, -1.1, 12.0), "v_copper", bevel=0.03)
    torus(0.9, 0.1, (0, -1.15, 13.6), "v_copper", rot=(math.pi * 0.5, 0, 0))
    finalize("canopy_monolith")


def lantern_post():
    reset()
    cyl(0.1, 2.8, (0, 0, 1.4), "timber_dark", verts=7)
    box((0.8, 0.1, 0.1), (0.35, 0, 2.7), "timber_dark", bevel=0.0)
    box((0.3, 0.3, 0.4), (0.7, 0, 2.4), "v_lamp", bevel=0.03)
    finalize("lantern_post")


def market_stall():
    reset()
    for sx in (-1, 1):
        for sy in (-1, 1):
            cyl(0.08, 2.6, (sx * 1.3, sy * 0.8, 1.3), "timber_dark", verts=6)
    box((2.8, 1.8, 0.1), (0, 0, 0.9), "timber", bevel=0.02)
    box((3.0, 2.2, 0.05), (0, 0, 2.65), "v_cloth", rot=(0.15, 0, 0), bevel=0.0)
    for i in range(5):
        box((0.3, 0.3, 0.25), (-1.0 + i * 0.5, 0.2, 1.08), "v_cloth" if i % 2 else "timber", bevel=0.03)
    finalize("market_stall")


def bridge_span():
    """Stone footbridge 10 m (arch), deck 1.8 m above the springing; along X."""
    reset()
    rng = random.Random(71)
    arch_ring(0.0, 0.0, 7.0, 2.6, 0.7, "v_civic", rng=rng, blocks=11)
    for sx in (-1, 1):
        coursed_pier(sx * 4.4, -2.0, 0.0, 2.0, 2.8, "v_civic", rng=rng, course=0.7)
    for i in range(10):
        box((1.02, 2.8, 0.35), (-4.5 + i * 1.0, 0, 4.25 - abs(-4.5 + i * 1.0) * 0.12), "v_slate", bevel=0.03)
    for sy in (-1, 1):
        for i in range(10):
            box((0.95, 0.3, 0.55), (-4.5 + i * 1.0, sy * 1.25, 4.7 - abs(-4.5 + i * 1.0) * 0.12), "v_civic", bevel=0.03)
    finalize("bridge_span")


if __name__ == "__main__":
    aqueduct_bay()
    aqueduct_broken()
    column_capital()
    door_frame()
    rootbound_gate_frame()
    gate_leaf()
    gear("gear_large", 1.4, 18, 0.35)
    gear("gear_small", 0.75, 10, 0.3)
    counterweight()
    waterwheel()
    sluice_frame()
    sluice_panel()
    seal_plinth()
    seal_disc()
    crown_sigil()
    relief_panel()
    timber_house("house_a", 5.0, 6.0, 3.0, 1)
    timber_house("house_b", 6.5, 5.0, 3.4, 2)
    timber_house("house_long", 9.0, 5.5, 3.2, 3)
    palisade_segment()
    walkway()
    watch_platform()
    canopy_monolith()
    lantern_post()
    market_stall()
    bridge_span()
