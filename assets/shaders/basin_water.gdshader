shader_type spatial;
// A stone basin with water falling into it: dark, with rings running out from where each fall lands.
render_mode specular_schlick_ggx, cull_back;
uniform vec3 deep : source_color = vec3(0.030, 0.115, 0.125);
uniform vec3 light : source_color = vec3(0.16, 0.36, 0.36);
uniform vec3 foam : source_color = vec3(0.74, 0.84, 0.85);
uniform float land = 2.75;      // how far out the falls land
uniform float falls = 9.0;
varying vec3 wp;
varying vec3 mid;
float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: neighbours always agree
	uint n = (q.x ^ q.y) * 1597334673u;
	return float((n >> 8u) & 0xffffu) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float high(vec2 q) {
	float w = 0.0;
	for (float i = 0.0; i < falls; i += 1.0) {
		float a = TAU * i / falls;
		float d = length(q - vec2(cos(a), sin(a)) * land);
		w += sin(d * 21.0 - TIME * 9.0 + i * 1.9) * exp(-d * 2.1) * 0.5;
	}
	return w + (vn(q * 3.1 + TIME * 0.35) + vn(q * 6.7 - TIME * 0.5) * 0.5 - 0.75) * 0.7;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; mid = MODEL_MATRIX[3].xyz; }
void fragment() {
	vec2 q = wp.xz - mid.xz;
	float e = 0.03;
	float h = high(q);
	vec2 g = vec2(high(q + vec2(e, 0.0)) - h, high(q + vec2(0.0, e)) - h) / e;
	float near = 9.0;
	for (float i = 0.0; i < falls; i += 1.0) {
		float a = TAU * i / falls;
		near = min(near, length(q - vec2(cos(a), sin(a)) * land));
	}
	float white = smoothstep(0.52, 0.10, near + (vn(q * 11.0 + TIME * 1.7) - 0.5) * 0.42);
	ALBEDO = mix(mix(deep, light, smoothstep(-0.2, 0.9, h) * 0.7), foam, white * 0.8);
	ROUGHNESS = mix(0.06, 0.6, white);
	SPECULAR = 0.6;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(-g.x * 0.035, 1.0, -g.y * 0.035)), 0.0)).xyz);
}
