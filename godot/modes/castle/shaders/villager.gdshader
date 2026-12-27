shader_type spatial;

// Little hamsters who came to watch, all in one draw. INSTANCE_CUSTOM: when it hops, how keen, whose side.
uniform float cheer_blue = 0.0;
uniform float cheer_red = 0.0;

void vertex() {
	float phase = INSTANCE_CUSTOM.x * TAU;
	float cheer = INSTANCE_CUSTOM.z < 0.5 ? cheer_blue : cheer_red;
	float hop = abs(sin(TIME * mix(2.2, 9.0, cheer) + phase));
	float up = hop * (0.03 + cheer * (0.35 + 0.3 * INSTANCE_CUSTOM.y));
	VERTEX.y *= 1.0 - 0.12 * (1.0 - hop) * (0.3 + cheer);
	VERTEX.x += VERTEX.y * sin(TIME * mix(1.2, 4.4, cheer) + phase * 1.7) * (0.07 + 0.12 * cheer);
	VERTEX.y += up;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	ALBEDO = COLOR.rgb * mix(vec3(0.55, 0.40, 0.50), vec3(1.0), UV.x);
	ROUGHNESS = 0.9;
	AO = UV.x;
}

#include "sugar_light.gdshaderinc"
