shader_type spatial;
// Lettering cut into stone and laid over it: dark in the cut, a lit lower lip, and heat in it when `hot` rises.
render_mode blend_mix, depth_draw_never, cull_back, shadows_disabled;
uniform sampler2D cut : filter_linear_mipmap_anisotropic;
uniform vec3 ink : source_color = vec3(0.02, 0.018, 0.018);
uniform vec3 lip : source_color = vec3(0.42, 0.36, 0.31);
uniform float hot = 0.0;
uniform float hole = 0.0;
void fragment() {
	float a = texture(cut, UV).r;
	float b = texture(cut, UV + vec2(0.0, -0.0009)).r;
	float l = clamp(b - a, 0.0, 1.0);
	float r = length(UV - 0.5) * 2.0;
	float k = step(hole, r) * (hole > 0.0 || r <= 1.0 ? 1.0 : 1.0);
	ALBEDO = mix(ink, lip, l);
	EMISSION = vec3(1.0, 0.28, 0.05) * a * hot * 1.6;
	ALPHA = clamp(a * 0.85 + l * 0.6, 0.0, 1.0) * k;
	ROUGHNESS = 0.9;
}
