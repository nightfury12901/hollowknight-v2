shader_type spatial;
render_mode cull_disabled, specular_disabled;

// Slanted chunky grass stalks with blocky tips that sway in the wind.
// Blade colour comes from MultiMesh per-instance CUSTOM DATA (rgb).
// Mesh height runs y = 0 (root) .. 1 (tip).

uniform float wind_strength = 0.16;          // metres the tip moves at full gust
uniform float wind_speed = 1.25;
uniform vec2 wind_dir = vec2(1.0, 0.35);     // world XZ direction the wind blows towards
uniform float gust_scale = 0.32;             // spatial size of the gust waves (1 / metres)
uniform float flutter_strength = 0.035;      // fast per-blade jitter, metres
uniform float tip_darken = 0.35;             // roots are moderately darker than tips
uniform float grass_ambient = 0.08;          // subtle floor so distant blades blend with turf without glowing blobs

varying vec3 blade_col;
varying float tip;

void vertex() {
	tip = clamp(VERTEX.y, 0.0, 1.0);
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
	VERTEX += inverse(mat3(MODEL_MATRIX)) * w;
}

void fragment() {
	vec3 lit_col = blade_col * mix(1.0 - tip_darken, 1.15, tip);
	ALBEDO = lit_col;
	EMISSION = lit_col * grass_ambient * (0.45 + 0.55 * tip);
	ROUGHNESS = 1.0;
}
