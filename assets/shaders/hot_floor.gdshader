shader_type spatial;
// Stone that has been struck too hot to stand on: it splits, the splits are lit from below, and it cools from the rim in.
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
uniform float k = 1.0;          // 1 white-hot .. 0 cold and gone
uniform float seed = 0.0;
uniform float square = 0.0;     // 1 a lane, 0 a round
uniform vec2 size = vec2(4.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float cell(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); float d = length(o + vec2(h(i + o), h(i + o + 17.3)) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return b - a; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0, w = (UV - 0.5) * size + seed;
	float d = mix(length(p), max(abs(p.x), abs(p.y) * 0.96), square) + (vn(w * 1.6) - 0.5) * 0.34;
	float in_ = 1.0 - smoothstep(0.62, 0.96, d);
	float cr = 1.0 - smoothstep(0.0, 0.05 + 0.13 * k, cell(w * 1.15 + vn(w * 2.0) * 0.5));
	float heat = k * in_ * (0.55 + 0.45 * vn(w * 0.8 - TIME * 0.25));
	vec3 c = mix(vec3(0.012, 0.008, 0.008), vec3(0.42, 0.035, 0.006), smoothstep(0.1, 0.75, heat));
	c = mix(c, mix(vec3(0.9, 0.10, 0.012), vec3(1.5, 0.52, 0.09), heat), cr * smoothstep(0.02, 0.4, heat));
	ALBEDO = c;
	ALPHA = in_ * smoothstep(0.0, 0.22, k) * (0.78 + 0.22 * cr);
}
