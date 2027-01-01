shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, blend_mix;
// A bank of mist, standing. Thins out as you come up to it.
uniform vec3 tint : source_color = vec3(0.5, 0.48, 0.58);
uniform float much = 0.3;
uniform float seed = 0.0;
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 4; i++) { s += a * vn(p); p = p * 2.03 + 13.7; a *= 0.5; } return s; }
void fragment() {
	vec2 e = UV * 2.0 - 1.0;
	float n = fbm(UV * vec2(5.0, 2.6) + seed + vec2(TIME * 0.012, 0.0));
	float body = smoothstep(0.25, 0.75, n + 0.25 * (1.0 - abs(e.y)));
	ALBEDO = tint * (0.8 + 0.4 * n);
	ALPHA = much * body * (1.0 - smoothstep(0.35, 1.0, abs(e.x))) * (1.0 - smoothstep(0.15, 1.0, abs(e.y))) * smoothstep(12.0, 45.0, length(VERTEX));
}
