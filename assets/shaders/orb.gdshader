shader_type spatial;
// A thrown orb and its tail. part 0: the core, dark in the middle with a burning edge. part 1: soft halo.
// part 2: the tail, a cone that thins to nothing. No screen reads, so it looks the same in every renderer.
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;
uniform vec3 tint : source_color = vec3(0.6, 0.3, 1.0);
uniform vec3 heart : source_color = vec3(0.03, 0.0, 0.06);
uniform int part = 0;
varying vec3 lp;
void vertex() { lp = VERTEX; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float swirl = 0.5 + 0.5 * sin(atan(lp.y, lp.x) * 3.0 + lp.z * 18.0 - TIME * 14.0);
	if (part == 0) {
		float edge = pow(1.0 - f, 1.1);
		ALBEDO = mix(heart, tint * 1.6, clamp(edge + swirl * 0.35 * (1.0 - f * 0.6), 0.0, 1.0));
		ALPHA = 1.0;
	} else if (part == 1) {
		ALBEDO = tint * 1.3;
		ALPHA = pow(f, 2.5) * 0.55 * (1.0 - smoothstep(0.84, 0.93, f));   // open in the middle, so the core stays dark
	} else {
		ALBEDO = mix(tint * 1.4, heart, swirl * 0.4);
		ALPHA = pow(f, 1.4) * 0.6 * (1.0 - smoothstep(0.0, 1.05, lp.y + 0.55));
	}
}
