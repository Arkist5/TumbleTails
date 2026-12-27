shader_type spatial;
render_mode diffuse_lambert_wrap, specular_disabled;
// A cartoon cloud: every lump keeps its round edge, but the light runs over them as one soft heap.
// Its belly takes the colour of whoever stands on it.

instance uniform vec4 tint : source_color = vec4(0.5, 0.7, 1.0, 1.0);
instance uniform float seed = 0.0;

varying vec3 spot;

void vertex() {
	spot = VERTEX;
	float breath = sin(TIME * 1.7 + seed + VERTEX.x * 3.1 + VERTEX.z * 2.3) + 0.6 * sin(TIME * 2.3 + seed * 2.0 + VERTEX.y * 5.0);
	VERTEX += NORMAL * breath * 0.014;
	NORMAL = normalize(mix(NORMAL, normalize(VERTEX * vec3(0.5, 1.6, 0.8)), 0.45));
}

void fragment() {
	float up = smoothstep(-0.34, 0.16, spot.y);
	vec3 belly = mix(tint.rgb, vec3(0.62, 0.74, 0.95), 0.35);
	vec3 c = mix(belly, vec3(0.98, 0.98, 1.0), up);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	EMISSION = c * (0.1 + 0.16 * rim);
}
