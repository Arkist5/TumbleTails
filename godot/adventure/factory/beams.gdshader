shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;

instance uniform float grow = 0.0;

void vertex() {
	if (COLOR.g > 0.70) {
		float phase = dot(VERTEX, vec3(0.88, 0.51, 1.72));
		VERTEX.xy += vec2(0.12 * sin(0.79 * grow + phase), 0.32 * cos(0.49 * grow - phase));
	}
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ALPHA = 0.198 * sin(PI * UV.x) * sin(PI * UV.y);
}
