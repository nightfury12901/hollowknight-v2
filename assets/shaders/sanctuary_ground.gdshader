shader_type spatial;
render_mode cull_back;

// Ground for the Last Sanctuary: patchy turf, worn earth along the path, flagstone arena,
// and edge darkening. Replaces a flat-coloured plane plus thousands of grass blades.
// Path and arena constants match _path_x() and the arena centre in pixel_ascii_game.gd.

// Dark, near-neutral palette: the ASCII pass then draws only sparse, dim glyphs on the ground.
uniform vec3 turf_dark : source_color = vec3(0.012, 0.018, 0.02);
uniform vec3 turf_light : source_color = vec3(0.04, 0.052, 0.058);
uniform vec3 moss_tint : source_color = vec3(0.02, 0.032, 0.03);
uniform vec3 earth : source_color = vec3(0.045, 0.042, 0.04);
uniform vec3 flagstone : source_color = vec3(0.07, 0.08, 0.1);
uniform float ground_dim : hint_range(0.0, 1.0) = 0.8;   // overall extra darkening of the ground
uniform vec2 arena_center = vec2(3.0, -5.0);
uniform float arena_radius = 5.4;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p *= 2.03;
		amp *= 0.5;
	}
	return v;
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float large = fbm(p * 0.28);
	float mid = fbm(p * 1.3 + 17.0);
	// Fine blade carpet: thin streaks running along Z read as upright blades from the camera.
	float blade_a = vnoise(vec2(p.x * 17.0, p.y * 4.6));
	float blade_b = vnoise(vec2(p.x * 29.0 + 3.7, p.y * 7.5 + 1.3));
	float fine = 0.55 * blade_a + 0.45 * blade_b;

	vec3 col = mix(turf_dark, turf_light, smoothstep(0.3, 0.72, large));
	col = mix(col, moss_tint, smoothstep(0.55, 0.8, mid) * 0.6);
	col *= 0.62 + 0.8 * smoothstep(0.25, 0.85, fine);
	// Sparse pale-green tufts catch the light, like the reference's yellow-green highlights.
	float tuft = smoothstep(0.74, 0.9, fbm(p * 0.9 + 40.0)) * smoothstep(0.45, 0.8, blade_b);
	col = mix(col, vec3(0.09, 0.11, 0.09), tuft * 0.4);

	// Worn earth along the winding path from the gate to the hall steps.
	float path_x = sin(p.y * 0.22) * 0.9;
	float d_path = abs(p.x - path_x);
	float along = smoothstep(-14.0, -12.0, p.y) * (1.0 - smoothstep(14.5, 16.5, p.y));
	float worn = (1.0 - smoothstep(1.3, 2.9, d_path + (mid - 0.5) * 1.2)) * along;
	col = mix(col, earth * (0.75 + 0.5 * mid), worn * 0.85);

	// Flagstone arena for the sentinel encounter (running-bond paving).
	vec2 q = p - arena_center;
	float r = length(q);
	float arena = 1.0 - smoothstep(arena_radius - 0.25, arena_radius + 0.2, r + (mid - 0.5) * 0.5);
	vec2 g = q * 0.85;
	float row = floor(g.y);
	g.x += row * 0.5;
	vec2 cellid = floor(g);
	vec2 f = fract(g);
	float mortar = clamp(step(f.x, 0.05) + step(f.y, 0.05), 0.0, 1.0);
	vec3 stone_col = flagstone * (0.72 + 0.5 * hash21(cellid)) * (0.85 + 0.3 * mid);
	stone_col = mix(stone_col, stone_col * 0.55, mortar);
	stone_col = mix(stone_col, moss_tint * 1.1, smoothstep(0.62, 0.85, mid) * 0.5);
	col = mix(col, stone_col, arena);

	// Darken toward the courtyard edges so the middle ground carries the light.
	float edge = smoothstep(13.0, 27.0, length(p - vec2(0.0, -2.0)));
	col *= 1.0 - edge * 0.6;
	col *= 1.0 - ground_dim * 0.5;

	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
