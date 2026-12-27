shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// A soft shaft of light over something worth finding.
uniform vec3 tint : source_color = vec3(1.0, 0.72, 0.18);
uniform float strength = 1.0;

void fragment() {
	float up = 1.0 - UV.y * 2.0;
	float rim = pow(abs(dot(NORMAL, VIEW)), 1.6);
	float bands = 0.75 + 0.25 * sin(UV.x * 40.0 + TIME * 1.3) * sin(UV.x * 23.0 - TIME * 0.9);
	ALBEDO = tint * rim * bands * strength * 0.42 * pow(clamp(1.0 - up, 0.0, 1.0), 1.7);
}
