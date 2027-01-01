shader_type spatial;
// Laid over a thing that is remembered: a cold light on its edges, and a grain in it that lifts away. k 1 = just called, 0 = as good as real.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform float k = 1.0;
uniform vec3 col : source_color = vec3(0.30, 0.72, 1.0);
varying vec3 wp;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float vn(vec3 p) { vec3 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1, 0, 0)), f.x), mix(h(i + vec3(0, 1, 0)), h(i + vec3(1, 1, 0)), f.x), f.y), mix(mix(h(i + vec3(0, 0, 1)), h(i + vec3(1, 0, 1)), f.x), mix(h(i + vec3(0, 1, 1)), h(i + vec3(1, 1, 1)), f.x), f.y), f.z); }
void vertex() { wp = mod((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, vec3(512.0)); }
void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	float g = vn(wp * 5.0 - vec3(0.0, TIME * 0.7, 0.0));
	float line_ = smoothstep(0.06, 0.0, abs(g - 0.5));
	ALBEDO = col * (f * 0.55 + line_ * 0.35 + 0.03) * k;
}
