shader_type spatial;
render_mode specular_disabled, alpha_to_coverage;
#include "king_coat.gdshaderinc"
// One shell of his fur, `layer` of the way out.
uniform float layer = 0.5;
uniform float droop = 0.35;

void vertex() {
	rest = VERTEX;
	pile = 1.0 - UV.y;
	vec3 down = normalize(vec3(0.0, -1.0, 0.0) * mat3(MODEL_MATRIX));
	VERTEX += normalize(NORMAL + down * droop * layer) * pile_length * pile * layer;
	if (pile < 0.16) {
		// Not a number: cloth and bare skin have no shells.
		VERTEX = vec3(uintBitsToFloat(0x7fc00000u));
	}
}

void fragment() {
	vec3 hair = texture(strands, (rest + vec3(0.0, 0.04 * layer, 0.0)) / strand_size).rgb;
	float tall = fur_height(hair);
	float edge = max(fwidth(tall), 0.03);
	ALPHA = clamp((tall - layer * 0.88) / edge + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = rest.xy * 512.0;
	ALBEDO = fur_paint(COLOR.rgb, UV.x, mix(tall, layer, 0.4) + 0.1, hair.g);
	ROUGHNESS = 0.95;
	AO = UV.x * mix(0.75, 1.0, layer);
	AO_LIGHT_AFFECT = 0.3;
}

#include "res://modes/ball/shaders/velvet.gdshaderinc"
