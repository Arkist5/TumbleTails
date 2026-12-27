shader_type spatial;
render_mode unshaded, shadows_disabled;

// A paint pass on the vertices of the far observatory, planet and crescent.
// UV.x: paint, brass, lamp, cloud bands, moon, moving brass, twinkling star.
// UV.y: a negative phase on stars, 0.5 on the rings, 1 or more on the stargazer.
varying vec3 paint;

vec2 spin(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

void vertex() {
	float finish = UV.x;
	vec3 p = VERTEX;
	vec3 n = NORMAL;
	if (UV.y > 0.9) {
		// A rocking cradle, a flick at the ear tips and a slow blink.
		if (UV.y > 1.8) {
			float blink = 1.0 - smoothstep(0.002, 0.024, abs(fract(TIME * 0.158) - 0.5));
			p.y = mix(p.y, 0.87, 0.93 * blink);
		} else if (UV.y > 1.01) {
			float flick = (UV.y - 1.0) * sin(TIME * 2.08 + p.x * 0.46);
			p.xy += p.y > 1.0 ? vec2(flick, 0.0) : vec2(0.0, flick);
		}
		float sway = 0.087 * sin(TIME * 0.64);
		p.xy = spin(p.xy, sway);
		n.xy = spin(n.xy, sway);
		p.y += 0.58 * sin(TIME * 0.52);
	}
	float orbit = TIME * 0.135 + 1.15;
	if (finish > 3.5 && finish < 5.5) {
		// The moon runs in the gap between the enamel and brass rings. The
		// clock on the other side of the sky has its own slower cradle.
		float turn = finish > 4.5 ? TIME * 0.105 : orbit;
		p.xz = spin(p.xz, turn);
		n.xz = spin(n.xz, turn);
	}
	VERTEX = p;
	vec3 world = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 normal = normalize(mat3(MODEL_MATRIX) * n);
	vec3 eye = normalize(INV_VIEW_MATRIX[3].xyz - world);
	vec3 key = normalize(vec3(-0.62, 0.86, 0.34) + eye * 0.54);
	float eclipse = 0.0;
	bool ring = UV.y > 0.3 && UV.y < 0.7;
	if (ring || (finish > 2.5 && finish < 4.5)) {
		// Both worlds see the same sun. Project the small moon's disc along
		// that ray and the planet's broader shadow across the rings and moon.
		vec3 sun = normalize(vec3(-0.72, 0.31, 0.61));
		if (!ring) {
			key = normalize(mat3(MODEL_MATRIX) * sun);
		}
		if (!ring && finish < 3.5) {
			vec3 to_moon = vec3(cos(orbit), 0.0, sin(orbit)) * 15.2 - p;
			float along = dot(to_moon, sun);
			float offset = length(to_moon - along * sun);
			eclipse = (1.0 - smoothstep(0.94, 2.32, offset)) * step(0.0, along);
		} else {
			float along = dot(-p, sun);
			eclipse = (1.0 - smoothstep(9.6, 10.9, length(p + along * sun))) * step(0.0, along);
		}
	}
	float lit = clamp(dot(normal, key) * 0.86 + 0.14, 0.0, 1.0);
	float edge = 1.0 - clamp(dot(normal, eye), 0.0, 1.0);
	vec3 bounce = vec3(0.26, 0.25, 0.48) * (0.96 + normal.y * 0.16);
	vec3 shade = bounce + vec3(0.97, 0.87, 0.77) * lit;
	paint = COLOR.rgb * shade;
	paint += vec3(0.12, 0.17, 0.30) * edge * edge * edge;
	if ((finish > 0.5 && finish < 1.5) || (finish > 4.5 && finish < 5.5)) {
		float glint = max(dot(normal, normalize(key + eye)), 0.0);
		paint += vec3(0.46, 0.35, 0.22) * pow(glint, 14.0);
	} else if (finish > 1.5 && finish < 2.5) {
		paint = COLOR.rgb * 1.08;
	} else if (finish > 5.5) {
		float pulse = sin(TIME * (1.0 - UV.y * 1.9) + UV.y * TAU);
		paint = COLOR.rgb * (0.87 + 0.48 * pulse);
	}
	paint *= mix(1.0, 0.38, eclipse);
}

void fragment() {
	ALBEDO = paint;
}
