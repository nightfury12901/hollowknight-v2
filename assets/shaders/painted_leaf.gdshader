shader_type spatial;
// Leaves, ivy, grass and petals as modelled shapes (no alpha cards): flat painted colour from the
// vertex colour (R = depth in the mass, G = hue, B = sway), light glowing through, gentle wind.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform vec3 dark : source_color = vec3(0.30, 0.05, 0.04);
uniform vec3 mid : source_color = vec3(0.72, 0.15, 0.08);
uniform vec3 light : source_color = vec3(0.95, 0.42, 0.16);
uniform vec3 through : source_color = vec3(0.70, 0.16, 0.05);
uniform float sway = 0.05;
uniform float patch_scale = 0.18;   // tone drift across a meadow
uniform float up_normal = 0.0;      // grass: light as the ground does
varying float tone;
varying vec3 wp;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = 0.6 + 0.8 * vn(wp.xz * 0.12 + TIME * 0.35);
	vec3 o = vec3(sin(TIME * 1.3 + wp.x * 0.7 + wp.y * 0.5) + 0.5 * sin(TIME * 3.1 + COLOR.g * 20.0 + wp.z), 0.3 * sin(TIME * 2.3 + COLOR.g * 30.0), cos(TIME * 1.1 + wp.z * 0.8 + COLOR.g * 5.0)) * sway * COLOR.b * gust;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(o, 0.0)).xyz;
	NORMAL = normalize(mix(NORMAL, normalize((inverse(MODEL_MATRIX) * vec4(0.0, 1.0, 0.0, 0.0)).xyz), up_normal));
	tone = COLOR.g * 0.55 + vn(wp.xz * patch_scale) * 0.55;
}
void fragment() {
	// Leaves dissolve right at the lens so a branch never blinds the camera.
	float near_d = length(VERTEX);
	if (near_d < 3.4) {
		float th = fract(52.9829189 * fract(dot(floor(FRAGCOORD.xy), vec2(0.06711056, 0.00583715))));
		if (smoothstep(1.4, 3.4, near_d) < th + 0.02) { discard; }
	}
	vec3 c = mix(dark, mid, smoothstep(0.25, 0.75, COLOR.r));
	c = mix(c, light, smoothstep(0.62, 1.0, COLOR.r) * smoothstep(0.35, 0.95, tone));
	ALBEDO = c;
	ROUGHNESS = 0.85;
	BACKLIGHT = through * COLOR.r * 0.7;
	AO = mix(1.0, COLOR.r, 0.5);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
