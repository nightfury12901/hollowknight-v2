shader_type spatial;
// A long palace carpet: a woven ground, two borders, a row of eight-pointed stars, and years of salt water.
render_mode diffuse_lambert_wrap;
uniform vec3 ground : source_color = vec3(0.150, 0.185, 0.200);
uniform vec3 deep : source_color = vec3(0.075, 0.088, 0.100);
uniform vec3 thread : source_color = vec3(0.50, 0.40, 0.22);
uniform float wide = 5.0;
varying vec3 q;
float h(vec2 p) { vec3 a = fract(vec3(p.xyx) * 0.1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { q = VERTEX; }
float line(float d, float w) { float a = fwidth(d) + 0.002; return 1.0 - smoothstep(w - a, w + a, abs(d)); }
void fragment() {
	vec2 p = q.xz;
	float ex = wide * 0.5 - abs(p.x);
	vec3 c = mix(deep, ground, smoothstep(0.52, 0.56, ex));
	float g = line(ex - 0.10, 0.035) + line(ex - 0.54, 0.03) + line(ex - 0.64, 0.015);
	vec2 b = vec2(ex - 0.32, mod(p.y, 0.5) - 0.25);                  // small lozenges in the border
	g += 1.0 - smoothstep(0.09, 0.11, abs(b.x) + abs(b.y) * 0.8);
	vec2 s = vec2(p.x, mod(p.y, 3.0) - 1.5);                        // the stars down the middle
	float sq = max(abs(s.x), abs(s.y)), di = (abs(s.x) + abs(s.y)) * 0.7071;
	float st = min(sq, di);
	g += line(st - 0.62, 0.025) + line(min(sq, di) - 0.40, 0.014) + (1.0 - smoothstep(0.10, 0.12, di));
	c = mix(c, deep, (1.0 - smoothstep(0.58, 0.62, st)) * 0.75);
	vec2 v = vec2(abs(s.x) - 1.25, s.y);
	g += line(length(v) - 0.26, 0.014);
	float wear = n(p * 1.7) * 0.6 + n(p * 6.0) * 0.4;
	float walk = 1.0 - smoothstep(0.3, 1.3, abs(p.x) + (wear - 0.5));
	c = mix(c, thread, clamp(g, 0.0, 1.0) * (0.75 - 0.45 * walk) * smoothstep(0.2, 0.5, wear + 0.15));
	c = mix(c, c * 1.5 + 0.012, walk * 0.30);
	c = mix(c, vec3(0.24, 0.27, 0.25), 0.35 * smoothstep(0.62, 0.80, n(p * 0.6 + 7.0) * 0.6 + wear * 0.4));   // salt
	float far_ = 1.0 - smoothstep(4.0, 12.0, -VERTEX.z);
	c *= 1.0 - far_ * 0.22 * (0.5 + 0.5 * sin(p.y * 420.0)) * (0.6 + 0.4 * sin(p.x * 260.0));
	ALBEDO = c;
	ROUGHNESS = 0.93;
	SPECULAR = 0.2;
}
