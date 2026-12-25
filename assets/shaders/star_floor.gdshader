shader_type spatial;
// Inlaid floors: gold orbits, degree ticks and a many-rayed star let into polished stone. Object space
// XZ over `radius`; `lines` can light up (Crown lift, arena telegraph-friendly rings).
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
#include "res://assets/shaders/aeth_common.gdshaderinc"
uniform vec3 stone_a : source_color = vec3(0.16, 0.18, 0.22);
uniform vec3 stone_b : source_color = vec3(0.60, 0.56, 0.48);
uniform vec3 gold : source_color = vec3(0.88, 0.62, 0.26);
uniform float radius = 8.0;
uniform float rays = 8.0;
uniform float gloss = 0.7;
uniform float live = 0.0;
uniform float worn_amt = 0.6;
uniform float calm = 0.0;        // 1 = quiet stone with thin inlay, for floors that must read clearly
uniform sampler2D worn_alb : source_color, hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D worn_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 op;
varying vec3 onrm;
void vertex() { op = VERTEX; onrm = NORMAL; }
void fragment() {
	vec2 p = op.xz / radius;
	float r = length(p); float a = atan(p.x, p.y);
	float aa = fwidth(r) * 1.2 + 0.0015;
	float m = 0.0;
	float th = mix(0.006, 0.0032, calm);
	for (int i = 0; i < 5; i++) { float R = 0.30 + 0.165 * float(i); m = max(m, 1.0 - smoothstep(th, th + aa, abs(r - R))); }
	m = max(m, 1.0 - smoothstep(0.012, 0.012 + aa, abs(r - 0.975)));
	float t72 = abs(fract(a / 6.28318 * 72.0) - 0.5) * 6.28318 / 72.0 * r;
	m = max(m, step(0.90, r) * step(r, 0.96) * (1.0 - smoothstep(0.003, 0.003 + aa, t72)));
	float s = 6.28318 / rays; float k = floor(a / s + 0.5); float b = abs(a - k * s);
	float L = mod(abs(k), 2.0) < 0.5 ? 0.78 : 0.46;
	float ray = r * sin(b) - 0.075 * L * clamp(1.0 - r / L, 0.0, 1.0);
	float star = (1.0 - smoothstep(0.0, aa, ray)) * (1.0 - calm * 0.75);
	float ew = mix(0.006, 0.0022, calm); float edge = 1.0 - smoothstep(ew, ew + aa, abs(ray));
	// small moons on the third orbit
	float mo = length(vec2(r - 0.63, (abs(fract(a / 6.28318 * 7.0) - 0.5) - 0.5) * 6.28318 / 7.0 * 0.63)) - 0.035;
	m = max(m, 1.0 - smoothstep(0.0, aa, mo));
	float wed = step(0.5, fract(a / 6.28318 * rays * 0.5 + 0.25)) ;
	vec3 st = mix(stone_a, stone_b, step(0.30, r) * step(r, 0.465) + step(0.63, r) * step(r, 0.795) * (0.55 + 0.45 * wed) * (1.0 - calm * 0.5));
	float joint = min(abs(fract(a / 6.28318 * 24.0) - 0.5) * 6.28318 / 24.0 * r * radius, 10.0);
	st *= mix(0.6, 1.0, smoothstep(0.0, 0.03, joint));
	// stones let in between the orbits: rings of cut voussoirs, each with its own bed and wear
	float ri = floor(r * radius / 1.15); float seg = max(6.0, floor(6.28318 * (ri + 0.5) * 1.15 / 1.9));
	float av = (a / 6.28318 + 0.5 + hash(vec2(ri, 3.0))) * seg; float id = hash(vec2(ri, floor(av)));
	float jr = min(fract(r * radius / 1.15), 1.0 - fract(r * radius / 1.15)) * 1.15; float ja = min(fract(av), 1.0 - fract(av)) * 6.28318 / seg * r * radius;
	float je = 1.0 - smoothstep(0.012, 0.035, min(jr, ja));
	vec2 cu = op.xz / 3.6 + floor(id * 40.0) * 0.37;
	vec3 bed = textureGrad(worn_alb, cu, dFdx(op.xz) / 3.6, dFdy(op.xz) / 3.6).rgb;
	vec2 bn = textureGrad(worn_nrm, cu, dFdx(op.xz) / 3.6, dFdy(op.xz) / 3.6).xy * 2.0 - 1.0;
	st *= (0.80 + 0.34 * id) * mix(1.0, clamp(dot(bed, vec3(0.33)) / 0.183, 0.3, 1.7), mix(0.6, 0.3, gloss));
	st = mix(st, st * 0.35, je * 0.8);
	st *= 0.82 + 0.34 * fbm(op.xz * 1.3);
	st = mix(st, stone_a * 0.45, star * (0.55 + 0.45 * step(0.0, sin((a - k * s) * 100.0) )));
	float worn = mix(1.0, smoothstep(0.24, 0.46, fbm(op.xz * 0.8 + 3.0)), worn_amt);
	m = max(m, edge * step(r, 0.8)) * worn;
	float crack = 1.0 - smoothstep(0.0, 0.012, abs(vn(op.xz * 0.22 + fbm(op.xz * 0.5) * 0.7) - 0.5));
	st *= 1.0 - crack * 0.6 * worn_amt;
	vec3 au = mix(gold, vec3(dot(gold, vec3(0.4, 0.5, 0.1))) * vec3(1.05, 0.98, 0.72), 0.45);
	au = mix(au, vec3(0.115, 0.105, 0.070), smoothstep(0.30, 0.60, fbm(op.xz * 2.2 + 8.0)) * (0.25 + 0.55 * worn_amt));      // tarnish where nobody walks
	ALBEDO = mix(st, au, m);
	if (onrm.y > 0.7) { NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(vec3(bn.x, 1.6 + 5.0 * gloss, -bn.y)), 0.0)).xyz); }
	METALLIC = m * 0.7;
	ROUGHNESS = mix(mix(0.85, 0.22 + 0.25 * fbm(op.xz * 1.1), gloss), 0.35, m);
	EMISSION = vec3(0.62, 0.74, 1.0) * m * live * (0.8 + 0.2 * sin(TIME * 1.4 - r * 8.0));
}
