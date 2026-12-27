shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never, cull_disabled;

// Where a blow is going to land. The colour fills it from the middle; when it is full, it lands.
// kind: 0 a disc, 1 a lane with arrows running along +y, 2 an arc sweeping round.
instance uniform float fill = 0.0;
instance uniform float kind = 0.0;
instance uniform float seen = 0.0;
instance uniform vec2 size = vec2(1.0, 1.0);
instance uniform vec4 arc = vec4(0.0, 1.0, 0.3, 1.0);
uniform vec3 dull : source_color = vec3(1.0, 0.16, 0.30);
uniform vec3 hot : source_color = vec3(1.0, 0.02, 0.16);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float inside = 0.0;
	float rim = 0.0;
	float full = 0.0;
	if (kind < 0.5) {
		float d = length(p);
		inside = smoothstep(1.0, 0.97, d);
		rim = smoothstep(0.10, 0.05, abs(d - 0.92));
		full = smoothstep(0.02, -0.02, d - fill * 0.92);
	} else if (kind < 1.5) {
		vec2 far = vec2(1.0 - abs(p.x), 1.0 - abs(p.y)) * size;
		float edge = min(far.x, far.y);
		inside = smoothstep(0.0, 0.05, edge);
		rim = smoothstep(0.16, 0.10, edge);
		float along = (1.0 - UV.y);
		full = smoothstep(0.02, -0.02, along - fill);
		float arrow = fract(along * size.y * 0.55 + abs(p.x) * 0.45 - TIME * 1.6);
		full = max(full * 0.7, step(0.62, arrow) * 0.55);
	} else {
		float d = length(p);
		float turn = atan(p.x, p.y);
		float at = (turn - arc.x) / (arc.y - arc.x);
		inside = smoothstep(1.0, 0.985, d) * smoothstep(arc.z - 0.015, arc.z, d) * step(0.0, at) * step(at, 1.0);
		rim = max(smoothstep(0.05, 0.02, abs(d - 0.96)), smoothstep(0.05, 0.02, abs(d - arc.z - 0.03)));
		full = smoothstep(0.01, -0.01, at - fill);
		full = max(full * 0.7, step(0.6, fract(at * 7.0 - TIME * 1.4)) * 0.5);
	}
	float beat = 0.85 + 0.15 * sin(TIME * mix(9.0, 30.0, fill));
	ALBEDO = mix(dull, hot, max(fill, full * 0.5)) * mix(1.25, 1.9, fill) * beat;
	ALBEDO = mix(ALBEDO, vec3(1.0, 0.93, 0.86) * 1.2, clamp(rim, 0.0, 1.0) * 0.8);
	ALPHA = inside * clamp(0.20 + rim * 0.75 + full * 0.42, 0.0, 0.92) * seen;
}
