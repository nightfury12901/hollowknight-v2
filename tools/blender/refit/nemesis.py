"""DRAGON NEMESIS // The Infernal Wyrm by "6" (CC BY 4.0), made ready for refit.py: the greatsword cut out of his fist and stood on
its own axis (point up +z, the grip at the origin, the guard along x), its lost piece of grip made again.
  blender -b --factory-startup --python nemesis.py       reads unpacked/dragon_nemesis, writes unpacked/nemesis_ready/scene.glb"""
import bpy, bmesh, sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from refit import SRC, take, setco, only
from recipes import NEM
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/dragon_nemesis/scene.gltf"); ms = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]
only(*ms); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); o = ms[0]; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5); b.to_mesh(o.data); b.free()
P = take(o); x, y, z = P[:, 0] + .392, P[:, 1] + .098, P[:, 2]
half = np.interp(z, [-.96, -.90, -.71, -.68, -.05, 0, .10, .22, .26, .29, .31, .47, .49, .52, .63, .64, .80, .82, .96], [.05, .09, .14, .12, .12, .15, .13, .17, .17, .15, .27, .27, .08, .0, .0, .045, .045, .08, .05])
deep = np.interp(z, [-.96, .2, .3, .47, .49, .64, .80, .96], [.035, .04, .05, .055, .05, .04, .04, .06])
W = (np.abs(x) < half) & (np.abs(y) < deep) | (np.abs(x) < .06) & (z < .43) & (np.abs(y) < .13) | (np.abs(x) < .20) & (z > .10) & (z < .30) & (np.abs(y) < .06) | (np.abs(x) < .1) & (z > .66) | (np.abs(x) < .29) & (np.abs(y) < .085) & (z > .30) & (z < .475); print("NE verts", len(P), "sword", W.sum())
F = np.array([W[list(p.vertices)].mean() > .5 or max(z[v] for v in p.vertices) > .66 and W[list(p.vertices)].any() for p in o.data.polygons])
def part(keep, name):
    q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q); q.name = name; b = bmesh.new(); b.from_mesh(q.data); b.faces.ensure_lookup_table(); bmesh.ops.delete(b, geom=[f for f in b.faces if not keep[f.index]], context="FACES")
    b.verts.ensure_lookup_table(); seen = set(); lone = []      # crumbs that belong to the other half
    for v in b.verts:
        if v in seen: continue
        st = [v]; seen.add(v); isl = []
        while st:
            c = st.pop(); isl.append(c)
            for e in c.link_edges:
                n = e.other_vert(c)
                if n not in seen: seen.add(n); st.append(n)
        c0 = np.mean([np.array(v.co) for v in isl], 0); print("NE  piece", name, len(isl), c0.round(2)) if len(isl) > 8 else None
        if len(isl) < (150 if name == "body" else 40): lone += isl
    print("NE", name, "crumbs", len(lone)); bmesh.ops.delete(b, geom=lone, context="VERTS"); bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary], sides=40 if name == "body" else 24); b.to_mesh(q.data); b.free(); return q
body, arm = part(~F, "body"), part(F, "weapon"); bpy.data.objects.remove(o)
A = take(arm); L = np.stack([A[:, 0] + .392, -(A[:, 1] + .098), .575 - A[:, 2]], 1); setco(arm, L); print("NE sword", L.min(0).round(3), L.max(0).round(3))
# the half that ran into his arm is broken: the outer half, whole, is turned over for it
b = bmesh.new(); b.from_mesh(arm.data); bmesh.ops.bisect_plane(b, geom=b.verts[:] + b.edges[:] + b.faces[:], dist=1e-5, plane_co=(0, 0, 0), plane_no=(1, 0, 0), clear_outer=True)
d = bmesh.ops.duplicate(b, geom=b.verts[:] + b.edges[:] + b.faces[:]); vs = [e for e in d["geom"] if isinstance(e, bmesh.types.BMVert)]
for v in vs: v.co.x *= -1
bmesh.ops.reverse_faces(b, faces=[e for e in d["geom"] if isinstance(e, bmesh.types.BMFace)]); bmesh.ops.remove_doubles(b, verts=b.verts, dist=2e-4); b.to_mesh(arm.data); b.free(); L = take(arm); print("NE whole sword", L.min(0).round(3), L.max(0).round(3), len(arm.data.polygons))
# the piece of grip that was inside the fist
near = int(np.argmin(np.abs(L[:, 2] + .10) + np.abs(np.hypot(L[:, 0], L[:, 1]) - .02))); lp = next(l.index for l in arm.data.loops if l.vertex_index == near); u = arm.data.uv_layers[0].data[lp].uv; u = (u[0], u[1])
n = 12; hs = np.linspace(-.09, .14, 12); V = [(.0175 * (1.12 if i % 2 else 1) * math.cos(a), .0175 * (1.12 if i % 2 else 1) * math.sin(a), h) for i, h in enumerate(hs) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]
G = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(hs) - 1) for j in range(n)]
me = bpy.data.meshes.new("grip"); me.from_pydata(V, [], G); ul = me.uv_layers.new(name=arm.data.uv_layers[0].name); [setattr(ul.data[l.index], "uv", (u[0] + .003 * math.cos(l.index), u[1] + .003 * math.sin(l.index))) for l in me.loops]; me.materials.append(arm.data.materials[0]); g = bpy.data.objects.new("grip", me); bpy.context.collection.objects.link(g); only(arm, g); bpy.ops.object.join()
# leg, cape and front cloth are one skin in the file: parted, so that none drags another along
Q = take(body); C = NEM(Q); b = bmesh.new(); b.from_mesh(body.data); b.verts.ensure_lookup_table(); far = [f for f in b.faces if len({int(C[v.index]) for v in f.verts} - {0}) > 1]; print("NE parted", len(far)); bmesh.ops.delete(b, geom=far, context="FACES"); bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context="VERTS")
seen = set(); lone = []
for v in b.verts:
    if v in seen: continue
    st = [v]; seen.add(v); isl = []
    while st:
        c = st.pop(); isl.append(c)
        for e in c.link_edges:
            n = e.other_vert(c)
            if n not in seen: seen.add(n); st.append(n)
    if len(isl) < 30: lone += isl
bmesh.ops.delete(b, geom=lone, context="VERTS"); b.to_mesh(body.data); b.free()
for q in (body, arm):
    for p in q.data.polygons: p.use_smooth = True
print("NE tris body", len(body.data.polygons), "sword", len(arm.data.polygons)); os.makedirs(f"{SRC}/nemesis_ready", exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{SRC}/nemesis_ready/scene.glb", export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO"); print("NE DONE")
