shader_type spatial;
// Undertow: water dragged in along the ground toward the middle of a disc.
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform float k = 0.0;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p), a = atan(p.y, p.x);
	float tw = a * 3.0 + r * 5.0 + seed;
	float n = vn(vec2(cos(tw) * 3.0 + seed, sin(tw) * 3.0 + r * 6.0 + TIME * 3.0)) * 0.6 + vn(vec2(cos(a) * 11.0, sin(a) * 11.0 + r * 12.0 + TIME * 6.0)) * 0.4;
	float band = smoothstep(0.52, 0.86, r) * (1.0 - smoothstep(0.90, 1.0, r));
	float foam = smoothstep(0.50, 0.72, n) * band + smoothstep(0.88, 0.94, r) * (1.0 - smoothstep(0.95, 1.0, r)) * 0.8;
	ALBEDO = mix(vec3(0.05, 0.26, 0.28), vec3(0.80, 0.97, 0.93), foam);
	ALPHA = clamp(band * 0.42 + foam * 0.8, 0.0, 1.0) * k;
}
