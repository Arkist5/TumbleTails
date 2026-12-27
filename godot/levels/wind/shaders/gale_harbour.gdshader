shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

// Painted distance light. Everything out here is at least 35 m from the ring.
// Shade the vertices once and keep the port out of both shadow maps.
uniform vec3 sun_way = vec3(-0.5, 0.8, 0.34);
varying vec3 paint;

void vertex() {
	// Free edges of the flying fish's canvas fins and the little signal flags.
	if (UV.x > 0.01) {
		VERTEX.z += UV.x * sin(TIME * 2.55 + VERTEX.x * 0.59);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	float sun = clamp(dot(n, normalize(sun_way)) * 0.9 + 0.10, 0.0, 1.0);
	vec3 sky = vec3(0.45, 0.55, 0.72) * (0.96 + 0.26 * n.y);
	float bounce = max(0.0, dot(n, vec3(0.32, 0.43, -0.84)));
	vec3 colour = COLOR.rgb * (sky + vec3(1.14, 1.04, 0.90) * sun + bounce * 0.13);
	if (UV.x < -0.5) {
		// A warm reflection goes round the lantern behind the railing.
		float glint = 0.5 + 0.5 * sin(TIME * 0.94 + n.x * 4.6);
		colour = vec3(1.05, 0.54, 0.19) + glint * vec3(0.84, 0.91, 0.3);
	}
	float radius = length(world.xz);
	float haze = 0.055 + 0.58 * smoothstep(37.0, 145.0, radius);
	float mist = 0.39 + 0.46 * smoothstep(50.0, 130.0, radius);
	haze = mix(mist, haze, smoothstep(-9.0, -0.5, world.y));
	paint = mix(colour, vec3(0.66, 0.86, 1.15), haze);
}

void fragment() {
	ALBEDO = paint;
}
