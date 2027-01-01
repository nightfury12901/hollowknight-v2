shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Light standing in dusty air. On an upright cylinder: brightest through the middle, drifting, soft where it meets anything's end.
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.38);
uniform float gain = 1.0;
uniform float soft = 1.6;
uniform float lo = 0.0;      // how much is left at the bottom
varying float h;
void vertex() { h = UV.y; }
float n(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	vec4 r = fract(sin(vec4(dot(i, vec2(12.9, 78.2)), dot(i + vec2(1, 0), vec2(12.9, 78.2)), dot(i + vec2(0, 1), vec2(12.9, 78.2)), dot(i + vec2(1), vec2(12.9, 78.2)))) * 43758.5);
	return mix(mix(r.x, r.y, f.x), mix(r.z, r.w, f.x), f.y); }
void fragment() {
	float face = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), soft);
	float s = 0.72 + 0.40 * n(vec2(UV.x * 34.0, UV.y * 2.0 - TIME * 0.05)) * n(vec2(UV.x * 11.0 + TIME * 0.04, 3.0));
	float ends = smoothstep(0.0, 0.12, h) * mix(1.0, lo, smoothstep(0.55, 1.0, h));
	// soft where something stands in it
	ALBEDO = mix(tint, vec3(1.0, 0.90, 0.74), face * 0.5) * gain * face * s * ends * 0.5;
}
