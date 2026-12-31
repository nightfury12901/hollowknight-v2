shader_type spatial;
// Blood on a body or a blade, laid over whatever it is made of.
render_mode blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.17, 0.004, 0.004);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float scale = 13.0;
uniform float dull = 0.22;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { VERTEX += NORMAL * 0.0012; }
void fragment() {
	float n = noise(UV * scale) * 0.6 + noise(UV * scale * 3.7 + 9.0) * 0.28 + noise(UV * scale * 11.0) * 0.12;
	float cut = 1.0 - amount * 0.62;
	ALBEDO = tint;
	ROUGHNESS = dull;
	SPECULAR = 0.5;
	ALPHA = smoothstep(cut, cut + 0.05, n) * 0.92 * step(0.01, amount);
}
