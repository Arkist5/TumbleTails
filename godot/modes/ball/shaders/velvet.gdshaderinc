// Light wraps round felt and catches its edge. Shared by everything sewn in the park.
uniform float sheen = 0.35;

void light() {
	float toward = dot(NORMAL, LIGHT);
	float wrapped = clamp((toward + 0.35) / 1.35, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float lit = mix(max(toward, 0.0), wrapped * wrapped, 0.6);
	DIFFUSE_LIGHT += (lit + edge * sheen * wrapped) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	float tight = mix(6.0, 90.0, 1.0 - ROUGHNESS);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, halfway), 0.0), tight) * (1.0 - ROUGHNESS) * 0.9 * ATTENUATION * LIGHT_COLOR / PI;
}
