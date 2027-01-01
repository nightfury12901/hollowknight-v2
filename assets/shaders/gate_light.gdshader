shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;
// The light behind the gate: a pale heart, gold round it, brown at the edge of the opening, slowly moving.
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(2.0, 1.7);
	float s = vn(UV * vec2(5.0, 9.0) + vec2(0.0, TIME * 0.10)) * 0.6 + vn(UV * vec2(12.0, 5.0) + vec2(TIME * 0.05, 0.0)) * 0.4;
	float d = length(p) + (s - 0.5) * 0.45;
	vec3 c = mix(vec3(1.5, 1.22, 0.80), vec3(1.0, 0.52, 0.18), smoothstep(0.0, 0.55, d));
	ALBEDO = mix(c, vec3(0.30, 0.13, 0.06), smoothstep(0.45, 1.15, d));
}
