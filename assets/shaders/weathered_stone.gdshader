shader_type spatial;
render_mode cull_back;

// Weathered stone: tonal variation, masonry courses, and moss that gathers low and in crevices.
// Used for walls, plinth, gravestones, lanterns, kerb stones and broken pillars.

uniform vec3 base_color : source_color = vec3(0.23, 0.26, 0.31);
uniform vec3 moss_color : source_color = vec3(0.055, 0.09, 0.06);
uniform float moss_amount : hint_range(0.0, 1.0) = 0.4;
uniform float noise_scale = 1.6;
uniform float course_height = 0.0;
uniform float tone_variation : hint_range(0.0, 1.0) = 0.45;

varying vec3 world_pos;

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.103, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.x + p.y) * p.z);
}

float vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float n000 = hash31(i);
	float n100 = hash31(i + vec3(1.0, 0.0, 0.0));
	float n010 = hash31(i + vec3(0.0, 1.0, 0.0));
	float n110 = hash31(i + vec3(1.0, 1.0, 0.0));
	float n001 = hash31(i + vec3(0.0, 0.0, 1.0));
	float n101 = hash31(i + vec3(1.0, 0.0, 1.0));
	float n011 = hash31(i + vec3(0.0, 1.0, 1.0));
	float n111 = hash31(i + vec3(1.0, 1.0, 1.0));
	return mix(mix(mix(n000, n100, f.x), mix(n010, n110, f.x), f.y),
			mix(mix(n001, n101, f.x), mix(n011, n111, f.x), f.y), f.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 p = world_pos * noise_scale;
	float n1 = vnoise3(p);
	float n2 = vnoise3(p * 3.1 + 7.0);
	vec3 col = base_color * (1.0 - tone_variation * 0.5 + tone_variation * (0.6 * n1 + 0.4 * n2));
	if (course_height > 0.01) {
		float course = fract(world_pos.y / course_height);
		float joint = smoothstep(0.0, 0.05, course) * (1.0 - smoothstep(0.95, 1.0, course));
		col *= mix(0.62, 1.0, joint);
		float block = floor(world_pos.y / course_height);
		float seam = fract((world_pos.x + world_pos.z) * 0.45 + block * 0.37);
		col *= mix(0.78, 1.0, smoothstep(0.0, 0.04, seam));
	}
	float low = 1.0 - smoothstep(0.0, 1.1, world_pos.y);
	float moss = smoothstep(0.5, 0.78, n2 * 0.7 + low * 0.45 * moss_amount + n1 * 0.2);
	col = mix(col, moss_color * (0.8 + 0.5 * n1), moss * moss_amount);
	ALBEDO = col;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
}
