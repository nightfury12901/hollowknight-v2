shader_type spatial;
// The Drowned Kingdom's sea: long slow swell, small wind ripples on it, the bed showing through where it is shallow, and the sky of this
// place (clouds, the low sun) lying on it. Needs no screen or depth texture, so it is the same on both renderers.
render_mode blend_mix, depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 deep : source_color = vec3(0.030, 0.150, 0.175);
uniform vec3 shallow : source_color = vec3(0.075, 0.33, 0.32);
uniform vec3 sky : source_color = vec3(0.53, 0.58, 0.62);           // the sky at the edge of the world
uniform vec3 high : source_color = vec3(0.17, 0.32, 0.39);          // the sky overhead
uniform vec3 cloud : source_color = vec3(0.52, 0.53, 0.53);
uniform vec3 sun_col : source_color = vec3(1.0, 0.80, 0.55);
uniform vec3 sun_dir = vec3(0.43, 0.41, -0.80);                     // towards the sun
uniform vec2 flow = vec2(0.0);
uniform float calm = 1.0;           // how rough
uniform float clear = 0.72;         // how much of the bed shows straight down
uniform float glow = 0.0;
uniform sampler2D bed_tex : filter_linear, repeat_disable, hint_default_black;
uniform vec4 bed_at = vec4(0.0);
uniform float knows = 0.0;          // 1 = bed_tex says how deep it is here
varying vec3 wp;

// waves.png: r, g = slope, b = height, a = the net of light under it (tools/art/bake_waves.py). Mipmaps keep it from shimmering far away.
uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
const mat2 TURN = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
const mat2 BACK = mat2(vec2(-0.34, 0.94), vec2(-0.94, -0.34));
vec3 lay(vec2 p, mat2 m, float len, vec2 v) {      // slope in xy, height in z, of one sheet of waves `len` metres to the tile
	vec4 t = texture(waves, (m * p + v * TIME) / len);
	return vec3((t.rg - 0.502) * 2.0 * m, t.b - 0.5);
}
float bed(vec2 q) { return texture(bed_tex, (q - bed_at.xy) * bed_at.zw).r; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// What the sky shows in direction d.
vec3 above(vec3 d) {
	float up = clamp(d.y, 0.0, 1.0);
	vec3 c = mix(sky, high, smoothstep(0.02, 0.50, up));
	vec2 q = d.xz / (up + 0.18);
	float k = smoothstep(0.42, 0.72, vn(q * 0.9 + TIME * 0.006) * 0.65 + vn(q * 2.3 + 5.0) * 0.35);
	c = mix(c, cloud, k * 0.55 * smoothstep(0.03, 0.25, up));
	float s = max(dot(d, normalize(sun_dir)), 0.0);
	return c + sun_col * (pow(s, 7.0) * 0.16);
}

void fragment() {
	vec2 p = wp.xz - flow * TIME;
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec3 vd = normalize(CAMERA_POSITION_WORLD - wp);
	bool under = vd.y < 0.0;

	// how deep
	float deepness = 6.0;
	vec2 buv = (wp.xz - bed_at.xy) * bed_at.zw;
	bool mapped = knows > 0.5 && buv.x > 0.0 && buv.x < 1.0 && buv.y > 0.0 && buv.y < 1.0;
	if (mapped) deepness = wp.y - bed(wp.xz);
	else if (knows > 0.5) deepness = 20.0;

	// its shape: a long swell, the waves on it, and the ripples on those
	float open_ = smoothstep(0.2, 3.0, deepness);
	float far_ = exp(-dist * 0.013);
	float gust = smoothstep(0.30, 0.70, vn(p * 0.045 + TIME * 0.02));      // cat's-paws: rougher water where the wind touches
	vec3 w0 = lay(p, TURN, 41.0, vec2(0.90, 0.30));
	vec3 w1 = lay(p, BACK, 13.7, vec2(-0.55, 0.42));
	vec3 w2 = lay(p, TURN, 4.3, vec2(-0.30, -0.36));
	vec2 g = w0.xy * mix(0.10, 0.34, open_) + w1.xy * mix(0.16, 0.30, open_) + w2.xy * mix(0.10, 0.26, gust) * exp(-dist * 0.03);
	g *= calm * mix(0.45, 1.0, far_);
	float h = clamp(0.5 + w0.z * 0.6 + w1.z * 0.5, 0.0, 1.0);
	vec3 n = normalize(vec3(-g.x, 1.0, -g.y));

	// body colour: green over sand, blue-black where the floor goes away
	float thick = max(deepness, 0.0);
	vec3 body = mix(shallow, deep, 1.0 - exp(-thick * 0.30));
	float lit = clamp(0.5 + dot(g, normalize(sun_dir.xz)) * 1.6, 0.0, 1.0);
	body = mix(body, shallow * 1.15, lit * lit * 0.30 * far_);                    // light through the shoulder of a wave

	if (under) {      // from below: a moving silver ceiling; straight up, a round window of sky
		float web = texture(waves, (p + g * 2.0 + TIME * vec2(0.10, 0.07)) / 11.0).a;
		float win = smoothstep(0.62, 0.80, abs(vd.y) + (g.x + g.y) * 0.5);
		vec3 c = mix(mix(deep, shallow, 0.55) * mix(0.5, 1.3, clamp(0.5 + (g.x - g.y) * 1.6, 0.0, 1.0)), mix(sky, high, 0.3) * 0.9, win);
		ALBEDO = vec3(0.0);
		EMISSION = c * 0.75 + shallow * web * 0.55 * mix(0.35, 1.0, abs(vd.y));
		ALPHA = mix(0.96, 0.60, win);
		ROUGHNESS = 1.0;
		SPECULAR = 0.0;
	} else {
		float f = 0.02 + 0.98 * pow(1.0 - clamp(dot(vd, n), 0.0, 1.0), 5.0);
		f = min(f, 0.80) * mix(1.0, 0.82, smoothstep(30.0, 160.0, dist));         // far water is rough: it never mirrors quite
		vec3 rd = reflect(-vd, n);
		rd.y = abs(rd.y);
		vec3 mir = above(rd);
		// the sun's road
		vec3 sd = normalize(sun_dir);
		float spk = pow(max(dot(rd, sd), 0.0), 220.0) * 2.2 + pow(max(dot(rd, sd), 0.0), 40.0) * 0.22;
		// light netted on the bed
		float web = 0.0;
		if (thick < 5.0) {
			float c1 = texture(waves, (p + g * 1.2 + TIME * vec2(0.16, 0.09)) / 7.0).a;
			float c2 = texture(waves, (BACK * p + g * 1.2 - TIME * vec2(0.12, 0.15)) / 5.6).a;
			web = (min(c1, c2) * 1.6 + c1 * c2) * exp(-thick * 0.45) * exp(-dist * 0.045);
		}
		// where it meets the land
		float foam = 0.0;
		if (mapped) {
			float wob = vn(p * 0.55 + TIME * 0.10) - 0.5;
			float ln = sin(deepness * 5.2 + wob * 5.0 - TIME * 1.1);
			foam = smoothstep(0.55, 1.0, ln) * (1.0 - smoothstep(0.1, 1.5, deepness)) * smoothstep(0.35, 0.6, vn(p * 1.9 + TIME * 0.2));
			foam = max(foam, (1.0 - smoothstep(0.02, 0.22 + 0.16 * wob, deepness)) * 0.8) * smoothstep(0.25, 0.62, vn(p * 4.3 - TIME * 0.15));
			float bd = bed(wp.xz);      // only where the land comes up through it, not over a flat street
			foam *= smoothstep(0.35, 1.1, max(abs(bed(wp.xz + vec2(1.5, 0.0)) - bd), abs(bed(wp.xz + vec2(0.0, 1.5)) - bd)));
			foam *= exp(-dist * 0.010);
		}
		float see = clear * exp(-dist * 0.024) * exp(-max(thick - 0.8, 0.0) * 0.12);      // the bed goes out of sight with depth
		float a = clamp(1.0 - see * (1.0 - f), 0.0, 1.0);
		vec3 paint = mix(body, vec3(0.66, 0.74, 0.72), foam * 0.75);
		ALBEDO = paint * (1.0 - f);
		// a reflection is not lit again by the sun. Divided by a: what is mirrored is there however clear the water is
		EMISSION = (mir * f + sun_col * spk * (0.35 + 0.65 * far_)) * (1.0 - foam * 0.8) / max(a, 0.25) + shallow * (web * 0.55 + glow * (0.4 + web));
		ALPHA = clamp(max(a, foam), 0.0, 1.0);
		ROUGHNESS = mix(0.22, 0.65, foam);
		SPECULAR = 0.10;            // the sun's road is drawn above
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(under ? -n : n, 0.0)).xyz);
}
