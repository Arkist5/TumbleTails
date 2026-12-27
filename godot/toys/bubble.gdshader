shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// Soap: clear in the middle, bright and rainbow at the rim, with a window's shine on it.

instance uniform vec3 squash = vec3(0.0);
instance uniform float strain : hint_range(0.0, 1.0) = 0.0;
uniform bool film = false;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	float wobble = sin(TIME * 5.0 + VERTEX.y * 5.0) * 0.018 + sin(TIME * 7.3 + VERTEX.x * 6.0) * 0.014;
	wobble *= 1.0 + strain * 3.0;
	VERTEX += NORMAL * wobble * (film ? 0.0 : 1.0);
	if (film) {
		VERTEX.z += wobble * 1.5 * (1.0 - length(UV - 0.5) * 2.0);
	}
}

vec3 soap(float t) {
	return 0.55 + 0.45 * cos(6.28318 * (t + vec3(0.0, 0.33, 0.62)));
}

void fragment() {
	float facing = abs(dot(NORMAL, VIEW));
	float rim = pow(1.0 - facing, 2.2);
	float swirl = spot.y * 0.7 + sin(spot.x * 3.0 + TIME * 0.7) * 0.16 + sin(spot.z * 4.0 - TIME * 0.5) * 0.12;
	vec3 colour = mix(vec3(0.75, 0.93, 1.0), soap(swirl + rim * 0.9 + TIME * 0.06), 0.6);
	vec3 half_way = normalize(reflect(-VIEW, NORMAL));
	vec3 world = (INV_VIEW_MATRIX * vec4(half_way, 0.0)).xyz;
	float window = smoothstep(0.82, 0.9, dot(world, normalize(vec3(-0.45, 0.8, 0.45))));
	float small = smoothstep(0.955, 0.98, dot(world, normalize(vec3(0.6, -0.3, 0.6))));
	ALBEDO = colour;
	EMISSION = colour * (0.25 + rim * 0.75) + vec3(window * 1.1 + small * 0.6);
	ALPHA = clamp((film ? 0.34 : 0.1) + rim * 0.75 + window * 0.75 + small * 0.4, 0.0, 0.95);
	if (film) {
		float out_ = length(UV - 0.5) * 2.0;
		ALPHA = (ALPHA + smoothstep(0.6, 1.0, out_) * 0.4) * (1.0 - smoothstep(0.96, 1.0, out_));
	}
	if (!FRONT_FACING) {
		ALPHA *= 0.45;
	}
	ROUGHNESS = 0.05;
}
