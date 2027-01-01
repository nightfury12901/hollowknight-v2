shader_type spatial;
// Water that has not moved for a very long time. It gives back what stands over it: a short march through what is already on the
// screen (both renderers), falling back to the colour of the dark above.
render_mode blend_mix, depth_draw_always, cull_back, specular_schlick_ggx, shadows_disabled;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D deep_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.012, 0.012, 0.018);
uniform vec3 above : source_color = vec3(0.13, 0.11, 0.14);
uniform float ripple = 0.010;
uniform vec2 beam = vec2(0.0, 0.0);        // where the light comes down, and how wide it is
uniform float wide = 6.0;
varying vec3 wpos;
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h2(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y); }
float view_z(vec2 uv, mat4 inv) {
	float d = textureLod(deep_tex, uv, 0.0).r;
	vec4 p;
	if (OUTPUT_IS_SRGB) { p = inv * vec4(vec3(uv, d) * 2.0 - 1.0, 1.0); } else { p = inv * vec4(uv * 2.0 - 1.0, d, 1.0); }
	return p.z / p.w;
}
void fragment() {
	vec2 q = wpos.xz * vec2(0.55, 0.22);
	float t = TIME * 0.18;
	vec2 g = vec2(vn(q + t) - vn(q + vec2(0.6, 0.0) + t), vn(q * 1.7 - t) - vn(q * 1.7 + vec2(0.0, 0.6) - t));
	float far = length(VERTEX);
	vec3 nw = normalize(vec3(g.x * ripple * 2.0, 1.0, g.y * ripple * 5.0));
	vec3 n = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	vec3 v = normalize(VERTEX);
	vec3 r = reflect(v, n);
	float fres = 0.10 + 0.90 * pow(1.0 - clamp(dot(-v, n), 0.0, 1.0), 3.0);
	vec3 col = above;
	float step_ = max(far * 0.035, 0.6);
	vec3 p = VERTEX;
	float got = 0.0;
	vec2 uv = vec2(0.0);
	for (int i = 0; i < 34; i++) {
		vec3 last = p;
		p += r * step_;
		step_ *= 1.13;
		vec4 c = PROJECTION_MATRIX * vec4(p, 1.0);
		if (c.w <= 0.0) { break; }
		uv = c.xy / c.w * 0.5 + 0.5;
		if (uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) { break; }
		float z = view_z(uv, INV_PROJECTION_MATRIX);
		if (z > p.z) {
			vec3 a = last; vec3 b = p;
			for (int k = 0; k < 5; k++) {
				vec3 m = (a + b) * 0.5;
				vec4 mc = PROJECTION_MATRIX * vec4(m, 1.0);
				uv = mc.xy / mc.w * 0.5 + 0.5;
				if (view_z(uv, INV_PROJECTION_MATRIX) > m.z) { b = m; } else { a = m; }
			}
			got = 1.0;
			break;
		}
		got = 0.35;       // open air so far: what is on the screen there is the far smoke
	}
	if (got > 0.0) {
		vec2 e = smoothstep(vec2(0.0), vec2(0.08), uv) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), uv));
		vec3 s = textureLod(screen, clamp(uv, vec2(0.002), vec2(0.998)), 1.0).rgb;
		col = mix(above, min(s, vec3(3.0)), e.x * e.y);
	}
	vec3 rw = normalize((INV_VIEW_MATRIX * vec4(r, 0.0)).xyz);
	vec2 rh = normalize(rw.xz + 1e-5);
	vec2 to = beam - wpos.xz;
	float along = dot(to, rh);
	float miss = abs(to.x * rh.y - to.y * rh.x);
	col += vec3(1.0, 0.66, 0.34) * step(0.0, along) * (exp(-pow(miss / (wide * 0.5), 2.0)) * 0.9 + exp(-miss / (wide * 2.2)) * 0.16) * (got > 0.9 ? 0.25 : 1.0);
	float shore = clamp((VERTEX.z - view_z(SCREEN_UV, INV_PROJECTION_MATRIX)) * 0.35, 0.0, 1.0);
	ALBEDO = vec3(0.0);
	EMISSION = mix(deep, col * 0.92, clamp(fres, 0.0, 1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	ALPHA = mix(0.55, 1.0, shore);
}
