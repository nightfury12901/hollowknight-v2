// Aetherion's shared noise and paving pattern.
// Folded to 512 first: kilometres from the origin the rounding shows as straight seams.
float hash(vec2 p) { p = mod(p, 512.0); vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.13 + 7.1) * 0.3 + vn(p * 4.7 + 3.3) * 0.15; }
// Large worn slabs in broken courses. Returns (tone 0..1, joint 0..1, arris 0..1).
vec3 slabs(vec2 p, vec2 s) {
	p += (vec2(vn(p * 0.7), vn(p * 0.7 + 9.0)) - 0.5) * 0.12;
	float row = floor(p.y / s.y);
	float w = s.x * mix(0.75, 1.35, hash(vec2(row, 2.0)));
	float u = p.x + hash(vec2(row, 7.0)) * w;
	float col = floor(u / w);
	vec2 f = vec2(u - col * w, p.y - row * s.y);
	float split = hash(vec2(col, row) + 3.0);
	float e = min(min(f.x, w - f.x), min(f.y, s.y - f.y));
	if (split > 0.62) { e = min(e, abs(f.x - w * 0.5)); col += step(w * 0.5, f.x) * 0.37; }
	e += (vn(p * 5.0) - 0.5) * 0.035;
	return vec3(hash(vec2(col, row)), 1.0 - smoothstep(0.012, 0.045, e), smoothstep(0.04, 0.06, e) * (1.0 - smoothstep(0.06, 0.12, e)));
}
// Slow shadows of high cloud, the same over rock and paving.
float cloud_shade(vec3 p, float t) {
	return mix(0.70, 1.0, smoothstep(0.40, 0.58, vn((p.xz + p.y * vec2(0.8, -0.5)) * 0.011 + vec2(t * 0.012, t * 0.005)) * 0.7 + vn(p.xz * 0.031 + t * 0.02) * 0.3));
}
