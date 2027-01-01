shader_type spatial;
// Kael's hair: thin at the root so the hairline has no edge, two soft bands of light that run across the
// strands, and a different shade from lock to lock.
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D strands : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 deep : source_color = vec3(0.060, 0.043, 0.036);
uniform vec3 lit : source_color = vec3(0.250, 0.178, 0.140);
uniform float cut = 0.30;
uniform float near_fade = 1.0;       // 0 in cutscenes: the lens may come as close as it likes
uniform float whole = 1.0;           // less: he is going
varying vec3 rest;
varying vec3 lie;
varying float glint;
float hash(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453); }
void vertex() { rest = VERTEX; }
void fragment() {
	vec4 t = texture(strands, UV);
	float root = 1.0 - UV.y;                                   // 0 at the scalp, 1 at the tip
	float strand = hash(vec2(floor(UV.x * 460.0), 3.0));
	float a = t.a;
	float brow = smoothstep(0.045, 0.085, rest.z);             // only the front line has to thin out
	a *= mix(1.0, smoothstep(0.01 + 0.07 * strand, 0.04 + 0.10 * strand, root), brow);
	float shade = clamp(dot(t.rgb, vec3(9.0)), 0.0, 1.0);
	float lock = hash(vec2(floor(UV.x * 34.0), floor(rest.x * 90.0)));
	float tone = shade * (0.25 + 0.80 * strand) * (0.6 + 0.8 * lock);
	glint = 0.15 + 1.5 * tone * strand;
	ALBEDO = mix(deep, lit, tone * 0.80) * mix(0.72, 1.0, smoothstep(0.0, 0.30, root));
	lie = normalize(BINORMAL);
	ROUGHNESS = 0.6;
	AO = mix(0.55, 1.0, smoothstep(0.0, 0.35, root));
	ALPHA = a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ALPHA_ANTIALIASING_EDGE = 0.30;
	ALPHA_TEXTURE_COORDINATE = UV * vec2(textureSize(strands, 0));
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	if (whole < 0.99) {
		if (whole < fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))))) { discard; }
	}
	if (near_fade > 0.5) {
		float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (smoothstep(0.3, 0.6, length(VERTEX)) < n) { discard; }
	}
}
void light() {
	float nl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += clamp(nl * 0.75 + 0.25, 0.0, 1.0) * ATTENUATION * LIGHT_COLOR / PI;
	// Kajiya and Kay: light slides along a strand and flares across it.
	vec3 h = normalize(LIGHT + VIEW);
	vec3 along = lie;
	float s1 = dot(normalize(along + NORMAL * 0.10), h);
	float s2 = dot(normalize(along - NORMAL * 0.18), h);
	float b1 = pow(max(sqrt(max(1.0 - s1 * s1, 0.0)), 0.0), 90.0);
	float b2 = pow(max(sqrt(max(1.0 - s2 * s2, 0.0)), 0.0), 22.0);
	float face = clamp(nl * 0.8 + 0.2, 0.0, 1.0) * ATTENUATION;
	SPECULAR_LIGHT += (vec3(0.0085, 0.0080, 0.0078) * b1 + vec3(0.0100, 0.0066, 0.0048) * b2) * glint * face * LIGHT_COLOR;
}
