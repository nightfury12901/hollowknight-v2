shader_type spatial;
// Hot air over a fire: what is behind it swims a little. Fades out at its own edges and against the lens.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear, repeat_disable;
uniform float amount = 0.006;
void vertex() {
	mat4 m = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = m;
}
float h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = UV * vec2(7.0, 9.0);
	vec2 o = vec2(n(u + vec2(0.0, TIME * 2.6)) - 0.5, n(u * 1.3 + vec2(4.0, TIME * 3.4)) - 0.5);
	float e = smoothstep(0.0, 0.35, min(UV.x, 1.0 - UV.x)) * smoothstep(0.0, 0.5, UV.y) * smoothstep(0.0, 0.15, 1.0 - UV.y);
	e *= smoothstep(1.5, 4.0, -VERTEX.z);
	ALBEDO = textureLod(screen, SCREEN_UV + o * amount * e * 2.0, 0.0).rgb;
	ALPHA = e;
}
