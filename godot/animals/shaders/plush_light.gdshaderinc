// Light wraps round the pile and catches its edge, the way velvet does.
uniform float soak = 0.16;

void light() {
	float facing = dot(NORMAL, LIGHT);
	float wrapped = clamp((facing + 0.4) / 1.4, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float through = pow(clamp(dot(-LIGHT, VIEW), 0.0, 1.0), 3.0);
	float lit = mix(max(facing, 0.0), wrapped * wrapped, 0.75);
	// A little sun soaks through the stuffing, so the shaded side stays warm instead of going grey.
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += soak * (1.0 - lit) * ALBEDO * vec3(1.0, 0.86, 0.74) * LIGHT_COLOR / PI;
	}
	DIFFUSE_LIGHT += (lit + edge * sheen * (wrapped + through)) * ATTENUATION * LIGHT_COLOR / PI;
	if (wet > 0.0) {
		// Damp fleece catches light on the tips. Reserve the stronger, slick
		// highlight for a coating of chocolate in the castle.
		float half_way = clamp(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0, 1.0);
		float gloss = pow(half_way, 80.0) * 0.19 + pow(half_way, 16.0) * 0.056 + edge * 0.085;
		gloss *= 1.0 + 1.85 * smoothstep(0.02, 0.5, dipped);
		SPECULAR_LIGHT += gloss * wet * ATTENUATION * LIGHT_COLOR / PI;
	}
}
