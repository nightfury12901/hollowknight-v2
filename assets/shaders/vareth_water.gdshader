shader_type spatial;
// Vareth water: turquoise / blue-green, flowing along `flow` (world xz), depth-tinted, with
// foam where it meets the bank and procedural ripple normals. One material per water body;
// `flow_speed` 0 gives a still pool, `foam_amount` drives falls and weirs.
render_mode blend_mix, depth_draw_always, cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform vec4 shallow : source_color = vec4(0.16, 0.55, 0.52, 1.0);
uniform vec4 deep : source_color = vec4(0.02, 0.13, 0.15, 1.0);
uniform vec2 flow = vec2(1.0, 0.0);
uniform float flow_speed = 0.6;
uniform float ripple_scale = 0.9;
uniform float foam_amount = 0.25;
uniform float clarity = 2.2;          // metres of water before it reads as the deep colour
uniform sampler2D depth_tex : hint_depth_texture, filter_linear;
uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float t = TIME * 0.8;
	VERTEX.y += (sin(wpos.x * 0.7 + t) + sin(wpos.z * 0.9 - t * 1.3)) * 0.025;
}

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}
float waves(vec2 p) {
	return vnoise(p) * 0.5 + vnoise(p * 2.3 + 1.7) * 0.3 + vnoise(p * 5.1 - 2.2) * 0.2;
}

void fragment() {
	vec2 dir = length(flow) > 0.001 ? normalize(flow) : vec2(1.0, 0.0);
	vec2 off = dir * TIME * flow_speed;
	vec2 p = wpos.xz * ripple_scale;
	float e = 0.08;
	float h0 = waves(p - off) + waves(p * 0.6 - off * 1.4 + 5.0);
	float hx = waves(p + vec2(e, 0.0) - off) + waves((p + vec2(e, 0.0)) * 0.6 - off * 1.4 + 5.0);
	float hz = waves(p + vec2(0.0, e) - off) + waves((p + vec2(0.0, e)) * 0.6 - off * 1.4 + 5.0);
	vec3 n = normalize(vec3((h0 - hx) * 1.6, 1.0, (h0 - hz) * 1.6));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);

	float scene_depth = texture(depth_tex, SCREEN_UV).r;
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, scene_depth, 1.0);
	sp.xyz /= sp.w;
	float water_depth = max(0.0, -sp.z - (-VERTEX.z));
	float d = clamp(water_depth / clarity, 0.0, 1.0);
	vec3 refr = textureLod(screen_tex, SCREEN_UV + n.xz * 0.02 * (1.0 - d), 1.0).rgb;
	vec3 col = mix(refr * shallow.rgb * 1.6, deep.rgb, d);
	float foam = (1.0 - smoothstep(0.0, 0.35, water_depth)) * 0.8 + foam_amount * smoothstep(0.55, 0.9, waves(p * 2.0 - off * 2.5));
	col = mix(col, vec3(0.85, 0.92, 0.9), clamp(foam, 0.0, 1.0) * 0.7);
	ALBEDO = col;
	ROUGHNESS = 0.06 + foam * 0.5;
	METALLIC = 0.0;
	SPECULAR = 0.6;
	ALPHA = mix(0.75, 0.97, d);
}
