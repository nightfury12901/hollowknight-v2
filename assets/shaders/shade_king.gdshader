shader_type spatial;
// The one who walks beside him: a tall shape with no face, black as wet ink, coming apart at the hem and at the edges.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_disabled, shadows_disabled, fog_disabled;
uniform float alpha = 1.0;
uniform float feet = 0.0;           // world height of the ground under him
uniform float tall = 2.2;
uniform float seed = 0.0;
uniform vec3 rim : source_color = vec3(0.86, 0.88, 0.92);
uniform float rim_power = 0.55;
uniform float rim_tight = 3.0;      // higher: only the very edge of him is lit, and no seam or socket shows
varying vec3 wp;
float hash(vec3 p) { p = fract(p * 0.1031); p += dot(p, p.zyx + 31.32); return fract((p.x + p.y) * p.z); }
float noise(vec3 p) {
	vec3 i = floor(p); vec3 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float h = clamp((wp.y - feet) / tall, 0.0, 1.0);
	float n = noise(wp * vec3(9.0, 4.0, 9.0) + vec3(seed, -TIME * 1.1, 0.0)) * 0.65 + noise(wp * vec3(27.0, 9.0, 27.0) + vec3(0.0, -TIME * 2.0, seed)) * 0.35;
	float hold = alpha * 1.25 - (1.0 - smoothstep(0.0, 0.42, h)) * 0.72;
	if (n > hold) discard;
	float f = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), rim_tight);
	float tear = smoothstep(hold - 0.10, hold, n);
	ALBEDO = vec3(0.006, 0.006, 0.010) + rim * (f * rim_power * smoothstep(0.25, 0.9, h) + tear * 0.10);
	ALPHA = clamp(alpha * 1.6, 0.0, 0.97);
}
