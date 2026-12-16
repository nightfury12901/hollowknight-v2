shader_type spatial;
// Emissive additive "ink" for 3D effect geometry: ribbons, arc sheets, walls, blades, columns.
// Lives inside the low-res 3D viewport, so the full-screen ASCII pass turns it into glyphs and bloom.
// Edges are STEPPED (posterised + cell-scale ordered dither) so they survive the ASCII downsampler.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 tint : source_color = vec3(0.27, 0.88, 1.0);
uniform vec3 core_tint : source_color = vec3(0.94, 1.0, 1.0);
uniform float energy = 1.4;
uniform float alpha = 1.0;
uniform float steps = 4.0;          // brightness bands
uniform float core_width = 0.4;     // portion of the cross-section that burns white
uniform int profile = 0;            // 0 symmetric across UV.y, 1 bright at UV.y=0 (bottom), 2 bright at UV.y=1 (top/outer)
uniform float head = -1.0;          // sweep head along UV.x (negative = no sweep)
uniform float trail = 0.5;          // length of the fading trail behind the head
uniform float reverse = 0.0;        // 1 = sweep runs from UV.x=1 to UV.x=0
uniform float end_fade = 0.0;       // fade both ends of UV.x
uniform float dither_amt = 0.7;
uniform float crackle = 0.0;
uniform float scroll = 0.0;
uniform float rim_outline = 0.0;    // crisp stepped core_tint rim near outer/leading edge
uniform float glitch = 0.0;         // stepped glyph-block edge breakup
uniform float dither_scale = 2.0;   // pixel block size for dither so it survives ASCII averaging

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x), mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float u = reverse > 0.5 ? 1.0 - UV.x : UV.x;
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	if (profile == 1) {
		across = 1.0 - UV.y;
	} else if (profile == 2) {
		across = UV.y;
	}
	float a = across;
	if (head >= 0.0) {
		float d = head - u;
		a *= d >= 0.0 ? clamp(1.0 - d / max(trail, 0.001), 0.0, 1.0) : 0.0;
	}
	if (end_fade > 0.0) {
		a *= smoothstep(0.0, end_fade, u) * smoothstep(0.0, end_fade, 1.0 - u);
	}
	if (crackle > 0.0) {
		float n = vnoise(vec2(u * 18.0 - scroll, UV.y * 6.0 + scroll * 0.3));
		a *= mix(1.0, 0.35 + n * 0.95, crackle);
	}
	if (glitch > 0.0) {
		vec2 cell = floor(vec2(u * 22.0, UV.y * 8.0));
		float gn = hash21(cell + floor(scroll * 0.25));
		a *= mix(1.0, step(0.28, gn + a * 0.65), glitch);
	}
	a = clamp(a * COLOR.a * alpha, 0.0, 1.0);
	float thr = mix(0.5, bayer4(floor(FRAGCOORD.xy / max(dither_scale, 1.0))), dither_amt);
	float q = floor(a * steps + thr) / steps;
	float core = step(1.0 - core_width * 0.65, across) * step(0.55, a);
	if (rim_outline > 0.0) {
		float rim_band = step(0.10, across) * (1.0 - step(0.24, across)) * step(0.22, a);
		core = max(core, rim_band * rim_outline);
		q = max(q, rim_band * rim_outline * 0.85);
	}
	ALBEDO = mix(tint, core_tint, clamp(core, 0.0, 1.0)) * energy;
	ALPHA = clamp(q, 0.0, 1.0);
}
