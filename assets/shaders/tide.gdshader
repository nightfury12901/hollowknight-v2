shader_type spatial;
// The Drowned Kingdom's water: dark and slow, clear at your feet, the sky lying on it. Works without a screen or depth texture.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.010, 0.050, 0.062);
uniform vec3 shallow : source_color = vec3(0.055, 0.20, 0.205);
uniform vec3 sky : source_color = vec3(0.33, 0.41, 0.44);
uniform vec2 flow = vec2(0.0);
uniform float calm = 1.25;
uniform float clear = 0.72;        // how much of the bed shows straight down
uniform float glow = 0.0;
uniform sampler2D bed_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 bed_at = vec4(0.0);
uniform float knows = 0.0;          // 1 = bed_tex says how deep it is here
uniform vec3 high : source_color = vec3(0.16, 0.27, 0.32);      // the sky overhead, darker than the sky at the edge
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hgt(vec2 p) { float t = TIME * 0.5; return vn(p * 0.22 + vec2(t * 0.25, t * 0.17)) * 0.7 + vn(p * 0.61 - vec2(t * 0.3, t * 0.12)) * 0.24 + vn(p * 1.7 + vec2(-t * 0.5, t * 0.45)) * 0.06; }
void fragment() {
	vec2 p = wp.xz - flow * TIME;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float e = 0.08 + dist * 0.004;
	float h = hgt(p);
	vec2 g = vec2(hgt(p + vec2(e, 0.0)) - h, hgt(p + vec2(0.0, e)) - h) / e;
	g *= 0.42 * calm / (1.0 + dist * 0.022);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));
	vec3 vd = normalize(CAMERA_POSITION_WORLD - wp);
	bool under = vd.y < 0.0;
	float f = pow(1.0 - clamp(abs(dot(vd, n)), 0.0, 1.0), 4.0);
	vec3 c = mix(deep, shallow, smoothstep(0.35, 0.75, h) * 0.6);
	float deepness = 6.0;
	vec2 buv = (wp.xz - bed_at.xy) * bed_at.zw;
	bool mapped = knows > 0.5 && buv.x > 0.0 && buv.x < 1.0 && buv.y > 0.0 && buv.y < 1.0;
	if (mapped) deepness = wp.y - texture(bed_tex, buv).r;
	else if (knows > 0.5) deepness = 20.0;
	c = mix(c, shallow * vec3(1.25, 1.35, 1.15), exp(-max(deepness, 0.0) * 0.55) * 0.55);
	c = mix(c, deep * 0.75, smoothstep(5.0, 16.0, deepness) * 0.6);
	vec3 rd = reflect(-vd, n);
	vec3 up = mix(sky * vec3(1.12, 1.02, 0.90), high, smoothstep(0.0, 0.45, abs(rd.y)));
	c = mix(c, up, clamp(f * 1.1 + 0.04, 0.0, 1.0) * 0.80);
	float surf = 0.0;
	if (mapped && !under) {
		float wob = vn(p * 0.55 + TIME * 0.10) - 0.5;
		float ln = sin(deepness * 5.2 + wob * 5.0 - TIME * 1.1);
		surf = smoothstep(0.55, 1.0, ln) * (1.0 - smoothstep(0.1, 1.5, deepness)) * smoothstep(0.35, 0.6, vn(p * 1.9 + TIME * 0.2));
		surf = max(surf, (1.0 - smoothstep(0.02, 0.22 + 0.16 * wob, deepness)) * 0.8) * smoothstep(0.25, 0.62, vn(p * 4.3 - TIME * 0.15));
		float bd = texture(bed_tex, buv).r;      // only where the land comes up through it, not over a flat street
		surf *= smoothstep(0.35, 1.1, max(abs(texture(bed_tex, buv + vec2(bed_at.z * 1.5, 0.0)).r - bd), abs(texture(bed_tex, buv + vec2(0.0, bed_at.w * 1.5)).r - bd)));
		surf *= exp(-dist * 0.010);
		c = mix(c, vec3(0.62, 0.68, 0.66), surf * 0.7);
	}
	float foam = smoothstep(0.86, 0.97, h + 0.12 * vn(p * 3.0)) * 0.12 * exp(-dist * 0.03);
	c += foam * vec3(0.5, 0.6, 0.6);
	// moonlit thread between ripples
	float web = 1.0 - smoothstep(0.0, 0.10, abs(vn(p * 0.9 + g * 2.0 + TIME * 0.12) - 0.5));
	c += web * exp(-dist * 0.05) * 0.030 * vec3(0.5, 0.9, 0.85);
	ALBEDO = c;
	EMISSION = shallow * glow * (0.4 + web);
	if (under) {      // from below: a bright ceiling, and only straight up does the sky come through
		ALBEDO = mix(shallow * 1.5, sky, 0.35) * (0.55 + 0.6 * h);
		EMISSION += shallow * (0.10 + web * 0.35);
	}
	ALPHA = under ? mix(0.62, 0.97, smoothstep(0.75, 0.15, abs(vd.y))) : clamp(max(mix(1.0 - clear * exp(-dist * 0.035) * exp(-max(deepness - 1.0, 0.0) * 0.06), 1.0, f), surf), 0.0, 1.0);
	ROUGHNESS = 0.17 + 0.10 * clamp(dist / 90.0, 0.0, 1.0);
	SPECULAR = 0.24;
	NORMAL = normalize((VIEW_MATRIX * vec4(under ? -n : n, 0.0)).xyz);
}
