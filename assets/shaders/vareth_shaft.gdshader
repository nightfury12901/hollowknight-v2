shader_type spatial;
// Sunbeam through the canopy: a soft additive sheet that fades at its ends, edges, when seen edge-on
// and when the camera walks into it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.86, 0.55, 1.0);
uniform float strength = 0.16;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float e = smoothstep(0.0, 0.5, UV.x) * smoothstep(1.0, 0.5, UV.x);
	float l = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.35, UV.y);
	float s = 0.7 + 0.3 * sin(UV.x * 23.0 + wp.x * 0.3 + TIME * 0.17) * sin(UV.x * 9.0 - TIME * 0.11);
	float near = smoothstep(2.0, 9.0, -VERTEX.z);
	float far = 1.0 - smoothstep(60.0, 95.0, -VERTEX.z);
	ALBEDO = tint.rgb * strength * e * l * s * near * far * smoothstep(0.1, 0.6, abs(dot(NORMAL, VIEW)));
}
