shader_type spatial;
// A dressed stone that can be thrown: its grain is fixed to the stone and not to the world, so it turns with it.
render_mode cull_disabled;
uniform vec3 base : source_color = vec3(0.50, 0.48, 0.45);
uniform vec3 deep : source_color = vec3(0.24, 0.22, 0.21);
uniform vec3 moss_col : source_color = vec3(0.17, 0.24, 0.10);
uniform sampler2D grain_alb : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float tile = 0.42;
uniform float moss = 0.5;
varying vec3 lp;
varying vec3 ln;
varying float up;
varying float tone;

float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() {
	vec3 size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	float own = fract(dot(size, vec3(7.13, 3.77, 9.41)) * 5.0);      // each stone cut from its own place in the quarry
	lp = VERTEX * size + own * 11.0;
	tone = 0.82 + 0.36 * own;
	ln = NORMAL;
	up = normalize((MODEL_MATRIX * vec4(NORMAL / size, 0.0)).xyz).y;
}
void fragment() {
	vec3 w = pow(abs(normalize(ln)), vec3(6.0));
	w /= w.x + w.y + w.z;
	vec3 q = lp * tile;
	vec3 g = texture(grain_alb, q.zy).rgb * w.x + texture(grain_alb, q.xz).rgb * w.y + texture(grain_alb, q.xy).rgb * w.z;
	float lum = dot(g, vec3(0.33));
	vec3 n = texture(grain_nrm, q.zy).xyz * w.x + texture(grain_nrm, q.xz).xyz * w.y + texture(grain_nrm, q.xy).xyz * w.z;
	float big = noise(lp * 1.7) * 0.6 + noise(lp * 5.3) * 0.4;
	vec3 c = mix(deep, base, clamp(0.25 + big * 0.75 + (lum - 0.4) * 0.9, 0.0, 1.15)) * tone * COLOR.rgb;
	c = mix(c, g * 1.05, 0.28);
	float m = smoothstep(0.35, 0.8, up) * smoothstep(0.35, 0.62, noise(lp * 2.6) + 0.2 * up) * moss;
	ALBEDO = mix(c, moss_col * (0.7 + 0.6 * big), m);
	NORMAL_MAP = n;
	NORMAL_MAP_DEPTH = 0.9;
	ROUGHNESS = 0.94;
	SPECULAR = 0.25;
}
