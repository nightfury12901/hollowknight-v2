shader_type spatial;
// Ilyra's light as a thing with a shape. mode 0: a crescent that rolls along the floor; 1: a shell that bursts outward;
// 2: a pillar that comes down; 3: what gathers at the head of the glaive.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform int mode = 0;
uniform vec4 core : source_color = vec4(1.0, 0.93, 0.74, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.60, 0.18, 1.0);
uniform float power = 1.0;
uniform float seed = 0.0;
varying vec2 uv_;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float ns(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fb(vec2 p) { return ns(p) * 0.55 + ns(p * 2.3 + 7.1) * 0.3 + ns(p * 5.1 + 3.7) * 0.15; }
void vertex() { uv_ = UV; }
void fragment() {
	float f = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float k = 0.0; float hot = 0.0;
	if (mode == 0) {       // uv: across, up
		float y = uv_.y; float x = abs(uv_.x * 2.0 - 1.0);
		float flame = fb(vec2(uv_.x * 11.0 + seed, y * 1.8 - TIME * 4.0));
		float top = (1.0 - x * x) * (0.25 + 1.0 * flame);
		float body = smoothstep(top, top * 0.5, y);
		float tongue = smoothstep(0.34, 0.68, fb(vec2(uv_.x * 20.0 - seed, y * 1.3 - TIME * 5.5)));
		float edge = smoothstep(0.10, 0.0, abs(y - top * 0.75));
		k = body * (0.10 + 0.75 * tongue) * (0.35 + 0.65 * (1.0 - y)) + edge * body * 0.5 + smoothstep(0.07, 0.0, y) * 0.9;
		k *= smoothstep(1.0, 0.6, x);
		hot = smoothstep(0.10, 0.0, y) + tongue * 0.45 * (1.0 - y);
	} else if (mode == 1) {
		float r = pow(1.0 - f, 1.6);
		float v = fb(vec2(uv_.x * 34.0 + seed, uv_.y * 7.0 - TIME * 1.5));
		float torn = smoothstep(0.50, 0.72, v);
		k = torn * (0.12 + 1.5 * r);
		hot = torn * r;
	} else if (mode == 2) {
		float v = fb(vec2(uv_.x * 8.0 + seed, uv_.y * 5.0 + TIME * 7.0));
		k = pow(f, 1.6) * (0.45 + 0.8 * v) * smoothstep(0.0, 0.5, uv_.y) ;
		hot = pow(f, 4.0);
	} else {
		float v = fb(uv_ * vec2(7.0, 5.0) + vec2(TIME * 1.7, -TIME * 2.2) + seed);
		k = pow(f, 1.3) * (0.5 + v) + pow(f, 6.0) * 1.6;
		hot = pow(f, 3.0);
	}
	ALBEDO = mix(rim.rgb, core.rgb, clamp(hot, 0.0, 1.0)) * k * power;
}
