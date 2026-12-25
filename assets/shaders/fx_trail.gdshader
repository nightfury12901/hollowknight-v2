shader_type spatial;
// The cut a blade leaves: a burning edge at the tip's path and torn streaks of air behind it.
// UV.x = age (0 new, 1 gone), UV.y = hilt to tip, UV2.x = metres travelled, COLOR = tint and speed.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float weight = 0.0;   // 0 quick cut, 1 heavy blow: how much of the sweep shows
uniform float dark = 0.0;     // 1 = the fragment is in the blade: black cut, burning edge

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	float fresh = 1.0 - UV.x;
	float v = UV.y;
	float edge = smoothstep(mix(0.88, 0.84, weight), 0.955, v) * (1.0 - smoothstep(0.975, 1.0, v)) * pow(fresh, 0.8);
	float streak = noise(vec2(UV2.x * 0.9, v * 34.0)) * 0.6 + noise(vec2(UV2.x * 2.2, v * 80.0)) * 0.4;
	// The tail frays from the hilt outward as it ages.
	float keep = smoothstep(UV.x * 0.85, UV.x * 0.85 + 0.35, streak * (0.35 + 0.75 * v));
	float wash = smoothstep(0.35, 0.95, v) * keep * pow(fresh, 1.1) * mix(0.6, mix(0.75, 0.95, dark), max(weight, dark));
	vec3 air = mix(COLOR.rgb * vec3(0.50, 0.57, 0.70), COLOR.rgb * 0.07, dark)   /* sheared air: cool and darker than the edge, so it reads on snow */;
	ALBEDO = mix(air, mix(COLOR.rgb, vec3(1.0), mix(0.45, 0.12, dark)) * 3.0, clamp(edge * 1.4, 0.0, 1.0));
	ALPHA = clamp((edge + wash) * COLOR.a, 0.0, 1.0);
}
