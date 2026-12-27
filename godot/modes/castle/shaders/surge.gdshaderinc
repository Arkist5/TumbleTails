// Heights and timing match CastleFlood. Time follows the round, including
// pauses and slow motion. The pulse takes 2.3 s to travel downstream.
uniform float flood_age = -1.0;

float since_wave(float z) {
	return flood_age - max(0.0, z + 17.6) / 15.0;
}

float rise(float t) {
	return smoothstep(0.55, 2.8, t) * (1.0 - smoothstep(10.3, 13.9, t));
}

float water_lift(float z) {
	float ford = smoothstep(1.62, 3.0, abs(z - 11.5));
	return rise(since_wave(z)) * mix(0.44, 1.6, ford);
}

float spill(float t) {
	return smoothstep(2.4, 4.9, t) * (1.0 - smoothstep(9.0, 12.0, t));
}

float edge_of_wave(float z, float t, float x) {
	return 3.75 + spill(t) * (4.72 + 0.64 * sin(0.73 * z - 1.42 * t + sign(x)) + 0.23 * sin(1.73 * z + 2.2 * t));
}
