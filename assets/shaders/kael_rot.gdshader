shader_type spatial;
// Laid over Kael's body: the fragment's veins creeping up from his left hand (`reach`), and the outline
// of light the Shadow Arts give him (`aura`). Nothing is drawn while both are off.
render_mode blend_premul_alpha, unshaded, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 aura = vec4(0.0);
uniform sampler2D rot : filter_linear_mipmap, repeat_disable, hint_default_black;   // r = vein, g = how far along the road from hand to eyes
uniform float reach : hint_range(0.0, 1.3) = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform float ember : hint_range(0.0, 2.0) = 0.0;      // light in the veins: only when the fragment is awake
uniform float flesh = 1.0;                             // 1 skin, 0 armour and cloth
void fragment() {
	vec2 r = texture(rot, UV).rg;
	float at = r.g * 1.2;
	float here = smoothstep(reach, reach - 0.16, at) * strength * step(at, 1.15);
	float near = smoothstep(0.55, 1.1, length(VERTEX));      // he dissolves when the camera is this close
	float vein = smoothstep(mix(0.10, 0.22, flesh), mix(0.42, 0.75, flesh), r.r) * here;
	float core = smoothstep(mix(0.38, 0.72, flesh), mix(0.85, 1.0, flesh), r.r) * here;
	float bruise = smoothstep(0.02, 0.45, r.r) * here * 0.30 * flesh;
	float a = clamp(vein * mix(0.72, 0.84, flesh) + bruise, 0.0, 0.92) * near;
	float beat = 0.72 + 0.28 * sin(TIME * 2.1 - at * 7.0);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	vec3 dark = mix(vec3(0.012, 0.008, 0.016), vec3(0.030, 0.008, 0.032), flesh);
	ALBEDO = dark * a + vec3(0.34, 0.10, 0.62) * core * ember * beat * near + aura.rgb * f * aura.a * 0.55;
	ALPHA = a;
	if (a < 0.004 && aura.a < 0.01) { discard; }
}
