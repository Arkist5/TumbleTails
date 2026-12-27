// Light goes a little way into icing and sponge and comes back warm. Shared by everything edible.
uniform float sheen = 0.22;

void light() {
	float toward = dot(NORMAL, LIGHT);
	float wrapped = clamp((toward + 0.4) / 1.4, 0.0, 1.0);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float direct = max(toward, 0.0);
	vec3 warm = mix(vec3(1.0, 0.72, 0.58), vec3(1.0), smoothstep(0.0, 0.45, direct));
	float lit = mix(direct, wrapped * wrapped, 0.5);
	DIFFUSE_LIGHT += warm * (lit + edge * sheen * wrapped) * ATTENUATION * LIGHT_COLOR / PI;
	vec3 halfway = normalize(LIGHT + VIEW);
	float smooth_ = 1.0 - ROUGHNESS;
	float tight = mix(5.0, 420.0, smooth_ * smooth_);
	SPECULAR_LIGHT += pow(max(dot(NORMAL, halfway), 0.0), tight) * smooth_ * mix(0.35, 2.6, smooth_) * step(0.0, toward) * ATTENUATION * LIGHT_COLOR / PI;
}
