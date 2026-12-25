"""The Astral Warden as a distant shape, in parts that Godot moves: body, thigh, shin (origins at the joints).
  blender -b --factory-startup --python tools/blender/build_warden.py"""
import os, sys, math
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_aetherion_city as bc
from build_aetherion_city import Mesh, L, G, D, TAU
DK, MT = "ae_dark", "ae_gold"


def lay(s, k, fn):
    for i in range(k, len(s.V)): s.V[i] = fn(np.asarray(s.V[i], float))


def body():
    s = Mesh(41); k = 0
    # a ribbed hull along Y (head at +Y), slung like the keel of a ship
    prof = [(-2.6, .02), (-2.5, .45), (-2.0, .85), (-1.2, 1.12), (-.2, 1.22), (.9, 1.3), (1.8, 1.12), (2.4, .75), (2.7, .5)]
    s.turn((0, 0, 0), prof, 20, L); lay(s, k, lambda v: np.array([v[0], v[2], v[1] * .86]))
    for y, r in ((-1.9, .95), (-1.0, 1.2), (0.0, 1.29), (1.0, 1.35), (1.9, 1.13)):
        k = len(s.V); s.turn((0, 0, 0), [(-.11, r - .1), (-.09, r + .06), (.09, r + .06), (.11, r - .1)], 20, G); lay(s, k, lambda v, y=y: np.array([v[0], v[2] + y, v[1] * .88]))
    for x in (-1, 1):                                            # hip drums
        for y in (-1.55, 1.45):
            k = len(s.V); s.turn((0, 0, 0), [(-.3, .02), (-.3, .62), (-.2, .7), (.2, .7), (.3, .6), (.3, .3), (.42, .26), (.44, .02)], 16, L); lay(s, k, lambda v, x=x, y=y: np.array([x * (1.2 + v[2]), y + v[0], v[1] - .15]))
    for i in range(7): s.pinnacle((0, -1.9 + i * .62, 1.0 - .02 * (i - 3) ** 2), .3 - .02 * abs(i - 3))   # a spine of small spires
    # neck and the ring it has for a head
    k = len(s.V); s.turn((0, 0, 0), [(0, .5), (.3, .42), (1.7, .3), (1.8, .42), (1.95, .42), (2.0, .2)], 12, L); a = .75; lay(s, k, lambda v: np.array([v[0], 2.3 + v[2] * math.sin(a) + v[1] * math.cos(a), .35 + v[2] * math.cos(a) - v[1] * math.sin(a)]))
    c = np.array([0, 4.0, 3.1])
    for R, w, m, tw in ((1.45, .17, G, 0), (1.12, .07, L, .5)):
        n = 36; k = len(s.V)
        for i in range(n):
            for j in range(6):
                t, p = TAU * i / n, TAU * j / 6; r = R + w * math.cos(p); v = np.array([r * math.cos(t), w * 1.5 * math.sin(p), r * math.sin(t)]); v = np.array([v[0] * math.cos(tw) - v[1] * math.sin(tw), v[0] * math.sin(tw) + v[1] * math.cos(tw), v[2]]); s.V.append(c + v); s.C.append(.4)
        for i in range(n):
            for j in range(6): s.Q.append((k + i * 6 + j, k + ((i + 1) % n) * 6 + j, k + ((i + 1) % n) * 6 + (j + 1) % 6, k + i * 6 + (j + 1) % 6)); s.M.append(m); s.Sm.append(True)
    for i in range(12):
        t = TAU * i / 12; k = len(s.V); s.turn((0, 0, 0), [(0, .09), (.5 if i % 3 else .85, .01)], 5, G); lay(s, k, lambda v, t=t: c + np.array([v[0] * math.cos(t) + (1.55 + v[2]) * math.sin(t), v[1], (1.55 + v[2]) * math.cos(t) - v[0] * math.sin(t)]))
    s.turn(c - np.array([0, 0, .32]), [(0, .02), (.08, .2), (.32, .32), (.56, .2), (.64, .02)], 12, "ae_lens", soft=True)
    s.save("ae_warden_body")


def limb(name, ln, r0, r1, foot):
    s = Mesh(42)
    s.turn((0, 0, -ln), [(0, r1), (ln * .1, r1 * 1.25), (ln * .16, r1 * .9), (ln * .6, (r0 + r1) * .5 * 1.05), (ln * .92, r0), (ln * 1.02, r0 * .6)], 8, L)
    for q in (.18, .55, .86):
        r = r1 + (r0 - r1) * q; s.turn((0, 0, -ln + ln * q), [(-.07, r), (-.05, r + .09), (.05, r + .09), (.07, r)], 10, G)
    k = len(s.V); s.turn((0, 0, 0), [(-r0 * 1.25, .02), (-r0 * 1.25, r0 * .9), (r0 * 1.25, r0 * .9), (r0 * 1.25, .02)], 14, MT); lay(s, k, lambda v: np.array([v[2], v[0], v[1]]))
    if foot:
        s.turn((0, 0, -ln - .28), [(0, .02), (0, .74), (.1, .78), (.2, .62), (.42, .3)], 12, L)
        for i in range(4):
            t = TAU * (i + .5) / 4; s.turn((math.cos(t) * .66, math.sin(t) * .66, -ln - .3), [(0, .16), (.3, .1), (.36, .01)], 6, G)
    s.save(name)


body(); limb("ae_warden_thigh", 2.3, .42, .26, False); limb("ae_warden_shin", 2.5, .28, .16, True)
