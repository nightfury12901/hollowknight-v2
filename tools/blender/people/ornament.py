"""The ornament sheet: every engraved or embroidered mark in the game, drawn once. White = inlay.
python ornament.py <out.png> [size].  Four by four cells; CELLS gives name -> (column, row from the top, width, height)."""
import sys, math
import numpy as np

CELLS = {"crest": (0, 0, 2, 2), "plate": (2, 0, 1, 1), "bracer": (3, 0, 1, 1), "strip": (2, 1, 1, 1), "corner": (3, 1, 1, 1),
         "root": (0, 2, 1, 1), "star": (1, 2, 1, 1), "rune": (2, 2, 1, 1), "wave": (3, 2, 1, 1), "greave": (0, 3, 1, 1), "crown": (1, 3, 1, 1), "knot": (2, 3, 1, 1), "sun": (3, 3, 1, 1)}


def uv(cell, u, v):
    """Cell-local u, v (0..1, v up) -> sheet uv. A margin keeps the neighbours out."""
    c, r, w, h = CELLS[cell]; u = np.clip(u, .012, .988); v = np.clip(v, .012, .988); return (c + u * w) / 4, 1 - (r + (1 - v) * h) / 4


def draw(size=4096):
    from PIL import Image, ImageDraw
    img = Image.new("L", (size, size), 0); d = ImageDraw.Draw(img); C = size / 4

    def pen(cell, sym=True):
        c, r, w, h = CELLS[cell]; ox, oy, W, H = c * C, r * C, w * C, h * C
        T = lambda p, m: (ox + (.5 + m * p[0]) * W, oy + (1 - p[1]) * H)
        def blade(pts, w0, w1=0., mid=None, mirror=True):
            """A stroke that swells and tapers along a smooth path: x from -.5 to .5, y from 0 to 1."""
            P = np.array(pts, float); t = np.linspace(0, 1, len(P)); tt = np.linspace(0, 1, 60); n = len(P)
            Q = np.zeros((60, 2))
            for i, s in enumerate(tt):      # Catmull-Rom
                k = min(int(s * (n - 1)), n - 2); f = s * (n - 1) - k; a, b, c_, e = P[max(k - 1, 0)], P[k], P[k + 1], P[min(k + 2, n - 1)]
                Q[i] = .5 * (2 * b + (c_ - a) * f + (2 * a - 5 * b + 4 * c_ - e) * f * f + (3 * b - a - 3 * c_ + e) * f ** 3)
            g = np.gradient(Q, axis=0); g /= np.maximum(np.linalg.norm(g, axis=1, keepdims=True), 1e-9); nn = np.stack([-g[:, 1], g[:, 0]], 1)
            m_ = w0 if mid is None else mid; wd = np.interp(tt, [0, .35, 1], [w0, m_, w1])[:, None] / 2
            for m in ((1, -1) if (sym and mirror) else (1,)):
                poly = [T(p, m) for p in np.concatenate([Q + nn * wd, (Q - nn * wd)[::-1]])]; d.polygon(poly, fill=255)
        def ring(x, y, r0, w_, fill=False):
            for m in ((1, -1) if sym and x else (1,)):
                a = T((x, y), m); R = r0 * W; k = w_ * W; d.ellipse([a[0] - R, a[1] - R, a[0] + R, a[1] + R], outline=255, width=max(1, int(k)), fill=255 if fill else None)
        def poly(pts, fill=255):
            for m in ((1, -1) if sym else (1,)): d.polygon([T(p, m) for p in pts], fill=fill)
        return blade, ring, poly

    # crest: one sword and six curved blades, the Seven; read from afar it is a crown of thorns
    b, r, p = pen("crest")
    p([(0, .02), (.017, .07), (.020, .60), (0, .60)]); p([(0, .02), (0, .60), (.020, .60)])
    p([(0, .615), (.075, .632), (.098, .655), (.070, .648), (.018, .640), (0, .640)]); p([(0, .64), (.015, .64), (.015, .73), (0, .73)]); p([(0, .73), (.020, .75), (0, .785)])
    b([(.012, .30), (.10, .36), (.185, .47), (.200, .60), (.150, .74), (.105, .84)], .016, 0, .044)
    b([(.012, .22), (.13, .27), (.255, .39), (.300, .55), (.270, .70), (.225, .80)], .016, 0, .044)
    b([(.012, .15), (.14, .18), (.300, .28), (.385, .43), (.400, .56), (.370, .66)], .016, 0, .042)
    for q in ([(.185, .47), (.150, .52), (.105, .56)], [(.200, .60), (.235, .66), (.240, .72)], [(.262, .40), (.225, .45), (.215, .50)], [(.300, .55), (.345, .60), (.352, .67)], [(.335, .33), (.40, .36), (.445, .43)], [(.10, .36), (.075, .42), (.040, .46)], [(.385, .43), (.43, .50), (.44, .55)], [(.13, .27), (.09, .30), (.05, .31)]): b(q, .022, 0)
    r(0, .665, .013, .005)
    # plate: a thorned spray growing from the lower edge of a pauldron
    b, r, p = pen("plate")
    p([(0, .10), (.030, .34), (0, .90)]); b([(.02, .16), (.14, .24), (.22, .40), (.20, .60), (.11, .74)], .012, 0, .034); b([(.02, .12), (.20, .15), (.34, .27), (.40, .46), (.36, .62)], .012, 0, .032); b([(.05, .08), (.24, .075), (.40, .13), (.47, .25)], .012, 0, .026)
    for q in ([(.22, .40), (.16, .47), (.09, .50)], [(.21, .54), (.27, .63), (.27, .74)], [(.34, .27), (.29, .33), (.27, .38)], [(.40, .46), (.45, .53), (.45, .62)], [(.12, .22), (.09, .29), (.06, .33)]): b(q, .018, 0)
    for y in (.025, .055): p([(0, y), (.49, y), (.49, y + .010), (0, y + .010)])
    # bracer / greave: a long vertical spray with a pointed medallion
    for cell in ("bracer", "greave"):
        b, r, p = pen(cell)
        p([(0, .06), (.022, .14), (0, .94)]); r(0, .50, .085, .016); p([(0, .43), (.035, .50), (0, .57)])
        for y, s in ((.12, 1), (.30, .8), (.60, .9), (.76, .6)): b([(.02, y), (.14 * s, y + .035), (.27 * s, y + .10), (.30 * s, y + .19)], .012, 0, .034); b([(.17 * s, y + .05), (.15 * s, y + .10), (.09 * s, y + .13)], .016, 0)
        for x in (.44, .475): p([(x, .02), (x + .010, .02), (x + .010, .98), (x, .98)])
    # strip: embroidery for hems, tabards and cuffs: runs along v
    b, r, p = pen("strip")
    for x in (.40, .455): p([(x, 0), (x + .020, 0), (x + .020, 1), (x, 1)])
    for k in range(4):
        y = k / 4; p([(0, y + .01), (.045, y + .055), (0, y + .20)]); b([(.01, y + .03), (.14, y + .06), (.24, y + .13), (.20, y + .21), (.12, y + .235)], .014, 0, .040); b([(.20, y + .09), (.29, y + .10), (.33, y + .15)], .020, 0); r(.30, y + .215, .020, .008, True)
    # corner: an L of two lines with a thorn spray, for coat skirts. Corner at the lower right
    b, r, p = pen("corner", False)
    for o in (.035, .075): p([(-.5, o), (.5 - o, o), (.5 - o, o + .016), (-.5, o + .016)]); p([(.5 - o, o), (.5 - o, 1), (.484 - o, 1), (.484 - o, o)])
    b([(.38, .12), (.22, .20), (.10, .34), (.12, .50), (.22, .58)], .014, 0, .040); b([(.38, .12), (.33, .30), (.36, .48), (.31, .66), (.35, .82)], .014, 0, .038); b([(.38, .12), (.18, .13), (-.02, .17), (-.20, .15), (-.36, .19)], .014, 0, .036)
    for q in ([(.12, .30), (.04, .32), (-.03, .40)], [(.35, .40), (.27, .43), (.22, .40)], [(-.02, .17), (-.07, .24), (-.05, .31)], [(.31, .66), (.24, .70), (.21, .78)]): b(q, .022, 0)
    # root (Vareth): a tree whose roots mirror its crown
    b, r, p = pen("root")
    b([(0, .10), (.01, .3), (0, .5), (.01, .7), (0, .93)], .02, .01, .05, False)
    for s, o in ((1, .50), (-1, .50)):
        for y, L in ((.02, 1.), (.12, .85), (.22, .62)): b([(.0, o + s * y), (.12 * L, o + s * (y + .06)), (.27 * L, o + s * (y + .11)), (.40 * L, o + s * (y + .22))], .030, 0, .026); b([(.20 * L, o + s * (y + .09)), (.22 * L, o + s * (y + .17)), (.17 * L, o + s * (y + .23))], .018, 0)
    r(0, .5, .44, .014)
    # star (Aetherion): a graduated ring and an eight-rayed star
    b, r, p = pen("star")
    for rr, k in ((.46, .010), (.40, .006), (.20, .010)): r(0, .5, rr, k)
    for sy in (1, -1):
        for a, L, k in ((0, .39, .040), (45, .30, .030), (90, .39, .040), (22.5, .19, .014), (67.5, .19, .014)):
            a_ = math.radians(a); e = np.array([math.sin(a_), sy * math.cos(a_)]); n = np.array([e[1], -e[0]]); c0 = np.array([0, .5]); p([c0 + n * k, c0 + e * L, c0 - n * k])
        for a in range(0, 91, 6): a_ = math.radians(a); e = np.array([math.sin(a_), sy * math.cos(a_)]); n = np.array([e[1], -e[0]]) * .003; c0 = np.array([0, .5]); p([c0 + e * .405 - n, c0 + e * .405 + n, c0 + e * .455 + n, c0 + e * .455 - n])
    # rune: a column of old Order letters
    b, r, p = pen("rune", False); rg = np.random.default_rng(3)
    for col in range(3):
        for k in range(7):
            x, y = -.32 + col * .32, .06 + k * .134; b([(x, y), (x, y + .05), (x, y + .10)], .022, .018, .022)
            for _ in range(rg.integers(1, 4)): s = rg.choice([-1, 1]); y0 = y + rg.uniform(.01, .08); b([(x, y0), (x + s * .04, y0 + .012), (x + s * .075, y0 + rg.uniform(-.02, .035))], .020, .006)
    # wave, crown, knot, sun: single marks for belts, clasps and shields
    b, r, p = pen("wave", False)
    for k in range(6): y = .08 + k * .16; b([(-.5 + i / 12, y + .035 * math.sin(i * math.pi / 2)) for i in range(13)], .028, .028, .030)
    b, r, p = pen("crown")
    p([(0, .22), (.36, .22), (.36, .30), (0, .30)]); p([(0, .34), (.05, .34), (0, .88)]); p([(.10, .34), (.19, .34), (.17, .66)]); p([(.26, .34), (.36, .34), (.42, .78)])
    b, r, p = pen("knot"); r(.17, .5, .26, .035); r(0, .5, .40, .02); p([(0, .1), (.03, .5), (0, .9)])
    b, r, p = pen("sun"); r(0, .5, .17, .03)
    for sy in (1, -1):
        for a in range(0, 91, 15): a_ = math.radians(a); e = np.array([math.sin(a_), sy * math.cos(a_)]); n = np.array([e[1], -e[0]]) * .032; c0 = np.array([0, .5]); p([c0 + e * .20 - n, c0 + e * (.46 if a % 30 == 0 else .36), c0 + e * .20 + n])
    return img


if __name__ == "__main__":
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 4096; draw(8192).resize((n, n), 1).save(sys.argv[1]); print("ornament", n)
