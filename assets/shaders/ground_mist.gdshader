shader_type spatial;
// Ground mist: drifting, uneven, soft. Wind-blown fbm noise sampled in world space (two layers
// moving at different speeds), feathered at the sheet's edges, faded where the sheet meets
// geometry (depth difference) and close to the camera, so it never shows a hard line.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform vec4 tint : source_color = vec4(0.72, 0.78, 0.86, 1.0);
uniform float density = 0.09;
uniform float scale = 0.045;
uniform vec2 wind = vec2(0.6, 0.25);
uniform float soft_depth = 2.2;
uniform float near_fade = 6.0;
uniform float layer_seed = 0.0;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear_mipmap;

varying vec3 wpos;

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}
float fbm(vec2 p) {
	float a = 0.5;
	float s = 0.0;
	for (int k = 0; k < 5; k++) {
		s += a * vnoise(p);
		p = p * 2.03 + vec2(17.3, 9.1);
		a *= 0.5;
	}
	return s;
}

// Depth runs 0..1 on Forward+ and -1..1 on the Compatibility renderer.
vec4 ndc(vec2 uv, float z) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	return vec4(vec3(uv, z) * 2.0 - 1.0, 1.0);
#else
	return vec4(uv * 2.0 - 1.0, z, 1.0);
#endif
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz * scale + vec2(layer_seed * 13.7, layer_seed * 7.1);
	float n1 = fbm(p + TIME * wind * 0.05);
	float n2 = fbm(p * 2.3 - TIME * wind.yx * 0.08 + 31.0);
	float m = smoothstep(0.38, 0.85, n1 * 0.7 + n2 * 0.45);
	// Feathered edges of the sheet.
	vec2 e = min(UV, 1.0 - UV);
	float edge = smoothstep(0.0, 0.22, min(e.x, e.y));
	// Soft where it meets the ground and other geometry.
	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	vec4 sv = INV_PROJECTION_MATRIX * ndc(SCREEN_UV, scene_depth);
	float scene_z = -sv.z / sv.w;
	float frag_z = -VERTEX.z;
	float soft = clamp((scene_z - frag_z) / soft_depth, 0.0, 1.0);
	float nearf = clamp((frag_z - 1.0) / near_fade, 0.0, 1.0);
	ALBEDO = tint.rgb;
	ALPHA = clamp(m * edge * soft * nearf * density * 3.0, 0.0, 1.0);
}
