shader_type spatial;
// Still, dark indoor water: the floor and sunken things show through near the surface and fade
// with depth; slow rings and lamp glints instead of a sky mirror.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec3 deep_col : source_color = vec3(0.02, 0.13, 0.16);
uniform vec3 shallow_col : source_color = vec3(0.18, 0.5, 0.48);
uniform float murk = 1.0;
uniform float flow = 0.06;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 wp;

float h21(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y); }
float wave(vec2 p) { float t = TIME;
	float a = n2(p * 0.9 + vec2(t * flow, t * flow * 0.6)) + 0.5 * n2(p * 2.3 - vec2(t * flow * 1.7, 0.0));
	// Drips: a ring now and then on a loose grid.
	vec2 g = floor(p / 3.2); float ph = h21(g); float k = fract(t * 0.16 + ph);
	vec2 c = (g + 0.3 + 0.4 * vec2(h21(g + 3.1), h21(g + 7.7))) * 3.2;
	float d = length(p - c); return a + 0.5 * sin((d - k * 2.4) * 16.0) * smoothstep(0.35, 0.0, abs(d - k * 2.4)) * (1.0 - k); }

// Depth runs 0..1 on Forward+ and -1..1 on the Compatibility renderer.
vec4 ndc(vec2 uv, float z) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
#else
	return vec4(uv * 2.0 - 1.0, z, 1.0);
#endif
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float e = 0.06;
	float w0 = wave(wp.xz);
	vec2 g = vec2(wave(wp.xz + vec2(e, 0.0)) - w0, wave(wp.xz + vec2(0.0, e)) - w0) / e;
	vec3 nw = normalize(vec3(-g.x * 0.028, 1.0, -g.y * 0.028));
	NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec2 suv = SCREEN_UV + g * 0.006;
	float z = texture(depth_tex, suv).r;
	vec4 vp = INV_PROJECTION_MATRIX * ndc(suv, z);
	float thick = max(-vp.z / vp.w + VERTEX.z, 0.0);
	if (thick < 0.02) { suv = SCREEN_UV; }
	vec4 v0 = INV_PROJECTION_MATRIX * ndc(SCREEN_UV, texture(depth_tex, SCREEN_UV).r);
	float edge = max(-v0.z / v0.w + VERTEX.z, 0.0);
	float fade = 1.0 - exp(-thick * 0.55 * murk);
	vec3 under = texture(screen_tex, suv).rgb * mix(vec3(1.0), shallow_col * 1.7, 0.6);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = mix(shallow_col, deep_col, fade) * 0.35;
	EMISSION = under * (1.0 - fade) * (1.0 - fres * 0.6) + deep_col * fade * 0.35 + shallow_col * 0.3 * smoothstep(0.16, 0.0, edge);
	ROUGHNESS = 0.08;
	SPECULAR = 0.45;
	ALPHA = 1.0;
}
