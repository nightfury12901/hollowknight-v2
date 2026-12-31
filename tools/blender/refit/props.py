"""Downloaded props and plants made ready for the game: right size, origin on the floor, fewer triangles, 1K maps.
The downloads in megascans_inbox/unpacked stay as they came.
  blender -b --factory-startup --python tools/blender/refit/props.py -- <picture dir> <name> [<name> ...]
Props come out as one mesh; plants and rock sets as one mesh per variant, each standing on the origin."""
import bpy, bmesh, sys, os, math
import numpy as np
from mathutils import Matrix, Vector
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..")); IN = os.path.join(ROOT, "..", "megascans_inbox", "unpacked"); OUT = os.path.join(ROOT, "assets", "props")
# name: (folder, height in metres or 0 to keep, triangles, map size, sets apart?)
P = {
    "globe": ("celestial_globe", 1.25, 9000, 1024, 0), "armillary": ("armillary_sphere_1771", 1.3, 16000, 1024, 0), "quintant": ("astronomical_quintant", 2.3, 12000, 1024, 0), "astrolabe": ("planispheric_astrolabe", .34, 6000, 1024, 0),
    "books": ("book_encyclopedia_set_01", 0, 5000, 1024, 0), "bookshelf": ("wooden_bookshelf_worn", 0, 6000, 1024, 0), "scroll": ("scroll", .075, 3000, 1024, 0), "candleholders": ("brass_candleholders", 0, 9000, 1024, 1), "braziers": ("medieval_braziers_l_lights_l_enviroment", -.01, 16000, 1024, 1),
    "lantern_metal": ("metal_hanging_lantern", .62, 5000, 1024, 0), "lantern_wood": ("wooden_lantern_01", 0, 5000, 1024, 0), "chest": ("treasure_chest", 0, 6000, 1024, 0), "bed": ("GothicBed_01", 0, 12000, 1024, 0), "cabinet": ("GothicCabinet_01", 0, 10000, 1024, 0),
    "basket": ("wicker_basket_01", 0, 5000, 1024, 0), "barrel": ("wine_barrel_01", 0, 4000, 1024, 0), "bucket": ("wooden_bucket_01", 0, 3000, 1024, 0), "crate": ("wooden_crate_01", 0, 3000, 1024, 0), "wheel": ("spinning_wheel_01", 0, 9000, 1024, 0), "firepit": ("stone_fire_pit", 0, 8000, 1024, 0),
    "shield": ("kite_shield", 1.15, 4000, 1024, 0), "estoc": ("antique_estoc", 1.25, 4000, 1024, 0), "mace": ("ornate_medieval_mace", .8, 4000, 1024, 0), "hammer": ("ornate_war_hammer", 1.1, 4000, 1024, 0), "capital": ("corinthian_capital", 1.2, 14000, 1024, 0), "door": ("large_castle_door", 4.2, 12000, 1024, 0), "dead_knight": ("undead_knight_low-poly", 1.7, 14000, 1024, 0),
    "marble_cliff_a": ("marble_cliff_01", 0, 14000, 2048, 0), "marble_cliff_b": ("marble_cliff_05", 0, 14000, 2048, 0), "marble_rock": ("marble_rock_01", 0, 5000, 1024, 0), "moss_rock_a": ("rock_moss_set_01", 0, 3000, 2048, 1), "moss_rock_b": ("rock_moss_set_02", 0, 3000, 2048, 1),
    "shrub_a": ("shrub_02", 0, 3500, 1024, 1), "shrub_b": ("shrub_03", 0, 3500, 1024, 1), "shrub_c": ("shrub_04", 0, 3500, 1024, 1), "weed": ("weed_plant_02", 0, 1200, 1024, 1), "nettle": ("nettle_plant", 0, 1500, 1024, 1), "empodium": ("flower_empodium", 0, 1200, 1024, 1), "heliophila": ("flower_heliophila", 0, 1200, 1024, 1),
    "bermuda": ("grass_bermuda_01", 0, 700, 1024, 1), "grass_a": ("grass_medium_01", 0, 700, 1024, 1), "grass_b": ("grass_medium_02", 0, 700, 1024, 1), "juniper": ("western_juniper", 0, 26000, 1024, 1), "small_tree": ("tree_small_02", 0, 26000, 1024, 1), "twigs": ("dry_branches_medium_01", 0, 1800, 1024, 1),
}
a = sys.argv[sys.argv.index("--") + 1:]; pics = a[0]; os.makedirs(OUT, exist_ok=True)
for name in a[1:]:
    src, tall, tris, tex, apart = P[name]; d = os.path.join(IN, src); f = next(os.path.join(d, x) for x in sorted(os.listdir(d)) if x.endswith(".gltf")); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f); S = bpy.context.scene
    for ar in [o for o in bpy.data.objects if o.type == "ARMATURE"]: ar.data.pose_position = "REST"
    bpy.context.view_layer.update(); ms = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico") and len(o.data.polygons)]
    for o in ms:
        M = o.matrix_world.copy()
        if o.data.users > 1: o.data = o.data.copy()
        o.modifiers.clear(); o.parent = None; o.data.transform(M); o.matrix_world = Matrix.Identity(4); o.vertex_groups.clear()
        if M.determinant() < 0: o.data.flip_normals()
    for o in [o for o in bpy.data.objects if o not in ms]: bpy.data.objects.remove(o)
    if apart:       # LOD copies of one plant: only the first is wanted
        ms2 = [o for o in ms if not any(x in o.name.lower() for x in ("lod1", "lod2", "lod3", "lod4"))]; [bpy.data.objects.remove(o) for o in ms if o not in ms2]; ms = ms2
    if apart and len(ms) == 1:      # a row of variants in one mesh: cut it where the ground between them is bare
        o = ms[0]; me = o.data; Q = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", Q); Q = Q.reshape(-1, 3); lo = Q.min(0); c = (Q.max(0) - lo)[:2].max() / 110; cell = ((Q[:, :2] - lo[:2]) / c).astype(int); grid = np.zeros(cell.max(0) + 1, int); grid[cell[:, 0], cell[:, 1]] = -1; lab = 0
        for s in zip(*np.nonzero(grid)):
            if grid[s] != -1: continue
            lab += 1; st = [s]; grid[s] = lab
            while st:
                x, y = st.pop()
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (x + dx, y + dy)
                        if 0 <= q[0] < grid.shape[0] and 0 <= q[1] < grid.shape[1] and grid[q] == -1: grid[q] = lab; st.append(q)
        vl = grid[cell[:, 0], cell[:, 1]]; big = [l for l in range(1, lab + 1) if (vl == l).sum() > .025 * len(vl)]
        if len(big) > 1:
            ms = []
            for l in big:
                n = o.copy(); n.data = me.copy(); bpy.context.scene.collection.objects.link(n); bm = bmesh.new(); bm.from_mesh(n.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[v for v in bm.verts if vl[v.index] != l], context="VERTS"); bm.to_mesh(n.data); bm.free(); ms.append(n)
            bpy.data.objects.remove(o)
    groups = [[o] for o in ms] if apart else [ms]
    if apart and len(ms) > 1 and name == "braziers":       # parts that share their ground stand together (a brazier and its coals)
        box = [(np.array([v[:] for v in o.bound_box]).min(0), np.array([v[:] for v in o.bound_box]).max(0)) for o in ms]; par = list(range(len(ms)))
        def root(i):
            while par[i] != i: i = par[i]
            return i
        for i in range(len(ms)):
            for j in range(i):
                (a0, a1), (b0, b1) = box[i], box[j]; ov = np.minimum(a1, b1)[:2] - np.maximum(a0, b0)[:2]
                if (ov > 0).all() and ov[0] * ov[1] > .5 * min(np.prod((a1 - a0)[:2]), np.prod((b1 - b0)[:2])): par[root(i)] = root(j)
        g = {}
        for i, o in enumerate(ms): g.setdefault(root(i), []).append(o)
        groups = list(g.values())
    done = []; info = []
    for gi, g in enumerate(groups[:10]):
        bpy.ops.object.select_all(action="DESELECT")
        for o in g: o.select_set(True)
        bpy.context.view_layer.objects.active = g[0]
        if len(g) > 1: bpy.ops.object.join()
        o = g[0]; me = o.data; P_ = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", P_); P_ = P_.reshape(-1, 3); lo, hi = P_.min(0), P_.max(0); k = tall / (hi[2] - lo[2]) if tall > 0 else -tall or 1.
        o.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-(lo[0] + hi[0]) / 2, -(lo[1] + hi[1]) / 2, -lo[2])))); n = sum(len(p.vertices) - 2 for p in me.polygons)
        if n > tris: m = o.modifiers.new("d", "DECIMATE"); m.ratio = tris / n; bpy.ops.object.modifier_apply(modifier="d")
        o.name = f"{name}_{gi}"; done.append(o); info.append("%s %d>%d %.2fx%.2fx%.2f" % (o.name, n, sum(len(p.vertices) - 2 for p in o.data.polygons), *((hi - lo) * k)))
    for o in ms:
        try:
            if o not in done: bpy.data.objects.remove(o)
        except ReferenceError: pass
    keep = {m for o in done for m in o.data.materials if m}
    for m in list(bpy.data.materials):
        if m not in keep: bpy.data.materials.remove(m)
    for m in keep: m.name = "prop_%s_%s" % (name, m.name)
    for im in bpy.data.images:
        if im.size[0] > tex or im.size[1] > tex: q = tex / max(im.size); im.scale(int(im.size[0] * q), int(im.size[1] * q))
    alpha = any(getattr(m, "surface_render_method", "") == "BLENDED" or next((x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None) is not None and next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED").inputs["Alpha"].is_linked for m in keep if m.node_tree)
    bpy.ops.object.select_all(action="SELECT"); out = os.path.join(OUT, name + ".glb"); bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_yup=True, export_animations=False, export_image_format="AUTO" if alpha else "JPEG", export_jpeg_quality=85, export_tangents=False)
    print("PR", name, "%.1fMB" % (os.path.getsize(out) / 1e6), "alpha" if alpha else "", " | ".join(info))
    x = 0.
    for o in done: b = np.array([v[:] for v in o.bound_box]); w = b[:, 0].max() - b[:, 0].min(); o.location.x = x + w / 2; x += w * 1.12
    H = max(np.array([v[:] for v in o.bound_box])[:, 2].max() for o in done); S.render.engine = "BLENDER_EEVEE"; S.render.resolution_x = 480; S.render.resolution_y = 300; S.render.image_settings.file_format = "JPEG"; S.eevee.taa_render_samples = 8; w = bpy.data.worlds.new("w"); S.world = w; w.use_nodes = True; bg = w.node_tree.nodes.get("Background") or w.node_tree.nodes.new("ShaderNodeBackground"); bg.inputs[0].default_value = (.5, .55, .62, 1); L = bpy.data.objects.new("l", bpy.data.lights.new("l", "SUN")); S.collection.objects.link(L); L.data.energy = 4; L.rotation_euler = (.8, .2, .5); cam = bpy.data.objects.new("c", bpy.data.cameras.new("c")); S.collection.objects.link(cam); S.camera = cam; cam.data.clip_start = .005; cam.data.clip_end = 900
    ct = Vector((x / 2.1, 0, H / 2)); v = Vector((.35, -1, .35)).normalized(); cam.location = ct + v * max(x * 1.45, H * 2.6, .2); cam.rotation_euler = (-v).to_track_quat("-Z", "Y").to_euler(); S.render.filepath = os.path.join(pics, name + ".jpg"); bpy.ops.render.render(write_still=True)
