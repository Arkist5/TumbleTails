// World-space chests, then zeros. Transform in the vertex stage of each view, not for
// every pixel of every layer of fur. A camera cut or off-centre frustum needs no reset.
const int SIGHT_SLOTS = 6;
uniform vec4 holes[SIGHT_SLOTS];
varying flat vec3 sight[SIGHT_SLOTS];

bool peeks(vec3 view, vec2 pixel) {
	if (holes[0].w == 0.0) {
		return false;
	}
	float grain = fract(52.9829189 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	float depth = -view.z;
	vec2 ray = view.xy / max(depth, 0.001);
	for (int i = 0; i < SIGHT_SLOTS; i++) {
		if (holes[i].w == 0.0) {
			break;
		}
		float behind = -sight[i].z - depth;
		if (behind > 0.5) {
			// Where this pixel's ray meets the chest plane, in metres. Keep the weave
			// continuous across solid parts and shells, fading out as the animal passes.
			vec2 gap = (ray * -sight[i].z - sight[i].xy) * vec2(1.0, 0.8);
			float open = 1.0 - smoothstep(1.1 * 1.1, 1.9 * 1.9, dot(gap, gap));
			if (0.86 * open * smoothstep(0.5, 1.1, behind) > grain) {
				return true;
			}
		}
	}
	return false;
}
