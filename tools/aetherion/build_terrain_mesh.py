"""Aetherion's visible rock: takes the height map (which stays the only source of collision), refines the
steep faces and pushes them out and in with the relief of our own scanned cliffs, so mountains have
ledges, clefts and overhangs. Walkable ground, shelf edges and the feet of cliffs are left where they are.

  python tools/aetherion/build_terrain_mesh.py

Writes assets/environments/aetherion/aeth_terrain.glb: one mesh per 44 m chunk. COLOR = paving, wet,
corruption, turf. UV = (occlusion, rock kind on faces / cut paving on flats). UV2 = the undisplaced face's x and z normal."""
import json, os, struct
import numpy as np
from PIL import Image
from scipy import ndimage as nd
HERE = os.path.dirname(os.path.abspath(__file__))
A = os.path.join(HERE, "..", "..", "assets", "environments", "aetherion")
X0, Z0, NX, NZ, CELL = 128, -210, 485, 421, 44
OPEN = [(472, -15, 7, 10), (539, -15, 10, 10), (365, -141, 18, 18), (320, 17, 6, 6), (299, -112, 6, 8), (481, 59, 6, 6)]
STILL = [(460, 486, -36, 16), (316, 331, 8, 32), (296, 308, -116, -100)]      # masonry is let into the rock here
TILE_A, TILE_B, GAIN = 15.0, 21.0, 1.75

h8 = np.asarray(Image.open(os.path.join(A, "aeth_height.png")).convert("RGB")).astype(np.float64)
H = -40 + (h8[..., 0] * 256 + h8[..., 1]) / 65535 * 280
m8 = np.asarray(Image.open(os.path.join(A, "aeth_mask.png")).convert("RGB")).astype(np.float64) / 255
VC = np.dstack([h8[..., 2] / 255, m8]); safe = np.asarray(Image.open(os.path.join(A, "aeth_safe.png")).convert("L")) > 127
rel = np.load(os.path.join(HERE, "rock_relief.npz"))

def ss(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def grid(F, x, z, order=1):
    return nd.map_coordinates(F, [np.clip(z - Z0, 0, NZ - 1), np.clip(x - X0, 0, NX - 1)], order=order, mode="nearest")
_t = np.random.RandomState(9).rand(128, 128)
def vn(u, v):
    i, j = np.floor(u).astype(int), np.floor(v).astype(int); f, g = u - i, v - j; f = f * f * (3 - 2 * f); g = g * g * (3 - 2 * g)
    q = lambda a, b: _t[(i + a) & 127, (j + b) & 127]
    return (q(0, 0) * (1 - f) + q(1, 0) * f) * (1 - g) + (q(0, 1) * (1 - f) + q(1, 1) * f) * g

# broad direction of every face, from a softened copy
Hs = nd.gaussian_filter(H, 1.6); gz, gx = np.gradient(Hs)
steep = np.hypot(gx, gz)
dist = nd.distance_transform_edt(~safe)
hs = np.where(safe, H, -1e6); hi = nd.maximum_filter(hs, 9); lo = nd.minimum_filter(np.where(safe, H, 1e6), 9)
still = np.ones(H.shape)
zz, xx = np.mgrid[0:NZ, 0:NX]; xx = xx + X0; zz = zz + Z0
for ox, oz, w, d in OPEN:
    q = np.hypot(np.maximum(np.maximum(ox - xx, xx - ox - w), 0), np.maximum(np.maximum(oz - zz, zz - oz - d), 0)); still = np.minimum(still, ss(2, 9, q))
for a, b, c, d in STILL:
    q = np.hypot(np.maximum(np.maximum(a - xx, xx - b), 0), np.maximum(np.maximum(c - zz, zz - d), 0)); still = np.minimum(still, ss(0, 6, q))
still = np.minimum(still, ss(129, 134, xx))

V = np.stack([xx.ravel().astype(float), H.ravel(), zz.ravel().astype(float)], 1)
i = (np.arange(NZ - 1)[:, None] * NX + np.arange(NX - 1)).ravel()
cx, cz = xx[:-1, :-1].ravel(), zz[:-1, :-1].ravel(); keep = np.ones(len(i), bool)
for ox, oz, w, d in OPEN: keep &= ~((cx >= ox) & (cx < ox + w) & (cz >= oz) & (cz < oz + d))
i = i[keep]
# quads split along the diagonal that bends least
da = np.abs(V[i, 1] - V[i + NX + 1, 1]); db = np.abs(V[i + 1, 1] - V[i + NX, 1]); s = (da < db)[:, None]
T = np.concatenate([np.where(s, np.stack([i, i + 1, i + NX + 1], 1), np.stack([i, i + 1, i + NX], 1)),
                    np.where(s, np.stack([i, i + NX + 1, i + NX], 1), np.stack([i + 1, i + NX + 1, i + NX], 1))])
def want(m):
    return 1.7 + 2.0 * ss(18, 80, grid(dist, m[:, 0], m[:, 2])) + 3.0 * ss(28, 12, m[:, 1])     # below the cloud: coarse
for _ in range(7):
    E = np.sort(np.concatenate([T[:, [0, 1]], T[:, [1, 2]], T[:, [2, 0]]]), 1)
    key = E[:, 0] * len(V) + E[:, 1]; u, inv = np.unique(key, return_inverse=True)
    ea, eb = u // len(V), u % len(V); mid = (V[ea] + V[eb]) / 2; ln = np.linalg.norm(V[ea] - V[eb], axis=1)
    sp = ln > want(mid) * 1.45
    if not sp.any(): break
    idx = np.full(len(u), -1); idx[sp] = len(V) + np.arange(sp.sum()); V = np.concatenate([V, mid[sp]])
    n = len(T); e = idx[inv].reshape(3, n).T                       # midpoint of ab, bc, ca or -1
    ln3 = ln[inv].reshape(3, n).T; c = (e >= 0).sum(1); out = [T[c == 0]]
    t3, m3 = T[c == 3], e[c == 3]
    out += [np.stack([t3[:, 0], m3[:, 0], m3[:, 2]], 1), np.stack([m3[:, 0], t3[:, 1], m3[:, 1]], 1), np.stack([m3[:, 2], m3[:, 1], t3[:, 2]], 1), m3]
    for k in range(3):
        q = (c == 1) & (e[:, k] >= 0); a, b, o = T[q, k], T[q, (k + 1) % 3], T[q, (k + 2) % 3]; m = e[q, k]
        out += [np.stack([a, m, o], 1), np.stack([m, b, o], 1)]
        q = (c == 2) & (e[:, k] < 0); a, b, o = T[q, k], T[q, (k + 1) % 3], T[q, (k + 2) % 3]; mb, ma = e[q, (k + 1) % 3], e[q, (k + 2) % 3]
        out += [np.stack([ma, mb, o], 1), np.stack([a, b, mb], 1), np.stack([a, mb, ma], 1)]
    T = np.concatenate(out)
print("refined", len(V), "verts", len(T), "tris")

x, y, z = V.T
nx, nz = -grid(gx, x, z), -grid(gz, x, z); st = np.hypot(nx, nz); nx, nz = nx / np.maximum(st, 1e-6), nz / np.maximum(st, 1e-6)
wx, wz = np.abs(nx) ** 4, np.abs(nz) ** 4; wx, wz = wx / (wx + wz + 1e-9), wz / (wx + wz + 1e-9)
kind = ss(.46, .56, vn(x / 47 + 3, z / 47 + y / 90) * .7 + vn(x / 19, z / 19) * .3)
def relief(k, tile):
    R = rel[k]; n = R.shape[0]
    f = lambda u: nd.map_coordinates(R, [(-y / tile * n) % n, (u / tile * n) % n], order=1, mode="wrap") * (tile / float(rel[k + "_m"]))
    return f(-z * np.sign(nx)) * wx + f(x * np.sign(nz)) * wz
CITY = [(324, 412, -88, 34), (336, 412, -176, -88), (440, 478, -34, 14), (146, 184, -30, 20), (206, 242, -32, 24), (506, 584, -48, 28), (466, 502, 44, 80)]
civic = np.zeros(len(V))
for a, b, c, d in CITY: civic = np.maximum(civic, ((x >= a) & (x <= b) & (z >= c) & (z <= d)).astype(float))
D = relief("aeth_rock_a", TILE_A) * (1 - kind) + relief("aeth_rock_b", TILE_B) * kind
hv, lv = grid(hi, x, z, 0), grid(lo, x, z, 0)
hold = np.where(hv > -1e5, ss(.3, 3.2, np.abs(y - hv)), 1) * np.where(lv < 1e5, ss(.5, 4.5, np.abs(y - lv)), 1)
near = grid(safe.astype(float), x, z); hold *= 1 - np.clip(near, 0, 1) * (np.abs(y - hv) < 1.5)
amp = ss(.9, 2.2, st) * hold * grid(still, x, z)
beds = (vn(y / 5.5 + vn(x / 31, z / 31) * 3, x / 90) - .5) * 2.2                 # some beds stand out as a whole
away = ss(22, 70, grid(dist, x, z))                                              # mountains: great beds and clefts, less rubble
big = relief("aeth_rock_a", 58.0) * .95
D = np.clip(D * GAIN * (1 - .62 * away) + beds * (1 + away) + big * away, -3.0 - 4 * away, 3.0 + 3 * away) * amp
# rooms let into the rock: (centre x, floor, centre z, half width, height, half depth). The relief must not come through their walls.
ROOMS = [(332.4, 65.9, 18.6, 7.8, 7.0, 6.0), (292.6, 65.4, -121.2, 12.6, 6.0, 5.4), (302, 65.4, -110, 3.6, 9.0, 8.0), (392, 93.1, -78.6, 7.2, 8.0, 5.6),
	(499, 84, -33.4, 9.6, 10.0, 9.0), (512.6, 84, -37.8, 5.0, 6.5, 4.2), (499, 84, 13, 9.6, 10.0, 8.6), (374, 97, -132, 23.0, 12.0, 23.0)]
inside = np.zeros(len(V), bool)
for a, f, c, hx, hh, hz in ROOMS:
    d = np.sqrt(np.maximum(np.abs(x - a) - hx, 0) ** 2 + np.maximum(np.abs(z - c) - hz, 0) ** 2 + np.maximum(np.abs(y - f - hh / 2) - hh / 2, 0) ** 2)
    D *= ss(2.2, 7.0, d); inside |= d <= 0
print("undisplaced verts inside rooms", [int(((np.abs(x - a) < hx - 1) & (np.abs(z - c) < hz - 1) & (y > f + .6) & (y < f + hh - 1.6)).sum()) for a, f, c, hx, hh, hz in ROOMS])
P = V + np.stack([nx * D, .22 * np.abs(D) * np.sign(D), nz * D], 1)
P[(x <= X0) | (x >= X0 + NX - 1) | (z <= Z0) | (z >= Z0 + NZ - 1)] = V[(x <= X0) | (x >= X0 + NX - 1) | (z <= Z0) | (z >= Z0 + NZ - 1)]
fn = np.cross(P[T[:, 1]] - P[T[:, 0]], P[T[:, 2]] - P[T[:, 0]]); flip = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]])[:, 1] < 0
T[flip] = T[flip][:, ::-1]; fn[flip] *= -1
N = np.stack([np.bincount(T.ravel(), np.repeat(fn[:, q], 3), len(V)) for q in range(3)], 1); N /= np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-9)
# occlusion: under surrounding rock, and in the relief's hollows
occ = sum(np.clip((grid(nd.gaussian_filter(H, s0), x, z) - y) / (s0 * 2.4), 0, 1) * w for s0, w in ((3, .28), (9, .34), (24, .28)))
ao = np.clip(1 - occ - np.clip(-D, 0, 2) * .16 + np.clip(D, 0, 2) * .04, .18, 1)
C = np.stack([grid(VC[..., q], x, z) for q in range(4)], 1)
print("displaced max", np.abs(D).max(), "share", (np.abs(D) > .1).mean(), "near walk max", np.abs(D[near > .9]).max())

# ------------------------------------------------------------------ write
kind = civic + (kind - civic) * ss(.45, 1.0, st)
cen = V[T].mean(1); cid = np.clip((cen[:, 2] - Z0) // CELL, 0, None).astype(int) * 100 + np.clip((cen[:, 0] - X0) // CELL, 0, None).astype(int)
blob = bytearray(); acc = []; views = []; meshes = []; nodes = []
def put(a, ctype, typ, target, norm=False, mm=False):
    while len(blob) % 4: blob.append(0)
    views.append({"buffer": 0, "byteOffset": len(blob), "byteLength": a.nbytes, "target": target}); blob.extend(a.tobytes())
    d = {"bufferView": len(views) - 1, "componentType": ctype, "count": len(a) if typ != "SCALAR" else a.size, "type": typ}
    if norm: d["normalized"] = True
    if mm: d["min"] = a.min(0).tolist(); d["max"] = a.max(0).tolist()
    acc.append(d); return len(acc) - 1
for c in np.unique(cid):
    t = T[cid == c]; used, ix = np.unique(t, return_inverse=True); f = np.float32
    # vertex order that keeps neighbours together
    at = {"POSITION": put(P[used].astype(f), 5126, "VEC3", 34962, mm=True), "NORMAL": put(N[used].astype(f), 5126, "VEC3", 34962),
          "TEXCOORD_0": put(np.stack([ao, kind], 1)[used].astype(f), 5126, "VEC2", 34962), "TEXCOORD_1": put(np.stack([nx * ss(.5, 1.2, st), nz * ss(.5, 1.2, st)], 1)[used].astype(f), 5126, "VEC2", 34962),
          "COLOR_0": put(np.clip(C[used] * 255 + .5, 0, 255).astype(np.uint8), 5121, "VEC4", 34962, norm=True)}
    k = put(ix.reshape(-1).astype(np.uint32), 5125, "SCALAR", 34963)
    meshes.append({"name": "rock_%04d" % c, "primitives": [{"attributes": at, "indices": k, "material": 0}]}); nodes.append({"mesh": len(meshes) - 1, "name": "rock_%04d" % c})
while len(blob) % 4: blob.append(0)
g = {"asset": {"version": "2.0"}, "scene": 0, "scenes": [{"nodes": list(range(len(nodes)))}], "nodes": nodes, "meshes": meshes, "materials": [{"name": "aeth_ground"}],
     "accessors": acc, "bufferViews": views, "buffers": [{"byteLength": len(blob)}]}
j = json.dumps(g).encode(); j += b" " * (-len(j) % 4)
with open(os.path.join(A, "aeth_terrain.glb"), "wb") as fo:
    fo.write(struct.pack("<III", 0x46546C67, 2, 28 + len(j) + len(blob)) + struct.pack("<II", len(j), 0x4E4F534A) + j + struct.pack("<II", len(blob), 0x004E4942) + blob)
print("chunks", len(meshes), "MB %.1f" % (len(blob) / 1e6))
