shader_type spatial;
// A knot of dark smoke with a violet coal in it. A card that turns to the lens; the smoke is pulled down behind it.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float seed = 0.0;
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: neighbours always agree
	uint n = (q.x ^ q.y) * 1597334673u;
	return float((n >> 8u) & 0xffffu) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], vec4(0.0, 1.0, 0.0, 0.0), INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.36)) * 2.0;
	float t = TIME * 1.1 + seed * 7.0;
	vec2 q = p;
	q.x += (vn(vec2(p.x * 2.0 + seed, p.y * 2.2 - t)) - 0.5) * 0.55 * (0.35 + max(p.y, 0.0));
	float r = length(q * vec2(1.0, q.y > 0.0 ? 0.52 : 1.15));
	float n = vn(q * 4.2 + vec2(seed, -t * 1.6)) * 0.6 + vn(q * 9.0 + vec2(-seed, -t * 2.6)) * 0.4;
	float smoke = smoothstep(0.62, 0.12, r + (n - 0.5) * 0.45);
	float coal = smoothstep(0.17, 0.0, length(p) + (n - 0.5) * 0.10);
	float rim = smoothstep(0.42, 0.18, r) * smoothstep(0.45, 0.75, n);
	ALBEDO = mix(vec3(0.018, 0.010, 0.030) + vec3(0.32, 0.13, 0.62) * rim, vec3(1.5, 0.95, 2.1), coal);
	ALPHA = clamp(smoke * 0.88 + coal, 0.0, 1.0);
}
