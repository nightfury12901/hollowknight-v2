shader_type spatial;
// A solid thing made of the fragment's shadow: black, lit only where it turns away from the eye. `gone` eats it.
render_mode unshaded, cull_back, shadows_disabled;
uniform vec3 hot : source_color = vec3(0.62, 0.32, 1.0);
uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform float rim = 1.7;
uniform float flow = 0.0;
varying vec3 at;
float hash(vec3 p) { p = fract(p * 0.3183 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1,0,0)), f.x), mix(hash(i + vec3(0,1,0)), hash(i + vec3(1,1,0)), f.x), f.y),
		mix(mix(hash(i + vec3(0,0,1)), hash(i + vec3(1,0,1)), f.x), mix(hash(i + vec3(0,1,1)), hash(i + vec3(1,1,1)), f.x), f.y), f.z);
}
void vertex() { at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(at * 7.0 + vec3(0.0, -TIME * 1.5, 0.0)) * 0.65 + noise(at * 19.0) * 0.35;
	if (n < gone) discard;
	float f = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim);
	float vein = flow * smoothstep(0.62, 0.72, noise(at * 5.0 + vec3(TIME * 1.2, -TIME * 2.0, 0.0)));
	float eaten = (1.0 - smoothstep(gone, gone + 0.12, n)) * step(0.001, gone);
	ALBEDO = mix(vec3(0.012, 0.004, 0.022), mix(hot, vec3(1.0), 0.25 * f) * 2.0, clamp(f + vein * 0.6 + eaten, 0.0, 1.0));
}
