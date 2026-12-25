shader_type spatial;
// Broken ground where a heavy blow lands: forked cracks that open outward, glow for a moment, then only the dark is left.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform vec3 hot : source_color = vec3(1.0, 0.55, 0.2);
uniform float open = 1.0;
uniform float heat = 1.0;
uniform float fade = 1.0;
uniform float seed = 0.0;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
vec2 cell(vec2 i) { return vec2(hash(i + seed), hash(i + seed + 41.7)); }
float shards(vec2 p) {   // distance to the nearest edge between broken plates
	vec2 b = floor(p); float d1 = 9.0; float d2 = 9.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = b + vec2(float(x), float(y));
		float d = length(c + cell(c) - p);
		if (d < d1) { d2 = d1; d1 = d; } else if (d < d2) { d2 = d; }
	}
	return d2 - d1;
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float reach = open * (0.62 + 0.38 * noise(vec2(atan(p.y, p.x) * 2.6 + seed, 3.0)));
	vec2 w = p + (noise(p * 7.0 + seed) - 0.5) * 0.12;
	float width = mix(0.11, 0.015, clamp(r / max(reach, 0.01), 0.0, 1.0));
	float line = 1.0 - smoothstep(width * 0.5, width, shards(w * 3.6));
	line *= 1.0 - smoothstep(reach * 0.8, reach, r);
	float dust = (1.0 - smoothstep(0.0, 0.75, r)) * 0.3 * noise(p * 9.0 + seed);
	float glow = heat * (1.0 - smoothstep(0.1, 0.9, r));
	ALBEDO = mix(vec3(0.025, 0.02, 0.018), hot * 2.6, clamp(line * glow, 0.0, 1.0));
	ALPHA = clamp((line * 0.9 + dust) * fade, 0.0, 1.0);
}
