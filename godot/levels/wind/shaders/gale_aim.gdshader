shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

// Where the cannon would sneeze: chevrons creeping outward while it is full of air, then the
// sneeze itself as streaks racing over the floor.
uniform float full = 1.0;
uniform float blast = 0.0;

void fragment() {
	float side = abs(UV.x - 0.5) * 2.0;
	float away = UV.y;
	float step_at = fract(away * 4.0 + side * 0.5 - TIME * 0.9);
	float mark = (step_at > 0.5 && step_at < 0.8 && side < 0.8) ? 1.0 : 0.0;
	float rim = (side > 0.92) ? 1.0 : 0.0;
	float fade = smoothstep(0.03, 0.12, away) * (1.0 - smoothstep(0.7, 1.0, away));
	float lane = floor(UV.x * 17.0);
	float own = fract(sin(lane * 12.99) * 4375.5);
	float across = abs(fract(UV.x * 17.0) - 0.5) * 2.0;
	float head = (1.0 - blast) * (1.7 + own * 0.8);
	float streak = smoothstep(head - 0.55, head, away) * step(away, head) * (1.0 - smoothstep(0.3, 0.9, across));
	float calm = (mark * 0.92 + rim * 0.9) * fade * (1.0 - smoothstep(0.5, 0.74, away)) * full;
	float burst = max(streak, 0.28) * smoothstep(0.0, 0.35, blast) * (1.0 - smoothstep(0.8, 1.0, away));
	ALPHA = clamp(calm * (1.0 - blast) + burst, 0.0, 0.92);
	ALBEDO = mix(vec3(1.25, 0.50, 0.02), vec3(3.2), smoothstep(0.0, 0.3, blast));
}
