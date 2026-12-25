shader_type spatial;
// Aetherion's stone: painted_stone.gdshader taken a step nearer to real limestone. The painted colour
// drift and worn arrises stay; scanned rock adds beds, pits, cracks, lichen and long rain stains.
// Broad painted colour drift, warm worn arrises, cool recesses, moss on tops and damp feet. A scan
// only lends fine normal grain. Vertex colour: R = occlusion, G = worn edge, B = damp.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec3 base : source_color = vec3(0.80, 0.72, 0.57);
uniform vec3 warm : source_color = vec3(0.90, 0.77, 0.55);
uniform vec3 cool : source_color = vec3(0.56, 0.54, 0.52);
uniform vec3 edge_col : source_color = vec3(0.97, 0.90, 0.75);
uniform vec3 deep_col : source_color = vec3(0.30, 0.25, 0.23);
uniform vec3 moss_a : source_color = vec3(0.24, 0.36, 0.13);
uniform vec3 moss_b : source_color = vec3(0.47, 0.55, 0.22);
uniform float moss = 0.4;
uniform float grain = 0.45;
uniform float grain_tile = 1.7;
uniform float grain_mix = 0.32;     // how strongly the scan shows in the colour (bark wants more than stone)
uniform sampler2D grain_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_alb : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bed_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float bed_mix = 0.6;
uniform float lichen = 0.5;
varying vec3 wp;
varying vec3 wn;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 7.0) * 0.3 + vn(p * 4.6 + 3.0) * 0.15; }
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
uniform vec3 course = vec3(1.2, 0.55, 0.0);   // painted masonry for plain walls: block length, height, strength
uniform float strata = 0.0;  // bedded cliff rock on large plain faces: broken ledges, dark seams, grass
uniform float snow_z = -1000.0;   // ledges north of this carry snow
uniform float plain = 0.0;   // 1 = mesh without painted vertex data
void fragment() {
	vec4 vc = mix(COLOR, vec4(0.92, 0.12, 0.08, 1.0), plain);
	vec3 n = normalize(wn);
	vec3 w = pow(abs(n), vec3(4.0)); w /= w.x + w.y + w.z;
	vec2 uv = w.y > 0.5 ? wp.xz : (w.x > w.z ? wp.zy : wp.xy);
	float big = fbm(uv * 0.32 + wp.y * 0.05);
	float mid = fbm(uv * 1.25 + 11.0);
	// Brush-like strokes: stretched noise quantised softly, so tone changes in strokes, not speckle.
	float stroke = fbm(vec2(uv.x * 2.4 + mid * 1.5, uv.y * 0.9));
	stroke = mix(stroke, floor(stroke * 6.0) / 6.0 + 0.08, 0.6);
	vec3 c = mix(base, warm, smoothstep(0.38, 0.68, big));
	c = mix(c, cool, smoothstep(0.58, 0.8, mid) * 0.42);
	c *= 0.84 + stroke * 0.34;
	float g = dot(texture(grain_alb, uv / grain_tile).rgb, vec3(0.33));
	float gs = dot(textureLod(grain_alb, uv / grain_tile, 6.0).rgb, vec3(0.33));
	c *= clamp(mix(1.0, g / max(gs, 0.02), grain_mix), 0.62 - 0.3 * max(grain_mix - 0.32, 0.0), 1.3 + max(grain_mix - 0.32, 0.0));
	vec3 bd = texture(bed_alb, uv / 4.6).rgb;
	float bl = dot(bd, vec3(0.33)) / 0.183;
	c *= mix(1.0, clamp(bl, 0.35, 1.75), bed_mix) * mix(vec3(1.0), bd / max(dot(bd, vec3(0.33)), 0.01), bed_mix * 0.35);
	float ck = 1.0 - smoothstep(0.0, 0.016, abs(vn(uv * 0.42 + 0.4 * vn(uv * 2.6) + 5.0) - 0.5));
	c *= 1.0 - 0.5 * ck * bed_mix * smoothstep(0.45, 0.65, fbm(uv * 0.23 + 40.0));
	float lic = smoothstep(0.60, 0.70, fbm(uv * 3.1 + 60.0)) * smoothstep(0.46, 0.62, fbm(uv * 0.37 + 70.0)) * lichen;
	c = mix(c, mix(vec3(0.33, 0.325, 0.26), vec3(0.40, 0.29, 0.10), step(0.72, vn(uv * 0.9 + 8.0))), lic * 0.6);
	// Rain streaks on upright faces.
	float streak = fbm(vec2((wp.x + wp.z) * 1.4, wp.y * 0.13));
	c *= 1.0 - 0.62 * smoothstep(0.42, 0.74, streak) * (1.0 - abs(n.y));
	float ao = vc.r;
	c = mix(deep_col * c * 1.5, c, smoothstep(0.1, 0.85, ao));
	float chip = smoothstep(0.3, 0.6, fbm(uv * 5.0));
	c = mix(c, edge_col, clamp(vc.g * 1.5, 0.0, 1.0) * (0.35 + 0.5 * chip));
	float jn = 0.0;
	if (course.z > 0.0 && w.y < 0.5) {
		float row = floor(wp.y / course.y);
		float u = (w.x > w.z ? wp.z : wp.x) + mod(row, 2.0) * 0.5 * course.x + hash(vec2(row, 3.0)) * 0.35 * course.x;
		float col = floor(u / course.x);
		vec2 f = vec2(u - col * course.x, wp.y - row * course.y);
		float e = min(min(f.x, course.x - f.x), min(f.y, course.y - f.y)) + (mid - 0.5) * 0.05;
		jn = (1.0 - smoothstep(0.006, 0.034, e)) * course.z;
		c *= mix(1.0, 0.88 + 0.24 * hash(vec2(row, col)), course.z);
		c = mix(c, edge_col * 0.9, smoothstep(0.05, 0.075, e) * (1.0 - smoothstep(0.075, 0.11, e)) * 0.12 * course.z);
		c = mix(c, deep_col * 0.8, jn * 0.8);
	}
	vec3 bend = vec3(0.0);
	float ledge = 0.0;
	if (strata > 0.0) {
		float along = (w.x > w.z ? wp.z : wp.x);
		float warp = fbm(uv * 0.11) * 3.4 + fbm(uv * 0.5) * 0.7;
		float b = (wp.y + warp) / 1.9;
		float id = floor(b);
		float bf = fract(b);
		float broken = vn(vec2(along * 0.45, id * 7.3));
		float tone = hash(vec2(id, 5.0));
		c *= mix(1.0, 0.72 + 0.5 * tone, strata);
		float seam = (1.0 - smoothstep(0.0, 0.16, bf)) * smoothstep(0.25, 0.6, broken);
		c = mix(c, deep_col * 0.9, seam * 0.75 * strata);
		c = mix(c, edge_col, smoothstep(0.78, 0.97, bf) * smoothstep(0.4, 0.75, broken) * 0.4 * strata);
		float crack = 1.0 - smoothstep(0.0, 0.05, abs(vn(vec2(along * 0.32 + id * 3.7, wp.y * 0.07)) - 0.5));
		c = mix(c, deep_col, crack * 0.5 * strata * (1.0 - w.y));
		bend = vec3(0.0, (bf - 0.45) * 0.5, 0.0) * strata * (1.0 - w.y);
		ledge = smoothstep(0.7, 0.95, bf) * smoothstep(0.45, 0.7, broken) * strata;
	}
	float damp = vc.b * (0.5 + 0.5 * mid);
	c = mix(c, c * vec3(0.66, 0.68, 0.56), damp * 0.75);
	float mm = smoothstep(0.52, 0.72, fbm(uv * 0.8 + 31.0) + (n.y - 0.55) * 0.45 + damp * 0.22 + (1.0 - ao) * 0.12 + jn * 0.07 + ledge * 0.3 - (0.5 - moss) * 0.6);
	mm *= smoothstep(-0.25, 0.55, n.y + damp * 0.4 + ledge * 0.6);
	vec3 mc = mix(moss_a, moss_b, fbm(uv * 2.7)) * (0.75 + 0.5 * vn(uv * 24.0));
	c = mix(c, mc, mm * 0.9);
	float sn = smoothstep(0.35, 0.6, n.y + ledge * 0.45 + (mid - 0.5) * 0.3) * (1.0 - smoothstep(snow_z - 8.0, snow_z + 6.0, wp.z));
	c = mix(c, vec3(0.86, 0.89, 0.94), sn);
	ALBEDO = c;
	ROUGHNESS = mix(0.86, 0.95, mm) - damp * 0.12;
	SPECULAR = 0.35;
	AO = mix(1.0, ao, 0.8);
	AO_LIGHT_AFFECT = 0.55;
	vec2 t = texture(grain_nrm, uv / grain_tile).xy * 2.0 - 1.0 + (texture(bed_nrm, uv / 4.6).xy * 2.0 - 1.0) * bed_mix * 0.9;
	vec3 tn = w.y > 0.5 ? vec3(t.x, 0.0, t.y) : (w.x > w.z ? vec3(0.0, t.y, t.x) : vec3(t.x, t.y, 0.0));
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tn * grain + bend), 0.0)).xyz);
}
