"""Vareth in weathered cut stone and heavy timber, after the user's five-panel sheet: ruined arcades, banner pylons,
jettied houses under slate, broken towers. Same cut-stone moves as Aetherion's city; every piece stands in the frame
(origin, size, openings) of the older piece it replaces, so colliders, doors and quests do not move. Front = +Y.

  blender -b --factory-startup --python tools/blender/build_vareth_city.py -- <job>[,<job>...]
Godot binds the ae_* slots to Vareth's own materials (vareth_art.gd CUT).
"""
import math
import os
import sys

import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_aetherion_city as cc
from build_aetherion_city import A3, F, Mesh, TAU, grow, ngon, rect

co = cc.co
co.OUT = os.path.join(HERE, "..", "..", "assets", "environment", "vareth", "city")
co.SRC = os.path.join(HERE, "..", "..", "assets", "blender_sources", "vareth_city")
co.COL.setdefault("ae_crag", ("#b8562a", .95, 0))
_save = co.save
co.save = lambda name, obs: _save(name.replace("ae_city_", "vc_"), obs)

L, V, W, S, C, G, N, P_, R = "ae_lime", "ae_dark", "ae_glass", "ae_lapis", "ae_cloth", "ae_gold", "ae_wood", "ae_paper", "ae_crag"


Mesh.lift = .42


def bars(s, f, uc, a, z0, z1, d):
    """Leaded lights over a lit opening."""
    for q in (-.36, .36): s.block(f, uc + a * q - .03, uc + a * q + .03, z0, z1 + a * .95, d, d + .09, G, 0)
    n = max(2, round((z1 + a - z0) / .55))
    for i in range(1, n): 
        z = z0 + (z1 + a - z0) * i / n; s.block(f, uc - a, uc + a, z - .025, z + .025, d, d + .06, G, 0)


class Fr:
    """Any flat frame: origin, u, up, n."""
    def __init__(s, o, u, up, l=1.0):
        s.o, s.u, s.up, s.l = A3(*o), A3(*u), A3(*up), l
        s.u = s.u / np.linalg.norm(s.u); s.up = s.up / np.linalg.norm(s.up)
        s.n = np.cross(s.u, s.up)

    def __call__(s, u, z, d=0.0):
        return s.o + s.u * u + s.up * z + s.n * d


def two(hw, T):
    return F((-hw, -T), (hw, -T)), F((hw, T), (-hw, T))


def crumble(s, f, u0, u1, z, h, T, m=L):
    """Broken courses left standing along the top of a wall."""
    u, k = u0, s.rs.uniform(.2, 1)
    while u < u1 - .15:
        w = min(s.rs.uniform(.55, 1.2), u1 - u)
        k = min(1, max(0, k + s.rs.uniform(-.45, .45)))
        n = int(k * h / .48)
        for i in range(n):
            j = s.rs.uniform(-.03, .03)
            b = u + w - .01 - (.2 * s.rs.random() if i == n - 1 else 0); z0 = z + i * .48
            s.block(f, u + .01, b, z0, z0 + .47, -T + j, j, m, .05)
            s.quad(m, [f(u + .01, z0, -T + j), f(b, z0, -T + j), f(b, z0 + .47, -T + j), f(u + .01, z0 + .47, -T + j)], -f.n)
        u += w


def quoins(s, P, z0, z1, k=1.0):
    for i in range(len(P)):
        f = F(P[i], P[(i + 1) % len(P)])
        n = int((z1 - z0) / (.55 * k))
        h = (z1 - z0) / n
        for q in range(n):
            a, b = (.75, .45) if q % 2 else (.45, .75)
            s.block(f, -.06, a * k, z0 + q * h + .01, z0 + q * h + h - .01, 0, .08, L, .04)
            s.block(f, f.l - b * k, f.l + .06, z0 + q * h + .01, z0 + q * h + h - .01, 0, .08, L, .04)


def beam(s, a, b, r=.12, m=N):
    a, b = A3(*a), A3(*b)
    d = b - a
    l = np.linalg.norm(d); d = d / l
    up = A3(0, 0, 1) if abs(d[2]) < .9 else A3(1, 0, 0)
    x = np.cross(d, up); x /= np.linalg.norm(x)
    y = np.cross(x, d)
    c = [x + y, y - x, -x - y, x - y]
    for i in range(4):
        q, w = c[i] * r, c[(i + 1) % 4] * r
        s.quad(m, [a + q, a + w, b + w, b + q], c[i] + c[(i + 1) % 4], (.45, .45, .45, .45))
    s.quad(m, [a + v * r for v in c], -d); s.quad(m, [b + v * r for v in c], d)


def frame(s, P, z, h, bay=1.35, every=2, glow=W):
    """A timber-framed storey: plaster panels, posts, rails, braces, and leaded casements."""
    for i in range(len(P)):
        f = F(P[i], P[(i + 1) % len(P)])
        n = max(2, round(f.l / bay)); w = f.l / n
        for j in range(n):
            a, b = w * j + .08, w * (j + 1) - .08
            for q in range(3): s.quad(P_, [f(a, z + h * q / 3), f(b, z + h * q / 3), f(b, z + h * (q + 1) / 3), f(a, z + h * (q + 1) / 3)], f.n)
        for a, b in ((0, .24), (h - .24, h)):
            s.block(f, -.1, f.l + .1, z + a, z + b, 0, .13, N, .03)
        for j in range(n + 1):
            u = min(max(w * j, .1), f.l - .1)
            s.block(f, u - .1, u + .1, z + .2, z + h - .2, 0, .11, N, .025)
        for j in range(n):
            a, b = w * j + .1, w * (j + 1) - .1
            if (j + i) % every == every - 1 and w > .9:
                z0, z1 = z + h * .34, z + h * .8
                s.quad(glow, [f(a + .06, z0, .02), f(b - .06, z0, .02), f(b - .06, z1, .02), f(a + .06, z1, .02)], f.n)
                for q in (a, b - .08): s.block(f, q, q + .08, z0 - .08, z1 + .08, 0, .1, N, 0)
                for q in (z0 - .1, z1): s.block(f, a, b, q, q + .1, 0, .16, N, .02)
                for q in (1 / 3, 2 / 3): s.block(f, a + (b - a) * q - .02, a + (b - a) * q + .02, z0, z1, .02, .06, N, 0)
                for q in (.33, .66): s.block(f, a, b, z0 + (z1 - z0) * q - .02, z0 + (z1 - z0) * q + .02, .02, .06, N, 0)
            else:
                s.block(f, a, b, z + h * .5 - .07, z + h * .5 + .07, 0, .09, N, .02)
                g = (a, b) if j % 2 else (b, a)
                beam(s, f(g[0], z + .24, .03), f(g[1], z + h * .47, .03), .07)


def slope(s, f, l, sl, th=.09):
    """Slates on one pitch: uneven, overlapping courses, a few gone."""
    n = max(3, int(sl / .42)); c = sl / n
    s.quad(N, [f(0, 0, -.06), f(l, 0, -.06), f(l, sl, -.06), f(0, sl, -.06)], -f.n)
    s.quad(S, [f(0, 0, .01), f(l, 0, .01), f(l, sl, .01), f(0, sl, .01)], f.n, (0,) * 4)
    for i in range(n):
        u = -.04
        while u < l:
            w = min(s.rs.uniform(.3, .62), l + .04 - u)
            if s.rs.random() > .03:
                d = th + s.rs.uniform(-.02, .035)
                z0, z1 = i * c - s.rs.uniform(0, .07), (i + 1) * c + .03
                p = [f(u + .012, z0, d), f(u + w - .012, z0, d), f(u + w - .012, z1, .03), f(u + .012, z1, .03)]
                g = s.rs.uniform(.05, .3)
                s.quad(S, p, f.n, (g + .3, g + .3, g, g), False)
                s.quad(S, [f(u + .012, z0, -.02), f(u + w - .012, z0, -.02), p[1], p[0]], -f.up, div=False)
                for e, q, r_ in ((u + .012, p[0], p[3]), (u + w - .012, p[1], p[2])):
                    s.quad(S, [f(e, z0, 0), q, r_, f(e, z1, 0)], f.u * (1 if e > u + .1 else -1), div=False)
            u += w


def gable(s, hx, hy, z, rise, axis="x", over=.55, c=(0, 0), wall=True, fill=P_):
    """Pitched roof over a rectangle; ridge along `axis`; timbered gable ends."""
    e, a = (A3(1, 0, 0), A3(0, 1, 0)) if axis == "x" else (A3(0, 1, 0), A3(-1, 0, 0))
    hl, hw = (hx, hy) if axis == "x" else (hy, hx)
    o = A3(c[0], c[1], z)
    k = rise / hw
    top = o + A3(0, 0, rise)
    H = hl + over
    for g in (-1, 1):
        ft = o + a * g * (hw + over) - A3(0, 0, k * over)
        up = top - (o + a * g * hw)
        u = e * -g if axis == "x" else e * -g
        f = Fr(ft - u * H, u, up)
        if f.n[2] < 0:
            f = Fr(ft + u * H, -u, up)
        slope(s, f, 2 * H, np.linalg.norm(top - ft))
        for q in (0, 2 * H):                                     # barge boards
            beam(s, f(q, -.05, .02), f(q, np.linalg.norm(top - ft), .02), .11)
        for q in np.arange(.4, 2 * H, .8):                       # rafter feet
            beam(s, f(q, 0, -.12), f(q, .7, -.12), .06)
    for g in (-1, 1):
        if not wall: break
        b0, b1 = o + e * g * hl - a * hw, o + e * g * hl + a * hw
        t = top + e * g * hl
        n = e * g
        m = (b0 + b1) / 2
        for p, q in ((b0, m), (m, b1)):
            x = t if False else None
            s.quad(fill, [p, q, (q + t) / 2 if q is not m else (m + t) / 2, (p + t) / 2 if p is not m else (m + t) / 2], n)
        s.quad(fill, [(b0 + t) / 2, (m + t) / 2, t, t], n, div=False); s.quad(fill, [(m + t) / 2, (b1 + t) / 2, t, t], n, div=False)
        beam(s, b0 + n * .06, b1 + n * .06, .13); beam(s, m + n * .06, t + n * .06, .1)
        for q in (.5,):
            for w in (b0, b1):
                beam(s, (w + m) / 2 + n * .06, (m + t) / 2 + n * .06, .08)
        z0, z1 = z + rise * .28, z + rise * .55
        if rise > 2.2:
            r = hw * .16
            for q in (-1, 1):
                p = m + a * q * (r + .12)
                s.quad(W, [A3(*(p - a * r)[:2], z0) + n * .04, A3(*(p + a * r)[:2], z0) + n * .04, A3(*(p + a * r)[:2], z1) + n * .04, A3(*(p - a * r)[:2], z1) + n * .04], n)
                for w in (-r, r): beam(s, A3(*(p + a * w)[:2], z0) + n * .07, A3(*(p + a * w)[:2], z1) + n * .07, .05)
                for w in (z0, z1): beam(s, A3(*(p - a * r)[:2], w) + n * .07, A3(*(p + a * r)[:2], w) + n * .07, .06)
    beam(s, top - e * (H + .05) + A3(0, 0, .1), top + e * (H + .05) + A3(0, 0, .1), .13, S)
    for g in (-1, 1):                                            # carved ridge ends
        q = top + e * g * H
        beam(s, q, q + e * g * .35 + A3(0, 0, .75), .09); beam(s, q + e * g * .35 + A3(0, 0, .75), q + e * g * .15 + A3(0, 0, 1.1), .05)


def chimney(s, x, y, z0, z1, r=.5):
    Q = rect(r, r, (x, y))
    for i in range(4):
        f = F(Q[i], Q[(i + 1) % 4])
        n = int((z1 - z0) / .5)
        for q in range(n):
            j = .02 * (q % 2)
            s.block(f, 0, f.l, z0 + q * (z1 - z0) / n, z0 + (q + 1) * (z1 - z0) / n - .01, 0, .03 + j, L, .03)
    s.mould(Q, z1, [(.03, 0), (.16, .1), (.16, .28), (0, .34)])
    for q in rect(r * .4, r * .4, (x, y))[:2]:
        s.turn((q[0], y, z1 + .3), [(0, .2), (.45, .15), (.45, .1)], 8)


def ground(s, P, z, h, door=1.05, seed=0, front=2, wide=False):
    """Stone ground floor: battered foot, quoins, arched door, deep small windows."""
    s.mould(P, -1.9, [(.34, 0), (.3, 2.0), (.14, 2.25), (.0, 2.35)], cap=False)
    t = z + h
    for i in range(len(P)):
        f = F(P[i], P[(i + 1) % len(P)])
        if i == front:
            if wide:
                n = max(2, round(f.l / 2.9)); w = f.l / n
                for j in range(n):
                    dr = j == n // 2
                    s.pierced(f, w * j, w * j + w, z, t, w * (j + .5), w * .34, z if dr else z + .75, t - w * .38 - .55, .9, N if dr else W, .24, .13)
                    if not dr: bars(s, f, w * (j + .5), w * .34, z + .75, t - w * .38 - .55, -.9)
                    if j: s.block(f, w * j - .28, w * j + .28, z, t - .3, 0, .3, L, .06)
            else:
                m = f.l / 2
                s.pierced(f, m - 1.6, m + 1.6, z, t, m, door, z, z + 1.7, .7, N, .3, .17)
                for q0, q1 in ((0, m - 1.6), (m + 1.6, f.l)):
                    if q1 - q0 > 1.2: s.pierced(f, q0, q1, z, t, (q0 + q1) / 2, .42, z + 1.1, z + 1.9, .45, W, .2, .1); bars(s, f, (q0 + q1) / 2, .42, z + 1.1, z + 1.9, -.45)
                    else: s.quad(L, [f(q0, z), f(q1, z), f(q1, t), f(q0, t)], f.n)
        else:
            n = max(1, round(f.l / 2.7)); w = f.l / n
            for j in range(n):
                if (j + i) % 3 == 2:
                    s.quad(L, [f(w * j, z), f(w * j + w, z), f(w * j + w, t), f(w * j, t)], f.n); continue
                s.pierced(f, w * j, w * j + w, z, t, w * (j + .5), .4, z + 1.2, z + 1.95, .45, W, .2, .1); bars(s, f, w * (j + .5), .4, z + 1.2, z + 1.95, -.45)
                s.block(f, w * (j + .5) - .62, w * (j + .5) + .62, z + 1.0, z + 1.2, 0, .18, L, .04)
    quoins(s, P, z, t - .05)
    s.mould(P, t - .32, [(0, 0), (.1, .08), (.16, .16), (.16, .3), (.02, .34)])


def house(name, w, d, gh, floors, rise, axis="x", wide=False, chim=((.3, -.2),), dorm=0, bal=False, stair=False, seed=1, jet=.42, stone2=False):
    """Stone below, jettied timber above, slates over: Hearthward's own way of building."""
    s = Mesh(seed, True, 1.5)
    P = rect(w / 2 - jet, d / 2 - jet)
    ground(s, P, .25, gh - .25, wide=wide)
    z = gh
    for i in range(floors):
        Q = grow(P, jet if i == 0 else jet + .02)
        h = 2.65
        for k in range(4):                                      # joists and brackets under the jetty
            f = F(P[k], P[(k + 1) % 4])
            for u in np.arange(.3, f.l, .75):
                s.block(f, u - .1, u + .1, z - .02, z + .2, -.1, jet + .12, N, .02)
                if i == 0 and int(u / .75) % 3 == 0: beam(s, f(u, z - .75, .05), f(u, z - .02, jet - .02), .08)
        s.quad(N, [A3(*q, z + .1) for q in Q], A3(0, 0, -1))
        frame(s, Q, z + .2, h)
        z += .2 + h
    Q = grow(P, jet)
    hx, hy = Q[2][0], Q[2][1]
    gable(s, hx, hy, z, rise, axis)
    for i in range(dorm):                                       # dormers on the street pitch
        x = (i - (dorm - 1) / 2) * hx * 1.05
        y0 = hy * .52; dz = z + rise * (1 - y0 / hy) - .15
        D_ = rect(.75, .7, (x, y0 + .2))
        frame(s, D_, dz - .3, 1.35, .7, 2)
        gable(s, .75, .75, dz + 1.05, .8, "y", .28, (x, y0 + .2))
    for x, y in chim:
        chimney(s, x * w, y * d, z - .4, z + rise + 1.1)
    if bal and floors:
        f = F(Q[2], Q[3]); m = f.l / 2; b = gh + .2
        for u in (m - 1.7, m, m + 1.7): beam(s, f(u, b - 1.0, -jet), f(u, b, 1.2), .1)
        s.block(f, m - 2.2, m + 2.2, b - .02, b + .12, 0, 1.45, N, .02)
        for u in np.arange(m - 2.15, m + 2.2, .43): beam(s, f(u, b + .1, 1.38), f(u, b + 1.0, 1.38), .035)
        beam(s, f(m - 2.2, b + 1.05, 1.38), f(m + 2.2, b + 1.05, 1.38), .07)
        for u in (m - 2.15, m + 2.15): beam(s, f(u, b + 1.05, 0), f(u, b + 1.05, 1.38), .06)
    for u in (-1, 1):                                           # lamps by the door
        q = (u * 1.55, d / 2 - jet + .42, 2.2)
        beam(s, (q[0], q[1] - .4, q[2] + .5), (q[0], q[1], q[2] + .5), .04, G)
        s.turn(q, [(0, .02), (.05, .13), (.36, .15), (.42, .2), (.55, .02)], 6, W)
    s.ivy(P, gh - .3, 3, .5, 1.3); s.ivy(Q, z - .3, 2, .45, 1.2)
    s.save("vc_" + name)


def tower(name, hw, shaft, hood, rise, seed=5, arch=False, ban=False):
    """Hearthward's watch: battered stone shaft, timber fighting-deck, steep slate cap."""
    s = Mesh(seed, True, 1.6)
    P = rect(hw, hw)
    s.mould(P, -1.6, [(.55, 0), (.5, 1.8), (.2, 2.6), (.0, 2.8)], cap=False)
    z = 1.0; n = max(1, round(shaft / 4.6)); h = (shaft - 1) / n
    for i in range(n):
        s.storey(P, z, h, 99, .42 + .05 * i, 1.7, W if i else V, .5, 0, .4, dent=False)
        z += h
    quoins(s, P, 1.0, shaft - .4, 1.15)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in np.linspace(.35, f.l - .35, 4):
            beam(s, f(u, shaft - 1.1, .05), f(u, shaft + .1, .75), .11)
    Q = grow(P, .75)
    s.quad(N, [A3(*q, shaft + .08) for q in Q], A3(0, 0, -1))
    frame(s, Q, shaft + .1, hood, 1.2, 2)
    q = Q[2][0]
    t = shaft + .1 + hood
    for g in range(4):                                          # four-sided cap, swept at the eaves
        a = TAU * g / 4
        out, al = A3(math.cos(a), math.sin(a), 0), A3(-math.sin(a), math.cos(a), 0)
        E, B_, T_ = q + .7, q * .62, .12
        pts = [(E, t - .35), (B_, t + rise * .3), (T_, t + rise)]
        for (r0, z0), (r1, z1) in zip(pts, pts[1:]):
            m = max(2, int(math.hypot(r0 - r1, z1 - z0) / .42))
            for k in range(m):
                x0, x1 = k / m, (k + 1) / m
                ra, rb = r0 + (r1 - r0) * x0, r0 + (r1 - r0) * x1
                za, zb = z0 + (z1 - z0) * x0 - .05, z0 + (z1 - z0) * x1
                w = max(1, int(2 * ra / .55))
                for j in range(w):
                    p = [out * (ra + .07) + al * (-ra + 2 * ra * j / w) + A3(0, 0, za), out * (ra + .07) + al * (-ra + 2 * ra * (j + 1) / w) + A3(0, 0, za),
                         out * rb + al * (-rb + 2 * rb * (j + 1) / w) + A3(0, 0, zb), out * rb + al * (-rb + 2 * rb * j / w) + A3(0, 0, zb)]
                    c = s.rs.uniform(.05, .3)
                    s.quad(S, p, out + A3(0, 0, .5), (c + .3, c + .3, c, c), False)
                    s.quad(S, [p[0] - out * .1, p[1] - out * .1, p[1], p[0]], A3(0, 0, -1), div=False)
        s.quad(N, [out * E + al * -E + A3(0, 0, t - .4), out * E + al * E + A3(0, 0, t - .4), out * (q - .1) + al * q + A3(0, 0, t - .05), out * (q - .1) - al * q + A3(0, 0, t - .05)], A3(0, 0, -1))
    beam(s, (0, 0, t + rise - .2), (0, 0, t + rise + 1.3), .07, G)
    s.turn((0, 0, t + rise + .5), [(0, .02), (.15, .16), (.3, .02)], 8, G)
    s.ivy(P, shaft * .6, 3, .7, 2.0)
    s.save("vc_" + name)


def arcade(name, W_, H, T, a, sp, gal, seed, broken=0, base=-1.0, post=.62, proud=.45):
    """A bay of the drowned city's arcades: moulded arch in two orders, shafted piers, a gallery above; broken = height lost."""
    s = Mesh(seed, True, 3.6)
    top = gal[0] - .55
    g0, ga, gsp, gn = gal
    for fi, f in enumerate(two(W_ / 2, T)):
        m = W_ / 2
        s.pierced(f, 0, W_, base, top, m, a, base, sp, T, None, .42, .2, rise=a * 1.18, n=16)
        for i, (o, pr) in enumerate(((a + .5, .34),)):
            O, I = s.arc(m, o + .38, base, sp, (o + .38) * 1.18, 16), s.arc(m, o, base, sp, o * 1.18, 16)
            for q in range(len(O) - 1):
                s.quad(L, [f(*I[q], pr), f(*I[q + 1], pr), f(*O[q + 1], pr), f(*O[q], pr)], f.n, (.45,) * 4, False)
                c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(m, sp)
                s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], pr), f(*O[q], pr)], c, div=False)
                s.quad(L, [f(*I[q], 0), f(*I[q + 1], 0), f(*I[q + 1], pr), f(*I[q], pr)], -c, div=False)
        for u0, u1 in ((0, post), (W_ - post, W_)):                 # half-piers meet the next bay's
            z = base; q = 0
            while z < top - .1:
                h = min(.62 + .1 * (q % 2), top - z); j = s.rs.uniform(-.03, .03)
                s.block(f, u0, u1, z + .01, z + h - .01, 0, proud + j, L, .06)
                z += h; q += 1
            s.block(f, u0 - (.14 if u0 else 0), u1 + (.14 if u1 < W_ else 0), base, .7, 0, proud + .22, L, .08)
            s.block(f, u0 - (.12 if u0 else 0), u1 + (.12 if u1 < W_ else 0), sp - .15, sp + .22, 0, proud + .18, L, .07)
        s.block(f, 0, W_, top, top + .22, -T, .3, L, .06); s.block(f, 0, W_, top + .22, top + .5, -T, .5, L, .08)
        z0 = top + .5
        if broken:
            half = W_ * .42
            w = W_ / gn
            if fi == 0: crumble(s, f, 0, W_, z0, broken, 2 * T)
            continue
        w = W_ / gn
        for j in range(gn):
            s.pierced(f, w * j, w * j + w, z0, H - .7, w * (j + .5), ga, z0 + .35, gsp, T, None, .16, .1, n=8)
            s.block(f, max(w * j - .16, 0), w * j + .16, z0, H - .7, 0, .2, L, .04)
        s.block(f, W_ - .16, W_, z0, H - .7, 0, .2, L, .04)
        s.block(f, 0, W_, H - .7, H - .42, -T, .26, L, .05); s.block(f, 0, W_, H - .42, H - .1, -T, .48, L, .07)
        for i in range(int(W_ / .7)):
            s.block(f, .7 * i + .2, .7 * i + .48, H - .98, H - .7, 0, .3, L, .02)
        if fi == 0: crumble(s, f, .1, W_ * .55, H - .1, 1.0, 1.4 * T)
    if broken:                                                      # ends of the wall show
        pass
    for e in (-1, 1):
        x = e * W_ / 2
        s.quad(L, [A3(x, -T, base), A3(x, T, base), A3(x, T, (z0 if broken else H - .1)), A3(x, -T, (z0 if broken else H - .1))], A3(e, 0, 0))
    Q = rect(W_ / 2 - .3, T + .3)
    for q in (0, 2):
        f = F(Q[q], Q[(q + 1) % 4])
        for _ in range(3):
            u = s.rs.uniform(.1, .9) * f.l
            for k in range(4): s.leaf.append((f(u + s.rs.uniform(-.4, .4), top + .4 - .75 * k, .25), .75 - .1 * k))
    s.save("vc_" + name)


def aqueduct():
    """12 m bay, channel floor 16.68 over the origin, parapets to 17.65, piers to -6."""
    s = Mesh(12, True, 4.0)
    T = 1.95
    for f in two(6, T):
        s.pierced(f, 0, 12, -6, 14.2, 6, 4.35, -6, 7.6, T, None, .6, .28, rise=5.1, n=18)
        O, I = s.arc(6, 5.35, -6, 7.6, 6.1, 18), s.arc(6, 4.98, -6, 7.6, 5.73, 18)
        for q in range(1, len(O) - 2):
            s.quad(L, [f(*I[q], .42), f(*I[q + 1], .42), f(*O[q + 1], .36), f(*O[q], .36)], f.n, (.45,) * 4, False)
            c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(6, 7.6)
            s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], .36), f(*O[q], .36)], c, div=False)
            s.quad(L, [f(*I[q], 0), f(*I[q + 1], 0), f(*I[q + 1], .42), f(*I[q], .42)], -c, div=False)
        for u0, u1 in ((0, .95), (11.05, 12)):
            z, q = -6.0, 0
            while z < 14.0:
                h = min(.8, 14.2 - z); d = 1.05 if z < 3 else (.75 if z < 7 else .5)
                s.block(f, u0, u1, z + .01, z + h - .01, 0, d + s.rs.uniform(-.035, .035), L, .07); z += h
            for z, d in ((3.0, 1.2), (7.3, .95)):
                s.block(f, u0 - (.16 if u0 else 0), u1 + (.16 if u1 < 12 else 0), z - .2, z + .22, 0, d, L, .08)
        s.block(f, 0, 12, 14.2, 14.45, 0, .35, L, .06); s.block(f, 0, 12, 14.45, 14.75, 0, .6, L, .09)
        for j in range(6):
            s.pierced(f, 2 * j, 2 * j + 2, 14.75, 16.2, 2 * j + 1, .55, 14.95, 15.35, .5, V, .14, .08, n=8)
            s.block(f, max(2 * j - .18, 0), 2 * j + .18, 14.75, 16.2, 0, .2, L, .04)
        s.block(f, 0, 12, 16.2, 16.6, -.4, .4, L, .08)
        u = 0.0
        while u < 11.95:                                             # parapet stones, worn uneven
            w = min(s.rs.uniform(.9, 1.6), 12 - u)
            if 12 - u - w < .4: w = 12 - u
            s.block(f, u + .01, u + w - .01, 16.6, 17.62 - s.rs.uniform(0, .16), -.5, .18, L, .06); u += w
    s.quad(L, [A3(-6, -1.6, 16.66), A3(6, -1.6, 16.66), A3(6, 1.6, 16.66), A3(-6, 1.6, 16.66)], A3(0, 0, 1))
    P = rect(6, T + .3)
    for q in (0, 2):
        f = F(P[q], P[(q + 1) % 4])
        for u in (s.rs.uniform(.6, 2), s.rs.uniform(4, 8), s.rs.uniform(9.5, 11.5)):
            for k in range(s.rs.randint(3, 7)): s.leaf.append((f(u + s.rs.uniform(-.5, .5), 17.2 - .85 * k, .3), .95 - .08 * k))
    s.save("vc_aqueduct")


def terrace(name, rail):
    s = Mesh(16, True, 3.6)
    f = F((4, 2.3), (-4, 2.3))
    w = 8 / 3
    for j in range(3):
        s.pierced(f, w * j, w * j + w, -1, 3.7, w * (j + .5), .92, -1, 2.0, 1.3, V, .24, .14)
        s.block(f, max(w * j - .3, 0), w * j + .3, -1, 3.7, 0, .3, L, .06)
    s.block(f, 7.7, 8, -1, 3.7, 0, .3, L, .06)
    s.block(f, 0, 8, 3.7, 4.05, 0, .3, L, .06); s.block(f, 0, 8, 4.05, 4.48, 0, .46, L, .09)
    for i in range(5):
        y = -2.4 + .94 * i; x = -4.0
        while x < 3.95:
            l = min(s.rs.uniform(.9, 1.7), 4 - x)
            if 4 - x - l < .4: l = 4 - x
            s.cube((x + l / 2, y + .47, 4.2 - s.rs.uniform(0, .03)), (l / 2 - .012, .458, .3), L, .03); x += l
    if rail: s.balustrade([f(0, 0, .3)[:2], f(8, 0, .3)[:2]], 4.48, 1.05, .18, (0,))
    s.ivy([f(0, 0)[:2], f(8, 0)[:2]], 4.2, 3, .6)
    s.save("vc_" + name)


def steps():
    """Flight 5.8 m wide, climbing 4.5 m toward -Y from y 7.5 to 0."""
    s = Mesh(17, True, 6)
    f = F((2.9, 0), (-2.9, 0)); n = 18; t = 7.5 / n; h = 4.5 / n
    for i in range(n):
        u, y = 0.0, 7.5 - i * t
        while u < 5.79:
            l = min(s.rs.uniform(1.1, 2.2), 5.8 - u)
            if 5.8 - u - l < .5: l = 5.8 - u
            z = (i + 1) * h - s.rs.uniform(0, .02)
            s.block(f, u + .008, u + l - .008, z - .1, z, y - t - .1, y + .05, L, .025)
            s.block(f, u, u + l, z - h - .06, z - .1, y - .4, y, L, 0); u += l
    for sg in (-1, 1):
        for k in range(6):                                            # kerb in raked blocks
            y1, y0 = 7.9 - k * 1.3, 7.9 - (k + 1) * 1.3
            top = lambda y: min(max((7.5 - y) * .6, 0), 4.5) + .75
            x0, x1 = sorted((sg * 2.88, sg * 3.6))
            c = [(x0, y0), (x1, y0), (x1, y1), (x0, y1)]
            s.quad(L, [A3(x0, y0, top(y0)), A3(x1, y0, top(y0)), A3(x1, y1 - .02, top(y1)), A3(x0, y1 - .02, top(y1))], A3(0, 0, 1), (.4,) * 4)
            for x, nx in ((x0, -1), (x1, 1)):
                s.quad(L, [A3(x, y0, -1), A3(x, y1 - .02, -1), A3(x, y1 - .02, top(y1)), A3(x, y0, top(y0))], A3(nx, 0, 0), (0, 0, .4, .4))
            if k == 0: s.quad(L, [A3(x0, y1, -1), A3(x1, y1, -1), A3(x1, y1, top(y1)), A3(x0, y1, top(y1))], A3(0, 1, 0))
        s.cube((sg * 3.24, 8.0, .7), (.5, .5, 1.7), L, .07); s.cube((sg * 3.24, 8.0, 2.5), (.62, .62, .14), L, .06)
        s.turn((sg * 3.24, 8.0, 2.62), [(0, .42), (.2, .3), (.75, .12), (.95, .02)], 4, flat=True, turn=.5, g=.4)
    s.ivy([(-3.6, 8), (-3.6, 0)], 2.2, 3, .5); s.save("vc_steps")


def bridge():
    """Arched road bridge, 16 m: the deck curve and width of the collider it stands on."""
    s = Mesh(18, True, 4)
    top = lambda x: 2.6 * max(math.cos(min(max(x / 8.0, -1), 1) * math.pi / 2), 0) ** 1.25
    und = lambda x: math.sqrt(max(3.4 ** 2 - x * x, 0)) - 1.7 if abs(x) < 3.4 else -2.6
    X = np.linspace(-8.2, 8.2, 29)
    for a, b in zip(X, X[1:]):
        for g in (-1, 1):
            y = g * 2.2
            s.quad(L, [A3(a, y, max(und(a), -2.6)), A3(b, y, max(und(b), -2.6)), A3(b, y, top(b)), A3(a, y, top(a))], A3(0, g, 0), (0, 0, .3, .3))
            u = A3(b - a, 0, top(b) - top(a)); l = np.linalg.norm(u); u /= l
            f = Fr(A3(a if g < 0 else b, y, top(a if g < 0 else b)), u * -g, np.cross(A3(0, g, 0), u * -g)) if False else None
            up = A3(-u[2], 0, u[0])
            fr = Fr(A3(a, y, top(a)), u, up) if g < 0 else Fr(A3(b, y, top(b)), -u, up)
            s.block(fr, .006, l - .006, -.28, .06, -.5, .2, L, .04)
            s.block(fr, .006, l - .006, .06, .92 - s.rs.uniform(0, .08), -.38, .04, L, .05)
            s.block(fr, -.01, l + .01, .9, 1.12, -.46, .12, L, .05)
        s.quad(L, [A3(a, -2, top(a) + .01), A3(b, -2, top(b) + .01), A3(b, 2, top(b) + .01), A3(a, 2, top(a) + .01)], A3(0, 0, 1))
    n = 17
    for i in range(n):
        a, b = math.pi * i / n, math.pi * (i + 1) / n
        pt = lambda t, r, y: A3(math.cos(t) * r, y, math.sin(t) * r - 1.7)
        s.quad(L, [pt(a, 3.4, -2.2), pt(b, 3.4, -2.2), pt(b, 3.4, 2.2), pt(a, 3.4, 2.2)], -pt((a + b) / 2, 1, 0) - A3(0, 0, 1.7))
        for g in (-1, 1):
            e = .008; r1 = 4.05 + .12 * (i % 2)
            s.quad(L, [pt(a + e, 3.38, g * 2.42), pt(b - e, 3.38, g * 2.42), pt(b - e, r1, g * 2.42), pt(a + e, r1, g * 2.42)], A3(0, g, 0), (.45,) * 4, False)
            s.quad(L, [pt(a + e, r1, g * 2.42), pt(b - e, r1, g * 2.42), pt(b - e, r1, g * 2.18), pt(a + e, r1, g * 2.18)], pt((a + b) / 2, 1, 0) + A3(0, 0, 1.7), div=False)
            s.quad(L, [pt(a + e, 3.38, g * 2.42), pt(b - e, 3.38, g * 2.42), pt(b - e, 3.38, g * 2.18), pt(a + e, 3.38, g * 2.18)], -pt((a + b) / 2, 1, 0) - A3(0, 0, 1.7), div=False)
    for x in (-8, -4, 0, 4, 8):
        for g in (-1, 1):
            s.cube((x, g * 2.02, top(x) + .6), (.36, .36, .9), L, .06); s.cube((x, g * 2.02, top(x) + 1.56), (.45, .45, .1), L, .04)
            s.turn((x, g * 2.02, top(x) + 1.66), [(0, .5), (.35, .06)], 4, flat=True, turn=.5, g=.4)
    for g in (-1, 1):
        for x in (-6.5, -2, 3, 6):
            for k in range(4): s.leaf.append((A3(x + s.rs.uniform(-.4, .4), g * 2.4, top(x) + .7 - .6 * k), .6 - .08 * k))
    s.save("vc_bridge")


def spire(name="spire", hw=4.4, H=(11, 10, 9), seed=20, fine=True, base=-6):
    """A tower of the old city, roofless: two walls stand a storey above the rest."""
    s = Mesh(seed, fine, 5 if fine else 9)
    P = rect(hw, hw)
    s.mould(P, base, [(1.0, 0), (.8, -base), (.3, -base + 1.4), (0, -base + 1.6)], cap=False)
    z = 1.0
    for i, h in enumerate(H):
        s.storey(P, z, h, hw if i else 99, .75, 2.4, V, .9, .5, .8, paired=False, dent=fine); z += h
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in (.45, f.l - .45): s.buttress(f, u, 0, z - H[-1] * .4, 1.0, 1.3, 0)
    Q = rect(hw - .3, hw - .3)
    for i in (0, 1):
        f = F(Q[i], Q[(i + 1) % 4]); b = F(Q[(i + 1) % 4], Q[i])
        h = 6.5 if i == 0 else 4.2; w = f.l / 2
        for j in range(2):
            if i == 1 and j == 1: crumble(s, f, w, f.l, z, 3.0, .8); continue
            s.pierced(f, w * j, w * j + w, z, z + h, w * (j + .5), 1.0, z + 1, z + h - 2.2, .4, None, .25, .14)
            g = Fr(f(w * j + w, 0, -.8), -f.u, (0, 0, 1))
            s.pierced(g, 0, w, z, z + h, w / 2, 1.0, z + 1, z + h - 2.2, .4, None, .2, .1)
        e = f.l if i == 0 else w
        crumble(s, f, 0, e, z + h, 2.6, .8)
        for u in (0, e): s.quad(L, [f(u, z, 0), f(u, z, -.8), f(u, z + h, -.8), f(u, z + h, 0)], f.u * (1 if u else -1))
    for i in (2, 3): crumble(s, F(Q[i], Q[(i + 1) % 4]), 0, 2 * hw - .6, z, 3.4, .8)
    s.ivy(P, H[0], 6, 1.4, 3); s.ivy(P, z, 7, 1.5, 3)
    s.save("vc_" + name, 12, 8)


def temple():
    """The Rootbound tower: hollow at the foot, a deep door on the front, stepped tiers, a bud of stone leaves."""
    s = Mesh(21, True, 3.6)
    T = [(6.1, -.6, 7.2, 4), (4.8, 7.2, 5.6, 3), (3.6, 12.8, 4.6, 2), (2.45, 17.4, 3.6, 1)]
    for i, (h, z, H, n) in enumerate(T):
        P = rect(h, h)
        if i == 0:
            f = F(P[2], P[3]); m = f.l / 2; t = z + H - .8
            s.pierced(f, m - 3.1, m + 3.1, z, t, m, 1.85, z, 3.4, 1.35, None, .5, .3, rise=2.0, n=16)
            for q in (.65, 1.25):
                O, I = s.arc(m, 1.85 + q + .4, z, 3.4, 2.0 + q + .4, 16), s.arc(m, 1.85 + q, z, 3.4, 2.0 + q, 16); pr = .25 + q * .45
                for k in range(len(O) - 1):
                    s.quad(L, [f(*I[k], pr), f(*I[k + 1], pr), f(*O[k + 1], pr), f(*O[k], pr)], f.n, (.45,) * 4, False)
                    c = f((O[k][0] + O[k + 1][0]) / 2, (O[k][1] + O[k + 1][1]) / 2) - f(m, 3.0)
                    s.quad(L, [f(*O[k], 0), f(*O[k + 1], 0), f(*O[k + 1], pr), f(*O[k], pr)], c, div=False)
                    s.quad(L, [f(*I[k], 0), f(*I[k + 1], 0), f(*I[k + 1], pr), f(*I[k], pr)], -c, div=False)
            for a, b in ((0, m - 3.1), (m + 3.1, f.l)):
                s.pierced(f, a, b, z, t, (a + b) / 2, .8, z + 1.5, 3.2, .8, V, .25, .14)
            s.storey(P, z, H, 3.05, .85, 2.0, V, .7, .5, .8, skip=(2,))
        else:
            s.storey(P, z, H, 2 * h / n, .7, 1.1, V, .7, .4, .75)
        for q in range(4):
            f = F(P[q], P[(q + 1) % 4])
            for u in (.4, f.l - .4): s.buttress(f, u, z, z + H - .6, .8, .8, 0)
        for q in grow(P, .2): s.pinnacle((q[0], q[1], z + H), 1.0 - .14 * i, False)
    k = len(s.V)
    s.turn((0, 0, 0), [(21.0, 1.5), (22, 2.1), (23.2, 1.7), (24.4, .8), (25.4, .06)], 14, L, flat=True, g=.3)
    for i in range(7):
        t = TAU * i / 7; e = A3(math.cos(t), math.sin(t), 0)
        for (r0, z0), (r1, z1) in zip([(1.5, 21), (2.5, 22.1), (2.2, 23.4)], [(2.5, 22.1), (2.2, 23.4), (2.9, 24.6)]): beam(s, e * r0 + A3(0, 0, z0), e * r1 + A3(0, 0, z1), .2, L)
    s.ivy(rect(6.1, 6.1), 6.4, 7, .9, 2.4); s.ivy(rect(4.8, 4.8), 12.6, 5, .8, 2)
    s.save("vc_temple")


def pillar():
    s = Mesh(22)
    s.cube((0, 0, .1), (1.05, 1.05, .6), L, .08); s.cube((0, 0, .85), (.9, .9, .15), L, .06)
    z = 1.0
    while z < 6.2:
        h = s.rs.uniform(.6, .85); s.cube((s.rs.uniform(-.02, .02), s.rs.uniform(-.02, .02), z + h / 2), (.68, .68, h / 2 - .008), L, .06); z += h
    s.cube((0, 0, z + .12), (.8, .8, .12), L, .05); s.cube((0, 0, z + .4), (.98, .98, .17), L, .06)
    s.cube((-.2, .1, z + .8), (.6, .55, .24), L, .07)
    s.ivy(rect(.7, .7), 6.2, 4, .5, 1.6); s.save("vc_column")


def banner(s, f, uc, w, z1, z0, d, m=C):
    """Heavy cloth on a pole, moving a little, torn at the hem."""
    beam(s, f(uc - w / 2 - .3, z1, d), f(uc + w / 2 + .3, z1, d), .07, G)
    nx, nz = 7, 12
    pt = lambda i, j: f(uc - w / 2 + w * i / nx, z1 - (z1 - z0) * j / nz + (.35 * ((i * 7) % 3 - 1) if j == nz else 0), d + .10 * math.sin(i * 1.7 + j * .5) * (j / nz) + .05)
    for i in range(nx):
        for j in range(nz):
            p = [pt(i, j), pt(i + 1, j), pt(i + 1, j + 1), pt(i, j + 1)]
            s.quad(m, p, f.n, div=False); s.quad(m, p, -f.n, div=False)
    z = z1 - (z1 - z0) * .36
    for a, b in (((0, 1.0), (0, -1.1)), ((0, .1), (-.55, .75)), ((0, .1), (.55, .75)), ((0, -.45), (-.6, .15)), ((0, -.45), (.6, .15)), ((0, 1.0), (-.25, .7)), ((0, 1.0), (.25, .7))):
        k = w * .52; beam(s, f(uc + a[0] * k, z + a[1] * k, d + .16), f(uc + b[0] * k, z + b[1] * k, d + .16), .045, G)
    for q in (-1, 1): beam(s, f(uc + q * w * .44, z1 - .1, d + .12), f(uc + q * w * .44, z0 + .8, d + .16), .025, G)


def pylon():
    """Square road-tower with the wardens' blue hanging: a pair flanks the way in."""
    s = Mesh(23, True, 1.8)
    P = rect(1.45, 1.45)
    s.mould(P, -2.2, [(.6, 0), (.55, 2.4), (.4, 2.9), (.12, 3.1), (0, 3.2)], cap=False)
    s.storey(P, .8, 6.6, 99, .5, 1.5, V, .4, .42, .6, dent=False); s.storey(P, 7.4, 6.4, 99, .5, 1.5, V, .4, .42, .8)
    for i in range(4): crumble(s, F(P[i], P[(i + 1) % 4]), 0, 2.9, 13.8, 2.3, .8)
    for i in (0, 2):
        f = F(P[i], P[(i + 1) % 4]); banner(s, f, 1.45, 1.75, 12.6, 5.2, .75)
        for u in (.5, 2.4): beam(s, f(u, 12.6, .1), f(u, 12.6, .8), .06, G)
    s.ivy(P, 7.2, 3, .6); s.ivy(P, 14, 4, .8, 2); s.save("vc_pylon")


def gate():
    """The old civic arch over the road: opening 5.6 m, one shoulder fallen."""
    s = Mesh(24, True, 3.6)
    for fi, f in enumerate(two(6.6, 1.25)):
        s.pierced(f, 0, 13.2, -1, 9.6, 6.6, 2.85, -1, 5.0, 1.25, None, .5, .28, rise=3.1, n=18)
        O, I = s.arc(6.6, 3.95, -1, 5, 4.2, 18), s.arc(6.6, 3.5, -1, 5, 3.75, 18)
        for q in range(len(O) - 1):
            s.quad(L, [f(*I[q], .42), f(*I[q + 1], .42), f(*O[q + 1], .42), f(*O[q], .42)], f.n, (.45,) * 4, False)
            c = f((O[q][0] + O[q + 1][0]) / 2, (O[q][1] + O[q + 1][1]) / 2) - f(6.6, 5)
            s.quad(L, [f(*O[q], 0), f(*O[q + 1], 0), f(*O[q + 1], .42), f(*O[q], .42)], c, div=False); s.quad(L, [f(*I[q], 0), f(*I[q + 1], 0), f(*I[q + 1], .42), f(*I[q], .42)], -c, div=False)
        for u in (.8, 12.4):
            s.buttress(f, u, -1, 9.4, 1.5, .9, 0)
        s.block(f, 0, 13.2, 9.6, 9.9, -1.25, .4, L, .07); s.block(f, 0, 13.2, 9.9, 10.3, -1.25, .62, L, .09)
        for j in range(3): s.block(f, 4.9 + 1.4 * j, 5.5 + 1.4 * j, 8.75, 9.4, 0, .2, L, .06)
        if fi == 0: crumble(s, f, .2, 13.0, 10.3, 2.6, 2.0)
    for e in (-1, 1): s.quad(L, [A3(e * 6.6, -1.25, -1), A3(e * 6.6, 1.25, -1), A3(e * 6.6, 1.25, 10.3), A3(e * 6.6, -1.25, 10.3)], A3(e, 0, 0))
    P = rect(6.2, 1.6); s.ivy(P, 10.2, 12, .8, 2.2); s.save("vc_gate")


def hgate():
    """Hearthward's gate: stone piers and a timber gallery between the two towers. The name board hangs on the front at 6.2 m."""
    s = Mesh(25, True, 1.6)
    for g in (-1, 1):
        P = rect(.85, 1.25, (g * 3.75, 0))
        s.mould(P, -1.2, [(.3, 0), (.26, 1.5), (.08, 1.75), (0, 1.8)], cap=False)
        for i in range(4):
            f = F(P[i], P[(i + 1) % 4]); s.quad(L, [f(0, .5), f(f.l, .5), f(f.l, 5.2), f(0, 5.2)], f.n)
        quoins(s, P, .6, 5.0, .9); s.cornice(P, 5.6, .6)
        beam(s, (g * 2.9, 0, 3.6), (g * 1.4, 0, 5.4), .16)
        for y in (-1, 1): beam(s, (g * 3.75, y * .8, 5.5), (g * 3.75, y * .8, 9.0), .15)
    for y in (-.05,): s.cube((0, y, 5.75), (4.7, .3, .3), N, .04); s.cube((0, y, 6.75), (4.7, .3, .14), N, .03)
    s.quad(N, [A3(-3, .22, 6.0), A3(3, .22, 6.0), A3(3, .22, 6.65), A3(-3, .22, 6.65)], A3(0, 1, 0)); s.quad(N, [A3(-3, -.3, 6.0), A3(3, -.3, 6.0), A3(3, -.3, 6.65), A3(-3, -.3, 6.65)], A3(0, -1, 0))
    s.cube((0, 0, 6.98), (4.7, 1.25, .1), N, .02)
    for y in (-1.15, 1.15):
        beam(s, (-4.6, y, 7.95), (4.6, y, 7.95), .07)
        for x in np.arange(-4.5, 4.6, .6): beam(s, (x, y, 7.0), (x, y, 7.95), .05)
    beam(s, (-4.6, -.8, 9.0), (4.6, -.8, 9.0), .13); beam(s, (-4.6, .8, 9.0), (4.6, .8, 9.0), .13)
    gable(s, 4.5, 1.1, 9.0, 1.7, "x", .55, wall=True)
    s.ivy(rect(4.6, 1.3), 5.3, 3, .5); s.save("vc_hgate")


def wallseg():
    """6 m of Hearthward's ring wall."""
    s = Mesh(26, True, 3.6)
    s.mould(rect(3.05, .42), -.9, [(.25, 0), (.22, 1.3), (0, 1.55)], cap=False)
    for f in two(3.05, .42):
        z, q = .55, 0
        while z < 2.7:
            u = -.5 * (q % 2) * s.rs.uniform(.6, 1)
            while u < 6.1:
                w = s.rs.uniform(.7, 1.5); a, b = max(u, 0), min(u + w, 6.1)
                if b - a > .1: s.block(f, a + .008, b - .008, z + .008, z + .53, -.42, s.rs.uniform(-.02, .05), L, .05)
                u += w
            z += .54; q += 1
    crumble(s, two(3.05, .42)[0], 0, 6.1, z, 1.1, .84)
    s.cube((3.05, 0, 1.5), (.55, .6, 2.3), L, .08); s.cube((3.05, 0, 3.95), (.68, .72, .16), L, .06)
    s.ivy(rect(3, .45), 2.7, 5, .5, 1.1); s.save("vc_wallseg")


def awning(s, f, w, d, z0, z1, n=9):
    """Striped cloth sagging between poles."""
    for i in range(n):
        m = R if i % 3 != 1 else P_
        for j in range(5):
            y = lambda q: -d / 2 + d * q / 5
            h = lambda q, k: z1 + (z0 - z1) * q / 5 - .16 * math.sin(math.pi * q / 5) - .05 * math.sin(math.pi * k / n * 3) ** 2
            p = [A3(-w / 2 + w * i / n, y(j), h(j, i)), A3(-w / 2 + w * (i + 1) / n, y(j), h(j, i + 1)), A3(-w / 2 + w * (i + 1) / n, y(j + 1), h(j + 1, i + 1)), A3(-w / 2 + w * i / n, y(j + 1), h(j + 1, i))]
            s.quad(m, p, A3(0, 0, 1), div=False); s.quad(m, p, A3(0, 0, -1), div=False)
        x0, x1 = -w / 2 + w * i / n, -w / 2 + w * (i + 1) / n
        for sg in (-1, 1): s.quad(m, [A3(x0, d / 2, h(5, i)), A3(x1, d / 2, h(5, i + 1)), A3((x0 + x1) / 2 + .08, d / 2, z0 - .42), A3((x0 + x1) / 2 - .08, d / 2, z0 - .42)], A3(0, sg, 0), div=False)


def stall():
    s = Mesh(27)
    for x in (-1.6, 1.6):
        beam(s, (x, 1.15, 0), (x, 1.15, 2.1), .07); beam(s, (x, -1.1, 0), (x, -1.1, 2.5), .08); beam(s, (x, -1.1, 2.42), (x, 1.2, 2.05), .06)
    awning(s, None, 3.7, 2.9, 2.1, 2.55)
    s.cube((0, .55, .85), (1.5, .45, .06), N, .02); s.cube((0, .9, .45), (1.45, .04, .4), N, .01); s.cube((0, -1.0, 1.4), (1.5, .2, .04), N, .01); s.cube((0, -1.0, 2.0), (1.5, .2, .04), N, .01)
    for i in range(9):
        x = -1.25 + i * .31; r = s.rs.uniform(.09, .15); m = s.rs.choice((R, P_, G, L))
        s.turn((x, .5 + s.rs.uniform(-.15, .15), .91), [(0, r), (r * 1.4, r * 1.2), (r * 2.2, r * .5), (r * 2.4, r * .6)], 8, m)
        s.turn((x, -1.0, 1.44 if i % 2 else 2.04), [(0, r), (r * 1.6, r * 1.1), (r * 2.5, r * .4)], 8, m)
    for x in (-1.1, 0, 1.1): beam(s, (x, 1.1, 2.1), (x, 1.1, 1.9), .02, G); s.turn((x, 1.1, 1.6), [(0, .02), (.04, .1), (.26, .11), (.32, .02)], 6, W)
    s.save("vc_stall")


def canopy():
    """The round amber awning over the common fire, open at its crown for the smoke."""
    s = Mesh(28); n = 24
    for i in range(8):
        t = TAU * (i + .5) / 8; beam(s, (math.cos(t) * 3.1, math.sin(t) * 3.1, -.3), (math.cos(t) * 3.0, math.sin(t) * 3.0, 3.0), .08)
    pr = [(3.7, 2.75), (2.9, 3.15), (2.0, 3.65), (1.2, 4.3), (.7, 4.9)]
    for i in range(n):
        a, b = TAU * i / n, TAU * (i + 1) / n; m = R if i % 6 not in (2,) else P_
        q = lambda t, r, z: A3(math.cos(t) * r, math.sin(t) * r, z)
        for (r0, z0), (r1, z1) in zip(pr, pr[1:]):
            p = [q(a, r0, z0), q(b, r0, z0), q(b, r1, z1), q(a, r1, z1)]
            s.quad(m, p, q((a + b) / 2, 1, 1), div=False); s.quad(m, p, -q((a + b) / 2, 1, 1), div=False)
        c = (a + b) / 2; p = [q(a, 3.7, 2.75), q(b, 3.7, 2.75), q(c + .03, 3.72, 2.35), q(c - .03, 3.72, 2.35)]
        s.quad(m, p, q(c, 1, 0), div=False); s.quad(m, p, -q(c, 1, 0), div=False)
        s.turn(q(a, .7, 4.9), [(-.05, .05), (.05, .05)], 4, G)
    for i in range(8):
        t = TAU * (i + .5) / 8
        for (r0, z0), (r1, z1) in zip(pr, pr[1:]): beam(s, (math.cos(t) * r0, math.sin(t) * r0, z0 - .06), (math.cos(t) * r1, math.sin(t) * r1, z1 - .06), .05)
        s.turn((math.cos(t) * 3.3, math.sin(t) * 3.3, 2.3), [(0, .02), (.05, .12), (.3, .13), (.36, .02)], 6, W)
    s.save("vc_canopy")


def face():
    """4 x 3 m of coursed facing with a moulded head, for plain walls."""
    s = Mesh(29, True, 9)
    f = F((2, 0), (-2, 0)); z, q = 0.0, 0
    while z < 2.55:
        u = -.45 * (q % 2)
        while u < 3.98:
            w = s.rs.choice((.8, 1.0, 1.2, 1.35)); a, b = max(u, 0), min(u + w, 4)
            if b - a > .08: s.block(f, a + .01, b - .01, z + .01, z + .5, -.05, s.rs.uniform(.04, .1), L, .045 if q % 2 else 0)
            u += w
        z += .51; q += 1
    s.block(f, 0, 4, 2.55, 2.72, -.05, .16, L, 0); s.block(f, 0, 4, 2.72, 2.99, -.05, .24, L, .06)
    s.save("vc_wall_face", 8, 1)


def roots(name, span, rise, seed, r0=1.1):
    """Great roots bent over the way in an interlaced arch."""
    s = Mesh(seed, True, 9)
    for k in range(9):
        y0 = s.rs.uniform(-2.2, 2.2); ph = s.rs.uniform(0, TAU); r = r0 * (1 if k < 3 else s.rs.uniform(.22, .55)); sp = span + s.rs.uniform(-1.4, 1.8); rs_ = rise + s.rs.uniform(-1.2, 1.4)
        end = math.pi if k % 3 else math.pi * s.rs.uniform(.62, .8)
        t0 = 0 if k % 2 else math.pi - end
        n = 26; prev = None
        for i in range(n + 1):
            t = t0 + end * i / n
            c = A3(math.cos(t) * sp, y0 + 1.1 * math.sin(t * 2.3 + ph), math.sin(t) ** .85 * rs_ - 1.4 if 0 < t < math.pi else -1.4)
            c = c + A3(.3 * math.sin(t * 7 + ph), .3 * math.cos(t * 6 + ph), .25 * math.sin(t * 9 + ph))
            tp = r * (1.5 - .8 * math.sin(t)) * (1 - .8 * max(0, (i / n - .7) / .3) * (end < 3))
            e = A3(math.cos(t), 0, math.sin(t)); m = 9
            ring = [c + (e * math.cos(TAU * j / m) + A3(0, 1, 0) * math.sin(TAU * j / m)) * tp * (1 + .2 * math.sin(j * 2.9 + t * 3 + ph)) for j in range(m)]
            base = len(s.V); s.V += ring; s.C += [.25] * m
            if prev is not None:
                for j in range(m):
                    q = (prev + j, prev + (j + 1) % m, base + (j + 1) % m, base + j)
                    w = np.cross(s.V[q[2]] - s.V[q[0]], s.V[q[3]] - s.V[q[1]]) @ (s.V[q[0]] - c)
                    s.Q.append(q if w > 0 else q[::-1]); s.M.append(N); s.Sm.append(True)
            prev = base
        for i in range(3): s.leaf.append((A3(math.cos(.5 + i) * sp, y0, math.sin(.5 + i) * rs_ - 1.2), .8))
    s.save("vc_" + name, 10, 4)


def chain():
    """A great road chain, 20 m between its rings, sagging 3.2 m."""
    s = Mesh(34); n = 46
    y = lambda t: -3.2 * (1 - (2 * t - 1) ** 2)
    for i in range(n):
        a, b = A3(-10 + 20 * i / n, 0, y(i / n)), A3(-10 + 20 * (i + 1) / n, 0, y((i + 1) / n))
        d = (b - a) / np.linalg.norm(b - a); w = A3(0, 1, 0) if i % 2 else np.cross(d, A3(0, 1, 0)); a, b = a - d * .09, b + d * .09
        for g in (-1, 1): beam(s, a + w * g * .13, b + w * g * .13, .045, G)
        for q in (a, b): beam(s, q - w * .16, q + w * .16, .045, G)
    s.save("vc_chain")


def junction():
    """The aqueduct's north stair tower: deck at 17 m, an open slate-roofed housing over the diverter."""
    s = Mesh(35, True, 2.2)
    P = rect(3.1, 3.1)
    s.mould(P, -3, [(.9, 0), (.8, 4), (.3, 5.2), (0, 5.4)], cap=False)
    s.storey(P, 2.2, 7.4, 99, .7, 1.8, V, .7, .5, .8); s.storey(P, 9.6, 7.3, 99, .7, 1.8, V, .7, .5, .9)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in (.4, f.l - .4): s.buttress(f, u, -1, 15.6, .9, 1.0, 0)
    for x in (-1, 1):
        for y in (-1, 1):
            s.cube((x * 2.85, y * 2.85, 18.9), (.36, .36, 2.0), L, .07); s.cube((x * 2.85, y * 2.85, 20.95), (.5, .5, .14), L, .05)
            for d in ((-x * 1.0, 0), (0, -y * 1.0)): beam(s, (x * 2.85, y * 2.85, 20.0), (x * 2.85 + d[0], y * 2.85 + d[1], 21.0), .1)
    for y in (-1, 1): beam(s, (-3.4, y * 2.85, 21.2), (3.4, y * 2.85, 21.2), .17); beam(s, (y * 2.85, -3.4, 21.2), (y * 2.85, 3.4, 21.2), .17)
    gable(s, 3.2, 3.2, 21.3, 3.2, "x", .6)
    s.ivy(P, 16.6, 6, .9, 2.4); s.ivy(P, 9.4, 3, .8, 2); s.save("vc_junction")


def wheelhouse():
    """The great wheel's headworks: a buttressed two-stage stack, a timber chute and a slate roof over the gate."""
    s = Mesh(36, True, 2.0)
    P, Q = rect(4.1, 2.25), rect(2.6, 2.1)
    s.mould(P, -1.6, [(.7, 0), (.6, 2.2), (.25, 3.0), (0, 3.2)], cap=False)
    s.storey(P, 1.6, 3.4, 99, .7, 1.6, V, .7, .5, .8); s.mould(P, 5.0, [(.12, 0), (.12, .25), (-.7, 1.0)], cap=True)
    s.storey(Q, 5.0, 3.6, 99, .7, 1.4, V, .7, .4, .8)
    for i in range(4):
        f = F(P[i], P[(i + 1) % 4])
        for u in (.4, f.l - .4): s.buttress(f, u, -1.6, 4.6, .8, .8, 0)
    for x in (-1, 1):
        for y in (-1, 1):
            s.cube((x * 2.2, y * 1.75, 9.7), (.3, .3, 1.1), L, .06)
            beam(s, (x * 2.2, y * 1.75, 10.1), (x * 1.3, y * 1.75, 10.8), .09)
        beam(s, (x * 1.3, -2.4, 9.15), (x * 1.3, 2.7, 9.0), .11); beam(s, (x * 2.2, -2.2, 10.9), (x * 2.2, 2.2, 10.9), .15)
        beam(s, (-2.7, x * 1.75, 10.9), (2.7, x * 1.75, 10.9), .15)
        beam(s, (x * 1.0, .15, 8.7), (x * 1.0, .15, 10.9), .09)
    s.cube((0, .2, 8.9), (1.3, 2.4, .06), N, .02); s.cube((0, .15, 10.1), (.95, .06, .6), G, .02)
    gable(s, 2.5, 2.1, 11.0, 2.0, "x", .5)
    s.ivy(P, 4.8, 5, .8, 2.2); s.ivy(Q, 8.4, 3, .7, 1.6); s.save("vc_wheelhouse")


JOBS = {
    "wheelhouse": wheelhouse,
    "junction": junction,
    "chain": chain,
    "house_a": lambda: house("house_a", 8.6, 7.4, 3.5, 2, 3.4, "y", dorm=0, bal=True, chim=((.32, -.2),), seed=3),
    "house_b": lambda: house("house_b", 9.8, 7.0, 3.4, 1, 3.5, "x", dorm=2, chim=((-.34, -.18), (.36, .1)), seed=4),
    "house_c": lambda: house("house_c", 6.6, 6.8, 3.4, 2, 3.0, "y", chim=((-.3, -.3),), seed=5),
    "lodge": lambda: house("lodge", 13.0, 7.2, 3.9, 1, 3.6, "x", wide=True, dorm=3, chim=((-.36, -.2), (.36, -.2)), seed=6),
    "moot": lambda: house("moot", 10.4, 8.4, 4.4, 1, 5.0, "y", wide=True, chim=((.36, -.3),), bal=True, seed=7),
    "store": lambda: house("store", 6.6, 7.0, 3.3, 1, 3.2, "y", chim=(), seed=8),
    "watch": lambda: tower("watch", 2.75, 11.0, 2.7, 4.6), "gatetower": lambda: tower("gatetower", 1.95, 6.6, 2.3, 3.2, 9), "tollpost": lambda: tower("tollpost", .9, 4.5, 1.4, 1.9, 10),
    "watch_l": lambda: tower("watch_l", 3.6, 19.0, 3.2, 6.5, 11),
    "great": lambda: [arcade("great_arch", 9.0, 17.4, .95, 2.9, 7.6, (13.4, .72, 15.0, 4), 13), arcade("great_arch_broken", 9.0, 17.4, .95, 2.9, 7.6, (13.4, .72, 15.0, 4), 14, 3.6)],
    "arcade": lambda: [arcade("arcade", 6.0, 10.2, .55, 2.05, 3.6, (7.0, .6, 8.3, 3), 15, base=-.5, post=.5, proud=.35), arcade("arcade_broken", 6.0, 10.2, .55, 2.05, 3.6, (7.0, .6, 8.3, 3), 16, 2.6, base=-.5, post=.5, proud=.35)],
    "aqueduct": aqueduct, "terrace": lambda: [terrace("terrace", True), terrace("terrace_open", False)], "steps": steps, "bridge": bridge,
    "spire": spire, "spire_far": lambda: [spire("spire_far", 6.0, (15, 13, 12), 31, False, -20), spire("spire_low", 5.0, (10, 8), 32, False, -14)],
    "temple": temple, "column": pillar, "pylon": pylon, "gate": gate, "hgate": hgate, "wallseg": wallseg, "stall": stall, "canopy": canopy, "face": face,
    "roots": lambda: roots("root_vault", 10.5, 13.0, 33), "viaduct": cc.viaduct,
}
if __name__ == "__main__":
    for j in sys.argv[sys.argv.index("--") + 1].split(","):
        try:
            JOBS[j](); print("CITY OK", j)
        except Exception:
            import traceback
            traceback.print_exc(); print("CITY FAIL", j)
