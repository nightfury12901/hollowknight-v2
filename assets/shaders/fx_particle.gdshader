shader_type spatial;
// Pixel-square / diamond / star-glint / streak particles for CPUParticles3D. Colour comes from the particle gradient.
// They live in the 3D viewport so the ASCII pass renders them as glyph sparks.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float energy = 1.6;
uniform int shape = 0;              // 0 square pixel, 1 diamond glint, 2 stepped soft disc, 3 streak, 4 4-point star glint, 5 hollow square
uniform bool billboard = true;
uniform float steps = 3.0;
uniform vec3 tint : source_color = vec3(1.0);

varying vec4 pcol;

void vertex() {
	pcol = COLOR;
	if (billboard) {
		MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
		MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	}
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 1.0;
	if (shape == 0) {
		a = 1.0 - step(0.85, max(abs(p.x), abs(p.y)));
	} else if (shape == 1) {
		a = clamp(1.0 - (abs(p.x) + abs(p.y)), 0.0, 1.0) * 1.7;
	} else if (shape == 2) {
		a = clamp(1.0 - length(p), 0.0, 1.0) * 1.4;
	} else if (shape == 3) {
		a = clamp(1.0 - abs(p.x) * 1.15, 0.0, 1.0) * (1.0 - p.y * p.y * 0.9) * 1.5;
	} else if (shape == 4) {
		float arm_x = clamp(1.0 - abs(p.y) * 5.2, 0.0, 1.0) * clamp(1.0 - abs(p.x), 0.0, 1.0);
		float arm_y = clamp(1.0 - abs(p.x) * 5.2, 0.0, 1.0) * clamp(1.0 - abs(p.y), 0.0, 1.0);
		float core_d = clamp(1.0 - (abs(p.x) + abs(p.y)) * 1.8, 0.0, 1.0);
		a = max(max(arm_x, arm_y), core_d) * 1.4;
	} else {
		float m = max(abs(p.x), abs(p.y));
		a = (1.0 - step(0.9, m)) * step(0.45, m);
	}
	a = clamp(a, 0.0, 1.0);
	float q = floor(a * steps + 0.5) / steps;
	vec3 col = mix(pcol.rgb, vec3(1.0), step(0.95, q) * 0.65);
	ALBEDO = col * tint * energy;
	ALPHA = clamp(q * pcol.a, 0.0, 1.0);
}
