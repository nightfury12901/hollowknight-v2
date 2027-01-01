"""The big sculptures that come as a stack of slabs (VOID NEMESIS, AUREVORN by "6", CC BY 4.0), made ready for refit.py: one skin again,
thinned, the sword cut out of the fist, and leg, cloth, wing and halo parted so that none drags another along.
  blender -b --factory-startup --python slabs.py -- void|aurevorn      reads unpacked/<name>, writes unpacked/<name>_ready/scene.glb"""
import bpy, bmesh, sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from refit import SRC, take, setco, only
import recipes
N = sys.argv[-1]; src, part_of, body_tris = {"void": ("void_nemesis", recipes.VOI, 78000), "aurevorn": ("aurevorn", recipes.AUR, 84000)}[N]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{src}/scene.gltf"); ms = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]
only(*ms); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5); b.to_mesh(o.data); b.free(); print("SL verts", len(o.data.vertices), "faces", len(o.data.polygons), flush=True)
def faces_v(me): a = np.empty(len(me.loops), np.int64); me.loops.foreach_get("vertex_index", a); return a.reshape(-1, 3)
def cut(ob, kill):
    b = bmesh.new(); b.from_mesh(ob.data); b.faces.ensure_lookup_table(); bmesh.ops.delete(b, geom=[b.faces[i] for i in np.nonzero(kill)[0]], context="FACES"); bmesh.ops.delete(b, geom=[v for v in b.verts if not v.link_faces], context="VERTS"); b.to_mesh(ob.data); b.free()
def crumbs(ob, least):
    b = bmesh.new(); b.from_mesh(ob.data); seen = set(); lone = []; n = 0
    for v in b.verts:
        if v in seen: continue
        st = [v]; seen.add(v); isl = []
        while st:
            c = st.pop(); isl.append(c)
            for e in c.link_edges:
                w = e.other_vert(c)
                if w not in seen: seen.add(w); st.append(w)
        if len(isl) < least: lone += isl; n += 1
        else: print("SL   piece", ob.name, len(isl), np.mean([v.co[:] for v in isl], 0).round(2))
    bmesh.ops.delete(b, geom=lone, context="VERTS"); b.to_mesh(ob.data); b.free(); print("SL", ob.name, "crumbs", n)
def thin(ob, tris, hold=True):
    n = len(ob.data.polygons)
    if n > tris:
        # points on a seam of the picture stay, or the picture tears across it
        L = np.empty(len(ob.data.loops), np.int64); ob.data.loops.foreach_get("vertex_index", L); u = np.empty(len(L) * 2, np.float32); ob.data.uv_layers[0].uv.foreach_get("vector", u); u = u.reshape(-1, 2); a = np.full((len(ob.data.vertices), 2), 9., np.float32); c = -a; np.minimum.at(a, L, u); np.maximum.at(c, L, u)
        seam = (c - a).max(1) > 1e-4; g = ob.vertex_groups.new(name="free"); g.add(np.nonzero(~seam)[0].tolist(), 1., "REPLACE"); print("SL   seam points", int(seam.sum()), "of", len(seam)); only(ob); m = ob.modifiers.new("d", "DECIMATE"); m.ratio = tris / n; m.vertex_group = "free" if hold else ""; m.vertex_group_factor = 1.; bpy.ops.object.modifier_apply(modifier="d"); ob.vertex_groups.clear()
    print("SL", ob.name, n, "->", len(ob.data.polygons), flush=True)
o.name = "body"; parts = [o]
if N == "void":
    CX, CZ = -.512, .20; P = take(o); g = (np.abs(P[:, 0] - CX) < .02) & (P[:, 2] > .24) & (P[:, 2] < .32); CY = float(np.median(P[g, 1])); CX = float(np.median(P[g, 0])); x, y, z = P[:, 0], P[:, 1], P[:, 2]; print("SL grip at", round(CX, 3), round(CY, 3))
    W = (np.abs(y - CY) < .09) & ((x < -.40) & (z < -.60) | (x < -.365) & (z < .105) & (z >= -.60) | (x < -.355) & (z >= .04) & (z < .165) & (x > -.415) & (z > .105) | (x < -.578) & (z < .24) | (np.abs(x - CX) < .10) & (z < .118) | (np.abs(x - CX) < .06) & (z > .208)); F = faces_v(o.data); K = W[F].all(1)
    q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q); q.name = "weapon"; cut(q, ~K); cut(o, K); crumbs(q, 1000); crumbs(o, 400); parts.append(q)
    A = take(q); setco(q, np.stack([A[:, 0] - CX, -(A[:, 1] - CY), CZ - A[:, 2]], 1)); L = take(q); print("SL sword", L.min(0).round(3), L.max(0).round(3)); thin(q, 9000); L = take(q)
    near = int(np.argmin(np.abs(L[:, 2] + .06) + np.abs(np.hypot(L[:, 0], L[:, 1]) - .015))); lp = next(l.index for l in q.data.loops if l.vertex_index == near); u = q.data.uv_layers[0].data[lp].uv[:]
    n = 12; hs = np.linspace(-.05, .13, 10); r = lambda i: .0165 * (1.1 if i % 2 else 1); V = [(r(i) * math.cos(a), r(i) * math.sin(a), h) for i, h in enumerate(hs) for a in np.linspace(0, 2 * math.pi, n, endpoint=False)]      # the piece inside the fist
    G = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(hs) - 1) for j in range(n)]; me = bpy.data.meshes.new("grip"); me.from_pydata(V, [], G); ul = me.uv_layers.new(name=q.data.uv_layers[0].name)
    for l in me.loops: ul.data[l.index].uv = (u[0] + .002 * math.cos(l.index), u[1] + .002 * math.sin(l.index))
    me.materials.append(q.data.materials[0]); gr = bpy.data.objects.new("grip", me); bpy.context.collection.objects.link(gr); only(q, gr); bpy.ops.object.join()
C = part_of(take(o)); print("SL parts", {int(k): int((C == k).sum()) for k in np.unique(C)}); F = C[faces_v(o.data)]; hi = F.max(1); lo = np.where(F == 0, 99, F).min(1)
kill = (hi != lo) & (hi > 0) & (lo < 99) | (hi == 5) & (F.min(1) != 5) | (hi > 5) & (F.min(1) != hi) & (take(o)[faces_v(o.data)][:, :, 2].max(1) < .30); print("SL parted", int(kill.sum())); cut(o, kill); crumbs(o, 600 if N == "aurevorn" else 150)
if N == "void":      # the great disc: squared to his back, for in the sculpture he stands half turned away from it
    C = part_of(take(o)); K = (C[faces_v(o.data)] == 5).all(1); q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q); q.name = "disc"; cut(q, ~K); cut(o, K); crumbs(q, 500); P = take(q); c = (P.min(0) + P.max(0)) / 2; n = np.linalg.svd((P - P.mean(0))[::9], full_matrices=False)[2][2]; n = n if n[1] > 0 else -n; print("SL disc faces", n.round(3), "about", c.round(3))
    v = np.array([0, 1., 0]); a = np.cross(n, v); k = np.array([[0, -a[2], a[1]], [a[2], 0, -a[0]], [-a[1], a[0], 0]]); R = np.eye(3) + k + k @ k / (1 + n @ v); setco(q, (P - c) @ R.T + np.array([-.02, .24, .43])); thin(q, 26000); body_tris -= 26000; thin(o, body_tris, False); only(o, q); bpy.ops.object.join()
else: thin(o, body_tris)
for q in parts:
    for p in q.data.polygons: p.use_smooth = True
os.makedirs(f"{SRC}/{N}_ready", exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{SRC}/{N}_ready/scene.glb", export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO"); print("SL DONE")
