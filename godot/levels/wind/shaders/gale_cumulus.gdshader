shader_type spatial;
render_mode unshaded, shadows_disabled;

// Piled white cloud, lit by hand: warm where the sun lands, sky blue in the folds.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 sun_way = vec3(-0.45, 0.72, 0.30);
uniform float sea = -8.0;
varying vec3 world;
varying vec3 facing;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 n = normalize(facing);
	vec3 fluff = texture(cloud_map, world.xy * 0.05 + world.z * 0.02).xyz;
	n = normalize(n + vec3(fluff.x - 0.5, fluff.y - 0.5, 0.0) * 0.9);
	float lit = dot(n, normalize(sun_way)) * 0.5 + 0.5;
	vec3 colour = mix(vec3(0.20, 0.44, 0.92), vec3(0.62, 0.86, 1.28), smoothstep(0.15, 0.55, lit));
	colour = mix(colour, vec3(2.1, 2.05, 1.95), smoothstep(0.55, 0.92, lit + (fluff.z - 0.5) * 0.25));
	float far = smoothstep(25.0, 130.0, length(world.xz));
	colour = mix(colour, vec3(0.75, 1.0, 1.35), far * 0.5 + smoothstep(sea + 3.0, sea - 0.5, world.y) * 0.5);
	float rim = 1.0 - max(dot(normalize(NORMAL), VIEW), 0.0);
	colour += vec3(0.12, 0.10, 0.06) * pow(rim, 3.0);
	ALBEDO = colour;
}
