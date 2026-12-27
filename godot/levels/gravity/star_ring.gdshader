shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

// Flat light on the floor. 0: a stomp's wave. 1: the pull star's warning and whirl.
uniform int kind = 0;
uniform vec3 tint : source_color = vec3(1.0, 0.35, 0.4);
uniform float share = 0.0;
uniform float power = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x) / TAU;
	float light = 0.0;
	if (kind == 0) {
		float front = mix(0.12, 0.96, 1.0 - pow(1.0 - share, 2.2));
		light = smoothstep(0.16, 0.0, front - r) * smoothstep(0.03, 0.0, r - front) * (0.7 + 0.3 * sin(a * TAU * 16.0));
		light *= 1.0 - share;
	} else {
		float rim = smoothstep(0.035, 0.0, abs(r - 0.93));
		float closing = smoothstep(0.03, 0.0, abs(r - mix(0.93, 0.12, share)));
		float whirl = pow(0.5 + 0.5 * sin((a * 5.0 + r * 1.9 + TIME * 0.9) * TAU), 5.0) * smoothstep(0.98, 0.25, r) * smoothstep(0.02, 0.25, r);
		float marks = step(0.5, fract(a * 24.0 + TIME * 0.35));
		light = rim * (0.35 + 0.65 * marks) + closing * 0.9 + whirl * 0.42 + smoothstep(0.95, 0.0, r) * 0.10;
	}
	ALBEDO = tint * light * power;
	ALPHA = clamp(light, 0.0, 1.0);
}
