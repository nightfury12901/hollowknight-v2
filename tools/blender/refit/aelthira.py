"""AELTHIRA // The Silver Oracle by "6" (CC BY 4.0), made ready for refit.py: one light mesh with the sculptor's own face, the raven
staff out of her hand, and turned about so that the hand that held it is the one our clips fight with. Nothing else is changed.
  blender -b --factory-startup --python aelthira.py -- scene.gltf     writes megascans_inbox/unpacked/aelthira_ready/scene.glb"""
import bpy, bmesh, sys, os
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from refit import SRC, take, setco, only
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=sys.argv[-1]); ms = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]
only(*ms); bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.join(); o = bpy.context.view_layer.objects.active; bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
for x in list(bpy.data.objects):
    if x is not o: bpy.data.objects.remove(x)
if o.data.has_custom_normals: bpy.ops.mesh.customdata_custom_splitnormals_clear()
b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-6); b.to_mesh(o.data); b.free()
P = take(o); A, B = np.array((.408, -.468, -.93)), np.array((.499, -.432, .35)); d = (B - A) / np.linalg.norm(B - A); q = P - A; t = q @ d; r = np.linalg.norm(q - t[:, None] * d, axis=1); z = P[:, 2]
R = np.interp(z, [-.96, -.88, -.84, -.27, -.25, -.22, .08, .10, .13, .27, .28, .40, .41, .44, .60], [.034, .034, .02, .02, .026, .02, .02, .024, .019, .019, .0145, .0145, .022, .034, .034])      # its girth; inside the fist only the shaft
W = (r < R) | ((P[:, 0] > .425) & (z > .43)); print("AE staff verts", W.sum())
b = bmesh.new(); b.from_mesh(o.data); b.verts.ensure_lookup_table(); bmesh.ops.delete(b, geom=[v for v in b.verts if W[v.index]], context="VERTS")
seen = set(); bits = []      # crumbs of it that are left
for v in b.verts:
    if v in seen: continue
    st = [v]; seen.add(v); isl = []
    while st:
        x = st.pop(); isl.append(x)
        for e in x.link_edges:
            y = e.other_vert(x)
            if y not in seen: seen.add(y); st.append(y)
    c = np.mean([np.array(x.co) for x in isl], 0); dd = np.linalg.norm((c - A) - ((c - A) @ d) * d)
    if len(isl) < 6000 and dd < .035 and (c[2] < .27 or c[2] > .41): bits += isl
print("AE crumbs", len(bits)); bmesh.ops.delete(b, geom=bits, context="VERTS"); b.to_mesh(o.data); b.free()
g = o.vertex_groups.new(name="cut"); P = take(o); D = P[:, 2].max() - P[:, 2]; face = (np.abs(P[:, 0] - .10) < .07) & (D > .08) & (D < .24) & (P[:, 1] < -.24); hand = (P[:, 0] > .43) & (np.abs(P[:, 2] - .33) < .08); some = (D < .45) & ~face | hand
for m, w in ((face, .02), (some, .8), (~(face | some), 1.)): g.add(np.nonzero(m)[0].tolist(), w, "REPLACE")
m = o.modifiers.new("d", "DECIMATE"); m.vertex_group = "cut"; m.vertex_group_factor = 1; m.ratio = (105000 + 2 * int(face.sum())) / len(o.data.polygons); bpy.ops.object.modifier_apply(modifier="d"); o.vertex_groups.clear()
P = take(o); P[:, 0] *= -1; setco(o, P); b = bmesh.new(); b.from_mesh(o.data); bmesh.ops.reverse_faces(b, faces=b.faces); b.to_mesh(o.data); b.free()
for p in o.data.polygons: p.use_smooth = True
o.name = "body"; print("AE tris", len(o.data.polygons), "face", int(face.sum()))
os.makedirs(f"{SRC}/aelthira_ready", exist_ok=True); bpy.ops.export_scene.gltf(filepath=f"{SRC}/aelthira_ready/scene.glb", export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO"); print("AE DONE")
