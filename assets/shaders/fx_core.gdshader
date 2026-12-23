shader_type spatial;
// Opaque dark core with a stepped glowing rim: used for the Void Orb so it reads as a HOLE in the glyph field.
render_mode unshaded, cull_back;

uniform vec3 rim_tint : source_color = vec3(0.6, 0.36, 1.0);
uniform vec3 core_color : source_color = vec3(0.01, 0.0, 0.03);
uniform float rim_energy = 1.8;
uniform float rim_pow = 2.0;
uniform float steps = 4.0;
uniform float flash = 0.0;
uniform float swirl = 1.0;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z);
}

void fragment() {
	float ndv = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float f = pow(1.0 - ndv, rim_pow);
	float ang = atan(NORMAL.y, NORMAL.x) + TIME * 4.5 * swirl;
	float tooth = step(0.45, hash21(vec2(floor(ang * 4.0), floor(TIME * 12.0))));
	f = clamp(f + tooth * 0.16 * step(0.32, f), 0.0, 1.0);
	float q = floor(f * steps + 0.5) / steps;
	vec3 rim = mix(rim_tint, vec3(1.0), clamp(flash + step(0.85, q) * 0.45, 0.0, 1.0)) * rim_energy;
	vec3 core = mix(core_color, vec3(1.0), flash * 0.85);
	ALBEDO = mix(core, rim, q);
}
