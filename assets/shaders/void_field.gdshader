shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float fade = 1.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
// Shadow lying on the ground: rags that crawl outward, thinner toward a torn edge, embers in the tears.
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 d = p / max(r, 0.001);
	vec2 w = vec2(noise(p * 3.0 + TIME * 0.25), noise(p * 3.0 - TIME * 0.2 + 8.0)) - 0.5;
	vec2 q = p * 4.2 - d * TIME * 0.35 + w * 1.6;
	float n = noise(q) * 0.5 + noise(q * 2.3 + 4.0) * 0.3 + noise(q * 5.5 + 9.0) * 0.2;
	float k = n * (1.0 - smoothstep(0.45, 1.0, r + (n - 0.5) * 0.4));
	float a = smoothstep(0.12, 0.34, k);
	float edge = a * (1.0 - smoothstep(0.24, 0.4, k));
	ALBEDO = mix(vec3(0.012, 0.002, 0.024), vec3(0.3, 0.1, 0.62), edge * 0.7) + vec3(1.0, 0.3, 0.08) * smoothstep(0.8, 0.95, noise(q * 6.0)) * edge * 0.6;
	ALPHA = a * 0.8 * fade;
}
