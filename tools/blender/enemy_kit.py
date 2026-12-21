"""Modelling, rigging and clip helpers for the combat roster (tools/blender/build_combat_roster.py).

Unlike the older rigid-part characters, bodies here are organic: skin-modifier anatomy graphs,
subdivided and displaced (bark ridges, stone fractures, frost crust), with armour built as bevelled
shells and plates, tapered swept tubes for limbs/claws/roots/branches, extruded blade profiles and
cloth panels with folds and ragged hems. Organic parts get blended weights between neighbouring
bones (they bend); hard parts (plates, stone, weapons) are rigid to one bone (they do not).

Convention: the model faces Blender +Y (glTF/Godot -Z). +X is the creature's own right ('.R'),
-X its left ('.L').
Bone rolls are set so that +rx swings a bone's tail toward 'forward' (+Y) for vertical bones and
toward 'up' (+Z) for horizontal ones; rz swings it sideways.
"""
import math
import random

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

FPS = 24


def reset():
    _MATS.clear()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scn = bpy.context.scene
    scn.render.fps = FPS
    scn.frame_start = 1
    scn.frame_end = 48


def hexc(h):
    h = h.lstrip("#")
    srgb = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple((c / 12.92) if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4 for c in srgb)


_MATS = {}


def mat(name, color, rough=0.8, metal=0.0, emit=None, strength=0.0, alpha=1.0):
    if name in _MATS:
        return _MATS[name]
    m = bpy.data.materials.new(name)
    if hasattr(m, "use_nodes") and not m.use_nodes:
        m.use_nodes = True
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*hexc(color), 1.0)
    b.inputs["Roughness"].default_value = rough
    b.inputs["Metallic"].default_value = metal
    if emit:
        b.inputs["Emission Color"].default_value = (*hexc(emit), 1.0)
        b.inputs["Emission Strength"].default_value = strength
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        if hasattr(m, "surface_render_method"):
            m.surface_render_method = "BLENDED"
    _MATS[name] = m
    return m


# ------------------------------------------------------------------------------------------------
# Part accumulation
# ------------------------------------------------------------------------------------------------
class Part:
    def __init__(self, bm, material, bone=None, smooth=True, allowed=None):
        self.bm = bm
        self.mat = material
        self.bone = bone          # rigid to this bone, or None = blended weights
        self.smooth = smooth
        self.allowed = allowed    # blended weights only from these bones (cloth follows the body, not the arms)


class Model:
    def __init__(self, name, seed=1):
        self.name = name
        self.parts = []
        self.bones = {}
        self.order = []
        self.rng = random.Random(seed)

    # -- skeleton ---------------------------------------------------------------------------
    def bone(self, name, head, tail, parent=None, deform=True):
        self.bones[name] = (Vector(head), Vector(tail), parent, deform)
        self.order.append(name)

    # -- generic -----------------------------------------------------------------------------
    def add(self, bm, material, bone=None, smooth=True, allowed=None):
        self.parts.append(Part(bm, material, bone, smooth, allowed))
        return bm

    def _obj_from_bm(self, bm):
        me = bpy.data.meshes.new("tmp")
        bm.to_mesh(me)
        ob = bpy.data.objects.new("tmp", me)
        bpy.context.scene.collection.objects.link(ob)
        return ob

    def _bm_from_eval(self, ob):
        dg = bpy.context.evaluated_depsgraph_get()
        ev = ob.evaluated_get(dg)
        me = ev.to_mesh()
        out = bmesh.new()
        out.from_mesh(me)
        ev.to_mesh_clear()
        me_data = ob.data
        bpy.data.objects.remove(ob)
        bpy.data.meshes.remove(me_data)
        return out

    # -- organic anatomy: skin modifier over a vertex/edge graph -----------------------------
    def skin(self, verts, edges, radii, material, subd=2, displace=None, bone=None):
        """verts: list of (x,y,z); radii: list of r or (rx, ry); displace: (kind, size, strength)."""
        me = bpy.data.meshes.new("skin")
        me.from_pydata([tuple(v) for v in verts], edges, [])
        ob = bpy.data.objects.new("skin", me)
        bpy.context.scene.collection.objects.link(ob)
        sk = ob.modifiers.new("Skin", "SKIN")
        sk.branch_smoothing = 0.6
        sk.use_smooth_shade = True
        for i, r in enumerate(radii):
            sv = me.skin_vertices[0].data[i]
            sv.radius = (r, r) if not isinstance(r, (tuple, list)) else tuple(r)
        # one root per connected component
        seen = set()
        adj = {i: [] for i in range(len(verts))}
        for a, b in edges:
            adj[a].append(b)
            adj[b].append(a)
        for i in range(len(verts)):
            if i in seen:
                continue
            me.skin_vertices[0].data[i].use_root = True
            stack = [i]
            while stack:
                k = stack.pop()
                if k in seen:
                    continue
                seen.add(k)
                stack.extend(adj[k])
        ss = ob.modifiers.new("Sub", "SUBSURF")
        ss.levels = subd
        ss.render_levels = subd
        if displace:
            self._displace(ob, *displace)
        bm = self._bm_from_eval(ob)
        return self.add(bm, material, bone)

    def _displace(self, ob, kind, size, strength):
        tex = bpy.data.textures.new("d_" + kind, type=kind)
        if kind == "VORONOI":
            tex.noise_scale = size
            tex.distance_metric = "DISTANCE"
        elif kind == "CLOUDS":
            tex.noise_scale = size
            tex.noise_depth = 3
        elif kind == "STUCCI":
            tex.noise_scale = size
        elif kind == "MUSGRAVE":
            pass
        d = ob.modifiers.new("Disp", "DISPLACE")
        d.texture = tex
        d.texture_coords = "LOCAL"
        d.strength = strength
        d.mid_level = 0.5

    def displace_part(self, bm, kind, size, strength, subd=0):
        """Displace an existing bmesh (in place by replacing the last part's bm)."""
        ob = self._obj_from_bm(bm)
        if subd:
            s = ob.modifiers.new("Sub", "SUBSURF")
            s.levels = subd
        self._displace(ob, kind, size, strength)
        return self._bm_from_eval(ob)

    # -- swept tube (limbs, claws, roots, branches, bow, staff) -------------------------------
    def tube(self, pts, radii, material, sides=8, bone=None, cap=True, jitter=0.0, scale_xy=(1.0, 1.0)):
        bm = bmesh.new()
        pts = [Vector(p) for p in pts]
        rings = []
        prev_n = None
        for i, p in enumerate(pts):
            if i == 0:
                t = (pts[1] - pts[0]).normalized()
            elif i == len(pts) - 1:
                t = (pts[-1] - pts[-2]).normalized()
            else:
                t = ((pts[i + 1] - pts[i]).normalized() + (pts[i] - pts[i - 1]).normalized()).normalized()
            if prev_n is None:
                ref = Vector((0, 0, 1)) if abs(t.z) < 0.9 else Vector((0, 1, 0))
                n = t.cross(ref).normalized()
            else:
                n = (prev_n - t * prev_n.dot(t)).normalized()
            prev_n = n
            b = t.cross(n).normalized()
            r = radii[i] if isinstance(radii, (list, tuple)) else radii
            ring = []
            for k in range(sides):
                a = 2 * math.pi * k / sides
                rr = r * (1.0 + (self.rng.uniform(-jitter, jitter) if jitter else 0.0))
                off = n * math.cos(a) * rr * scale_xy[0] + b * math.sin(a) * rr * scale_xy[1]
                ring.append(bm.verts.new(p + off))
            rings.append(ring)
        for i in range(len(rings) - 1):
            for k in range(sides):
                a, b2 = rings[i][k], rings[i][(k + 1) % sides]
                c, d = rings[i + 1][(k + 1) % sides], rings[i + 1][k]
                bm.faces.new([a, b2, c, d])
        if cap:
            r0 = radii[0] if isinstance(radii, (list, tuple)) else radii
            r1 = radii[-1] if isinstance(radii, (list, tuple)) else radii
            if r0 > 0.0005:
                bm.faces.new(list(reversed(rings[0])))
            if r1 > 0.0005:
                bm.faces.new(rings[-1])
        for f in bm.faces:
            f.smooth = True
        return self.add(bm, material, bone)

    # -- bevelled primitives ------------------------------------------------------------------
    def box(self, size, loc, material, bone=None, rot=(0, 0, 0), bevel=0.02, smooth=False):
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1.0)
        bmesh.ops.scale(bm, vec=Vector(size), verts=bm.verts)
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.6)
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = smooth
        return self.add(bm, material, bone)

    def cyl(self, r1, r2, depth, loc, material, bone=None, rot=(0, 0, 0), segs=12, bevel=0.0, scale=(1, 1, 1), smooth=True):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth)
        bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
        if bevel > 0:
            caps = [e for e in bm.edges if abs(e.verts[0].co.z - e.verts[1].co.z) < 1e-5]
            bmesh.ops.bevel(bm, geom=caps, offset=bevel, segments=2, affect="EDGES", profile=0.6)
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = smooth
        return self.add(bm, material, bone)

    def ball(self, r, loc, material, bone=None, scale=(1, 1, 1), segs=16, rings=10, rot=(0, 0, 0)):
        bm = bmesh.new()
        bmesh.ops.create_uvsphere(bm, u_segments=segs, v_segments=rings, radius=r)
        bmesh.ops.scale(bm, vec=Vector(scale), verts=bm.verts)
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = True
        return self.add(bm, material, bone)

    def shell(self, radii, loc, material, bone=None, lat=(-90, 90), lon=(0, 360), thick=0.015, rot=(0, 0, 0), segs=20, rings=12, edge_roll=0.0):
        """A plate: part of an ellipsoid surface between latitudes/longitudes (degrees), solidified.
        lon 0 = +Y (front). edge_roll thickens the rim into a rolled edge."""
        bm = bmesh.new()
        lat0, lat1 = math.radians(lat[0]), math.radians(lat[1])
        lon0, lon1 = math.radians(lon[0]), math.radians(lon[1])
        grid = []
        for i in range(rings + 1):
            la = lat0 + (lat1 - lat0) * i / rings
            row = []
            for j in range(segs + 1):
                lo = lon0 + (lon1 - lon0) * j / segs
                x = math.cos(la) * math.sin(lo) * radii[0]
                y = math.cos(la) * math.cos(lo) * radii[1]
                z = math.sin(la) * radii[2]
                row.append(bm.verts.new((x, y, z)))
            grid.append(row)
        for i in range(rings):
            for j in range(segs):
                bm.faces.new([grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]])
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
        bm.normal_update()
        res = bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thick)
        if edge_roll > 0:
            boundary = [e for e in bm.edges if len(e.link_faces) == 2 and any(len(f.verts) == 4 for f in e.link_faces)]
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = True
        return self.add(bm, material, bone)

    def blade(self, length, width, thick, loc, material, bone=None, rot=(0, 0, 0), fuller=True, tip=0.18, curve=0.0, edge_mat=None):
        """A blade along +Z from loc: diamond section, tapering to a point over the last `tip`."""
        bm = bmesh.new()
        n = 10
        rings = []
        for i in range(n + 1):
            z = length * i / n
            k = 1.0 if z < length * (1.0 - tip) else max(0.0, (length - z) / (length * tip))
            w = width * (1.0 - 0.15 * i / n) * (k ** 0.8)
            t = thick * (0.6 + 0.4 * k)
            off = curve * (z / length) ** 2
            sect = [(w, 0), (0, t), (-w, 0), (0, -t)] if not fuller else [(w, 0), (w * 0.35, t * 0.55), (0, t * 0.35), (-w * 0.35, t * 0.55), (-w, 0), (-w * 0.35, -t * 0.55), (0, -t * 0.35), (w * 0.35, -t * 0.55)]
            rings.append([bm.verts.new((x + off, y, z)) for x, y in sect])
        s = len(rings[0])
        for i in range(n):
            for k in range(s):
                bm.faces.new([rings[i][k], rings[i][(k + 1) % s], rings[i + 1][(k + 1) % s], rings[i + 1][k]])
        bm.faces.new(list(reversed(rings[0])))
        bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = False
        return self.add(bm, material, bone)

    def profile(self, outline, depth, loc, material, bone=None, rot=(0, 0, 0), bevel=0.01):
        """Extrude a closed XZ outline along Y by `depth` (shields, slabs, masks)."""
        bm = bmesh.new()
        front = [bm.verts.new((x, -depth / 2, z)) for x, z in outline]
        back = [bm.verts.new((x, depth / 2, z)) for x, z in outline]
        n = len(outline)
        bm.faces.new(front)
        bm.faces.new(list(reversed(back)))
        for i in range(n):
            bm.faces.new([front[i], back[i], back[(i + 1) % n], front[(i + 1) % n]])
        bm.normal_update()
        if bevel > 0:
            bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel, segments=2, affect="EDGES", profile=0.6, clamp_overlap=True)
        m = Matrix.Translation(Vector(loc)) @ Euler([math.radians(a) for a in rot]).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = False
        return self.add(bm, material, bone)

    def cloth(self, top_c, top_w, bot_w, length, material, bone=None, bend=0.25, nx=10, ny=12, folds=4, fold_amp=0.025, ragged=0.25, facing=0.0, lean=0.0, thick=0.008, flare=0.0, seed=None,
              allowed=("hips", "spine", "chest", "thigh.L", "thigh.R", "shin.L", "shin.R")):
        """A hanging cloth panel: top edge centred at top_c, curved round the body (bend = sagitta),
        deep vertical folds toward the hem and a torn hem. facing rotates it about Z (degrees)."""
        rng = random.Random(seed if seed is not None else self.rng.random())
        bm = bmesh.new()
        grid = []
        hem = [rng.uniform(0.0, ragged) for _ in range(nx + 1)]
        for j in range(ny + 1):
            v = j / ny
            row = []
            for i in range(nx + 1):
                u = i / nx - 0.5
                w = top_w + (bot_w - top_w) * v
                x = u * w
                y = -bend * (1.0 - (2 * u) ** 2) - flare * v * v + lean * v * length
                y += math.sin(u * math.pi * folds * 2 + rng.uniform(0, 0.4)) * fold_amp * (0.3 + v)
                z = -v * length * (1.0 - hem[i] * (v ** 3))
                row.append(bm.verts.new((x, y, z)))
            grid.append(row)
        for j in range(ny):
            for i in range(nx):
                bm.faces.new([grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j + 1][i]])
        bm.normal_update()
        bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=thick)
        m = Matrix.Translation(Vector(top_c)) @ Euler((0, 0, math.radians(facing))).to_matrix().to_4x4()
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        for f in bm.faces:
            f.smooth = True
        return self.add(bm, material, bone, True, [a for a in allowed if a in self.bones] if allowed else None)

    # -- build --------------------------------------------------------------------------------
    def build(self, out_path, clips, extra_objs=None):
        arm = self._armature()
        bm = bmesh.new()
        mats = []
        vbone = []    # per vertex: bone name or None
        vallow = []   # per vertex: allowed bone list or None
        for part in self.parts:
            if part.mat not in mats:
                mats.append(part.mat)
            mi = mats.index(part.mat)
            remap = {}
            for v in part.bm.verts:
                nv = bm.verts.new(v.co)
                remap[v] = nv
                vbone.append(part.bone)
                vallow.append(part.allowed)
            for f in part.bm.faces:
                try:
                    nf = bm.faces.new([remap[v] for v in f.verts])
                except ValueError:
                    continue
                nf.material_index = mi
                nf.smooth = f.smooth
            part.bm.free()
        me = bpy.data.meshes.new(self.name)
        bm.to_mesh(me)
        bm.free()
        for m in mats:
            me.materials.append(m)
        ob = bpy.data.objects.new(self.name, me)
        bpy.context.scene.collection.objects.link(ob)
        self._weights(ob, vbone, vallow)
        ob.parent = arm
        mod = ob.modifiers.new("Armature", "ARMATURE")
        mod.object = arm
        self._uv(ob)
        tris = sum(len(p.vertices) - 2 for p in me.polygons)
        for name, length, keys, loop in clips:
            clip(arm, name, length, keys, loop)
        export(out_path, [arm, ob] + (extra_objs or []))
        print("ROSTER", self.name, "tris", tris, "verts", len(me.vertices))
        return tris

    def _armature(self):
        a = bpy.data.armatures.new(self.name + "_Rig")
        ob = bpy.data.objects.new(self.name + "_Rig", a)
        bpy.context.scene.collection.objects.link(ob)
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        bpy.ops.object.mode_set(mode="EDIT")
        made = {}
        for name in self.order:
            head, tail, parent, deform = self.bones[name]
            eb = a.edit_bones.new(name)
            eb.head = head
            eb.tail = tail
            eb.use_deform = deform
            d = (tail - head).normalized()
            # Roll: local Z toward forward (+Y) for vertical-ish bones, toward up for horizontal.
            eb.align_roll(Vector((0, 1, 0)) if abs(d.z) > 0.7 else Vector((0, 0, 1)))
            made[name] = eb
        for name in self.order:
            parent = self.bones[name][2]
            if parent:
                made[name].parent = made[parent]
                made[name].use_connect = False
        bpy.ops.object.mode_set(mode="OBJECT")
        for pb in ob.pose.bones:
            pb.rotation_mode = "XYZ"
        return ob

    def _weights(self, ob, vbone, vallow):
        segs = {n: (b[0], b[1]) for n, b in self.bones.items() if b[3]}
        groups = {n: ob.vertex_groups.new(name=n) for n in segs}
        for i, v in enumerate(ob.data.vertices):
            if vbone[i] is not None:
                groups[vbone[i]].add([i], 1.0, "REPLACE")
                continue
            co = v.co
            cands = []
            for n, (h, t) in segs.items():
                if vallow[i] is not None and n not in vallow[i]:
                    continue
                if n.endswith(".L") and co.x < -0.05:
                    continue
                if n.endswith(".R") and co.x > 0.05:
                    continue
                ab = t - h
                k = max(0.0, min(1.0, (co - h).dot(ab) / max(ab.length_squared, 1e-8)))
                dist = (co - (h + ab * k)).length
                cands.append((dist, n))
            cands.sort()
            top = cands[:3]
            ws = [1.0 / (d + 0.03) ** 4 for d, _ in top]
            s = sum(ws)
            for (d, n), w in zip(top, ws):
                if w / s > 0.04:
                    groups[n].add([i], w / s, "REPLACE")

    def _uv(self, ob):
        bpy.ops.object.select_all(action="DESELECT")
        bpy.context.view_layer.objects.active = ob
        ob.select_set(True)
        if not ob.data.uv_layers:
            ob.data.uv_layers.new(name="UVMap")
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        try:
            bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.01)
        except Exception as e:  # noqa: BLE001
            print("UV_WARN", e)
        bpy.ops.object.mode_set(mode="OBJECT")


# ------------------------------------------------------------------------------------------------
# Clips
# ------------------------------------------------------------------------------------------------
def _fcurves(act):
    if hasattr(act, "layers") and len(act.layers) > 0:
        out = []
        for layer in act.layers:
            for strip in layer.strips:
                for bag in strip.channelbags:
                    out.extend(bag.fcurves)
        return out
    return list(act.fcurves)


def clip(arm_obj, name, length, keys, loop=True):
    """keys: {frame: {bone: (rx, ry, rz) | {"rot": (..), "loc": (..)}}}. Every bone used anywhere in
    the clip is keyed at every key frame (unnamed = rest), so poses never leak between clips."""
    if arm_obj.animation_data is None:
        arm_obj.animation_data_create()
    act = bpy.data.actions.new(name)
    arm_obj.animation_data.action = act
    used = set()
    for pose in keys.values():
        used.update(pose.keys())
    for frame in sorted(keys):
        for b in used:
            pb = arm_obj.pose.bones[b]
            spec = keys[frame].get(b, (0, 0, 0))
            rot, loc = (0, 0, 0), (0, 0, 0)
            if isinstance(spec, dict):
                rot = spec.get("rot", (0, 0, 0))
                loc = spec.get("loc", (0, 0, 0))
            else:
                rot = spec
            pb.rotation_euler = Euler([math.radians(a) for a in rot])
            pb.location = Vector(loc)
            pb.keyframe_insert("rotation_euler", frame=frame)
            pb.keyframe_insert("location", frame=frame)
    if loop:
        for fc in _fcurves(act):
            fc.modifiers.new("CYCLES")
    track = arm_obj.animation_data.nla_tracks.new()
    track.name = name
    strip = track.strips.new(name, int(min(keys)), act)
    strip.name = name
    arm_obj.animation_data.action = None
    act.use_fake_user = True


def export(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.gltf(
        filepath=path, export_format="GLB", use_selection=True, export_animations=True,
        export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_frame_step=1,
        export_skins=True, export_apply=False, export_yup=True, export_materials="EXPORT")
