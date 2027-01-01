shader_type spatial;
// Falling water: stretched painted streaks, thick white at the lip and foot. UV.y runs down.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap;
uniform vec3 body : source_color = vec3(0.50, 0.80, 0.84);
uniform vec3 foam : source_color = vec3(0.97, 0.99, 0.98);
uniform float len = 12.0;
uniform float wide = 3.5;   // metres across
uniform float veil = 0.0;   // 1: thin enough to see the stone behind it
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { VERTEX += NORMAL * 0.08 * sin(UV.y * 14.0 - TIME * 7.0 + UV.x * 6.0) * UV.y; }
void fragment() {
	float y = UV.y * len;
	float sp = y * 0.16 - TIME * (1.1 + UV.y * 0.7);
	// Threads keep their thickness in metres: `wide` is how broad this fall is, so a great one is made of
	// many strands and not of a few torn paper shapes.
	float u = UV.x * wide;
	float bow = (vn(vec2(u * 0.5, sp * 0.25)) - 0.5) * 0.7;
	float a = vn(vec2((u + bow) * 2.6, sp * 0.7));
	float b = vn(vec2((u + bow) * 8.0, sp * 1.1 + 4.0));
	float fine = vn(vec2((u + bow) * 24.0, sp * 1.9 + 9.0));
	float n = a * 0.42 + b * 0.33 + fine * 0.25;
	float f = smoothstep(0.26, 0.74, n + 0.25 * smoothstep(0.75, 1.0, UV.y) + 0.2 * (1.0 - smoothstep(0.0, 0.08, UV.y)));
	float side = smoothstep(0.0, 0.16, min(UV.x, 1.0 - UV.x) + (n - 0.5) * 0.14);
	vec3 thick = mix(body * 0.62, body, smoothstep(0.2, 0.5, n));
	ALBEDO = mix(thick, foam, f * 0.9) * (0.88 + 0.24 * fine);
	NORMAL = normalize(NORMAL + vec3((b - 0.5) * 0.5 + (fine - 0.5) * 0.35, 0.0, 0.0));
	EMISSION = foam * f * 0.06;
	ROUGHNESS = 0.35;
	ALPHA = side * mix(0.72, 0.97, f) * mix(1.0, smoothstep(0.30, 0.62, n) * 0.8, veil);
}
