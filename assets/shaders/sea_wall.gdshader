shader_type spatial;
// The sea, standing up. Seen from inside the queen's court: light comes down through it, shapes go by in it.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform float fall = 0.0;          // 1: it has come down
uniform float near_ = 0.0;         // phase three: rougher, darker
varying vec2 q;
void vertex() {
	float an = atan(VERTEX.x, VERTEX.z);
	q = vec2(an * 34.0, VERTEX.y);
	float w = sin(an * 9.0 + TIME * 0.7) * 0.25 + sin(an * 23.0 - TIME * 1.1) * 0.16;
	VERTEX.xz *= 1.0 + (w * (0.6 + near_) + 0.4 * sin(VERTEX.y * 0.5 + TIME * 0.8 + an * 5.0)) * 0.010;
	VERTEX.y += w * 1.2 * smoothstep(0.35, 0.5, UV.y > 0.5 ? 0.0 : 1.0);
}
void fragment() {
	float t = TIME;
	float up = clamp((q.y + 14.0) / 28.0, 0.0, 1.0);
	vec2 p = q * 0.10;
	float n = vn(p + vec2(t * 0.05, t * 0.22)) * 0.6 + vn(p * 2.3 + vec2(-t * 0.09, t * 0.35)) * 0.4;
	float web = 1.0 - smoothstep(0.0, 0.09, abs(vn(p * 1.8 + n + vec2(0.0, t * 0.14)) - 0.5));
	float ray = pow(vn(vec2(q.x * 0.075 + q.y * 0.03, t * 0.05)), 2.0) * vn(vec2(q.x * 0.21, t * 0.07 + 5.0));
	vec3 c = mix(vec3(0.008, 0.045, 0.075), vec3(0.055, 0.25, 0.29), up * up);
	c += vec3(0.16, 0.36, 0.33) * ray * (0.35 + up) + web * vec3(0.03, 0.10, 0.10) * (0.3 + up);
	// something large and slow, going round
	float s = vn(vec2(q.x * 0.045 + t * 0.12, q.y * 0.11 + 3.0));
	c *= 1.0 - 0.45 * smoothstep(0.62, 0.74, s) * (1.0 - up * 0.6);
	// The rest of the city, standing out there in it: columns too large for anyone to have needed.
	float cell = q.x / 13.35;
	float id = floor(cell);
	float hx = fract(sin(id * 12.99) * 437.58);
	float cx = (fract(cell) - 0.5 - (hx - 0.5) * 0.4) * 13.35;
	float wd = mix(1.5, 3.1, fract(hx * 7.3)) * (1.0 + 0.07 * step(0.93, fract(q.y * 0.14 + hx)));
	float top = mix(0.55, 1.3, fract(hx * 3.7));
	float in_ = (1.0 - smoothstep(wd - 0.35, wd + 0.25, abs(cx) + 0.12 * n)) * (1.0 - smoothstep(top - 0.04, top, up + 0.05 * n)) * step(0.25, hx);
	float flute = 0.5 + 0.5 * cos(asin(clamp(cx / wd, -0.99, 0.99)) * 13.0);
	float lit = smoothstep(-wd, wd, cx);
	vec3 stone = mix(c * 0.42, c * 0.85 + vec3(0.012, 0.045, 0.045), lit * 0.7 + 0.3 * flute);
	c = mix(c, stone, in_ * 0.80);
	float lip = smoothstep(0.90, 1.0, up + 0.05 * n) + smoothstep(0.055, 0.0, up - 0.02 * n);
	c = mix(c, vec3(0.62, 0.80, 0.78), lip * 0.65 * (0.5 + 0.5 * n));
	c *= 1.0 - 0.35 * near_;
	ALBEDO = c;
	ALPHA = 1.0;
}
