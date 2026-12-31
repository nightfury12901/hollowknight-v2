"""What grew over the Rootbound Monarch. The stone body, its ruined shoulder and every clip stay as they were in monarch_v3;
this is a second skin on the same skeleton that takes the place of its plain tubes, box crown and gem eyes:
a drowned king's face in wood, the broken crown, roots that lie on the stone, a taloned hand, and the heart in its cage."""
import math, os
import numpy as np
from sculpt import *
import nightfolk as NF
TAU = math.tau

def stone_body():
    """The v3 stone, to lay roots on: (tree, function that casts a ray)."""
    import bpy
    from mathutils import Vector
    from mathutils.bvhtree import BVHTree
    root = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../..")); old = set(bpy.data.objects); acts = set(bpy.data.actions)
    bpy.ops.import_scene.gltf(filepath=root + "/assets/characters/vareth/monarch_v3.glb"); new = [o for o in bpy.data.objects if o not in old]; V, F = [], []
    for o in new:
        if o.type != "MESH": continue
        keep = [i for i, m in enumerate(o.data.materials) if m.name.split(".")[0] in ("monarch_body", "monarch_stone", "monarch_stone_dark")]; V = [o.matrix_world @ v.co for v in o.data.vertices]; F = [tuple(p.vertices) for p in o.data.polygons if p.material_index in keep]
    for o in new: bpy.data.objects.remove(o)
    for a in [a for a in bpy.data.actions if a not in acts]: bpy.data.actions.remove(a)
    t = BVHTree.FromPolygons(V, F)
    def cast(c, d, far=1.1):
        """Where the stone's outer face is, looking back at c from outside along d."""
        d = np.asarray(d, float) / np.linalg.norm(d); h = t.ray_cast(Vector(np.asarray(c) + d * far), Vector(-d), far); return (np.array(h[0]), np.array(h[1])) if h[0] is not None else (np.asarray(c) + d * .3, d)
    return cast

def make(s):
    C = V3; cast = stone_body(); r = s.rng; s.light = "#ffc24a"; w, bk, br = "root", "darkbark", "bronze"
    s.paint["root"].update(a="#5e4a36", b="#241a12", wear="#86705a"); s.paint["darkbark"].update(a="#4a3a2a", b="#1a130d"); s.paint["bronze"].update(a="#6b5430", b="#2d2a1c", wear="#b8935a")
    # ---- the face: long, shut-mouthed, patient; carved by nobody
    h = "head"; f = lambda x, y, z: C(x, .34 + y, 3.98 + z)
    s.ball(f(0, .02, .04), C(.225, .150, .300), bk, h, .06); s.tube([f(0, .06, -.14), f(0, .05, -.30)], [.165, .110], bk, h, .06); s.ball(f(0, .130, .215), C(.175, .055, .080), bk, h, .05)
    for sx in (-1, 1):
        s.ball(f(sx * .085, .175, .060), C(.066, .060, .046), "void", h, .025, rotm("Y", sx * 12), sub=True); NF.bead(s, f(sx * .082, .110, .055), C(.026, .018, .016), "eye", h); s.tube([f(sx * .020, .185, .100), f(sx * .100, .175, .135), f(sx * .195, .100, .105)], [.034, .042, .028], bk, h, .022)
        s.ball(f(sx * .125, .130, -.045), C(.060, .045, .070), bk, h, .04); s.tube([f(sx * .155, .110, -.02), f(sx * .100, .150, -.12), f(sx * .085, .140, -.20)], [.022, .020, .012], bk, h, .02); s.tube([f(sx * .165, .10, -.06), f(sx * .125, .12, -.17)], .013, "void", h, .02, sub=True)
    s.tube([f(0, .165, .125), f(0, .215, .020), f(0, .228, -.045)], [.028, .034, .044], bk, h, .022); s.ball(f(0, .185, -.135), C(.075, .035, .012), "void", h, .014, sub=True); s.ball(f(0, .165, -.110), C(.085, .035, .020), bk, h, .018); s.ball(f(0, .160, -.165), C(.062, .035, .022), bk, h, .018)
    # beard and hair: roots that fall from jaw and temple and lie on the breast
    for i in range(23):
        t = (i / 22) * 2 - 1; a = f(.150 * t, .135 - .10 * t * t, -.150 + .05 * abs(t)); L = .80 - .36 * abs(t) + r.uniform(-.10, .10); P = [a]
        for k in range(1, 6): q = k / 5; x = a[0] * (1 + .55 * q) + .030 * math.sin(q * 5 + i * 1.7); z = a[2] - L * q; hit = cast(C(x, 0, z), (0, 1, 0))[0][1]; P.append(C(x, max(hit + .035, a[1] + .02 - .03 * q), z))
        s.rod(P, np.array([.030, .028, .024, .018, .011, .001]) * r.uniform(.75, 1.2), w if i % 3 else bk, [h, h, "neck", "chest", "chest", "chest"], 7, 20, 1., .10)
    for sx in (-1, 1):
        for j in range(4): a = f(sx * (.185 + .012 * j), .02 - .06 * j, .12 - .05 * j); s.rod([a, a + C(sx * .07, .02, -.16), a + C(sx * .10, .05, -.40 - .04 * j), a + C(sx * (.15 + .05 * j), .10, -.62)], [.032, .028, .020, .001], w, [h, h, "neck", "chest"], 7, 16, 1., .1)
        # the two great horns: roots that went looking for light
        A = s.rod([f(sx * .15, -.06, .16), f(sx * .34, -.16, .30), f(sx * .58, -.24, .36), f(sx * .78, -.20, .54), f(sx * .84, -.08, .78), f(sx * .76, .02, .94)], [.085, .078, .062, .045, .026, .002], w, h, 11, 34, 1., .16)
        for t, d, L in ((.30, (sx * .2, -.4, .9), .34), (.52, (sx * .9, -.1, .4), .30), (.70, (sx * -.3, .3, .9), .24), (.82, (sx * .8, .3, .4), .16)): a = A[int(t * 33)]; d = C(*d) / np.linalg.norm(d); s.rod([a, a + d * L * .5 + C(0, 0, -.02), a + d * L], [.036, .024, .001], w, h, 7, 9, 1., .14)
    # ---- the crown he was drowned in: tall bronze, bent, two points missing
    cr = lambda a, z, R=1.: f(math.sin(a) * .262 * R, -.03 + math.cos(a) * .215 * R, .235 + z + .035 * math.sin(a + .6)); s.rod([cr(a, 0) for a in np.linspace(0, TAU, 41)], .018, br, h, 8, None, .8); s.rod([cr(a, .072, 1.03) for a in np.linspace(0, TAU, 41)], .012, br, h, 7, None, .8)
    for i in range(36): a = TAU * i / 36; s.rod([cr(a, 0), cr(a + .087, .072, 1.03)], .0055, br, h, 4)
    for i in range(9):
        a = TAU * i / 9; L = (.40, .27, .34, .10, .30, .27, .32, .13, .29)[i]; b = cr(a, .06, 1.03); d = C(math.sin(a) * .20, math.cos(a) * .20, 1); s.rod([b, b + d * L * .22, b + d * L * .60, b + d * L], [.026, .040, .026, .0015 if L > .2 else .016], br, h, 6, 9, .35)
        s.ball(cr(a, .030, 1.05), C(.020, .020, .026), "glow" if i == 0 else br, h, .003)
    # ---- the heart: a knot of sapwood holding a coal of light, caged by ribs of root
    hc = C(.005, cast(C(0, 0, 2.95), (0, 1, 0))[0][1] + .02, 2.95); s.ball(hc, C(.135, .085, .165), "glow", "chest", .02)
    for i in range(16): a = TAU * i / 16 + r.uniform(-.1, .1); d = C(math.sin(a), 0, math.cos(a)); R1 = r.uniform(.42, .72); q = [hc + d * .075 + C(0, .105, 0), hc + d * .13 + C(0, .090, 0), hc + d * .21 + C(0, .030, 0)]; [q.append(cast(C((hc + d * R)[0], 0, (hc + d * R)[2]), (0, 1, 0))[0] + C(0, .012, 0)) for R in (.33, (R1 + .33) / 2, R1)]; s.rod(q, np.array([.006, .020, .032, .028, .019, .001]) * (1.25 if i % 2 else .8), w if i % 3 else bk, "chest", 8, 22, 1., .12)
    s.rod([hc + C(math.sin(a) * .245, .035, math.cos(a) * .285) for a in np.linspace(.5, 5.4, 34)], .020, br, "chest", 8, None, .7); s.shards(hc + C(.12, .05, -.16), (.6, .7, -.5), 5, .13, .014, "glow", "chest", .5)
    # ---- roots that lie on the stone
    def lay(A, B, bones, a0, turns, rad, n=46, mat=w, off=.55, ease=1.):
        A, B = np.asarray(A, float), np.asarray(B, float); ax = (B - A) / np.linalg.norm(B - A); _, u, v = frame(ax); P = []
        for t in np.linspace(0, 1, n): an = a0 + turns * TAU * t ** ease; d = u * math.cos(an) + v * math.sin(an); P.append(cast(A + (B - A) * t, d, .85)[0] + d * rad * off)
        P = np.array(P)
        for _ in range(3): P[1:-1] = .5 * P[1:-1] + .25 * (P[:-2] + P[2:])
        return s.rod(P, np.interp(np.linspace(0, 1, n), [0, .15, .75, 1], [rad * .7, rad, rad * .75, rad * .15]), mat, bones, 8, None, 1., .13)
    R_ = ["shoulder_r", "upperarm_r", "upperarm_r", "forearm_r", "forearm_r"]
    for i in range(5): lay((-1.02, -.02, 3.30), (-1.16, .10, 1.72), R_, i * 1.26, .85 + .12 * (i % 3), (.070, .048, .060, .040, .052)[i], mat=bk if i == 2 else w)
    for i in range(4): lay((-1.10, .0, 2.95), (-1.14, .12, 1.62), ["upperarm_r", "forearm_r", "forearm_r"], .6 + i * 1.57, -1.2, .024)
    for sx, S_ in ((-1, "r"), (1, "l")):
        for i in range(4 if sx < 0 else 3): P = lay((sx * .84, -.12, 1.02), (sx * .88, -.02, .12), ["thigh_" + S_, "shin_" + S_, "shin_" + S_], i * 2.1, .8, (.052, .038, .046, .030)[i], 34)
        for i in range(7): a = TAU * i / 7 + .3; o = C(sx * .90, .02, .16); d = C(math.sin(a), math.cos(a), 0); s.rod([o + d * .26 + C(0, 0, .10), o + d * .42 + C(0, 0, .0), o + d * (.60 + .10 * (i % 3)) - C(0, 0, .10), o + d * (.78 + .14 * (i % 3)) - C(0, 0, .155)], [.046, .040, .024, .002], w, "foot_" + S_, 7, 12, 1., .12)
    for i in range(3): P = lay((1.20, .0, 2.30 - .22 * i), (1.21, .03, 2.24 - .22 * i), "forearm_l", 0, 1.02, .030, 30, br, .5); [s.ball(P[k], .036, br, "forearm_l", .003) for k in range(2, 30, 5)]
    # ---- the living shoulder: a thicket, not poles
    for i in range(13):
        a = TAU * i / 13 * .8 - .8; o = cast(C(-1.0, -.06, 3.22), (-.35 * math.cos(a) - .15, .5 * math.sin(a), 1.))[0]; lean = C(-.45 * r.uniform(.4, 1.3), math.sin(a) * .45, 1.); lean /= np.linalg.norm(lean); L = r.uniform(.55, 1.15); side = C(r.normal(), r.normal(), 0) * .10
        A = s.rod([o - lean * .12, o + lean * L * .3 + side, o + lean * L * .65 - side * .6, o + lean * L + side * 1.4], np.array([.062, .050, .032, .002]) * (.7 + .45 * L), w if i % 4 else bk, "shoulder_r", 8, 20, 1., .15)
        for t in (.42, .62, .8): q = A[int(t * 19)]; d = lean + C(r.normal(), r.normal(), r.uniform(-.2, .4)) * .75; d /= np.linalg.norm(d); l = .30 * L * (1.2 - t); s.rod([q, q + d * l * .5 + C(0, 0, .02), q + d * l], [.020, .013, .0008], w, "shoulder_r", 5, 7, 1., .12)
    s.paint["flesh"].update(a="#4d2f55", b="#22122a")
    for i in range(16): d = C(-r.uniform(.2, 1.), r.uniform(-.8, 1.), r.uniform(-.1, .9)); q, n = cast(C(-1.08, -.03, r.uniform(2.6, 3.25)), d); e = r.uniform(.022, .055); NF.bead(s, q + n * e * .4, C(e, e, e * 1.15), "flesh", "shoulder_r" if q[2] > 3.05 else "upperarm_r")
    # ---- the hand that drags: five talons of root
    for i in range(5):
        a = -1.1 + .55 * i; o = C(-1.25 + .19 * math.sin(a), .16 + .10 * math.cos(a), 1.42); d = C(math.sin(a) * .55, .42 + .25 * math.cos(a), 0); s.rod([o + C(0, 0, .22), o, o + d * .22 - C(0, 0, .26), o + d * .30 - C(0, 0, .52), o + d * .12 - C(0, 0, .74)], [.050, .066, .054, .036, .002], w if i % 2 else bk, "hand_r", 9, 22, 1., .13); k_ = o + d * .22 - C(0, 0, .26); s.ball(k_, .062, bk, "hand_r", .02)

def quiet(arm):
    """The clips belong to monarch_v3; this file carries none."""
    import bpy
    arm.animation_data_clear()
    for a in list(bpy.data.actions): bpy.data.actions.remove(a)
