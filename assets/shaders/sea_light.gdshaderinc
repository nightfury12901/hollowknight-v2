// The net of light the sea throws on whatever lies under it. `dry`: a box (x0, x1, z0, z1) and a disc (x, z, radius) below the level of
// the sea that the sea does not fill (the cathedral, the Pearl Court).
uniform sampler2D waves : filter_linear_mipmap, repeat_enable, hint_default_black;
uniform vec4 dry_box = vec4(0.0);
uniform vec3 dry_disc = vec3(0.0);
uniform float net = 0.0;
const mat2 NET_TURN = mat2(vec2(-0.34, 0.94), vec2(-0.94, -0.34));
float sea_net(vec3 p, float up, float lv) {
	float d = lv - p.y;
	if (net <= 0.0 || d < 0.05 || d > 14.0) return 0.0;
	if (p.x > dry_box.x && p.x < dry_box.y && p.z > dry_box.z && p.z < dry_box.w) return 0.0;
	if (distance(p.xz, dry_disc.xy) < dry_disc.z) return 0.0;
	vec2 q = p.xz + p.y * vec2(0.45, -0.85);      // it falls along the sun
	float a = texture(waves, (q + TIME * vec2(0.30, 0.17)) / 8.0).a;
	float b = texture(waves, (NET_TURN * q - TIME * vec2(0.24, 0.28)) / 6.3).a;
	return (min(a, b) * 1.7 + a * b * 1.2) * net * smoothstep(0.05, 0.6, d) * exp(-d * 0.13) * smoothstep(-0.1, 0.7, up);
}
