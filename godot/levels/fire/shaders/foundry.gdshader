shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;

// Distant machinery uses the same material numbers and occlusion bake as the
// foreground. A pair of broad painted reflections replaces the dynamic lights.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float lava = -1.5;
varying vec3 world;
varying vec3 coast;
varying vec3 enamel;
varying vec3 lit;
varying float pump;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	float open = COLOR.r;
	float stuff = COLOR.g;
	float tone = COLOR.b;
	vec3 base;
	float metal = 0.0;
	float seam = 0.0;
	pump = 0.0;
	if (stuff < 0.1) {
		base = mix(vec3(0.016, 0.026, 0.058), vec3(0.052, 0.052, 0.099), tone);
	} else if (stuff < 0.3) {
		base = vec3(0.041, 0.055, 0.104);
		metal = 0.34;
	} else if (stuff < 0.5) {
		base = vec3(0.48, 0.124, 0.049);
		metal = 0.78;
	} else if (stuff < 0.7) {
		base = vec3(0.83, 0.365, 0.066);
		metal = 1.0;
	} else if (stuff < 0.8) {
		base = vec3(0.020, 0.016, 0.035);
		metal = 0.12;
	} else {
		base = vec3(0.18, 0.035, 0.018);
		seam = 0.5 + tone;
		pump = float(stuff < 0.95);
	}
	float sky = max(0.0, dot(n, normalize(vec3(-0.55, 1.0, 0.42))));
	float rim = pow(1.0 - max(0.0, dot(n, v)), 2.5);
	vec3 reflection = reflect(-v, n);
	float glint = pow(max(0.0, dot(reflection, normalize(vec3(-0.4, 0.54, -0.87)))), 12.0);
	glint += 0.35 * smoothstep(0.2, 0.85, reflection.y);
	vec3 light = vec3(0.38, 0.47, 0.88) * (0.28 + sky * 1.18);
	light += vec3(0.56, 0.24, 0.14) * (0.45 - 0.43 * n.y);
	vec3 colour = (base * light * (0.78 + tone * 0.45) + metal * mix(base, vec3(0.72, 0.63, 0.52), 0.42) * glint) * (open * 0.76 + 0.24);
	colour += vec3(0.027, 0.038, 0.07) * rim * open;
	coast = vec3(0.26, 0.044, 0.016) * (0.81 - 0.63 * n.y) * open;
	enamel = colour;
	lit = mix(vec3(1.0, 0.107, 0.015), vec3(1.0, 0.52, 0.105), tone * tone) * seam;
}

void fragment() {
	vec2 uv = vec2(world.x * 0.17 + world.z * 0.13, world.y * 0.16 + world.z * 0.045);
	float across = dot(vec2(abs(world.x), world.z), vec2(0.524, -0.852));
	vec2 stream = vec2(across * 0.19, world.y * 0.036 + TIME * 0.23);
	vec3 grain = texture(cloud_map, mix(uv, stream, pump)).rgb - 0.5;
	float pulse = 0.93 + 0.07 * sin(TIME * 2.1 + dot(world.xz, vec2(0.7, 0.4)));
	float edge = max(0.0, 1.0 - abs(world.y - lava) / 4.2);
	float hot = smoothstep(0.5, 1.0, edge) * (0.62 + grain.r * 2.4);
	vec3 inner = enamel * (1.0 + 2.6 * grain.r) + coast * pulse * (hot + edge * edge);
	vec3 glow = lit * pulse;
	// Stretched out bands of darker glass move down the bright core.
	float streak = sin(across * 12.2 + 4.2 * grain.x);
	float crust = smoothstep(-0.06, 0.16, grain.g + 0.04 * streak);
	glow = mix(glow, mix(glow * vec3(1.2, 1.51, 1.44), vec3(0.39, 0.035, 0.005), crust), pump);
	float haze = smoothstep(17.0, 40.0, length(world.xz));
	float high = smoothstep(8.0, 33.0, world.y);
	vec3 air = mix(vec3(0.026, 0.028, 0.069), vec3(0.086, 0.145, 0.30), high);
	ALBEDO = mix(inner + glow, air, haze * 0.46 + high * 0.44);
}
