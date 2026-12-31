shader_type spatial;
// Thick river ice that carries a man: dull white frost, a few dark clear panes, long pressure cracks. Nothing in it moves,
// so it cannot be taken for running water.
render_mode cull_disabled;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec2 hash2(vec2 p) { vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973)); q += dot(q, q.yzx + 33.33); return fract((q.xx + q.yz) * q.zy); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i).x, hash2(i + vec2(1, 0)).x, u.x), mix(hash2(i + vec2(0, 1)).x, hash2(i + vec2(1, 1)).x, u.x), u.y);
}
float fbm(vec2 p) { float s = 0.0; float a = 0.5; for (int k = 0; k < 4; k++) { s += a * vnoise(p); p = p * 2.07 + vec2(3.1, 1.7); a *= 0.5; } return s; }
// Distance to the nearest edge between two plates.
float plates(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); float a = 8.0; float b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 o = vec2(float(x), float(y)); float d = length(o + hash2(i + o) - f);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return b - a;
}
void fragment() {
	vec2 p = wpos.xz;
	vec2 bend = vec2(fbm(p * 0.7), fbm(p * 0.7 + 9.0)) * 1.1;
	float px = max(length(fwidth(p)), 0.004);
	float big = plates(p * 0.32 + bend * 0.5);
	float fine = plates(p * 1.1 + bend);
	float c1 = 1.0 - smoothstep(0.0, 0.035 + px * 0.35, big);
	float c2 = (1.0 - smoothstep(0.0, 0.04 + px * 1.2, fine)) * smoothstep(0.45, 0.6, fbm(p * 0.35 + 4.0));
	float pane = smoothstep(0.52, 0.64, fbm(p * 0.28 + bend * 0.4));      // where the wind has kept it clear
	float frost = fbm(p * 5.0) * 0.5 + fbm(p * 1.3) * 0.5;
	vec3 col = mix(mix(vec3(0.50, 0.57, 0.62), vec3(0.74, 0.78, 0.80), frost), vec3(0.09, 0.15, 0.18) + 0.06 * frost, pane * 0.8);
	col = mix(col, vec3(0.86, 0.90, 0.92), max(c1 * 0.75, c2 * 0.5));
	ALBEDO = col;
	ROUGHNESS = mix(0.72, 0.16, pane * (1.0 - c1));
	SPECULAR = 0.4;
}
