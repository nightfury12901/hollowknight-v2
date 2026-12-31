shader_type spatial;
// Where the blade has been: open cuts that stay on a boss for the rest of its fight, wet at first, running down whatever
// they were made in and going dark. Laid over its own skin (scripts/combat/wounds.gd).
render_mode blend_mix, depth_draw_never, shadows_disabled;
const int MOST = 10;
uniform vec4 at[10];        // world place, how big (0 = none)
uniform vec4 way[10];       // the way the cut runs, world; how long ago it was made
uniform vec3 blood : source_color = vec3(0.20, 0.006, 0.006);
uniform vec3 deep : source_color = vec3(0.45, 0.03, 0.02);
uniform float glow = 0.0;   // the Monarch and the Warden are lit from inside
uniform float runs = 1.0;    // how far it runs down: on a hide with no straight fall under the cut it is a band, not a trickle
varying vec3 wp;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * 0.002;
}
void fragment() {
	float a = 0.0; float cut = 0.0; float wet = 0.0;
	for (int i = 0; i < MOST; i++) {
		float r = at[i].w;
		if (r <= 0.0) continue;
		vec3 d = wp - at[i].xyz;
		float reach = r * 3.4;
		if (dot(d, d) > reach * reach) continue;
		float seed = float(i) * 7.3;
		float age = way[i].w;
		vec3 s = way[i].xyz;
		float along = dot(d, s);
		float off = length(d - s * along);
		// the cut itself: long, thin, pointed at both ends, not quite straight
		float u = clamp(abs(along) / (r * 0.95), 0.0, 1.0);
		float half_w = r * 0.17 * (1.0 - u * u) * (0.75 + 0.5 * noise(vec2(along * 40.0, seed)));
		float open = smoothstep(half_w, half_w * 0.55, off * (1.0 + 0.0 * seed)) * step(u, 0.995);
		// what has soaked round it
		float ang = noise(vec2(along * 13.0 / max(r, 0.05) * 0.25 + seed, off * 9.0 / max(r, 0.05) * 0.3));
		float soak = smoothstep(0.75, 0.35, length(vec2(along * 0.62, off * 1.25)) / r + 0.42 * ang) * smoothstep(0.0, 0.25, age);
		// and what runs from it
		vec2 side = vec2(d.x, d.z);
		float col = dot(side, normalize(vec2(s.x, s.z) + vec2(0.001, 0.0013)));
		float lane = noise(vec2(col * 26.0 / clamp(r * 4.0, 0.6, 2.0) + seed, seed));
		float runlen = r * 3.0 * runs * smoothstep(0.42, 0.95, lane) * smoothstep(0.0, 3.5, age);
		float run = step(d.y, 0.02) * smoothstep(0.50, 0.62, lane) * smoothstep(runlen, runlen * 0.82, -d.y) * smoothstep(r * 0.95, r * 0.6, length(side)) * step(0.01, runlen);
		a = max(a, max(open, max(soak * 0.94, run * 0.96)));
		cut = max(cut, open);
		wet = max(wet, (1.0 - smoothstep(4.0, 22.0, age)) * max(open, max(soak, run)));
	}
	if (a < 0.02) discard;
	vec3 c = blood * mix(0.42, 1.0, wet);
	ALBEDO = mix(c, deep, cut * 0.8);
	EMISSION = deep * cut * glow;
	ROUGHNESS = mix(0.75, 0.24, wet);
	SPECULAR = 0.4;
	ALPHA = a;
}
