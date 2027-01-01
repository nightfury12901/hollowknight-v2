shader_type spatial;
// The Vigil's bell, as the floor carries it: a front of light that runs outward through the joints of the paving and
// leaves them glowing for a moment behind it. Thrown onto whatever ground is in the picture (it reads the depth).
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 hot : source_color = vec4(1.0, 0.72, 0.34, 1.0);
uniform float r = 0.0;
uniform float power = 1.0;
uniform float cracks = 0.0;           // 1: the light runs in the joints of the paving (the older look), 0: one clean wave
vec2 h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float seam(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p); float a = 8.0; float b = 8.0;
	for (int j = -1; j <= 1; j++) for (int i = -1; i <= 1; i++) { vec2 g = vec2(float(i), float(j)); float d = length(g + h2(n + g) - f); if (d < a) { b = a; a = d; } else if (d < b) { b = d; } }
	return b - a;
}
void fragment() {
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, dz) * 2.0 - 1.0, 1.0);
#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
#endif
	vec3 wp = (INV_VIEW_MATRIX * vec4(vp.xyz / vp.w, 1.0)).xyz;
	vec3 lp = wp - MODEL_MATRIX[3].xyz;
	vec3 nn = normalize(cross(dFdx(wp), dFdy(wp)));
	float on = (1.0 - smoothstep(0.25, 0.5, abs(lp.y))) * smoothstep(0.45, 0.8, abs(nn.y));
	float d = length(lp.xz) + (h2(floor(lp.xz * 1.6)).x - 0.5) * 0.30 * cracks;
	float back = r - d;
	float front = smoothstep(-0.12, 0.05, back) * (1.0 - smoothstep(0.05, 0.75, back));
	float after = smoothstep(0.0, 0.3, back) * (1.0 - smoothstep(0.3, 3.4, back));
	float line = 1.0 - smoothstep(0.02, 0.10, seam(lp.xz * 1.15));
	float k = front * (0.30 + 0.9 * line) + after * line * 0.55;
	float wave = smoothstep(-0.06, 0.0, back) * (exp(-max(back, 0.0) * 9.0) * 1.3 + exp(-max(back, 0.0) * 1.5) * 0.28);
	float echo_ = smoothstep(-0.05, 0.0, back - 0.9) * exp(-max(back - 0.9, 0.0) * 12.0) * 0.35;
	k = mix(wave + echo_, k, cracks);
	ALBEDO = hot.rgb * k * on * power;
}
