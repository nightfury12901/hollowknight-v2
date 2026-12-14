shader_type spatial;
render_mode cull_back;

// Overlapping roof tiles: staggered rows with a shaded lower lip so the ASCII pass gets
// horizontal line texture like a real tiled roof.

uniform vec3 base_color : source_color = vec3(0.16, 0.2, 0.32);
uniform vec3 highlight_color : source_color = vec3(0.26, 0.32, 0.5);
uniform float rows_per_meter = 3.4;
uniform float tiles_per_meter = 2.6;

varying vec3 world_pos;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float slope_coord = world_pos.y * rows_per_meter + world_pos.z * rows_per_meter * 0.35;
	float row = floor(slope_coord);
	float within = fract(slope_coord);
	float x = world_pos.x * tiles_per_meter + mod(row, 2.0) * 0.5;
	float tile = floor(x);
	float across = fract(x);
	float tone = hash21(vec2(tile, row));
	vec3 col = mix(base_color, highlight_color, tone * 0.55);
	col *= mix(0.55, 1.05, smoothstep(0.0, 0.7, within));
	col *= mix(0.7, 1.0, smoothstep(0.0, 0.08, across) * (1.0 - smoothstep(0.92, 1.0, across)));
	ALBEDO = col;
	ROUGHNESS = 0.8;
	SPECULAR = 0.2;
}
