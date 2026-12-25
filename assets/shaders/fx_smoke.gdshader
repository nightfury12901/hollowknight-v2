shader_type spatial;
// Smoke, dust and shadow puffs. Each particle is a different cloud that tears apart as it ages
// (COLOR.a is its life), not a round dot that dims. No screen or depth reads: same in every renderer.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float density = 1.0;
uniform vec3 rim_tint : source_color = vec3(0.0);
uniform float rim_power = 0.0;
uniform float torn = 0.0;            // 1 = shadow: ripped tongues with hard edges instead of a soft puff
uniform vec2 clear = vec2(0.9, 2.6); // metres from the lens between which it fades in
varying float seed;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float cloud(vec2 p) { return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.29 + noise(p * 4.3 + 1.9) * 0.16; }

void vertex() {
	seed = INSTANCE_CUSTOM.z * 57.0;
	float s = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.z * 6.283 + (1.0 - COLOR.a) * 0.7;
	VERTEX.xy = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * VERTEX.xy;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float n = cloud(p * 1.9 + seed);
	float life = COLOR.a;
	float body = 1.0 - smoothstep(0.0, 0.95, r + (n - 0.5) * 0.55);
	body *= 1.0 - smoothstep(0.75, 0.98, r);          // never reaches the edge of its square
	float cut = mix(0.45, 0.02, life);
	float a = smoothstep(cut, cut + 0.85, n * body * 1.7);
	float edge = 0.0;
	if (torn > 0.5) {
		// Filaments, not puffs: ridges of folded noise, drawn out along one axis, then cut by a hard
		// threshold that climbs as it dies, so it comes apart in rags.
		vec2 w = vec2(noise(p * 2.0 + seed), noise(p * 2.0 + seed + 11.0)) - 0.5;
		vec2 q = vec2(p.x * 2.9, p.y * 0.95) + w * 2.2 + seed;
		float r1 = 1.0 - abs(2.0 * noise(q) - 1.0);
		float r2 = 1.0 - abs(2.0 * noise(q * 2.4 + 3.1) - 1.0);
		float r3 = noise(q * 7.0);
		float s = r1 * 0.55 + r2 * 0.3 + r3 * 0.15;
		float shape = 1.0 - smoothstep(0.1, 0.95, length(p * vec2(1.5, 1.0) + w * 0.5));
		float k = s * sqrt(shape);
		float at = mix(0.72, 0.40, life);
		a = smoothstep(at, at + 0.13, k);
		edge = a * (1.0 - smoothstep(at + 0.05, at + 0.2, k));
		n = s;
	}
	float lit = 0.72 + 0.5 * n;
	ALBEDO = COLOR.rgb * lit + rim_tint * rim_power * (torn > 0.5 ? edge * life : smoothstep(0.55, 0.0, a) * a);
	ALPHA = a * density * smoothstep(0.0, 0.45, life) * smoothstep(clear.x, clear.y, -VERTEX.z);   // nor covers the lens
}
