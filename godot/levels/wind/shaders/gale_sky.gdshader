shader_type sky;

// Mid-morning: deep clean blue, banks of cumulus piled along the horizon, thin streaks up high.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.07, 0.30, 0.78);
uniform vec3 middle : source_color = vec3(0.24, 0.58, 0.96);
uniform vec3 horizon : source_color = vec3(0.74, 0.91, 1.0);
uniform vec3 sun_way = vec3(-0.45, 0.72, 0.30);

float pile(float a, float up, float layer) {
	float h = 0.0;
	// Whole repeats around the compass keep the cloud banks joined at the south seam.
	h += textureLod(cloud_map, vec2(a * (2.0 + layer) + layer * 0.37, layer * 0.21), 0.0).z * 0.55;
	h += textureLod(cloud_map, vec2(a * 7.0 + layer * 0.77, up * 0.9 + layer * 0.4), 0.0).z * 0.30;
	h += textureLod(cloud_map, vec2(a * 16.0 + layer * 0.13, up * 2.4), 0.0).z * 0.15;
	return h;
}

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	colour = mix(colour, zenith, smoothstep(0.14, 0.7, up));
	vec2 plane = d.xz / max(up + 0.15, 0.05);
	// Let the wind lines and the lower banks move. Keep the distant sky
	// steady so the reflection map is generated only once, even in split.
	float streak = texture(cloud_map, plane * vec2(0.03, 0.12)).z * texture(cloud_map, plane * vec2(0.11, 0.21)).z;
	colour = mix(colour, vec3(1.0), smoothstep(0.22, 0.5, streak) * 0.45 * smoothstep(0.05, 0.3, up));
	float a = atan(d.x, -d.z) * 0.159154943;
	for (int i = 2; i >= 0; i--) {
		float layer = float(i);
		float h = pile(a, up, layer);
		float top = (h - 0.32) * (0.34 + layer * 0.12) + layer * 0.035;
		float body = smoothstep(0.0, 0.012, top - up);
		float lit = smoothstep(0.11, 0.0, top - up) * 0.7 + h * 0.5;
		vec3 tone = mix(vec3(0.56, 0.75, 0.96), vec3(1.0, 0.995, 0.97), clamp(lit, 0.0, 1.0));
		tone = mix(tone, horizon, 0.12 + layer * 0.24);
		colour = mix(colour, tone, body);
	}
	float close = max(dot(d, normalize(sun_way)), 0.0);
	colour += vec3(1.0, 0.95, 0.8) * (pow(close, 40.0) * 0.4 + smoothstep(0.9988, 0.9993, close) * 5.0);
	colour = mix(colour, vec3(0.80, 0.91, 1.0), smoothstep(0.02, -0.06, up));
	COLOR = colour * 1.25;
}
