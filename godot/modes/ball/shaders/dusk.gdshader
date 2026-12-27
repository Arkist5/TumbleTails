shader_type sky;

// The last quarter of an hour of a warm evening.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 high : source_color = vec3(0.20, 0.17, 0.44);
uniform vec3 middle : source_color = vec3(0.62, 0.35, 0.62);
uniform vec3 low : source_color = vec3(1.0, 0.58, 0.42);
uniform vec3 below : source_color = vec3(0.42, 0.28, 0.52);

void sky() {
	vec3 d = EYEDIR;
	vec3 colour = mix(low, middle, smoothstep(-0.02, 0.20, d.y));
	colour = mix(colour, high, smoothstep(0.14, 0.62, d.y));
	colour = mix(colour, below, smoothstep(0.0, -0.25, d.y));
	if (d.y > 0.01) {
		vec2 p = d.xz / (d.y + 0.16);
		vec3 c = texture(cloud_map, p * 0.10 + vec2(TIME * 0.0012, 0.0)).xyz;
		float puff = smoothstep(0.50, 0.78, c.z) * smoothstep(0.02, 0.16, d.y);
		vec3 lit = mix(vec3(0.62, 0.33, 0.55), vec3(1.0, 0.66, 0.50), smoothstep(0.35, 0.7, c.y));
		colour = mix(colour, lit, puff * 0.65 * (1.0 - smoothstep(0.35, 0.8, d.y)));
		vec2 cell = floor(p * 38.0);
		float chance = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5);
		float star = step(0.985, chance) * (1.0 - smoothstep(0.05, 0.16, length(fract(p * 38.0) - 0.5)));
		colour += star * smoothstep(0.25, 0.6, d.y) * (0.6 + 0.4 * sin(TIME * 2.0 + chance * 90.0));
	}
	COLOR = colour;
}
