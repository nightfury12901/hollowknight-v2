shader_type spatial;
// Torn shadow thrown outward (impact_fx.shroud). UV.x round the burst, UV.y from the middle to the
// curling rim. The sheet is ripped into tongues that run outward, then eaten away from the inside.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 rim : source_color = vec3(0.64, 0.36, 1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.12);
uniform float age = 0.0;
uniform float seed = 0.0;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p, float wrap) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	float x0 = mod(i.x, wrap); float x1 = mod(i.x + 1.0, wrap);
	return mix(mix(hash(vec2(x0, i.y)), hash(vec2(x1, i.y)), f.x), mix(hash(vec2(x0, i.y + 1.0)), hash(vec2(x1, i.y + 1.0)), f.x), f.y);
}
void fragment() {
	float v = UV.y;
	float run = v * 2.0 - age * 2.6 + seed;
	float bend = (noise(vec2(UV.x * 9.0, run * 0.8), 9.0) - 0.5) * 0.09;
	float x = UV.x + bend;
	float n = noise(vec2(x * 22.0, run), 22.0) * 0.42 + noise(vec2(x * 53.0, run * 2.1 + 5.0), 53.0) * 0.31 + noise(vec2(x * 140.0, run * 5.0), 140.0) * 0.27;
	// Ragged front, hollow middle that opens as it ages, and everything thins at the end.
	float front = smoothstep(1.02, 0.6, v + (n - 0.5) * 0.7);
	float hollow = smoothstep(age * 1.05 - 0.28, age * 1.05 + 0.12, v + (n - 0.5) * 0.35);
	float d = n * front * hollow;
	float cut = mix(0.2, 0.5, age * age);
	float a = smoothstep(cut, cut + 0.14, d);
	float edge = a * (1.0 - smoothstep(cut + 0.06, cut + 0.17, d));
	vec3 body = mix(vec3(0.012, 0.004, 0.022), rim * 0.09, smoothstep(0.35, 0.8, n));
	vec3 hot = mix(rim * 0.85, ember * 1.8, smoothstep(0.78, 0.9, noise(vec2(x * 90.0, run * 2.0 + 9.0), 90.0)));
	ALBEDO = mix(body, hot, edge * (1.0 - age) * 0.85);
	ALPHA = a * 0.94 * smoothstep(1.0, 0.72, age) * smoothstep(0.7, 1.9, -VERTEX.z);
}
