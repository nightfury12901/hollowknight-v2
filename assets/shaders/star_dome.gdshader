shader_type spatial;
// Carved astronomical ceilings: night-blue plaster, raised gold orbits, the zodiac band, figures of
// stars joined by gold wire. The chart is laid over the vault from its crown (object space, Y up).
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 night : source_color = vec3(0.050, 0.095, 0.235);
uniform vec3 dawn : source_color = vec3(0.140, 0.260, 0.420);
uniform vec3 gold : source_color = vec3(0.86, 0.60, 0.25);
uniform float glow = 0.35;
uniform float radius = 20.0;
uniform float turn = 0.0;       // the painted sky follows the orrery
uniform float awake = 0.0;      // stars kindle when the mechanism runs
varying vec3 op;
void vertex() { op = VERTEX; }
float seg(vec2 p, vec2 a, vec2 b) { vec2 q = p - a; vec2 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)); }
void fragment() {
	vec2 p = op.xz / radius * 6.0;
	float r = length(p); float a = atan(p.y, p.x) + turn;
	vec2 q = vec2(cos(a), sin(a)) * r;
	float aa = fwidth(r) * 1.3 + 0.004;
	float m = 0.0;
	for (int i = 1; i <= 5; i++) {
		float R = float(i) * 1.12;
		m = max(m, 1.0 - smoothstep(0.022, 0.022 + aa, abs(length(q - vec2(0.10 * float(i), 0.05 * float(i))) - R)));
	}
	// degree band and rays
	float band = step(4.85, r) * step(r, 5.35);
	float tick = abs(fract(a / 6.28318 * 72.0) - 0.5) * 6.28318 / 72.0 * r;
	m = max(m, band * (1.0 - smoothstep(0.02, 0.02 + aa, tick)) * 0.8);
	m = max(m, 1.0 - smoothstep(0.035, 0.035 + aa, min(abs(r - 4.85), abs(r - 5.35))));
	m = max(m, (1.0 - smoothstep(0.018, 0.018 + aa, abs(fract(a / 6.28318 * 12.0) - 0.5) * 6.28318 / 12.0 * r)) * step(1.0, r) * step(r, 4.85) * 0.7);
	// constellations: one star in each cell of a loose grid, wired to a neighbour
	float st = 0.0; float wire = 0.0;
	vec2 g = floor(q * 1.15);
	for (int y = -1; y <= 1; y++) { for (int x = -1; x <= 1; x++) {
		vec2 c = g + vec2(float(x), float(y));
		vec2 s0 = (c + 0.15 + 0.7 * vec2(hash(c), hash(c + 31.0))) / 1.15;
		float mg = hash(c + 77.0);
		vec2 e = q - s0; float d = length(e);
		float ray = max(0.0, 1.0 - d / (0.10 + 0.13 * mg)) * (0.35 + 0.65 * pow(abs(cos(atan(e.y, e.x) * 2.0)), 8.0));
		st = max(st, smoothstep(0.12, 0.5, ray));
		vec2 c2 = c + (hash(c + 5.0) > 0.5 ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
		vec2 s1 = (c2 + 0.15 + 0.7 * vec2(hash(c2), hash(c2 + 31.0))) / 1.15;
		if (mg > 0.35) { wire = max(wire, 1.0 - smoothstep(0.010, 0.010 + aa, seg(q, s0, s1))); }
	} }
	float inner = step(r, 4.8);
	float worn = smoothstep(0.20, 0.45, fbm(op.xz * 0.5 + op.y * 0.3));
	m = max(m, max(st, wire * 0.6) * inner);
	m *= mix(0.45, 1.0, worn);
	vec3 c = mix(night, dawn, smoothstep(1.0, 6.0, r)) * (0.7 + 0.6 * fbm(op.xz * 0.9 + op.y));
	float crack = 1.0 - smoothstep(0.0, 0.02, abs(vn(op.xz * 0.35 + op.y * 0.3 + 3.0) - 0.5));
	c = mix(c, vec3(0.42, 0.40, 0.36), smoothstep(0.70, 0.74, fbm(op.xz * 0.33 + op.y * 0.2 + 13.0)));   // plaster gone
	c *= 1.0 - 0.5 * crack;
	ALBEDO = mix(c, gold, m);
	METALLIC = m * 0.55;
	ROUGHNESS = mix(0.8, 0.42, m);
	EMISSION = mix(c * 0.22, gold * 0.5, m) * glow + vec3(0.75, 0.86, 1.0) * st * inner * awake * 1.6;
}
