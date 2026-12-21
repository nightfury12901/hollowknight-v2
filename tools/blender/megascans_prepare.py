"""Prepare one Quixel Megascans download (from Fab) as a Godot-ready GLB.

Usage (one asset folder in, one GLB out):
  blender -b --factory-startup --python megascans_prepare.py -- <asset_dir> <out.glb> [--tex=2048] [--collision=convex|trimesh|none] [--scale=1.0] [--foliage]

<asset_dir> is an unzipped Fab download. It may hold a .gltf/.glb (preferred: Fab's glTF already
references its PBR maps) or an .fbx with loose texture files (Fab's FBX only carries geometry, so
maps are found by name suffix and wired here). Unreal .uasset content is rejected.

What the script does, in order:
 1. imports the highest-detail mesh it finds (LOD0 if several LODs are present);
 2. wires/repairs the material: base colour (sRGB), normal (non-colour, OpenGL +Y as Godot expects),
    roughness (or 1-gloss), AO into the glTF occlusion slot, opacity -> alpha clip for foliage;
    displacement/cavity/specular/bump/fuzz are ignored (not used by Godot's StandardMaterial3D);
 3. applies transforms, multiplies by --scale, puts the origin at the bottom centre of the bounds;
 4. downsizes every image above --tex (power of two kept);
 5. adds a collision proxy named with Godot's import hint: '<name>-convcolonly' (convex hull) or
    '<name>-colonly' (decimated trimesh, ~1.5k tris) - Godot turns these into StaticBody3D shapes;
 6. exports GLB with embedded textures and prints a JSON report line 'MEGASCANS_PREP {...}'.

Godot generates mesh LODs on import, so no manual LOD meshes are written.
"""
import bpy, bmesh, sys, os, json, math, re

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
if len(argv) < 2:
    raise SystemExit("usage: -- <asset_dir> <out.glb> [--tex=2048] [--collision=convex|trimesh|none] [--scale=1] [--foliage]")
SRC, OUT = os.path.abspath(argv[0]), os.path.abspath(argv[1])
OPTS = {a.split("=")[0]: (a.split("=", 1)[1] if "=" in a else True) for a in argv[2:]}
TEX = int(OPTS.get("--tex", 2048))
COLL = OPTS.get("--collision", "convex")
SCALE = float(OPTS.get("--scale", 1.0))
FOLIAGE = bool(OPTS.get("--foliage", False))
DECIMATE = int(OPTS.get("--decimate", 0))   # target triangle count; 0 = keep

MAP_PATTERNS = {
    "basecolor": r"(basecolor|base_color|albedo|diffuse|_col(or)?\b)",
    "normal": r"(normal(?!dx)|_nrm|_nor\b)",
    "normal_dx": r"(normaldx|normal_dx)",
    "roughness": r"(roughness|_rough)",
    "gloss": r"(gloss)",
    "ao": r"(\bao\b|_ao|ambientocclusion|occlusion)",
    "opacity": r"(opacity|alpha|mask)",
    "translucency": r"(translucency|transmission)",
    "metalness": r"(metal)",
}
IMG_EXT = (".jpg", ".jpeg", ".png", ".tga", ".exr", ".tif", ".tiff")


def find_files(root):
    found = {"gltf": [], "fbx": [], "img": [], "uasset": []}
    for d, _, files in os.walk(root):
        for f in files:
            p = os.path.join(d, f)
            lo = f.lower()
            if lo.endswith((".gltf", ".glb")):
                found["gltf"].append(p)
            elif lo.endswith(".fbx"):
                found["fbx"].append(p)
            elif lo.endswith(IMG_EXT):
                found["img"].append(p)
            elif lo.endswith((".uasset", ".umap")):
                found["uasset"].append(p)
    return found


def lod_rank(path):
    m = re.search(r"lod(\d)", os.path.basename(path).lower())
    return int(m.group(1)) if m else -1   # files without an LOD tag sort first


def classify(img_path):
    lo = os.path.basename(img_path).lower()
    for key, pat in MAP_PATTERNS.items():
        if re.search(pat, lo):
            return key
    return None


def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def mesh_objects():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]


def wire_material(obj, maps):
    """Builds a Principled material from loose maps (FBX route)."""
    mat = bpy.data.materials.new(obj.name + "_MAT")
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    out = nt.nodes.get("Material Output")

    def tex(path, colour):
        n = nt.nodes.new("ShaderNodeTexImage")
        n.image = bpy.data.images.load(path, check_existing=True)
        n.image.colorspace_settings.name = "sRGB" if colour else "Non-Color"
        return n

    if "basecolor" in maps:
        bc = tex(maps["basecolor"], True)
        nt.links.new(bc.outputs["Color"], bsdf.inputs["Base Color"])
    if "roughness" in maps:
        r = tex(maps["roughness"], False)
        nt.links.new(r.outputs["Color"], bsdf.inputs["Roughness"])
    elif "gloss" in maps:
        g = tex(maps["gloss"], False)
        inv = nt.nodes.new("ShaderNodeInvert")
        nt.links.new(g.outputs["Color"], inv.inputs["Color"])
        nt.links.new(inv.outputs["Color"], bsdf.inputs["Roughness"])
    nmap_path = maps.get("normal") or maps.get("normal_dx")
    if nmap_path:
        n = tex(nmap_path, False)
        nm = nt.nodes.new("ShaderNodeNormalMap")
        src = n.outputs["Color"]
        if "normal" not in maps:   # DirectX normal: flip green for OpenGL (Godot/Blender)
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            comb = nt.nodes.new("ShaderNodeCombineColor")
            inv = nt.nodes.new("ShaderNodeMath"); inv.operation = "SUBTRACT"; inv.inputs[0].default_value = 1.0
            nt.links.new(src, sep.inputs["Color"])
            nt.links.new(sep.outputs["Green"], inv.inputs[1])
            nt.links.new(sep.outputs["Red"], comb.inputs["Red"])
            nt.links.new(inv.outputs["Value"], comb.inputs["Green"])
            nt.links.new(sep.outputs["Blue"], comb.inputs["Blue"])
            src = comb.outputs["Color"]
        nt.links.new(src, nm.inputs["Color"])
        nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    if "opacity" in maps and FOLIAGE:
        o = tex(maps["opacity"], False)
        nt.links.new(o.outputs["Color"], bsdf.inputs["Alpha"])
        mat.blend_method = "CLIP" if hasattr(mat, "blend_method") else None
    if "ao" in maps:
        _connect_gltf_occlusion(nt, tex(maps["ao"], False))
    bsdf.inputs["Metallic"].default_value = 0.0
    obj.data.materials.clear()
    obj.data.materials.append(mat)
    return mat


def _connect_gltf_occlusion(nt, ao_node):
    """The glTF exporter reads occlusion from a 'glTF Material Output' group node."""
    group = bpy.data.node_groups.get("glTF Material Output")
    if group is None:
        group = bpy.data.node_groups.new("glTF Material Output", "ShaderNodeTree")
        if hasattr(group, "interface"):
            group.interface.new_socket("Occlusion", in_out="INPUT", socket_type="NodeSocketFloat")
        else:
            group.inputs.new("NodeSocketFloat", "Occlusion")
    gn = nt.nodes.new("ShaderNodeGroup")
    gn.node_tree = group
    sep = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(ao_node.outputs["Color"], sep.inputs["Color"])
    nt.links.new(sep.outputs["Red"], gn.inputs["Occlusion"])


def import_asset(found):
    if found["uasset"] and not (found["gltf"] or found["fbx"]):
        raise SystemExit("REJECT: Unreal-only asset (.uasset) - not usable in Godot")
    if found["gltf"]:
        # Fab "_ue" packages also ship standard/<id>_nonUE.gltf (OpenGL normals): prefer it.
        path = sorted(found["gltf"], key=lambda p: (0 if "nonue" in p.lower() else 1, lod_rank(p)))[0]
        bpy.ops.import_scene.gltf(filepath=path)
        return path, "gltf"
    if found["fbx"]:
        path = sorted(found["fbx"], key=lod_rank)[0]
        bpy.ops.import_scene.fbx(filepath=path)
        return path, "fbx"
    raise SystemExit("REJECT: no .gltf/.glb/.fbx in " + SRC)


def keep_lod0():
    """Fab FBX/glTF can carry several LODs in one file; keep the most detailed."""
    objs = mesh_objects()
    tagged = [(lod_rank(o.name), o) for o in objs]
    if any(r >= 0 for r, _ in tagged):
        best = min(r for r, _ in tagged if r >= 0)
        for r, o in tagged:
            if r >= 0 and r != best:
                bpy.data.objects.remove(o, do_unlink=True)


def join_and_normalise(name):
    objs = mesh_objects()
    # Fab glTF wraps the mesh in a parent node carrying a 0.01 (cm -> m) scale: keep it.
    for o in objs:
        if o.parent is not None:
            mw = o.matrix_world.copy()
            o.parent = None
            o.matrix_world = mw
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.parent = None
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if SCALE != 1.0:
        obj.scale = (SCALE, SCALE, SCALE)
        bpy.ops.object.transform_apply(scale=True)
    # origin to bottom centre so the asset sits on the ground when placed at y=0
    xs = [v.co.x for v in obj.data.vertices]; ys = [v.co.y for v in obj.data.vertices]; zs = [v.co.z for v in obj.data.vertices]
    cx, cy, cz = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2, min(zs)
    for v in obj.data.vertices:
        v.co.x -= cx; v.co.y -= cy; v.co.z -= cz
    obj.location = (0, 0, 0)
    obj.name = name
    obj.data.name = name
    for o in list(bpy.context.scene.objects):
        if o.type != "MESH":
            bpy.data.objects.remove(o, do_unlink=True)
    return obj, (max(xs) - min(xs), max(ys) - min(ys), max(zs) - min(zs))


def downsize_images():
    for img in bpy.data.images:
        if img.size[0] > TEX or img.size[1] > TEX:
            f = TEX / max(img.size[0], img.size[1])
            img.scale(max(4, int(img.size[0] * f)), max(4, int(img.size[1] * f)))
            img.pack()


def add_collision(obj):
    if COLL == "none":
        return None
    col = obj.copy()
    col.data = obj.data.copy()
    col.data.materials.clear()
    bpy.context.collection.objects.link(col)
    bm = bmesh.new()
    bm.from_mesh(col.data)
    if COLL == "convex":
        res = bmesh.ops.convex_hull(bm, input=bm.verts)
        for g in res.get("geom_interior", []) + res.get("geom_unused", []):
            if isinstance(g, bmesh.types.BMVert) and g.is_valid:
                bm.verts.remove(g)
        bm.to_mesh(col.data)
        bm.free()
        col.name = obj.name + "-convcolonly"
    else:
        bm.to_mesh(col.data); bm.free()
        tris = sum(len(p.vertices) - 2 for p in col.data.polygons)
        if tris > 1500:
            mod = col.modifiers.new("dec", "DECIMATE")
            mod.ratio = 1500.0 / tris
            bpy.context.view_layer.objects.active = col
            bpy.ops.object.modifier_apply(modifier=mod.name)
        col.name = obj.name + "-colonly"
    return col


def main():
    reset()
    found = find_files(SRC)
    src_file, route = import_asset(found)
    keep_lod0()
    name = re.sub(r"[^a-z0-9_]+", "_", os.path.splitext(os.path.basename(OUT))[0].lower())
    obj, dims = join_and_normalise(name)
    wired = False
    has_tex = any(n.type == "TEX_IMAGE" for m in obj.data.materials if m and m.use_nodes for n in m.node_tree.nodes)
    if not has_tex:
        maps = {}
        for p in found["img"]:
            k = classify(p)
            if k and (k not in maps or "lod" not in os.path.basename(p).lower()):
                maps.setdefault(k, p)
        if maps:
            wire_material(obj, maps)
            wired = True
    if FOLIAGE:
        for m in obj.data.materials:
            if m is not None and hasattr(m, "blend_method"):
                m.blend_method = "CLIP"
    if DECIMATE > 0:
        tris0 = sum(len(p.vertices) - 2 for p in obj.data.polygons)
        if tris0 > DECIMATE:
            mod = obj.modifiers.new("dec", "DECIMATE")
            mod.ratio = DECIMATE / tris0
            mod.use_collapse_triangulate = True
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.modifier_apply(modifier=mod.name)
    downsize_images()
    col = add_collision(obj)
    tris = sum(len(p.vertices) - 2 for p in obj.data.polygons)
    os.makedirs(os.path.dirname(OUT), exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_apply=True,
                              export_image_format="AUTO", export_yup=True)
    report = {"src": os.path.basename(src_file), "route": route, "out": OUT, "tris": tris,
              "dims_m": [round(d, 3) for d in dims], "scale": SCALE, "collision": col.name if col else None,
              "wired_loose_maps": wired,
              "images": [[i.name, list(i.size)] for i in bpy.data.images if i.size[0] > 0]}
    print("MEGASCANS_PREP " + json.dumps(report))


main()
