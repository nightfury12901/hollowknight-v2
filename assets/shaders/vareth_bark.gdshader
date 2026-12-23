shader_type spatial;
// Vareth bark: procedural until a scanned bark surface arrives (then set bark_tex / use_tex).
// World-space: vertical furrows on trunk sides, isotropic plates on top faces, moss creeping
// over upward faces and the north side. Corruption darkens to wet black with violet seams.
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec4 bark_a : source_color = vec4(0.3, 0.24, 0.19, 1.0);
uniform vec4 bark_b : source_color = vec4(0.11, 0.085, 0.07, 1.0);
uniform vec4 moss : source_color = vec4(0.13, 0.19, 0.08, 1.0);
uniform float moss_amount = 0.2;
uniform float furrow_scale = 1.0;
uniform float corrupt = 0.0;
uniform vec4 corrupt_glow : source_color = vec4(0.55, 0.22, 0.8, 1.0);
uniform bool use_tex = false;
uniform sampler2D bark_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tex_tile = 2.0;
uniform bool use_uv = false;          // v2 Blender trees: constant-texel bark UVs (u around, v along the grain)
uniform float tex_tint = 1.0;          // remap the scanned bark's luminance onto bark_b..bark_a
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.55 + vnoise(p * 2.13 + 7.1) * 0.3 + vnoise(p * 4.7 + 3.3) * 0.15; }
float furrow(vec2 p) {
	// stretched along the second axis: long vertical ridges with breaks
	float f = fbm(vec2(p.x * 3.2, p.y * 0.35) * furrow_scale);
	return smoothstep(0.25, 0.75, f);
}
void fragment() {
	vec3 n = normalize(wnrm);
	vec3 w = pow(abs(n), vec3(3.0)); w /= (w.x + w.y + w.z);
	float fx = furrow(wpos.zy);
	float fz = furrow(wpos.xy);
	float fy = fbm(wpos.xz * 2.4);
	float f = fx * w.x + fz * w.z + fy * w.y;
	vec3 alb = mix(bark_b.rgb, bark_a.rgb, f) * (0.85 + fbm(wpos.xz * 0.2 + wpos.y * 0.05) * 0.3);
	vec3 nm = n;
	bool uvnm = false;
	if (use_tex) {
		vec3 t;
		if (use_uv) {
			t = texture(bark_tex, UV).rgb;
			uvnm = true;
		} else {
			t = texture(bark_tex, wpos.zy / tex_tile).rgb * w.x + texture(bark_tex, wpos.xz / tex_tile).rgb * w.y + texture(bark_tex, wpos.xy / tex_tile).rgb * w.z;
		}
		float lum = dot(t, vec3(0.333));
		vec3 toned = mix(bark_b.rgb, bark_a.rgb * 1.3, smoothstep(0.12, 0.92, lum));
		alb = mix(t, toned, tex_tint) * (0.85 + fbm(wpos.xz * 0.2 + wpos.y * 0.05) * 0.3);
	} else {
		// furrow relief from the noise gradient
		float e = 0.04;
		float gx = furrow(wpos.zy + vec2(e, 0.0)) - fx;
		float gz = furrow(wpos.xy + vec2(e, 0.0)) - fz;
		nm = normalize(n + vec3(-gz * w.z * 2.5, 0.0, -gx * w.x * 2.5));
	}
	float up = clamp(n.y, 0.0, 1.0);
	float m = smoothstep(1.0 - moss_amount, 1.0 - moss_amount + 0.25, up * 0.7 + fbm(wpos.xz * 0.9 + wpos.y * 0.3) * 0.5 + clamp(-n.z, 0.0, 1.0) * 0.15);
	alb = mix(alb, moss.rgb * (0.8 + fy * 0.4), m);
	// Corruption: wet black over the wood; glow only in sparse fissure patches (not veins everywhere).
	float patchm = smoothstep(0.58, 0.72, fbm(wpos.xz * 0.35 + wpos.y * 0.12));
	float fl = fbm(wpos.xy * 1.3 + wpos.zy);
	float seam = smoothstep(0.47, 0.5, fl) * (1.0 - smoothstep(0.5, 0.53, fl)) * patchm;
	alb = mix(alb, vec3(0.03, 0.02, 0.035), corrupt * 0.85);
	EMISSION = corrupt_glow.rgb * seam * corrupt * 0.6;
	ALBEDO = alb;
	ROUGHNESS = mix(0.92, 0.5, corrupt);
	if (uvnm) {
		NORMAL_MAP = texture(bark_nrm, UV).rgb;
		NORMAL_MAP_DEPTH = 1.4;
	} else {
		NORMAL = normalize((VIEW_MATRIX * vec4(nm, 0.0)).xyz);
	}
}
