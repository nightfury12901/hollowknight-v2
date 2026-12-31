shader_type spatial;
// A blade made of light: brightest through its middle and gone at its edge, so it has depth from every side.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 core : source_color = vec4(1.0, 0.90, 0.66, 1.0);
uniform vec4 rim : source_color = vec4(1.0, 0.56, 0.16, 1.0);
uniform float power = 1.0;
varying float along;
varying vec3 wp;
void vertex() { along = UV.y; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float drift = 0.82 + 0.18 * sin(along * 19.0 - TIME * 5.0 + wp.x * 3.0);
	float ends = smoothstep(0.0, 0.22, along) * (0.55 + 0.45 * smoothstep(0.35, 0.8, along));
	ALBEDO = mix(rim.rgb, core.rgb, pow(f, 2.6) * clamp(power, 0.0, 1.0)) * pow(f, 1.7) * ends * drift * power * 0.95;
}
