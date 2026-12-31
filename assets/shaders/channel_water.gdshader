shader_type spatial;
// Water led in stone: it runs west along the channel and falls where the stone stops. World-placed, so every
// piece of it joins the next.
render_mode specular_schlick_ggx, cull_back;
uniform vec3 deep : source_color = vec3(0.022, 0.068, 0.082);
uniform vec3 light : source_color = vec3(0.12, 0.27, 0.29);
uniform vec3 foam : source_color = vec3(0.72, 0.82, 0.84);
varying vec3 wp;
varying vec3 wn;

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(round(p))) * uvec2(1597334673u, 3812015801u);      // whole numbers: neighbours always agree
	uint n = (q.x ^ q.y) * 1597334673u;
	return float((n >> 8u) & 0xffffu) / 65535.0;
}
float vn(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fb(vec2 p) { return vn(p) * 0.55 + vn(p * 2.1 + 7.3) * 0.3 + vn(p * 4.3 + 1.9) * 0.15; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	float flat_ = smoothstep(0.55, 0.95, abs(wn.y));
	vec2 run = vec2(wp.x * 0.9 + TIME * 1.5, wp.z * 5.0);                       // along it
	vec2 drop = vec2((abs(wn.x) > abs(wn.z) ? wp.z : wp.x) * 7.0, wp.y * 0.7 + TIME * 3.6);      // down it
	float a = mix(fb(drop.yx), fb(run), flat_);
	float b = mix(fb(drop.yx * vec2(1.7, 1.9) + 11.0), fb(run * vec2(2.3, 1.6) + 11.0), flat_);
	float streak = smoothstep(mix(0.42, 0.62, flat_), 0.86, a * 0.6 + b * 0.5);
	ALBEDO = mix(mix(deep, light, smoothstep(0.25, 0.75, b)), foam, streak * mix(0.75, 0.55, flat_));
	ROUGHNESS = mix(0.07, 0.55, streak);
	SPECULAR = 0.55;
	vec2 g = vec2(a - 0.5, b - 0.5) * 0.35;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(g.x, 0.0, g.y, 0.0)).xyz);
}
