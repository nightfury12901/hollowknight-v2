shader_type spatial;
// Canopy leaf cards (scanned English Ivy leaf atlas). Alpha scissor, two-sided, light passing
// through (golden canopy), slow sway: foliage stays calm so the read is stable.
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D leaf_nrm : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(0.62, 0.74, 0.5, 1.0);
uniform vec4 tint_b : source_color = vec4(0.86, 0.8, 0.46, 1.0);
uniform float variation = 0.35;
uniform vec4 backlight : source_color = vec4(0.32, 0.38, 0.14, 1.0);
uniform float sway = 0.12;
uniform float alpha_cut = 0.42;
uniform bool primary_uv = false;
uniform float cam_fade = 3.2;      // cards closer than this to the camera dither out (no camera inside foliage)   // v2 branchlet cards carry their UVs in UV (v1 ivy cards: UV2)
varying float vhue;
float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	vhue = hash(origin.xz * 0.37 + floor(VERTEX.xz * 0.2));
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float h = max(VERTEX.y, 0.0);
	float s = sin(TIME * 0.7 + wp.x * 0.11 + wp.z * 0.09) * 0.5 + sin(TIME * 1.3 + wp.z * 0.21) * 0.25;
	VERTEX.x += s * sway * h * 0.04;
	VERTEX.z += s * sway * h * 0.03;
}
void fragment() {
	vec2 uv = primary_uv ? UV : UV2;   // v1 Blender joins put the atlas UVs in UV2
	vec4 c = texture(leaf_tex, uv);
	if (c.a < alpha_cut) { discard; }
	float camd = length(VERTEX);
	if (camd < cam_fade) {
		float dith = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (dith > smoothstep(cam_fade * 0.35, cam_fade, camd)) { discard; }
	}
	vec3 t = mix(tint.rgb, tint_b.rgb, smoothstep(1.0 - variation, 1.0, vhue));
	ALBEDO = c.rgb * t;
	NORMAL_MAP = texture(leaf_nrm, uv).rgb;
	ROUGHNESS = 0.7;
	BACKLIGHT = backlight.rgb;
}
