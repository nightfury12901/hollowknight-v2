shader_type spatial;
// Ground burn mark: darkens the floor (fewer / dimmer glyphs) with a stepped ragged edge, radial cracks, and a fading ember rim.
render_mode unshaded, depth_draw_never, cull_disabled;

uniform vec3 mark_color : source_color = vec3(0.01, 0.02, 0.05);
uniform vec3 ember_color : source_color = vec3(0.27, 0.88, 1.0);
uniform float alpha = 1.0;
uniform float ember = 1.0;
uniform float seed = 0.0;
uniform float steps = 3.0;
uniform float cracks = 7.0;

float hash21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float n = vnoise(vec2(ang * 2.5 + seed, r * 3.0 + seed * 0.7));
	float edge = 0.62 + 0.3 * n;
	float body = 1.0 - step(edge, r);
	float rim = (1.0 - step(edge, r)) * step(edge - 0.11, r);
	float crack_line = 0.0;
	if (cracks > 0.5) {
		float sp = abs(fract((ang + seed * 0.3 + n * 0.45) / 6.2831853 * cracks) - 0.5) * 2.0;
		crack_line = (1.0 - step(0.11, sp)) * body * step(0.12, r);
	}
	float inner = mix(0.5, 0.85, smoothstep(0.0, 0.5, r));
	float a = floor(max(body * inner, crack_line * 0.9) * steps + 0.5) / steps;
	float glow_mask = max(rim, crack_line * 0.85) * ember;
	vec3 col = mix(mark_color, ember_color * 1.4, clamp(glow_mask, 0.0, 1.0));
	ALBEDO = col;
	ALPHA = clamp(a * alpha, 0.0, 1.0);
}
