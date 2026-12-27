shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"

uniform bool metal = false;

// The hand-painted posts and boards in the glb use sRGB vertex colours.
void vertex() {
	if (!OUTPUT_IS_SRGB) {
		COLOR.rgb = mix(pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)), COLOR.rgb / 12.92, lessThanEqual(COLOR.rgb, vec3(0.04045)));
	}
}

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	ALBEDO = COLOR.rgb;
	ROUGHNESS = metal ? 0.45 : 0.85;
	METALLIC = metal ? 0.55 : 0.0;
}
