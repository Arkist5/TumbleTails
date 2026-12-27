shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

// What the wind does to the floor: streaks racing over it, and the calm pocket behind anything
// solid. The pockets are the very numbers that push the animals.
uniform vec2 way = vec2(1.0, 0.0);
uniform float gale = 0.0;
uniform float tell = 0.0;
uniform float flow = 0.0;
uniform vec4 lees[24];
uniform vec2 levels[24];
uniform int count = 0;
varying vec3 world;

float rand(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 side = vec2(-way.y, way.x);
	float u = dot(world.xz, way);
	float v = dot(world.xz, side);
	float still = 0.0;
	for (int i = 0; i < count; i++) {
		vec2 gap = world.xz - lees[i].xy;
		float down = dot(gap, way);
		if (world.y < levels[i].x - 0.45 || world.y > levels[i].y + 0.1 || down < 0.0 || down > lees[i].w) {
			continue;
		}
		float across = abs(dot(gap, side));
		// Drawn a touch narrower toward the end, the way a wake closes.
		float half_wide = lees[i].z * mix(1.0, 0.72, smoothstep(lees[i].w * 0.4, lees[i].w, down));
		still = max(still, smoothstep(half_wide + 0.3, half_wide - 0.1, across) * smoothstep(lees[i].w, lees[i].w * 0.72, down));
	}
	float bend = v + sin(u * 0.55 + flow * 0.12) * 0.16;
	float streak = 0.0;
	for (int k = 0; k < 2; k++) {
		float lane_wide = k == 0 ? 0.62 : 1.13;
		float lane = floor(bend / lane_wide);
		float own = rand(lane + float(k) * 57.0);
		float across = abs(fract(bend / lane_wide) - 0.5) * lane_wide;
		float at = fract((u - flow * (0.8 + own * 0.5)) / (7.5 + own * 5.0) + own * 7.0);
		float shape = smoothstep(0.35, 0.92, at) * smoothstep(1.0, 0.97, at);
		streak = max(streak, shape * smoothstep(0.075 * shape + 0.014, 0.01, across) * step(0.28, own));
	}
	float open = 1.0 - still;
	// Big arrows on the floor while it gathers, pointing where it is about to go.
	float mid = abs(fract(v / 3.4 + 0.5) - 0.5) * 3.4;
	float beat = fract((u + mid * 0.85) / 2.7 - TIME * 1.1);
	float arrow = (mid < 0.78 && beat > 0.5 && beat < 0.74) ? tell * (1.0 - clamp(gale * 3.0, 0.0, 1.0)) : 0.0;
	float wind = clamp(gale, 0.0, 1.4);
	float rim = smoothstep(0.12, 0.35, still) * smoothstep(0.72, 0.42, still);
	float shown = max(tell, clamp(gale * 1.6, 0.0, 1.0));
	float pulse = 0.75 + 0.25 * sin(TIME * 7.0) * step(gale, 0.01);
	vec3 calm = vec3(0.02, 0.42, 0.62);
	float white = streak * open * (wind * 0.9 + tell * 0.25) + arrow * open * 0.62;
	float tint = still * 0.46 * shown;
	float line = rim * 0.85 * shown * pulse;
	ALPHA = clamp(max(max(white, line), tint), 0.0, 0.9);
	ALBEDO = mix(calm, vec3(2.6), clamp((white + line) / max(ALPHA, 0.001), 0.0, 1.0));
}
