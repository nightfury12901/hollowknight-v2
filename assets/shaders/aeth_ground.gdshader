shader_type spatial;
// The escarpment: chalk cliffs shaped and coloured by our own scanned rock (aeth_rock_a / _b, the same
// relief that build_terrain_mesh.py pushed into the mesh), wind-cropped turf on the ledges, laid
// flagstones on the old roads and cut slabs where the city paved it.
// COLOR: R paving, G wet, B corruption, A turf. UV: occlusion, rock kind (cliffs) / civic paving (flats).
// UV2: x and z normal of the face before it was displaced, so the scan lands on its own relief.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_an : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_bn : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flag_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flag_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float heal = 0.0;
uniform float prop = 0.0;        // 1 = a loose scanned rock or pinnacle: no roads, no masks
uniform float shaped = 1.0;      // 0 = plain height-map mesh without UV data
const float TA = 15.0;
const float TB = 21.0;
varying vec3 wp;
varying vec3 wn;
varying vec4 vc;
varying vec2 info;
varying vec2 face;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); vc = COLOR; info = mix(vec2(1.0, 0.0), UV, shaped); face = mix(wn.xz, UV2, shaped);
	if (prop > 0.5) { vc = vec4(0.0, 0.0, 0.0, prop > 1.5 ? 1.0 : 0.5); info = vec2(1.0, step(0.5, fract(dot(MODEL_MATRIX[3].xz, vec2(0.13, 0.37))))); face = wn.xz; } }
vec3 tn(vec4 t) { vec2 q = t.xy * 2.0 - 1.0; return vec3(q, sqrt(max(1.0 - dot(q, q), 0.0))); }
void fragment() {
	vec3 n = normalize(wn);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	float near = 1.0 - smoothstep(14.0, 60.0, dist);
	vec2 fc = length(face) > 0.25 ? normalize(face) : normalize(n.xz + vec2(1e-4));
	float wx = pow(abs(fc.x), 4.0); wx = wx / (wx + pow(abs(fc.y), 4.0) + 1e-5);
	vec2 ux = vec2(-wp.z * sign(fc.x), -wp.y); vec2 uz = vec2(wp.x * sign(fc.y), -wp.y);
	vec2 dxx = dFdx(ux); vec2 dxy = dFdy(ux); vec2 dzx = dFdx(uz); vec2 dzy = dFdy(uz);
	vec2 dgx = dFdx(wp.xz); vec2 dgy = dFdy(wp.xz);
	float macro = fbm(wp.xz * 0.035);
	float mid = fbm(wp.xz * 0.33 + 19.0);
	float slope = smoothstep(0.60, 0.80, n.y + (macro - 0.5) * 0.10 + (mid - 0.5) * 0.16);
	vec3 rock = vec3(0.3); vec3 rn = n;
	float kind = info.y;
	vec3 turf_g = texture(turf_alb, wp.xz / 2.4).rgb;
	float tg = clamp(dot(turf_g, vec3(0.33)) / 0.022, 0.35, 1.9);
	if (slope < 0.985) {
		vec3 ca = textureGrad(rock_a, ux / TA, dxx / TA, dxy / TA).rgb * wx + textureGrad(rock_a, uz / TA, dzx / TA, dzy / TA).rgb * (1.0 - wx);
		vec3 cb = textureGrad(rock_b, ux / TB, dxx / TB, dxy / TB).rgb * wx + textureGrad(rock_b, uz / TB, dzx / TB, dzy / TB).rgb * (1.0 - wx);
		vec3 nx = mix(tn(textureGrad(rock_an, ux / TA, dxx / TA, dxy / TA)), tn(textureGrad(rock_bn, ux / TB, dxx / TB, dxy / TB)), kind);
		vec3 nz = mix(tn(textureGrad(rock_an, uz / TA, dzx / TA, dzy / TA)), tn(textureGrad(rock_bn, uz / TB, dzx / TB, dzy / TB)), kind);
		vec3 s = mix(ca, cb, kind);
		float g = dot(s, vec3(0.33)) / 0.182;
		float away = smoothstep(70.0, 240.0, dist);
		if (away > 0.01) {       // from far off the great beds matter, not the pebbles
			vec3 m = textureGrad(rock_a, ux / 58.0, dxx / 58.0, dxy / 58.0).rgb * wx + textureGrad(rock_a, uz / 58.0, dzx / 58.0, dzy / 58.0).rgb * (1.0 - wx);
			g = mix(g, mix(1.0, g, 0.45) * pow(dot(m, vec3(0.33)) / 0.182, 1.2), away);
		}
		if (near > 0.01) {       // a second, closer look at the same rock
			vec2 q = ux * 0.27 + 3.1; vec2 q2 = uz * 0.27 + 3.1;
			vec3 d = textureGrad(rock_a, q, dxx * 0.27, dxy * 0.27).rgb * wx + textureGrad(rock_a, q2, dzx * 0.27, dzy * 0.27).rgb * (1.0 - wx);
			g *= mix(1.0, clamp(dot(d, vec3(0.33)) / 0.182, 0.35, 1.8), 0.55 * near);
			vec3 da = tn(textureGrad(rock_an, q, dxx * 0.27, dxy * 0.27)); vec3 dz = tn(textureGrad(rock_an, q2, dzx * 0.27, dzy * 0.27));
			nx.xy += da.xy * 0.7 * near; nz.xy += dz.xy * 0.7 * near;
		}
		// chalk above, slate-blue in the old deep beds; warm and cold bands drift over whole mountains
		float bandn = fbm(vec2(wp.y * 0.055 + 1.8 * macro, (wp.x + wp.z) * 0.006 + 4.0));
		vec3 tone = mix(vec3(0.190, 0.184, 0.172), vec3(0.262, 0.232, 0.182), smoothstep(0.45, 0.72, bandn));
		tone = mix(tone, vec3(0.112, 0.126, 0.150), smoothstep(0.50, 0.24, bandn) * 0.85);
		tone = mix(tone, vec3(0.082, 0.102, 0.135), smoothstep(52.0, 24.0, wp.y + 12.0 * macro) * 0.75);
		vec3 hue = s / max(dot(s, vec3(0.33)), 0.01);
		rock = tone * mix(vec3(1.0), hue, 0.45) * pow(clamp(g, 0.06, 2.4), 1.05);
		// water has run down here for a long time
		float st = fbm(vec2((ux.x * wx + uz.x * (1.0 - wx)) * 0.55, wp.y * 0.035));
		rock *= mix(vec3(1.0), vec3(0.50, 0.50, 0.53), smoothstep(0.54, 0.74, st) * 0.7);
		rock = mix(rock, rock * vec3(1.25, 0.94, 0.58), smoothstep(0.60, 0.76, fbm(vec2(st * 3.0 + (wp.x - wp.z) * 0.16, wp.y * 0.05 + 9.0))) * 0.45);
		vec3 ox = vec3(nx.z * sign(fc.x), nx.y, -nx.x * sign(fc.x)); vec3 oz = vec3(nz.x * sign(fc.y), nz.y, nz.z * sign(fc.y));
		vec3 bn = normalize(vec3(fc.x, 0.0, fc.y));
		vec3 sn = normalize(ox * wx + oz * (1.0 - wx));
		rn = normalize(n + (sn - bn) * mix(0.75, 1.05, near));
		// turf and moss hold on wherever the scan offers a ledge
		float hold = smoothstep(0.34, 0.62, rn.y + (mid - 0.5) * 0.5) * smoothstep(0.30, 0.52, fbm(wp.xz * 0.12 + wp.y * 0.03 + 4.0)) * (1.0 - smoothstep(140.0, 190.0, wp.y));
		rock = mix(rock, mix(vec3(0.030, 0.050, 0.018), vec3(0.105, 0.120, 0.040), mid) * mix(1.0, tg, 0.8), hold * 0.92);
	}
	vec3 c = rock; vec3 nn = rn; float rough = 0.93;
	if (slope > 0.015) {
		vec2 gx = dgx; vec2 gy = dgy;
		float t1 = fbm(wp.xz * 0.09 + 2.0);
		vec3 turf = mix(vec3(0.052, 0.078, 0.024), vec3(0.165, 0.150, 0.056), smoothstep(0.32, 0.68, t1));
		turf = mix(turf, vec3(0.036, 0.062, 0.026), smoothstep(0.5, 0.75, mid) * 0.7);
		turf = mix(turf, turf_g * 5.0, 0.25) * mix(1.0, tg, 0.75);
		vec3 e = textureGrad(rock_a, wp.xz / 4.2, gx / 4.2, gy / 4.2).rgb;       // bare chalk and grit
		vec3 en = tn(textureGrad(rock_an, wp.xz / 4.2, gx / 4.2, gy / 4.2));
		float eg = clamp(dot(e, vec3(0.33)) / 0.182, 0.2, 2.0);
		float bare = smoothstep(0.50, 0.66, fbm(wp.xz * 0.19 + 31.0) + (1.0 - vc.a) * 0.20 + (eg - 1.0) * 0.07 + (1.0 - n.y) * 0.5);
		vec3 grit = mix(vec3(0.190, 0.172, 0.138), vec3(0.245, 0.225, 0.188), macro) * pow(eg, 0.8);
		vec3 fl = mix(turf, grit, bare);
		vec3 tnn = tn(texture(turf_nrm, wp.xz / 2.4));
		vec3 fn = normalize(n + mix(vec3(tnn.x, 0.0, -tnn.y) * 0.9, vec3(en.x, 0.0, -en.y) * 0.8, bare));
		// --- paving: irregular flags on the roads, cut slabs in the city
		vec3 fs = textureGrad(flag_alb, wp.xz / 3.6, gx / 3.6, gy / 3.6).rgb;
		vec3 fnn = tn(textureGrad(flag_nrm, wp.xz / 3.6, gx / 3.6, gy / 3.6));
		float fg = clamp(dot(fs, vec3(0.33)) / 0.180, 0.15, 1.9);
		vec3 sl = slabs(wp.xz, vec2(2.3, 1.5));
		float civic = smoothstep(0.35, 0.65, kind);
		vec3 base = mix(vec3(0.215, 0.206, 0.192), vec3(0.290, 0.256, 0.200), macro);
		vec3 road = base * mix(vec3(1.0), fs / max(dot(fs, vec3(0.33)), 0.02), 0.35) * pow(fg, 1.1);
		vec3 cut = base * (0.70 + 0.50 * sl.x) * (0.80 + 0.36 * fbm(wp.xz * 2.6)) * mix(1.0, eg, 0.45);
		cut = mix(cut, vec3(0.085, 0.082, 0.068), sl.y * 0.85);
		cut = mix(cut, cut * 1.25, sl.z * 0.5);
		vec3 pc = mix(road, cut, civic);
		float gap = mix(smoothstep(0.62, 0.30, fg), sl.y, civic);
		float over = fbm(wp.xz * 0.5 + 21.0);
		pc = mix(pc, turf * 0.9, clamp(smoothstep(0.50, 0.68, over + gap * 0.16) * 0.85 + gap * smoothstep(0.36, 0.52, over) * 0.6, 0.0, 1.0));
		float pave = smoothstep(0.42, 0.60, vc.r + (fbm(wp.xz * 0.45 + 3.0) - 0.5) * 0.6 + (mix(fg * 0.5, sl.x, civic) - 0.5) * 0.22);
		fl = mix(fl, pc, pave);
		vec3 pn = normalize(n + mix(vec3(fnn.x, 0.0, -fnn.y) * 1.0, vec3(en.x, 0.0, -en.y) * 0.28, civic));
		fn = normalize(mix(fn, pn, pave));
		rough = mix(0.95, mix(0.88, 0.72, civic * sl.x), pave);
		c = mix(rock, fl, slope); nn = normalize(mix(rn, fn, slope));
	}
	// --- wet, corruption
	float wet = vc.g;
	c *= mix(1.0, 0.52, wet); rough = mix(rough, 0.28, wet * 0.85);
	float cr = smoothstep(0.25, 0.75, vc.b * (1.0 - heal) + (fbm(wp.xz * 0.2 + 11.0) - 0.5) * 0.7);
	if (cr > 0.0) {
		c = mix(c, c * vec3(0.30, 0.26, 0.36), cr * 0.85);
		float vein = 1.0 - smoothstep(0.0, 0.035, abs(vn(wp.xz * 0.55 + fbm(wp.xz) * 1.5 + wp.y * 0.4) - 0.5));
		EMISSION = vec3(0.34, 0.14, 0.80) * vein * smoothstep(0.55, 0.95, cr) * 0.55;
	}
	ALBEDO = c * mix(0.50, 1.0, info.x) * cloud_shade(wp, TIME);
	AO = info.x;
	AO_LIGHT_AFFECT = 0.55;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
