shader_type spatial;
// A mountain's smoke: a standing column of rolling cloud, lit from under.
render_mode blend_mix, unshaded, cull_back, depth_draw_never, shadows_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 dark : source_color = vec3(0.055, 0.048, 0.052);
uniform vec3 lit : source_color = vec3(0.30, 0.22, 0.20);
uniform vec3 fire : source_color = vec3(1.0, 0.24, 0.05);
uniform float seed = 0.0;
uniform float thin = 0.96;
uniform float bend = 0.0;
varying vec3 vn_; varying vec3 vd;
void vertex() { VERTEX.x += bend * (sin(VERTEX.y * 0.35 - TIME * 0.7 + seed) * 0.5 + sin(VERTEX.y * 0.8 - TIME * 1.3 + seed) * 0.18) * (1.0 - UV.y); vn_ = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vd = normalize((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); }
void fragment() {
	vec2 u = vec2(UV.x * 9.0, UV.y * 5.5);
	float t = TIME * 0.035;
	float a = fbm(u * vec2(1.0, 0.8) + vec2(seed, t * 3.0 + seed));
	float b = fbm(u * 2.3 + a * 2.2 + vec2(0.0, t * 7.0));
	float edge = abs(dot(normalize(vn_), normalize(vd)));
	float body = smoothstep(0.10, 0.62, edge + (b - 0.5) * 0.75);
	vec3 c = mix(dark, lit, smoothstep(0.42, 0.75, b));
	float up = 1.0 - UV.y;
	c += fire * smoothstep(0.62, 1.0, UV.y) * smoothstep(0.35, 0.7, 1.0 - b) * 0.9;
	ALBEDO = c;
	ALPHA = body * smoothstep(0.0, 0.35, UV.y) * thin * mix(1.0, UV.y, bend * 0.7);
}
