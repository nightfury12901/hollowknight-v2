shader_type spatial;
// The cloud sea under Aetherion: heaped, sun-lit, slowly drifting; it softens where rock stands in it.
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 lit : source_color = vec3(1.0, 0.91, 0.78);
uniform vec3 shade : source_color = vec3(0.50, 0.59, 0.74);
uniform vec3 far_col : source_color = vec3(0.86, 0.87, 0.88);
uniform vec2 sun_xz = vec2(-0.7, 0.7);
uniform float west = 0.0;        // 1 = the Sanctuary is hidden and cloud lies there too
uniform float layer = 0.0;
uniform float dusk = 0.0;         // a boss has shut the sky (boss_mood.gd)
uniform float dusk_flash = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 wp;
// Billows: rounded heaps, not ripples. Inverted cell-like noise gives domed tops with dark creases.
float puff(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); float d = 1.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 o = vec2(hash(i + g), hash(i + g + 41.7));
		vec2 q = g + o - f; d = min(d, dot(q, q));
	}
	return 1.0 - d;
}
float heap(vec2 p) {
	p += (vec2(vn(p * 1.3), vn(p * 1.3 + 9.0)) - 0.5) * 0.7;
	return puff(p) * 0.58 + puff(p * 2.6 + 3.0) * 0.28 + puff(p * 6.3 + 8.0) * 0.14;
}
// Depth runs 0..1 on Forward+ and -1..1 on the Compatibility renderer.
vec4 ndc(vec2 uv, float z) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
#else
	return vec4(uv * 2.0 - 1.0, z, 1.0);
#endif
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float d = 1.0 - smoothstep(300.0, 800.0, length(wp.xz - vec2(380.0, 0.0)));
	float up = (fbm(wp.xz * 0.016 + vec2(TIME * 0.004, 0.0)) - 0.45) * 13.0 * d;
	VERTEX.y += up; wp.y += up;
}
void fragment() {
	vec2 drift = vec2(TIME * 0.0032, TIME * 0.0015) + layer * 17.0;
	vec2 p = wp.xz * 0.021 + drift;
	float h = heap(p);
	float l = clamp((h - heap(p + sun_xz * 0.16)) * 1.9 + 0.50, 0.0, 1.0);
	float dist = length(wp.xz - CAMERA_POSITION_WORLD.xz);
	float big = fbm(wp.xz * 0.006 + drift * 0.3);
	vec3 c = mix(shade, lit, smoothstep(0.15, 0.85, l * 0.75 + h * 0.35 + (big - 0.5) * 0.5));
	c = mix(c, far_col, smoothstep(180.0, 1000.0, dist));
	float z = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * ndc(SCREEN_UV, z);
	float soft = clamp((-v.z / v.w + VERTEX.z) / mix(8.0, 20.0, h), 0.0, 1.0);
	float a = layer < 0.5 ? 1.0 : smoothstep(0.62, 0.82, h + (big - 0.5) * 0.4) * 0.8 * (1.0 - smoothstep(300.0, 700.0, dist));
	a *= mix(smoothstep(140.0, 172.0, wp.x), 1.0, west);
	ALBEDO = mix(c, vec3(dot(c, vec3(0.3, 0.55, 0.15))) * vec3(0.20, 0.25, 0.34) * (1.0 + 2.0 * dusk_flash), dusk);
	ALPHA = a * soft * soft * (3.0 - 2.0 * soft);
}
