shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "ruins_common.gdshaderinc"

uniform vec3 root : source_color = vec3(0.16, 0.26, 0.14);
uniform vec3 tip : source_color = vec3(0.60, 0.62, 0.24);
uniform vec4 feet[8];
varying float high;
varying float own;

void vertex() {
	vec3 base = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float bend = UV.x * UV.x;
	own = fract(INSTANCE_CUSTOM.x + UV.y * 3.7);
	vec3 push = wind_at(base, TIME) * 0.075;
	push.y = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 away = base - feet[i].xyz;
		float near = 1.0 - smoothstep(0.15, 0.75, length(away * vec3(1.0, 0.6, 1.0)));
		push += (normalize(vec3(away.x, 0.0, away.z) + 0.001) * 0.2 - vec3(0.0, 0.11, 0.0)) * near * feet[i].w;
	}
	world += push * bend;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.8));
	high = UV.x;
}

void fragment() {
	vec3 colour = mix(root, tip, high * high * mix(0.6, 1.0, own));
	ALBEDO = colour * COLOR.r;
	ROUGHNESS = 0.85;
	SPECULAR = 0.2;
	BACKLIGHT = colour * 0.4;
	NORMAL = normalize(mat3(VIEW_MATRIX) * vec3(0.0, 1.0, 0.0) + NORMAL * 0.4);
}
