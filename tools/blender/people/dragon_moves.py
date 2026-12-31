"""How the sky dragon moves. Every pose is built from a few plain numbers (how low the body is, how the neck bends, how far the wings
are folded ...), the feet are then put where they belong by reach, and the clips are keyed from that. Angles in degrees."""
import bpy, math, numpy as np
from mathutils import Matrix
from dragon import SKEL
from sculpt import ss
FPS = 30
def R(ax, d): a = math.radians(d); c, s = math.cos(a), math.sin(a); return np.array({"x": [[1, 0, 0], [0, c, -s], [0, s, c]], "y": [[c, 0, s], [0, 1, 0], [-s, 0, c]], "z": [[c, -s, 0], [s, c, 0], [0, 0, 1]]}[ax])
def fr(a, b): a = np.asarray(a, float) / np.linalg.norm(a); b = np.asarray(b, float); b = b - a * (a @ b); b /= np.linalg.norm(b); return np.stack([a, b, np.cross(a, b)], 1)
def q_(m): return Matrix(m.tolist()).to_quaternion()
HEAD = {n: np.asarray(v[0], float) for n, v in SKEL.items()}; DIR = {n: np.asarray(v[1], float) - v[0] for n, v in SKEL.items()}; PAR = {n: v[2] for n, v in SKEL.items()}; ORDER = list(SKEL)

# wings shut: upper arm back, forearm forward, fingers laid along the flank. Directions for the right side.
SHUT = {"wing_arm": (.30, -.74, .60), "wing_fore": (.10, .93, -.24), "w1a": (.05, -.98, .14), "w1b": (-.05, -.99, -.10), "w2a": (.04, -.99, .03), "w2b": (-.05, -.98, -.18), "w3a": (.03, -.98, -.10), "w3b": (-.05, -.95, -.28), "w4a": (.02, -.95, -.24), "w4b": (-.04, -.90, -.40)}
FOLD = {}
for q, sx in ((".L", -1), (".R", 1)):
    W = {}
    for n, d in SHUT.items():
        b = n + q; p = PAR[b]; W[b] = fr(np.array(d) * [sx, 1, 1], (sx, .05, .25)) @ fr(DIR[b], (0, 0, 1)).T; FOLD[b] = q_(W.get(p, np.eye(3)).T @ W[b])

ZERO = dict(z=0., y=0., pitch=0., roll=0., yaw=0., chest=0., n1=0., n2=0., n3=0., nyaw=0., nroll=0., head=0., hyaw=0., jaw=0., tp=0., tp2=0., ty=0., ty2=0., fold=1., foldR=None, flap=0., lag=0., tuck=0., curl=0., spread=0.)


def pose(k, feet=None):
    """k: the numbers above. feet: {leg: (dx, dy, dz, pitch)} from where each foot stands."""
    k = {**ZERO, **k}; P = {n: np.eye(3) for n in ORDER}; P["hips"] = R("z", k["yaw"]) @ R("x", k["pitch"]) @ R("y", k["roll"]); P["chest"] = R("x", k["chest"])
    for i in range(1, 7): p = k["n1"] if i < 3 else k["n2"] if i < 5 else k["n3"]; P[f"neck{i}"] = R("z", k["nyaw"] / 6) @ R("y", k["nroll"] / 6) @ R("x", p / 2)
    P["head"] = R("z", k["hyaw"]) @ R("x", k["head"]); P["jaw"] = R("x", -k["jaw"])
    for i in range(1, 9): a = k["ty"] if i < 5 else k["ty2"]; P[f"tail{i}"] = R("z", a / 4) @ R("x", (k["tp"] if i < 5 else k["tp2"]) / 4)
    for q, sx in ((".L", -1), (".R", 1)):
        f = k["fold"] if sx < 0 or k["foldR"] is None else k["foldR"]; op = {"wing_arm": k["flap"], "wing_fore": k["lag"] * .55, "w1a": k["lag"] * .25, "w2a": k["lag"] * .28, "w3a": k["lag"] * .30, "w4a": k["lag"] * .25, "w1b": k["lag"] * .22, "w2b": k["lag"] * .28, "w3b": k["lag"] * .30, "w4b": k["lag"] * .25}
        for n, a in op.items(): b = n + q; o = q_(R("y", -sx * a) @ (R("z", sx * -k["spread"]) if n == "wing_arm" else np.eye(3))); P[b] = np.array(o.slerp(FOLD[b] if o.dot(FOLD[b]) >= 0 else -FOLD[b], f).to_matrix())
    loc = np.array([0., k["y"], k["z"]]); G, H = {}, {}
    def fk(n):
        p = PAR[n]
        if p is None: G[n] = P[n]; H[n] = HEAD[n] + loc
        else: G[n] = G[p] @ P[n]; H[n] = H[p] + G[p] @ (HEAD[n] - HEAD[p])
    for n in ORDER: fk(n)
    t = k["tuck"]
    for q in (".L", ".R"):
        for kind, (a, b, c, d) in (("h", ("thigh", "shin", "foot", "toes")), ("f", ("upper_arm", "forearm", "hand", "paw"))):
            a, b, c, d = a + q, b + q, c + q, d + q; dx, dy, dz, fp = (feet or {}).get(kind + q[1], (0, 0, 0, 0)); toe = HEAD[d] + [dx, dy, dz]; C_ = R("x", -fp); D_ = np.eye(3)
            if t > 0:      # legs drawn up in flight: hind legs trail, forelegs fold to the chest
                B = G[PAR[a]]; h = HEAD[a] - HEAD[PAR[a]]; tk = H[PAR[a]] + B @ (h + (np.array([0, -1.95, -1.05]) if kind == "h" else np.array([0, .15, -1.25]))); C2 = B @ R("x", -72 if kind == "h" else -35); toe = toe * (1 - t) + tk * t; C_ = np.array(q_(C_).slerp(q_(C2), t).to_matrix()); D_ = np.array(q_(D_).slerp(q_(B @ R("x", -62 if kind == "h" else -70)), t).to_matrix())
            ank = toe - C_ @ DIR[c]; la, lb = np.linalg.norm(DIR[a]), np.linalg.norm(DIR[b]); v = ank - H[a]; L = np.clip(np.linalg.norm(v), abs(la - lb) + .02, la + lb - .01); v = v / np.linalg.norm(v); B = G[PAR[a]]; bend = B @ (np.array([0, 1., .15]) if kind == "h" else np.array([0, -1., .15])); bend = bend - v * (bend @ v); bend /= np.linalg.norm(bend); x = (la * la - lb * lb + L * L) / (2 * L); kn = H[a] + v * x + bend * math.sqrt(max(0, la * la - x * x)); ak = H[a] + v * L
            r0 = np.array([0, 1., .15]) if kind == "h" else np.array([0, -1., .15]); Wa = fr(kn - H[a], bend) @ fr(DIR[a], r0).T; Wb = fr(ak - kn, bend) @ fr(DIR[b], r0).T; P[a] = B.T @ Wa; P[b] = Wa.T @ Wb; P[c] = Wb.T @ C_; P[d] = C_.T @ D_
    return P, loc


def keys(K):
    """[(seconds, {numbers}), ...] -> f(t), eased between keys."""
    K = [(t, {**ZERO, **k}) for t, k in K]
    for _, k in K: k["foldR"] = k["fold"] if k["foldR"] is None else k["foldR"]
    def f(t):
        i = max(0, min(len(K) - 2, sum(1 for x in K if x[0] <= t) - 1)); (a, A), (b, B) = K[i], K[i + 1]; u = float(ss(0, 1, (t - a) / (b - a))); return {n: A[n] * (1 - u) + B[n] * u for n in A}
    return f


def clips():
    S = lambda t, T, n=1, ph=0.: math.sin(math.tau * (n * t / T + ph)); C = {}
    stand = dict(n1=-6, n2=-10, n3=2, head=4, tp=0, tp2=6)
    def idle(t, T=6.): return pose({**stand, "z": -.10 + .045 * S(t, T), "chest": 1.2 * S(t, T, 1, .1), "n1": -6 + 2.2 * S(t, T, 1, -.1), "n2": -10 + 2.5 * S(t, T, 1, -.2), "nyaw": 7 * S(t, T, 1, .3), "hyaw": 5 * S(t, T, 1, .15), "head": 4 + 2 * S(t, T, 2), "jaw": 1.5 + 1.5 * S(t, T), "ty": 10 * S(t, T, 1, .5), "ty2": 24 * S(t, T, 1, .35), "tp2": 8 + 5 * S(t, T, 1, .1), "flap": 2 * S(t, T), "roll": .8 * S(t, T, 1, .25)})
    C["Idle"] = (6., idle, True)
    def rest(t, T=8.): b = S(t, T); return pose(dict(z=-1.66 + .05 * b, chest=1.4 * b, n1=-34, n2=-44, n3=16 + b, nyaw=96, nroll=-8, head=18, hyaw=12, jaw=1, tp=-6, tp2=10, ty=62, ty2=86 + 3 * b), {"hL": (-.15, .35, 0, 38), "hR": (.15, .35, 0, 38), "fL": (0, .55, 0, 30), "fR": (0, .35, 0, 30)})
    C["Rest"] = (8., rest, True)
    wake = keys([(0, dict(z=-1.66, n1=-34, n2=-44, n3=16, nyaw=96, nroll=-8, head=18, hyaw=12, tp=-6, tp2=10, ty=62, ty2=86)), (1.6, dict(z=-1.6, n1=-20, n2=-8, n3=6, nyaw=50, head=0, tp=-4, tp2=8, ty=50, ty2=60)), (3.2, dict(z=-.7, y=-.1, pitch=3, n1=-14, n2=-6, n3=0, nyaw=10, head=2, ty=20, ty2=26, fold=.92)), (4.2, dict(**stand, z=-.10))])
    def wk(t): e = float(1 - ss(1.4, 3.8, t)); return pose(wake(t), {"hL": (-.15 * e, .35 * e, 0, 38 * e), "hR": (.15 * e, .35 * e, 0, 38 * e), "fL": (0, .55 * e, .35 * math.sin(math.pi * ss(2., 2.9, t)), 30 * e), "fR": (0, .35 * e, .35 * math.sin(math.pi * ss(2.7, 3.6, t)), 30 * e)})
    C["Wake"] = (4.2, wk, False)
    op = keys([(0, dict(**stand, z=-.10)), (.5, dict(**stand, z=-.25, fold=.80, flap=8)), (1.5, dict(**{**stand, "n1": -2, "n2": -4}, z=-.02, fold=.05, flap=24, lag=12)), (2.1, dict(**stand, z=-.08, fold=0, flap=14, lag=2))])
    C["Unfold"] = (2.1, lambda t: pose(op(t)), False); C["Fold"] = (2.1, lambda t: pose(op(2.1 - t)), False)
    WT = 2.6; ST = 2.1
    def walk(t):
        F = {}
        for l, ph in (("hL", 0.), ("fL", .25), ("hR", .5), ("fR", .75)):
            u = (t / WT + ph) % 1.; st = .64
            if u < st: x = ST * (.5 - u / st); F[l] = (0, x, 0, 26 * float(ss(.78, 1, u / st)))
            else: v = (u - st) / (1 - st); e = float(ss(0, 1, v)); F[l] = (0, ST * (-.5 + e), .52 * math.sin(math.pi * v) ** 1.2, 26 * (1 - e) + 22 * math.sin(math.pi * v))
        return pose({**stand, "z": -.16 + .05 * S(t, WT, 2), "roll": 2.4 * S(t, WT, 1, .1), "yaw": 2.2 * S(t, WT, 1, .3), "chest": 1.2 * S(t, WT, 2, .2), "n1": -14 + 3 * S(t, WT, 2, .1), "n2": -14 + 2 * S(t, WT, 2, .3), "n3": 8, "nyaw": -5 * S(t, WT, 1, .3), "head": 10 - 2 * S(t, WT, 2, .2), "ty": 13 * S(t, WT, 1, .55), "ty2": 24 * S(t, WT, 1, .4), "tp2": 6}, F)
    C["Walk"] = (WT, walk, True)
    air = dict(fold=0., tuck=1., n1=-24, n2=-12, n3=6, head=20, tp=6, tp2=-8)
    def beat(t, T, amp): u = (t / T) % 1.; d = math.cos(math.tau * u); return dict(flap=6 + amp * d, lag=-.55 * amp * math.cos(math.tau * (u - .17)) * -1 * -1 + 0, z=-.32 * math.cos(math.tau * (u - .06)), fold=.24 * max(0., math.sin(math.tau * (u - .5))) ** 1.5)
    def fly(t, T=1.9): b = beat(t, T, 36); b["lag"] = 20 * math.cos(math.tau * (t / T - .20)); return pose({**air, **b, "pitch": 4 + 2 * S(t, T, 1, .2), "n1": -24 + 3 * S(t, T), "head": 21 - 3 * S(t, T), "ty": 5 * S(t, T * 2 / 2, 1, .4), "tp": 6 + 5 * S(t, T, 1, .4), "tp2": -8 + 9 * S(t, T, 1, .2)})
    C["Fly"] = (1.9, fly, True)
    def glide(t, T=6.): return pose({**air, "flap": 9 + 2.5 * S(t, T, 2), "lag": 5 + 3 * S(t, T, 2, -.1), "roll": 3 * S(t, T), "nyaw": -8 * S(t, T, 1, .1), "ty": 8 * S(t, T, 1, .3), "ty2": 16 * S(t, T, 1, .15), "tp2": -6 + 4 * S(t, T, 2), "z": .06 * S(t, T)})
    C["Glide"] = (6., glide, True)
    up = keys([(0, dict(**stand, z=-.08, fold=0, flap=14, lag=2)), (.8, dict(z=-1.05, y=-.25, pitch=-5, n1=-10, n2=-22, n3=6, head=10, fold=0, flap=50, lag=24, tp=10, tp2=10)), (1.15, dict(z=.45, y=.25, pitch=14, n1=-8, n2=-10, head=-4, fold=0, flap=22, lag=30, tp=-14, tp2=-10, tuck=.05)), (1.5, dict(z=.7, y=.2, pitch=16, n1=-14, n2=-16, head=0, fold=0, flap=-34, lag=8, tp=-16, tp2=-12, tuck=.75)), (2.1, dict(**{**air, "tuck": 1.}, z=.2, pitch=14, flap=44, lag=-18)), (2.8, dict(**{**air, "head": 18}, z=0, pitch=6, flap=-30, lag=20)), (3.4, dict(**air, pitch=4, flap=42, lag=6, z=-.32))])
    C["TakeOff"] = (3.4, lambda t: pose(up(t), {"hL": (0, 0, 0, 34 * float(ss(.85, 1.15, t))), "hR": (0, 0, 0, 34 * float(ss(.85, 1.15, t)))}), False)
    dn = keys([(0, dict(**air, pitch=4, flap=42, lag=6, z=-.32)), (.6, dict(**{**air, "tuck": .7}, pitch=20, flap=-22, lag=26, z=.3)), (1.1, dict(z=.7, pitch=24, tuck=.25, n1=-26, n2=-14, n3=2, head=6, fold=0, flap=52, lag=-14, tp=-16, tp2=-14)), (1.5, dict(z=.35, pitch=15, tuck=0, n1=-22, n2=-14, head=8, fold=0, flap=-26, lag=24, tp=-10, tp2=-8)), (1.85, dict(z=-.95, pitch=-2, n1=-18, n2=-18, n3=6, head=14, fold=0, flap=30, lag=14, tp=8, tp2=12)), (2.6, dict(**stand, z=-.08, fold=0, flap=14, lag=2))])
    C["Land"] = (2.6, lambda t: pose(dn(t), {"fL": (0, 0, .5 * float(1 - ss(1.4, 1.75, t)), 0), "fR": (0, 0, .5 * float(1 - ss(1.4, 1.75, t)), 0)}), False)
    ro = keys([(0, dict(**stand, z=-.10)), (.7, dict(z=-.42, y=-.3, pitch=3, n1=14, n2=-34, n3=-22, head=-6, jaw=4, fold=.75, flap=10, tp=4, ty2=14)), (1.2, dict(z=.10, y=.2, pitch=5, chest=3, n1=-4, n2=6, n3=10, head=14, jaw=40, fold=.30, flap=34, lag=16, tp=-6, tp2=-10)), (2.5, dict(z=.06, y=.2, pitch=5, chest=3, n1=-8, n2=0, n3=8, head=8, jaw=43, nyaw=14, fold=.24, flap=38, lag=18, tp=-6, tp2=-12)), (3.1, dict(z=-.2, n1=-12, n2=-14, head=6, jaw=12, fold=.7, flap=12)), (3.9, dict(**stand, z=-.10))])
    def roar(t): k = ro(t); a = float(ss(1.1, 1.3, t) * ss(2.7, 2.4, t)); k["head"] += a * 1.6 * math.sin(t * 46); k["jaw"] += a * 1.5 * math.sin(t * 58); k["lag"] += a * 3 * math.sin(t * 37); return pose(k)
    C["Roar"] = (3.9, roar, False)
    bi = keys([(0, dict(**stand, z=-.10)), (.65, dict(z=-.35, y=-.55, pitch=2, n1=26, n2=-46, n3=-26, head=8, jaw=14, fold=.88)), (.90, dict(z=-.45, y=.75, pitch=-6, n1=-44, n2=-4, n3=16, head=16, jaw=40, fold=.85, flap=6)), (1.0, dict(z=-.45, y=.8, pitch=-6, n1=-46, n2=-4, n3=16, head=14, jaw=2, fold=.85, flap=6)), (1.25, dict(z=-.4, y=.5, pitch=-4, n1=-34, n2=-16, n3=6, head=6, jaw=2, nyaw=10)), (1.9, dict(**stand, z=-.10))])
    C["Bite"] = (1.9, lambda t: pose(bi(t)), False)
    ta = keys([(0, dict(**stand, z=-.10)), (.7, dict(z=-.35, yaw=-16, n1=-14, nyaw=40, ty=-62, ty2=-46, tp=-6, fold=.9)), (1.05, dict(z=-.4, yaw=18, n1=-14, nyaw=-10, ty=40, ty2=-30, tp=-4, tp2=4, fold=.84, flap=8)), (1.35, dict(z=-.35, yaw=26, n1=-10, nyaw=-34, ty=84, ty2=58, tp=-4, fold=.86)), (2.3, dict(**stand, z=-.10))])
    C["TailSweep"] = (2.3, lambda t: pose(ta(t)), False)
    br = keys([(0, dict(**stand, z=-.10)), (1.0, dict(z=-.2, y=-.45, pitch=6, chest=5, n1=20, n2=-40, n3=-24, head=-2, jaw=6, fold=.6, flap=16)), (1.35, dict(z=-.35, y=.3, pitch=0, n1=-24, n2=-8, n3=10, head=18, jaw=34, nyaw=-26, fold=.45, flap=24, lag=10)), (2.7, dict(z=-.35, y=.3, pitch=0, n1=-26, n2=-6, n3=10, head=16, jaw=36, nyaw=28, fold=.45, flap=22, lag=10)), (3.6, dict(**stand, z=-.10))])
    C["Breath"] = (3.6, lambda t: pose(br(t)), False)
    hu = keys([(0, dict(**stand, z=-.10)), (.16, dict(z=-.24, y=-.2, roll=3, n1=6, n2=-24, n3=-14, nyaw=-24, head=-10, jaw=20, fold=.9)), (.85, dict(**stand, z=-.10))]); C["Hurt"] = (.85, lambda t: pose(hu(t)), False)
    sg = keys([(0, dict(**stand, z=-.10)), (.3, dict(z=-.5, y=-.5, roll=7, pitch=-3, n1=4, n2=-30, nyaw=44, nroll=16, head=-14, jaw=26, fold=.55, foldR=.85, flap=14, ty=-34)), (1.0, dict(z=-1.05, y=-.35, roll=9, pitch=-6, n1=-40, n2=-34, n3=6, nyaw=26, nroll=10, head=2, jaw=16, fold=.5, foldR=.9, flap=-6, ty=-20, ty2=-30)), (2.1, dict(z=-1.0, y=-.3, roll=7, pitch=-5, n1=-42, n2=-36, n3=8, nyaw=16, head=4, jaw=12, fold=.6, foldR=.9, flap=-4, ty=-16, ty2=-20)), (3.0, dict(**stand, z=-.10))]); C["Stagger"] = (3.0, lambda t: pose(sg(t), {"fL": (0, .35 * float(ss(.1, .35, t) * ss(2.9, 2.5, t)), 0, 0)}), False)
    de = keys([(0, dict(**stand, z=-.10)), (.6, dict(z=-.3, y=-.3, roll=-5, n1=16, n2=-20, n3=-16, head=-20, jaw=36, fold=.4, flap=30, lag=10)), (1.7, dict(z=-.9, y=.1, roll=8, pitch=-5, n1=-10, n2=-10, nyaw=-24, head=0, jaw=24, fold=.35, foldR=.7, flap=6, ty=30)), (2.7, dict(z=-1.55, y=.15, roll=12, pitch=-3, n1=-38, n2=-34, n3=4, nyaw=-44, nroll=-14, head=6, jaw=18, fold=.35, foldR=.8, flap=-16, lag=-4, ty=44, ty2=30)), (3.6, dict(z=-1.72, y=.15, roll=13, pitch=-2, n1=-52, n2=-46, n3=24, nyaw=-58, nroll=-26, head=22, jaw=14, fold=.38, foldR=.85, flap=-26, lag=-8, ty=50, ty2=44)), (5.0, dict(z=-1.74, y=.15, roll=13, pitch=-2, n1=-53, n2=-47, n3=25, nyaw=-59, nroll=-28, head=22, jaw=9, fold=.40, foldR=.86, flap=-27, lag=-9, ty=51, ty2=48))])
    C["Death"] = (5., lambda t: pose(de(t), {"hL": (-.2, .3 * float(ss(1.2, 2.7, t)), 0, 38 * float(ss(1.5, 2.8, t))), "hR": (.2, .3 * float(ss(1.2, 2.7, t)), 0, 38 * float(ss(1.5, 2.8, t))), "fL": (0, .5 * float(ss(1.2, 2.7, t)), 0, 28 * float(ss(1.5, 2.8, t))), "fR": (0, .5 * float(ss(1.2, 2.7, t)), 0, 28 * float(ss(1.5, 2.8, t)))}), False)
    return C


def animate(arm, only=None):
    rest = {b.name: np.array(b.matrix_local.to_3x3()) for b in arm.data.bones}; arm.animation_data_create(); bpy.context.scene.render.fps = FPS
    for pb in arm.pose.bones: pb.rotation_mode = "QUATERNION"
    for name, (T, f, loop) in clips().items():
        if only and name not in only: continue
        act = bpy.data.actions.new(name); arm.animation_data.action = act; n = round(T * FPS); prev = {}; st = 1 if T < 2 else 2
        for i in sorted({*range(0, n + 1, st), n}):
            P, loc = f((i / FPS) % T if loop and i == n else i / FPS)
            for b, m in P.items():
                q = q_(rest[b].T @ m @ rest[b])
                if b in prev and prev[b].dot(q) < 0: q.negate()
                prev[b] = q; pb = arm.pose.bones[b]; pb.rotation_quaternion = q; pb.keyframe_insert("rotation_quaternion", frame=i)
            pb = arm.pose.bones["hips"]; pb.location = (rest["hips"].T @ loc).tolist(); pb.keyframe_insert("location", frame=i)
        act.use_fake_user = True
    arm.animation_data.action = None
    for pb in arm.pose.bones: pb.matrix_basis = Matrix.Identity(4)
