shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// Drifting fireflies: tiny emissive motes that wander slowly and pulse.

uniform vec3 glow_color : source_color = vec3(1.0, 0.95, 0.6);
uniform float drift = 0.45;

varying float pulse;

void vertex() {
	float id = float(INSTANCE_ID);
	float t = TIME * 0.45 + id * 1.913;
	VERTEX += vec3(sin(t * 1.3 + id), sin(t * 0.9 + id * 2.1) * 0.5, cos(t * 1.1 + id * 0.7)) * drift;
	pulse = 0.55 + 0.45 * sin(TIME * 1.6 + id * 3.7);
}

void fragment() {
	ALBEDO = glow_color * (0.6 + pulse);
}
