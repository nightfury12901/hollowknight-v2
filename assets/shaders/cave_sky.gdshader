shader_type sky;
// The far end of a cavern too large to have one: dark violet rock-smoke, and one place where light comes down and lights the dust.
uniform vec3 deep : source_color = vec3(0.075, 0.082, 0.115);
uniform vec3 smoke : source_color = vec3(0.27, 0.28, 0.345);
uniform vec3 warm : source_color = vec3(0.60, 0.41, 0.34);
uniform vec3 hot : source_color = vec3(1.0, 0.75, 0.55);
uniform vec3 sun_dir = vec3(0.0, 0.2, 1.0);
uniform float gain = 1.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y); }
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 13.7; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	vec2 to = normalize(sun_dir.xz);
	float side = dot(vec2(d.x, d.z), vec2(to.y, -to.x));                    // + = to the right of the light
	float ahead = dot(normalize(vec2(d.x, d.z) + 1e-4), to);
	vec2 uv = vec2(atan(side, ahead) * 2.6, d.y * 3.0);
	vec2 q = uv * 1.6 + 7.0;
	float warp = fbm(uv * 2.3 + 3.0);
	float n = fbm(q + 0.9 * warp);
	float n2 = fbm(q + 0.9 * warp + vec2(-0.05 * sign(side), -0.12));
	float lit = clamp((n - n2) * 6.0 + 0.45, 0.0, 1.0);
	float body = smoothstep(0.34, 0.66, n);
	float near_ = exp(-pow(side * 2.5, 2.0)) * smoothstep(0.0, 0.6, ahead);        // how close to the light
	float up = smoothstep(-0.1, 0.8, d.y);
	vec3 c = mix(smoke, deep, clamp(up * 1.1 + (1.0 - near_) * 0.45, 0.0, 1.0));
	c *= 0.55 + 0.65 * body * (0.4 + lit);
	vec3 g = mix(warm * 0.34, mix(warm, hot, lit * lit), body * (0.25 + 0.75 * lit));
	float off = exp(-pow((side - 0.22) * 4.4, 2.0)) * smoothstep(0.08, 0.26, d.y) * (1.0 - smoothstep(0.42, 0.7, d.y));     // the bright cloud to the right of it
	c = mix(c, g, clamp(near_ * (0.85 - 0.5 * up) * (0.45 + 0.55 * body) + off * smoothstep(0.38, 0.56, n), 0.0, 1.0));
	float low = smoothstep(0.10, -0.22, d.y);                               // under the horizon: a floor of cloud, not a flat wall
	vec2 fl = vec2(d.x, d.z) / max(0.16, abs(d.y) + 0.10);
	float bank = fbm(fl * 1.5 + 2.0 + 0.7 * fbm(fl * 2.6));
	vec3 fc = mix(deep * 0.62, smoke * 0.72, smoothstep(0.30, 0.70, bank)) + warm * 0.26 * near_ * smoothstep(0.42, 0.72, bank);
	c = mix(c, fc, low);
	COLOR = c * gain;
}
