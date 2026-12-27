shader_type spatial;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Everything baked, iced and glazed. Vertex colour is the paint, UV.x how open to the sky, UV.y the stuff:
// 0 icing, 0.3 crumb, 0.6 glossy, 0.9 lit.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float lamp_power = 2.4;
// Pale floors take on the colour of whoever lives there.
uniform vec3 glaze : source_color = vec3(1.0);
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
	vec3 n = normalize(facing);
	float open = UV.x;
	// The exporter turns V over.
	float stuff = 1.0 - UV.y;
	float crumb = smoothstep(0.14, 0.2, stuff) * (1.0 - smoothstep(0.4, 0.46, stuff));
	// Seen from far off sponge is just a colour.
	crumb *= 1.0 - 0.85 * smoothstep(16.0, 42.0, length(VERTEX));
	float glossy = smoothstep(0.4, 0.46, stuff);
	vec3 bent;
	float grain;
	triplanar(stone_map, at, n, mix(0.35, 1.5, crumb), mix(0.10, 0.62, crumb), bent, grain);
	// Slow waves a palette knife leaves behind.
	vec3 knife;
	float swirl;
	triplanar(cloud_map, at + 3.1, n, 0.22, 0.13, knife, swirl);
	vec3 paint = COLOR.rgb;
	paint *= mix(vec3(1.0), glaze, smoothstep(0.7, 0.95, n.y) * smoothstep(0.55, 0.8, min(paint.r, min(paint.g, paint.b))));
	float holes = smoothstep(0.46, 0.28, grain) * crumb;
	paint *= mix(1.0, mix(0.86, 1.12, grain), crumb) * (1.0 - holes * 0.28);
	paint *= mix(mix(0.95, 1.05, swirl), 1.0, glossy);
	vec3 deep = mix(vec3(0.46, 0.30, 0.42), vec3(1.0), smoothstep(0.1, 0.92, open));
	ALBEDO = paint * deep;
	ROUGHNESS = mix(mix(0.52, 0.95, crumb), 0.16, glossy);
	SPECULAR = mix(0.35, 0.5, glossy);
	AO = open;
	AO_LIGHT_AFFECT = 0.3;
	if (stuff > 0.8) {
		EMISSION = paint * lamp_power;
	}
	vec3 bumpy = mix(normalize(knife), bent, crumb);
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * mix(bumpy, n, glossy));
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#include "sugar_light.gdshaderinc"
