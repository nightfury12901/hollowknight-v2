shader_type spatial;
// The ground of Ashen Reach and the Drowned Kingdom: the scanned rock in each land's colours, laid slabs where people paved it.
// COLOR: R paving, G heat (ash) or silt (sea), B soot or weed.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
#include "res://assets/shaders/sea_light.gdshaderinc"
#include "res://assets/shaders/snow_lies.gdshaderinc"
// The laptop renderer adds and multiplies in display colours, not in light: a gain has to be its own root there.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
const float GAIN = 1.30;
#define LIGHT(c) pow(c, vec3(2.2))      // a picture as light, which is what the numbers below were measured in
#else
const float GAIN = 1.9;
#define LIGHT(c) (c)
#endif
uniform float winter = 0.0;        // 1 = the Expanse: snow lies on it, COLOR.g is bare ice, COLOR.b where the wind has it thin
uniform float cave = 0.0;          // 1 = the Depths: no ash, no snow, damp
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D soil_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tile_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float near_rock = 0.0;     // 1 = near_a and near_n are a scan of split rock, seen when he stands before it
uniform sampler2D near_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D near_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float drifted = 0.0;       // 1 = near_a and near_n are a scan of lying snow instead (one pair: the laptop renderer has few places for pictures)
uniform float tiles = 0.0;         // 1 = the road is laid with the scanned stone in tile_a
uniform float tile_m = 2.6;
uniform float ash_ = 1.0;        // how much ash has come down
uniform float scan = 0.0;          // how much of the soil scan's own colour is kept
uniform float fire_y = -1000.0;    // lava lies at this height, and lights the rock over it
uniform float sea = 0.0;           // 0 ash and lava, 1 the drowned coast
uniform float prop = 0.0;          // loose rock: no masks
uniform float level = -100.0;      // the tide: rock below it is dark and wet
uniform float snow = 0.0;          // ash gone cold, and the first snow on it
uniform vec3 dark : source_color = vec3(0.030, 0.028, 0.030);
uniform vec3 mid : source_color = vec3(0.085, 0.076, 0.074);
uniform vec3 lit : source_color = vec3(0.20, 0.165, 0.145);
uniform vec3 dust : source_color = vec3(0.17, 0.155, 0.15);
uniform vec3 pave : source_color = vec3(0.12, 0.112, 0.11);
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); vc = COLOR; if (prop > 0.5) vc = vec4(0.0); }
float cells(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); float d = length(o + vec2(hash(i + o), hash(i + o + 17.3)) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return b - a; }
// Loose stones: xy = which way the nearest one's side leans, z = its height, w = its own shade.
vec4 gravel(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0; vec2 v = vec2(0.0); float id = 0.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 q = o + 0.5 + 0.36 * (vec2(hash(i + o), hash(i + o + 17.3)) * 2.0 - 1.0) - f; float s = 0.22 + 0.26 * hash(i + o + 5.0); float d = length(q) / s; if (d < a) { a = d; v = q / s; id = hash(i + o + 9.0); } } float h = 1.0 - smoothstep(0.55, 1.0, a); return vec4(-v * smoothstep(0.25, 0.9, a) * step(a, 1.0), h, id); }
void fragment() {
	vec3 n = normalize(wn);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec3 w = pow(abs(n), vec3(5.0)); w /= w.x + w.y + w.z;
	vec2 ux = vec2(-wp.z * sign(n.x), -wp.y), uz = vec2(wp.x * sign(n.z), -wp.y);
	const float T = 13.0;
	vec3 r = texture(rock_a, ux / T).rgb * w.x + texture(rock_a, uz / T).rgb * w.z + texture(rock_a, wp.xz / T).rgb * w.y;
	vec3 r2 = texture(rock_a, ux / 47.0).rgb * w.x + texture(rock_a, uz / 47.0).rgb * w.z + texture(rock_a, wp.xz / 47.0).rgb * w.y;
	if (winter > 0.5) { r = LIGHT(r); r2 = LIGHT(r2); }
	float g = dot(r, vec3(0.33)) / 0.182, g2 = dot(r2, vec3(0.33)) / 0.182;
	float v = clamp(g * 0.62 + g2 * 0.45, 0.0, 2.2);
	if (dist < 40.0) { vec3 d = texture(rock_a, ux / 3.1).rgb * w.x + texture(rock_a, uz / 3.1).rgb * w.z + texture(rock_a, wp.xz / 3.1).rgb * w.y; if (winter > 0.5) d = LIGHT(d); v *= mix(1.0, clamp(dot(d, vec3(0.33)) / 0.182, 0.4, 1.7), 0.6 * (1.0 - smoothstep(12.0, 40.0, dist))); }
	float macro = fbm(wp.xz * 0.03 + wp.y * 0.02);
	vec3 rock = mix(dark, mid, smoothstep(0.35, 1.0, v));
	rock = mix(rock, lit, smoothstep(0.95, 1.7, v + (macro - 0.5) * 0.9));
	// columns: basalt cools in posts
	float along = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	float post = 0.0;
	if (sea < 0.5 && winter < 0.5 && n.y < 0.6) {
		// Posts of unlike breadth that lean, break off and give way to plain rock: never a ruled curtain.
		float c = along * 0.52 + vn(vec2(along * 0.33, wp.y * 0.11)) * 2.6 + (vn(vec2(along * 1.3, wp.y * 0.35)) - 0.5) * 0.7;
		float f = abs(fract(c) - 0.5);
		float where = smoothstep(0.46, 0.66, fbm(wp.xz * 0.05 + 30.0 + wp.y * 0.03)) * smoothstep(0.30, 0.62, vn(vec2(floor(c) * 3.1, wp.y * 0.22)));
		post = smoothstep(0.44, 0.5, f) * where;
		rock *= mix(1.0, 0.82 + 0.36 * hash(vec2(floor(c), 3.0)), where) * (1.0 - 0.55 * post);
	}
	if (sea < 0.5) rock = rock * GAIN + lit * 0.10 * smoothstep(0.9, 1.5, v);      // black rock still has a shape in the half dark
	if (sea > 0.5) { float bed = fbm(vec2(wp.y * 0.35 + macro * 4.0, 3.0)); rock *= 0.72 + 0.6 * bed; }
	vec3 nt = (texture(rock_an, ux / T).xyz * w.x + texture(rock_an, uz / T).xyz * w.z + texture(rock_an, wp.xz / T).xyz * w.y) * 2.0 - 1.0;
	if (near_rock > 0.5 && dist < 45.0) {
		float nk = 1.0 - smoothstep(14.0, 45.0, dist);
		vec3 na = texture(near_a, ux / 4.2).rgb * w.x + texture(near_a, uz / 4.2).rgb * w.z + texture(near_a, wp.xz / 4.2).rgb * w.y;
		rock *= mix(1.0, clamp(dot(LIGHT(na), vec3(0.33)) / 0.034, 0.35, 1.8), 0.7 * nk);
		nt += ((texture(near_n, ux / 4.2).xyz * w.x + texture(near_n, uz / 4.2).xyz * w.z + texture(near_n, wp.xz / 4.2).xyz * w.y) * 2.0 - 1.0) * vec3(0.9, 0.9, 0.0) * nk;
	}
	// what lies on level ground
	float flat_ = smoothstep(0.62, 0.86, n.y + (macro - 0.5) * 0.16);
	vec3 so = texture(soil, wp.xz / 3.0).rgb;
	float sg = clamp(dot(so, vec3(0.33)) / max(dot(textureLod(soil, wp.xz / 3.0, 8.0).rgb, vec3(0.33)), 0.01), 0.3, 1.9);
	vec3 top = dust * (0.55 + 0.45 * sg) * (0.75 + 0.5 * fbm(wp.xz * 0.21));
	if (sea < 0.5) { top = mix(top, dark * 1.3 * sg, vc.b * 0.75 * smoothstep(0.35, 0.6, fbm(wp.xz * 0.5 + 5.0))); }
	else { top = mix(top, vec3(0.035, 0.075, 0.055) * (0.6 + 0.8 * sg), vc.b * 0.8); }
	top = mix(top, so * (0.45 + 0.4 * macro), scan);
	if (scan > 0.0 && sea < 0.5) top = mix(top, dust * 2.4 * (0.6 + 0.5 * sg), 0.55 * smoothstep(0.56, 0.80, fbm(wp.xz * vec2(0.055, 0.11) + 3.0)));      // where the wind has laid the pale ash
	vec3 c = mix(rock, top, flat_ * 0.92);
	vec2 sn = (texture(soil_n, wp.xz / 3.0).xy * 2.0 - 1.0);
	// slabs
	float pv = smoothstep(0.22, 0.42, vc.r + (fbm(wp.xz * 0.9) - 0.5) * 0.42) * step(0.75, n.y);
	vec3 s = slabs(wp.xz, vec2(1.7, 1.15));
	vec3 pc = pave * (0.45 + 0.95 * s.x) * (0.62 + 0.45 * sg) * (0.8 + 0.4 * fbm(wp.xz * 2.4));
	pc = mix(pc, dark * 0.45, s.y * 0.92); pc += pave * s.z * 0.55;
	pc = mix(pc, top * 0.8, smoothstep(0.55, 0.75, fbm(wp.xz * 0.35 + 8.0)) * 0.4 * (1.0 - s.y));
	vec3 tnr = vec3(0.0, 0.0, 1.0);
	if (tiles > 0.5) {
		vec3 ta = texture(tile_a, wp.xz / tile_m).rgb;
		tnr = texture(tile_n, wp.xz / tile_m).xyz * 2.0 - 1.0;
		pc = ta * pave * (0.62 + 0.7 * fbm(wp.xz * 0.33));
		pc = mix(pc, top * 0.9, smoothstep(0.52, 0.74, fbm(wp.xz * 0.27 + 8.0)) * 0.55 * smoothstep(0.02, 0.12, dot(ta, vec3(0.33))));
	}
	c = mix(c, pc, pv);
	if (sea < 0.5 && snow < 0.01 && winter < 0.5 && cave < 0.5) {          // ash: a skin of it everywhere, lodged in the joints, and in long drifts across the wind
		float drift = fbm(wp.xz * vec2(0.075, 0.20) + 21.0) * 0.72 + fbm(wp.xz * 0.9 + 3.0) * 0.28;
		float lie = smoothstep(0.80, 0.97, n.y);
		float thick_ = smoothstep(0.47, 0.64, drift);
		vec3 ash = dust * 1.9 * (0.62 + 0.30 * sg + 0.22 * fbm(wp.xz * 3.4));
		float joint = tiles > 0.5 ? smoothstep(0.10, 0.02, dot(texture(tile_a, wp.xz / tile_m).rgb, vec3(0.33))) : 0.0;
		c = mix(c, ash, lie * clamp(thick_ * 0.82 + 0.10 + joint * 0.35, 0.0, 0.9) * ash_);
	}
	vec4 gr = vec4(0.0);
	if (dist < 34.0 && flat_ > 0.2 && winter < 0.5) {
		float k = (1.0 - smoothstep(16.0, 34.0, dist)) * flat_ * (1.0 - pv * 0.85);
		vec4 g1 = gravel(wp.xz * 2.1), g3 = gravel(wp.xz * 6.0 + 4.0);
		float w1 = g1.z * smoothstep(0.34, 0.52, fbm(wp.xz * 0.55 + 3.0)), w3 = g3.z * smoothstep(0.20, 0.45, fbm(wp.xz * 0.8 + 11.0));
		c = mix(c, mix(dark, lit, g3.w) * (0.75 + 0.4 * sg), w3 * k * 0.75); c = mix(c, mix(dark, lit * 1.1, g1.w) * (0.8 + 0.3 * sg), w1 * k * 0.9);
		gr.xy = (g3.xy * w3 * (1.0 - w1) + g1.xy * w1 * 1.2) * k; gr.z = max(w1, w3 * 0.6) * k;
	}
	float rough = mix(0.92, 0.72, pv);
	vec3 em = vec3(0.0);
	if (sea < 0.5 && winter < 0.5 && cave < 0.5 && vc.g > 0.03) {          // the ground near the lava is split, and the splits are lit from below
		float cr = 1.0 - smoothstep(0.0, 0.10, cells(wp.xz * 0.34 + vec2(vn(wp.xz * 0.6) * 0.6)));
		float cr2 = 1.0 - smoothstep(0.0, 0.05, cells(wp.xz * 0.9 + 4.0));
		float h = smoothstep(0.25, 1.0, vc.g) * (0.6 + 0.4 * sin(TIME * 0.8 + macro * 20.0));
		em = vec3(1.0, 0.20, 0.025) * (cr * 1.7 + cr2 * cr * 1.4) * h * h * (0.35 + 0.65 * vn(wp.xz * 0.3 + TIME * 0.05)) * (1.0 - pv);
		c = mix(c, dark, vc.g * 0.5);
	}
	if (sea > 0.5) {
		float wet = 1.0 - smoothstep(level + 0.15, level + 1.6 + macro, wp.y);
		c = mix(c, c * vec3(0.42, 0.52, 0.52), wet); rough = mix(rough, 0.42, wet * 0.8);
		float bar = smoothstep(0.62, 0.8, fbm(wp.xz * 5.0 + wp.y * 3.0)) * wet * (1.0 - flat_);
		c = mix(c, vec3(0.30, 0.32, 0.28), bar * 0.45);
		em += (c + 0.02) * vec3(0.75, 1.0, 0.88) * sea_net(wp, n.y, level);
	}
	if (snow > 0.0) c = mix(c, vec3(0.55, 0.58, 0.64), snow * smoothstep(0.6, 0.9, n.y) * smoothstep(0.35, 0.7, fbm(wp.xz * 0.4) + snow * 0.3));
	if (fire_y > -999.0) {
		float up = 1.0 - smoothstep(0.0, 30.0, wp.y - fire_y);
		em += (c + 0.010) * vec3(1.0, 0.23, 0.045) * up * up * step(fire_y - 3.0, wp.y) * (0.20 + 0.80 * (1.0 - max(n.y, 0.0))) * 7.0 * (0.88 + 0.12 * sin(TIME * 0.7 + macro * 12.0));
	}
	float white = 0.0; float gl = 0.0; vec3 wv = vec3(0.0);
	if (winter > 0.5) {
		float strata = fbm(vec2(along * 0.05, wp.y * 0.24) + macro);
		c = mix(c, vec3(0.055, 0.15, 0.235) * (0.6 + 0.9 * strata), smoothstep(0.50, 0.72, fbm(wp.xz * 0.035 + wp.y * 0.05 + 7.0)) * (1.0 - flat_) * 0.55);      // old ice in the cliffs
		white = snow_cover(wp, n, 1.0, clamp(v * 0.5, 0.0, 1.0));
		white = max(white, rime(wp, n, along) * 0.22 * (1.0 - flat_));
		white *= 1.0 - 0.72 * vc.b * smoothstep(0.42, 0.62, fbm(wp.xz * 0.6 + 2.0));
		white *= 1.0 - pv * (0.35 + 0.55 * smoothstep(0.42, 0.62, fbm(wp.xz * 0.33 + 1.0)));
		white *= 1.0 - gr.z * 0.6;
		vec3 sc = snow_tone(wp);
		float rip = fbm(wp.xz * vec2(1.3, 3.1) + vn(wp.xz * 0.3) * 3.0);
		wv = vec3(vn(wp.xz * vec2(1.3, 3.1) + 0.35) - vn(wp.xz * vec2(1.3, 3.1) - 0.35), 0.0, rip - 0.5) * 0.35 * (1.0 - smoothstep(20.0, 70.0, dist));
		sc *= 0.90 + 0.20 * rip;
		if (drifted > 0.5) {
			float near_ = 1.0 - smoothstep(18.0, 60.0, dist);
			vec2 a2 = texture(near_n, wp.xz / 3.4).xy * 2.0 - 1.0, b2 = texture(near_n, wp.zx / 11.0).xy * 2.0 - 1.0;
			wv += vec3(a2.x + b2.y, 0.0, a2.y + b2.x) * 0.9 * near_;
			sc *= mix(1.0, clamp(dot(LIGHT(texture(near_a, wp.xz / 3.4).rgb), vec3(0.33)) / 0.44, 0.55, 1.15), 0.6 * near_);
		}
		c = mix(c, sc, white);
		rough = mix(rough, 0.88, white);
		gl = smoothstep(0.35, 0.65, vc.g + (fbm(wp.xz * 0.22) - 0.5) * 0.5) * step(0.9, n.y);      // the lake
		if (gl > 0.0) {
			vec3 vw = normalize(CAMERA_POSITION_WORLD - wp);
			vec2 q = wp.xz - vw.xz / max(vw.y, 0.25) * 0.55;
			float a1 = fbm(q * 0.10 + 2.0);
			float ck = 1.0 - smoothstep(0.0, 0.030, cells(q * 0.16 + vn(q * 0.4) * 0.5));
			float ck2 = 1.0 - smoothstep(0.0, 0.05, cells(wp.xz * 0.42 + vn(wp.xz) * 0.35 + 5.0));
			float bub = smoothstep(0.78, 0.92, vn(q * 5.0)) * smoothstep(0.5, 0.7, fbm(q * 0.35));
			vec3 ic = mix(vec3(0.006, 0.035, 0.060), vec3(0.030, 0.155, 0.215), smoothstep(0.3, 0.75, a1));
			ic += vec3(0.42, 0.62, 0.70) * (ck * 0.55 + ck2 * 0.22 + bub * 0.35);
			float dr = smoothstep(0.52, 0.70, fbm(wp.xz * vec2(0.055, 0.16) + 40.0)) * 0.9;      // snow blown over it in long streaks
			ic = mix(ic, sc, dr);
			c = mix(c, ic, gl); rough = mix(rough, mix(0.10 + 0.12 * a1, 0.85, dr), gl);
			em += vec3(0.006, 0.035, 0.050) * gl * (1.0 - dr) * (0.35 + a1);
			gl *= 1.0 - dr;
		}
	}
	if (cave > 0.5) {
		float damp = smoothstep(0.42, 0.64, fbm(wp.xz * 0.12 + wp.y * 0.1)) * 0.6 + (1.0 - smoothstep(0.3, 2.4, wp.y)) * 0.6;
		c *= 1.0 - 0.45 * clamp(damp, 0.0, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
		c *= 0.72;
#endif
		rough = mix(rough, 0.34, clamp(damp, 0.0, 1.0) * 0.8);
	}
	ALBEDO = c;
	EMISSION = em;
	ROUGHNESS = rough;
	SPECULAR = 0.4;
	vec3 tn = vec3(0.0);
	tn += w.x * vec3(0.0, -nt.y, -nt.x * sign(n.x)) + w.z * vec3(nt.x * sign(n.z), -nt.y, 0.0) + w.y * vec3(nt.x, 0.0, nt.y);
	tn *= sea < 0.5 ? 1.5 : 1.0;
	tn = mix(tn, vec3(sn.x, 0.0, sn.y) * (sea > 0.5 ? 0.8 : 0.45), flat_); tn *= 1.0 - pv * 0.72; if (tiles > 0.5) tn += vec3(tnr.x, 0.0, tnr.y) * pv * 0.9;
	tn = mix(tn, wv, max(white, gl) * 0.92);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tn * 0.85 + vec3(gr.x, 0.0, gr.y) * 1.1 * (1.0 - max(white, gl))), 0.0)).xyz);
}
