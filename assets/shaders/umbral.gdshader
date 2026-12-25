shader_type spatial;
// Shadow given a body: a black core with a thin pale edge. Works in every renderer (no screen reads).
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
uniform vec3 edge : source_color = vec3(0.62, 0.32, 1.0);
void fragment() {
	float d = abs(UV.y * 2.0 - 1.0);
	float n = 0.5 + 0.5 * sin(UV.x * 60.0 - TIME * 30.0 + UV.y * 9.0);
	float rim = smoothstep(0.55, 1.0, d + n * 0.18);
	ALBEDO = mix(vec3(0.015, 0.0, 0.03), edge * 0.9, rim);
	ALPHA = (1.0 - smoothstep(0.8, 1.0, d)) * COLOR.a;
}
