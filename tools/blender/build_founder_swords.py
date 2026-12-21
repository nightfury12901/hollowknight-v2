"""Seven founders' swords for the Order of Seven Blades (one GLB each, meshes "Blade" and "Hilt").

Authored in sword space: +Y runs from the guard (y = 0) toward the tip; the grip and pommel are at
negative Y. The blade's length is 1.0 (the game scales each to the statue's old blade). Each sword
has its own silhouette so the founders read apart:

  0 Arden    longsword, straight cross, wheel pommel
  1 Tamsin   slender estoc, ring guard and knuckle loop, pear pommel
  2 Hesk     broad greatsword, swept wings, long grip, faceted pommel
  3 Orrel    single-edged falchion widening to a clipped tip, short cross, disc pommel
  4 Corvane  flamberge (wavy edges), parrying lugs, long grip, ball pommel
  5 Liss     fullered arming sword, recurved quillons, scent-stopper pommel
  6 Seventh  the broken blade: snapped a third of the way down, notched cross, cracked ring pommel

Run: blender -b --factory-startup --python tools/blender/build_founder_swords.py -- OUT_DIR
"""
import bpy, bmesh, math, sys, os
from mathutils import Vector, Matrix

OUT = sys.argv[sys.argv.index("--") + 1] if "--" in sys.argv else "."

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def mat(name, col, metal, rough):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*col, 1.0)
    p.inputs["Metallic"].default_value = metal
    p.inputs["Roughness"].default_value = rough
    return m

def blade_mesh(name, length, base_w, profile, thick=0.035, fuller=0.0, single=False, wave=0.0, waves=0, broken=None, tip=0.12):
    """Loft of diamond / lenticular sections along +Y. profile(t) -> half-width multiplier."""
    bm = bmesh.new()
    rings = []
    n = 48
    top = length if broken is None else length * broken
    for i in range(n + 1):
        t = i / n
        y = t * top
        tt = y / length
        hw = base_w * profile(tt)
        if broken is None and tt > 1.0 - tip:
            hw *= max(0.0, (1.0 - tt) / tip) ** 0.85
        if waves:
            hw *= 1.0 + wave * math.sin(tt * math.pi * waves)
        th = thick * (1.0 - 0.55 * tt) * (0.4 if hw < 1e-4 else 1.0)
        f = fuller if tt < 0.72 else 0.0
        # Cross-section: edge, flat (with fuller dip), spine, other flat, other edge.
        left = -hw if not single else -hw * 0.25
        pts = [(left, 0.0), (left * 0.45, th * (1.0 - f)), (0.0, th * (1.0 - f * 1.8)), (hw * 0.45, th * (1.0 - f)), (hw, 0.0),
               (hw * 0.45, -th * (1.0 - f)), (0.0, -th * (1.0 - f * 1.8)), (left * 0.45, -th * (1.0 - f))]
        if single:
            pts[0] = (left, th * 0.9)
            pts[-1] = (left * 0.45, -th)
            pts[1] = (left * 0.45, th)
        ring = [bm.verts.new((x, y, z)) for (x, z) in pts]
        rings.append(ring)
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(len(a)):
            bm.faces.new((a[k], a[(k + 1) % len(a)], b[(k + 1) % len(b)], b[k]))
    bm.faces.new(list(reversed(rings[0])))
    if broken is None:
        tipv = bm.verts.new((0.0, length + 0.005, 0.0))
        last = rings[-1]
        for k in range(len(last)):
            bm.faces.new((last[k], last[(k + 1) % len(last)], tipv))
    else:
        # A jagged break: the cap is pulled into a saw-tooth.
        last = rings[-1]
        c = bm.verts.new((0.0, top - 0.01, 0.0))
        for k, v in enumerate(last):
            v.co.y += (0.035 if k % 2 == 0 else -0.02)
        for k in range(len(last)):
            bm.faces.new((last[k], last[(k + 1) % len(last)], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    return me

def add(bm_parts, ob):
    bm_parts.append(ob)
    return ob

def prim_box(size, loc, rot=(0, 0, 0), bevel=0.006):
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
    o = bpy.context.active_object
    o.scale = size
    bpy.ops.object.transform_apply(scale=True)
    if bevel:
        md = o.modifiers.new("b", "BEVEL"); md.width = bevel; md.segments = 2
    return o

def prim_cyl(r, depth, loc, rot=(0, 0, 0), verts=16, r2=None):
    if r2 is None:
        bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=depth, location=loc, rotation=rot, vertices=verts)
    else:
        bpy.ops.mesh.primitive_cone_add(radius1=r, radius2=r2, depth=depth, location=loc, rotation=rot, vertices=verts)
    return bpy.context.active_object

def prim_sphere(r, loc, scale=(1, 1, 1), seg=16):
    bpy.ops.mesh.primitive_uv_sphere_add(radius=r, location=loc, segments=seg, ring_count=seg // 2)
    o = bpy.context.active_object
    o.scale = scale
    bpy.ops.object.transform_apply(scale=True)
    return o

def prim_torus(r, minor, loc, rot=(0, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=minor, location=loc, rotation=rot, major_segments=28, minor_segments=8)
    return bpy.context.active_object

def curved_bar(pts, r, name="bar"):
    """A tube through pts (for recurved quillons, wings and knuckle loops)."""
    cu = bpy.data.curves.new(name, "CURVE")
    cu.dimensions = "3D"
    sp = cu.splines.new("POLY")
    sp.points.add(len(pts) - 1)
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1.0)
    cu.bevel_depth = r
    cu.bevel_resolution = 3
    cu.use_fill_caps = True
    o = bpy.data.objects.new(name, cu)
    bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.convert(target="MESH")
    return bpy.context.active_object

def grip(parts, length, r=0.022, wraps=9):
    g = prim_cyl(r, length, (0, -length * 0.5 - 0.012, 0), (math.pi / 2, 0, 0), 12)
    parts.append(g)
    for i in range(wraps):
        y = -0.02 - (i + 0.5) * (length - 0.02) / wraps
        parts.append(prim_torus(r * 1.02, r * 0.18, (0, y, 0), (math.pi / 2, 0, 0)))
    return -length - 0.012

def join(objs, name, material):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
        if material is not None:
            o.data.materials.clear()
            o.data.materials.append(material)
    bpy.context.view_layer.objects.active = objs[0]
    for o in objs:
        for md in list(o.modifiers):
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    o = bpy.context.active_object
    o.name = name
    o.data.name = name
    bpy.ops.object.shade_smooth()
    return o

SWORDS = []

def sword(i):
    reset()
    steel = mat("founder_steel", (0.62, 0.66, 0.72), 1.0, 0.32)
    dark = mat("founder_iron", (0.18, 0.19, 0.22), 1.0, 0.5)
    bronze = mat("founder_bronze", (0.55, 0.36, 0.14), 1.0, 0.38)
    gold = mat("founder_gilt", (0.78, 0.6, 0.26), 1.0, 0.3)
    leather = mat("founder_leather", (0.16, 0.08, 0.05), 0.0, 0.75)
    hilt_parts = []
    if i == 0:   # Arden: longsword
        me = blade_mesh("Blade", 1.0, 0.055, lambda t: 1.0 - 0.35 * t, fuller=0.35)
        hilt_parts.append(prim_box((0.36, 0.04, 0.05), (0, -0.01, 0)))
        for s in (-1, 1):
            hilt_parts.append(prim_sphere(0.026, (s * 0.18, -0.01, 0)))
        end = grip(hilt_parts, 0.28)
        hilt_parts.append(prim_cyl(0.05, 0.025, (0, end - 0.02, 0), (0, 0, 0), 20))   # wheel
        hilt_parts[-1].rotation_euler = (0, 0, 0)
        trim = steel
    elif i == 1:  # Tamsin: estoc
        me = blade_mesh("Blade", 1.0, 0.03, lambda t: 1.0 - 0.6 * t, thick=0.03, tip=0.2)
        hilt_parts.append(prim_box((0.26, 0.03, 0.035), (0, -0.01, 0)))
        hilt_parts.append(prim_torus(0.06, 0.009, (0, 0.03, 0), (0, 0, 0)))
        hilt_parts.append(curved_bar([(0.13, -0.01, 0), (0.15, -0.12, 0.0), (0.09, -0.24, 0), (0.03, -0.27, 0)], 0.009, "knuckle"))
        end = grip(hilt_parts, 0.24, 0.019)
        hilt_parts.append(prim_sphere(0.035, (0, end - 0.02, 0), (1, 1.4, 1)))
        trim = gold
    elif i == 2:  # Hesk: greatsword
        me = blade_mesh("Blade", 1.0, 0.085, lambda t: 1.0 - 0.25 * t, thick=0.045, fuller=0.3, tip=0.16)
        for s in (-1, 1):
            hilt_parts.append(curved_bar([(0, -0.01, 0), (s * 0.12, 0.0, 0), (s * 0.22, 0.05, 0), (s * 0.27, 0.12, 0)], 0.022, "wing"))
        hilt_parts.append(prim_box((0.14, 0.06, 0.07), (0, -0.01, 0)))
        end = grip(hilt_parts, 0.42, 0.026, 13)
        bpy.ops.mesh.primitive_ico_sphere_add(radius=0.055, subdivisions=1, location=(0, end - 0.03, 0))
        hilt_parts.append(bpy.context.active_object)
        trim = bronze
    elif i == 3:  # Orrel: falchion
        me = blade_mesh("Blade", 1.0, 0.06, lambda t: 0.85 + 0.55 * math.sin(min(t, 0.9) / 0.9 * math.pi * 0.5), thick=0.04, single=True, tip=0.1)
        hilt_parts.append(prim_box((0.24, 0.035, 0.05), (0, -0.01, 0)))
        end = grip(hilt_parts, 0.22)
        hilt_parts.append(prim_cyl(0.045, 0.03, (0, end - 0.015, 0), (math.pi / 2, 0, 0), 20))
        trim = dark
    elif i == 4:  # Corvane: flamberge
        me = blade_mesh("Blade", 1.0, 0.06, lambda t: 1.0 - 0.3 * t, thick=0.04, wave=0.22, waves=9, tip=0.14)
        hilt_parts.append(prim_box((0.42, 0.035, 0.045), (0, -0.01, 0)))
        for s in (-1, 1):
            hilt_parts.append(prim_box((0.05, 0.05, 0.035), (s * 0.06, 0.1, 0), (0, 0, s * 0.5)))   # parrying lugs
        end = grip(hilt_parts, 0.38, 0.024, 12)
        hilt_parts.append(prim_sphere(0.045, (0, end - 0.03, 0)))
        trim = steel
    elif i == 5:  # Liss: arming sword, recurved quillons
        me = blade_mesh("Blade", 1.0, 0.05, lambda t: 1.0 - 0.4 * t, fuller=0.45)
        hilt_parts.append(curved_bar([(-0.2, 0.06, 0), (-0.17, -0.0, 0), (-0.08, -0.02, 0), (0.08, -0.02, 0), (0.17, -0.0, 0), (0.2, 0.06, 0)], 0.016, "quillons"))
        end = grip(hilt_parts, 0.25)
        hilt_parts.append(prim_cyl(0.03, 0.08, (0, end - 0.04, 0), (math.pi / 2, 0, 0), 10, 0.045))
        trim = gold
    else:         # The Seventh: broken
        me = blade_mesh("Blade", 1.0, 0.055, lambda t: 1.0 - 0.35 * t, fuller=0.35, broken=0.38)
        hilt_parts.append(prim_box((0.34, 0.04, 0.05), (0, -0.01, 0)))
        hilt_parts.append(prim_box((0.04, 0.05, 0.06), (0.09, -0.01, 0), (0, 0, 0.4)))   # the notch
        end = grip(hilt_parts, 0.27)
        hilt_parts.append(prim_torus(0.045, 0.012, (0, end - 0.04, 0), (0, 0, 0)))
        trim = dark
    blade = bpy.data.objects.new("Blade", me)
    bpy.context.collection.objects.link(blade)
    blade.data.materials.append(steel)
    bpy.context.view_layer.objects.active = blade
    blade.select_set(True)
    bpy.ops.object.shade_smooth()
    # Grip pieces in leather, guard and pommel in the founder's metal.
    for o in hilt_parts:
        o.data.materials.clear()
        is_wrap = o.type == "MESH" and abs(o.location.y) > 0.03 and o.dimensions.x < 0.06 and o.dimensions.z < 0.06 and "Torus" in o.name
        o.data.materials.append(leather if is_wrap else trim)
    bpy.ops.object.select_all(action="DESELECT")
    for o in hilt_parts:
        o.select_set(True)
        for md in list(o.modifiers):
            bpy.context.view_layer.objects.active = o
            bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.context.view_layer.objects.active = hilt_parts[0]
    for o in hilt_parts:
        o.select_set(True)
    bpy.ops.object.join()
    h = bpy.context.active_object
    h.name = "Hilt"
    h.data.name = "Hilt"
    bpy.ops.object.shade_smooth()
    path = os.path.join(OUT, "founder_sword_%d.glb" % i)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_apply=True, use_selection=False)
    print("FOUNDER_SWORD", i, path)

for i in range(7):
    sword(i)
