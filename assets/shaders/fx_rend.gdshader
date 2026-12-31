shader_type spatial;
// A cut thrown through the air: black, torn along its back, with one thin burning edge in front.
// UV.x = along the cut (0..1), UV.y = from the edge (0) to its trailing rags (1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 hot : source_color = vec3(0.62, 0.32, 1.0);
uniform float alpha = 1.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float mid = 1.0 - abs(UV.x * 2.0 - 1.0);
	float rag = noise(vec2(UV.x * 9.0, UV.y * 1.6 - TIME * 5.0)) * 0.6 + noise(vec2(UV.x * 31.0, UV.y * 3.0 - TIME * 9.0)) * 0.4;
	float reach = rag * (0.55 + 0.75 * mid);
	float body = 1.0 - smoothstep(reach - 0.05, reach + 0.10, UV.y);
	float fray = body * smoothstep(reach - 0.20, reach + 0.02, UV.y);
	float lead = 1.0 - smoothstep(0.015, 0.075, UV.y);
	float halo = exp(-UV.y * 13.0);
	vec3 c = mix(vec3(0.012, 0.004, 0.022), hot * 0.85, fray * 0.8 + halo * 0.55);
	ALBEDO = mix(c, mix(hot, vec3(1.0), 0.55) * 2.6, lead);
	ALPHA = clamp(max(body * 0.94, lead), 0.0, 1.0) * smoothstep(0.0, 0.16, mid) * alpha;
}
