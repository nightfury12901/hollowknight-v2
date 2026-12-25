shader_type spatial;
// A beam of gathered starlight or an oculus shaft: soft-edged, additive, no hard ends.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 col : source_color = vec3(0.70, 0.84, 1.0);
uniform float power = 0.35;
varying vec3 vn_;
void vertex() { vn_ = NORMAL; }
void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float ends = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.7, UV.y);
	ALBEDO = col * power * pow(f, 2.2) * ends * (0.92 + 0.08 * sin(TIME * 1.3 + UV.y * 20.0));
}
