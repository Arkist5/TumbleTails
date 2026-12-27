shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

// The lower bay, islands and hills share one painted surface. The court's
// refracting water is a separate sheet.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float brink = 7.0;
uniform float level = -0.6;
uniform bool glints = true;
varying vec3 at;

void vertex() {
	float kind = UV.x;
	float phase = UV.y * TAU;
	if (kind > 0.5 && kind < 2.5) {
		// Palm tips. Each blade bends from its fixed stem.
		float wind = sin(TIME * 1.28 + VERTEX.z * 0.42) + 0.32 * sin(TIME * 2.6 + phase);
		VERTEX += vec3(0.18, 0.09, 0.04) * wind * (kind - 1.0);
	} else if (kind > 2.5 && kind < 4.5) {
		// Fishing skiffs bob with their sails and drift a little with the swell.
		VERTEX.y += 0.13 * sin(TIME * 1.58 + phase + VERTEX.x * 0.15);
		VERTEX.x += 0.87 * sin(TIME * 0.24 + phase);
	} else if (kind > 4.5 && kind < 6.5) {
		float glide = TIME * 0.35 + UV.y * 0.24;
		VERTEX.xz += vec2(4.0 * sin(glide), 1.9 * cos(glide));
		VERTEX.y += 0.52 * sin(glide * 2.0 + phase);
		VERTEX.y += (kind - 5.0) * (0.32 * sin(TIME * 5.6 + phase) + 0.10);
	}
	at = VERTEX;
	if (kind < 8.5) {
		// Cool haze at the waterline. The two far ridges already have it painted in.
		float haze = 0.043 + 0.47 * smoothstep(27.0, 87.0, length(at.xz));
		haze += 0.038 * (1.0 - smoothstep(-9.0, 0.0, at.y));
		COLOR.rgb = mix(COLOR.rgb, vec3(0.32, 0.59, 0.69), haze);
	}
}

void fragment() {
	vec3 paint = COLOR.rgb;
	if (UV.x > 9.5) {
		// The foam below the lip breaks into long, quiet ripples out in the bay.
		vec2 p = at.xz;
		vec3 water = texture(cloud_map, p * vec2(0.052, 0.134) - TIME * vec2(0.006, 0.027)).xyz;
		float ripple = water.z;
		if (glints) {
			vec3 detail = texture(cloud_map, p * vec2(0.083, 0.45) + TIME * vec2(0.013, -0.05)).xyz;
			ripple = mix(ripple, detail.z, 0.34);
			paint += vec3(0.44, 0.45, 0.38) * smoothstep(0.62, 0.78, detail.y + (ripple - 0.5) * 0.26);
		}
		float wash = abs(p.y - brink - 3.0) + (water.z - 0.5) * 6.0;
		float spray = (1.0 - smoothstep(1.0, 9.0, wash)) * (1.0 - smoothstep(23.0, 35.0, abs(p.x)));
		paint *= 0.77 + 0.46 * ripple;
		float breakers = smoothstep(0.58, 0.95, UV.y + (ripple - 0.5) * 0.58);
		paint = mix(paint, vec3(0.46, 0.82, 0.76), breakers * 0.56);
		paint = mix(paint, vec3(0.73, 0.90, 0.91), spray * (0.56 + 0.44 * smoothstep(0.39, 0.64, ripple)));
	} else if (UV.x > 6.5 && UV.x < 8.5) {
		vec2 rope = vec2(at.x * 0.55 + UV.y, -at.y * 0.065 - TIME * 0.35);
		float glint = texture(cloud_map, rope).z;
		paint = mix(paint, vec3(0.82, 0.94, 0.95), smoothstep(0.33, 0.73, glint) * 0.8);
	} else if (UV.x > 0.1 && UV.x < 0.5) {
		// Mineral bands on the overhangs and dappled sun under the canopy.
		vec2 cut = vec2(at.x * 0.74 + at.z * 0.63, at.y + at.z * 0.05);
		float fleck = texture(cloud_map, cut * vec2(0.085, 0.17)).z;
		if (UV.x < 0.3) {
			if (glints) {
				vec2 tile = vec2(at.x - at.z, at.y + 0.22 * fleck);
				vec3 rock = texture(stone_map, tile * vec2(0.12, 0.23)).xyz;
				paint *= 0.86 + 0.22 * rock.z + (rock.x - 0.5) * 0.26;
			}
			paint *= 0.71 + 0.50 * fleck;
			float moss = smoothstep(0.73, 0.92, fleck);
			paint = mix(paint, paint * vec3(0.36, 0.90, 0.62), moss * 0.7);
			// A damp skirt and a broken line of foam. Only the headlands on
			// the temple side of the brink rise out of a changing tide.
			bool high = at.z < brink;
			float contact = at.y - (high ? level : -9.0) + (fleck - 0.57) * 0.31;
			float coast = high ? 1.0 - smoothstep(49.0, 66.0, length(at.xz)) : 1.0;
			float wet = (1.0 - smoothstep(0.0, 0.85, abs(contact))) * coast;
			paint *= mix(vec3(1.0), vec3(0.53, 0.77, 0.89), wet);
			float froth = (1.0 - smoothstep(0.03, 0.20, abs(contact))) * smoothstep(0.22, 0.71, fleck);
			paint = mix(paint, vec3(0.51, 0.78, 0.77), froth * coast * 0.82);
		} else {
			paint *= 0.55 + 0.82 * fleck;
		}
	}
	ALBEDO = paint;
}
