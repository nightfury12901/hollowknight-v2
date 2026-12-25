shader_type spatial;
// The fragment's light on Kael's outline (corruption tiers, rage): nothing at all when the aura is off.
render_mode blend_add, unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 aura = vec4(0.0);
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = aura.rgb * f * aura.a * 0.55;
	if (aura.a < 0.01) { discard; }
}
