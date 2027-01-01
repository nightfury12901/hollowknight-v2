shader_type canvas_item;
// The start screen: a picture of the Sanctuary at the end of the day. The land comes from `plate`, the sky (white in `cut`)
// is painted here, with the crown of seven rays standing behind the giant's sword, one of them broken.
uniform sampler2D plate : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D cut : filter_linear_mipmap, repeat_disable;
uniform vec2 lean = vec2(0.0);
uniform float aspect = 1.7778;
uniform vec2 crown_at = vec2(0.672, 0.290);       // the sword's grip, in the picture
uniform float crown_r = 0.165;
float h1(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h1(i), h1(i + vec2(1, 0)), f.x), mix(h1(i + vec2(0, 1)), h1(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0, a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 13.7; a *= 0.5; } return s; }
vec2 cover(vec2 u, float zoom, vec2 push) {       // fills any shape of window without stretching
	float k = aspect / 1.7778; vec2 s = k > 1.0 ? vec2(1.0, 1.0 / k) : vec2(k, 1.0);
	return (u - 0.5) * s / zoom + 0.5 + push;
}
float line(float d, float w) { return exp(-d * d / (w * w)); }
void fragment() {
	float breath = 0.5 - 0.5 * cos(TIME * 0.05);
	vec2 far = cover(UV, 1.035 + 0.010 * breath, lean * 0.006);
	vec2 near = cover(UV, 1.045 + 0.022 * breath, lean * 0.018);
	vec2 p = vec2(far.x * 1.7778, far.y);
	// the sky
	vec2 c0 = vec2(crown_at.x * 1.7778, crown_at.y); vec2 q = p - c0; float r = length(q);
	vec3 sky = mix(vec3(0.022, 0.036, 0.078), vec3(0.100, 0.085, 0.120), smoothstep(0.0, 0.45, far.y));
	sky = mix(sky, vec3(0.42, 0.165, 0.065), smoothstep(0.22, 0.74, far.y) * (0.35 + 0.65 * exp(-pow((p.x - c0.x) * 1.15, 2.0))));
	vec2 cp = vec2(p.x * 1.5 + TIME * 0.006, p.y * 4.2); float cl = fbm(cp + 0.6 * fbm(cp * 0.7 + 5.0));
	float body = smoothstep(0.40, 0.72, cl); float edge = clamp((cl - fbm(cp + 0.10 * normalize(c0 - p + 1e-4) + 0.6 * fbm(cp * 0.7 + 5.0))) * 5.0 + 0.45, 0.0, 1.0);
	vec3 cloud = mix(vec3(0.055, 0.054, 0.085), vec3(0.78, 0.40, 0.19), edge * exp(-r * 1.9)) + vec3(0.05, 0.025, 0.015) * far.y;
	float st = h1(floor(p * 420.0)); vec2 sp = fract(p * 420.0) - 0.5;
	sky += vec3(0.75, 0.82, 1.0) * step(0.9972, st) * smoothstep(0.35, 0.0, length(sp)) * (0.35 + 0.35 * sin(TIME * (0.6 + 2.0 * fract(st * 977.0)) + st * 900.0)) * smoothstep(0.50, 0.10, far.y);
	sky = mix(sky, cloud, body * 0.80);
	// the crown
	float a = atan(q.x, -q.y); float px = 1.3 * max(fwidth(r), 0.0005); float crown = 0.0;
	float seg = 6.28318 / 7.0; float id = floor(a / seg + 0.5); float da = (a - id * seg); float broken = step(2.5, id) * step(id, 3.5);
	float gap = smoothstep(0.030, 0.045, abs(da));
	crown += line(r - crown_r, max(0.0030, px)) * (0.80 + 0.20 * vn(vec2(a * 30.0, 1.0)));
	crown += line(r - crown_r * 0.90, max(0.0014, px)) * gap * 0.75;
	crown += line(r - crown_r * 1.07, max(0.0009, px)) * 0.40;
	float tip = mix(1.50, 1.22, broken); float al = (r / crown_r - 1.07) / (tip - 1.07);      // seven rays, one snapped short
	crown += smoothstep(0.0095 * (1.0 - al), 0.0095 * (1.0 - al) - max(0.0035, px), abs(da) * r) * step(0.0, al) * step(al, 1.0) * mix(0.95, 0.35, broken);
	float pulse = 0.92 + 0.08 * sin(TIME * 0.6);
	float veil = 1.0 - 0.55 * body;
	vec3 gold = vec3(1.0, 0.64, 0.27);
	sky += gold * (crown * 1.25 * veil + 0.16 * exp(-abs(r - crown_r) * 26.0) + 0.20 * exp(-r * 4.2)) * pulse;
	// the land, with the day gone out of it: cold in the shade, warm where the crown shines on it
	vec3 day = texture(plate, near).rgb; float lum = dot(day, vec3(0.30, 0.59, 0.11));
	vec3 land = mix(vec3(lum), day, 0.62); land = pow(land, vec3(1.22)) * vec3(0.40, 0.45, 0.60);
	vec2 np = vec2(near.x * 1.7778, near.y) - c0; float nr = length(np);
	land += pow(day, vec3(1.35)) * gold * (0.95 * exp(-nr * 2.2) + 0.14) * pulse;
	float sk = texture(cut, near).r; float halo = textureLod(cut, near, 4.5).r;
	land += gold * vec3(1.0, 0.8, 0.6) * halo * exp(-nr * 3.2) * 0.16;
	vec3 col = mix(land, sky, sk);
	// mist over the snow, and falling snow
	float mist = fbm(vec2(near.x * 3.2 - TIME * 0.018, near.y * 7.0)) * smoothstep(0.62, 0.90, near.y) * smoothstep(1.06, 0.88, near.y);
	col = mix(col, vec3(0.115, 0.085, 0.085), mist * 0.55);
	vec2 w = vec2(UV.x * aspect, UV.y); float sn = 0.0;
	for (int i = 0; i < 4; i++) {
		float f = float(i); vec2 g = w * (26.0 - f * 5.5) + vec2(TIME * (0.10 + 0.05 * f) + sin(TIME * 0.3 + f) * 0.4, -TIME * (0.45 + 0.16 * f)) + lean * (f + 1.0);
		vec2 k = floor(g); vec2 o = vec2(h1(k + f * 17.0), h1(k + 7.0 + f * 17.0)) - 0.5; float d = length(fract(g) - 0.5 - o * 0.7);
		sn += smoothstep(0.050 + 0.012 * f, 0.0, d) * step(0.74, h1(k + 3.0 + f * 31.0)) * (0.16 + 0.05 * f);
	}
	col += vec3(0.95, 0.86, 0.78) * sn;
	col *= mix(0.42, 1.0, smoothstep(0.02, 0.50, UV.x)); col *= 1.0 - 0.34 * pow(length((UV - 0.5) * vec2(1.05, 1.15)), 2.4);      // quiet behind the words
	col = pow(max(col, 0.0), vec3(1.0 / 1.0)); COLOR = vec4(col + (h1(UV * 1931.0 + fract(TIME)) - 0.5) * 0.010, 1.0);
}
