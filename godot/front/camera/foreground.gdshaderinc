// Matches Foreground. Both bits means an intact scene. The two single-player
// views each have one bit. Shared Adventure uses neither bit so a gantry can
// clear two sight lines. Physics, menu, replays and shadows stay intact.
global uniform vec4 first_plush;
global uniform vec4 second_plush;

float plush_opening(vec3 here, vec4 plush, vec3 up) {
	float ahead = here.z - plush.z;
	if (plush.w <= 0.0 || ahead < 0.12) {
		return 0.0;
	}
	// Radius at the animal, in metres. At an arm's length, more of the
	// foreground can fade to keep a post from filling the whole screen.
	float depth = max(0.01, -here.z);
	vec2 radial = (here.xy * (-plush.z / depth) - plush.xy) * vec2(0.90, 0.74);
	// The opening must never cut the paving under, or just in front of, our
	// feet. The fourth channel is how far the chest is from its footing.
	float above = dot(here - plush.xyz, up) + plush.w;
	float aperture = (1.0 - smoothstep(1.50, 4.8, dot(radial, radial))) * smoothstep(0.12, 0.50, ahead);
	aperture *= smoothstep(0.0, 0.26, above);
	// Inside the lip of a roof, individual back faces can take up half a
	// pane. Clear their whole silhouette, then ease into the smaller opening
	// above. Keep the ground intact when the camera dips over a ledge.
	// Keep the broad, soft rim on a high gantry. At chest height a
	// wall three and a half metres away must still hide the other lane.
	float headroom = min(mix(3.44, 3.9, smoothstep(1.4, 2.1, above)), -plush.z * 0.42);
	float near_roof = (1.0 - smoothstep(headroom * 0.59, headroom, depth)) * smoothstep(0.0, 0.26, above);
	return max(aperture, near_roof);
}

float plush_aperture(vec3 here, uint layers, vec3 up) {
	uint seat = layers & 49152u;
	if (seat == 49152u) {
		return 0.0;
	}
	if (seat == 0u) {
		return max(plush_opening(here, first_plush, up), plush_opening(here, second_plush, up));
	}
	return plush_opening(here, seat == 16384u ? first_plush : second_plush, up);
}

bool in_the_way(vec3 here, vec2 pixel, uint layers, vec3 up) {
	float aperture = plush_aperture(here, layers, up);
	if (aperture <= 0.0) {
		return false;
	}
	// Identical grain for every layer of a thick wall. Keep a little of its
	// texture on the rim so it still reads as solid to the players.
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return grain < aperture;
}
