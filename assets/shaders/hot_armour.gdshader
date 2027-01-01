shader_type spatial;
// Laid over a man's plate: hot (it glows along its edges and seams), and after the water, black and cracked.
render_mode blend_mix, unshaded, depth_draw_never, shadows_disabled;
uniform float heat = 0.0;
uniform float crack = 0.0;
uniform float top = 1.95;      // metres; his face is above the collar and is left alone
uniform float collar = 1.52;
uniform sampler2D drawn : source_color, hint_default_black;      // a body with its own hot lines: only those take the heat
uniform float lines = 0.0;
varying vec3 op;
float h(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { op = VERTEX; VERTEX += NORMAL * 0.0015; }
void fragment() {
	float keep = 1.0 - smoothstep(collar - 0.06, collar + 0.05, op.y);
	float n = vn(op * 9.0) * 0.6 + vn(op * 23.0) * 0.4;
	float vein = 1.0 - smoothstep(0.0, 0.055, abs(vn(op * 6.5 + 3.0) - 0.5));
	vein = max(vein, (1.0 - smoothstep(0.0, 0.05, abs(vn(op * 13.0 + 11.0) - 0.5))) * 0.7);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.4);
	float body = smoothstep(0.32, 0.95, n * 0.7 + smoothstep(0.4, 1.4, op.y) * 0.28 + 0.12 * sin(TIME * 1.6 + op.y * 5.0));
	float g = heat * clamp(body * 0.30 + vein * (0.25 + 0.6 * body) + rim * 0.34, 0.0, 1.0) * keep;
	vec3 hot = mix(vec3(0.50, 0.035, 0.006), vec3(1.55, 0.50, 0.07), smoothstep(0.35, 1.0, g));
	if (lines > 0.5) {
		vec3 d = texture(drawn, UV).rgb;
		float on = smoothstep(0.10, 0.42, d.r - d.b) * smoothstep(0.16, 0.5, d.r);
		g = heat * clamp(on * (0.62 + 0.38 * body + 0.15 * sin(TIME * 2.3 + op.y * 7.0)) + rim * 0.22, 0.0, 1.0);
	}
	float bl = crack * keep * vein;
	ALBEDO = mix(vec3(0.004), hot, step(0.02, heat) * smoothstep(0.0, 0.2, g));
	ALPHA = clamp(max(g * 0.9, bl * 0.9), 0.0, 1.0);
}
