shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never, cull_disabled;
instance uniform float age = 1.0;
uniform vec3 tint : source_color = vec3(1.0, 0.75, 0.35);

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float front = 0.94 * age;
	float ring = smoothstep(0.09, 0.0, abs(d - front)) + smoothstep(front - 0.35, front, d) * step(d, front) * 0.35;
	ALBEDO = tint * ring * (1.0 - smoothstep(0.75, 1.0, age)) * 1.7;
}
