shader_type spatial;
// Plays one frame of a Leira PixelFX sprite sheet on a camera-facing quad.
// Additive and unshaded so the effect glows and the ASCII pass turns it into bright glyphs.
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled;

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform int columns = 8;
uniform int rows = 12;
uniform int frame = 0;
uniform float intensity = 1.0;
uniform vec3 tint = vec3(1.0);

void vertex() {
	// Billboard: face the camera but keep the node's scale.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		INV_VIEW_MATRIX[0],
		INV_VIEW_MATRIX[1],
		INV_VIEW_MATRIX[2],
		MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
		vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
		vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	int col = frame % columns;
	int row = frame / columns;
	vec2 cell = vec2(float(columns), float(rows));
	vec2 uv = (vec2(float(col), float(row)) + clamp(UV, vec2(0.0), vec2(1.0))) / cell;
	vec4 c = texture(sheet, uv);
	ALBEDO = c.rgb * tint * intensity;
	ALPHA = c.a;
}
