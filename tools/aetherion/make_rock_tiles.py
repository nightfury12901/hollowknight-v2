"""Turns the straight-on photographs of our scanned cliffs (bake_rock_scans.py) into seamless sheets.

  python tools/aetherion/make_rock_tiles.py <bake_dir>

Writes assets/megascans/surfaces/aeth_rock_a|b/ (_BaseColor, _Normal .jpg, git-ignored like every
Megascans derivative) and tools/aetherion/rock_relief.npz (relief in metres, used to
shape the terrain so that form and texture agree)."""
import os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
SRC = sys.argv[1]
ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
OUTS = os.path.join(ROOT, "assets", "megascans", "surfaces")

def load(n):
    a = np.asarray(Image.open(os.path.join(SRC, n)).convert("RGB")).astype(np.float32) / 255
    return a
def dep16(n):
    import cv2
    return cv2.imread(os.path.join(SRC, n), cv2.IMREAD_UNCHANGED)[..., 0].astype(np.float32) / 65535

def seamless(layers, h, frac=.24):
    """Cross-fades the far border over the near one, both axes; the higher rock wins the overlap."""
    for ax in (0, 1):
        n = h.shape[ax]; b = int(n * frac); m = n - b
        t = np.linspace(0, 1, b, dtype=np.float32); t = t.reshape((-1, 1) if ax == 0 else (1, -1))
        take = lambda a, s: a[s] if ax == 0 else a[:, s]
        ha, hb = take(h, slice(0, b)), take(h, slice(m, n))
        w = np.clip((t - .5) * 5 + (ha - hb) * .8, -1, 1) * .5 + .5          # 1 = near side
        w = np.where(t < .06, w * t / .06, np.where(t > .94, 1 - (1 - w) * (1 - t) / .06, w))
        w = nd.gaussian_filter(w, 3)
        new = []
        for a in layers + [h]:
            ww = w[..., None] if a.ndim == 3 else w
            mix = take(a, slice(0, b)) * ww + take(a, slice(m, n)) * (1 - ww)
            new.append(np.concatenate([mix, take(a, slice(b, m))], axis=ax))
        layers, h = new[:-1], new[-1]
    return layers, h

rel = {}
for out, name, box, metres, span in (("aeth_rock_a", "nordic", (0, 440, 1640, 2040), 12.5, None), ("aeth_rock_b", "granite", (0, 0, 2048, 2048), 13.5, None)):
    x0, y0, x1, y1 = box
    c = load(name + "_alb.png")[y0:y1, x0:x1]; n = load(name + "_nrm.png")[y0:y1, x0:x1] * 2 - 1
    d = dep16(name + "_dep.png")[y0:y1, x0:x1] * {"nordic": 15.0, "granite": 8.0}[name]
    px = metres / 2048
    d = d - nd.gaussian_filter(d, 260, mode="nearest")                          # keep ledges, drop the overall lean
    n[..., :2] -= nd.gaussian_filter(n[..., :2], (200, 200, 0), mode="nearest") * .8
    lum = c.mean(2, keepdims=True); low = nd.gaussian_filter(lum, (150, 150, 0), mode="nearest")
    c = lum + (c - lum) * .45                                                    # mineral drift stays, brown goes
    c = c * (.46 / np.maximum(low, .06)) ** .85
    cav = np.clip((d - nd.gaussian_filter(d, 14)) * 3.2, -.35, .2) + np.clip((d - nd.gaussian_filter(d, 50)) * .7, -.3, .15)
    c = np.clip(c * (1 + cav[..., None]), 0, 1)
    (c, n), d = seamless([c, n], d)
    n[..., 2] = np.maximum(n[..., 2], .15); n /= np.linalg.norm(n, axis=2, keepdims=True)
    size = d.shape[0] * px
    dd = os.path.join(OUTS, out); os.makedirs(dd, exist_ok=True)
    im = lambda a: Image.fromarray(np.clip(a * 255 + .5, 0, 255).astype(np.uint8)).resize((2048, 2048), Image.LANCZOS)
    im(c).save(os.path.join(dd, out + "_BaseColor.jpg"), quality=95)
    im(n * .5 + .5).save(os.path.join(dd, out + "_Normal.jpg"), quality=96)
    r = np.asarray(Image.fromarray(d).resize((256, 256), Image.BOX))
    rel[out] = r.astype(np.float32); rel[out + "_m"] = np.float32(size)
    print(out, d.shape, "metres %.1f" % size, "relief %.2f..%.2f" % (r.min(), r.max()), "mean", c.mean())
np.savez_compressed(os.path.join(ROOT, "tools", "aetherion", "rock_relief.npz"), **rel)
