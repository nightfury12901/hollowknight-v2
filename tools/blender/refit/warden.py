"""The Astral Warden, from ReginaCachoa's European Dragon (Sketchfab, CC BY 4.0; the download itself is never changed).
The body, skeleton and its own five clips are kept. This file repaints it (ivory, pale gold, deep blue, starlight), adds a
sprung collar, and poses the moves a boss needs on the same bones: numpy forward kinematics with planted feet, baked at 24 fps.
  blender -b --factory-startup --python tools/blender/refit/warden.py -- [clip,clip]      (no list: everything, and export)
Writes assets/characters/cast/sky_dragon_v3.glb. The model faces +Y here, -Z in Godot."""
import bpy, sys, os, math, re
import numpy as np
from mathutils import Matrix
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.abspath(os.path.join(HERE, "..", "..", "..")); SRC = os.path.join(ROOT, "..", "megascans_inbox", "unpacked", "european_dragon", "scene.gltf"); OUT = os.path.join(ROOT, "assets/characters/cast/sky_dragon_v3.glb")
K = 8.5; only = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=SRC); S = bpy.context.scene; S.render.fps = 24
arm = next(o for o in bpy.data.objects if o.type == "ARMATURE"); meshes = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Ico")]
for t in arm.animation_data.nla_tracks: t.mute = True
T = np.diag([-K, -K, K, 1.]); PB = arm.pose.bones; short = {}
for b in PB:
    n = re.sub(r"_0*\d+$", "", b.name).replace("DEF-", ""); short[b.name] = n if n not in short.values() else n + "'"
NM = [b.name for b in PB]; N = [short[n] for n in NM]; ID = {n: i for i, n in enumerate(N)}; PAR = [ID[short[b.parent.name]] if b.parent else -1 for b in PB]; nb = len(N)


def world():
    A = np.array(arm.matrix_world); M = np.empty((nb, 4, 4))
    for i, b in enumerate(PB): M[i] = T @ A @ np.array(b.matrix)
    M[:, :3, :3] /= np.linalg.norm(M[:, :3, :3], axis=1, keepdims=True); return M


SRCS = {}
for c, step in (("Idle Stand", 4), ("Idle Sit", 4), ("Walk", 1), ("Fly", 2)):
    A = bpy.data.actions[c]; arm.animation_data.action = A; arm.animation_data.action_slot = A.slots[0]; L = []
    for f in range(int(A.frame_range[0]), int(A.frame_range[1]) + 1, step): S.frame_set(f); L.append(world())
    SRCS[c] = np.array(L)
arm.animation_data.action = None; arm.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
# ---- bring mesh and skeleton to our size and facing, for good
AW = np.array(arm.matrix_world); arm.parent = None; TA = Matrix((T @ AW).tolist())
for o in meshes: o.parent = None; o.matrix_world = Matrix.Identity(4); o.data.transform(TA); o.parent = arm; o.matrix_parent_inverse = Matrix.Identity(4)
arm.data.transform(TA); arm.matrix_world = Matrix.Identity(4)
for o in [o for o in bpy.data.objects if o is not arm and o not in meshes]: bpy.data.objects.remove(o)
bpy.context.view_layer.update(); REST = np.array([np.array(b.matrix_local) for b in arm.data.bones]); RI = np.linalg.inv(REST)
STAND = SRCS["Idle Stand"]; I0 = STAND[0]


def qm(R):      # matrices -> quaternions (wxyz)
    from mathutils import Matrix as M3
    return np.array([M3(r.tolist()).to_quaternion()[:] for r in R])
def mq(q):
    w, x, y, z = (q / np.linalg.norm(q, axis=-1, keepdims=True)).T; return np.stack([1 - 2 * (y * y + z * z), 2 * (x * y - w * z), 2 * (x * z + w * y), 2 * (x * y + w * z), 1 - 2 * (x * x + z * z), 2 * (y * z - w * x), 2 * (x * z - w * y), 2 * (y * z + w * x), 1 - 2 * (x * x + y * y)], -1).reshape(-1, 3, 3)
def local(M):
    L = M.copy()
    for i, p in enumerate(PAR):
        if p >= 0: L[i] = np.linalg.inv(M[p]) @ M[i]
    return qm(L[:, :3, :3]), L[:, :3, 3].copy()
LOC = {c: [local(m) for m in s] for c, s in SRCS.items()}
def at(c, f):   # a source clip at phase f (0..1, wraps)
    s = LOC[c]; n = len(s) - 1; x = (f % 1.0) * n; i = int(x); return mix(s[i], s[min(i + 1, n)], np.full(nb, x - i))
def mix(a, b, w):
    qa, ta = a; qb, tb = b; d = np.sum(qa * qb, 1, keepdims=True); qb = np.where(d < 0, -qb, qb); w = w[:, None]; q = qa * (1 - w) + qb * w; return q / np.linalg.norm(q, axis=1, keepdims=True), ta * (1 - w) + tb * w
G = lambda rx: np.array([bool(re.match(rx, n)) for n in N], float)
WL, WR = G(r"(Wing|Shoulder).*\.L"), G(r"(Wing|Shoulder).*\.R"); TAIL = G(r"tail"); NECK = G(r"neck|Teeth|Bone|eye|lid"); ARMS = G(r"(collar|upper_arm|forearm)") ; LEGS = G(r"(Hip|thigh|shin|foot|toe)")
fi = [i for i, n in enumerate(N) if re.match(r"Finger|palm", n)]
for i in fi:
    p = PAR[i]
    while N[p].startswith(("Finger", "palm")): p = PAR[p]
    (ARMS if N[p].startswith("forearm") else LEGS)[i] = 1
def rot(ax, deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a); x, y, z = ax; C = 1 - c; return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s], [y * x * C + z * s, c + y * y * C, y * z * C - x * s], [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])
X, Y, Z = np.eye(3)
def between(a, b):
    a = a / np.linalg.norm(a); b = b / np.linalg.norm(b); v = np.cross(a, b); s = np.linalg.norm(v); c = a @ b
    if s < 1e-6: return np.eye(3)
    return rot(v / s, math.degrees(math.atan2(s, c)))
def part(R, w):
    a = math.acos(max(-1, min(1, (np.trace(R) - 1) / 2)))
    if a < 1e-5: return np.eye(3)
    v = np.array([R[2, 1] - R[1, 2], R[0, 2] - R[2, 0], R[1, 0] - R[0, 1]]); n = np.linalg.norm(v); return np.eye(3) if n < 1e-6 else rot(v / n, math.degrees(a * w))
def aim(az, el): az, el = math.radians(az), math.radians(el); return np.array([-math.sin(az) * math.cos(el), math.cos(az) * math.cos(el), math.sin(el)])
NK = [ID[n] for n in ("neck", "neck.001", "neck.002", "neck.003")]; HEAD = ID["neck.004"]; JAW = ID["Bone"]; SP = [ID[f"Spine.00{i}"] for i in range(1, 6)]; TL = [ID["tail"]] + [ID[f"tail.{i:03d}"] for i in range(1, 17)]
LEG = {"fl": ("upper_arm.L", "forearm.L", "forearm.L.002"), "fr": ("upper_arm.R", "forearm.R", "forearm.R.002"), "hl": ("thigh.L", "shin.L", "foot.L"), "hr": ("thigh.R", "shin.R", "foot.R")}; LEG = {k: [ID[x] for x in v] for k, v in LEG.items()}
KIDS = [[j for j in range(nb) if any(True for _ in [0] if (lambda q: (lambda f: f(f, q))(lambda f, q: q == i or (q >= 0 and f(f, PAR[q]))))(j))] for i in range(nb)]
jt = I0[ID["Bone.002"]]; JL = np.linalg.norm(arm.data.bones[NM[ID["Bone.002"]]].tail_local - arm.data.bones[NM[ID["Bone.002"]]].head_local); SN = np.linalg.inv(I0[HEAD])[:3, :3] @ ((jt[:3, 3] + jt[:3, 1] * JL) - I0[HEAD][:3, 3]); SN /= np.linalg.norm(SN)
SUB = {i: np.array(KIDS[i]) for i in range(nb)}
def turn(M, i, R, piv=None):
    s = SUB[i]; p = M[i, :3, 3].copy() if piv is None else piv; M[s, :3, :3] = R @ M[s, :3, :3]; M[s, :3, 3] = (M[s, :3, 3] - p) @ R.T + p


def pose(base, P):
    """base: (quats, offsets); P: what this frame asks for. Angles in degrees, metres in model units."""
    g = lambda k, d=0.: P.get(k, d); q, t = base; R = mq(q); M = np.zeros((nb, 4, 4)); M[:, 3, 3] = 1
    for i, p in enumerate(PAR):
        if p < 0: M[i, :3, :3] = R[i]; M[i, :3, 3] = t[i]
        else: M[i, :3, :3] = M[p, :3, :3] @ R[i]; M[i, :3, 3] = M[p, :3, :3] @ t[i] + M[p, :3, 3]
    feet0 = {k: M[v[2]].copy() for k, v in LEG.items()}; hip = M[ID["Spine"], :3, 3].copy()
    if "hip" in P: M[1:, :3, 3] += np.array(P["hip"]) - hip; hip = np.array(P["hip"], float)
    piv = np.array([0, hip[1] + g("pivot", 1.5), hip[2]]); B = rot(Z, g("yaw")) @ rot(X, g("pitch")) @ rot(Y, g("roll")); M[1:, :3, :3] = B @ M[1:, :3, :3]; M[1:, :3, 3] = (M[1:, :3, 3] - piv) @ B.T + piv + np.array([g("x"), g("y"), g("z")])
    for i in SP: turn(M, i, rot(X, g("arch") / 5) @ rot(Z, g("twist") / 5) @ rot(Y, g("bank") / 5))
    n = len(NK)
    if g("reach") > 0:
        for j, i in enumerate(NK):      # uncoil toward a direction, bottom of the neck first
            d = M[NK[j + 1] if j + 1 < n else HEAD, :3, 3] - M[i, :3, 3]; e = g("el") + g("curve") * (j / (n - 1) - .5); turn(M, i, part(between(d, aim(g("az") * (j + 1) / n, e)), min(1, g("reach"))))
    for j, i in enumerate(NK): turn(M, i, rot(Z, g("nyaw") / n) @ rot(X, g("nup") / n))
    if g("hw") > 0: turn(M, HEAD, part(between(M[HEAD, :3, :3] @ SN, aim(g("haz"), g("hel"))), min(1, g("hw"))))
    turn(M, HEAD, rot(Z, g("hyaw")) @ rot(X, g("hup"))); f = M[HEAD, :3, :3] @ SN; turn(M, HEAD, rot(f, g("hroll")))
    r = np.cross(f, Z); r = r / (np.linalg.norm(r) + 1e-6) if np.linalg.norm(r) > .2 else X; turn(M, JAW, rot(r, -g("jaw")))
    for j, i in enumerate(TL):
        k = (j + 1) / 17; w = g("wave") * math.sin(g("phase") - j * .42) * k
        turn(M, i, rot(Z, g("tyaw") / 17 * (1 + g("whip") * (k - .5) * 2) + w) @ rot(X, g("tup") / 17 + g("tcurl") / 17 * k))
    for s, sg in (("L", -1), ("R", 1)):      # +wup lifts the wing, +wfwd sweeps it to the front
        i = ID[f"Wing_Base.{s}"]; b = ID["Spine.004"]; fw = M[b, :3, 3] - M[ID["Spine"], :3, 3]; fw /= np.linalg.norm(fw); up = np.cross(np.cross(fw, Z), fw); up /= np.linalg.norm(up) + 1e-6
        turn(M, i, rot(up, sg * -(g("wfwd") + g("wfwd" + s))) @ rot(fw, -sg * (g("wup") + g("wup" + s))) @ rot(np.cross(fw, up), g("wtw") + g("wtw" + s)))
    for k, (a, b, c) in LEG.items():
        w = g("plant", 1.) * g("p" + k, 1.)
        F = PLANT[k].copy() if g("still", 1.) else feet0[k].copy(); o = P.get(k)
        if o is not None:
            F[:3, 3] += np.array(o[:3], float)
            if len(o) > 3: F[:3, :3] = rot(X, o[3]) @ F[:3, :3]
        if w <= 0: continue
        C = M[c].copy(); tgt = C[:3, 3] * (1 - w) + F[:3, 3] * w; A_, B_, C_ = M[a, :3, 3].copy(), M[b, :3, 3].copy(), M[c, :3, 3].copy(); l1, l2 = np.linalg.norm(B_ - A_), np.linalg.norm(C_ - B_); d = tgt - A_; D = min(max(np.linalg.norm(d), abs(l1 - l2) * 1.05), (l1 + l2) * .995); d /= np.linalg.norm(d)
        pole = B_ - A_ - d * ((B_ - A_) @ d); pole /= np.linalg.norm(pole) + 1e-9; x = (l1 * l1 - l2 * l2 + D * D) / (2 * D); h = math.sqrt(max(0, l1 * l1 - x * x)); nB = A_ + d * x + pole * h; nC = A_ + d * D
        turn(M, a, between(B_ - A_, nB - A_)); turn(M, b, between(M[c, :3, 3] - M[b, :3, 3], nC - nB)); turn(M, c, part(F[:3, :3] @ M[c, :3, :3].T, w))
    return M


PLANT = {k: I0[v[2]].copy() for k, v in LEG.items()}
WALKF = np.array([[SRCS["Walk"][i, LEG[k][2], :3, 3] for k in LEG] for i in range(len(SRCS["Walk"]))]); print("WD walk stride", np.ptp(WALKF[:, :, 1], axis=0).round(2), "hip", I0[ID["Spine"], :3, 3].round(2), "head", I0[HEAD, :3, 3].round(2), "shoulder", I0[ID["upper_arm.L"], :3, 3].round(2))
MF = np.mean([m[ID["Spine"], :3, 3] for m in SRCS["Fly"]], 0); HIP = I0[ID["Spine"], :3, 3]; print("WD fly hip", MF.round(2))


def ease(x): x = min(1, max(0, x)); return x * x * (3 - 2 * x)
def keys(t, K_):        # [(second, value, 'l'|'in'|'out'?)...]
    if t <= K_[0][0]: return K_[0][1]
    for a, b in zip(K_, K_[1:]):
        if t <= b[0]:
            u = (t - a[0]) / (b[0] - a[0]); m = b[2] if len(b) > 2 else "s"; u = {"s": ease(u), "l": u, "in": u * u * u, "out": 1 - (1 - u) ** 3}[m]; return a[1] + (b[1] - a[1]) * u if not isinstance(a[1], tuple) else tuple(x + (y - x) * u for x, y in zip(a[1], b[1]))
    return K_[-1][1]
def ground(t, tail="walk", wing=0., fly=.05, sit=0., wL=None, wR=None, slow=1.):
    """Standing: the original idle, the walk's lifted tail, wings opened by `wing` toward the flying pose."""
    b = at("Idle Stand", t / 6.6 * slow)
    if tail == "walk": b = mix(b, at("Walk", 0.), TAIL)
    if sit: b = mix(b, at("Idle Sit", t / 6.6), np.full(nb, sit) * (1 - WL - WR - TAIL))
    a = (wing if wL is None else wL, wing if wR is None else wR)
    if max(a) > 0: b = mix(b, at("Fly", fly), WL * min(1, a[0]) + WR * min(1, a[1]))
    return b
def fly(ph, flap=1., straight=True):
    b = at("Fly", ph)
    if flap < 1: b = mix(at("Fly", .08), b, np.full(nb, flap))
    if straight: b = mix(b, at("Walk", 0.), TAIL * .8)
    return b
AIR = 3.4        # how high the body rides over the origin when it flies
CLIPS = {}
def clip(name, secs, loop=False): return lambda f: CLIPS.__setitem__(name, (secs, loop, f))


@clip("Idle", 6.6, True)
def _(t): s = math.sin(t / 6.6 * 2 * math.pi); return ground(t), dict(wave=2.2, phase=t / 6.6 * 4 * math.pi, z=.05 * s, wup=2 * s, nyaw=5 * math.sin(t / 6.6 * 2 * math.pi + 1), jaw=2 + 2 * s)
@clip("Walk", 1.6, True)
def _(t): u = t / 1.6 * 2 * math.pi; return at("Walk", t / 1.6), dict(still=0., wave=3.5, phase=u, nup=2 * math.sin(2 * u), roll=1.5 * math.sin(u))
@clip("Rest", 6., True)
def _(t): s = math.sin(t / 6 * 2 * math.pi); return ground(0, "idle", sit=1.), dict(z=-1.15 + .05 * s, plant=1., pfl=1, reach=.85, el=-20, curve=20, az=-38, hw=1., haz=-60, hel=-14, wup=-16 + s, wfwd=-4, arch=-6 + s, fl=(-.2, .5, 0), fr=(.2, .5, 0))
def wake(t, a, b): k = ease((t - a) / (b - a)); return k
@clip("Wake", 4.2)
def _(t):
    k = wake(t, 1.3, 3.6); h = wake(t, .2, 1.5); b = mix(ground(0, "idle", sit=1.), ground(t), np.full(nb, k)); return b, dict(z=-1.15 * (1 - k), reach=.85 * (1 - h), el=-20 + 40 * h, curve=20, az=-38 * (1 - h), hw=1 - k, haz=-60 * (1 - h), hel=-14 + 6 * h, wup=-16 * (1 - k) + 10 * math.sin(math.pi * k), arch=-6 * (1 - k), fl=(-.2 * (1 - k), .5 * (1 - k), 0), fr=(.2 * (1 - k), .5 * (1 - k), 0), hroll=6 * math.sin(t * 5) * (1 if .5 < t < 1.4 else 0))
@clip("Unfold", 1.8)
def _(t): k = ease(t / 1.3); return ground(t, wing=k, fly=.05), dict(wup=8 * math.sin(math.pi * k), arch=8 * k, nup=8 * k, z=.15 * k)
@clip("Fold", 1.6)
def _(t): k = 1 - ease(t / 1.3); return ground(t, wing=k, fly=.05), dict(wup=8 * math.sin(math.pi * k), arch=8 * k, nup=8 * k, z=.15 * k)
@clip("Roar", 3.4)
def _(t):
    w = keys(t, [(0, 0.), (.9, 1.), (2.6, 1.), (3.4, 0.)]); r = keys(t, [(0, 0.), (.7, .5), (1.05, 1., "out"), (2.5, 1.), (3.3, 0.)]); q = math.sin(t * 46) * (1 if 1.05 < t < 2.5 else 0)
    return ground(t, wing=w, fly=.12), dict(z=keys(t, [(0, 0.), (.7, -.5), (1.1, .25, "out"), (2.5, .2), (3.4, 0.)]), arch=keys(t, [(0, 0.), (.7, -8), (1.1, 16, "out"), (2.5, 14), (3.4, 0.)]), reach=r * .8, el=keys(t, [(0, 20), (.7, 30), (1.1, 48, "out"), (2.5, 38), (3.4, 20)]), curve=-24, hw=r, hel=keys(t, [(0, -30), (.7, -40), (1.1, 26, "out"), (2.4, 10), (3.4, -30)]), haz=14 * math.sin(t * 2.4) * r, jaw=34 * keys(t, [(0, 0.), (.95, 0.), (1.1, 1.), (2.45, 1.), (2.8, 0.)]) + 2 * q, hyaw=1.2 * q, wup=8 * w + 2 * q, wave=5, phase=t * 5, tup=16 * w)
@clip("Bite", 1.7)       # contact .82
def _(t):
    r = keys(t, [(0, 0.), (.5, 0.), (.82, 1., "in"), (1., .95), (1.7, 0.)]); a = keys(t, [(0, 0.), (.55, 1.), (.72, 1.), (.84, 0., "l")]); f = keys(t, [(0, 0.), (.5, -1.0), (.82, 1.7, "in"), (1.05, 1.5), (1.7, 0.)])
    return ground(t, wing=.25 * a + .15 * r), dict(y=f, z=-.25 * a - 1.0 * r, pitch=-9 * r + 5 * a, nup=26 * a, reach=r, el=-24, curve=16, hw=r, hel=-30, hup=8 * a, jaw=34 * keys(t, [(0, 0.), (.5, .35), (.74, 1.), (.83, .05, "l"), (1.7, 0.)]), hyaw=9 * math.sin((t - .85) * 24) * (1 if .85 < t < 1.12 else 0), tup=14 * r, wave=3, phase=t * 4)
@clip("Claw", 1.9)       # contacts .75 (its right) and 1.28 (its left)
def _(t):
    a = keys(t, [(0, 0.), (.52, 1.), (.75, 1.6, "in"), (.95, 2.), (1.15, 0.)]); b = keys(t, [(.8, 0.), (1.06, 1.), (1.28, 1.6, "in"), (1.5, 2.), (1.8, 0.)])
    def paw(k, s): return keys(k, [(0, (0, 0, 0, 0)), (1, (s * 1.5, .4, 2.8, 25)), (1.6, (s * -.5, 2.7, .9, -10)), (2, (s * -1.6, 1.9, .05, 0))])
    fr, fl = paw(a, 1), paw(b, -1)
    if t > .95: k = ease((t - .95) / .2); fr = tuple(x * (1 - k) + y * k for x, y in zip(paw(2, 1), (.1, 1.0, 0, 0))) if t < 1.15 else tuple(v * (1 - ease((t - 1.5) / .4)) for v in (.1, 1.0, 0, 0))
    if t > 1.5: k = ease((t - 1.5) / .35); fl = tuple(x * (1 - k) for x in paw(2, -1))
    A_ = min(a, 1) if t < 1.15 else 0; B_ = min(b, 1) if t < 1.8 else 0
    return ground(t, wL=.3 * B_, wR=.3 * A_), dict(fr=fr, fl=fl, y=keys(t, [(0, 0.), (.5, -.3), (.75, .9, "in"), (1.28, 1.4), (1.9, 0.)]), z=.25 * max(A_ if t < .7 else 0, B_ if t < 1.2 else 0) - .3 * (t > .7) * ease((t - .7) / .1) * (1 - ease((t - 1.5) / .3)), roll=-9 * A_ + 9 * B_, twist=-12 * A_ + 12 * B_, nyaw=10 * A_ - 10 * B_, hw=.5 * max(A_, B_), hel=-34, jaw=12 * max(A_, B_), tyaw=30 * A_ - 30 * B_, wave=3, phase=t * 5)
@clip("Slam", 2.1)       # rears up and comes down on both hands: contact 1.2
def _(t):
    u = keys(t, [(0, 0.), (.25, -.25), (.85, 1.), (1.0, 1.), (1.2, 0., "in"), (2.1, 0.)]); d = keys(t, [(1.12, 0.), (1.2, 1., "out"), (1.5, .8), (2.1, 0.)]); p = max(u, 0)
    return ground(t, wing=max(p, d * .5), fly=.12), dict(pitch=34 * u, pivot=.3, z=.5 * p - .5 * d, y=-.6 * p + .5 * d, fl=(-.3 * p, .9 * p + .9 * d, 5. * p, 30 * p), fr=(.3 * p, .9 * p + .9 * d, 5. * p, 30 * p), reach=.6 * p + .5 * d, el=60 - 85 * d, curve=-20, hw=max(p, d), hel=-10 - 20 * d, jaw=24 * p, tup=-24 * p, wup=14 * p - 14 * d, wave=2, phase=t * 4)
@clip("TailSweep", 2.2)      # sweeps left to right behind and round the side: .95 to 1.3
def _(t):
    y = keys(t, [(0, 0.), (.75, -58), (.9, -62), (1.32, 74, "s"), (1.6, 60), (2.2, 0.)]); w = keys(t, [(0, 0.), (.75, .5), (1.05, -1.4), (1.3, 1.2), (2.2, 0.)])
    return ground(t, wing=.3 * math.sin(math.pi * min(1, t / 1.8))), dict(yaw=y * .55, fl=(0, 0, 0), tyaw=-y * 1.7 * -1, whip=w, tup=6, plant=.9, z=-.35 * math.sin(math.pi * min(1, t / 2.)), nyaw=-y * .6, hw=.6 * math.sin(math.pi * min(1, t / 2.1)), haz=0, hel=-24, jaw=8)
@clip("WingStrike", 1.9)     # the right wing comes round like a door: contact .92
def _(t):
    o = keys(t, [(0, 0.), (.6, 1.), (1.3, 1.), (1.9, 0.)]); s = keys(t, [(0, 0.), (.62, -1.), (.92, 1., "in"), (1.15, 1.1), (1.9, 0.)])
    return ground(t, wL=.25 * o, wR=o, fly=.05), dict(wfwdR=62 * s, wupR=-34 * max(s, 0) + 14 * max(-s, 0), wfwdL=-12 * o, yaw=16 * s, twist=14 * s, roll=7 * s, plant=1., nyaw=-16 * s, hw=.4 * o, hel=-22, z=-.3 * o, tyaw=-34 * s, jaw=10 * o)
@clip("Gust", 2.2)       # both wings beat the floor clear: contacts .8 and 1.4
def _(t):
    o = keys(t, [(0, 0.), (.5, 1.), (1.6, 1.), (2.2, 0.)]); s = keys(t, [(0, 0.), (.5, -1.), (.8, 1., "in"), (1.1, -1.), (1.4, 1., "in"), (2.2, 0.)])
    return ground(t, wing=o, fly=.05), dict(wfwd=34 * s, wup=-22 * s, z=.3 * -s, arch=10 * o, nup=14 * o, hw=.5 * o, hel=-16, tup=10 * o, jaw=8 * o)
@clip("Breath", 3.6)         # fire from 1.1 to 2.9
def _(t):
    c = keys(t, [(0, 0.), (.75, 1.), (.95, 1.), (1.1, 0., "in")]); r = keys(t, [(0, 0.), (.95, 0.), (1.15, 1., "out"), (2.9, 1.), (3.6, 0.)]); sw = keys(t, [(1.1, 0.), (1.4, -1.), (2.75, 1.), (3.4, 0.)]); q = math.sin(t * 50) * (1 if 1.1 < t < 2.9 else 0)
    return ground(t, wing=.5 * max(c, r), fly=.12), dict(z=.25 * c - .55 * r, y=-.5 * c + .4 * r, arch=14 * c, nup=34 * c, reach=.9 * r, el=2, curve=-30, az=26 * sw * r, hw=max(r, .3 * c), hel=-22, haz=34 * sw * r, jaw=6 * c + 32 * r + 1.5 * q, hyaw=.8 * q, wup=6 * c, tup=10 * r, wave=2, phase=t * 4)
@clip("Hurt", .9)
def _(t): h = keys(t, [(0, 0.), (.12, 1., "out"), (.9, 0.)]); return ground(t, wing=.25 * h), dict(y=-.4 * h, z=-.15 * h, nyaw=26 * h, nup=14 * h, hroll=18 * h, jaw=22 * h, bank=8 * h, twist=8 * h, tyaw=-20 * h)
@clip("Stagger", 2.4, True)
def _(t): u = t / 2.4 * 2 * math.pi; s = math.sin(u); return ground(t, wing=.38, fly=.3), dict(z=-1.05 + .1 * s, pitch=-8, roll=4 * s, reach=.75, el=-26 + 4 * s, curve=26, az=8 * math.sin(u + 1), hw=.9, hel=-34, haz=10 * s, hroll=8 * s, jaw=14 + 5 * math.sin(2 * u), wup=-20 + 3 * s, wave=3, phase=u, tup=-4, fl=(-.35, .3, 0), fr=(.35, .5, 0))
@clip("Death", 5.2)
def _(t):
    a = keys(t, [(0, 0.), (.35, 1., "out"), (1.3, .9), (1.9, 0.)]); f = keys(t, [(1.2, 0.), (2.1, .72, "in"), (2.35, .66), (2.7, 1.), (5.2, 1.)]); h = keys(t, [(1.6, 0.), (2.75, 1., "in"), (2.95, .93), (3.2, 1.)]); w = keys(t, [(0, 0.), (.4, 1.), (1.4, .8), (2.6, .62), (5.2, .62)])
    b = ground(t * .5, wing=w, fly=.3); b = mix(b, at("Idle Sit", 0.), (1 - WL - WR - TAIL) * f * .9)
    return b, dict(z=.2 * a - 1.85 * f, pitch=10 * a, roll=16 * f, nup=30 * a, reach=.95 * h, el=-24 + 6 * h, curve=30, az=34 * h, hw=max(a, h), hel=30 * a - 8 * h, haz=48 * h, hroll=-30 * h, jaw=34 * a + 12 * h, wup=14 * a - 34 * f, wtwR=6 * f, wave=2 * (1 - f), phase=t * 4, tup=-6 * f, fl=(-.9 * f, .8 * f, 0), fr=(.5 * f, 1.2 * f, 0), hl=(-.5 * f, 0, 0), hr=(.4 * f, .3 * f, 0))
def air(ph, flap, pitch, **k): return fly(ph, flap), dict(dict(plant=0., hip=(0, HIP[1], HIP[2]), z=AIR - HIP[2] + 1.6, pitch=pitch, pivot=1.5, tup=-pitch * .55, reach=.55, el=6, curve=0, hw=.9, hel=-10), **k)
@clip("Fly", 1.6, True)
def _(t): u = t / 1.6; return air(u, 1., -58, y=0, wave=3, phase=u * 2 * math.pi)
@clip("Glide", 4., True)
def _(t): s = math.sin(t / 4 * 2 * math.pi); return air(0, 0., -64, wup=4 * s + 4, wave=3, phase=t / 2 * math.pi, roll=2 * s)
@clip("Hover", 1.8, True)
def _(t): u = t / 1.8; return air(u, 1., -14, z=AIR - HIP[2] + .5, wave=4, phase=u * 2 * math.pi, reach=.3, el=30, hel=-30, tup=-4)
@clip("Dive", 1.2, True)
def _(t): s = math.sin(t / 1.2 * 2 * math.pi); return air(0, 0., -84, wfwd=-38, wup=16 + 2 * s, reach=.8, el=-30, hel=-32, jaw=10, wave=2, phase=t / .6 * math.pi)
@clip("HoverBreath", 3.2)
def _(t): r = keys(t, [(0, 0.), (.7, 0.), (.9, 1., "out"), (2.7, 1.), (3.2, 0.)]); b, p = air(t / 1.6, 1., -14, z=AIR - HIP[2] + .5, wave=4, phase=t * 3.5, tup=-4); p.update(reach=.3 + .6 * r, el=30 - 45 * r, hel=-30 - 14 * r, haz=24 * math.sin((t - .9) / 1.8 * math.pi * 2 - math.pi / 2) * r, jaw=34 * r, nup=20 * keys(t, [(0, 0.), (.6, 1.), (.85, 0.)])); return b, p
def blend(a, b, k):
    (ba, pa), (bb, pb) = a, b; d = dict(plant=1., still=1., hip=tuple(HIP), pivot=1.5); P = {}
    for x in set(pa) | set(pb):
        u, v = pa.get(x, d.get(x, 0.)), pb.get(x, d.get(x, 0.))
        if isinstance(u, tuple) or isinstance(v, tuple): u = u if isinstance(u, tuple) else (0,) * len(v); v = v if isinstance(v, tuple) else (0,) * len(u); P[x] = tuple(p * (1 - k) + q * k for p, q in zip(u, v))
        else: P[x] = u * (1 - k) + v * k
    return mix(ba, bb, np.full(nb, k)), P
@clip("TakeOff", 1.9)
def _(t):
    c = keys(t, [(0, 0.), (.6, 1.), (.85, -.4, "in"), (1.1, 0.)]); k = ease((t - .72) / .6); g = (ground(t, wing=ease(t / .55), fly=.3), dict(z=-1.1 * c, arch=8 * c, wup=26 * c, nup=10 * c)); b, p = blend(g, air(.25 + (t - .7) / 1.4, 1., -24, y=0), k); p["z"] = p["z"] + 0 if k > 0 else p["z"]; p["plant"] = 1 - ease((t - .74) / .16); return b, p
@clip("Land", 2.1)          # feet meet the floor at .75
def _(t):
    k = ease(t / .75); c = keys(t, [(.6, 0.), (.95, 1., "out"), (1.6, 0.)]); g = (ground(t, wing=keys(t, [(0, 1.), (1.1, 1.), (2., 0.)]), fly=.3), dict(z=-1. * c, wup=16 * c, nup=-14 * c, hup=8 * c)); b, p = blend(air(t / 1.4, 1., -14, z=AIR - HIP[2] + .5), g, k); p["plant"] = ease((t - .45) / .3); return b, p


FC = 24
def bake(name):
    secs, loop, f = CLIPS[name]; n = round(secs * FC); Q = np.empty((n + 1, nb, 4)); L = np.empty((n + 1, nb, 3))
    for fr in range(n + 1):
        t = (fr % n if loop else fr) / FC; b, P = f(t); M = pose(b, P)
        for i, p in enumerate(PAR):
            m = RI[i] @ (REST[p] @ np.linalg.inv(M[p]) if p >= 0 else np.eye(4)) @ M[i]; Q[fr, i] = Matrix(m.tolist()).to_quaternion()[:]; L[fr, i] = m[:3, 3]
        if fr:
            s = np.sum(Q[fr] * Q[fr - 1], 1) < 0; Q[fr, s] *= -1
    A = bpy.data.actions.new(name); sl = A.slots.new("OBJECT", "A"); cb = A.layers.new("L").strips.new(type="KEYFRAME").channelbag(sl, ensure=True); x = np.arange(n + 1, dtype=float)
    for i in range(nb):
        for path, V in (("rotation_quaternion", Q[:, i]), ("location", L[:, i])):
            if path == "location" and np.ptp(V, 0).max() < .004 and np.abs(V).max() < .004: continue
            for c in range(V.shape[1]):
                fc = cb.fcurves.new(f'pose.bones["{NM[i]}"].{path}', index=c); fc.keyframe_points.add(n + 1); fc.keyframe_points.foreach_set("co", np.stack([x, V[:, c]], 1).ravel()); fc.update()
    A.use_fake_user = True; return A, sl
for b in PB: b.rotation_mode = "QUATERNION"
arm.animation_data_create(); made = {}
for c in (only[0].split(",") if only and only[0] != "all" else CLIPS):
    A, sl = bake(c); tr = arm.animation_data.nla_tracks.new(); tr.name = c; st = tr.strips.new(c, 0, A); st.action_slot = sl; tr.mute = True; made[c] = A
print("WD clips", len(made))


# ---- paint -------------------------------------------------------------------------------------------------------
def pixels(im): a = np.empty(im.size[0] * im.size[1] * 4, np.float32); im.pixels.foreach_get(a); return a.reshape(im.size[1], im.size[0], 4)
def small(a, k): h, w = a.shape[0] // k, a.shape[1] // k; return a.reshape(h, k, w, k, -1).mean((1, 3))
def blur(a, r):
    for ax in (0, 1):
        c = np.cumsum(np.concatenate([np.repeat(np.take(a, [0], ax), r + 1, ax), a, np.repeat(np.take(a, [-1], ax), r, ax)], ax), ax, dtype=np.float64); n = a.shape[ax]; a = ((np.take(c, range(2 * r + 1, 2 * r + 1 + n), ax) - np.take(c, range(0, n), ax)) / (2 * r + 1)).astype(np.float32)
    return a
def lin(c): c = np.asarray(c, float); return np.where(c < .04045, c / 12.92, ((c + .055) / 1.055) ** 2.4)
def srgb(c): c = np.clip(c, 0, 1); return np.where(c < .0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - .055)
body = max(meshes, key=lambda o: len(o.data.vertices)); me = body.data; mat = me.materials[0]; NT = mat.node_tree; bsdf = next(x for x in NT.nodes if x.type == "BSDF_PRINCIPLED"); IM = {}
for im in bpy.data.images: IM[im.name.split(".png")[0]] = im; print("WD image", im.name, im.size[:])
def linked(sock):
    n = bsdf.inputs[sock].links[0].from_node if bsdf.inputs[sock].links else None
    while n and n.type != "TEX_IMAGE": n = next((l.from_node for i in n.inputs for l in i.links), None)
    return n
RES = 2048; src = linked("Base Color"); col = small(pixels(src.image), src.image.size[0] // RES)[:, :, :3]; nn = linked("Normal"); nrm = small(pixels(nn.image), nn.image.size[0] // RES)[:, :, :3]
nv = len(me.vertices); Pv = np.empty(nv * 3); me.vertices.foreach_get("co", Pv); Pv = Pv.reshape(-1, 3); Nv = np.empty(nv * 3); me.vertices.foreach_get("normal", Nv); Nv = Nv.reshape(-1, 3); gi = {g.index: short[g.name] for g in body.vertex_groups if g.name in short}; W = np.zeros((nv, nb))
for i, v in enumerate(me.vertices):
    for g in v.groups:
        if g.group in gi: W[i, ID[gi[g.group]]] = g.weight
wing = W @ (WL + WR); tail = W @ (TAIL * np.array([int(n[5:] or 0) / 16 if n.startswith("tail") else 0 for n in N])); neck = W @ G(r"neck(\.00[0123])?$|Spine\.005"); head = W @ G(r"neck\.004|Bone|Teeth|lid|eye"); paws = W @ G(r"Finger|palm|toe|forearm\.[LR]\.002|foot"); chest = W @ G(r"Spine\.00[345]|collar")
up = Nv[:, 2]; fwd = Nv[:, 1]; under = np.clip(np.maximum(-up, 0) * 1.2 + np.where(neck + chest > .4, np.maximum(fwd, 0) * .9 * (1 - np.clip(np.abs(Pv[:, 0]) / 1.2, 0, 1)), 0), 0, 1); back = np.clip((up - .15) / .75, 0, 1); A8 = np.stack([wing, tail, neck, head, paws, back, under, chest], 1)
me.calc_loop_triangles(); uv = np.empty(len(me.loops) * 2); me.uv_layers.active.data.foreach_get("uv", uv); uv = uv.reshape(-1, 2) % 1.0; lt = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("loops", lt); lt = lt.reshape(-1, 3); vt = np.empty(len(me.loop_triangles) * 3, int); me.loop_triangles.foreach_get("vertices", vt); vt = vt.reshape(-1, 3); Q = 1024
mask = np.zeros((Q, Q, 8), np.float32); cov = np.zeros((Q, Q), np.float32); U = uv[lt] * Q - .5
for tri, vs in zip(U, vt):
    x0, y0 = np.floor(tri.min(0) - .5).astype(int); x1, y1 = np.ceil(tri.max(0) + .5).astype(int); x0, y0 = max(x0, 0), max(y0, 0); x1, y1 = min(x1, Q - 1), min(y1, Q - 1); a, b, c = tri; d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
    if abs(d) < 1e-9 or x1 < x0 or y1 < y0: continue
    gx, gy = np.meshgrid(np.arange(x0, x1 + 1), np.arange(y0, y1 + 1)); l0 = ((b[1] - c[1]) * (gx - c[0]) + (c[0] - b[0]) * (gy - c[1])) / d; l1 = ((c[1] - a[1]) * (gx - c[0]) + (a[0] - c[0]) * (gy - c[1])) / d; l2 = 1 - l0 - l1; m = (l0 > -.25) & (l1 > -.25) & (l2 > -.25); L_ = np.clip(np.stack([l0, l1, l2], -1), 0, 1); L_ /= L_.sum(-1, keepdims=True); mask[gy[m], gx[m]] = L_[m] @ A8[vs]; cov[gy[m], gx[m]] = 1
for _ in range(3): b_ = blur(mask * cov[:, :, None], 2); c_ = blur(cov[:, :, None], 2); e = (cov < .5) & (c_[:, :, 0] > .01); mask[e] = b_[e] / c_[e]; cov[e] = 1
mask = np.repeat(np.repeat(blur(mask, 1), 2, 0), 2, 1); wg, tl, nk, hd, pw, bk, un, ch = [mask[:, :, i:i + 1] for i in range(8)]
lum = col @ np.array([.3, .59, .11], np.float32); lum = lum[:, :, None]; loc = blur(lum, 24) + .004; det = np.clip(lum / loc, .35, 2.4); blue = np.clip((col[:, :, 2:3] - col[:, :, 0:1]) * 22, 0, 1) * np.clip((lum / loc - 1.05) * 2.2, 0, 1); bony = np.clip((lum - .16) * 12, 0, 1) * (1 - np.clip(wg * 2, 0, 1)); red = np.clip((col[:, :, 0:1] - col[:, :, 2:3]) * 16, 0, 1)
hgt = 1 - nrm[:, :, 2:3]; edge = np.clip(blur(hgt, 2) * 3.2, 0, 1); IVORY, SAND, DEEP, NIGHT, GOLD, STAR = [lin(c) for c in ((.90, .87, .79), (.66, .58, .46), (.20, .32, .56), (.07, .11, .25), (.80, .60, .30), (.62, .84, 1.))]
r = np.random.default_rng(3); cl = r.random((64, 64, 1)).astype(np.float32); cl = blur(np.repeat(np.repeat(cl, 32, 0), 32, 1), 30); cl = np.clip((cl - .5) * 3 + .5, 0, 1)
mixc = lambda a, b, w: a * (1 - w) + b * w; hide = mixc(IVORY, SAND, np.clip(cl * .55 + pw * .5, 0, 1)); k = np.clip(bk * .95 + tl * .75 + (cl - .5) * .35, 0, 1) * (1 - un * .8); hide = mixc(hide, DEEP, k * .88); hide = mixc(hide, NIGHT, np.clip(k - .72, 0, 1) * 1.6); hide = mixc(hide, GOLD * 1.05, np.clip(un * 1.1 * (nk + ch * .8 + .25), 0, .55)); hide = mixc(hide, mixc(IVORY, DEEP, .5), hd * .35 * bk)
hide = hide * np.clip(.30 + .70 * det ** 1.25, .16, 1.5) * (1 - .62 * edge); hide = mixc(hide, mixc(GOLD * 1.15, STAR, np.clip(bk + tl, 0, 1) * .7), blue * .42); hide = mixc(hide, mixc(IVORY, GOLD, .45) * np.clip(det, .5, 1.3), bony)
bone = np.clip((.105 - loc) * 26, 0, 1); sail = mixc(mixc(DEEP * .95, lin((.30, .50, .74)), np.clip(cl * 1.3 - .2, 0, 1)), NIGHT, .35 + .3 * red); sail = mixc(sail, mixc(IVORY, GOLD, .35) * .75, np.clip(bone, 0, 1)) * np.clip(.35 + .65 * det, .3, 1.4) * (1 - .4 * edge); out = mixc(hide, sail, np.clip(wg * 1.6 - .3, 0, 1))
sp = r.random((RES, RES, 1)); star = (sp > .99955).astype(np.float32); star = np.maximum(star, blur(star, 1) * 5) * np.clip(wg * 2 - .9, 0, 1) * (1 - bone); vein = np.clip(edge * 1.5 - .25, 0, 1) * np.clip(wg * 2 - .9, 0, 1) * (1 - bone); emi = STAR * (blue * .30 * np.clip(bk + tl + ch + nk * .6, .15, 1) * (1 - wg) + star * 1.2 + vein * .22) + lin((.25, .55, 1.)) * (np.clip(un * nk * 1.5, 0, 1) * edge * .5)
def image(name, a, cs="sRGB", q=None):
    im = bpy.data.images.new(name, a.shape[1], a.shape[0], alpha=False); im.colorspace_settings.name = cs; b = np.ones((*a.shape[:2], 4), np.float32); b[:, :, :3] = srgb(a) if cs == "sRGB" else a; im.pixels.foreach_set(b.ravel()); im.pack(); return im
src.image = image("warden_hide", out); nn.image = image("warden_relief", nrm, "Non-Color"); print("WD hide mean", out[cov.repeat(2, 0).repeat(2, 1) > .5].mean(0).round(3))
rn = linked("Roughness"); rgh = np.clip(.62 - .25 * blue - .12 * bony + .15 * edge - .1 * wg, .3, .9); orm = np.concatenate([np.ones_like(rgh), rgh, np.zeros_like(rgh)], -1); rn.image = image("warden_rough", orm, "Non-Color")
en = NT.nodes.new("ShaderNodeTexImage"); en.image = image("warden_star", emi); NT.links.new(en.outputs[0], bsdf.inputs["Emission Color"]); bsdf.inputs["Emission Strength"].default_value = 1.6; mat.name = "warden_hide"
for o in meshes:
    for m in o.data.materials:
        p = next((x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None)
        if o is body or not p: continue
        p.inputs["Roughness"].default_value = .25
        for x in m.node_tree.nodes:
            if x.type == "TEX_IMAGE" and x.image and x.image.size[0] > 512: x.image.scale(512, 512)
        if "001" in m.name: p.inputs["Emission Color"].default_value = (.30, .72, 1., 1); p.inputs["Emission Strength"].default_value = 2.2; m.name = "warden_eye"
# ---- the collar it broke, in rest pose, round the base of the neck
def tube(P, R, seg=8):
    P = np.array(P); t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; u = np.cross(t[0], [.3, .2, 1.]); V, F = [], []
    for i in range(len(P)):
        u = u - t[i] * (u @ t[i]); u /= np.linalg.norm(u); w = np.cross(t[i], u); a = np.linspace(0, 2 * math.pi, seg, endpoint=False); V += [P[i] + R[i] * (math.cos(x) * u + math.sin(x) * w) for x in a]
        if i: F += [((i - 1) * seg + j, (i - 1) * seg + (j + 1) % seg, i * seg + (j + 1) % seg, i * seg + j) for j in range(seg)]
    return np.array(V), F + [tuple(range(seg))[::-1], tuple(range((len(P) - 1) * seg, len(P) * seg))]
def plain(name, c, metal, rough, e=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); p.inputs["Base Color"].default_value = (*lin(c), 1); p.inputs["Metallic"].default_value = metal; p.inputs["Roughness"].default_value = rough
    if e: p.inputs["Emission Color"].default_value = (*e, 1); p.inputs["Emission Strength"].default_value = 4.
    return m
brass, star_ = plain("warden_brass", (.72, .52, .26), .9, .38), plain("warden_gem", (.1, .3, .5), 0., .2, (.35, .75, 1.)); extra = []
def add(V, F, m, bones):
    d = bpy.data.meshes.new("c"); d.from_pydata([tuple(v) for v in V], [], F); d.polygons.foreach_set("use_smooth", [True] * len(d.polygons)); d.uv_layers.new(name=me.uv_layers.active.name); d.materials.append(m); o = bpy.data.objects.new("c", d); bpy.context.collection.objects.link(o)
    for b, w in bones: o.vertex_groups.new(name=NM[ID[b]]).add(list(range(len(V))), w, "REPLACE")
    extra.append(o)
a, b = REST[ID["neck"], :3, 3], REST[ID["neck.001"], :3, 3]; d = (b - a) / np.linalg.norm(b - a); c = a * .2 + b * .8; m = (W @ G(r"neck$|neck\.001|Spine\.005")) > .4; Q_ = Pv[m]; Q_ = Q_[np.abs((Q_ - c) @ d) < .3]; ctr = (Q_.min(0) + Q_.max(0)) / 2; c = ctr - d * ((ctr - c) @ d); u = X - d * d[0]; u /= np.linalg.norm(u); v = np.cross(d, u); rel = Q_ - c; ang = np.arctan2(rel @ u, rel @ v); rad = np.hypot(rel @ u, rel @ v); th = np.linspace(-2.75, 2.55, 60)
rr = np.array([rad[np.abs(np.angle(np.exp(1j * (ang - x)))) < .28].max(initial=np.median(rad)) for x in th]); rr = np.convolve(np.pad(rr, 4, "edge"), np.ones(9) / 9, "valid") * 1.04; bn = [("neck", .55), ("neck.001", .45)]; print("WD collar", c.round(2), "r", rr.min().round(2), rr.max().round(2))
for off, k_, w in ((-.24, 1.0, .10), (.24, 1.0, .08), (0, 1.05, .055), (-.12, 1.02, .04), (.12, 1.02, .04)): V, F = tube([c + d * off + r_ * k_ * (math.cos(x) * v + math.sin(x) * u) for x, r_ in zip(th, rr)], [w] * 60); add(V, F, brass, bn)
for i in range(2, 60, 5): e = math.cos(th[i]) * v + math.sin(th[i]) * u; p = c + e * rr[i]; V, F = tube([p, p + e * .20, p + e * (.34 if i % 2 else .22)], [.12, .10, .02], 6); add(V, F, star_ if i % 10 == 2 else brass, bn)
bpy.ops.object.select_all(action="DESELECT")
for o in extra: o.select_set(True)
bpy.context.view_layer.objects.active = extra[0]; bpy.ops.object.join(); o = extra[0]; o.name = "collar"; o.parent = arm; o.modifiers.new("a", "ARMATURE").object = arm
body.name = "warden"
bpy.ops.object.select_all(action="DESELECT")
for o in [arm, *meshes, o]: o.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.export_scene.gltf(filepath=OUT if not only or only[0] == "all" else OUT.replace(".glb", "_test.glb"), export_format="GLB", use_selection=True, export_yup=True, export_animations=True, export_animation_mode="NLA_TRACKS", export_force_sampling=False, export_image_format="JPEG", export_jpeg_quality=88, export_optimize_animation_size=True, export_def_bones=False)
print("WD DONE", round(os.path.getsize(OUT) / 1e6, 1) if os.path.exists(OUT) else 0, "MB")
