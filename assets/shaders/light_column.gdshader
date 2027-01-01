shader_type spatial;
// A standing column of light, as in the sheet's middle tower and over the Hollow Throne: bright down its heart, grain rising in it.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 col : source_color = vec3(0.24, 0.62, 1.0);
uniform float gain = 1.0;
uniform float rise = 3.0;
uniform float foot = 0.0;       // how much of its length it takes to come up from nothing at the bottom
uniform float head = 0.55;
void fragment() {
	float f = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float edge = pow(f, 2.4);
	float y = 1.0 - UV.y;
	float g = vn(vec2(UV.x * 24.0, y * 90.0 - TIME * rise)) * 0.6 + vn(vec2(UV.x * 60.0, y * 260.0 - TIME * rise * 2.0)) * 0.4;
	float a = edge * (0.55 + 0.6 * g) * smoothstep(1.0, 1.0 - head, y) * smoothstep(0.0, max(foot, 0.0001), y);
	ALBEDO = mix(col, vec3(1.0), pow(f, 9.0) * 0.55) * gain;
	ALPHA = clamp(a, 0.0, 1.0);
}
