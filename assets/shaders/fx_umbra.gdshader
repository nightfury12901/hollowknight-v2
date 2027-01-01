shader_type spatial;
// The way Kael goes through the dark (shadow_travel.gd): a mouth of shadow lying on whatever ground is in the picture there.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 rim : source_color = vec3(0.60, 0.38, 1.0);
uniform float open = 0.0;             // 0 shut .. 1 wide
uniform float fade = 1.0;
uniform float glow = 1.0;
uniform vec2 size = vec2(2.0, 2.0);   // metres
uniform float seed = 0.0;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float dz = textureLod(depth_tex, SCREEN_UV, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 vp = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, dz) * 2.0 - 1.0, 1.0);
#else
	vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, dz, 1.0);
#endif
	vec3 wp = (INV_VIEW_MATRIX * vec4(vp.xyz / vp.w, 1.0)).xyz;
	vec3 lp = (inverse(MODEL_MATRIX) * vec4(wp, 1.0)).xyz;
	float on = step(abs(lp.x), size.x * 0.5) * step(abs(lp.z), size.y * 0.5) * (1.0 - smoothstep(0.30, 0.48, abs(lp.y)));
	vec2 q = lp.xz / (size * 0.5); float r = length(q); float a = atan(q.y, q.x);
	vec2 rd = vec2(cos(a), sin(a));
	float ragged = vn(rd * 2.6 + seed + TIME * 0.9) * 0.20 + vn(rd * 7.0 - seed - TIME * 1.7) * 0.13;
	float edge = (0.98 - ragged) * open;
	float body = 1.0 - smoothstep(edge - 0.16, edge, r);
	float lip = smoothstep(edge - 0.20, edge - 0.05, r) * body;
	float veins = smoothstep(0.66, 0.86, vn(lp.xz * 5.0 + vec2(TIME * 1.1, -TIME * 0.8) + seed)) * body * smoothstep(0.1, 0.8, r);
	ALBEDO = vec3(0.006, 0.003, 0.014) + rim * (lip * 0.95 + veins * 0.30) * glow;
	ALPHA = on * fade * clamp(body * 0.95, 0.0, 0.95) * step(0.001, open);
}
