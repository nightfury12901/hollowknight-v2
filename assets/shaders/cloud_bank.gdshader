shader_type spatial;
// Towers of cloud standing round the horizon, seen from inside a tall ring. They carry the evening sun on
// one side and gather, bruise-dark, behind the Crown.
render_mode blend_mix, unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 lit : source_color = vec3(1.0, 0.90, 0.76);
uniform vec3 shade : source_color = vec3(0.50, 0.58, 0.72);
uniform vec3 storm : source_color = vec3(0.30, 0.31, 0.45);
uniform float seed = 0.0;
uniform float rise = 1.0;
uniform float dusk = 0.0;         // a boss has shut the sky (boss_mood.gd)
uniform float dusk_flash = 0.0;
varying vec3 op;
void vertex() { op = VERTEX; }
float puff(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); float d = 1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y)); vec2 q = g + vec2(hash(i + g + seed), hash(i + g + 41.7 + seed)) - f; d = min(d, dot(q, q));
	}
	return 1.0 - d;
}
float heap(vec2 p) { p += (vec2(vn(p * 1.4 + seed), vn(p * 1.4 + 9.0)) - 0.5) * 0.7; return puff(p) * 0.6 + puff(p * 2.7 + 3.0) * 0.27 + puff(p * 6.1 + 8.0) * 0.13; }
void fragment() {
	float a = atan(op.z, op.x);
	float r = length(op.xz);
	vec2 q = vec2(a * 9.0 + TIME * 0.0010, op.y / r * 9.0);
	vec2 c = vec2(cos(a), sin(a));
	float mass = smoothstep(0.30, 0.72, fbm(c * 2.6 + seed)) * 0.75 + 0.25 * fbm(c * 8.0 + seed);
	float east = smoothstep(0.55, 1.0, c.x);
	mass = max(mass, east * 0.95) * rise;
	float h = heap(q * 1.25);
	float top = mass * 2.1 - 0.25;                 // height of the heads here, in the same measure as q.y
	float body = top - q.y + (h - 0.62) * 1.5;
	float al = smoothstep(0.0, 0.16, body);
	vec2 s = vec2(sin(atan(0.7, -0.7) - a) * 0.22, 0.16);
	float l = clamp((h - heap(q * 1.25 + s)) * 2.2 + 0.50 + 0.25 * smoothstep(1.2, 0.0, body), 0.0, 1.0);
	vec3 col = mix(shade, lit, smoothstep(0.2, 0.85, l));
	col = mix(col, mix(storm, storm * 1.9 + 0.06, l), east * 0.75 * smoothstep(0.0, 0.9, body + 0.3));
	col = mix(vec3(0.80, 0.82, 0.86), col, smoothstep(-0.5, 0.9, q.y) * 0.72);      // thinned by the miles of air
	ALBEDO = mix(col, vec3(dot(col, vec3(0.3, 0.55, 0.15))) * vec3(0.20, 0.25, 0.34) * (1.0 + 2.0 * dusk_flash), dusk);
	ALPHA = al * 0.92;
}
