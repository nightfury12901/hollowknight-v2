shader_type spatial;
// Lava: black plates riding on the light under them, slow, torn open where they part. `flow` metres a second; `cool` 1 = set hard.
render_mode blend_mix, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec2 flow = vec2(0.12, 0.35);
uniform float cool = 0.0;
uniform float gain = 1.0;
uniform float size = 0.16;
uniform float upright = 0.0;        // a fall: measured down its own face
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 cel(vec2 p) { vec2 i = floor(p), f = fract(p); float a = 9.0, b = 9.0; for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) { vec2 o = vec2(float(x), float(y)); vec2 k = vec2(hash(i + o), hash(i + o + 17.3)); float d = length(o + 0.5 + 0.42 * sin(TIME * 0.12 + TAU * k) - f); if (d < a) { b = a; a = d; } else if (d < b) b = d; } return vec2(b - a, a); }
void fragment() {
	vec2 p = upright > 0.5 ? vec2((wp.x + wp.z) * 1.6, -wp.y * 0.45) : wp.xz;
	p -= (upright > 0.5 ? vec2(0.0, -1.6 * TIME) : flow * TIME) * (1.0 - cool);
	vec2 q = p * size + 0.55 * (vec2(fbm(p * 0.09), fbm(p * 0.09 + 31.0)) - 0.5);
	q += 0.9 * (vec2(vn(p * 0.11 + 3.0), vn(p * 0.11 + 61.0)) - 0.5) + 0.35 * (vec2(vn(p * 0.45), vn(p * 0.45 + 19.0)) - 0.5);      // torn, not cut
	vec2 a = cel(q), b = cel(q * 3.1 + 9.0);
	float part = fbm(p * 0.05 + 7.0);      // in places the plates have closed up, in others they are far apart
	float open = 1.0 - smoothstep(0.0, mix(0.015, 0.24, smoothstep(0.36, 0.68, part)), a.x);
	float thin = (1.0 - smoothstep(0.0, 0.06, b.x)) * smoothstep(0.52, 0.75, fbm(p * 0.13 + 50.0));
	float pool = smoothstep(0.60, 0.80, fbm(p * 0.07 + TIME * 0.01));
	float heat = clamp(max(open, max(thin * 0.6, pool)), 0.0, 1.0) * (0.75 + 0.35 * vn(p * 0.8 - TIME * 0.2)) * (1.0 - cool);
	float raft = smoothstep(0.40, 0.62, fbm(p * 0.018 + 21.0));      // whole floes of it have gone dark
	heat *= mix(1.0, 0.30, raft) * (0.55 + 0.75 * smoothstep(0.25, 0.75, vn(q * 0.9 + 4.0)));
	float grain = vn(p * 5.0) * 0.6 + vn(p * 11.0) * 0.4;
	vec3 crust = mix(vec3(0.012, 0.010, 0.011), vec3(0.055, 0.046, 0.044), grain);
	ALBEDO = crust * (1.0 - heat);
	vec3 hot = mix(vec3(0.36, 0.016, 0.002), vec3(0.95, 0.13, 0.008), smoothstep(0.15, 0.6, heat));
	hot = mix(hot, vec3(1.0, 0.36, 0.05), smoothstep(0.8, 1.1, heat));
	EMISSION = hot * smoothstep(0.02, 0.5, heat) * (0.45 + 0.75 * heat) * gain;
	ROUGHNESS = mix(0.75, 0.5, heat);
	SPECULAR = 0.3;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((grain - 0.5) * 0.5, 0.0, (vn(p * 5.0 + 9.0) - 0.5) * 0.5, 0.0)).xyz * (1.0 - heat));
}
