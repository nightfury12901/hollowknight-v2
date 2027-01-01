shader_type spatial;
// The Fallen Giant (giant.gd): rock too big and too far for a texture map, so it is laid on from three sides at two sizes.
// COLOR.r = how open to the sky, COLOR.g = whether the low sun reaches it, COLOR.b = where the lichen is. The scene's own fog and sun act on it.
render_mode unshaded, fog_disabled;
uniform sampler2D rock : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bump : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cloud : repeat_enable, filter_linear_mipmap;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 moss : source_color = vec3(0.17, 0.19, 0.085);
uniform vec3 sky_fill : source_color = vec3(0.72, 0.84, 1.0);
uniform vec3 ground_fill : source_color = vec3(0.40, 0.44, 0.56);
uniform float fill = 1.0;
uniform float green = 1.0;
uniform float metal = 0.0;
uniform vec3 key : source_color = vec3(1.0, 0.80, 0.56);
uniform vec3 key_from = vec3(-0.70, 0.56, -0.42);      // the same way the baker shone it (build_giant.py)
uniform vec3 haze : source_color = vec3(0.79, 0.75, 0.72);      // giant.gd keeps it the colour of the scene's fog
uniform float haze_top = 0.13;
uniform float haze_foot = 0.62;
varying vec3 at;
varying vec3 way;
void vertex() { at = VERTEX; way = NORMAL; }
vec3 tri(sampler2D s, vec3 p, vec3 w) { return texture(s, p.zy).rgb * w.x + texture(s, p.xz).rgb * w.y + texture(s, p.xy).rgb * w.z; }
void fragment() {
	vec3 n = normalize(way);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 big = tri(rock, at / 64.0, w);
	vec3 fine = tri(rock, at / 17.0, w);
	vec3 c = mix(big, big * fine * 3.0, 0.55) * tint;
	c = mix(c, vec3(dot(c, vec3(0.34, 0.45, 0.21))) * vec3(1.02, 1.0, 0.98), 0.62) * 0.80;
	vec3 b = (tri(bump, at / 64.0, w) - 0.5) * 1.5 + (tri(bump, at / 15.0, w) - 0.5) * 1.1;
	b *= 1.0 - 0.6 * metal;
	vec3 t1 = normalize(cross(n, vec3(0.31, 0.11, 0.94)));
	vec3 m = normalize(n + t1 * b.x + cross(n, t1) * b.y);
	float drift = texture(cloud, at.xz / 210.0).r;
	float g = green * smoothstep(0.42, 0.80, m.y + (drift - 0.5) * 0.5 + COLOR.b * 0.25) * (0.35 + 0.65 * COLOR.r);
	c = mix(c, moss * (0.6 + 1.1 * fine.g), g * 0.8);
	c = mix(c, (0.10 + 0.55 * vec3(dot(c, vec3(0.33)))) * vec3(0.80, 0.94, 1.16), metal);
	float open = COLOR.r * COLOR.r;
	vec3 light = mix(ground_fill, sky_fill, 0.5 + 0.5 * m.y) * (0.10 + 0.90 * open) * 0.62;
	light += key * pow(clamp(dot(m, normalize(key_from)), 0.0, 1.0), 0.8) * COLOR.g * 2.6;
	float edge = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	light += key * edge * 0.55 * smoothstep(-0.2, 0.7, -way.x + way.y) * COLOR.r;
	float h = mix(haze_foot, haze_top, smoothstep(-150.0, 20.0, at.y));
	ALBEDO = mix(c * light * fill, haze, h);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	ALBEDO = pow(ALBEDO, vec3(1.35));
#endif
}
