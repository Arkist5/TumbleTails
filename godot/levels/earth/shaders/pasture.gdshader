shader_type spatial;
render_mode unshaded, shadows_disabled;

// Vertex colour carries the material and baked contact shadows. UV.x marks
// leaves (0.2), terraces (.35), hills (.57), the nodding head (1), eyes (2)
// and sleepy stitched lids (3).
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float awake = 0.0;
varying vec3 world;
varying vec3 paint;
varying float air;

void vertex() {
	vec3 normal = NORMAL;
	if (UV.x > 0.8) {
		float phase = MODEL_MATRIX[3].x * 0.79;
		float blink = smoothstep(0.02, 0.17, abs(sin(TIME * 0.82 + phase)));
		float open = blink * awake;
		if (UV.x > 2.5) {
			VERTEX.z -= open * 0.26;
			VERTEX.y = mix(VERTEX.y, 1.619, open);
		} else if (UV.x > 1.5) {
			VERTEX.y = 1.619 + (VERTEX.y - 1.619) * open;
			VERTEX.z -= (1.0 - open) * 0.17;
		}
		float t = sin(TIME * 1.48 + phase);
		float angle = mix(0.39 + t * 0.043, -0.05 + t * 0.061, awake);
		mat2 nod = mat2(vec2(cos(angle), sin(angle)), vec2(-sin(angle), cos(angle)));
		vec2 neck = vec2(1.35, 0.65);
		VERTEX.yz = neck + nod * (VERTEX.yz - neck);
		normal.yz = nod * normal.yz;
	} else if (UV.x > 0.1 && UV.x < 0.27) {
		VERTEX.x += sin(TIME * 1.6 + dot(VERTEX.xz, vec2(0.32, 0.13))) * 0.089;
	}
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * normal);
	float sky = 0.5 + 0.5 * n.y;
	float sun = max(dot(n, normalize(vec3(-0.78, 0.74, 0.10))), 0.0);
	vec3 fill = mix(vec3(0.33, 0.30, 0.36), vec3(0.52, 0.76, 1.04), sky);
	paint = COLOR.rgb * (fill + sun * vec3(1.36, 1.10, 0.77));
	air = 0.018 + 0.076 * smoothstep(20.0, 45.0, length(world.xz));
	air += 0.49 * smoothstep(42.0, 143.0, length(world.xz));
	air = max(air, 0.57 * smoothstep(-4.5, -20.5, world.y));
}

void fragment() {
	vec3 grain = texture(cloud_map, vec2(world.x + world.y * 0.48, world.z - world.y) * 0.099).rgb - 0.5;
	vec3 colour = paint * (1.0 + grain.r * 1.43);
	if (UV.x > 0.27 && UV.x < 0.44) {
		float band = sin(world.y * 2.87 + grain.z * 9.6 - world.x * 0.32);
		colour *= mix(vec3(0.58, 0.65, 0.77), vec3(1.19, 1.05, 0.83), 0.51 + 0.47 * band);
	}
	ALBEDO = mix(colour, vec3(0.47, 0.679, 0.872), air);
}
