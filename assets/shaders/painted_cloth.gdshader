shader_type spatial;
// Order banners and Kael's cape: crimson cloth, gold border and the Order's mark (an upright blade
// in a ring of rays), a torn hem, wind. UV: x across, y from the fixed top edge down.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_lambert_wrap;
uniform vec3 cloth : source_color = vec3(0.56, 0.055, 0.06);
uniform vec3 cloth_dark : source_color = vec3(0.24, 0.02, 0.04);
uniform vec3 gold : source_color = vec3(0.90, 0.62, 0.22);
uniform float aspect = 2.6;          // height / width
uniform vec2 mark_at = vec2(0.5, 0.36);
uniform float mark_r = 0.33;         // of the width
uniform float border = 0.05;
uniform float tear = 0.16;
uniform float wind = 0.22;           // metres at the hem
uniform float seed = 0.0;
uniform vec2 trail = vec2(0.0);      // object-space xz drag at the hem (Kael's cape)
uniform float stride = 0.0;
uniform float phase = 0.0;
varying float fold;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	float h = UV.y * UV.y;
	float w = sin(UV.y * 5.0 - TIME * 2.1 + seed + UV.x * 1.4) + 0.5 * sin(UV.y * 9.0 - TIME * 3.7 + UV.x * 4.0 + seed * 2.0);
	fold = w;
	VERTEX += NORMAL * w * wind * h * 0.6;
	VERTEX.x += sin(TIME * 0.9 + seed) * wind * h * 0.35;
	VERTEX.xz += trail * h;
	VERTEX.y += length(trail) * h * 0.45;
	VERTEX.xz += vec2(0.4, 1.0) * sin(phase + UV.x * 5.0) * stride * h;
}
float mark(vec2 p) {
	float ax = abs(p.x);
	float blade = (ax * 5.2 + abs(p.y + 0.05) * 0.9 - 0.82) * 0.18;
	float guard = max(abs(p.y - 0.38 + ax * 0.22) - 0.055, ax - 0.42);
	float d = min(min(blade, guard), abs(length(p) - 0.93) - 0.05);
	for (int i = 0; i < 3; i++) {
		float t = radians(28.0 + 25.0 * float(i));
		float u = ax * sin(t) + p.y * cos(t); float v = ax * cos(t) - p.y * sin(t);
		d = min(d, max(abs(v) - 0.08 * (1.15 - u), max(0.5 - u, u - 0.8)));
	}
	return d;
}
void fragment() {
	float n = vn(vec2(UV.x * 7.0 + seed, UV.y * 5.0)) * 0.6 + vn(vec2(UV.x * 23.0 + seed, UV.y * 9.0)) * 0.4;
	float side = min(UV.x, 1.0 - UV.x);
	if (UV.y > 1.0 - tear * (0.25 + 1.5 * n)) { discard; }
	if (side < 0.05 * smoothstep(0.35, 1.0, UV.y) * n * 1.8) { discard; }
	float tone = vn(vec2(UV.x * 5.0, UV.y * 2.2) + seed);
	vec3 c = mix(cloth_dark, cloth, smoothstep(0.1, 0.75, tone * 0.6 + 0.35 + fold * 0.08));
	c *= 0.9 + 0.16 * vn(UV * vec2(160.0, 160.0 * aspect));
	c = mix(c, c * 0.55, smoothstep(0.6, 1.0, UV.y) * 0.6);
	vec2 p = (UV - mark_at) * vec2(1.0, -aspect) / mark_r;
	float aa = fwidth(p.x) * 1.2;
	float wear = smoothstep(0.18, 0.34, vn(UV * vec2(26.0, 26.0 * aspect) + seed));
	float m = (1.0 - smoothstep(-aa, aa, mark(p))) * wear;
	float bd = step(abs(side - border * 1.4), border * 0.35) * wear;
	float g = clamp(m + bd * 0.9, 0.0, 1.0);
	ALBEDO = mix(c, gold, g);
	METALLIC = g * 0.35;
	ROUGHNESS = mix(0.92, 0.45, g);
	BACKLIGHT = cloth * 0.35 * (1.0 - g);
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
