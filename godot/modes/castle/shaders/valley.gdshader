shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// A single piece of scenery. The ordinary sweets keep their material code
// in V. On the rides, the UVs are offsets from the axle in 20-metre units.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float phase = 0.0;
uniform float finale = 0.0;
uniform bool relief = true;
varying vec3 at;
varying float haze;

vec2 turn_by(vec2 local, float angle) {
	float s = sin(angle);
	float c = cos(angle);
	return vec2(c * local.x - s * local.y, s * local.x + c * local.y) - local;
}

void vertex() {
	float kind = UV.x;
	if (kind > 1.5 && kind < 2.5) {
		// Four flour-mill sails.
		VERTEX.xy += turn_by(vec2(kind - 2.0, 0.5 - UV.y) * 20.0, phase * TAU * 4.0);
	} else if (kind > 3.5 && kind < 6.5) {
		// The wheel turns. The offset of each whole cup is that of its
		// hanging point, so its base stays level all the way around.
		float centre = kind < 5.0 ? 4.0 : 6.0;
		VERTEX.zy += turn_by(vec2(kind - centre, 0.5 - UV.y) * 20.0, -phase * TAU);
	} else if (kind > 7.5 && kind < 9.5) {
		float swell = sin(VERTEX.z * 0.8 - TIME + VERTEX.x * 0.24) * 0.038;
		VERTEX.y += (swell + 0.44 * finale) * smoothstep(17.4, 30.0, VERTEX.z);
	} else if (kind > 9.5 && kind < 11.5) {
		VERTEX.x += (kind - 10.5) * 0.95 * finale;
	} else if (kind > 13.5 && kind < 14.5) {
		// Drifting candy floss.
		float drift = TIME * 0.085 + UV.y * TAU;
		VERTEX += vec3(2.0 * sin(drift), 0.48 * cos(drift * 3.0), 1.6 * cos(drift));
	} else if (kind > 19.5) {
		// Follow the rising pool only at the bottom of the cake falls.
		VERTEX.y += (1.0 - UV.y) * 0.44 * finale + 0.052 * sin(TIME * 2.9 + VERTEX.x * 3.4);
	} else if (kind > 17.5) {
		float tip = 1.0 - UV.y;
		float sway = TIME * 3.2 + VERTEX.x;
		VERTEX.x += tip * tip * (0.09 + 0.14 * sin(sway));
		VERTEX.y += tip * (0.078 * sin(1.85 * sway) + 0.28 * finale);
	}
	at = VERTEX;
	float far = distance(at, CAMERA_POSITION_WORLD);
	haze = 0.028 + 0.63 * smoothstep(32.0, 106.0, far);
	haze += 0.11 * (1.0 - smoothstep(-4.0, 2.0, at.y)) * smoothstep(25.0, 76.0, far);
	// Match the mist on the court's own spill, even from high above.
	if ((kind > 7.5 && kind < 9.5) || kind > 19.5) {
		haze *= mix(0.32, 1.0, smoothstep(17.0, 23.0, at.z));
	}
}

vec3 chocolate(float u, float run, bool down) {
	// Thick ganache. The broad folds barely stir in the pool. On each
	// terrace the same folds stretch into a faster, silkier curtain.
	float travel = run * (down ? 0.048 : 0.031) - phase * (down ? 9.0 : 2.0);
	vec2 p = vec2(u * (down ? 1.11 : 0.80), travel);
	vec3 fold = texture(cloud_map, p).xyz;
	vec2 crease = vec2(travel * 2.0, u * 1.67) + (fold.yx - 0.5) * 0.35;
	vec3 ripple = texture(cloud_map, crease).xyz;
	float body = 0.68 * fold.z + 0.32 * ripple.z;
	vec3 cocoa = mix(vec3(0.068, 0.017, 0.009), vec3(0.24, 0.080, 0.036), smoothstep(0.26, 0.80, body));
	// Broad highlights with a little reflected gold at the lip.
	float slope = down ? fold.x + ripple.y * 0.37 : fold.y + ripple.x * 0.37;
	float gloss = smoothstep(0.694, 0.85, slope) * smoothstep(0.30, 0.63, body);
	float glint = smoothstep(0.760, 0.83, slope);
	cocoa += vec3(0.52, 0.32, 0.23) * gloss + vec3(0.78, 0.62, 0.47) * glint * (0.62 + 0.24 * finale);
	if (!down) {
		float wave = abs(run - 0.28 + (fold.z - 0.5) * 0.38);
		float froth = (1.0 - smoothstep(0.03, 0.53, wave)) * smoothstep(0.22, 0.86, ripple.z);
		cocoa = mix(cocoa, vec3(0.69, 0.32, 0.14), froth * 0.74);
		float edge = abs(u - 0.5) + (fold.z - 0.5) * 0.034;
		cocoa = mix(cocoa, vec3(1.32, 0.86, 0.66), smoothstep(0.428, 0.48, edge));
	} else {
		cocoa *= 1.0 - 0.42 * smoothstep(0.32, 0.50, abs(u - 0.5));
	}
	return cocoa;
}

void fragment() {
	vec3 paint = COLOR.rgb * 2.0;
	if (UV.x < 1.5) {
		float stuff = 1.0 - UV.y;
		if (stuff > 0.8) {
			// The little ovens glow brighter as the river rises.
			float shimmer = 0.96 + 0.04 * sin(TIME * 3.2 + at.x);
			paint *= vec3(1.0, 0.91, 0.84) * shimmer * (2.45 + 3.2 * finale);
		} else if (relief && stuff < 0.5) {
			vec2 tile = vec2(at.x + at.z, at.y + (at.x - at.z) * 0.30);
			if (stuff > 0.15) {
				vec3 sponge = texture(stone_map, tile * 0.56).xyz;
				paint *= 0.79 + 0.39 * sponge.z + (sponge.x - 0.5) * 0.22;
			} else {
				paint *= 0.89 + 0.24 * texture(cloud_map, tile * 0.16).z;
			}
		}
	} else if (UV.x > 7.5 && UV.x < 11.5) {
		bool down = UV.x > 9.5;
		paint = chocolate(UV.x - (down ? 10.0 : 8.0), UV.y, down);
	} else if (UV.x > 11.5 && UV.x < 12.5) {
		float pour = texture(cloud_map, vec2(at.x * 1.5, -at.y * 0.15 - phase * 23.0)).z;
		paint = mix(vec3(0.77, 0.57, 0.46), vec3(1.32, 1.15, 0.95), pour);
	} else if (UV.x > 17.5 && UV.x < 18.5) {
		float core = smoothstep(0.13, 0.84, abs(dot(NORMAL, VIEW))) * smoothstep(0.16, 0.7, UV.y);
		paint = mix(vec3(3.3, 1.22, 0.12), vec3(8.0, 6.18, 2.62), core);
	} else if (UV.x > 15.5 && UV.x < 16.5) {
		float cloud = texture(cloud_map, at.xz * 0.092).z;
		paint = mix(vec3(1.06, 0.66, 0.76), vec3(2.26, 1.77, 1.49), cloud);
	}
	vec3 mist = mix(vec3(0.85, 0.64, 0.72), vec3(0.88, 0.55, 0.50), 0.65 * finale);
	ALBEDO = mix(paint, mist, haze);
}
