shader_type spatial;
// One stroke of a brush the size of the blow: black and white bristles, dry at the ends, with a burning line in it.
// The mesh is a flat strip (UV.x along the stroke, UV.y across it); the bend, the width and the taper are made here.
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float a0 = -0.6;            // where the stroke begins and ends, radians
uniform float a1 = 3.4;
uniform float radius = 2.6;
uniform float width = 0.8;          // at its fattest
uniform float squash = 1.0;         // an ellipse: how deep it is against how wide
uniform float lift = 0.0;           // it climbs as it goes
uniform float straight = 0.0;       // 1 = a line, not an arc: radius is its half length
uniform float head = 1.0;           // how much of it has been drawn
uniform float age = 0.0;            // 0 wet .. 1 gone
uniform float heat = 1.0;           // the burning line
uniform float white = 0.5;          // how much of the ink is white
uniform float dense = 1.0;
uniform float seed = 0.0;
uniform vec3 hot : source_color = vec3(1.0, 0.78, 0.22);

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
	float u = UV.x;
	// Fat two thirds of the way along, a needle at either end: the pressure of a hand.
	float w = pow(sin(3.14159 * pow(u, 1.35)), 0.75) * width;
	float v = UV.y - 0.62;
	if (straight > 0.5) {
		VERTEX = vec3((u * 2.0 - 1.0) * radius, v * w, 0.0);
	} else {
		float a = mix(a0, a1, u);
		float r = radius + v * w;
		VERTEX = vec3(cos(a) * r, lift * (u - 0.5), -sin(a) * r * squash);
	}
	NORMAL = vec3(0.0, 1.0, 0.0);
}
void fragment() {
	float u = UV.x;
	float v = UV.y;
	float len = radius * (straight > 0.5 ? 2.0 : abs(a1 - a0));
	float along = u * len;
	// Bristles: long threads that run the whole way and break up where the brush is dry.
	float hair = noise(vec2(v * 22.0 + seed, along * 0.30 + seed)) * 0.5 + noise(vec2(v * 64.0 - seed, along * 0.55)) * 0.5;
	float wide = noise(vec2(v * 6.0 + seed * 1.7, along * 0.22));
	float ends = smoothstep(0.0, 0.22, u) * (1.0 - smoothstep(0.80, 1.0, u) * 0.75);
	float side = smoothstep(0.0, 0.16, v) * (1.0 - smoothstep(0.86, 1.0, v));
	float dry = mix(0.80, 0.37, ends) + (1.0 - side) * 0.40 + age * 0.80 + (1.0 - smoothstep(0.0, 0.62, v)) * 0.30;
	float ink = smoothstep(dry - 0.05, dry + 0.05, hair * 0.85 + wide * 0.35) * dense;
	float drawn = 1.0 - smoothstep(head - 0.03, head + 0.005, u);
	ink *= drawn;
	// Which bristles carried white: broad bands, with the odd thread of the other colour in each.
	float band = smoothstep(0.02, -0.02, wide * 0.45 + hair * 0.55 - white);
	vec3 col = mix(vec3(0.012, 0.012, 0.016), vec3(0.94, 0.94, 0.92), band);
	float a = clamp(ink * (1.0 - smoothstep(0.55, 1.0, age)), 0.0, 1.0);
	// The line of fire: white hot in the middle, its colour round it, brightest just behind the point of the brush.
	float at = 0.62 + (noise(vec2(along * 0.6, seed)) - 0.5) * 0.05;
	float d = abs(v - at);
	float run = mix(0.55, 1.0, smoothstep(head - 0.55, head, u)) * smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.9, 1.0, u));
	float h = heat * drawn * run;
	float core = smoothstep(0.11 * h + 0.004, 0.02 * h, d) * smoothstep(0.02, 0.2, h);
	float glow = exp(-d * mix(14.0, 5.0, clamp(h, 0.0, 1.0))) * h * smoothstep(0.0, 0.3, v) * (1.0 - smoothstep(0.8, 1.0, v));
	vec3 fire = mix(hot, vec3(1.0), 0.72) * core * 3.0 + hot * glow * 2.4;
	ALBEDO = col * a * (1.0 - core) + fire;
	ALPHA = clamp(a * (1.0 - glow * 0.25) + core * 0.9, 0.0, 1.0);
}
