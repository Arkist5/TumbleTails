shader_type spatial;

// Raspberry jelly: lit through, and it wobbles for a while after somebody ran onto it.
uniform float since = 9.0;
uniform vec3 fruit : source_color = vec3(0.93, 0.10, 0.27);

void vertex() {
	float shake = exp(-since * 2.6);
	float high = clamp(VERTEX.y / 0.35, 0.0, 1.4);
	float dip = -0.55 * exp(-since * 9.0) + 0.42 * sin(since * 21.0) * shake;
	VERTEX.y *= 1.0 + dip;
	VERTEX.xz *= 1.0 - dip * 0.22 * (1.0 - 0.4 * high);
	VERTEX.x += high * (0.02 * sin(TIME * 2.1) + 0.10 * sin(since * 17.0) * shake);
	VERTEX.z += high * 0.02 * cos(TIME * 1.7);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	vec3 paint = mix(COLOR.rgb, fruit, 0.5);
	ALBEDO = paint * mix(0.6, 1.0, UV.x);
	EMISSION = paint * (0.10 + edge * 0.35);
	ROUGHNESS = 0.08;
	SPECULAR = 0.6;
}

#include "sugar_light.gdshaderinc"
