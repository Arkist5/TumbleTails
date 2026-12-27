shader_type spatial;
render_mode cull_disabled, unshaded, shadows_disabled;

// Each bird flies its own wide ring round the hill, beating then gliding. INSTANCE_CUSTOM: phase, reach, height, pace.
void vertex() {
	float a = INSTANCE_CUSTOM.x * TAU + TIME * 0.09 * (0.7 + INSTANCE_CUSTOM.w * 0.5);
	float reach = 26.0 + INSTANCE_CUSTOM.y * 26.0;
	vec3 middle = vec3(cos(a) * reach * 1.2, -0.5 + INSTANCE_CUSTOM.z * 7.0 + sin(a * 3.0) * 1.2, -44.0 + sin(a) * reach * 0.55);
	vec3 ahead = normalize(vec3(-sin(a) * 1.2, 0.0, cos(a) * 0.7));
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), ahead));
	float t = TIME + INSTANCE_CUSTOM.x * 30.0;
	float beating = smoothstep(-0.2, 0.5, sin(t * 0.8));
	vec3 v = VERTEX;
	v.y += UV.x * mix(0.16, sin(t * 11.0 - UV.x) * 0.42, beating);
	VERTEX = middle + (side * v.x + vec3(0.0, 1.0, 0.0) * (v.y - v.x * 0.35) + ahead * v.z) * 1.0;
}

void fragment() {
	ALBEDO = vec3(0.20, 0.13, 0.17);
}
