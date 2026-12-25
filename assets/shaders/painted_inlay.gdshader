shader_type spatial;
// The Order's mark let into the arena floor: worn gold in ivory. UV 0..1 across the disc.
render_mode blend_mix, cull_back, diffuse_burley;
uniform vec3 stone : source_color = vec3(0.80, 0.72, 0.58);
uniform vec3 gold : source_color = vec3(0.86, 0.60, 0.24);
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float mark(vec2 p) {
	float ax = abs(p.x);
	float d = min((ax * 5.2 + abs(p.y + 0.05) * 0.9 - 0.82) * 0.18, max(abs(p.y - 0.38 + ax * 0.22) - 0.055, ax - 0.42));
	d = min(d, min(abs(length(p) - 0.93) - 0.035, abs(length(p) - 1.05) - 0.015));
	for (int i = 0; i < 3; i++) {
		float t = radians(28.0 + 25.0 * float(i));
		float u = ax * sin(t) + p.y * cos(t); float v = ax * cos(t) - p.y * sin(t);
		d = min(d, max(abs(v) - 0.08 * (1.15 - u), max(0.5 - u, u - 0.8)));
	}
	return d;
}
void fragment() {
	vec2 p = (UV - 0.5) * 2.0 * 1.1;
	float r = length(p);
	if (r > 1.1) { discard; }
	float aa = fwidth(p.x) * 1.2;
	float m = 1.0 - smoothstep(-aa, aa, mark(p));
	float worn = smoothstep(0.22, 0.42, vn(p * 9.0) * 0.6 + vn(p * 23.0) * 0.4);
	m *= worn;
	float n = vn(p * 4.0) * 0.6 + vn(p * 13.0) * 0.4;
	vec3 c = stone * (0.72 + 0.42 * n);
	float a = atan(p.y, p.x) / 6.28318 * 14.0;
	float joint = min(abs(fract(a) - 0.5) * r * 0.9, abs(r - 0.62));
	c *= mix(0.55, 1.0, smoothstep(0.0, 0.022, joint));
	c = mix(c, vec3(0.30, 0.38, 0.15), smoothstep(0.62, 0.8, vn(p * 5.0 + 9.0)) * 0.5);
	ALBEDO = mix(c, gold, m);
	METALLIC = m * 0.7;
	ROUGHNESS = mix(0.85, 0.38, m);
}
