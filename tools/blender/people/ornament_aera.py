"""Aera's embroidery: scrolling vines, a woven knot and the long panel. python ornament_aera.py <out.png>. White = gold thread."""
import sys, math
import numpy as np
CELLS = {"apanel": (0, 0, 1, 3), "aknot": (1, 0, 2, 2), "aspray": (1, 2, 2, 2), "ahem": (3, 0, 1, 1), "aplain": (3, 3, 1, 1)}


def draw(size=8192):
    from PIL import Image, ImageDraw
    img = Image.new("L", (size, size), 0); d = ImageDraw.Draw(img); C = size / 4

    class Pen:      # x -.5..+.5 across the cell in cell heights' own metres: s = how many units tall the cell is
        def __init__(p, cell, tall=1.): p.c = CELLS[cell]; p.t = tall
        def at(p, x, y, m=1): c, r, w, h = p.c; return ((c + (.5 + m * x) * w) * C, (r + (1 - y / p.t) * h) * C)
        def line(p, P, w0, w1=None, mid=None, both=True):
            P = np.array(P, float); n = len(P); w1 = w0 if w1 is None else w1; mid = max(w0, w1) if mid is None else mid; N = int(40 + 900 * np.abs(np.diff(P, axis=0)).sum()); Q = np.zeros((N, 2))
            for i, s in enumerate(np.linspace(0, 1, N)):
                k = min(int(s * (n - 1)), n - 2); f = s * (n - 1) - k; a, b, c, e = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, n - 1)]; Q[i] = .5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - e) * f * f + (3 * b - a - 3 * c + e) * f ** 3)
            W = np.interp(np.linspace(0, 1, N), [0, .4, 1], [w0, mid, w1]) / 2; u = p.c[2] * C
            for m in ((1, -1) if both else (1,)):
                for (x, y), w in zip(Q, W): X, Y = p.at(x, y, m); R = max(1.5, w * u); d.ellipse([X - R, Y - R, X + R, Y + R], fill=255)
        def curl(p, x, y, r, a0, turns, w, both=True):      # a scroll that winds in to a bead
            t = np.linspace(0, 1, 40); a = a0 + turns * 2 * math.pi * t; rr = r * (1 - .80 * t); ox, oy = x - r * math.cos(a0), y - r * math.sin(a0); P = [(ox + q * math.cos(b), oy + q * math.sin(b)) for q, b in zip(rr, a)]; p.line(P[::3] + [P[-1]], w, w * .7, w, both); p.dot(*P[-1], w * 1.1, both)
        def dot(p, x, y, r, both=True):
            u = p.c[2] * C
            for m in ((1, -1) if both else (1,)): X, Y = p.at(x, y, m); d.ellipse([X - r * u, Y - r * u, X + r * u, Y + r * u], fill=255)
        def leaf(p, x, y, a, L, w, both=True):
            t = np.linspace(0, 1, 18); s = np.sin(t ** .75 * math.pi) * w; e = np.array([math.cos(a), math.sin(a)]); n = np.array([-e[1], e[0]]); A = np.array([x, y]) + np.outer(t * L, e)
            for m in ((1, -1) if both else (1,)): d.polygon([p.at(*q, m) for q in np.concatenate([A + s[:, None] * n, (A - s[:, None] * n)[::-1]])], fill=255)
        def vine(p, P, w, leaves=5, L=.05, both=True, side0=1):
            p.line(P, w, w * .45, w, both); P = np.array(P, float); n = len(P)
            for i in range(leaves):
                s = (i + .6) / leaves * (n - 1); k = min(int(s), n - 2); q = P[k] + (P[k + 1] - P[k]) * (s - k); t = P[k + 1] - P[k]; a = math.atan2(t[1], t[0]); sd = side0 * (1 if i % 2 else -1); g = 1 - .45 * i / leaves; b = a + sd * .75; e = q + np.array([math.cos(b), math.sin(b)]) * L * .45 * g; p.line([q, e], w * .5, w * .4, None, both); p.leaf(*e, b - sd * .25, L * g, L * .23 * g, both)

    def knot(p, cx, cy, r, w):      # a woven lattice of lozenges, with a pair of scrolls and a pointed loop above and below
        S = lambda P: [(cx + a * r, cy + b * r) for a, b in P]; seg = lambda A, B: p.line(S([A, B]), w * .85)
        for o in (-.20, 0, .20):      # the weave
            for g in (1, -1): p.line(S([(-.30 + o * .5, g * (-.30) - g * o * .5), (.30 + o * .5, g * .30 - g * o * .5)]), w * .8, both=False)
        for g in (1, -1):
            seg((.30, .20 * g), (.42, .0)); p.curl(cx + .60 * r, cy + .42 * g * r, .17 * r, -g * 2.2, .95 * g, w * .9); p.line(S([(.10, .32 * g), (.20, .24 * g), (.36, .24 * g), (.50, .29 * g)]), w * .9)
            p.curl(cx + .34 * r, cy + .66 * g * r, .12 * r, -g * 2.4, .95 * g, w * .8); p.line(S([(0, .30 * g), (.10, .44 * g), (.25, .58 * g)]), w * .8)
            p.line(S([(0, .30 * g), (.15, .50 * g), (.13, .70 * g), (0, .92 * g)]), w * .9); p.leaf(*S([(0, .46 * g)])[0], g * math.pi / 2, .30 * r, .05 * r); p.leaf(*S([(0, .94 * g)])[0], g * math.pi / 2, .16 * r, .035 * r); p.leaf(*S([(.52, .06 * g)])[0], g * .45, .24 * r, .04 * r)

    # the long panel, three units tall: a small spray under the clasp, a stem with paired leaves, the knot, and vines rising from the hem
    p = Pen("apanel", 3.)
    for i, (x, y) in enumerate(((.10, 2.62), (.20, 2.70), (.28, 2.82))): p.line([(0, 2.42 - .04 * i), (x * .6, y - .16), (x, y)], .010, .006); p.leaf(x, y, 1.1 - .2 * i, .085, .022)
    for x, y in ((.06, 2.36), (.13, 2.46), (.05, 2.24)): p.leaf(x, y, -1.2, .07, .020)
    p.line([(0, 2.42), (0, 1.62)], .011, .006, None, False)
    for i in range(5): y = 2.12 - i * .115; p.line([(0, y), (.05, y + .05), (.09, y + .055)], .008, .005); p.leaf(.09, y + .055, .5, .080 - .006 * i, .020)
    knot(p, 0, 1.14, .40, .019)
    p.vine([(.01, .30), (.09, .42), (.13, .56), (.10, .70), (.16, .80)], .013, 6, .080); p.vine([(.02, .28), (.17, .33), (.28, .44), (.32, .60), (.27, .74)], .013, 7, .085, True, -1); p.vine([(.04, .26), (.22, .25), (.35, .30), (.41, .42), (.40, .55)], .012, 5, .070); p.curl(.115, .60, .045, 0, 1.1, .010); p.leaf(0, .30, math.pi / 2, .30, .030)
    for x in (.445,): p.line([(x, .02), (x, 2.98)], .008)
    # the big knot for the sleeves
    p = Pen("aknot"); knot(p, 0, .52, .40, .020)
    for g in (1, -1): p.vine([(.05, .52 + .36 * g), (.18, .52 + .40 * g), (.29, .52 + .34 * g), (.36, .52 + .24 * g)], .009, 5, .050, True, g)
    # the bodice, front and back: vines that climb from the waist and open over the ribs and shoulders
    p = Pen("aspray"); p.line([(0, .04), (0, .50)], .006, .004, None, False)
    p.vine([(.015, .06), (.08, .16), (.10, .30), (.06, .42), (.11, .52)], .0095, 8, .050); p.vine([(.02, .05), (.15, .12), (.215, .25), (.20, .40), (.25, .52), (.23, .64)], .0095, 10, .052, True, -1); p.vine([(.10, .52), (.13, .62), (.22, .72), (.31, .78), (.40, .79)], .0085, 8, .048); p.vine([(.03, .50), (.05, .60), (.035, .70), (.07, .80)], .008, 6, .040, True, -1)
    p.curl(.165, .31, .032, 0, 1.2, .006); p.curl(.06, .22, .022, math.pi, -1.2, .005)
    for i in range(5): p.leaf(0, .10 + i * .085, math.pi / 2, .055, .010)
    # the hem: half a repeat, mirrored by the mesh
    p = Pen("ahem"); L = lambda P, *a, **k: p.line(P, *a, both=False, **k)
    for y in (.045, .115): L([(-.5, y), (.5, y)], .022)
    p.vine([(-.48, .16), (-.36, .30), (-.18, .36), (0., .30), (.10, .38), (.08, .52), (-.04, .55)], .018, 8, .105, False); p.vine([(.48, .16), (.44, .36), (.47, .58), (.40, .80), (.44, .95)], .016, 7, .10, False); p.vine([(-.48, .20), (-.45, .42), (-.34, .56), (-.20, .62)], .014, 5, .085, False, -1)
    return img


if __name__ == "__main__": draw().resize((4096, 4096), 1).save(sys.argv[1]); print("ok")
