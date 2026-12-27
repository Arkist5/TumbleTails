shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;

instance uniform float age = 1.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float front = mix(0.12, 0.95, 1.0 - pow(1.0 - age, 2.2));
	float ring = smoothstep(0.13, 0.0, abs(d - front)) + smoothstep(front, front - 0.4, d) * smoothstep(front - 0.5, front, d) * 0.3;
	ALBEDO = mix(vec3(1.0, 0.85, 0.5), vec3(1.0, 0.3, 0.05), age) * ring * (1.0 - age) * 1.8;
}
