shader_type spatial;
// Blood that has landed: a ragged pool with thrown drops round it, wet when it is new and dull when it is not.
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled, specular_disabled;
uniform vec3 tint : source_color = vec3(0.20, 0.006, 0.006);
uniform float seed = 0.0;
uniform float grow = 1.0;
uniform float fade = 1.0;
uniform float wet = 1.0;
uniform float drops = 1.0;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float an = atan(p.y, p.x);
	float rag = 0.34 + 0.26 * noise(vec2(an * 1.6 + seed, seed)) + 0.12 * noise(vec2(an * 6.0 + seed, 7.0));
	float d = rag * grow - r;
	float body = smoothstep(0.0, 0.05, d);
	float spots = 0.0;      // what flew further
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 c = floor(p * 6.0) + vec2(float(x), float(y));
		vec2 at = (c + 0.2 + 0.6 * vec2(hash(c + seed), hash(c + seed + 17.0))) / 6.0;
		float s = 0.055 * hash(c + seed + 31.0) * step(0.55, hash(c + seed + 5.0));
		spots = max(spots, smoothstep(s, s * 0.6, length(p - at)) * step(0.001, s));
	}
	spots *= drops * smoothstep(1.0, 0.8, r / max(grow, 0.01));
	float a = max(body, spots);
	ALBEDO = tint * mix(0.45, 1.0, noise(p * 5.0 + seed)) * mix(0.55, 1.0, wet);
	ROUGHNESS = mix(0.8, 0.46, wet);
	SPECULAR = 0.3;      // a low sun must not come off it into the lens
	ALPHA = clamp(a * 0.94 * fade, 0.0, 1.0);
}
