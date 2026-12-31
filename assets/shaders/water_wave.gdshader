shader_type spatial;
// A piece of the sea that has been told to go somewhere: a crest running over a floor (jet = 0) or a spout standing up out of it (jet = 1).
render_mode cull_disabled, shadows_disabled, specular_schlick_ggx, depth_draw_opaque;
uniform float k = 1.0;
uniform float jet = 0.0;
uniform float seed = 0.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() {
	float n = sin(UV.x * 18.85 + TIME * 6.0 + seed) * 0.5 + sin(UV.x * 43.98 - TIME * 9.0 + UV.y * 9.0) * 0.4;
	if (jet > 0.5) n = (vn(vec2(sin(UV.x * 6.2832) * 2.2 + seed, cos(UV.x * 6.2832) * 2.2 + UV.y * 4.0 + TIME * 7.0)) - 0.5) * 2.2;
	VERTEX += NORMAL * n * (0.028 + jet * 0.17 * (0.3 + UV.y)) + vec3(0.0, n * 0.10 * UV.y * (1.0 - jet), 0.0);
}
void fragment() {
	float up = UV.y;
	vec2 p = vec2(UV.x * mix(9.0, 5.0, jet), up * mix(1.6, 3.0, jet) - TIME * mix(1.1, 3.4, jet) + seed);
	float n = vn(p * 1.5) * 0.6 + vn(p * vec2(4.0, 2.6)) * 0.4;
	float lip = smoothstep(0.70, 0.98, up + (n - 0.5) * 0.5) * (1.0 - jet * 0.4);
	float foot = smoothstep(0.20, 0.0, up - (n - 0.5) * 0.22);
	float streak = smoothstep(0.56, 0.80, n);
	float foam = clamp(lip + foot * 0.8 + streak * mix(0.28, 0.75, jet) + jet * 0.30, 0.0, 1.0);
	vec3 c = mix(vec3(0.012, 0.085, 0.10), vec3(0.05, 0.27, 0.26), up);
	ALBEDO = mix(c, vec3(0.78, 0.90, 0.87), foam);
	EMISSION = mix(vec3(0.01, 0.07, 0.07) * up * (1.0 - jet), vec3(0.10, 0.13, 0.12), foam);
	ROUGHNESS = mix(0.10, 0.65, foam);
	SPECULAR = 0.6;
	float a = mix(0.80, 0.97, foam) * smoothstep(0.0, 0.10, UV.x + jet) * smoothstep(1.0, 0.90, UV.x - jet);
	if (jet > 0.5) {      // thrown water: threads going up, torn between, falling to spray at the top
		float hgt = 1.0 - up;                       // a cylinder's V runs down
		float an = UV.x * 6.2832;
		float yy = hgt * 5.0 - TIME * 9.0;
		float thr = vn(vec2(UV.x * 46.0 + seed, yy * 0.45)) * 0.55 + vn(vec2(UV.x * 110.0 + seed, yy * 0.8)) * 0.45;
		float gap = vn(vec2(UV.x * 13.0 + seed * 2.0 + sin(an) * 0.3, yy * 0.35));
		float rim = abs(dot(normalize(NORMAL), normalize(VIEW)));
		float fm = smoothstep(0.45, 0.80, thr);
		float body = smoothstep(0.34, 0.70, gap * 0.55 + thr * 0.55);
		float top_ = smoothstep(1.0, 0.45, hgt + (thr - 0.5) * 0.7);
		float foot_ = smoothstep(0.0, 0.08, hgt);
		ALBEDO = mix(vec3(0.10, 0.34, 0.34), vec3(0.80, 0.90, 0.88), fm * 0.85);
		EMISSION = vec3(0.03, 0.06, 0.06) * fm;
		ROUGHNESS = 0.45;
		a = mix(0.10, 0.80, fm) * body * top_ * foot_ * smoothstep(0.05, 0.55, rim);
		a *= smoothstep(0.8, 3.6, length(VERTEX));  // never a wall in front of the lens
	}

	ALPHA = clamp(a * k, 0.0, 1.0);
}
