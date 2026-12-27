shader_type spatial;
render_mode specular_disabled, alpha_to_coverage;
#include "res://modes/boss/shaders/peek.gdshaderinc"

// One shell of his plush. A handful of these, each a little further out, make the pile.
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform float layer = 0.5;
uniform float pile_length = 0.10;
uniform float droop = 0.4;
instance uniform vec4 glow : source_color = vec4(1.0, 0.2, 0.1, 0.0);
instance uniform float flash = 0.0;
varying vec3 at;

void vertex() {
	for (int i = 0; i < SIGHT_SLOTS; i++) {
		if (holes[i].w == 0.0) {
			break;
		}
		sight[i] = (VIEW_MATRIX * holes[i]).xyz;
	}
	at = VERTEX;
	vec3 down = normalize(vec3(0.0, -1.0, 0.0) * mat3(MODEL_MATRIX));
	VERTEX += normalize(NORMAL + down * droop * layer) * pile_length * layer;
}

void fragment() {
	vec3 pile = texture(strands, (at + vec3(0.0, 0.05 * layer, 0.0)) / 0.34).rgb;
	float tall = mix(pile.r, 0.18 + 0.8 * pile.b, 0.55);
	if (!IN_SHADOW_PASS && peeks(VERTEX, FRAGCOORD.xy)) {
		discard;
	}
	float edge = max(fwidth(tall), 0.03);
	ALPHA = clamp((tall - layer * 0.88) / edge + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	vec3 colour = COLOR.rgb * mix(0.42, 1.0, UV.y);
	ALBEDO = colour * mix(vec3(0.62, 0.50, 0.58), vec3(1.12), smoothstep(0.05, 0.95, layer)) * mix(0.92, 1.08, pile.g);
	ROUGHNESS = 0.95;
	RIM = 0.55 * layer;
	RIM_TINT = 0.7;
	AO = mix(0.5, 1.0, UV.y);
	AO_LIGHT_AFFECT = 0.25;
	EMISSION = vec3(1.0, 0.92, 0.8) * flash * 0.35;
}
