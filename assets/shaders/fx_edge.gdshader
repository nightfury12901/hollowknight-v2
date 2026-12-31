shader_type spatial;
// The one warning a weapon gives: the part of it that is about to strike heats to gold (turn it aside) or red (move).
// Laid over the whole body as an overlay; only what lies along a-b is lit.
render_mode unshaded, blend_add, depth_draw_never, cull_back;
uniform vec3 a;
uniform vec3 b;
uniform float r = 0.4;
uniform vec4 hot : source_color = vec4(1.0, 0.68, 0.18, 1.0);
uniform float amount = 0.0;
uniform float gain = 1.0;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.004;
}
void fragment() {
	vec3 d = b - a;
	float k = clamp(dot(world - a, d) / max(dot(d, d), 0.0001), 0.0, 1.0);
	float near = 1.0 - smoothstep(r * 0.45, r, distance(world, a + d * k));
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 1.6);
	ALBEDO = hot.rgb * (0.28 + 1.5 * rim) * near * amount * gain;
}
