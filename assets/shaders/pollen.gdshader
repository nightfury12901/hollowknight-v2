shader_type spatial;
// A hanging knot of pollen: slow bright motes in a faint breath of light. One card, turned to the lens.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint : source_color = vec3(0.82, 0.93, 0.52);
uniform float seed = 0.0;
float h1(float n) { return fract(sin(n * 91.345 + seed * 17.13) * 47453.5453); }
void vertex() { MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]); }
void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float l = 0.0;
	for (int i = 0; i < 16; i++) {
		float f = float(i);
		float a = h1(f) * TAU + TIME * (h1(f + 40.0) - 0.5) * 0.7;
		float r = 0.12 + 0.62 * h1(f + 11.0);
		vec2 c = vec2(cos(a), sin(a) * 1.05) * r + vec2(0.0, sin(TIME * 0.6 + f * 1.7) * 0.07);
		float s = 0.012 + 0.022 * h1(f + 23.0);
		float d = length(p - c);
		l += (smoothstep(s, s * 0.35, d) + 0.10 * exp(-d * d / (s * s * 14.0))) * (0.55 + 0.45 * sin(TIME * (0.8 + h1(f + 5.0)) + f));
	}
	float halo = pow(max(0.0, 1.0 - length(p)), 2.4) * 0.16;
	ALBEDO = tint * (l * 1.5 + halo);
	ALPHA = 1.0;
}
