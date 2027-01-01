shader_type spatial;
// Laid and dressed stone of Ashen Reach and the Drowned Kingdom: a scanned surface (Poly Haven) from three sides, with the large
// changes a wall has that a tile does not: courses of different stone, streaks under ledges, soot, the line the sea has left.
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
#include "res://assets/shaders/sea_light.gdshaderinc"
#include "res://assets/shaders/snow_lies.gdshaderinc"
uniform float snow = 0.0;                          // how much lies on whatever looks up
uniform float frost = 0.0;                         // rime on the walls
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D arm : filter_linear_mipmap, repeat_enable;
uniform float tile = 2.4;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 other : source_color = vec3(1.0);     // the second stone, in patches as large as a room
uniform float bump = 1.0;
uniform float calm = 0.0;                         // how far the scan is quietened towards its own mean: carved stone, not rubble
uniform float carve = 0.0;                        // the kits carry their own shadow (COLOR.r) and worn edges (COLOR.g)
uniform vec3 worn_edge : source_color = vec3(0.5);
uniform vec4 beam = vec4(0.0);                     // x, z of a standing light, its reach, its strength
uniform float gloss = 0.0;                         // worn smooth by feet
uniform float streak = 0.5;
uniform float soot = 0.0;                          // black from below, as over a fire
uniform float sea = 0.0;
uniform float level = -100.0;                      // the tide
uniform float high = 12.0;                         // as far up as it has ever stood
uniform vec2 course = vec2(0.0);                   // big blocks cut over the scan: length, height
uniform float fire_y = -1000.0;                    // lava lies at this height and lights what is over it
varying vec3 wp;
varying vec3 wn;
varying vec3 vc;
void vertex() { vc = COLOR.rgb; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec3 w = pow(abs(n), vec3(6.0)); w /= w.x + w.y + w.z;
	vec2 ux = vec2(wp.z * sign(n.x), -wp.y) / tile, uz = vec2(-wp.x * sign(n.z), -wp.y) / tile, uy = wp.xz / tile;
	vec3 c = texture(alb, ux).rgb * w.x + texture(alb, uz).rgb * w.z + texture(alb, uy).rgb * w.y;
	if (calm > 0.0) { c = mix(c, textureLod(alb, ux, 9.0).rgb, calm + (1.0 - calm) * 0.75 * smoothstep(15.0, 110.0, dist)); }
	vec3 r = texture(arm, ux).rgb * w.x + texture(arm, uz).rgb * w.z + texture(arm, uy).rgb * w.y;
	vec3 nx = texture(nrm, ux).xyz * 2.0 - 1.0, nz = texture(nrm, uz).xyz * 2.0 - 1.0, ny = texture(nrm, uy).xyz * 2.0 - 1.0;
	float along = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	float macro = fbm(vec2(along * 0.11, wp.y * 0.16) + wp.xz * 0.045);
	float mid = fbm(vec2(along, wp.y) * 0.7 + wp.xz * 0.35);
	if (calm > 0.0) { mid = mix(mid, 0.5, smoothstep(12.0, 70.0, dist)); }
	c *= mix(tint, other, smoothstep(0.42, 0.62, macro)) * (0.72 + 0.56 * mid);
	float side = 1.0 - smoothstep(0.5, 0.8, abs(n.y));
	vec2 joint = vec2(0.0);
	float cut = 0.0;
	if (course.x > 0.0 && side > 0.0) {
		float row = floor(wp.y / course.y);
		float u = along + mod(row, 2.0) * course.x * 0.5 + hash(vec2(row, 7.0)) * 0.4;
		float col = floor(u / course.x);
		vec2 f = vec2(fract(u / course.x) * course.x, fract(wp.y / course.y) * course.y);
		vec2 e = min(f, course - f);
		float near_ = 1.0 - smoothstep(20.0, 70.0, dist);
		cut = (1.0 - smoothstep(0.010, 0.045, min(e.x, e.y) + (mid - 0.5) * 0.03)) * side;
		c *= mix(1.0, 0.78 + 0.44 * mix(hash(vec2(col, row)), 0.5, calm > 0.0 ? smoothstep(25.0, 110.0, dist) : 0.0), side);
		c *= 1.0 - cut * 0.72 * (0.4 + 0.6 * near_);
		joint = (vec2(f.x < course.x * 0.5 ? -1.0 : 1.0, f.y < course.y * 0.5 ? -1.0 : 1.0) * vec2(1.0 - smoothstep(0.0, 0.07, e.x), 1.0 - smoothstep(0.0, 0.07, e.y))) * near_ * side;
	}
	float run = smoothstep(0.52, 0.78, fbm(vec2(along * 2.1, wp.y * 0.13))) * side * streak;
	if (calm + carve > 0.0) { run *= 1.0 - smoothstep(60.0, 160.0, dist); }
	c *= 1.0 - 0.55 * run;
	float rough = mix(r.g, r.g * 0.55, gloss * smoothstep(0.6, 0.95, n.y) * smoothstep(0.35, 0.65, fbm(wp.xz * 0.5)));
	c *= 1.0 - soot * 0.7 * smoothstep(0.45, 0.7, fbm(vec2(along * 0.35, wp.y * 0.22 + 9.0)));
	float own = 1.0;
	if (carve > 0.0) {
		float plain = step(2.97, vc.r + vc.g + vc.b);      // a plain box: nothing baked in it
		own = mix(1.0, mix(vc.r, 1.0, plain), carve);
		float e = smoothstep(0.42, 0.74, vc.g) * (1.0 - plain) * (0.35 + 0.9 * mid);
		c = mix(c * (0.30 + 0.80 * own), worn_edge * (0.6 + 0.6 * mid), e * 0.55 * carve);
	}
	vec3 em = vec3(0.0);
	if (sea > 0.5) {
		float edge = wp.y - high - (macro - 0.5) * 2.2;
		float drowned = 1.0 - smoothstep(-0.3, 0.5, edge);
		float weed = smoothstep(0.42, 0.66, fbm(vec2(along * 1.4, wp.y * 0.9) + wp.xz * 0.8)) * drowned;
		c = mix(c, c * vec3(0.52, 0.64, 0.58), drowned * 0.8);
		c = mix(c, vec3(0.040, 0.085, 0.045) * (0.5 + 1.1 * mid), weed * 0.72);
		float crust = smoothstep(0.62, 0.74, vn(vec2(along, wp.y) * 9.0 + wp.xz * 9.0)) * smoothstep(0.45, 0.6, fbm(vec2(along, wp.y) * 1.3 + 4.0)) * drowned * side;
		c = mix(c, vec3(0.44, 0.43, 0.37), crust * 0.65);
		float line_ = exp(-pow(edge / 0.16, 2.0)) * side;      // salt, where it stopped
		c = mix(c, vec3(0.50, 0.49, 0.43), line_ * 0.4);
		float wet = 1.0 - smoothstep(level + 0.1, level + 1.2, wp.y);
		c *= 1.0 - wet * 0.42; rough = mix(rough, 0.30, wet * 0.75);
		em = (c + 0.02) * vec3(0.75, 1.0, 0.88) * sea_net(wp, n.y, level);
	}
	if (fire_y > -999.0) {
		float up = 1.0 - smoothstep(0.0, 24.0, wp.y - fire_y);
		em = c * vec3(1.0, 0.24, 0.05) * up * up * step(fire_y - 2.0, wp.y) * (0.25 + 0.75 * (1.0 - max(n.y, 0.0))) * 5.0;
	}
	if (frost > 0.0) {
		float rm = rime(wp, n, along) * side * frost;
		c = mix(c, vec3(0.50, 0.60, 0.72), rm * 0.45); rough = mix(rough, 0.62, rm);
	}
	float sn = 0.0;
	if (snow > 0.0) { sn = snow_cover(wp, n, snow, mid); c = mix(c, snow_tone(wp), sn); rough = mix(rough, 0.92, sn); }
	if (beam.w > 0.0) {
		vec2 to = beam.xy - wp.xz;
		float d = length(to);
		float face = clamp(dot(n.xz, to / max(d, 0.01)) * 0.85 + 0.15, 0.0, 1.0);
		em += c * vec3(1.0, 0.60, 0.30) * beam.w * face * own * own / (1.0 + pow(d / beam.z, 2.0)) * (0.6 + 0.4 * smoothstep(-20.0, 50.0, wp.y));
	}
	ALBEDO = c;
	EMISSION = em;
	AO = mix(1.0, r.r, 0.8) * own * (1.0 - cut * 0.4);
	ROUGHNESS = clamp(rough, 0.12, 1.0);
	SPECULAR = 0.42;
	float k = bump * (1.0 - sn * 0.85) * (1.0 - smoothstep(30.0, 90.0, dist) * (calm > 0.0 ? 1.0 : 0.6));
	vec3 t = w.x * vec3(0.0, -nx.y, nx.x * sign(n.x)) + w.z * vec3(-nz.x * sign(n.z), -nz.y, 0.0) + w.y * vec3(ny.x, 0.0, ny.y);
	vec3 sd = abs(n.x) > abs(n.z) ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
	t += (sd * joint.x + vec3(0.0, joint.y, 0.0)) * 0.55;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + t * k), 0.0)).xyz);
}
