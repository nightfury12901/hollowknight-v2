shader_type spatial;
// World-space triplanar PBR for scanned, tileable Megascans surfaces. Replaces the procedural
// blockout materials (kit stone, imported terrain/cliff/ruin materials) so boxes, cliffs and
// terrain carry real scanned stone at a constant texel density, with no UVs needed.
// Optional top layer (moss or snow) settles on upward faces in noisy patches.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec3 albedo_mul = vec3(1.0);      // linear gain: scan average -> designed colour
uniform vec3 top_mul = vec3(1.0);
uniform float tile_m = 3.0;               // metres per texture repeat
uniform float normal_strength = 1.0;
uniform float rough_mul = 1.0;
uniform float ao_strength = 1.0;
uniform float macro_variation = 0.25;     // breaks tiling with large soft tone patches
uniform float grime = 0.3;                // vertical weathering streaks
uniform vec2 ashlar_size = vec2(0.0);     // >0: procedural block masonry (block length, course height, m)
uniform float ashlar_joint = 0.022;       // mortar half-width (m)
uniform float ashlar_tone = 0.5;         // per-block tone spread

uniform sampler2D top_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D top_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 top_tint : source_color = vec4(1.0);
uniform float top_tile_m = 1.6;
uniform float top_amount : hint_range(0.0, 1.0) = 0.0;   // 0 = none, 1 = every upward face
uniform float top_sharp = 5.0;
uniform bool top_is_snow = false;
uniform bool top_snow_tex = false;   // snow from top_albedo/top_normal scans instead of flat colour
uniform vec4 snow_color : source_color = vec4(0.86, 0.9, 0.96, 1.0);

// Stylised overhaul (2026-12): outdoors in the Sanctuary the scan is softened toward broad painted
// tone, and snow lies only in the high pass (north of snow_line) and on the far summits; below it
// the same tops are grass and moss. `overhaul` = 0 restores the previous look (--legacy-look).
global uniform float overhaul;
uniform float paint = 0.62;
uniform vec2 snow_line = vec2(-78.0, -54.0);   // world z: full snow, no snow
uniform float ivory = 0.0;                     // masonry: pull the scan toward the painted ivory stone
uniform vec3 ivory_col : source_color = vec3(0.79, 0.72, 0.59);
uniform float melt_cover = 0.0;                // 1 = terrain: grass covers every walkable face
uniform bool is_snow = false;                  // a snow mesh: turns to mossy stone below the line
uniform vec3 grass_a : source_color = vec3(0.20, 0.31, 0.10);
uniform vec3 grass_b : source_color = vec3(0.43, 0.50, 0.18);
uniform vec3 grass_dry : source_color = vec3(0.60, 0.53, 0.27);
uniform vec3 soil : source_color = vec3(0.42, 0.33, 0.22);

// Photographed cliff for steep ground (Megascans, tools/aetherion/make_rock_tiles.py). 0 = drawn beds.
uniform float cliff_scan = 0.0;
uniform sampler2D cliff_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vcol;
// Weathering baked into the mesh colour (tools/blender/build_sanctum_v2.py): R = ambient
// occlusion, G = edge exposure, B = damp. 0 = ignore the colour attribute (meshes without one).
uniform float vcol_weather = 0.0;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vcol = COLOR;
}

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.13 + 7.1) * 0.3 + vnoise(p * 4.7 + 3.3) * 0.15; }

// Running-bond ashlar on one projection plane: x = distance to the block edge (m), y = block random.
vec2 ashlar(vec2 uv, vec2 sz) {
	float row = floor(uv.y / sz.y);
	float off = mod(row, 2.0) * 0.5 * sz.x + hash(vec2(row, 3.1)) * 0.35 * sz.x;
	float u = uv.x + off;
	float col = floor(u / sz.x);
	float bl = sz.x * (0.8 + hash(vec2(col, row + 9.0)) * 0.4);
	vec2 f = vec2(fract(u / sz.x) * sz.x, fract(uv.y / sz.y) * sz.y);
	vec2 d = min(f, vec2(sz.x, sz.y) - f);
	return vec2(min(d.x, d.y), hash(vec2(col, row)));
}
vec3 tri_w(vec3 n) {
	vec3 w = pow(abs(n), vec3(4.0));
	return w / max(w.x + w.y + w.z, 1e-4);
}
// A macro, not a function: Godot rejects one sampler parameter fed textures with different hints.
#define TRI(t, p, w, s) (texture(t, (p).zy / (s)) * (w).x + texture(t, (p).xz / (s)) * (w).y + texture(t, (p).xy / (s)) * (w).z)
vec3 unpack_n(vec4 c, float k) {
	vec2 xy = (c.xy * 2.0 - 1.0) * k;
	return vec3(xy, sqrt(max(1.0 - dot(xy, xy), 0.0)));
}
// Whiteout-blended triplanar normal (world space).
vec3 tri_n(sampler2D t, vec3 p, vec3 n, vec3 w, float s, float k) {
	vec3 tx = unpack_n(texture(t, p.zy / s), k);
	vec3 ty = unpack_n(texture(t, p.xz / s), k);
	vec3 tz = unpack_n(texture(t, p.xy / s), k);
	tx = vec3(tx.xy + n.zy, abs(tx.z) * n.x);
	ty = vec3(ty.xy + n.xz, abs(ty.z) * n.y);
	tz = vec3(tz.xy + n.xy, abs(tz.z) * n.z);
	return normalize(tx.zyx * w.x + ty.xzy * w.y + tz.xyz * w.z);
}

void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = tri_w(n);
	// Terrain (melt_cover) is always outdoors, even on a ravine floor below the rooms' level.
	float out_mix = overhaul * (melt_cover > 0.0 ? 1.0 : smoothstep(-8.0, -4.0, wpos.y)) * smoothstep(-122.0, -112.0, wpos.x);
	float snow_here = 1.0;
	if (out_mix > 0.0) {
		float ragged = (fbm(wpos.xz * 0.09) - 0.5) * 26.0;
		snow_here = 1.0 - smoothstep(snow_line.x, snow_line.y, wpos.z + ragged);
		snow_here = max(snow_here, smoothstep(58.0, 82.0, wpos.y + ragged));
		snow_here = mix(1.0, snow_here, out_mix);
	}
	vec3 scan = TRI(albedo_tex, wpos, w, tile_m).rgb;
	if (out_mix > 0.0) {
		vec3 q = wpos / tile_m;
		vec3 soft = textureLod(albedo_tex, q.zy, 5.0).rgb * w.x + textureLod(albedo_tex, q.xz, 5.0).rgb * w.y + textureLod(albedo_tex, q.xy, 5.0).rgb * w.z;
		scan = mix(scan, soft, max(paint, min(ivory * 1.05, 0.9)) * out_mix);
	}
	vec3 alb = scan * albedo_mul * tint.rgb;
	if (out_mix > 0.0) {
		vec2 suv = abs(n.y) > 0.6 ? wpos.xz : vec2(wpos.x + wpos.z, wpos.y);
		float st = fbm(vec2(suv.x * 1.1, suv.y * 0.55));
		vec3 warmed = alb * mix(vec3(0.86, 0.86, 0.92), vec3(1.22, 1.12, 0.94), smoothstep(0.3, 0.7, st));
		alb = mix(alb, warmed, out_mix);
		if (ivory > 0.0) {
			float lum = dot(scan * albedo_mul * tint.rgb, vec3(0.33));
			vec3 iv = ivory_col * (0.66 + 0.40 * smoothstep(0.02, 0.4, lum)) * (0.8 + 0.4 * floor(st * 7.0 + 0.5) / 7.0);
			iv = mix(iv, iv * vec3(0.78, 0.80, 0.88), smoothstep(0.5, 0.75, fbm(suv * 0.45 + 9.0)));
			alb = mix(alb, iv, ivory * out_mix);
		}
	}
	// Steep ground is bedded limestone: broken ledges, dark seams, a few upright cracks.
	float cliff = melt_cover > 0.0 ? out_mix * (1.0 - smoothstep(0.52, 0.76, n.y)) : 0.0;
	float bed_f = 0.5;
	if (cliff > 0.0) {
		vec2 al = vec2(wpos.x * 0.8 + wpos.z, wpos.x - wpos.z * 0.7);
		float yy = (wpos.y + 2.6 * fbm(wpos.xz * 0.09) + 0.5 * vnoise(al * 0.4)) / 1.9;
		bed_f = fract(yy);
		float row = floor(yy);
		float cell = floor(al.x * 0.24 + hash(vec2(row, 5.0)) * 7.0);
		float tone = hash(vec2(row, cell));
		float edge_x = abs(fract(al.x * 0.24 + hash(vec2(row, 5.0)) * 7.0) - 0.5);
		vec3 rk = mix(ivory_col * 0.62, ivory_col * 0.98, 0.25 + 0.6 * tone);
		rk = mix(rk, vec3(0.42, 0.42, 0.43), smoothstep(0.45, 0.8, fbm(al * 0.11 + 3.0)) * 0.55);
		rk *= 0.86 + 0.28 * fbm(vec2(al.x * 1.6, wpos.y * 2.2));
		float seam = smoothstep(0.10, 0.0, bed_f) * smoothstep(0.32, 0.6, fbm(al * 0.3 + 7.0)) * 1.2 + 0.7 * smoothstep(0.47, 0.5, edge_x) * step(0.4, tone);
		rk = mix(rk, vec3(0.20, 0.17, 0.145), clamp(seam, 0.0, 1.0) * 0.7);
		rk = mix(rk, ivory_col * 1.12, smoothstep(0.8, 0.97, bed_f) * 0.45);
		if (cliff_scan > 0.0) {
			// Two sizes of the same face, so neither the tile nor a smooth patch shows.
			// Far off, a much larger and turned copy takes over in patches.
			float cd = smoothstep(30.0, 95.0, distance(wpos, CAMERA_POSITION_WORLD));
			vec3 bp = vec3(wpos.x * 0.86 + wpos.y * 0.5, wpos.y * 0.86 - (wpos.x + wpos.z) * 0.35, wpos.z * 0.86 + wpos.y * 0.5) + 17.0;
			float bm = max(cd, smoothstep(0.42, 0.6, fbm(al * 0.045 + wpos.y * 0.03 + 9.0)));
			vec3 ph = mix(TRI(cliff_alb, wpos, w, 11.0).rgb, TRI(cliff_alb, bp, w, 47.0).rgb, bm);
			float ph_m = max(dot(textureLod(cliff_alb, wpos.xy / 11.0, 8.0).rgb, vec3(0.33)), 0.02);
			float fine = dot(TRI(cliff_alb, wpos + 4.3, w, 3.7).rgb, vec3(0.33)) / ph_m;
			vec3 pr = ph / ph_m * mix(ivory_col * 0.62, vec3(0.40, 0.39, 0.38), smoothstep(0.35, 0.7, fbm(al * 0.06 + 3.0)));
			pr *= 0.72 + 0.56 * fbm(vec2(al.x * 0.035, wpos.y * 0.06) + 13.0);
			pr *= mix(1.0, clamp(fine, 0.4, 1.6), 0.45 * (1.0 - 0.7 * cd)) * (0.9 + 0.2 * tone);
			rk = mix(rk, pr, cliff_scan);
			bed_f = mix(bed_f, 0.5, cliff_scan);
		}
		alb = mix(alb, rk, cliff * mix(0.85, 1.0, cliff_scan));
	}
	float macro = fbm(wpos.xz * 0.07 + wpos.y * 0.05);
	alb *= mix(1.0 - macro_variation, 1.0 + macro_variation * 0.6, macro);
	// Roughness and AO read only the dominant projection (4 fewer fetches; their seams don't show).
	vec2 duv = (w.y >= w.x && w.y >= w.z) ? wpos.xz : ((w.x >= w.z) ? wpos.zy : wpos.xy);
	float rough = clamp(texture(rough_tex, duv / tile_m).r * rough_mul, 0.04, 1.0);
	float ao = mix(1.0, texture(ao_tex, duv / tile_m).r, ao_strength * (1.0 - 0.8 * out_mix));
	rough = mix(rough, 0.86, 0.8 * out_mix);
	if (ashlar_size.x > 0.0) {
		vec2 ax = ashlar(wpos.zy, ashlar_size);
		vec2 ay = ashlar(wpos.xz, ashlar_size * vec2(1.0, 1.6));
		vec2 az = ashlar(wpos.xy, ashlar_size);
		float edge = ax.x * w.x + ay.x * w.y + az.x * w.z;
		float rnd = ax.y * w.x + ay.y * w.y + az.y * w.z;
		float chip = (fbm(vec2(wpos.x + wpos.z, wpos.y) * 7.0) - 0.5) * 0.035;
		float joint = 1.0 - smoothstep(ashlar_joint, ashlar_joint + 0.018, edge + chip);
		float bevel = 1.0 - smoothstep(0.0, 0.09, edge);
		alb *= (1.0 - ashlar_tone * 0.5) + rnd * ashlar_tone;
		alb *= mix(1.0 - bevel * 0.18, 0.58, joint);
		rough = mix(rough, 1.0, joint);
		ao *= mix(1.0, 0.45, joint);
	}
	vec3 wn = tri_n(normal_tex, wpos, n, w, tile_m, normal_strength * mix(1.0, 0.4, out_mix));
	if (cliff > 0.0 && cliff_scan > 0.0) {
		vec3 cn = tri_n(cliff_nrm, wpos, n, w, 11.0, 1.7);
		float cdn = smoothstep(30.0, 95.0, distance(wpos, CAMERA_POSITION_WORLD));
		vec3 bq = vec3(wpos.x * 0.86 + wpos.y * 0.5, wpos.y * 0.86 - (wpos.x + wpos.z) * 0.35, wpos.z * 0.86 + wpos.y * 0.5) + 17.0;
		cn = normalize(mix(cn, tri_n(cliff_nrm, bq, n, w, 47.0, 1.5), max(cdn, 0.35)));
		cn = normalize(cn + (tri_n(cliff_nrm, wpos + 4.3, n, w, 3.7, 1.0) - n) * 0.6 * (1.0 - cdn));
		wn = normalize(mix(wn, cn, cliff * cliff_scan));
	}
	float streak = fbm(vec2((wpos.x + wpos.z) * 1.7, wpos.y * 0.09));
	alb *= 1.0 - grime * smoothstep(0.42, 0.85, streak) * (1.0 - abs(n.y));

	if (top_amount > 0.0) {
		float up = clamp(mix(wn.y, n.y, out_mix * 0.85), 0.0, 1.0);
		float patch = fbm(wpos.xz * 0.45);
		float m = smoothstep(1.0 - top_amount, 1.0 - top_amount + 0.18, pow(up, 1.0 / max(top_sharp, 0.1)) * 0.65 + patch * 0.45);
		m *= smoothstep(0.25, 0.55, up);
		if (top_is_snow) {
			float mg = 0.0;
			vec3 gc = vec3(0.0);
			if (snow_here < 1.0) {
				float f1 = fbm(wpos.xz * 0.16 + 5.0);
				float f2 = fbm(wpos.xz * 0.9 + 21.0);
				gc = mix(grass_a, grass_b, smoothstep(0.3, 0.72, f1 * 0.7 + f2 * 0.3));
				gc = mix(gc, grass_dry, smoothstep(0.62, 0.82, f2) * 0.45);
				gc *= 0.86 + 0.28 * vnoise(wpos.xz * 9.0);
				float bare = smoothstep(0.60, 0.70, fbm(wpos.xz * 0.33 + 60.0));
				gc = mix(gc, soil * (0.8 + 0.4 * f2), bare * 0.7 * melt_cover);
				float slope = smoothstep(0.62 - 0.1 * f2, 0.86 - 0.1 * f2, n.y);
				mg = mix(m * 0.55, slope, melt_cover) * (1.0 - snow_here);
			}
			m *= snow_here * (1.0 - cliff * (1.0 - 0.6 * smoothstep(0.75, 0.95, bed_f)));
			alb = mix(alb, gc, mg);
			rough = mix(rough, 0.95, mg);
			wn = normalize(mix(wn, n, mg * 0.7));
			if (top_snow_tex) {
				vec3 sa = TRI(top_albedo, wpos, w, top_tile_m).rgb * top_mul;
				vec3 sn = tri_n(top_normal, wpos, n, w, top_tile_m, 1.0);
				float drift = fbm(wpos.xz * 0.12);
				alb = mix(alb, sa * (0.92 + drift * 0.16), m);
				rough = mix(rough, 0.88, m);
				wn = normalize(mix(wn, sn, m));
			} else {
				float grain = fbm(wpos.xz * 3.1) * 0.08;
				alb = mix(alb, snow_color.rgb - grain, m);
				rough = mix(rough, 0.82, m);
				wn = normalize(mix(wn, n, m * 0.7));
			}
		} else {
			vec3 ta = TRI(top_albedo, wpos, w, top_tile_m).rgb * top_mul * top_tint.rgb;
			vec3 tn = tri_n(top_normal, wpos, n, w, top_tile_m, 1.0);
			alb = mix(alb, ta, m);
			rough = mix(rough, 0.95, m);
			wn = normalize(mix(wn, tn, m));
		}
	}

	if (is_snow && snow_here < 1.0) {
		float f = fbm(wpos.xz * 0.8);
		vec3 mossy = mix(vec3(0.50, 0.43, 0.32), mix(grass_a, grass_b, f), smoothstep(0.35, 0.6, f));
		alb = mix(mossy, alb, snow_here);
	}
	if (vcol_weather > 0.0) {
		// Worn, paler arrises (broken up so they read as chipped, not painted); darker, damp feet;
		// baked occlusion in recesses and under mouldings.
		float chip = smoothstep(0.35, 0.75, fbm(wpos.xy * 4.0 + wpos.zx * 3.0));
		float wear = clamp(vcol.g * 1.6, 0.0, 1.0) * (0.45 + 0.55 * chip) * vcol_weather;
		alb = mix(alb, alb * 1.45 + vec3(0.025), wear);
		float damp = vcol.b * vcol_weather * (0.6 + 0.4 * fbm(wpos.xz * 0.8));
		alb *= 1.0 - damp * 0.35;
		rough = mix(rough, rough * 0.7, damp);
		float occ = mix(1.0, vcol.r, vcol_weather);
		alb *= occ;
		ao *= occ;
	}
	wn = normalize(wn + vec3(0.0, (bed_f - 0.5) * 0.7 * smoothstep(0.25, 0.65, fbm(wpos.xz * 0.3 + wpos.y * 0.2)), 0.0) * cliff);
	ALBEDO = alb;
	ROUGHNESS = rough;
	AO = ao;
	AO_LIGHT_AFFECT = 0.35;
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
}
