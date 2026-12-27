shader_type spatial;
render_mode specular_disabled;
#include "king_coat.gdshaderinc"

void vertex() {
	rest = VERTEX;
	pile = 1.0 - UV.y;
}

void fragment() {
	vec3 hair = texture(strands, rest / strand_size).rgb;
	// Cloth has a nap, not a coat.
	float tall = mix(0.72 + 0.28 * hair.r, fur_height(hair) * 0.7, smoothstep(0.15, 0.4, pile));
	ALBEDO = fur_paint(COLOR.rgb, UV.x, tall, hair.g);
	ROUGHNESS = 0.95;
	AO = UV.x;
	AO_LIGHT_AFFECT = 0.25;
}

#include "res://modes/ball/shaders/velvet.gdshaderinc"
