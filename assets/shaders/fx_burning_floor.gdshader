shader_type spatial;
// Stone the breath has gone over: blackened, split, and the splits still running with it until they cool.
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
uniform float heat = 1.0;
uniform float seed = 0.0;
float h(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5); }
vec2 h2(vec2 q) { return vec2(h(q), h(q + 17.3)); }
float noise(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 q = (UV - 0.5) * 2.0;
	float edge = length(q) + (noise(q * 3.0 + seed) - 0.5) * 0.55 + (noise(q * 9.0 + seed) - 0.5) * 0.18;
	float body = 1.0 - smoothstep(0.55, 0.95, edge);
	vec2 c = q * 2.6 + seed;
	vec2 i = floor(c), f = fract(c);
	float d1 = 9.0, d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y));
		float d = length(o + h2(i + o) - f);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) d2 = d;
	}
	float vein = 1.0 - smoothstep(0.0, 0.13, d2 - d1);
	float run = 0.55 + 0.45 * noise(c * 2.0 + vec2(TIME * 0.9, -TIME * 0.6));
	vec3 char_ = mix(vec3(0.018, 0.015, 0.014), vec3(0.06, 0.045, 0.035), noise(q * 14.0 + seed));
	vec3 hot = mix(vec3(0.9, 0.13, 0.01), vec3(1.0, 0.66, 0.2), vein * run) * (1.0 + 1.6 * vein * run);
	float lit = clamp((vein * 0.9 + (1.0 - smoothstep(0.1, 0.6, edge)) * 0.35 * run) * heat * run * 1.5, 0.0, 1.0);
	ALBEDO = mix(char_, hot, lit);
	ALPHA = body * clamp(0.35 + heat, 0.0, 0.9) * smoothstep(0.0, 0.06, heat);
}
