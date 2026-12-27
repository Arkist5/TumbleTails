shader_type sky;

// Early morning: clear blue, soft high cloud and blue ranges far off.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.20, 0.47, 0.82);
uniform vec3 middle : source_color = vec3(0.52, 0.78, 0.95);
uniform vec3 horizon : source_color = vec3(0.96, 0.95, 0.84);
uniform vec3 ridge_tone : source_color = vec3(0.38, 0.58, 0.70);
uniform vec3 sun_way = vec3(-0.62, 0.55, -0.42);

float hills(float a, float layer) {
	return sin(a * (3.0 + layer) + layer * 2.3) * 0.5 + sin(a * (7.0 + layer * 2.0) + layer * 5.1) * 0.28 + sin(a * (17.0 + layer * 3.0) + layer) * 0.12;
}

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	float close = max(dot(d, normalize(sun_way)), 0.0);
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.18, up));
	colour = mix(colour, zenith, smoothstep(0.1, 0.8, up));
	vec2 plane = d.xz / max(up + 0.12, 0.05);
	float cloud = texture(cloud_map, plane * 0.05).z * 0.6 + texture(cloud_map, plane * 0.13 + 0.3).z * 0.4;
	colour = mix(colour, vec3(1.0, 0.98, 0.95), smoothstep(0.5, 0.75, cloud) * smoothstep(0.02, 0.2, up) * 0.85);
	colour += vec3(1.0, 0.9, 0.7) * (pow(close, 8.0) * 0.25 + pow(close, 90.0) * 0.8 + smoothstep(0.9988, 0.9993, close) * 6.0);
	float a = atan(d.x, -d.z);
	for (int i = 3; i >= 0; i--) {
		float layer = float(i);
		float ridge = layer * 0.022 - 0.01 + hills(a + layer * 1.7, layer) * (0.014 + layer * 0.006);
		colour = mix(colour, mix(ridge_tone, horizon, 0.2 + layer * 0.17), smoothstep(0.0022, 0.0, up - ridge));
	}
	colour = mix(colour, vec3(0.50, 0.72, 0.72), smoothstep(0.0, -0.12, up));
	COLOR = colour;
}
