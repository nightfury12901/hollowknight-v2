shader_type sky;
// Painted late-afternoon sky: blue overhead, peach at the horizon, lit cumulus and two ridges of
// blue mountains. Static (no TIME), so the radiance map is only rebuilt when a parameter changes.
uniform vec3 top : source_color = vec3(0.20, 0.42, 0.66);
uniform vec3 mid : source_color = vec3(0.56, 0.70, 0.78);
uniform vec3 horizon : source_color = vec3(1.0, 0.80, 0.56);
uniform vec3 ground : source_color = vec3(0.42, 0.40, 0.36);
uniform vec3 cloud_lit : source_color = vec3(1.0, 0.86, 0.68);
uniform vec3 cloud_shade : source_color = vec3(0.60, 0.58, 0.68);
uniform vec3 ridge_far : source_color = vec3(0.62, 0.68, 0.76);
uniform vec3 ridge_near : source_color = vec3(0.42, 0.52, 0.62);
uniform vec3 sun_dir = vec3(0.6, 0.35, 0.7);
uniform vec3 sun_col : source_color = vec3(1.0, 0.82, 0.52);
uniform float clouds = 1.0;
uniform float ridges = 1.0;
uniform float cumulus = 0.0;     // 1 = heaped, hard-edged high cloud (Aetherion)
uniform float gain = 1.0;
uniform float storm = 0.0;       // 0 = none of it runs, 1 = the whole sky shut (boss_mood.gd)
uniform float storm_flash = 0.0; // lightning inside the cloud
uniform float storm_time = 0.0;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int i = 0; i < 5; i++) { s += a * vn(p); p = p * 2.03 + 13.7; a *= 0.5; } return s; }
void sky() {
	vec3 d = EYEDIR;
	float h = max(d.y, 0.0);
	vec3 sd = normalize(sun_dir);
	float s = max(dot(d, sd), 0.0);
	vec3 c = mix(mid, top, smoothstep(0.12, 0.7, h));
	float glow = pow(max(dot(normalize(vec3(d.x, 0.0, d.z) + 1e-4), normalize(vec3(sd.x, 0.0, sd.z))), 0.0), 2.0);
	c = mix(c, horizon, (1.0 - smoothstep(0.0, 0.26 + 0.16 * glow, h)) * (0.55 + 0.45 * glow));
	c += sun_col * (pow(s, 6.0) * 0.22 + pow(s, 60.0) * 0.5 + smoothstep(0.9992, 0.9996, s) * 6.0);
	if (clouds > 0.0 && d.y > 0.015) {
		vec2 uv = d.xz / (d.y + 0.16) * 0.95;
		float n = fbm(uv * 1.1 + 4.0);
		float cov = smoothstep(0.50, 0.66, n + 0.10 * (1.0 - h));
		float lit = clamp((n - fbm((uv + normalize(sd.xz) * 0.16) * 1.1 + 4.0)) * 4.5 + 0.55, 0.0, 1.0);
		lit = mix(lit, smoothstep(0.25, 0.75, lit), 0.7);
		vec3 cc = mix(cloud_shade, cloud_lit, lit) + sun_col * pow(s, 10.0) * 0.5;
		c = mix(c, cc, cov * clouds * smoothstep(0.015, 0.12, d.y) * 0.92);
	}
	if (cumulus > 0.0 && d.y > 0.0) {
		vec2 uv = d.xz / (d.y + 0.22) * 1.25;
		vec2 to = normalize(sd.xz) * 0.055;
		float e = fbm(uv * 1.15 + 9.0) * 0.62 + (1.0 - abs(fbm(uv * 3.1 + 2.0) * 2.0 - 1.0)) * 0.16 + fbm(uv * 8.5 + 5.0) * 0.13;
		float e2 = fbm((uv + to * 2.0) * 1.15 + 9.0) * 0.62 + (1.0 - abs(fbm((uv + to) * 3.1 + 2.0) * 2.0 - 1.0)) * 0.16 + fbm((uv + to * 0.5) * 8.5 + 5.0) * 0.13;
		float cv = smoothstep(0.525, 0.575, e + 0.045 * (1.0 - h));
		float thick = smoothstep(0.55, 0.70, e);
		float l2 = clamp(0.62 + (e - e2) * 6.5 - thick * 0.42, 0.0, 1.0);
		vec3 k = mix(cloud_shade, cloud_lit, l2) + sun_col * pow(s, 14.0) * 0.5 * (1.0 - thick);
		k = mix(k, horizon, (1.0 - smoothstep(0.02, 0.30, d.y)) * 0.55);
		vec3 clear = mix(mix(mid, top, smoothstep(0.05, 0.60, h)), horizon, (1.0 - smoothstep(0.0, 0.22, h)) * 0.8);
		clear += sun_col * (pow(s, 8.0) * 0.16 + pow(s, 90.0) * 0.5 + smoothstep(0.9992, 0.9996, s) * 6.0);
		c = mix(c, mix(clear, k, cv * smoothstep(0.0, 0.10, d.y) * 0.95), cumulus);
	}
	if (storm > 0.001 && d.y > -0.05) {
		// A low dark deck that turns slowly about the head of the sky and closes from the horizon inwards.
		float y = max(d.y, 0.0);
		vec2 q = d.xz / (y + 0.20);
		float tw = 0.5 * exp(-length(q) * 0.6) + storm_time * 0.012;
		q = mat2(vec2(cos(tw), sin(tw)), vec2(-sin(tw), cos(tw))) * q + vec2(storm_time * 0.035, 0.0);
		float n1 = fbm(q * 0.9 + 3.0);
		float n2 = fbm(q * 2.6 + n1 * 1.7 + 11.0);
		float body = n1 * 0.62 + n2 * 0.38;
		vec3 dark = mix(vec3(0.018, 0.024, 0.040), vec3(0.17, 0.205, 0.27), smoothstep(0.34, 0.68, body));
		dark = mix(dark, vec3(0.20, 0.25, 0.33), (1.0 - smoothstep(0.0, 0.22, y)) * 0.7);
		float cell = smoothstep(0.50, 0.72, fbm(q * 0.55 + floor(storm_time * 0.9) * 3.7));
		dark += vec3(0.42, 0.58, 1.0) * storm_flash * (0.10 + 0.95 * cell * smoothstep(0.3, 0.7, n2));
		float shut = smoothstep(1.02 - storm * 1.05, 1.32 - storm * 1.05, 1.0 - y * 0.55 + (body - 0.5) * 0.9 - 0.25);
		c = mix(c, dark, clamp(shut + storm - 0.75, 0.0, 1.0) * min(storm * 1.6, 1.0));
	}
	float a = atan(d.x, d.z);
	vec2 rp = vec2(cos(a), sin(a));
	float r1 = 0.10 + 0.13 * fbm(rp * 5.0 + 20.0) + 0.02 * vn(rp * 40.0);
	float r2 = 0.03 + 0.12 * fbm(rp * 7.0 + 50.0) + 0.012 * vn(rp * 70.0);
	float el = d.y;
	c = mix(c, mix(ridge_far, horizon, 0.35 * glow + 0.3 * (1.0 - smoothstep(0.0, 0.16, el))), (1.0 - smoothstep(r1 - 0.002, r1 + 0.002, el)) * ridges);
	c = mix(c, mix(ridge_near, horizon, 0.3 * glow + 0.35 * (1.0 - smoothstep(-0.02, 0.1, el))), (1.0 - smoothstep(r2 - 0.002, r2 + 0.002, el)) * ridges);
	c = mix(c, ground, smoothstep(0.0, -0.14, d.y));
	COLOR = c * gain;
}
