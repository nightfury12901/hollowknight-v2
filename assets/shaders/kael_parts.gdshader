shader_type spatial;
// Kael's sculpted head, hair and cowl: flat painted colour, occlusion from the vertex colour (R).
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec3 col : source_color = vec3(0.7, 0.5, 0.4);
uniform vec3 shade : source_color = vec3(0.35, 0.16, 0.12);
uniform float rough = 0.7;
uniform float spec = 0.35;
uniform float through = 0.0;
void fragment() {
	float ao = smoothstep(0.15, 0.95, COLOR.r);
	ALBEDO = mix(shade, col, ao) + col * COLOR.g * 0.25;
	ROUGHNESS = rough;
	SPECULAR = spec;
	BACKLIGHT = col * through;
	AO = mix(0.6, 1.0, ao);
}
