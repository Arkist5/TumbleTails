shader_type spatial;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Painted wood, plaster and metal: vertex colour is the finished colour with its shade baked in.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float shine = 0.0;
varying vec3 at;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 bent;
	float grain;
	vec3 n = normalize(facing);
	triplanar(stone_map, at, n, 0.9, 0.22, bent, grain);
	ALBEDO = COLOR.rgb * mix(0.82, 1.1, grain);
	ROUGHNESS = mix(0.72, 0.36, shine);
	METALLIC = shine * 0.55;
	SPECULAR = 0.35;
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
}
