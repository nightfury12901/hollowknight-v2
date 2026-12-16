shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Thin slanted grass blades that sway in the wind. Used by InstancedGrass in pixel_ascii_game.gd.
// Blade colour comes from the MultiMesh per-instance CUSTOM DATA (rgb), not from instance colour,
// so it does not depend on how COLOR is forwarded. The blade mesh is a PrismMesh with size.y = 1.0,
// so VERTEX.y + 0.5 runs 0 (root) .. 1 (tip).

uniform float wind_strength = 0.16;          // metres the tip moves at full gust
uniform float wind_speed = 1.2;
uniform vec2 wind_dir = vec2(1.0, 0.35);     // world XZ direction the wind blows towards
uniform float gust_scale = 0.32;             // spatial size of the gust waves (1 / metres)
uniform float flutter_strength = 0.035;      // fast per-blade jitter, metres
uniform float tip_darken = 0.65;             // roots are darker than tips (0 = no gradient)

varying vec3 blade_col;
varying float tip;

void vertex() {
	tip = clamp(VERTEX.y + 0.5, 0.0, 1.0);
	blade_col = INSTANCE_CUSTOM.rgb;
	vec3 origin = MODEL_MATRIX[3].xyz;
	vec2 wd = normalize(wind_dir);
	float t = TIME * wind_speed;
	float gust = sin(dot(origin.xz, wd) * gust_scale * 6.2832 + t) * 0.6
			+ sin(origin.x * 0.9 + origin.z * 1.3 + t * 1.7) * 0.4;
	float amount = (gust * 0.5 + 0.5) * wind_strength;
	vec3 w = vec3(wd.x, 0.0, wd.y) * amount;
	w += vec3(sin(t * 2.7 + origin.x * 3.1), 0.0, cos(t * 2.3 + origin.z * 3.7)) * flutter_strength;
	w *= tip * tip;                                   // roots stay planted, tips move most
	// The instance transform scales/rotates each blade, so push the world-space offset back
	// into mesh space before adding it.
	VERTEX += inverse(mat3(MODEL_MATRIX)) * w;
}

void fragment() {
	ALBEDO = blade_col * mix(1.0 - tip_darken, 1.1, tip);
	ROUGHNESS = 1.0;
}
