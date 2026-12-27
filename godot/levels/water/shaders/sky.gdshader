shader_type sky;

// Late afternoon over a lagoon: warm at the horizon, clean blue above, tall soft clouds.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 zenith : source_color = vec3(0.20, 0.50, 0.74);
uniform vec3 middle : source_color = vec3(0.55, 0.80, 0.84);
uniform vec3 horizon : source_color = vec3(1.0, 0.89, 0.70);
uniform vec3 under : source_color = vec3(0.45, 0.76, 0.78);
uniform vec3 sun_colour : source_color = vec3(1.0, 0.86, 0.62);
uniform vec3 sun_way = vec3(-0.7, 0.7, -0.3);

void sky() {
	vec3 d = EYEDIR;
	float up = d.y;
	float close = max(dot(d, normalize(sun_way)), 0.0);
	vec3 colour = mix(horizon, middle, smoothstep(0.0, 0.22, up));
	colour = mix(colour, zenith, smoothstep(0.15, 0.8, up));
	vec2 plane = d.xz / max(up + 0.15, 0.05);
	float cloud = texture(cloud_map, plane * 0.06).z * 0.6 + texture(cloud_map, plane * 0.15 + 0.3).z * 0.4;
	cloud = smoothstep(0.46, 0.7, cloud) * smoothstep(0.02, 0.16, up);
	colour = mix(colour, mix(vec3(0.86, 0.80, 0.82), vec3(1.0, 0.95, 0.84), cloud), cloud * 0.8);
	colour += sun_colour * (pow(close, 8.0) * 0.3 + pow(close, 90.0) * 0.8 + smoothstep(0.9991, 0.9995, close) * 6.0);
	COLOR = mix(colour, under, smoothstep(0.0, -0.08, up));
}
