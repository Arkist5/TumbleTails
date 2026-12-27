shader_type sky;

// Late sun, streaked cloud and five ranges of hills, each paler than the one in front.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.30, 0.38, 0.62);
uniform vec3 middle : source_color = vec3(0.86, 0.60, 0.56);
uniform vec3 horizon : source_color = vec3(1.0, 0.86, 0.64);
uniform vec3 under : source_color = vec3(0.62, 0.44, 0.42);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 sun_way = vec3(-0.5, 0.32, -0.8);

float hills(float a, float layer) {
	return sin(a * (3.0 + layer) + layer * 2.3) * 0.5 + sin(a * (7.0 + layer * 2.0) + layer * 5.1) * 0.28 + sin(a * (17.0 + layer * 3.0) + layer) * 0.11 + sin(a * 41.0 + layer * 3.0) * 0.04;
}

void sky() {
	vec3 d = EYEDIR;
	vec3 s = normalize(sun_way);
	float up = d.y;
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.24, up));
	colour = mix(colour, zenith, smoothstep(0.12, 0.75, up));
	float close = max(dot(d, s), 0.0);
	vec2 plane = d.xz / max(up + 0.12, 0.05);
	float cloud = texture(cloud_map, plane * vec2(0.035, 0.09)).z * 0.6 + texture(cloud_map, plane * vec2(0.09, 0.2) + 0.3).z * 0.4;
	cloud = smoothstep(0.48, 0.78, cloud) * smoothstep(0.02, 0.2, up);
	colour = mix(colour, mix(vec3(0.72, 0.46, 0.50), vec3(1.0, 0.80, 0.60), pow(close, 3.0)), cloud * 0.7);
	colour += sun_colour * (pow(close, 7.0) * 0.45 + pow(close, 60.0) * 0.7 + smoothstep(0.9991, 0.9995, close) * 6.0);
	float a = atan(d.x, -d.z);
	for (int i = 4; i >= 0; i--) {
		float layer = float(i);
		float ridge = -0.005 + layer * 0.021 + hills(a + layer * 1.7, layer) * (0.018 + layer * 0.007);
		vec3 tone = mix(vec3(0.42, 0.30, 0.40), horizon * 0.96, 0.25 + layer * 0.16);
		tone = mix(tone, horizon * 1.05, smoothstep(0.05, -0.05, up - ridge * 0.4) * 0.4);
		tone += sun_colour * pow(close, 10.0) * 0.35;
		colour = mix(colour, tone, smoothstep(0.0022, 0.0, up - ridge));
	}
	colour = mix(colour, mix(under, horizon, 0.45), smoothstep(0.0, -0.10, up));
	COLOR = colour;
}
