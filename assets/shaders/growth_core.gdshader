shader_type spatial;
// A growth node: thin skin over sap, veined, lit from the middle, beating.
uniform vec3 sap : source_color = vec3(1.0, 0.52, 0.14);
uniform float glow = 1.0;
uniform float hit = 0.0;
varying vec3 op;
float h1(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float vn(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec4 a = vec4(h1(i), h1(i + vec3(1,0,0)), h1(i + vec3(0,1,0)), h1(i + vec3(1,1,0)));
	vec4 b = vec4(h1(i + vec3(0,0,1)), h1(i + vec3(1,0,1)), h1(i + vec3(0,1,1)), h1(i + vec3(1,1,1)));
	vec4 c = mix(a, b, f.z);
	return mix(mix(c.x, c.y, f.x), mix(c.z, c.w, f.x), f.y);
}
void vertex() {
	op = VERTEX;
	VERTEX += NORMAL * ((vn(op * 4.0) - 0.5) * 0.20 + 0.03 * sin(TIME * 4.2 + op.y * 5.0));
}
void fragment() {
	float n = vn(op * 5.0 + vec3(0.0, TIME * 0.25, 0.0));
	float vein = 1.0 - smoothstep(0.0, 0.09, abs(vn(op * 6.5 + 7.0) - 0.5));
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float inner = pow(face, 1.8);
	ALBEDO = mix(vec3(0.20, 0.07, 0.03), vec3(0.42, 0.16, 0.05), n);
	ROUGHNESS = 0.28;
	SPECULAR = 0.6;
	EMISSION = sap * (inner * (0.35 + 0.9 * n) * (1.0 - 0.75 * vein) + 0.10) * glow + vec3(1.0, 0.8, 0.5) * hit * inner * 1.6;
}
