shader_type canvas_item;
// The finished picture of the world, on its way to the screen. A heavy blow drains the colour out of everything that is
// not burning, ink closes in from the corners and the edges of things part for a moment. A memory does the same for longer.
uniform float drain = 0.0;          // 0 .. 1 the world goes grey
uniform float keep = 1.0;           // 1 = what is red or gold stays
uniform float corner = 0.0;         // ink in the corners
uniform float split = 0.0;          // red and blue part, in thousandths of the picture
uniform float rush = 0.0;           // everything is pulled out from `centre`
uniform vec2 centre = vec2(0.5);
uniform float paper = 0.0;          // the grey goes warm and high, like an old print
uniform float dark = 0.0;           // to black
uniform float seed = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
void fragment() {
	vec2 uv = UV;
	vec3 c = texture(TEXTURE, uv).rgb;
	vec2 off = uv - centre;
	if (split > 0.01) {
		vec2 d = normalize(off + 0.0001) * split * 0.001 * smoothstep(0.0, 0.35, length(off));
		c = vec3(texture(TEXTURE, uv + d).r, c.g, texture(TEXTURE, uv - d).b);
	}
	if (rush > 0.01) {
		vec3 s = c;
		for (int i = 1; i < 7; i++) s += texture(TEXTURE, uv - off * rush * 0.012 * float(i) * smoothstep(0.08, 0.5, length(off))).rgb;
		c = s / 7.0;
	}
	if (drain > 0.003 || paper > 0.003) {
		float l = dot(c, vec3(0.30, 0.59, 0.11));
		float hi = max(c.r, max(c.g, c.b));
		float sat = (hi - min(c.r, min(c.g, c.b))) / max(hi, 0.02);
		float warm = smoothstep(0.38, 0.72, sat) * smoothstep(0.30, 0.62, c.r) * step(c.b, c.r) * keep;
		vec3 grey = vec3(mix(l, smoothstep(0.03, 1.0, l), 0.5) * 0.74);
		grey = mix(grey, pow(grey, vec3(0.86)) * vec3(1.0, 0.975, 0.93), paper);
		c = mix(c, grey, max(drain, paper) * (1.0 - warm));
	}
	if (corner > 0.003) {
		vec2 q = (uv - 0.5) * vec2(1.0, 0.86);
		float ang = atan(q.y, q.x);
		float r = length(q) + (noise(vec2(ang * 3.0 + seed, length(q) * 5.0)) - 0.5) * 0.16 + (noise(vec2(ang * 22.0, length(q) * 3.0 + seed)) - 0.5) * 0.05;
		c *= 1.0 - smoothstep(0.80 - 0.30 * corner, 0.86 - 0.16 * corner, r) * min(corner * 1.4, 0.94);
	}
	COLOR = vec4(c * (1.0 - dark), 1.0);
}
