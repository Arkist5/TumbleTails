shader_type spatial;
render_mode unshaded, fog_disabled;

void fragment() {
	ALBEDO = COLOR.rgb * (1.0 + 0.65 * UV.y);
}
