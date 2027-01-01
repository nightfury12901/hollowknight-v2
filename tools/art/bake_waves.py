"""Bakes assets/textures/water/waves.png: one seamless tile of wind-driven water.
R, G = slope in x and z (0.5 = flat), B = height, A = the net of light it throws on the bed. Run: python tools/art/bake_waves.py"""
import os, numpy as np
from PIL import Image
N = 512
rng = np.random.default_rng(7)
f = np.fft.fftfreq(N) * N                     # whole waves per tile, so it repeats without a seam
kx, ky = np.meshgrid(f, f)
k = np.hypot(kx, ky); k[0, 0] = 1
ang = np.arctan2(ky, kx)
wind = 0.35 + 0.65 * np.cos(ang - 0.6) ** 2   # mostly across the wind, some every way
amp = np.where((k > 2.5) & (k < 90), k ** -2.05, 0) * wind * np.exp(-(3.2 / k) ** 4)
h = np.fft.ifft2(amp * (rng.normal(size=(N, N)) + 1j * rng.normal(size=(N, N)))).real
h /= h.std()
crest = h + 0.16 * (h ** 2 - 1)               # crests a little sharper than the troughs
H = np.fft.fft2(crest)
sx = np.fft.ifft2(1j * kx * H).real; sy = np.fft.ifft2(1j * ky * H).real
s = 1 / (3.2 * np.sqrt((sx ** 2 + sy ** 2).mean() / 2))
# light: rays through the surface land where the slope sends them; where they crowd it is bright
M = 4
soft = np.exp(-(k / 26.0) ** 2)
lx = np.fft.ifft2(1j * kx * H * soft).real; ly = np.fft.ifft2(1j * ky * H * soft).real
lx /= lx.std(); ly /= ly.std()
yy, xx = np.mgrid[0:N * M, 0:N * M] / M
up = lambda a: np.asarray(Image.fromarray(np.pad(a, 4, mode='wrap').astype('f4')).resize(((N + 8) * M,) * 2, Image.BICUBIC))[4 * M:-4 * M, 4 * M:-4 * M]
px = (xx + up(lx) * 11) % N; py = (yy + up(ly) * 11) % N
c = np.histogram2d(py.ravel(), px.ravel(), bins=N, range=[[0, N], [0, N]])[0] / M ** 2
c = np.fft.ifft2(np.fft.fft2(c) * np.exp(-(k / 120.0) ** 2)).real
c = np.clip((c - 0.7) / 3.2, 0, 1) ** 0.8
out = np.stack([0.5 + 0.5 * np.clip(sx * s, -1, 1), 0.5 + 0.5 * np.clip(sy * s, -1, 1), np.clip(0.5 + crest / 6, 0, 1), c], -1)
os.makedirs('assets/textures/water', exist_ok=True)
Image.fromarray((out * 255 + 0.5).astype('u1'), 'RGBA').save('assets/textures/water/waves.png')
v = np.concatenate([np.tile(out[..., i], (1, 2)) for i in (0, 2, 3)], 1)
import sys
if len(sys.argv) > 1: Image.fromarray((v * 255).astype('u1')).resize((1536, 256)).save(sys.argv[1])
