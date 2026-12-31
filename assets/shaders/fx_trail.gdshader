shader_type spatial;
// The cut a blade leaves: a burning edge at the tip's path and torn streaks of air behind it.
// UV.x = age (0 new, 1 gone), UV.y = hilt to tip, UV2.x = metres travelled, COLOR = tint and speed.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float weight = 0.0;   // 0 quick cut, 1 heavy blow: how much of the sweep shows
uniform float ribbon = 0.0;   // 1 = one smooth ribbon the width of the blade
uniform float veil = 0.0;     // 1 = the curtain of light Ilyra moves in: threads of it, bright enough to follow
uniform float inked = 0.0;    // 1 = bristles (ink.gd)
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
	ALBEDO = mix(air, mix(COLOR.rgb, vec3(1.0), mix(0.3, 0.12, dark)) * mix(1.7, 3.0, dark), clamp(edge * 1.4, 0.0, 1.0));
	if (ribbon > 0.5) {
		float body = smoothstep(0.0, 0.75, v) * (1.0 - smoothstep(0.97, 1.0, v));
		float fade = fresh * fresh * smoothstep(0.0, 0.05, UV.x + 0.02);
		float air_ = 0.75 + 0.25 * noise(vec2(UV2.x * 0.7, v * 9.0));
		ALBEDO = mix(COLOR.rgb * mix(0.62, 0.95, body), COLOR.rgb * 1.25, smoothstep(0.80, 0.97, v) * fresh);
		ALPHA = clamp(body * fade * air_ * mix(0.42, 0.62, weight) * COLOR.a, 0.0, 1.0);
		if (inked > 0.5) {
			// A brush drawn through the air: black and white bristles with the colour burning along the point.
			float hair = noise(vec2(v * 30.0, UV2.x * 0.5)) * 0.6 + noise(vec2(v * 80.0, UV2.x * 1.1)) * 0.4;
			float ink = smoothstep(0.30 + UV.x * 0.55, 0.42 + UV.x * 0.55, hair + 0.35 * v) * smoothstep(0.05, 0.4, v) * (1.0 - smoothstep(0.98, 1.0, v));
			float hot = smoothstep(0.80, 0.93, v) * (1.0 - smoothstep(0.975, 1.0, v)) * pow(fresh, 1.4);
			vec3 col = mix(vec3(0.012), vec3(0.93), step(0.52, hair));
			ALBEDO = mix(col, mix(COLOR.rgb, vec3(1.0), 0.45) * 2.4, clamp(hot, 0.0, 1.0));
			ALPHA = clamp(max(ink * 0.92 * (1.0 - UV.x * UV.x), hot) * min(1.0, COLOR.a * 1.6), 0.0, 1.0);
		}
		if (veil > 0.5) {
			float thread = smoothstep(0.35, 0.8, noise(vec2(v * 26.0, UV2.x * 0.8)));
			float hem = smoothstep(0.0, 0.12, v) * (1.0 - smoothstep(0.80, 1.0, v));
			ALBEDO = mix(COLOR.rgb, vec3(1.0, 0.93, 0.76), thread) * mix(0.9, 1.5, thread * fresh);
			ALPHA = clamp(hem * smoothstep(0.1, 1.1, UV2.x) * smoothstep(0.02, 0.22, UV.x) * pow(fresh, 0.9) * mix(0.10, 0.62, thread), 0.0, 0.62);
		}
	} else ALPHA = clamp((edge * mix(0.75, 1.0, dark) + wash * mix(0.55, 1.0, dark)) * COLOR.a, 0.0, 1.0);
}
