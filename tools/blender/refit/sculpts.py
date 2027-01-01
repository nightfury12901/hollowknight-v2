"""Makes the two posed statues ready for refit.py: one light mesh, the weapon cut from the hands and stood on its own axis
(tip up +z, grip at the origin, the guard along x). Their originals are only read.
  blender -b --factory-startup --python sculpts.py -- ilyra|oathbroken
Writes megascans_inbox/unpacked/<name>_ready/scene.glb"""
import bpy, bmesh, sys, os, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from refit import SRC, take, setco, unit, between, only
who = sys.argv[-1]; src = {"ilyra": "astravyne__the_ivory_bloodlancer", "oathbroken": "aurencast__the_ivory_oathkeeper"}[who]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f"{SRC}/{src}/scene.gltf"); ms = [o for o in bpy.data.objects if o.type == "MESH"]
only(*ms); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.join() if len(ms) > 1 else None; o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6); bm.to_mesh(o.data); bm.free()
n = sum(len(p.vertices) - 2 for p in o.data.polygons); m = o.modifiers.new("d", "DECIMATE"); m.ratio = 92000 / n; bpy.ops.object.modifier_apply(modifier="d"); P = take(o)
def off(P, a, b): a, b = np.array(a), np.array(b); d = b - a; t = ((P - a) @ d) / (d @ d); return np.linalg.norm(P - a - t[:, None] * d, axis=1), t
if who == "ilyra":
    d, t = off(P, (.192, .018, -.09), (.346, -.197, -.949)); z = P[:, 2]; r = np.interp(z, [-.95, -.8, -.62, -.56, -.26, -.24, -.09], [.02, .04, .065, .13, .13, .035, .026]); W = (d < r) & (z < -.075)
    d2, _ = off(P, (-.137, .335, .95), (.006, .118, .20)); U = (d2 < np.interp(z, [.2, .34, .45, .7], [.030, .036, .055, .075])) & (z > .16) & ((z > .72) | (P[:, 1] > .10))          # the other half of the shaft does not line up with it: gone, and made again straight
    tip, back = np.array((.346, -.197, -.949)), np.array((.192, .018, -.09)); side = np.array((1., 0, .18))
else:
    W = (P[:, 1] < -.335) & (P[:, 2] < .288); U = np.zeros(len(P), bool); tip, back = np.array((0, -.40, -.945)), np.array((0, -.40, .29)); side = np.array((1., 0, 0))
print("SC", who, "weapon verts", W.sum(), "dropped", U.sum())
def part(keep, name):
    q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q); q.name = name; b = bmesh.new(); b.from_mesh(q.data); b.verts.ensure_lookup_table(); bmesh.ops.delete(b, geom=[v for v in b.verts if not keep[v.index]], context="VERTS"); b.to_mesh(q.data); b.free(); return q
body = part(~(W | U), "body"); arm = part(W, "weapon"); bpy.data.objects.remove(o)
A = take(arm); z = unit(tip - back); x = unit(side - z * (side @ z)); y = np.cross(z, x); L = (A - back) @ np.stack([x, y, z], 1)
if who == "ilyra":
    s = L[:, 2] < .30; L[:, :2] -= np.median(L[s][:, :2], 0) if s.any() else 0
    k = 1.0; L = L * [1.12, 1.12, 1.12]; top, bot = .28, -.88; rad = .0135; grip = 0.
else:
    c = L[np.abs(L[:, 2] - .06) < .05]; L[:, :2] -= c[:, :2].mean(0); L = L * [1.12, 1.12, 1.245]; grip = .075; L[:, 2] -= grip; top, bot = -.02, -.115; rad = .017
setco(arm, L)
# shaft or pommel, worn like the metal it joins
uv0 = arm.data.uv_layers[0].data; near = np.argsort(np.abs(L[:, 2] - (top if who == "ilyra" else .02)) + np.linalg.norm(L[:, :2], axis=1))[:1]; lp = [l.index for l in arm.data.loops if l.vertex_index == near[0]][:1]; u = tuple(uv0[lp[0]].uv)
import math as _m
rings = [(bot - .03, .2), (bot - .022, 1.25), (bot, 1.5), (bot + .02, 1.05)] + [(bot + (top - bot) * q, 1 + (.10 if .47 < q < .53 or .80 < q < .83 else 0)) for q in np.linspace(.06, 1, 22)]; n = 14; V = [(rad * r * _m.cos(a), rad * r * _m.sin(a), h) for h, r in rings for a in np.linspace(0, 2 * _m.pi, n, endpoint=False)]
F = [(i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j) for i in range(len(rings) - 1) for j in range(n)] + [tuple(range(n))[::-1]]
me = bpy.data.meshes.new("shaft"); me.from_pydata(V, [], F); ul = me.uv_layers.new(name=arm.data.uv_layers[0].name); [setattr(ul.data[l.index], "uv", (u[0] + .004 * _m.cos(l.index), u[1] + .02 * (l.vertex_index / len(V)))) for l in me.loops]; me.materials.append(arm.data.materials[0]); sh = bpy.data.objects.new("shaft", me); bpy.context.collection.objects.link(sh); only(arm, sh); bpy.ops.object.join()
if who == "oathbroken":      # two hands clasped over one pommel, parted
    b = bmesh.new(); b.from_mesh(body.data); far = [f for f in b.faces if all(v.co.y < -.27 and .24 < v.co.z < .50 for v in f.verts) and min(v.co.x for v in f.verts) < 0 < max(v.co.x for v in f.verts)]; print("SC parted", len(far)); bmesh.ops.delete(b, geom=far, context="FACES"); b.to_mesh(body.data); b.free()
if who == "ilyra":      # turned about, so that the lance is in the hand our clips fight with
    for q in (body, arm):
        X = take(q); X[:, 0] *= -1; setco(q, X); b = bmesh.new(); b.from_mesh(q.data); bmesh.ops.reverse_faces(b, faces=b.faces); b.to_mesh(q.data); b.free()
for q in (body, arm):
    for p in q.data.polygons: p.use_smooth = True
A = take(arm); print("SC weapon", A.min(0).round(3), A.max(0).round(3), "tris", len(arm.data.polygons), "body", len(body.data.polygons))
os.makedirs(f"{SRC}/{who}_ready", exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{SRC}/{who}_ready/scene.glb", export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO"); print("SC DONE")
