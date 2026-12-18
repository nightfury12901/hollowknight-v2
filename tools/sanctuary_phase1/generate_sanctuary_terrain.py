"""
THE HOLLOW CROWN - Phase 1A: Last Sanctuary terrain generator (Blender 4.x, bpy).

Run (background):
    blender -b --python generate_sanctuary_terrain.py
    blender -b --python generate_sanctuary_terrain.py -- --out /some/dir

Output (default: ./output next to this script, or env SANCTUARY_OUT):
    sanctuary_terrain.glb      terrain + ice + waterfalls + cliff formations + layout markers
    sanctuary_layout.json      marker positions (Blender and Godot coordinates)

COORDINATES: Blender Z-up. +X = east, +Y = NORTH, courtyard centre = (0,0,0).
glTF export converts to Y-up, so in Godot: x = x, y = z, z = -y  (north = -Z).

COLLISION: node names ending in "-col" make Godot's importer generate a trimesh StaticBody3D
(concave, exact); "-convcol" generates a convex hull instead (cheaper, for blob-like rocks).
Never put anything after the suffix. Waterfalls, markers and small clutter stay collision-free.

This module is also imported by generate_sanctuary_environment.py (shared helpers),
so keep both scripts in the same folder.
"""
import bpy
import math
import os
import sys
import json
import struct
import time
import numpy as np

# ----------------------------------------------------------------------------
# CONFIG
# ----------------------------------------------------------------------------
SEED = 1307
SIZE = 260.0                      # metres, square, centred on origin
RES = 1.0                         # metres per grid cell
N = int(SIZE / RES) + 1
HALF = SIZE / 2.0

COURTYARD_C = (0.0, 0.0)
COURTYARD_FLAT_R = 34.0           # perfectly flat reserved disc (Phase 2 monastery)
COURTYARD_BLEND_R = 52.0
PAD_C = (0.0, -86.0)              # dungeon entrance pad (south)
PAD_FLAT_R, PAD_BLEND_R = 14.0, 26.0
SINK_C = (64.0, -72.0)            # frozen sinkhole where the river ends
FOREST_C = (-88.0, 6.0)           # west forest reserve
SPAWN = (0.0, 22.0)

RIVER_CTRL = [(20, 100), (28, 80), (40, 56), (56, 40), (70, 30), (76, 8),
              (75, -16), (70, -40), (66, -58), (64, -72)]
RAVINE_HEAD_CTRL = (70, 30)       # control point where the east ravine starts
RAVINE_DEPTH = 9.0

PATHS = {
    "north": [(0, 34), (-6, 48), (6, 62), (-8, 78), (4, 92), (-3, 106), (2, 122)],
    "west":  [(-36, 2), (-52, 8), (-68, 0), (-84, 10), (-100, 4), (-118, 12)],
    "south": [(0, -34), (5, -48), (-4, -62), (2, -76), (0, -86)],
    "east":  [(36, 3), (46, 8), (56, 12), (60, 11)],
}
PATH_HALF_W = 3.2
PATH_FALL = 4.5
PATH_GRADE = 0.20


def get_out_dir():
    out = os.environ.get("SANCTUARY_OUT")
    if "--" in sys.argv:
        a = sys.argv[sys.argv.index("--") + 1:]
        if "--out" in a and a.index("--out") + 1 < len(a):
            out = a[a.index("--out") + 1]
    if not out:
        try:
            base = os.path.dirname(os.path.abspath(__file__))
        except NameError:
            base = os.getcwd()
        out = os.path.join(base, "output")
    os.makedirs(out, exist_ok=True)
    return out


# ----------------------------------------------------------------------------
# MATH HELPERS
# ----------------------------------------------------------------------------
def smoothstep(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def lerp(a, b, t):
    return a + (b - a) * t


def softmin(a, b, k=1.0):
    return np.minimum(a, b) - k * np.log1p(np.exp(-np.abs(a - b) / k))


def terrace(h, step, strength):
    t = h / step
    f = t - np.floor(t)
    s = smoothstep(0.35, 0.65, f)
    return (np.floor(t) + s) * step * strength + h * (1.0 - strength)


def hex_lin(h):
    h = h.lstrip("#")
    c = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return np.array([v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c])


def mix(a, b, t):
    return np.asarray(a) + (np.asarray(b) - np.asarray(a)) * np.asarray(t)[..., None]


class Noise:
    def __init__(self, seed):
        self.g = np.random.RandomState(seed).rand(256, 256)

    def value(self, x, y):
        x = np.asarray(x, float)
        y = np.asarray(y, float)
        xi = np.floor(x).astype(int)
        yi = np.floor(y).astype(int)
        xf, yf = x - xi, y - yi
        u = xf * xf * xf * (xf * (xf * 6 - 15) + 10)
        v = yf * yf * yf * (yf * (yf * 6 - 15) + 10)
        x0, x1, y0, y1 = xi & 255, (xi + 1) & 255, yi & 255, (yi + 1) & 255
        g = self.g
        a, b, c, d = g[y0, x0], g[y0, x1], g[y1, x0], g[y1, x1]
        top = a + (b - a) * u
        bot = c + (d - c) * u
        return top + (bot - top) * v

    def fbm(self, x, y, octaves=5, lac=2.03, gain=0.5):
        amp, tot, s = 1.0, 0.0, 0.0
        for _ in range(octaves):
            s += amp * self.value(x, y)
            tot += amp
            x, y = x * lac + 17.3, y * lac + 9.1
            amp *= gain
        return s / tot

    def ridged(self, x, y, octaves=5, lac=2.1, gain=0.5):
        amp, tot, s = 1.0, 0.0, 0.0
        for _ in range(octaves):
            n = 1.0 - np.abs(2.0 * self.value(x, y) - 1.0)
            s += amp * n * n
            tot += amp
            x, y = x * lac + 31.7, y * lac + 4.9
            amp *= gain
        return s / tot


def box_blur(a, r, passes=2):
    k = 2 * r + 1
    for _ in range(passes):
        for ax in (0, 1):
            b = a if ax == 0 else a.T
            p = np.pad(b, ((r, r), (0, 0)), mode="edge")
            c = np.vstack([np.zeros((1, b.shape[1])), np.cumsum(p, axis=0)])
            b = (c[k:] - c[:-k]) / k
            a = b if ax == 0 else b.T
    return a


def sample(A, x, y):
    fx = np.clip((np.asarray(x, float) + HALF) / RES, 0, N - 1.001)
    fy = np.clip((np.asarray(y, float) + HALF) / RES, 0, N - 1.001)
    i, j = fx.astype(int), fy.astype(int)
    tx, ty = fx - i, fy - j
    return ((A[j, i] * (1 - tx) + A[j, i + 1] * tx) * (1 - ty)
            + (A[j + 1, i] * (1 - tx) + A[j + 1, i + 1] * tx) * ty)


def catmull(pts, sub=12):
    P = np.array(pts, float)
    P = np.vstack([2 * P[0] - P[1], P, 2 * P[-1] - P[-2]])
    out = []
    for i in range(1, len(P) - 2):
        p0, p1, p2, p3 = P[i - 1], P[i], P[i + 1], P[i + 2]
        for t in np.linspace(0, 1, sub, endpoint=False):
            out.append(0.5 * (2 * p1 + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t * t
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(P[-2])
    return np.array(out)


def resample(dense, step=1.0):
    seg = np.hypot(*np.diff(dense, axis=0).T)
    cum = np.concatenate([[0], np.cumsum(seg)])
    su = np.arange(0, cum[-1], step)
    su = np.append(su, cum[-1])
    return su, np.interp(su, cum, dense[:, 0]), np.interp(su, cum, dense[:, 1])


def polyline_dist(px, py, xs, ys):
    best_d = np.full(px.shape, 1e9)
    best_s = np.zeros(px.shape)
    cum = 0.0
    for k in range(len(xs) - 1):
        x0, y0, dx, dy = xs[k], ys[k], xs[k + 1] - xs[k], ys[k + 1] - ys[k]
        L2 = dx * dx + dy * dy
        if L2 < 1e-9:
            continue
        L = math.sqrt(L2)
        t = np.clip(((px - x0) * dx + (py - y0) * dy) / L2, 0, 1)
        d = np.hypot(px - (x0 + t * dx), py - (y0 + t * dy))
        m = d < best_d
        best_d = np.where(m, d, best_d)
        best_s = np.where(m, cum + t * L, best_s)
        cum += L
    return best_d, best_s


def limit_grade(z, g, ds=1.0):
    z = z.copy()
    for i in range(1, len(z)):
        z[i] = min(max(z[i], z[i - 1] - g * ds), z[i - 1] + g * ds)
    for i in range(len(z) - 2, -1, -1):
        z[i] = min(max(z[i], z[i + 1] - g * ds), z[i + 1] + g * ds)
    return z


def smooth1d(z, w):
    p = np.pad(z, (w, w), mode="edge")
    return np.convolve(p, np.ones(2 * w + 1) / (2 * w + 1), mode="valid")


# ----------------------------------------------------------------------------
# HEIGHTFIELD
# ----------------------------------------------------------------------------
_FIELD = None


def build_heightfield():
    """Deterministic. Returns dict with H, grids, masks, river/path data. Cached."""
    global _FIELD
    if _FIELD is not None:
        return _FIELD
    nz = Noise(SEED)
    xs = np.linspace(-HALF, HALF, N)
    X, Y = np.meshgrid(xs, xs)

    # --- valley bowl with high walls, a lower pass to the north
    edge_d = (np.abs(X / 108.0) ** 3.2 + np.abs(Y / 104.0) ** 3.2) ** (1 / 3.2)
    ring = smoothstep(0.80, 1.18, edge_d)
    wall_h = 48 + 52 * smoothstep(-30, 100, Y)
    notch = 1 - 0.6 * np.exp(-(X / 20.0) ** 2) * smoothstep(60, 100, Y)
    crag = nz.ridged(X * 0.018 + 40, Y * 0.018 + 11, 5)
    detail = nz.fbm(X * 0.05, Y * 0.05, 4) - 0.5
    mount = ring * wall_h * notch * (0.62 + 0.75 * crag) + ring * 9 * detail
    mount = terrace(mount, 6.5, 0.5 * smoothstep(0.05, 0.4, ring))

    # --- sloping valley floor, rolling, rougher in the west forest
    west = smoothstep(-40, -90, X)
    roll = (nz.fbm(X * 0.02 + 50, Y * 0.02 + 7, 4) - 0.5) * (5.0 + 5.0 * west)
    knolls = (nz.fbm(X * 0.06 + 3, Y * 0.06 + 90, 3) - 0.5) * (1.5 + 2.5 * west)
    H = 0.06 * Y + roll + knolls + mount

    # --- courtyard (flat reserve for Phase 2)
    dc = np.hypot(X - COURTYARD_C[0], Y - COURTYARD_C[1])
    H = lerp(H, 0.0, 1 - smoothstep(COURTYARD_FLAT_R, COURTYARD_BLEND_R, dc))

    # --- dungeon pad (south)
    dp = np.hypot(X - PAD_C[0], Y - PAD_C[1])
    zp = float(sample(box_blur(H, 4), PAD_C[0], PAD_C[1]))
    H = lerp(H, zp, 1 - smoothstep(PAD_FLAT_R, PAD_BLEND_R, dp))

    # --- river + east ravine carve
    dense = catmull(RIVER_CTRL)
    su, rx, ry = resample(dense, 1.0)
    Hb4 = box_blur(H, 4)
    s_head = float(su[np.argmin(np.hypot(rx - RAVINE_HEAD_CTRL[0], ry - RAVINE_HEAD_CTRL[1]))])
    rav = smoothstep(s_head, s_head + 3.0, su)
    depth = 1.0 + (RAVINE_DEPTH - 1.0) * rav
    bed_raw = sample(Hb4, rx, ry) - depth
    bed = np.minimum.accumulate(smooth1d(np.minimum.accumulate(bed_raw), 2))
    hw_u = 2.2 + 2.3 * smoothstep(s_head, s_head + 6, su)
    slope_u = 0.45 + 0.90 * smoothstep(s_head - 2, s_head + 6, su)
    rav_u = smoothstep(s_head, s_head + 6, su)

    rd, rs = polyline_dist(X, Y, rx, ry)
    rd_n = rd + (nz.fbm(X * 0.09, Y * 0.09, 3) - 0.5) * 2.4
    bed_p = np.interp(rs, su, bed)
    hw_p = np.interp(rs, su, hw_u)
    sl_p = np.interp(rs, su, slope_u)
    rv_p = np.interp(rs, su, rav_u)
    raw = np.maximum(0, rd_n - hw_p) * sl_p
    wall = terrace(raw, 3.2, 0.45 * rv_p)
    limit = 14 + 10 * rv_p
    w = 1 - smoothstep(limit - 6, limit, rd)
    carved = softmin(H, bed_p + wall, 1.0)
    H = lerp(H, carved, w)

    # --- frozen sinkhole where the river dies (karst hint for the Depths)
    dsk = np.hypot(X - SINK_C[0], Y - SINK_C[1])
    H = H - 9.0 * (1 - smoothstep(5.0, 11.0, dsk))

    # --- west pond bowl
    POND = (-70.0, -28.0, 9.0)
    pond_zb = float(sample(box_blur(H, 4), POND[0], POND[1])) - 1.6
    dpond = np.hypot(X - POND[0], Y - POND[1])
    H = H - 1.6 * (1 - smoothstep(POND[2] * 0.7, POND[2] * 1.35, dpond))

    # --- paths: graded, cut/fill, irregular edge
    Hb5 = box_blur(H, 5)
    path_d = np.full(H.shape, 1e9)
    path_geo = {}
    for name, pts in PATHS.items():
        pdn, pxs, pys = resample(catmull(pts), 1.0)
        z = smooth1d(sample(Hb5, pxs, pys), 4)
        z = smooth1d(limit_grade(z, PATH_GRADE), 3)
        d, s = polyline_dist(X, Y, pxs, pys)
        d = d + (nz.fbm(X * 0.12 + 5, Y * 0.12 + 2, 3) - 0.5) * 2.0
        fall = PATH_FALL * (2.2 if name == "north" else 1.0)   # wider cut shoulders on the mountain approach
        wgt = 1 - smoothstep(PATH_HALF_W, PATH_HALF_W + fall, d)
        H = lerp(H, np.interp(s, pdn, z), wgt)
        path_d = np.minimum(path_d, d)
        path_geo[name] = (pxs, pys, z)

    # re-assert the exact flat courtyard disc (path caps must not dent it)
    H = lerp(H, 0.0, 1 - smoothstep(COURTYARD_FLAT_R, COURTYARD_FLAT_R + 4, dc))

    # --- fine rubble noise, damped on paths / courtyard
    fine = (nz.fbm(X * 0.35, Y * 0.35, 3) - 0.5) * 0.5
    damp = smoothstep(0, 4, path_d) * smoothstep(COURTYARD_FLAT_R, COURTYARD_FLAT_R + 12, dc)
    H = H + fine * damp

    gy, gx = np.gradient(H, RES)
    _FIELD = dict(
        X=X, Y=Y, H=H, slope=np.hypot(gx, gy), edge_d=edge_d, path_d=path_d, river_d=rd,
        dc=dc, dp=dp, dsk=dsk, west=west, ring=ring,
        river=dict(s=su, x=rx, y=ry, bed=bed, hw=hw_u, s_head=s_head, rav=rav_u),
        paths=path_geo, pond=(POND[0], POND[1], POND[2], pond_zb), pad_z=zp, nz=nz)
    return _FIELD


def height_at(f, x, y):
    return float(sample(f["H"], x, y))


def is_clear(f, x, y, path=7.0, river=12.0, court=56.0, pad=12.0):
    """True if (x,y) avoids paths, river/ravine, the courtyard and the dungeon pad."""
    return (float(sample(f["path_d"], x, y)) > path and float(sample(f["river_d"], x, y)) > river
            and math.hypot(x, y) > court and math.hypot(x - PAD_C[0], y - PAD_C[1]) > pad
            and math.hypot(x - SINK_C[0], y - SINK_C[1]) > 14)


# ----------------------------------------------------------------------------
# BLENDER HELPERS (shared with the environment script)
# ----------------------------------------------------------------------------
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def get_coll(name):
    c = bpy.data.collections.get(name)
    if c is None:
        c = bpy.data.collections.new(name)
    try:
        bpy.context.scene.collection.children.link(c)
    except RuntimeError:
        pass
    return c


def make_mat(name, color="#808080", rough=0.9, metallic=0.0, vertex_colors=False,
             emission=None, emission_strength=0.0, double_sided=False):
    m = bpy.data.materials.get(name)
    if m:
        return m
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    def setin(keys, val):
        for k in keys:
            if k in bsdf.inputs:
                bsdf.inputs[k].default_value = val
                return
    if vertex_colors:
        vc = nt.nodes.new("ShaderNodeVertexColor")
        vc.layer_name = "Col"
        nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    else:
        c = hex_lin(color)
        setin(["Base Color"], (c[0], c[1], c[2], 1.0))
    setin(["Roughness"], rough)
    setin(["Metallic"], metallic)
    setin(["Specular IOR Level", "Specular"], 0.15)
    if emission:
        c = hex_lin(emission)
        setin(["Emission Color", "Emission"], (c[0], c[1], c[2], 1.0))
        setin(["Emission Strength"], emission_strength)
    m.use_backface_culling = not double_sided
    return m


def mesh_from(name, verts, faces, colors=None, smooth=False, material=None):
    me = bpy.data.meshes.new(name)
    me.from_pydata([tuple(map(float, v)) for v in verts], [], [tuple(map(int, f)) for f in faces])
    me.update()
    if colors is not None:
        ca = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
        rgba = np.ones((len(verts), 4))
        rgba[:, :3] = np.asarray(colors)
        ca.data.foreach_set("color", rgba.ravel())
        try:
            me.color_attributes.active_color = ca
        except Exception:
            pass
    me.polygons.foreach_set("use_smooth", [smooth] * len(me.polygons))
    if material:
        me.materials.append(material)
    return me


def new_obj(name, me, coll, loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    o = bpy.data.objects.new(name, me)
    o.location, o.rotation_euler, o.scale = loc, rot, scale
    coll.objects.link(o)
    return o


def new_empty(name, coll, loc, size=1.0, kind="ARROWS"):
    o = bpy.data.objects.new(name, None)
    o.empty_display_type = kind
    o.empty_display_size = size
    o.location = loc
    coll.objects.link(o)
    return o


def verify_glb(path):
    """Parse the GLB that was just written. Raises RuntimeError if it is missing, empty or corrupt."""
    if not os.path.isfile(path):
        raise RuntimeError("glTF export reported success but no file exists at %s" % path)
    size = os.path.getsize(path)
    if size < 200:
        raise RuntimeError("glTF export produced a %d-byte file at %s (empty)" % (size, path))
    with open(path, "rb") as fh:
        head = fh.read(20)
        if len(head) < 20 or head[:4] != b"glTF":
            raise RuntimeError("%s is not a valid GLB (bad magic bytes)" % path)
        jlen, jtype = struct.unpack("<II", head[12:20])
        if jtype != 0x4E4F534A:
            raise RuntimeError("%s has no JSON chunk" % path)
        doc = json.loads(fh.read(jlen).decode("utf-8"))
    nodes, meshes = doc.get("nodes", []), doc.get("meshes", [])
    if not nodes:
        raise RuntimeError("%s contains zero nodes - nothing was exported (is the selection empty?)" % path)
    return dict(
        size=size, nodes=len(nodes), meshes=len(meshes),
        col_nodes=sum(1 for n in nodes if str(n.get("name", "")).endswith(("-col", "-convcol"))),
        has_color=any("COLOR_0" in p.get("attributes", {}) for m in meshes for p in m.get("primitives", [])))


def export_glb(path, objs, expect_colors=True):
    """Export `objs` as one GLB. Options this Blender version does not know are dropped (and listed);
    the result is then verified on disk, and any failure stops the script with a clear message."""
    if not objs:
        raise RuntimeError("export_glb(%s): nothing to export (empty object list)" % path)
    if os.path.exists(path):
        os.remove(path)          # a stale file from an older run must never mask a failed export
    for o in bpy.context.scene.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    props = set(bpy.ops.export_scene.gltf.get_rna_type().properties.keys())
    want = dict(filepath=path, export_format="GLB", use_selection=True, export_apply=True,
                export_yup=True, export_materials="EXPORT", export_cameras=False,
                export_lights=False, export_normals=True, export_vertex_color="MATERIAL",
                export_colors=True, export_texcoords=False, export_extras=False)
    dropped = sorted(k for k in want if k not in props)
    if dropped and not getattr(export_glb, "_noted", False):
        export_glb._noted = True
        print("[export] note: Blender %s does not know glTF options %s - skipped" % (bpy.app.version_string, dropped))
    kwargs = {k: v for k, v in want.items() if k in props}
    try:
        result = bpy.ops.export_scene.gltf(**kwargs)
    except Exception as exc:     # last resort: bare minimum options
        print("[export] full option set failed (%s); retrying with minimal options" % exc)
        minimal = {k: want[k] for k in ("filepath", "export_format", "use_selection") if k in props}
        try:
            result = bpy.ops.export_scene.gltf(**minimal)
        except Exception as exc2:
            raise RuntimeError("glTF export failed on Blender %s: %s\n  Is the 'glTF 2.0 format' add-on enabled? "
                               "(Edit > Preferences > Add-ons)" % (bpy.app.version_string, exc2))
    if "FINISHED" not in result:
        raise RuntimeError("glTF export returned %s (not FINISHED) for %s" % (set(result), path))
    info = verify_glb(path)
    print("[export] %s (%d objects -> %d nodes, %d meshes, %d collision nodes, %.1f KB)"
          % (path, len(objs), info["nodes"], info["meshes"], info["col_nodes"], info["size"] / 1024))
    if info["nodes"] < len(objs):
        print("[export] WARNING: %d objects selected but only %d nodes written" % (len(objs), info["nodes"]))
    if expect_colors and not info["has_color"]:
        print("[export] WARNING: no COLOR_0 vertex colours in %s. Terrain/props will import flat grey. "
              "Blender 4.2+: needs export_vertex_color='MATERIAL' or 'ACTIVE'; older versions: export_colors=True."
              % os.path.basename(path))
    return info


def rock_mass(name, rng, radius, height, sides=9, layers=5, taper=0.55, lean=(0.0, 0.0),
              embed=2.5, palette=None, material=None):
    """Faceted, strata-ledged rock tower/boulder. Origin at base centre; bottom is embedded."""
    pal = palette or ("#3b3f47", "#6b6f77", "#d3dbe2")
    dark, light, snow = hex_lin(pal[0]), hex_lin(pal[1]), hex_lin(pal[2])
    ang = np.linspace(0, 2 * math.pi, sides, endpoint=False) + rng.uniform(-0.2, 0.2, sides)
    col_jit = rng.uniform(0.82, 1.18, sides)
    verts, cols, rings = [], [], []

    def ring(z, r, zr):
        idx = []
        lr = r * col_jit * (1 + rng.uniform(-0.07, 0.07, sides))
        for k in range(sides):
            x = math.cos(ang[k]) * lr[k] + lean[0] * z
            y = math.sin(ang[k]) * lr[k] + lean[1] * z
            verts.append((x, y, z))
            t = float(np.clip(zr * 0.75 + rng.uniform(0, 0.25), 0, 1))
            c = dark + (light - dark) * t
            if zr > 0.86:
                c = c + (snow - c) * min(1.0, (zr - 0.86) * 5)
            cols.append(c)
            idx.append(len(verts) - 1)
        rings.append(idx)

    ring(-embed, radius * 1.10, 0.0)
    r = radius
    for li in range(layers):
        t0 = li / layers
        zb = t0 * height
        zt = zb + (height / layers) * 0.78
        rb = r * rng.uniform(0.93, 1.07) if li else r
        rt = rb * 0.93
        ring(zb, rb * (1 - taper * t0 ** 1.3), t0)
        ring(zt, rt * (1 - taper * ((li + 0.78) / layers) ** 1.3), (li + 0.78) / layers)
        r = rt
    ring(height, radius * (1 - taper) * 0.45, 1.0)
    faces = []
    for a, b in zip(rings[:-1], rings[1:]):
        for k in range(sides):
            k2 = (k + 1) % sides
            faces.append((a[k], a[k2], b[k2], b[k]))
    top = rings[-1]
    verts.append((lean[0] * height, lean[1] * height, height * 1.02))
    cols.append(snow)
    c = len(verts) - 1
    for k in range(sides):
        faces.append((c, top[k], top[(k + 1) % sides]))
    return mesh_from(name, verts, faces, colors=cols, smooth=False, material=material)


# ----------------------------------------------------------------------------
# TERRAIN MESH + VERTEX COLOURS
# ----------------------------------------------------------------------------
def terrain_colors(f):
    nz, X, Y, H = f["nz"], f["X"], f["Y"], f["H"]
    C = {k: hex_lin(v) for k, v in dict(
        rock_d="#34383f", rock_m="#575c65", rock_l="#8a857a", ground="#6a675a",
        forest="#2b362e", moss="#475838", snow="#dde4ea", path="#a49b88",
        court="#86827a", bank="#2a2e35", violet="#5b3a7a").items()}
    slope = f["slope"]
    col = mix(C["ground"], C["forest"], f["west"] * 0.85)
    moss = smoothstep(0.55, 0.75, nz.fbm(X * 0.05 + 70, Y * 0.05, 4)) * 0.6
    col = mix(col, C["moss"], moss * (1 - smoothstep(0.3, 0.6, slope)))
    # frost patches + altitude snow
    frost = smoothstep(0.58, 0.74, nz.fbm(X * 0.035 + 9, Y * 0.035 + 33, 4)) * 0.75
    alt = smoothstep(34, 54, H)
    col = mix(col, C["snow"], np.clip(frost * (1 - f["west"] * 0.6) + alt * 0.9, 0, 1) * (1 - smoothstep(0.7, 1.1, slope)))
    # cliff strata
    band = 0.5 + 0.5 * np.sin(H * 1.6 + nz.fbm(X * 0.1, Y * 0.1, 3) * 6)
    rock = mix(mix(C["rock_d"], C["rock_m"], band), C["rock_l"], smoothstep(0.55, 0.8, band) * 0.4)
    col = mix(col, rock, smoothstep(0.55, 1.0, slope))
    # courtyard reserve: pale flagged-stone value block
    col = mix(col, C["court"], (1 - smoothstep(COURTYARD_FLAT_R - 3, COURTYARD_FLAT_R + 6, f["dc"])) * 0.8)
    # paths: lightest ground value
    col = mix(col, C["path"], (1 - smoothstep(PATH_HALF_W - 0.3, PATH_HALF_W + 1.4, f["path_d"])) * 0.92)
    # dark wet banks
    col = mix(col, C["bank"], (1 - smoothstep(3.0, 6.5, f["river_d"])) * 0.85)
    # subtle corruption seams: sinkhole, dungeon pad, a few courtyard-edge cracks
    seam = smoothstep(0.90, 0.95, nz.ridged(X * 0.07 + 5, Y * 0.07 + 61, 3))
    zone = np.clip((1 - smoothstep(10, 30, f["dsk"])) + (1 - smoothstep(14, 34, f["dp"])) * 0.8
                   + smoothstep(0.6, 0.8, nz.fbm(X * 0.02 + 200, Y * 0.02, 3)) * 0.25, 0, 1)
    col = mix(col, C["violet"], seam * zone)
    return col


def build_terrain_mesh(f, mat):
    X, Y, H = f["X"], f["Y"], f["H"]
    verts = np.column_stack([X.ravel(), Y.ravel(), H.ravel()])
    I, J = np.meshgrid(np.arange(N - 1), np.arange(N - 1))
    v00 = (J * N + I).ravel()
    v10, v01, v11 = v00 + 1, v00 + N, v00 + N + 1
    p = ((I + J) & 1).ravel() == 0
    t1 = np.column_stack([v00, v10, np.where(p, v11, v01)])
    t2 = np.column_stack([np.where(p, v00, v10), v11, v01])
    faces = np.vstack([t1, t2])
    cols = terrain_colors(f).reshape(-1, 3)
    return mesh_from("SanctuaryTerrainMesh", verts, faces, colors=cols, smooth=True, material=mat)


# ----------------------------------------------------------------------------
# ICE, WATERFALLS
# ----------------------------------------------------------------------------
def find_drops(bed, win=8, min_drop=2.8, skip=14):
    out, i = [], 0
    while i < len(bed) - win:
        if bed[i] - bed[i + win] >= min_drop:
            out.append((i, i + win))
            i += win + skip
        else:
            i += 1
    return out


def build_river_ice(f, mat, drops):
    r = f["river"]
    su, rx, ry, bed, hw = r["s"], r["x"], r["y"], r["bed"], r["hw"]
    skip = np.zeros(len(su), bool)
    for a, b in drops:
        skip[a:b] = True
    tx = np.gradient(rx)
    ty = np.gradient(ry)
    L = np.hypot(tx, ty) + 1e-9
    nx, ny = -ty / L, tx / L
    wd = hw * 0.92
    z = bed + 0.5
    verts = []
    for i in range(len(su)):
        verts.append((rx[i] + nx[i] * wd[i], ry[i] + ny[i] * wd[i], z[i]))
        verts.append((rx[i] - nx[i] * wd[i], ry[i] - ny[i] * wd[i], z[i]))
    faces = []
    for i in range(len(su) - 1):
        if skip[i] and skip[i + 1]:
            continue
        a, b, c, d = 2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2
        faces.append((a, b, c, d))
    col = np.tile(hex_lin("#b4cfdc"), (len(verts), 1))
    return mesh_from("RiverIceMesh", verts, faces, colors=None, smooth=True, material=mat)


def build_waterfall(f, mat, rng, i0, i1, idx):
    r = f["river"]
    rx, ry, bed, hw = r["x"], r["y"], r["bed"], r["hw"]
    ax, ay, az = rx[i0], ry[i0], bed[i0] + 0.5
    bx, by, bz = rx[i1], ry[i1], bed[i1] + 0.5
    w = hw[(i0 + i1) // 2] * 0.85
    dx, dy = bx - ax, by - ay
    L = math.hypot(dx, dy) + 1e-9
    fx, fy = dx / L, dy / L          # flow dir
    nx, ny = -fy, fx
    U, V = 9, 11
    verts, faces = [], []
    for vj in range(V):
        t = vj / (V - 1)
        for ui in range(U):
            u = ui / (U - 1) * 2 - 1
            bulge = 0.9 * math.sin(math.pi * min(1.0, t * 1.1)) * (1 - u * u * 0.6)
            rib = 0.22 * math.sin(u * math.pi * 4.0 + idx) + rng.uniform(-0.06, 0.06)
            half = w * (1 - 0.12 * t)
            px = ax + dx * t + nx * u * half + fx * (bulge + rib)
            py = ay + dy * t + ny * u * half + fy * (bulge + rib)
            pz = az + (bz - az) * (t ** 0.9) + 0.35 + 0.15 * math.sin(u * 7 + t * 5)
            if vj == V - 1:
                pz -= rng.uniform(0.0, 0.8) * (ui % 2)    # icicle fringe at the base
            verts.append((px, py, pz))
    for vj in range(V - 1):
        for ui in range(U - 1):
            a = vj * U + ui
            faces.append((a, a + 1, a + U + 1, a + U))
    # ensure faces point away from the cliff (flow side): flip if needed
    p0, p1, p2 = [np.array(verts[k]) for k in faces[0][:3]]
    if np.dot(np.cross(p1 - p0, p2 - p0), np.array([fx, fy, 0])) < 0:
        faces = [tuple(reversed(fc)) for fc in faces]
    return mesh_from("WaterfallMesh_%02d" % idx, verts, faces, smooth=True, material=mat)


def build_ice_disc(name, cx, cy, z, radius, rng, mat):
    seg = 24
    ang = np.linspace(0, 2 * math.pi, seg, endpoint=False)
    rr = radius * (1 + 0.14 * np.sin(ang * 3 + rng.uniform(0, 6)) + rng.uniform(-0.05, 0.05, seg))
    verts = [(cx, cy, z + 0.05)] + [(cx + math.cos(a) * r, cy + math.sin(a) * r, z) for a, r in zip(ang, rr)]
    faces = [(0, 1 + k, 1 + (k + 1) % seg) for k in range(seg)]
    return mesh_from(name, verts, faces, smooth=True, material=mat)


# ----------------------------------------------------------------------------
# CLIFF FORMATIONS
# ----------------------------------------------------------------------------
def foot_min(f, x, y, r):
    pts = [(x + r * math.cos(a), y + r * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 6, endpoint=False)]
    return min([height_at(f, x, y)] + [height_at(f, px, py) for px, py in pts])


def place_formations(f, rng, count=34):
    placed = []
    def ok(x, y, r):
        if not is_clear(f, x, y, path=7 + r * 0.6, river=10 + r, court=54, pad=10):
            return False
        return all(math.hypot(x - px, y - py) > (r + pr) * 1.3 for px, py, pr in placed)
    tries = 0
    while len(placed) < count and tries < 8000:
        tries += 1
        x, y = rng.uniform(-122, 122), rng.uniform(-112, 122)
        ed = float(sample(f["edge_d"], x, y))
        if not (0.70 < ed < 1.02):
            continue
        r = rng.uniform(3.5, 9.0)
        if ok(x, y, r):
            placed.append((x, y, r))
    return placed


SPECIAL_FORMATIONS = [   # name, x, y, radius, height, lean_x, lean_y
    ("Cliff_DungeonFlank_W", -17, -93, 7.0, 30, 0.04, 0.0),
    ("Cliff_DungeonFlank_E", 17, -93, 6.5, 26, -0.05, 0.0),
    ("Cliff_ForestGate_N", -58, 15, 3.8, 11, 0.0, -0.06),
    ("Cliff_ForestGate_S", -60, -4, 4.2, 13, 0.0, 0.05),
    ("Cliff_NorthSpire_W", -15, 72, 4.6, 26, 0.03, 0.02),
    ("Cliff_NorthSpire_E", 16, 90, 5.2, 30, -0.03, 0.0),
]


# ----------------------------------------------------------------------------
# MAIN
# ----------------------------------------------------------------------------
def main():
    t0 = time.time()
    out = get_out_dir()
    rng = np.random.RandomState(SEED + 1)
    f = build_heightfield()
    print("[terrain] heightfield %dx%d  z=[%.1f, %.1f]  (%.1fs)" % (N, N, f["H"].min(), f["H"].max(), time.time() - t0))

    reset_scene()
    c_ter, c_wat, c_cli, c_mrk = (get_coll("Sanctuary_Terrain"), get_coll("Sanctuary_Water"),
                                  get_coll("Sanctuary_Cliffs"), get_coll("Sanctuary_Markers"))
    m_ter = make_mat("MAT_Terrain_Ground", vertex_colors=True, rough=0.96)
    m_rock = make_mat("MAT_Cliff_Rock", vertex_colors=True, rough=0.92)
    m_ice = make_mat("MAT_Ice_Frozen", color="#a9c8d8", rough=0.18, emission="#2f4c5c", emission_strength=0.35, double_sided=True)
    exports = []

    exports.append(new_obj("SanctuaryTerrain-col", build_terrain_mesh(f, m_ter), c_ter))

    # frozen river + waterfalls
    drops = find_drops(f["river"]["bed"])
    print("[terrain] waterfalls:", drops)
    exports.append(new_obj("RiverIce-col", build_river_ice(f, m_ice, drops), c_wat))
    for k, (a, b) in enumerate(drops):
        exports.append(new_obj("FrozenWaterfall_%02d" % k, build_waterfall(f, m_ice, rng, a, b, k), c_wat))

    # frozen sinkhole + west pond
    sink_z = float(sample(f["H"], SINK_C[0], SINK_C[1])) + 0.6
    exports.append(new_obj("FrozenSinkholeIce-col", build_ice_disc("SinkholeIceMesh", SINK_C[0], SINK_C[1], sink_z, 7.0, rng, m_ice), c_wat))
    px, py, pr, pzb = f["pond"]
    exports.append(new_obj("FrozenPondIce-col", build_ice_disc("PondIceMesh", px, py, pzb + 0.55, pr * 0.78, rng, m_ice), c_wat))

    # cliff formations
    n_form = 0
    for (x, y, r) in place_formations(f, rng):
        h = r * rng.uniform(1.6, 3.8)
        z = foot_min(f, x, y, r)
        me = rock_mass("CliffMesh_%02d" % n_form, rng, r, h, sides=int(rng.randint(8, 12)), layers=int(rng.randint(4, 7)),
                       taper=rng.uniform(0.35, 0.7), lean=(rng.uniform(-0.06, 0.06), rng.uniform(-0.06, 0.06)), material=m_rock)
        exports.append(new_obj("Cliff_%02d-col" % n_form, me, c_cli, loc=(x, y, z), rot=(0, 0, rng.uniform(0, 6.28))))
        n_form += 1
    for (name, x, y, r, h, lx, ly) in SPECIAL_FORMATIONS:
        if not is_clear(f, x, y, path=r + 3.5, river=8, court=50, pad=0):
            print("[terrain] WARNING special formation %s skipped (blocks a path)" % name)
            continue
        me = rock_mass(name + "Mesh", rng, r, h, sides=10, layers=6, taper=0.55, lean=(lx, ly), material=m_rock)
        exports.append(new_obj(name + "-col", me, c_cli, loc=(x, y, foot_min(f, x, y, r))))
    print("[terrain] cliff formations: %d + specials" % n_form)

    # layout markers for Phase 2 / Codex
    rv = f["river"]
    k12 = int(np.argmin(np.abs(rv["y"] - 12)))
    ravine_xy = (float(rv["x"][k12]), 12.0)
    markers = {
        "MARKER_Spawn_Default": (SPAWN[0], SPAWN[1], 1.0, "default player spawn, north rim of courtyard"),
        "MARKER_Courtyard_Center": (0.0, 0.0, COURTYARD_FLAT_R, "flat reserved disc for Phase 2 ruined courtyard"),
        "MARKER_Forest_West": (FOREST_C[0], FOREST_C[1], 32.0, "west forest exploration area"),
        "MARKER_Aqueduct_Ravine_East": (ravine_xy[0], ravine_xy[1], 14.0, "ravine centre; aqueduct spans E-W (~22m lip to lip)"),
        "MARKER_North_Approach": (2.0, 122.0, 8.0, "top of north switchback path / mountain pass"),
        "MARKER_Dungeon_Entrance_South": (PAD_C[0], PAD_C[1] - 8, PAD_FLAT_R, "flat pad; cliff wall behind (south)"),
        "MARKER_Frozen_Sinkhole": (SINK_C[0], SINK_C[1], 7.0, "river terminus; future karst link"),
    }
    layout = {"coordinate_note": "Blender: +X east, +Y north, Z up. Godot: x=x, y=z, z=-y.", "size_m": SIZE, "markers": {}}
    for name, (x, y, rad, note) in markers.items():
        z = height_at(f, x, y)
        exports.append(new_empty(name, c_mrk, (x, y, z), size=rad, kind="CIRCLE" if rad > 5 else "ARROWS"))
        layout["markers"][name] = {"blender": [x, y, z], "godot": [x, z, -y], "radius": rad, "note": note}
    layout["paths"] = {k: [[float(a), float(b), float(c)] for a, b, c in zip(v[0][::6], v[1][::6], v[2][::6])] for k, v in f["paths"].items()}
    with open(os.path.join(out, "sanctuary_layout.json"), "w") as fh:
        json.dump(layout, fh, indent=1)

    export_glb(os.path.join(out, "sanctuary_terrain.glb"), exports)
    print("[terrain] done in %.1fs -> %s" % (time.time() - t0, out))


if __name__ == "__main__":
    main()