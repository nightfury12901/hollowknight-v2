"""The start screen's picture from title_shot.tscn: python title_plate.py <dir> <number>.  Writes assets/ui/title_plate.jpg and title_cut.png (white = sky)."""
import sys, cv2, numpy as np
d, n = sys.argv[1], sys.argv[2]; a = cv2.imread(f'{d}/{n}.png'); b = cv2.imread(f'{d}/{n}_cut.png').astype('f4')
top = b[:b.shape[0] // 2].reshape(-1, 3); q = (top // 4).astype(int); k = q[:, 0] * 4096 + q[:, 1] * 64 + q[:, 2]; v, c = np.unique(k, return_counts=True); key = top[k == v[c.argmax()]].mean(0)      # the flat colour there is most of
m = 1 - np.clip((np.abs(b - key).max(-1) - 6) / 26, 0, 1)
num, lab, st, _ = cv2.connectedComponentsWithStats((m > .5).astype('u1')); keep = np.isin(lab, [i for i in range(1, num) if st[i][4] > 12]); m = m * cv2.dilate(keep.astype('u1'), np.ones((3, 3)))
m = cv2.GaussianBlur(m.astype('f4'), (0, 0), .6); print('sky', round(float(m.mean()), 3), 'key', key.round())
cv2.imwrite('assets/ui/title_plate.jpg', a, [cv2.IMWRITE_JPEG_QUALITY, 94]); cv2.imwrite('assets/ui/title_cut.png', (m * 255).astype('u1'))
