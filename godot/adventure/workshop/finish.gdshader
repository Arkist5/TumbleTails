shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"

#include "res://adventure/workshop/lacquer.gdshaderinc"

void vertex() {
	local = VERTEX;
}

void fragment() {
	if (cut && !IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	coat(VERTEX, COLOR.rgb, ALBEDO, ROUGHNESS, SPECULAR, METALLIC, EMISSION);
}
