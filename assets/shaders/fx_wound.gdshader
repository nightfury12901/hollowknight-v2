shader_type spatial;
// An open wound on the Warden, drawn on its own hide: a torn slit along the neck with the light it holds showing through,
// and thinner splits running out of it. `p` is where, `along` the way it runs, `out_` the way it faces (all world).
render_mode blend_mix, depth_draw_never, cull_back, unshaded;
uniform vec3 p;
uniform vec3 along = vec3(0.0, 0.0, 1.0);
uniform vec3 out_ = vec3(0.0, 1.0, 0.0);
uniform float open = 0.0;      // how far it gapes
uniform float heat = 0.0;      // how brightly it burns
uniform float size = 1.0;
varying vec3 world;
float h(vec2 q) { return fract(sin(dot(q, vec2(41.3, 289.1))) * 43758.5); }
float noise(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.003;
}
void fragment() {
	vec3 d = world - p;
	vec3 side = normalize(cross(along, out_));
	vec2 q = vec2(dot(d, along), dot(d, side)) / size;
	float deep = dot(d, out_);
	if (open < 0.01 || abs(q.x) > 1.5 || abs(q.y) > 1.0 || deep < -1.1 || deep > 0.42) discard;
	float ragged = (noise(q * vec2(5.0, 2.0) + 3.0) - 0.5) * 0.16 + (noise(q * vec2(17.0, 7.0)) - 0.5) * 0.06;
	float taper = sqrt(max(0.0, 1.0 - q.x * q.x / 0.81));
	float half_ = 0.21 * open * taper;
	float slit = half_ - abs(q.y + ragged * 0.8);
	float crack = 1.0;      // splits
	for (int i = 0; i < 6; i++) {
		float x0 = -0.66 + 0.27 * float(i);
		float sgn = i % 2 == 0 ? 1.0 : -1.0;
		float run = q.y * sgn;
		float at = x0 + run * (0.35 * sin(float(i) * 2.3)) + (noise(vec2(q.y * 9.0, float(i))) - 0.5) * 0.14;
		float reach = 0.42 + 0.2 * h(vec2(float(i), 2.0));
		if (run > 0.0 && run < reach) crack = min(crack, abs(q.x - at) / (0.032 * (1.0 - run / reach) + 0.003));
	}
	float inside = smoothstep(0.0, 0.03, slit);
	float lip = smoothstep(-0.10, 0.0, slit) * (1.0 - inside);
	float split = (1.0 - smoothstep(0.6, 1.0, crack)) * open;
	float glow = smoothstep(0.0, max(0.02, half_ * 0.9), slit);
	float beat = 0.82 + 0.18 * sin(TIME * 7.0) + 0.12 * (noise(q * 8.0 + TIME * 1.7) - 0.5);
	vec3 meat = mix(vec3(0.16, 0.02, 0.01), vec3(0.42, 0.06, 0.02), noise(q * 12.0));
	vec3 hot = mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.80, 0.36), glow * glow) * (0.8 + 2.4 * glow);
	vec3 col = mix(vec3(0.045, 0.012, 0.01), mix(meat, hot, heat * (0.35 + 0.65 * glow) * beat), inside);
	col = mix(col, vec3(1.0, 0.36, 0.06) * 1.5 * beat, split * heat * (1.0 - inside));
	float halo = heat * open * 0.30 * smoothstep(0.75, 0.0, length(vec2(q.x * 0.62, q.y))) * beat;
	float a = max(max(inside, lip * 0.85), split);
	ALBEDO = mix(vec3(1.0, 0.33, 0.05), col, clamp(a / max(a + halo, 0.001), 0.0, 1.0));
	ALPHA = clamp(a + halo, 0.0, 1.0);
}
