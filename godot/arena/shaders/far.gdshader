shader_type spatial;
render_mode diffuse_lambert;

// Islands beyond the stage: no close-up detail, already half lost in the haze.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 rock : source_color = vec3(0.50, 0.45, 0.47);
uniform vec3 moss : source_color = vec3(0.36, 0.40, 0.21);
uniform vec3 haze : source_color = vec3(0.80, 0.70, 0.78);
varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float grain = texture(stone_map, vec2(at.x + at.z, at.y - at.z * 0.3) * 0.12).z;
	vec3 colour = rock * mix(0.6, 1.2, grain) * mix(0.8, 1.15, COLOR.b) * mix(0.35, 1.0, COLOR.r);
	colour = mix(colour, moss, smoothstep(0.35, 0.7, COLOR.g + (grain - 0.5) * 0.4));
	float away = smoothstep(16.0, 120.0, length(at.xz)) * 0.82;
	// They sink into light, not into the dark.
	away = max(away, smoothstep(2.0, -6.0, at.y) * 0.55);
	ALBEDO = colour * (1.0 - away);
	EMISSION = haze * away * 0.62;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
