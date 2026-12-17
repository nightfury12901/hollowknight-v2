shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform vec3 pool_color : source_color = vec3(0.008, 0.01, 0.014);
uniform float pool_strength : hint_range(0.0, 0.8) = 0.42;
uniform float edge_softness : hint_range(0.1, 2.0) = 1.1;

void fragment() {
	float radius = length(UV - vec2(0.5)) * 2.0;
	float alpha = (1.0 - smoothstep(0.18, edge_softness, radius)) * pool_strength;
	ALBEDO = pool_color;
	ALPHA = alpha;
}
