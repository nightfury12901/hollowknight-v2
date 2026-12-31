shader_type spatial;
// Flat effect that lies ON the ground plane: rings, rune circles, pull-in rings, radial spokes, danger zones.
// Put it on a PlaneMesh a few centimetres above the floor. Depth-tested, so walls and props hide it.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 tint : source_color = vec3(0.27, 0.88, 1.0);
uniform vec3 core_tint : source_color = vec3(0.94, 1.0, 1.0);
uniform float energy = 1.3;
uniform float alpha = 1.0;
uniform float steps = 4.0;
uniform float dither_amt = 0.6;
uniform int shape = 0;              // 0 = polar (rings / discs), 1 = rectangle (danger zone)
// polar (all radii are fractions of the half-size of the plane)
uniform float radius = 0.9;
uniform float ring_w = 0.07;
uniform float fill = 0.0;
uniform float spin = 0.0;
uniform float ticks = 0.0;          // rune segments around the ring (0 = solid)
uniform float tick_amt = 0.7;
uniform float inner_rings = 0.0;    // concentric lines inside the ring
uniform float inner_phase = 0.0;
uniform float spokes = 0.0;         // radial crack / rune spokes inside the ring
uniform float spoke_w = 0.14;
// rectangle (UV.y = 0 is the far end, the effect runs from UV.y = 1 towards UV.y = 0)
uniform float sweep = 1.0;
uniform float edge_x = 0.07;
uniform float edge_y = 0.04;
uniform float hatch = 0.0;
uniform float rect_aspect = 1.25;
uniform float pulse = 0.0;
uniform float hatch_scroll = 1.6;

float bayer4(vec2 p) {
	ivec2 i = ivec2(mod(p, 4.0));
	int idx = i.x + i.y * 4;
	float m[16] = float[16](0.0, 8.0, 2.0, 10.0, 12.0, 4.0, 14.0, 6.0, 3.0, 11.0, 1.0, 9.0, 15.0, 7.0, 13.0, 5.0);
	return (m[idx] + 0.5) / 16.0;
}

float fill_amount(float stripes, float along, float sw) {
	return mix(0.32, 0.86, stripes) * (0.52 + 0.48 * along / max(sw, 0.01));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = 0.0;
	float core = 0.0;
	if (shape == 0) {
		float r = length(p);
		float ang = atan(p.y, p.x) + spin;
		float ring = clamp(1.0 - abs(r - radius) / max(ring_w, 0.001), 0.0, 1.0);
		float gate = 1.0;
		if (ticks > 0.5) {
			float seg = fract(ang / 6.2831853 * ticks);
			gate = mix(1.0, step(0.38, seg), tick_amt);
		}
		a = ring * gate;
		core = step(0.6, ring) * gate;
		if (fill > 0.0 && r < radius) {
			a = max(a, fill * (0.3 + 0.7 * r / max(radius, 0.001)));
		}
		if (inner_rings > 0.5 && r < radius) {
			float rr = fract(r / max(radius, 0.001) * inner_rings + inner_phase);
			float line = 1.0 - smoothstep(0.0, 0.18, rr);
			a = max(a, line * (0.35 + 0.65 * r / max(radius, 0.001)) * 0.9);
		}
		if (spokes > 0.5 && r < radius && r > 0.08) {
			float sp = abs(fract(ang / 6.2831853 * spokes) - 0.5) * 2.0;
			float ray = 1.0 - smoothstep(0.0, spoke_w, sp);
			float rmask = (1.0 - smoothstep(radius * 0.55, radius, r)) * smoothstep(0.08, 0.22, r);
			a = max(a, ray * rmask * 0.95);
			core = max(core, step(0.55, ray * rmask));
		}
	} else {
		float along = 1.0 - UV.y;
		float ex = 1.0 - abs(p.x);
		float ey = min(along, 1.0 - along);
		// Scorched ground, not a painted sign: a thin burning edge round exactly the ground that will be hit, a
		// low glow inside it that runs out from the attacker, and the front of that glow, which arrives with the blow.
		vec2 fw = fwidth(vec2(ex, ey)) + 0.0001;
		float edge = max(1.0 - smoothstep(edge_x * 0.25, edge_x * 0.25 + max(fw.x * 2.0, edge_x * 0.3), ex), 1.0 - smoothstep(edge_y * 0.25, edge_y * 0.25 + max(fw.y * 2.0, edge_y * 0.3), ey));
		float inner = max(exp(-ex * 9.0), exp(-ey * 14.0)) * 0.4;
		float filled = 1.0 - smoothstep(sweep - 0.02, sweep + 0.005, along);
		float lead = exp(-abs(along - sweep) * 26.0) * step(0.01, sweep) * step(along, sweep + 0.04);
		a = max(max(edge * 0.85, inner), max(filled * (0.1 + 0.2 * along / max(sweep, 0.01)), lead * 0.75));
		core = max(edge * 0.35, lead * 0.6);
		float pre_flash = smoothstep(0.72, 1.0, sweep);
		a *= 0.85 + 0.3 * pre_flash;
	}
	a = clamp(a * alpha, 0.0, 1.0);
	float thr = mix(0.5, bayer4(floor(FRAGCOORD.xy / 2.0)), dither_amt);
	float q = shape == 1 ? a : floor(a * steps + thr) / steps;
	ALBEDO = mix(tint, core_tint, clamp(core, 0.0, 1.0)) * energy;
	ALPHA = clamp(q, 0.0, 1.0);
}
