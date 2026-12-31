shader_type spatial;
// Vareth forest floor: world-space triplanar blend of scanned Megascans surfaces.
//  flat ground  -> mossy forest floor (peat, leaf litter)
//  steep slopes -> rock (rocky forest floor / slate), with moss creeping over the tops
//  vertex colour R -> old road paving (flagstone), G -> wet umber mud by water, B -> corrupted ground
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D path_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliff_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;   // bedded stone for the painted look
uniform sampler2D cliff_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Scanned litter, wet leaf mud and mossy setts (Poly Haven, CC0). scans = 0: the look before them.
uniform float scans = 0.0;
uniform float cliff_big = 0.0;   // 1 = cliff_albedo is a photographed face: laid large, drawn beds off
uniform sampler2D litter_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D mud_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sett_albedo : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D sett_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ground_mul = vec3(1.0);
uniform vec3 rock_mul = vec3(1.0);
uniform vec3 moss_mul = vec3(1.0);
uniform vec3 path_mul = vec3(1.0);
uniform float ground_tile = 3.0;
uniform float rock_tile = 4.0;
uniform float moss_tile = 2.0;
uniform float path_tile = 2.0;
uniform float moss_amount = 0.45;
// Region pass 5: leaf litter and bare-earth patches plus a broad tonal variation, so the forest
// floor does not read as one flat sheet of moss (0 = off, the previous look).
uniform float floor_detail = 0.0;
uniform vec4 corrupt_color : source_color = vec4(0.09, 0.06, 0.1, 1.0);
uniform vec4 corrupt_glow : source_color = vec4(0.55, 0.25, 0.85, 1.0);
uniform vec4 corrupt_amber : source_color = vec4(1.0, 0.55, 0.18, 1.0);
// World-state: corruption recedes inside these zones (x, z, radius, amount 0..1).
uniform vec4 heal_a = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 heal_b = vec4(0.0, 0.0, 1.0, 0.0);

global uniform float overhaul;   // 1 = the painted look (golden_look.gd)
varying vec3 wpos;
varying vec3 wnrm;
varying vec4 vcol;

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

vec3 tri_col(sampler2D t, vec3 p, vec3 w, float tile) {
	return texture(t, p.zy / tile).rgb * w.x + texture(t, p.xz / tile).rgb * w.y + texture(t, p.xy / tile).rgb * w.z;
}
// Whiteout-blended tangent normals for each projection plane, returned in world space.
vec3 tri_nrm(sampler2D t, vec3 p, vec3 n, vec3 w, float tile, float s) {
	vec3 tx = texture(t, p.zy / tile).rgb * 2.0 - 1.0;
	vec3 ty = texture(t, p.xz / tile).rgb * 2.0 - 1.0;
	vec3 tz = texture(t, p.xy / tile).rgb * 2.0 - 1.0;
	tx.xy *= s; ty.xy *= s; tz.xy *= s;
	vec3 nx = vec3(0.0, tx.y, tx.x) * sign(n.x);
	vec3 ny = vec3(ty.x, 0.0, ty.y) * sign(n.y);
	vec3 nz = vec3(tz.x, tz.y, 0.0) * sign(n.z);
	return normalize(n + nx * w.x + ny * w.y + nz * w.z);
}

// Brightness of a scan against its own average: grain without the scan's colour.
float tri_grain(sampler2D t, vec3 p, vec3 w, float tile) {
	float a = dot(textureLod(t, p.xz / tile, 7.0).rgb, vec3(0.33));
	return clamp(dot(tri_col(t, p, w, tile), vec3(0.33)) / max(a, 0.004), 0.3, 2.0);
}

// Voronoi edge distance (F2 - F1): thin crack networks.
vec2 hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float crack(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	float f1 = 8.0; float f2 = 8.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 d = o + hash2(i + o) - f;
			float l = dot(d, d);
			if (l < f1) { f2 = f1; f1 = l; } else if (l < f2) { f2 = l; }
		}
	}
	return sqrt(f2) - sqrt(f1);
}

void fragment() {
	vec3 n = normalize(wnrm);
	// The real facet, not only the smoothed normal: at the lip of a cut the smoothed normal still
	// points up while the face is sheer, and textures laid from above smeared into streaks.
	vec3 facet = normalize(cross(dFdx(wpos), dFdy(wpos)));
	facet *= dot(facet, n) < 0.0 ? -1.0 : 1.0;
	vec3 nw = mix(n, facet, 0.6 * overhaul);
	vec3 w = pow(abs(nw), vec3(4.0));
	w /= (w.x + w.y + w.z);
	float up = clamp(mix(n.y, min(n.y, facet.y + 0.12), overhaul), 0.0, 1.0);
	float macro = fbm(wpos.xz * 0.035);
	float slope = smoothstep(0.62, 0.86, up + (macro - 0.5) * 0.12);   // 1 = flat ground, 0 = rock face

	vec3 g = texture(ground_albedo, wpos.xz / ground_tile).rgb * ground_mul;
	vec3 gn = tri_nrm(ground_normal, wpos, n, vec3(0.0, 1.0, 0.0), ground_tile, 1.0);
	vec3 r = tri_col(rock_albedo, wpos, w, rock_tile) * rock_mul;
	vec3 rn = tri_nrm(rock_normal, wpos, n, w, rock_tile, 1.2);
	vec3 alb = mix(r, g, slope);
	vec3 nrm = normalize(mix(rn, gn, slope));
	float rough = mix(0.88, 0.95, slope);
	float bed_f = 0.5;

	// moss: settles on flat-to-gentle ground and on the tops of rock faces, in patches
	float mpatch = fbm(wpos.xz * 0.21 + 3.0) * 0.7 + macro * 0.5;
	float m = smoothstep(1.0 - moss_amount, 1.0 - moss_amount + 0.2, mpatch) * smoothstep(0.35, 0.7, up);
	vec3 ma = texture(moss_albedo, wpos.xz / moss_tile).rgb * moss_mul;
	alb = mix(alb, ma, m);
	nrm = normalize(mix(nrm, tri_nrm(moss_normal, wpos, n, vec3(0.0, 1.0, 0.0), moss_tile, 1.0), m * 0.8));

	// forest floor: drifts of brown leaf litter and darker earth in the hollows, broad tone shifts
	if (floor_detail > 0.0) {
		float lit = smoothstep(0.42, 0.68, fbm(wpos.xz * 0.085 + 11.0) + (vnoise(wpos.xz * 0.9) - 0.5) * 0.18) * slope;
		vec3 la = texture(ground_albedo, wpos.xz / (ground_tile * 1.7) + 0.37).rgb * vec3(0.8, 0.6, 0.42);
		alb = mix(alb, la, lit * 0.75 * floor_detail);
		float earth = smoothstep(0.6, 0.8, fbm(wpos.xz * 0.16 + 23.0)) * slope;
		alb = mix(alb, alb * vec3(0.55, 0.47, 0.38), earth * 0.6 * floor_detail);
		alb *= mix(1.0, mix(0.7, 1.1, fbm(wpos.xz * 0.05 + 5.0)), floor_detail);
		rough = mix(rough, 0.97, lit * floor_detail);
	}

	// wet rock faces: moss and damp streaks run down the slate in vertical runnels, so a cliff
	// reads as wet stone under moss rather than a black void in shade (region pass 6)
	if (floor_detail > 0.0) {
		float face = 1.0 - slope;
		float runnel = smoothstep(0.45, 0.8, fbm(vec2(wpos.x + wpos.z, wpos.y * 0.25) * 0.35 + 9.0));
		float fm = face * runnel * smoothstep(0.05, 0.4, up + 0.3) * floor_detail;
		alb = mix(alb, ma * 0.8, fm * 0.75);
		alb = mix(alb, alb * vec3(0.8, 0.88, 0.85), face * 0.35 * floor_detail);
		rough = mix(rough, 0.55, face * runnel * 0.5 * floor_detail);
	}

	// Painted look: broad emerald, olive and leaf-litter tones; the scan only lends its grain.
	if (overhaul > 0.5) {
		// Rock faces up close: coarse fracture and fine pitting, and moss projected onto the face
		// (it used to be projected from above, which smeared it into long green streaks).
		float face_w = 1.0 - smoothstep(0.70, 0.88, up);
		float ct = mix(6.0, 9.5, cliff_big);
		float rg = mix(tri_grain(cliff_albedo, wpos, w, ct), tri_grain(cliff_albedo, wpos + 3.7, w, 2.1), 0.4);
		float mg = tri_grain(moss_albedo, wpos, w, 1.8);
		float gl = clamp(dot(texture(ground_albedo, wpos.xz / ground_tile).rgb, vec3(0.33)) / max(dot(textureLod(ground_albedo, wpos.xz / ground_tile, 7.0).rgb, vec3(0.33)), 0.02), 0.45, 1.6);
		float rl = clamp(dot(tri_col(rock_albedo, wpos, w, rock_tile), vec3(0.33)) * 9.0, 0.5, 1.5);
		slope = smoothstep(0.70, 0.88, up + (macro - 0.5) * 0.14 + (fbm(wpos.xz * 0.6) - 0.5) * 0.1);   // banks show their rock
		float b1 = fbm(wpos.xz * 0.07 + 2.0);
		float b2 = fbm(wpos.xz * 0.33 + 19.0);
		float st = floor(fbm(wpos.xz * vec2(1.1, 0.7)) * 6.0) / 6.0;
		vec3 grass = mix(vec3(0.040, 0.082, 0.026), vec3(0.118, 0.172, 0.044), smoothstep(0.32, 0.68, b1));
		grass = mix(grass, vec3(0.030, 0.088, 0.042), smoothstep(0.5, 0.75, b2) * 0.7);
		vec3 litter = mix(vec3(0.082, 0.054, 0.028), vec3(0.150, 0.098, 0.044), st);
		float li = smoothstep(0.46, 0.66, fbm(wpos.xz * 0.12 + 11.0) + (vnoise(wpos.xz * 1.3) - 0.5) * 0.16);
		vec3 flat_c = mix(grass, litter, li * 0.62) * (0.8 + 0.4 * st) * mix(1.0, gl, 0.45);
		if (scans > 0.5) {
			// Two sizes of the same scan, turned against each other, so no tile shows.
			vec2 q = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * wpos.xz;
			float tw = smoothstep(0.35, 0.65, fbm(wpos.xz * 0.19 + 41.0));
			vec3 lv = mix(texture(litter_albedo, wpos.xz / 2.6).rgb, texture(litter_albedo, q / 3.7).rgb, tw);
			vec3 md = mix(texture(mud_albedo, wpos.xz / 2.9).rgb, texture(mud_albedo, q / 4.3).rgb, tw);
			vec3 floor_c = mix(lv * vec3(0.92, 0.82, 0.62), md * vec3(0.85, 0.80, 0.68), smoothstep(0.45, 0.7, b1));
			flat_c = mix(flat_c, floor_c, clamp(li * 0.95 + 0.10, 0.0, 1.0) * 0.85);
		}
		float strata = fbm(vec2(wpos.y * 0.9 + b2 * 1.5, (wpos.x + wpos.z) * 0.07));
		vec3 rock = mix(vec3(0.150, 0.150, 0.128), vec3(0.330, 0.305, 0.235), smoothstep(0.3, 0.72, strata)) * mix(1.0, rl, 0.4);
		vec2 al = vec2(wpos.x * 0.8 + wpos.z, wpos.x - wpos.z * 0.7);
		float yy = (wpos.y + 2.4 * fbm(wpos.xz * 0.1) + 0.5 * vnoise(al * 0.4)) / 1.5;
		bed_f = fract(yy);
		float row = floor(yy);
		float jx = al.x * 0.3 + hash(vec2(row, 5.0)) * 7.0;
		rock *= mix(0.72 + 0.5 * hash(vec2(row, floor(jx))), 1.12, cliff_big);
		rock = mix(rock, vec3(0.05, 0.052, 0.042), clamp(smoothstep(0.12, 0.0, bed_f) * smoothstep(0.35, 0.6, fbm(al * 0.35 + 7.0)) * 1.3 + 0.6 * smoothstep(0.47, 0.5, abs(fract(jx) - 0.5)), 0.0, 1.0) * 0.65 * (1.0 - cliff_big));
		bed_f = mix(bed_f, 0.5, cliff_big);
		// Relief is shaded into the colour too: most cliffs stand in shade, where bumps alone vanish.
		vec3 rel = tri_nrm(cliff_normal, wpos, n, w, ct, 2.0) + (tri_nrm(cliff_normal, wpos + 3.7, n, w, 2.1, 1.8) - n) * 0.8 - n;
		float lit = clamp(1.0 + rel.y * 1.1 + (rel.x + rel.z) * 0.35, 0.35, 1.6);
		rock *= mix(1.0, rg, 0.85) * mix(1.0, lit, 0.8);
		float drape = smoothstep(0.46, 0.60, fbm(vec2((wpos.x + wpos.z) * 0.32, wpos.y * 0.16) + 4.0) * 0.8 + (mg - 1.0) * 0.14 + 0.2 * vnoise(al * 1.7 + wpos.y * 1.3) + (up - 0.3) * 0.5);
		rock = mix(rock, mix(vec3(0.055, 0.115, 0.032), vec3(0.150, 0.215, 0.055), b2) * clamp(mg * mg, 0.25, 1.5) * mix(1.0, lit, 0.5), drape * 0.85);
		alb = mix(rock, flat_c, slope);
		vec3 rough_n = tri_nrm(cliff_normal, wpos, n, w, ct, 2.0);
		rough_n = normalize(rough_n + (tri_nrm(cliff_normal, wpos + 3.7, n, w, 2.1, 1.2) - n) * 0.7);
		rough_n = normalize(mix(rough_n, tri_nrm(moss_normal, wpos, n, w, 1.8, 1.6), drape * 0.8));
		nrm = normalize(mix(mix(n, nrm, 0.55), rough_n, face_w) + vec3(0.0, (bed_f - 0.5) * 0.45, 0.0) * (1.0 - slope) * (1.0 - drape));
		rough = mix(0.82, 0.96, slope);
	}

	// old road: flagstones half-buried, broken at the edges
	float path = smoothstep(0.35, 0.75, vcol.r + (fbm(wpos.xz * 0.6) - 0.5) * 0.5) * slope;
	vec3 pa = texture(path_albedo, wpos.xz / path_tile).rgb * path_mul;
	if (overhaul > 0.5) {
		float pl = clamp(dot(pa, vec3(0.33)) / 0.075, 0.45, 1.5);
		pa = mix(vec3(0.190, 0.162, 0.108), vec3(0.300, 0.255, 0.170), fbm(wpos.xz * 0.5)) * mix(1.0, pl, 0.6);
		if (scans > 0.5) {
			vec3 st = texture(sett_albedo, wpos.xz / 2.8).rgb;
			pa = mix(vec3(dot(st, vec3(0.33))), st, 0.75) * vec3(1.05, 0.98, 0.82);
		}
		pa = mix(pa, vec3(0.050, 0.100, 0.028), smoothstep(0.5, 0.68, fbm(wpos.xz * 0.8 + 6.0)) * 0.75);
	}
	alb = mix(alb, pa, path);
	nrm = normalize(mix(nrm, scans > 0.5 ? tri_nrm(sett_normal, wpos, n, vec3(0.0, 1.0, 0.0), 2.8, 1.2) : tri_nrm(path_normal, wpos, n, vec3(0.0, 1.0, 0.0), path_tile, 1.0), path));

	// wet umber margins by water
	float wet = clamp(vcol.g, 0.0, 1.0);
	alb *= mix(1.0, 0.55, wet);
	alb = mix(alb, alb * vec3(0.9, 0.78, 0.62), wet * 0.6);
	rough = mix(rough, 0.35, wet * 0.8);

	// corrupted ground: blackened, veined with a restrained violet
	float c = clamp(vcol.b, 0.0, 1.0);
	c *= 1.0 - heal_a.w * (1.0 - smoothstep(heal_a.z * 0.7, heal_a.z, distance(wpos.xz, heal_a.xy)));
	c *= 1.0 - heal_b.w * (1.0 - smoothstep(heal_b.z * 0.7, heal_b.z, distance(wpos.xz, heal_b.xy)));
	// Invasive, not uniform: a ragged front (noise eats the edge), ash-black ground with live moss
	// surviving in islands, and a sparse crack network that only glows deep inside, violet in the
	// cracks and amber at a few hot cores.
	float front = fbm(wpos.xz * 0.18 + 11.0);
	c = smoothstep(0.2, 0.75, c + (front - 0.5) * 0.7);
	float islands = smoothstep(0.55, 0.7, fbm(wpos.xz * 0.45 + 5.0));
	float dark = c * (1.0 - islands * 0.75) * mix(1.0, mix(0.3, 1.0, slope), overhaul);   // cliffs keep their stone
	alb = mix(alb, corrupt_color.rgb * (0.7 + fbm(wpos.xz * 2.3) * 0.6), dark * 0.9);
	rough = mix(rough, 0.55, dark * 0.6);
	float cw = crack(wpos.xz * 0.55 + vec2(fbm(wpos.xz * 0.9), fbm(wpos.xz * 0.9 + 4.0)) * 1.2);
	float line = (1.0 - smoothstep(0.015, 0.05, cw)) * slope;   // planar cracks would streak on rock faces
	float deep = smoothstep(0.55, 0.95, c) * smoothstep(0.45, 0.65, fbm(wpos.xz * 0.3 + 2.0));
	alb = mix(alb, vec3(0.01, 0.008, 0.012), line * c);
	nrm = normalize(nrm - vec3(0.0, line * c * 0.4, 0.0));
	float hot = smoothstep(0.72, 0.86, fbm(wpos.xz * 0.12 + 9.0));
	vec3 glow = mix(corrupt_glow.rgb, corrupt_amber.rgb, hot);
	float pulse = 0.75 + 0.25 * sin(TIME * 0.8 + fbm(wpos.xz * 0.2) * 6.0);
	EMISSION = glow * line * deep * 0.6 * pulse;

	alb *= 0.85 + macro * 0.3;
	ALBEDO = alb;
	ROUGHNESS = rough;
	NORMAL = normalize((VIEW_MATRIX * vec4(nrm, 0.0)).xyz);
}
