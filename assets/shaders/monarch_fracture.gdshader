shader_type spatial;
// The Monarch coming apart: broken stone lit from inside, thickest round its heart. Laid over its own skin.
render_mode blend_add, unshaded, cull_back, shadows_disabled, depth_draw_never;
uniform vec3 heart_at = vec3(0.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float hit = 0.0;
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.07);
varying vec3 wp;
float h1(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	// The islands of its skin are unwrapped at different sizes: measure each, so a crack is the same width on all of it.
	float per = max(length(dFdx(wp)) + length(dFdy(wp)), 1e-5) / max(length(dFdx(UV)) + length(dFdy(UV)), 1e-5);
	float k = exp2(floor(log2(per) + 0.5));
	vec2 q = UV * k;
	vec2 w = q + 0.35 * vec2(vn(q * 2.3), vn(q * 2.3 + 17.0));
	float a = abs(vn(w * 1.15 + 3.0) - 0.5);       // long, wandering, never closing on itself
	float b = abs(vn(w * 2.6 + 31.0) - 0.5);
	float cut = 1.0 - smoothstep(0.0, 0.022 + 0.02 * amount, a);
	float fine = (1.0 - smoothstep(0.0, 0.03, b)) * smoothstep(0.45, 0.7, vn(w * 0.8 + 9.0)) * 0.5;
	float gone = smoothstep(0.32, 0.6, vn(q * 0.7 + 50.0));      // and not everywhere
	float far = distance(wp, heart_at);
	float reach = mix(0.7, 3.1, amount);
	float near = pow(1.0 - smoothstep(0.1, reach, far), 1.3);
	float beat = 0.72 + 0.28 * sin(TIME * 5.0 - far * 2.5);
	vec3 col = mix(ember, vec3(1.0, 0.75, 0.4), cut * near);
	ALBEDO = (col * (cut + fine) * gone * near * beat * (2.4 + 3.0 * hit) + ember * pow(max(0.0, 1.0 - far / 0.95), 2.5) * (0.22 + 1.2 * hit)) * smoothstep(0.0, 0.15, amount);
}
