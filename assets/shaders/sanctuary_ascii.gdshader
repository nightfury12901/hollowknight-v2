shader_type canvas_item;

// Sanctuary ASCII renderer: a material-aware successor to full_ascii.gdshader (which is unchanged
// and still used by the CLASSIC preset). Same integer-pixel glyph grid, same tone controls, plus:
//
//  * Material families. A tiny UNSHADED pass (albedo_texture, one texel per glyph cell, rendered
//    by a second camera in the same world) tells each cell what it is made of. Stone, marble /
//    bone, metal, wood, ice, snow, foliage, water, magic, corruption, emissive light and figures
//    each draw from their own 8-glyph ramp in sanctuary_glyph_atlas.png. Lighting only sets the
//    density level inside the family. Without the pass (use_albedo = 0) the lit colour is white-
//    balanced against scene_tint and classified instead.
//  * Few, wide density levels (8, not 70), so small lighting changes rarely flip a glyph.
//  * Shadow detail: a surface in deep shadow keeps a faint low glyph; only true void is empty.
//  * Silhouette lines: thin dark strokes on the cell border wherever the material changes, which
//    separates statues, pillars and Kael from what is behind them without a noisy edge glyph.
//  * Soft highlight knee, so bright light never clips to a white block.
//  * Focus figures: Kael (and the current enemy) are passed in screen space and always read as
//    figures with a minimum ink level.

uniform sampler2D source_texture : filter_linear, repeat_disable;
uniform sampler2D glyph_atlas : filter_linear, repeat_disable;
uniform sampler2D albedo_texture : filter_linear, repeat_disable;   // 2 texels per cell: averaged
uniform sampler2D figure_texture : filter_linear, repeat_disable;   // alpha = Kael / enemy
uniform vec2 display_size = vec2(1280.0, 720.0);
uniform vec2 cell_px = vec2(12.0, 18.0);
uniform vec2 atlas_grid = vec2(16.0, 8.0);
uniform vec2 glyph_texels = vec2(16.0, 24.0);
uniform vec3 background_color : source_color = vec3(0.004, 0.005, 0.008);

uniform float effect_strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness : hint_range(-0.5, 0.5) = 0.02;
uniform float contrast : hint_range(0.5, 2.5) = 1.12;
uniform float gamma : hint_range(0.4, 2.0) = 1.0;
uniform float color_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 0.7;
uniform float accent_saturation : hint_range(0.0, 2.0) = 1.3;
uniform float ink_boost : hint_range(0.5, 3.0) = 1.35;
uniform float ink_gain : hint_range(0.5, 4.0) = 1.4;
uniform float cell_fill : hint_range(0.0, 1.0) = 0.7;
uniform float shadow_lift : hint_range(0.0, 0.3) = 0.0;
uniform float glow_threshold : hint_range(0.3, 1.0) = 0.75;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.25;
uniform float dark_glyph_threshold : hint_range(0.0, 0.5) = 0.12;
uniform float film_grain_strength : hint_range(0.0, 0.08) = 0.0;

uniform float use_albedo : hint_range(0.0, 1.0) = 1.0;
uniform vec3 scene_tint : source_color = vec3(1.0);
uniform float highlight_knee : hint_range(0.5, 1.0) = 0.78;
uniform float shadow_glyph : hint_range(0.0, 1.0) = 0.5;     // strength of glyphs kept in deep shadow
uniform float outline_strength : hint_range(0.0, 1.0) = 0.55;
uniform float edge_glyphs : hint_range(0.0, 1.0) = 0.0;
uniform float edge_strength : hint_range(0.0, 3.0) = 0.6;
uniform float use_figure_mask : hint_range(0.0, 1.0) = 1.0;
uniform float pattern_strength : hint_range(0.0, 1.0) = 1.0;   // material surface patterns
uniform float outline_threshold : hint_range(0.05, 1.0) = 0.42;
uniform float debug_families : hint_range(0.0, 1.0) = 0.0;   // 1 = colour cells by family

const float FAMILY_STONE = 0.0;
const float FAMILY_MARBLE = 1.0;
const float FAMILY_METAL = 2.0;
const float FAMILY_WOOD = 3.0;
const float FAMILY_ICE = 4.0;
const float FAMILY_SNOW = 5.0;
const float FAMILY_FOLIAGE = 6.0;
const float FAMILY_WATER = 7.0;
const float FAMILY_MAGIC = 8.0;
const float FAMILY_CORRUPT = 9.0;
const float FAMILY_EMISSIVE = 10.0;
const float FAMILY_FIGURE = 11.0;
const float EDGE_BASE = 96.0;      // | - / \ _ = + .

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 rgb2hsv(vec3 c) {
	vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
	vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
	vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));
	float d = q.x - min(q.w, q.y);
	float e = 1.0e-10;
	return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
}

bool hue_in(float h, float a, float b) {
	return h >= a && h <= b;
}

// Material family from a surface colour (albedo, or white-balanced lit colour).
float classify(vec3 alb, float lit_l) {
	vec3 hsv = rgb2hsv(clamp(alb, 0.0, 1.0));
	float h = hsv.x;
	float s = hsv.y;
	float v = hsv.z;
	float l = luma(alb);
	if (lit_l > glow_threshold && lit_l > l * 1.35 + 0.12) return FAMILY_EMISSIVE;
	if (s > 0.25 && v > 0.15 && hue_in(h, 0.70, 0.93)) return FAMILY_CORRUPT;
	if (s > 0.45 && v > 0.55 && hue_in(h, 0.45, 0.70)) return FAMILY_MAGIC;
	if (s > 0.45 && hue_in(h, 0.44, 0.57)) return FAMILY_WATER;
	if (s > 0.12 && s < 0.55 && v > 0.55 && hue_in(h, 0.47, 0.64)) return FAMILY_ICE;
	if (s < 0.12 && v > 0.78) return FAMILY_SNOW;
	if (s > 0.18 && hue_in(h, 0.17, 0.44)) return FAMILY_FOLIAGE;
	if (s > 0.42 && v > 0.35 && hue_in(h, 0.06, 0.17)) return FAMILY_METAL;
	if (s > 0.22 && v < 0.5 && hue_in(h, 0.02, 0.14)) return FAMILY_WOOD;
	if (s > 0.45 && (h < 0.04 || h > 0.93)) return FAMILY_FIGURE;   // dyed cloth, banners
	if (s < 0.24 && v > 0.52) return FAMILY_MARBLE;
	return FAMILY_STONE;
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Material surface pattern: a level offset (-1, 0, +1) that depends on the cell's place in the
// grid, so a flat wall reads as coursed masonry, wood as grain, foliage as clumps, water as
// slow swell, instead of one repeated glyph. Spatially fixed (no per-frame noise) except water.
float pattern_offset(float fam, vec2 cell, float t_time) {
	if (fam == FAMILY_STONE) {
		// Ashlar: every third row is a mortar course; joints stagger by course.
		float course = floor(cell.y / 3.0);
		bool mortar = mod(cell.y, 3.0) < 0.5;
		bool joint = mod(cell.x + course * 3.0, 7.0) < 0.5;
		return (mortar || joint) ? -1.0 : 0.0;
	}
	if (fam == FAMILY_WOOD) {
		return mod(cell.y, 2.0) < 0.5 ? -1.0 : 0.0;
	}
	if (fam == FAMILY_METAL) {
		return mod(cell.x, 3.0) < 0.5 ? 1.0 : 0.0;   // vertical sheen
	}
	if (fam == FAMILY_FOLIAGE) {
		float h = hash21(floor(cell / 2.0) + 7.0);
		return h < 0.33 ? -1.0 : (h > 0.8 ? 1.0 : 0.0);
	}
	if (fam == FAMILY_WATER) {
		return sin(cell.x * 0.7 + cell.y * 1.3 - t_time * 1.2) > 0.55 ? 1.0 : 0.0;
	}
	if (fam == FAMILY_SNOW) {
		return hash21(cell + 3.0) < 0.3 ? -1.0 : 0.0;
	}
	return 0.0;
}

void fragment() {
	vec2 pixel = floor(UV * display_size);
	vec2 cell = floor(pixel / cell_px);
	vec2 local = (pixel - cell * cell_px + 0.5) / cell_px;
	vec2 cell_uv = cell * cell_px / display_size;
	vec2 cell_span = cell_px / display_size;
	vec2 grid = display_size / cell_px;
	vec2 cell_centre = (cell + 0.5) * cell_span;

	// 3x3 average of the lit image over the cell footprint.
	vec3 sum = vec3(0.0);
	for (int j = 0; j < 3; j++) {
		for (int i = 0; i < 3; i++) {
			vec2 offset = (vec2(float(i), float(j)) + 0.5) / 3.0;
			sum += texture(source_texture, cell_uv + offset * cell_span).rgb;
		}
	}
	vec3 rgb = sum / 9.0;
	float l = luma(rgb);

	// Surface colour: the unshaded material pass, or the lit colour white-balanced to the scene.
	vec3 tint = max(scene_tint, vec3(0.05));
	vec3 wb = rgb / (tint / max(max(tint.r, tint.g), tint.b));
	vec3 alb = use_albedo > 0.5 ? texture(albedo_texture, cell_centre).rgb : wb;
	// Beyond the material camera's range (or sky) the pass is black: fall back to the lit colour.
	if (use_albedo > 0.5 && max(max(alb.r, alb.g), alb.b) < 0.02 && l > 0.04) alb = wb;
	vec3 alb_r = use_albedo > 0.5 ? texture(albedo_texture, cell_centre + vec2(cell_span.x, 0.0)).rgb : alb;
	vec3 alb_d = use_albedo > 0.5 ? texture(albedo_texture, cell_centre + vec2(0.0, cell_span.y)).rgb : alb;
	float alum = luma(alb);
	bool is_void = max(max(alb.r, alb.g), alb.b) < 0.03 && l < 0.04;

	float fam = classify(alb, l);
	bool focus = use_figure_mask > 0.5 && texture(figure_texture, cell_centre).a > 0.3;
	if (focus && fam != FAMILY_EMISSIVE) {
		fam = FAMILY_FIGURE;
	}

	// Tone: contrast / brightness / gamma, then a soft knee so highlights never clip to a block.
	float t = clamp((l - 0.5) * contrast + 0.5 + brightness, 0.0, 1.0);
	t = pow(t, gamma);
	t = clamp(t + shadow_lift, 0.0, 1.0);
	if (t > highlight_knee) {
		float x = t - highlight_knee;
		t = highlight_knee + x / (1.0 + x / (1.0 - highlight_knee));
	}
	// 8 wide levels; 0 = empty. Shadowed real surfaces keep level 1 (a faint dot / comma).
	float level = floor(t * 7.0 + 0.5);
	float shadow_cell = 0.0;
	if (level < 1.0 && !is_void && alum > 0.035) {
		level = 1.0;
		shadow_cell = 1.0;
	}
	if (level >= 2.0 && shadow_cell < 0.5 && pattern_strength > 0.5) {
		level += pattern_offset(fam, cell, TIME);
	}
	if (focus) {
		level = max(level, 3.0);
	}
	level = clamp(level, 0.0, 7.0);

	// Optional oriented edge glyphs on strong luminance edges (off in the CLEAN preset).
	float idx = fam * 8.0 + level;
	if (edge_glyphs > 0.5) {
		float lr = luma(texture(source_texture, cell_uv + vec2(cell_span.x, cell_span.y * 0.5)).rgb);
		float ll = luma(texture(source_texture, cell_uv + vec2(0.0, cell_span.y * 0.5)).rgb);
		float lt = luma(texture(source_texture, cell_uv + vec2(cell_span.x * 0.5, 0.0)).rgb);
		float lb = luma(texture(source_texture, cell_uv + vec2(cell_span.x * 0.5, cell_span.y)).rgb);
		float gx = lr - ll;
		float gy = lb - lt;
		float edge = clamp(length(vec2(gx, gy)) * 2.0 * edge_strength, 0.0, 1.0);
		if (edge > 0.35) {
			float ax = abs(gx);
			float ay = abs(gy);
			idx = EDGE_BASE + (ay < ax * 0.42 ? 0.0 : (ax < ay * 0.42 ? 1.0 : (gx * gy > 0.0 ? 2.0 : 3.0)));
		}
	}

	vec2 gcell = vec2(mod(idx, atlas_grid.x), floor(idx / atlas_grid.x));
	vec2 inset = vec2(0.5) / glyph_texels;
	vec2 glyph_uv = (gcell + clamp(local, inset, vec2(1.0) - inset)) / atlas_grid;
	float a = clamp(texture(glyph_atlas, glyph_uv).a * ink_gain, 0.0, 1.0);
	if (shadow_cell < 0.5) {
		a *= smoothstep(dark_glyph_threshold * 0.6, dark_glyph_threshold + 0.1, t) * 0.75 + 0.25;
	}

	// Colour: natural families carry their own colour, accents (fire, magic, corruption, water,
	// foliage, metal, figures) are saturated harder.
	bool accent = fam == FAMILY_MAGIC || fam == FAMILY_CORRUPT || fam == FAMILY_EMISSIVE || fam == FAMILY_WATER
			|| fam == FAMILY_FOLIAGE || fam == FAMILY_METAL || fam == FAMILY_FIGURE;
	float sat = accent ? accent_saturation : saturation;
	vec3 col = mix(vec3(luma(rgb)), rgb, sat) * color_intensity;
	vec3 ink = 1.0 - exp(-col * ink_boost * 1.7);
	if (fam == FAMILY_EMISSIVE) {
		ink = min(ink * 1.15, vec3(0.97));   // bright, but never a blown-out block
	}
	if (shadow_cell > 0.5) {
		// The surface colour, dim: dark stone reads as dark stone, not as black.
		ink = mix(vec3(luma(alb)), alb, saturation) * shadow_glyph * 0.32 + vec3(0.012);
	}
	if (focus) {
		ink = max(ink, vec3(0.16, 0.15, 0.17));   // Kael's darkest cloth still reads
	}

	// Backing: the smooth source image under the glyphs (no per-cell rectangles).
	vec3 smooth_under = texture(source_texture, UV).rgb;
	vec3 under = mix(rgb, smooth_under, 0.7);
	vec3 under_col = mix(vec3(luma(under)), under, sat) * color_intensity;
	vec3 fill = under_col * cell_fill * (0.75 + 0.5 * t);
	vec3 ascii = mix(background_color + fill, ink, a);

	// Silhouette strokes: a thin dark line on the cell border where the material changes.
	if (use_albedo > 0.5 && outline_strength > 0.001) {
		float dr = length(alb - alb_r);
		float dd = length(alb - alb_d);
		float line = 0.0;
		if (dr > outline_threshold && local.x > 1.0 - 1.6 / cell_px.x) line = 1.0;
		if (dd > outline_threshold && local.y > 1.0 - 1.6 / cell_px.y) line = 1.0;
		ascii = mix(ascii, background_color, line * outline_strength);
	}

	if (debug_families > 0.5) {
		vec3 fc = vec3(fract(fam * 0.37), fract(fam * 0.61 + 0.2), fract(fam * 0.83 + 0.5));
		ascii = mix(ascii, fc, 0.6);
	}

	vec2 vuv = UV - vec2(0.5, 0.46);
	float vig = 1.0 - smoothstep(0.32, 0.85, length(vuv * vec2(1.25, 1.0))) * vignette_strength;
	vec3 raw = texture(source_texture, UV).rgb;
	vec3 result = mix(raw, ascii, effect_strength) * vig;
	COLOR = vec4(max(result, vec3(0.0)), 1.0);
}
