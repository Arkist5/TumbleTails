shader_type canvas_item;
// Blurs and tints whatever is behind a paused screen.
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.075, 0.2, 0.34, 0.5);

void fragment() {
	vec3 sum = vec3(0.0);
	float level = 2.6 * amount;
	vec2 texel = SCREEN_PIXEL_SIZE * 5.0 * amount;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			sum += textureLod(screen, SCREEN_UV + vec2(float(x), float(y)) * texel, level).rgb;
		}
	}
	COLOR = vec4(mix(sum / 9.0, tint.rgb, tint.a * amount), 1.0);
}
