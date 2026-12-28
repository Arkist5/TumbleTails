shader_type sky;

// The far end of the arcade: dark, a few signs and round ceiling lamps.
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 neon(float h) {
	return 0.5 + 0.5 * cos(TAU * (vec3(h) + vec3(0.92, 0.62, 0.30)));
}

void sky() {
	vec3 d = EYEDIR;
	float turn = atan(d.x, -d.z) / TAU;
	float up = d.y;
	vec3 c = mix(vec3(0.050, 0.020, 0.090), vec3(0.018, 0.010, 0.050), smoothstep(-0.1, 0.8, up));
	// Signs a long way off, out of focus.
	float k = floor(turn * 110.0);
	float x = fract(turn * 110.0) - 0.5;
	float h = hash(vec2(k, 5.0));
	float at = 0.06 + 0.09 * h;
	c += neon(h) * smoothstep(0.42, 0.18, abs(x)) * smoothstep(0.020, 0.012, abs(up - at)) * 0.5 * step(0.3, h);
	// Ceiling lamps, soft discs.
	if (up > 0.1) {
		vec2 g = d.xz / up * 0.9;
		vec2 cell = floor(g);
		float h = hash(cell + 4.0);
		float disc = smoothstep(0.26, 0.17, length(fract(g) - 0.5)) * smoothstep(7.0, 1.5, length(g));
		c += neon(h * 0.6 + 0.55) * disc * 0.28 * step(0.35, h);
	}
	COLOR = c;
}
