shader_type spatial;
// Memory-ghosts of the Seven in the story cinematics: translucent, rim-lit, faintly scanning, with
// a slow upward shimmer. `alpha` fades them in and out.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

uniform vec4 core : source_color = vec4(0.45, 0.62, 0.95, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.84, 0.52, 1.0);
uniform float alpha = 1.0;
uniform float flicker = 0.12;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	float scan = 0.82 + 0.18 * sin(wpos.y * 26.0 - TIME * 3.0);
	float rise = 0.75 + 0.25 * sin(wpos.y * 1.7 - TIME * 1.4 + wpos.x * 0.6);
	float fl = 1.0 - flicker * (0.5 + 0.5 * sin(TIME * 17.0 + wpos.x * 3.0));
	vec3 c = core.rgb * 0.22 * rise + rim.rgb * f * 0.9;
	ALBEDO = c * scan * fl * alpha;
}
