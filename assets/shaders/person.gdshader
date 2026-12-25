shader_type spatial;
// People: painted colour, woven or grained surface (UVs are metres on the body), occlusion R, edge G, hem dirt B.
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform vec3 col : source_color = vec3(0.5);
uniform float rough = 0.8;
uniform float metal = 0.0;
uniform float weave = 0.0;
uniform float depth = 0.0;
uniform float through = 0.0;
uniform float wear = 0.0;
uniform float glow = 0.0;
instance uniform vec3 dye = vec3(1.0);   // cloth only: tells one keeper from another
float h(vec2 p) { return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = smoothstep(0.0, 1.0, fract(p)); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment() {
	float ao = smoothstep(0.12, 0.92, COLOR.r);
	float big = vn(UV * 9.0) * 0.6 + vn(UV * 31.0) * 0.4;
	vec3 c = col * mix(vec3(1.0), dye, step(500.0, weave)) * mix(1.0, 0.74 + 0.5 * big, step(0.01, weave));
	float near = weave > 0.0 ? 1.0 - smoothstep(0.25, 1.1, fwidth(UV.x * weave) + fwidth(UV.y * weave)) : 0.0;
	if (near > 0.0) {
		vec2 q = UV * weave;
		float t = sin(q.x) * sin(q.y + 1.57 * step(0.0, sin(q.x * 0.5)));
		c *= 1.0 + t * 0.16 * depth * near;
		NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(cos(q.x), 0.0, cos(q.y), 0.0)).xyz * 0.12 * depth * near);
	}
	vec3 deep = c * mix(vec3(0.32, 0.27, 0.33), vec3(0.42, 0.2, 0.15), step(weave, 0.0));
	c = mix(deep, c, ao);
	c = mix(c, c * 1.35 + 0.03, COLOR.g * wear);
	c = mix(c, vec3(0.16, 0.13, 0.1) * (0.6 + big), COLOR.b * COLOR.b * 0.55 * step(0.3, wear) * (1.0 - metal));
	ALBEDO = c;
	ROUGHNESS = rough;
	METALLIC = metal * (0.6 + 0.4 * ao);
	SPECULAR = 0.4;
	BACKLIGHT = c * through;
	EMISSION = col * glow;
	AO = mix(0.55, 1.0, ao);
}
