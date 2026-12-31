shader_type spatial;
// The ground giving way where a blow is about to land: cracks run out from under the attacker, their edges heat,
// grit lifts. No outline and no wash of colour: it is the floor that warns.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 hot : source_color = vec4(1.0, 0.3, 0.1, 1.0);
uniform float ramp = 0.0;
uniform vec2 size = vec2(3.0, 6.0);   // metres
uniform float ring = 0.0;             // 1: opens from the middle, 0: runs from the near end to the far one
uniform float seed = 0.0;
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i).x, h2(i + vec2(1.0, 0.0)).x, f.x), mix(h2(i + vec2(0.0, 1.0)).x, h2(i + vec2(1.0, 1.0)).x, f.x), f.y); }
float seam(vec2 p) {      // distance to the nearest edge between broken pieces
	vec2 n = floor(p); vec2 f = fract(p); vec2 mg; vec2 mr; float md = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)); vec2 r = g + h2(n + g) - f; float d = dot(r, r); if (d < md) { md = d; mr = r; mg = g; } }
	md = 8.0;
	for (int j = -2; j <= 2; j++) for (int i = -2; i <= 2; i++) { vec2 g = mg + vec2(float(i), float(j)); vec2 r = g + h2(n + g) - f; if (dot(mr - r, mr - r) > 0.0001) md = min(md, dot(0.5 * (mr + r), normalize(r - mr))); }
	return md;
}
void fragment() {
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, dz) * 2.0 - 1.0, 1.0);
#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
#endif
	vec3 wp = (INV_VIEW_MATRIX * vec4(vp.xyz / vp.w, 1.0)).xyz;
	vec3 lp = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	vec3 nn = normalize(cross(dFdx(wp), dFdy(wp)));
	float on = step(abs(lp.x), size.x * 0.5) * step(abs(lp.z), size.y * 0.5) * (1.0 - smoothstep(0.28, 0.42, abs(lp.y))) * smoothstep(0.35, 0.7, abs(nn.y));
	vec2 uv = lp.xz / size + 0.5;
	vec2 m = lp.xz;
	vec2 w = m + (vec2(vn(m * 1.7 + seed), vn(m * 1.7 + seed + 9.0)) - 0.5) * 0.5;
	float inside; float along;
	if (ring > 0.5) { float r = length((uv - 0.5) * 2.0); inside = 1.0 - smoothstep(0.72, 1.0, r + (vn(m * 1.3 + seed) - 0.5) * 0.35); along = r; }
	else { float sx = abs(uv.x - 0.5) * 2.0 + (vn(m * 1.4 + seed) - 0.5) * 0.45; inside = (1.0 - smoothstep(0.62, 1.0, sx)) * smoothstep(0.0, 0.10, uv.y) * smoothstep(0.0, 0.06, 1.0 - uv.y); along = 1.0 - uv.y; }
	float open = 1.0 - smoothstep(ramp * 1.25 - 0.18, ramp * 1.25, along + (vn(m * 2.3 + seed) - 0.5) * 0.18);
	float e = seam(w * 0.95 + seed);
	float fine = seam(w * 2.6 + seed + 4.0);
	float wide = mix(0.012, 0.06, ramp);
	float crack = max(1.0 - smoothstep(wide * 0.5, wide, e), (1.0 - smoothstep(0.02, 0.05, fine)) * 0.45 * smoothstep(0.35, 0.8, ramp));
	float glow = 1.0 - smoothstep(0.0, wide * 4.5 + 0.03, e);
	float front = smoothstep(0.16, 0.0, abs(along - ramp * 1.2 + 0.05)) * (1.0 - ramp);
	float k = inside * open;
	float heat = (0.25 + 0.75 * ramp * ramp) * (0.85 + 0.15 * sin(TIME * 22.0 * ramp));
	vec3 c = mix(vec3(0.02, 0.015, 0.012), hot.rgb * (0.8 + 1.7 * heat), clamp(crack * heat + glow * 0.30 * heat, 0.0, 1.0));
	ALBEDO = c;
	ALPHA = on * clamp(k * (crack * 0.95 + glow * (0.16 + 0.34 * heat) + 0.10 + 0.10 * ramp) + inside * front * 0.16, 0.0, 0.95);
}
