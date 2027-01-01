shader_type spatial;
// What was here, before it is called: only its edges, and only a breath of them.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform float k = 1.0;
uniform vec3 col : source_color = vec3(0.32, 0.62, 0.95);
varying vec3 wp;
void vertex() { wp = mod((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(628.3185)); }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.8);
	float s = 0.55 + 0.45 * sin(wp.y * 7.0 - TIME * 1.6 + sin(wp.x * 1.3 + wp.z) * 1.5);
	float far_ = 1.0 - smoothstep(26.0, 62.0, -VERTEX.z);
	ALBEDO = col * (0.045 + f * 0.42) * s * k * far_;
}
