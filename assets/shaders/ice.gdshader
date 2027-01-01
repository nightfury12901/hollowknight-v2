shader_type spatial;
// Ice as a thing: standing crystals, frozen falls, the sheets in the windows. Light seems to come from inside it; planes and
// bubbles sit below the surface at a second depth.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
#include "res://assets/shaders/snow_lies.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.03, 0.16, 0.26);
uniform vec3 thin : source_color = vec3(0.36, 0.72, 0.84);
uniform vec3 rim : source_color = vec3(0.80, 0.94, 1.0);
uniform vec3 heart : source_color = vec3(0.12, 0.62, 1.0);
uniform float gain = 0.35;
uniform float pulse = 0.0;
uniform float snow = 0.7;
uniform float cell = 1.0;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
float crack(vec2 p) { float a = vn(p); float b = vn(p * 2.1 + 5.0); return 1.0 - smoothstep(0.0, 0.055, abs(a * 0.65 + b * 0.35 - 0.5)); }
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float near_ = 1.0 - smoothstep(12.0, 60.0, length(CAMERA_POSITION_WORLD - wp));
	float nv = clamp(dot(n, v), 0.0, 1.0);
	vec3 ax = abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	float along = dot(wp, ax);
	vec2 p = vec2(along, wp.y) / cell;
	vec2 q = p - vec2(dot(v, ax), v.y) * 0.45 / max(nv, 0.35);      // below the surface
	float in1 = fbm(q * vec2(1.1, 0.5) + 3.0);
	float line_ = crack(q * vec2(0.8, 0.45)) * 0.7 + crack(p * vec2(1.7, 0.7) + 9.0) * 0.35;
	float bub = smoothstep(0.80, 0.90, vn(q * 7.0)) * smoothstep(0.5, 0.7, in1);
	vec3 c = mix(deep, thin, smoothstep(0.25, 0.85, in1 * 0.8 + (1.0 - nv) * 0.45));
	c = mix(c, rim, clamp(line_ * 0.38 + bub * 0.4, 0.0, 1.0));
	float fr = pow(1.0 - nv, 3.0);
	c = mix(c, rim, fr * 0.55);
	float s = snow_cover(wp, n, snow, in1);
	float beat = 1.0 + pulse * (0.5 + 0.5 * sin(TIME * 1.7 + wp.x * 0.2 + wp.y * 0.15)) * 0.8;
	EMISSION = heart * gain * beat * (0.25 + 0.9 * in1 * in1 + 0.8 * fr + line_ * 0.5) * (1.0 - s);
	ALBEDO = mix(c, snow_tone(wp), s);
	ROUGHNESS = mix(0.16 + 0.22 * in1 + 0.3 * (1.0 - near_), 0.9, s);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + (vec3(vn(p * 3.0), vn(p * 3.0 + 7.0), vn(p * 3.0 + 13.0)) - 0.5) * 0.28 * near_), 0.0)).xyz);
}
