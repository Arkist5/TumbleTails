shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx;

// When the arena bell rings, its echo reaches the lanterns closest to the
// arena first, then the great bell, then the further shrines. No extra lights.
uniform float echo = 0.0;
uniform float force = 0.0;
varying float fire;
varying float far;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float distance_out = length(world.xz);
	float since = echo - (distance_out - 18.0) / 32.0;
	float pulse = smoothstep(-0.08, 0.06, since) * (1.0 - smoothstep(0.08, 0.91, since));
	float candle = 1.0 + 0.13 * sin(TIME * 2.4 + dot(world.xz, vec2(1.2, 0.35)));
	fire = UV.x * (0.84 * candle + 4.1 * pulse * force);
	far = smoothstep(21.0, 93.0, distance_out) * 0.55;
}

void fragment() {
	ALBEDO = COLOR.rgb * (1.0 - far);
	EMISSION = vec3(1.0, 0.43, 0.078) * fire * (1.0 - far) + vec3(0.31, 0.25, 0.33) * far;
	ROUGHNESS = 0.72;
	SPECULAR = 0.23;
}
