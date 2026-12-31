shader_type spatial;
// A window with a room behind it: small panes in lead, some of them mended with other glass, some rooms dark, the fire in them
// lower than the sill. World space, so every building gets its own.
render_mode blend_mix, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 warm : source_color = vec3(1.0, 0.42, 0.12);
uniform vec3 pale : source_color = vec3(1.0, 0.70, 0.34);
uniform vec3 dark : source_color = vec3(0.020, 0.022, 0.030);
uniform float gain = 1.0;
uniform float lived = 0.7;            // how many of the rooms have somebody in them
uniform float pane = 0.26;
uniform vec2 room = vec2(3.1, 4.3);
varying vec3 wp;
varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz); }
void fragment() {
	vec3 n = normalize(wn);
	float along = dot(wp, normalize(vec3(-n.z, 0.0, n.x) + vec3(0.0001, 0.0, 0.0)));
	float face = floor(dot(wp, n) * 0.4);
	vec2 p = vec2(along, wp.y);
	float dist = length(CAMERA_POSITION_WORLD - wp);
	vec2 d = vec2(p.x + p.y * 0.62, p.x - p.y * 0.62) / pane;
	vec2 id = floor(d), f = abs(fract(d) - 0.5);
	float aa = clamp(dist * 0.0022 / pane, 0.02, 0.5);
	float lead = smoothstep(0.455 - aa, 0.475 + aa, max(f.x, f.y)) * (1.0 - smoothstep(28.0, 70.0, dist) * 0.7);
	float odd = hash(id + face);
	// one room runs into the next over a wall's width, so no window is ever cut straight across
	float rx = p.x / room.x + face * 0.37;
	vec2 rm = vec2(floor(rx), face * 3.1);
	float who = hash(rm);
	float lit = mix(smoothstep(1.0 - lived, 1.0 - lived + 0.12, who), smoothstep(1.0 - lived, 1.0 - lived + 0.12, hash(rm + vec2(1.0, 0.0))), smoothstep(0.80, 1.0, fract(rx)));
	float fy = 0.5 - 0.5 * cos(TAU * p.y / room.y);
	// the light moves as a hearth does, and slides a little as one walks by
	vec3 v = normalize(wp - CAMERA_POSITION_WORLD);
	float deep = vn(vec2((p.x + dot(v, normalize(vec3(-n.z, 0.0, n.x) + vec3(0.0001, 0.0, 0.0))) * 1.6) * 0.9, p.y * 0.7 + v.y * 1.2) + face * 5.0);
	float fl = 0.86 + 0.14 * vn(vec2(TIME * (1.6 + who), who * 40.0));
	float l = lit * (0.30 + 0.95 * (1.0 - fy)) * (0.45 + 0.9 * deep) * fl * (0.72 + 0.45 * odd);
	vec3 c = mix(warm, pale, clamp(deep * 0.9 + (odd - 0.5) * 0.5, 0.0, 1.0));
	c = mix(c, c * vec3(0.75, 0.42, 0.30), step(0.94, odd));
	ALBEDO = mix(dark * (0.6 + 0.8 * odd), vec3(0.012), lead);
	EMISSION = c * l * gain * (1.0 - lead * 0.94);
	ROUGHNESS = mix(0.10 + 0.22 * odd, 0.7, lead);
	SPECULAR = 0.6;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4((odd - 0.5) * 0.10, (hash(id + 9.0) - 0.5) * 0.10, (odd - 0.5) * 0.10, 0.0)).xyz);
}
