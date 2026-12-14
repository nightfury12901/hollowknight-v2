shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float effect_strength : hint_range(0.0, 1.0) = 0.16;
uniform float cell_size : hint_range(2.0, 12.0) = 5.0;
uniform float contrast : hint_range(0.5, 1.8) = 1.08;

void fragment() {
    vec4 source = texture(screen_texture, SCREEN_UV);
    vec2 pixel = SCREEN_UV / SCREEN_PIXEL_SIZE;
    vec2 cell = floor(pixel / cell_size);
    vec2 local_uv = fract(pixel / cell_size);
    float lum = dot(source.rgb, vec3(0.2126, 0.7152, 0.0722));
    float hatch_a = step(0.68, fract((local_uv.x + local_uv.y) * 3.0));
    float hatch_b = step(0.78, fract((local_uv.x - local_uv.y) * 3.0));
    float pattern = mix(hatch_a, hatch_b, step(0.52, lum));
    float threshold = (pattern - 0.5) * 0.10;
    float shaped = clamp((lum - 0.5) * contrast + 0.5 + threshold, 0.0, 1.0);
    vec3 tinted = source.rgb * mix(0.92, 1.05, shaped);
    COLOR = vec4(mix(source.rgb, tinted, effect_strength), source.a);
}
