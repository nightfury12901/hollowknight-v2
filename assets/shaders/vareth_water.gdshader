shader_type spatial;
// Vareth water v2. One material per water body; `flow` (world xz) and `flow_speed` move it,
// `foam_amount` drives falls and weirs; a still pool uses flow_speed 0.
//  - Two layers of flow-aligned ripples (stretched along the current) at different speeds give
//    the surface its moving glints; normals are derived from the same height field.
//  - Colour is light transmission: what is behind the water (the screen) refracted, absorbed by
//    depth (clear at the edge, dark green-teal in the channel), plus a little in-scatter.
//  - Fresnel mixes in the sky/forest reflection colour at grazing angles; the sun glint comes from
//    the low roughness.
//  - Foam: a thin broken band where water meets the bank or a stone (scene depth), and streaks
//    drawn out along the current where the water is fast. No more spotted surface.
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 shallow : source_color = vec4(0.16, 0.55, 0.52, 1.0);   // in-scatter tint near the surface
uniform vec4 deep : source_color = vec4(0.02, 0.13, 0.15, 1.0);      // colour of a deep column
uniform vec4 sky : source_color = vec4(0.56, 0.66, 0.56, 1.0);       // what the surface reflects (Vareth's green sky)
uniform vec2 flow = vec2(1.0, 0.0);
uniform float flow_speed = 0.6;
uniform float ripple_scale = 0.9;
uniform float foam_amount = 0.25;
uniform float clarity = 2.6;          // metres before the water is fully the deep colour
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

uniform sampler2D waves : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;      // tools/art/bake_waves.py
uniform float waved = 0.0;           // 1 = the baked waves; 0 = the old surface (--old-water)

varying vec3 wpos;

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
	float t = TIME * 0.7;
	VERTEX.y += (sin(wpos.x * 0.55 + t) * sin(wpos.z * 0.43 - t * 1.1)) * 0.03;
}

float hash(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float s = 0.0; float a = 0.5;
	for (int k = 0; k < 4; k++) { s += a * vnoise(p); p = p * 2.07 + vec2(3.1, 1.7); a *= 0.5; }
	return s;
}
// Height of the surface in flow space (x along the current, y across it).
float height(vec2 q, float t) {
	vec2 a = vec2(q.x * 0.55 - t, q.y * 1.3);            // long ripples drawn along the current
	vec2 b = vec2(q.x * 1.4 - t * 1.7 + 7.0, q.y * 2.1);  // finer, faster chop
	return fbm(a) * 0.65 + fbm(b) * 0.35;
}

void fragment() {
	vec2 dir = length(flow) > 0.001 ? normalize(flow) : vec2(1.0, 0.0);
	vec2 across = vec2(-dir.y, dir.x);
	vec2 q = vec2(dot(wpos.xz, dir), dot(wpos.xz, across)) * ripple_scale;
	float t = TIME * (flow_speed + 0.08);
	vec2 g;
	if (waved > 0.5) {      // three sheets of real waves, drawn out along the current, each going at its own pace
		vec2 s0 = texture(waves, vec2(q.x * 0.72 - t * 0.9, q.y) / 9.0).rg - 0.502;
		vec2 s1 = texture(waves, vec2(q.x * 0.80 - t * 1.5, q.y + 2.7) / 3.7).gr - 0.502;
		vec2 s2 = texture(waves, vec2(q.x - t * 2.1, -q.y) / 1.45).rg - 0.502;
		float far_ = exp(-length(VERTEX) * 0.02);
		g = -(s0 * 0.50 + s1 * 0.42 + s2 * vec2(0.30, -0.30) * far_) * mix(0.40, 1.0, clamp(flow_speed * 1.2, 0.0, 1.0)) * 0.8;
	} else {
		float e = 0.06;
		float h0 = height(q, t);
		float hx = height(q + vec2(e, 0.0), t);
		float hy = height(q + vec2(0.0, e), t);
		g = vec2(h0 - hx, h0 - hy) / e * 0.09;
	}
	vec3 n = normalize(vec3(g.x * dir.x + g.y * across.x, 1.0, g.x * dir.y + g.y * across.y));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	// Depth of water behind this pixel.
	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	vec4 sp = INV_PROJECTION_MATRIX * ndc(SCREEN_UV, scene_depth);
	sp.xyz /= sp.w;
	float water_depth = max(0.0, -sp.z + VERTEX.z);
	float d = clamp(water_depth / clarity, 0.0, 1.0);
	// Refraction (bent less near the edge so the bank does not swim).
	vec2 ruv = SCREEN_UV + NORMAL.xz * 0.035 * smoothstep(0.0, 0.6, water_depth);
	vec3 refr = textureLod(screen_tex, ruv, 1.0).rgb;
	vec3 absorb = exp(-water_depth * vec3(0.9, 0.45, 0.5) / clarity * 2.0);
	if (waved > 0.5) {
		float net = min(texture(waves, (q - vec2(t * 0.35, 0.0)) / 3.4).a, texture(waves, (q.yx + vec2(3.0, t * 0.22)) / 2.7).a);
		refr *= 1.0 + net * 1.5 * smoothstep(0.03, 0.25, water_depth) * exp(-water_depth * 0.9);
	}
	vec3 col = refr * absorb + mix(shallow.rgb * 0.25, deep.rgb, d) * (1.0 - absorb);
	// Fresnel reflection of the sky.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0) * 0.85 + 0.04;
	// The sky is a reflection, not paint: it must not be lit again by the sun (that made the river chalk),
	// and the banks and trees break it up along the current.
	float bank = smoothstep(0.35, 0.65, fbm(vec2(q.x * 0.10 - t * 0.05, q.y * 0.45) + g * 5.0));
	vec3 mirror = sky.rgb * mix(vec3(0.16, 0.24, 0.20), vec3(0.62, 0.66, 0.66), bank) * clamp(1.0 + (g.x + g.y) * 7.0, 0.55, 1.6);
	col *= 1.0 - fres;
	// Foam: a broken band at the bank, and current streaks.
	float edge = 1.0 - smoothstep(0.0, 0.28, water_depth + (fbm(q * 3.0 - t * 2.0) - 0.5) * 0.25);
	float streak = smoothstep(0.66, 0.82, fbm(vec2(q.x * 0.9 - t * 2.4, q.y * 6.0))) * foam_amount * clamp(flow_speed, 0.0, 1.5);
	float foam = clamp(edge * 0.75 + streak * 0.8, 0.0, 1.0);
	col = mix(col, vec3(0.82, 0.88, 0.84), foam * 0.8);
	ALBEDO = col;
	EMISSION = mirror * fres * (1.0 - foam * 0.8);
	ROUGHNESS = mix(0.12, 0.6, foam);
	METALLIC = 0.0;
	SPECULAR = 0.5;
	ALPHA = 1.0;
}
