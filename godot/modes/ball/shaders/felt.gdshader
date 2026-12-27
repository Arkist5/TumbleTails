shader_type spatial;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Everything stuffed and sewn. Vertex colour is the paint, UV.x how open to the sky, UV.y the stuff.
uniform sampler2D fuzz_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lamp_power = 5.0;
uniform float weave = 1.35;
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
	float open = UV.x;
	// The exporter turns V over.
	float stuff = 1.0 - UV.y;
	triplanar(fuzz_map, at, n, weave, 0.22, bent, grain);
	float soft = 1.0 - smoothstep(0.4, 0.5, stuff);
	vec3 paint = COLOR.rgb;
	ALBEDO = paint * mix(1.0, mix(0.78, 1.14, grain), soft) * mix(vec3(0.42, 0.34, 0.50), vec3(1.0), smoothstep(0.15, 0.95, open));
	ROUGHNESS = mix(0.28, 0.95, soft);
	AO = open;
	AO_LIGHT_AFFECT = 0.25;
	if (stuff > 0.8) {
		EMISSION = paint * lamp_power;
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * mix(n, bent, soft));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#include "velvet.gdshaderinc"
