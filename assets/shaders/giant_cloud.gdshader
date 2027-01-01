shader_type spatial;
// Banks of cloud across the Fallen Giant: one card each, facing the valley, lit from the sun's side and always drifting.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 lit : source_color = vec3(1.0, 0.90, 0.76);
uniform vec3 shade : source_color = vec3(0.62, 0.66, 0.76);
uniform vec2 size = vec2(300.0, 90.0);
uniform vec2 off = vec2(0.0);
uniform float thick = 0.8;
uniform float gain = 1.0;
void fragment() {
	vec2 p = UV * size;
	float t = TIME;
	vec2 q = p * vec2(1.0, 1.35) / 420.0 + off + vec2(t * 0.0010, 0.0);
	vec2 curl = (texture(noise, q * 1.3 + vec2(-t * 0.0006, t * 0.0004)).rg - 0.5) * 0.030;
	vec2 k = vec2(-0.020, -0.026);      // towards the sun
	float a = texture(noise, q + curl).r * 0.66 + texture(noise, q * 2.3 + curl + vec2(t * 0.0009, 0.3)).r * 0.25 + texture(noise, q * 5.1 + 0.7).r * 0.09;
	float s = texture(noise, q + curl + k).r * 0.66 + texture(noise, q * 2.3 + curl + vec2(t * 0.0009, 0.3) + k * 1.6).r * 0.25 + texture(noise, q * 5.1 + 0.7 + k * 2.0).r * 0.09;
	vec2 e = abs(UV - vec2(0.5, 0.54)) * vec2(2.0, 2.1);
	float rim = 1.0 - smoothstep(0.25, 1.0, length(e * vec2(1.0, 0.95)));
	float d = smoothstep(0.50, 0.76, a * 0.85 + rim * 0.46);
	float l = clamp(0.62 + (a - s) * 3.0 + (0.5 - UV.y) * 0.55, 0.0, 1.0);
	ALBEDO = mix(shade, lit, l) * gain;
	ALPHA = d * rim * thick;
}
