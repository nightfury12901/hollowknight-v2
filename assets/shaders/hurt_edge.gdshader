shader_type canvas_item;
// Kael is hurt: the frame's edge darkens to blood, strongest on the side the blow came from.
// COLOR.a is how much; the middle of the picture is never covered.
uniform vec2 from = vec2(0.0);     // screen direction of the blow, zero = all round
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p * vec2(0.82, 0.92));
	float side = length(from) > 0.1 ? smoothstep(-0.5, 0.9, dot(normalize(p + 0.0001), normalize(from))) : 0.6;
	float e = smoothstep(0.86, 1.42, r + side * 0.16);
	COLOR = vec4(COLOR.rgb * (1.0 - 0.45 * e), COLOR.a * e * mix(0.45, 1.0, side));
}
