shader_type spatial;
// A curtain of northern light on a hanging sheet. UV.x along it, UV.y up it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 low : source_color = vec3(0.10, 0.95, 0.62);
uniform vec3 high : source_color = vec3(0.30, 0.22, 0.85);
uniform float gain = 1.0;
uniform float seed = 0.0;
void vertex() {
	float t = TIME * 0.05;
	VERTEX.z += (vn(vec2(UV.x * 5.0 + seed + t, 1.0)) - 0.5) * 90.0 * (1.0 - UV.y * 0.6);
	VERTEX.y += (vn(vec2(UV.x * 3.0 + seed * 2.0 - t, 5.0)) - 0.5) * 60.0;
}
void fragment() {
	float t = TIME * 0.06;
	float x = UV.x * 26.0 + seed * 9.0;
	float rays = vn(vec2(x + vn(vec2(UV.x * 9.0, t)) * 4.0, t * 1.4)) * 0.6 + vn(vec2(x * 3.3 - t * 3.0, 2.0)) * 0.4;
	float body = smoothstep(0.18, 0.75, vn(vec2(UV.x * 4.0 + seed, t * 1.6)));
	float y = 1.0 - UV.y;
	float foot = smoothstep(0.0, 0.07 + 0.08 * rays, y);
	float fall = exp(-y * mix(5.5, 2.0, rays));
	float ends = smoothstep(0.0, 0.18, UV.x) * smoothstep(1.0, 0.82, UV.x);
	ALBEDO = mix(low, high, smoothstep(0.12, 0.62, y));
	ALPHA = foot * fall * body * (0.35 + 0.9 * rays) * ends * gain * 1.3;
}
