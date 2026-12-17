shader_type canvas_item;

// Full-screen colour ASCII renderer for The Hollow Crown (Phase 1 rewrite).
//
// Grid stability: the glyph grid is defined in INTEGER SCREEN PIXELS (cell_px), not in
// source-texture pixels. The old version derived cells in the 960x540 source space and
// stretched them by a fractional factor, so glyph strokes beat against the pixel grid and
// drew a moire / checkerboard lattice. Here every glyph cell covers a whole number of
// screen pixels, the atlas is sampled with an inset so neighbouring glyphs never bleed, and
// the area behind the glyphs is the smooth source image instead of hard per-cell rectangles.

uniform sampler2D source_texture : filter_linear, repeat_disable;
uniform sampler2D glyph_atlas : filter_linear, repeat_disable;
uniform vec2 display_size = vec2(1280.0, 720.0);
uniform vec2 cell_px = vec2(6.0, 9.0);
uniform vec2 atlas_grid = vec2(16.0, 5.0);
uniform vec2 glyph_texels = vec2(8.0, 12.0);
uniform float glyph_count = 70.0;
uniform vec3 background_color : source_color = vec3(0.004, 0.005, 0.008);

uniform float effect_strength : hint_range(0.0, 1.0) = 1.0;
uniform float brightness : hint_range(-0.5, 0.5) = 0.02;
uniform float contrast : hint_range(0.5, 2.5) = 1.12;
uniform float gamma : hint_range(0.4, 2.0) = 1.0;
uniform float color_intensity : hint_range(0.0, 2.0) = 1.0;
uniform float saturation : hint_range(0.0, 2.0) = 0.35;
uniform float accent_saturation : hint_range(0.0, 2.0) = 1.0;
uniform float grass_saturation : hint_range(0.0, 2.0) = 0.55;
uniform vec3 ink_floor : source_color = vec3(0.004, 0.005, 0.007);
// Optional block of random scrolling letters in the top-right corner (0 = off).
uniform float scroll_text_strength : hint_range(0.0, 1.0) = 0.045;
uniform vec4 scroll_text_rect = vec4(0.0, 0.0, 1.0, 1.0);       // adaptive screen-wide dark-zone placement
uniform float scroll_text_fade : hint_range(0.01, 0.3) = 0.06;  // edge fade width in screen UV
uniform float scroll_text_speed : hint_range(0.0, 4.0) = 1.0;
uniform float scroll_text_first_glyph = 32.0;                    // atlas index of the first letter
uniform float scroll_text_glyph_count = 30.0;                    // letters/digits/# etc. in the atlas
uniform float ink_boost : hint_range(0.5, 3.0) = 1.3;
uniform float ink_gain : hint_range(0.5, 4.0) = 2.4;
uniform float cell_fill : hint_range(0.0, 1.0) = 0.75;
uniform float shadow_lift : hint_range(0.0, 0.3) = 0.0;
uniform float edge_strength : hint_range(0.0, 3.0) = 1.0;
uniform float edge_glyphs : hint_range(0.0, 1.0) = 1.0;
uniform float glow_threshold : hint_range(0.3, 1.0) = 0.8;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.5;
uniform float grass_mask_strength : hint_range(0.0, 1.0) = 0.35;
uniform float dark_glyph_threshold : hint_range(0.0, 0.5) = 0.12;
uniform float film_grain_strength : hint_range(0.0, 0.08) = 0.002;

const float IDX_VERTICAL = 27.0;   // |
const float IDX_BACKSLASH = 28.0;  // \
const float IDX_SLASH = 29.0;      // /
const float IDX_DASH = 18.0;       // -

float luma(vec3 c) {
	return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 pixel = floor(UV * display_size);
	vec2 cell = floor(pixel / cell_px);
	vec2 local = (pixel - cell * cell_px + 0.5) / cell_px;
	vec2 cell_uv = cell * cell_px / display_size;
	vec2 cell_span = cell_px / display_size;

	// 3x3 box average over the cell footprint, plus left/right/top/bottom columns for edges.
	vec3 sum = vec3(0.0);
	vec3 left = vec3(0.0);
	vec3 right = vec3(0.0);
	vec3 top = vec3(0.0);
	vec3 bottom = vec3(0.0);
	for (int j = 0; j < 3; j++) {
		for (int i = 0; i < 3; i++) {
			vec2 offset = (vec2(float(i), float(j)) + 0.5) / 3.0;
			vec3 c = texture(source_texture, cell_uv + offset * cell_span).rgb;
			sum += c;
			if (i == 0) left += c;
			if (i == 2) right += c;
			if (j == 0) top += c;
			if (j == 2) bottom += c;
		}
	}
	vec3 rgb = sum / 9.0;
	float l = luma(rgb);
	float gx = (luma(right) - luma(left)) / 3.0;
	float gy = (luma(bottom) - luma(top)) / 3.0;
	float edge = clamp(length(vec2(gx, gy)) * 4.0 * edge_strength, 0.0, 1.0);

	// Luminance remap: lift shadows so dark surfaces keep structure.
	float t = clamp((l - 0.5) * contrast + 0.5 + brightness, 0.0, 1.0);
	t = pow(t, gamma);
	t = clamp(t + shadow_lift, 0.0, 1.0);
	float glow = smoothstep(glow_threshold, 1.0, max(max(rgb.r, rgb.g), rgb.b));
	t = min(t, mix(0.72, 1.0, glow));

	float idx = floor(t * (glyph_count - 1.0) + 0.5);

	// Silhouette edges use line glyphs aligned to the edge so shapes read as drawn outlines.
	if (edge_glyphs > 0.5 && edge > 0.28) {
		float ax = abs(gx);
		float ay = abs(gy);
		if (ay < ax * 0.42) {
			idx = IDX_VERTICAL;
		} else if (ax < ay * 0.42) {
			idx = IDX_DASH;
		} else if (gx * gy > 0.0) {
			idx = IDX_SLASH;
		} else {
			idx = IDX_BACKSLASH;
		}
	}

	vec2 gcell = vec2(mod(idx, atlas_grid.x), floor(idx / atlas_grid.x));
	vec2 inset = vec2(0.5) / glyph_texels;
	vec2 glyph_uv = (gcell + clamp(local, inset, vec2(1.0) - inset)) / atlas_grid;
	float a = clamp(texture(glyph_atlas, glyph_uv).a * ink_gain, 0.0, 1.0);
	// Fade glyph coverage in low luminance so ink density follows the scene rather than filling black pools.
	a *= smoothstep(dark_glyph_threshold, dark_glyph_threshold + 0.16, t);

	float gray = luma(rgb);
	// Selective saturation: grey-white by default, colour only for bright cyan/violet/red FX accents and grass.
	float blue_accent = smoothstep(0.07, 0.22, rgb.b - max(rgb.r, rgb.g * 0.85)) * smoothstep(0.20, 0.45, rgb.b);
	float violet_accent = smoothstep(0.06, 0.20, (rgb.r + rgb.b) * 0.5 - rgb.g) * smoothstep(0.22, 0.48, rgb.b);
	float danger_accent = smoothstep(0.08, 0.22, rgb.r - max(rgb.g, rgb.b)) * smoothstep(0.22, 0.45, rgb.r);
	float grass = smoothstep(0.005, 0.032, rgb.g - max(rgb.r, rgb.b));
	float fx_mask = max(blue_accent, max(violet_accent, danger_accent));
	float sat = max(mix(saturation, accent_saturation, fx_mask), mix(saturation, grass_saturation, grass));
	a *= 1.0 - grass * grass_mask_strength;
	vec3 col = mix(vec3(gray), rgb, sat) * color_intensity;
	vec3 ink = 1.0 - exp(-(col * ink_boost * 1.7 + glow * col * 1.2));
	ink = clamp(ink + ink_floor, 0.0, 1.0);

	// Backing: the smooth source image (no hard per-cell rectangles, so no lattice).
	vec3 smooth_under = texture(source_texture, UV).rgb;
	vec3 under = mix(rgb, smooth_under, 0.7);
	vec3 under_col = mix(vec3(luma(under)), under, sat) * color_intensity;
	vec3 fill = under_col * cell_fill * (0.75 + 0.5 * t);
	vec3 ascii = mix(background_color + fill, ink, a);

	// Dim scrolling letters, top-right, fading out towards every edge of their block.
	if (scroll_text_strength > 0.001) {
		vec2 grid = display_size / cell_px;
		vec2 cuv = (cell + 0.5) / grid;
		vec2 r0 = scroll_text_rect.xy;
		vec2 r1 = scroll_text_rect.zw;
		float f = scroll_text_fade;
		float m = smoothstep(r0.x, r0.x + f, cuv.x) * (1.0 - smoothstep(r1.x - f * 0.5, r1.x, cuv.x))
				* smoothstep(r0.y, r0.y + f * 0.5, cuv.y) * (1.0 - smoothstep(r1.y - f, r1.y, cuv.y));
		// Letters settle into naturally dark portions of the image instead of occupying a fixed corner.
		m *= 1.0 - smoothstep(0.12, 0.42, l);
		if (m > 0.001) {
			float col_speed = 0.4 + hash21(vec2(cell.x, 3.0)) * 1.6;
			float row = cell.y + floor(TIME * scroll_text_speed * col_speed * 3.0);
			vec2 sc = vec2(cell.x, row);
			float column = step(0.985, hash21(vec2(cell.x, 147.0)));
			float on = column * step(0.96, hash21(sc * 1.7 + 11.0));
			float pick = floor(hash21(sc + 5.0) * scroll_text_glyph_count);
			float sidx = scroll_text_first_glyph + min(pick, scroll_text_glyph_count - 1.0);
			vec2 sg = vec2(mod(sidx, atlas_grid.x), floor(sidx / atlas_grid.x));
			vec2 suv = (sg + clamp(local, inset, vec2(1.0) - inset)) / atlas_grid;
			float sa = clamp(texture(glyph_atlas, suv).a * ink_gain, 0.0, 1.0);
			float lum = 0.45 + 0.55 * hash21(sc + 23.0);
			vec3 tc = vec3(0.5, 0.56, 0.62) * lum * scroll_text_strength * m * on;
			ascii = mix(ascii, max(ascii, tc), sa);
		}
	}

	// Soft vignette separates the bright middle ground from the dark foreground and edges.
	vec2 vuv = UV - vec2(0.5, 0.46);
	float vig = 1.0 - smoothstep(0.32, 0.85, length(vuv * vec2(1.25, 1.0))) * vignette_strength;

	vec3 raw = texture(source_texture, UV).rgb;
	vec3 result = mix(raw, ascii, effect_strength) * vig;
	float grain = (hash21(floor(UV * display_size) + floor(TIME * 24.0)) - 0.5) * film_grain_strength;
	COLOR = vec4(max(result + grain, vec3(0.0)), 1.0);
}
