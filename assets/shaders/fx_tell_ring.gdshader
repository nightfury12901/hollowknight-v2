shader_type spatial;
// Where a blow will land: a thin soft edge on the floor and a faint fill that reaches it as the blow does.
// Which key answers it is said by the circle over Kael (press_mark.gd). fx_tell.gdshader has the older cracks.
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, cull_front, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 hot : source_color = vec4(1.0, 0.3, 0.1, 1.0);
uniform float ramp = 0.0;
uniform vec2 size = vec2(3.0, 6.0);   // metres
uniform float ring = 0.0;             // 1: opens from the middle, 0: runs from the near end to the far one
uniform float seed = 0.0;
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
	float d; float along;      // metres inside the edge; 0..1 along the fill
	if (ring > 0.5) { float r = length(lp.xz / (size * 0.5)); d = (1.0 - r) * min(size.x, size.y) * 0.5; along = r; }
	else { vec2 q = size * 0.5 - abs(lp.xz); d = min(q.x, q.y); along = 0.5 - lp.z / size.y; }
	float inside = smoothstep(0.0, 0.04, d);
	float edge = inside * (1.0 - smoothstep(0.05, 0.11, d)) + inside * exp(-d * 5.0) * 0.25;
	float fill = inside * (1.0 - smoothstep(ramp - 0.06, ramp, along)) * 0.13;
	float a = (edge * mix(0.35, 0.85, ramp) + fill) * smoothstep(0.0, 0.12, ramp);
	ALBEDO = hot.rgb * mix(0.8, 1.3, ramp);
	ALPHA = on * clamp(a, 0.0, 0.9);
}
