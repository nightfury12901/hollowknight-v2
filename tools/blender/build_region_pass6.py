"""Region pass 6 (finishing): one distant landmark for Vareth.

  blender -b --factory-startup --python tools/blender/build_region_pass6.py

  vr_far_spire   a colossal ruined Growth spire on the far ridge, wrapped and split by an ancient
                 tree whose crown has grown over its broken top. Seen only at distance: a strong
                 silhouette with few triangles (no small detail, no collider).
"""
import importlib.util
import math
import os
import random
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
_saved = sys.argv
sys.argv = sys.argv[:1]
_spec = importlib.util.spec_from_file_location("p4", os.path.join(HERE, "build_region_pass4.py"))
p4 = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(p4)
sys.argv = _saved

rv2, rv, v3 = p4.rv2, p4.rv, p4.v3
MB, reset, finish = v3.MB, v3.reset, p4.finish
root, zprism = rv.root, v3.zprism


def far_spire():
    reset()
    m = rv2.mats()
    mb = MB()
    rng = random.Random(77)
    # tapering octagonal shaft in drums, set-offs every 12 m, broken off raggedly at the top
    z = 0.0
    r = 7.0
    for i in range(6):
        h = 12.0
        mb.lathe([(r, 0.0), (r * 0.94, h)], (0, 0, z), m["civic"], 8, rot=(0, 0, 22.5))
        mb.lathe([(r * 1.08, 0.0), (r * 1.08, 0.8)], (0, 0, z + h - 0.4), m["slate"], 8, rot=(0, 0, 22.5))
        z += h
        r *= 0.9
    for q in range(7):
        a = rng.uniform(0, math.tau)
        mb.box((rng.uniform(2, 4), rng.uniform(1.5, 3), rng.uniform(3, 9)), (math.cos(a) * r * 0.7, math.sin(a) * r * 0.7, z + rng.uniform(0, 4)), m["civic"], rot=(rng.uniform(-15, 15), rng.uniform(-15, 15), rng.uniform(0, 90)))
    # a split down one face, dark
    mb.box((1.6, 2.0, 40.0), (r * 0.9, 0, z - 22), m["slate"])
    # the tree: two great trunks spiralling up from the foot, splitting the masonry, then a crown
    for k in range(2):
        a0 = k * math.pi
        pts = []
        for j in range(12):
            t = j / 11
            ang = a0 + t * 2.2
            rr = 8.6 - t * 3.0
            pts.append((math.cos(ang) * rr, math.sin(ang) * rr, -2 + t * (z + 8)))
        root(mb, m, pts, 3.2, 1.2, 10, 5)
    for k in range(5):
        a = math.tau * k / 5
        root(mb, m, [(math.cos(a) * 18, math.sin(a) * 18, -3), (math.cos(a) * 11, math.sin(a) * 11, 2), (math.cos(a) * 8, math.sin(a) * 8, 8)], 1.8, 0.8, 7, 4)
    for q in range(14):
        a = rng.uniform(0, math.tau)
        rr = rng.uniform(0, 14)
        mb.ball(rng.uniform(7, 11), (math.cos(a) * rr, math.sin(a) * rr, z + 6 + rng.uniform(-3, 8)), m["herb"], scale=(1.2, 1.2, 0.7), segs=10, rings=6)
    return finish(mb, "vr_far_spire", True)


if __name__ == "__main__":
    far_spire()
    print("REGION_PASS6_DONE")
