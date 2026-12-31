shader_type canvas_item;
// Below the surface: the light goes green and close, moves a little, and drifts with specks.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float amount = 0.0;
uniform float depth = 0.0;       // metres under
uniform float line = 0.0;        // 1 while the lens is breaking the surface
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	vec2 u = SCREEN_UV;
	vec2 w = vec2(vn(u * 5.0 + TIME * 0.35), vn(u * 5.0 + 20.0 - TIME * 0.3)) - 0.5;
	vec3 c = textureLod(screen, u + w * 0.012 * amount, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.55, 0.15));
	vec3 t = mix(vec3(l), c, 0.94) * mix(vec3(0.80, 1.0, 0.97), vec3(0.50, 0.76, 0.86), clamp(depth / 12.0, 0.0, 1.0)) * 1.16;
	t += vec3(0.004, 0.016, 0.022);
	float ray = vn(vec2(u.x * 7.0 + u.y * 2.0 + TIME * 0.12, 1.0)) * vn(vec2(u.x * 17.0 - TIME * 0.2, 4.0));
	t += vec3(0.10, 0.17, 0.15) * ray * (1.0 - u.y) * exp(-depth * 0.12);
	vec2 g = u * vec2(46.0, 26.0) + vec2(TIME * 0.12, TIME * 0.35);
	float sp = smoothstep(0.985, 1.0, h(floor(g))) * smoothstep(0.35, 0.0, length(fract(g) - 0.5));
	t += sp * 0.22;
	float vig = smoothstep(1.05, 0.35, length((u - 0.5) * vec2(1.25, 1.1)));
	t *= mix(0.45, 1.0, vig);
	COLOR = vec4(mix(c, t, amount), 1.0);
}
