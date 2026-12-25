shader_type spatial;
// Aetherion floors and decks: pale worn flagstones on level faces, coursed ashlar on upright ones,
// all in world space, so any deck, step or ramp built in code carries real stonework.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 base : source_color = vec3(0.50, 0.485, 0.45);
uniform vec3 warm : source_color = vec3(0.57, 0.52, 0.43);
uniform vec3 cool : source_color = vec3(0.37, 0.41, 0.46);
uniform vec3 deep_col : source_color = vec3(0.17, 0.16, 0.15);
uniform vec3 moss : source_color = vec3(0.21, 0.27, 0.12);
uniform float growth = 0.34;
uniform float gloss = 0.0;      // polished interior floors
uniform vec2 slab = vec2(1.9, 1.25);
uniform float open_air = 1.0;   // drifting cloud shadow, rain marks
uniform sampler2D worn_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn);
	bool flat_ = abs(n.y) > 0.6;
	bool xf = abs(n.x) > abs(n.z);
	vec2 uv = flat_ ? wp.xz : (xf ? wp.zy : wp.xy);
	vec3 s = slabs(uv, flat_ ? slab : vec2(1.25, 0.56));
	float big = fbm(wp.xz * 0.14 + wp.y * 0.1);
	vec3 c = mix(base, warm, smoothstep(0.35, 0.65, big));
	c = mix(c, cool, smoothstep(0.55, 0.75, fbm(uv * 0.5 + 9.0)) * 0.45);
	c *= 0.80 + 0.34 * s.x;
	// each slab is cut from a different part of the same bed
	vec2 cutv = uv + floor(vec2(s.x * 37.0, s.x * 91.0)) * 1.7;
	vec2 gx = dFdx(uv) / 3.4; vec2 gy = dFdy(uv) / 3.4;
	vec3 bed = textureGrad(worn_alb, cutv / 3.4, gx, gy).rgb;
	float g = dot(texture(grain_alb, uv / 1.3).rgb, vec3(0.33)) / max(dot(textureLod(grain_alb, uv / 1.3, 9.0).rgb, vec3(0.33)), 0.02);
	c *= clamp(mix(1.0, g, 0.35), 0.6, 1.35) * mix(1.0, clamp(dot(bed, vec3(0.33)) / 0.183, 0.3, 1.7), mix(0.55, 0.3, gloss));
	float crack = 1.0 - smoothstep(0.0, 0.02, abs(vn(uv * 0.55 + s.x * 23.0 + 0.35 * vn(uv * 3.0)) - 0.5));
	c *= 1.0 - 0.45 * crack * step(0.62, s.x) * (1.0 - gloss * 0.6);
	c *= 0.86 + 0.28 * fbm(uv * 2.6);
	c = mix(c, c * 1.22, s.z * 0.4);
	float green = growth * (flat_ ? 1.0 : 0.35) * smoothstep(0.50, 0.68, fbm(uv * 0.55 + 21.0) + s.y * 0.16);
	c = mix(c, deep_col, s.y * 0.85);
	c = mix(c, moss * (0.65 + 0.6 * vn(uv * 19.0)), green * (0.45 + 0.5 * s.y));
	if (!flat_) { c *= 1.0 - 0.25 * smoothstep(0.5, 0.8, fbm(vec2((wp.x + wp.z) * 1.4, wp.y * 0.13))); }
	ALBEDO = c * mix(1.0, cloud_shade(wp, TIME), open_air);
	ROUGHNESS = mix(0.9, 0.24 + 0.3 * fbm(uv * 1.7), gloss * (1.0 - s.y));
	SPECULAR = mix(0.35, 0.5, gloss);
	vec2 t = (textureGrad(worn_nrm, cutv / 3.4, gx, gy).xy * 2.0 - 1.0) * 0.55 + (texture(grain_nrm, uv / 1.3).xy * 2.0 - 1.0) * 0.5;
	vec3 tn = flat_ ? vec3(t.x, 0.0, -t.y) : (xf ? vec3(0.0, t.y, t.x) : vec3(t.x, t.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tn * mix(0.75, 0.10, gloss)), 0.0)).xyz);
}
