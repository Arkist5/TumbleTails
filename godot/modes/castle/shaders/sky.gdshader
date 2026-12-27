shader_type sky;

// A birthday morning: mint blue overhead, peach along the edge of the world, candy floss in heaps.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 high : source_color = vec3(0.24, 0.62, 0.90);
uniform vec3 middle : source_color = vec3(0.55, 0.86, 0.95);
uniform vec3 low : source_color = vec3(1.0, 0.89, 0.80);
uniform vec3 below : source_color = vec3(1.0, 0.86, 0.86);

float pile(float a, float up, float layer) {
	// Whole repeats keep the banks joined behind the birthday candles.
	float h = textureLod(cloud_map, vec2(a * (2.0 + layer) + layer * 0.37, layer * 0.21), 0.0).z * 0.55;
	h += textureLod(cloud_map, vec2(a * 7.0 + layer * 0.77, up * 0.9 + layer * 0.4), 0.0).z * 0.30;
	return h + textureLod(cloud_map, vec2(a * 16.0 + layer * 0.13, up * 2.4), 0.0).z * 0.15;
}

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	vec3 colour = mix(low, middle, smoothstep(0.0, 0.20, up));
	colour = mix(colour, high, smoothstep(0.14, 0.75, up));
	// Let the nearer candy floss drift in the valley. The reflected sky stays still.
	float a = atan(d.x, -d.z) / TAU;
	for (int i = 2; i >= 0; i--) {
		float layer = float(i);
		float h = pile(a, up, layer);
		float top = (h - 0.34) * (0.27 + layer * 0.11) + layer * 0.03;
		float body = smoothstep(0.0, 0.014, top - up);
		float lit = (1.0 - smoothstep(0.0, 0.12, top - up)) * 0.7 + h * 0.5;
		vec3 tone = mix(vec3(0.98, 0.62, 0.76), vec3(1.0, 0.93, 0.90), clamp(lit, 0.0, 1.0));
		colour = mix(colour, mix(tone, low, 0.15 + layer * 0.22), body);
	}
	COLOR = mix(below, colour, smoothstep(-0.08, 0.02, up)) * 1.75;
}
