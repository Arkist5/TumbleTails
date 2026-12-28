shader_type spatial;
render_mode specular_disabled, alpha_to_coverage;
// One shell of fur. A stack of these, each a little further out, makes the pile. How many are in use
// may be any fraction: shells slide together and the outermost is empty as it joins, so none pops in.

#include "res://animals/shaders/coat.gdshaderinc"
// Share of the shells needed where the fur is seen from straight above, not against its outline.
const float FACING = 0.5;
uniform float index = 1.0;
uniform float pile_length = 0.026;
uniform float droop = 0.35;
// How far tips are combed down the body from their roots, in metres.
uniform float comb = 0.022;
instance uniform float shells = 8.0;
instance uniform float open = 0.0;
varying float seam;
varying float layer;

void vertex() {
	rest = vec3(UV, UV2.x);
	marks = vec4(CUSTOM0.xyz, UV2.y);
	seam = CUSTOM0.w;
	far = far_for(MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
	vec3 eye = normalize(-(MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	float outline = smoothstep(0.35, 0.85, 1.0 - dot(eye, normalize(MODELVIEW_NORMAL_MATRIX * NORMAL)));
	layer = index / max(shells * mix(FACING, 1.0, outline), 2.5);
	float out_by = min(layer, 1.0);
	vec3 down = normalize(vec3(0.0, -1.0, 0.0) * mat3(MODEL_MATRIX));
	float hang = droop * out_by * mix(1.0, 2.4, wet);
	VERTEX += normalize(NORMAL + down * hang) * pile_length * UV2.y * out_by * mix(1.0, 0.55, wet);
	if (layer > 1.5 || under_hat()) {
		// Not a number: the triangle is dropped before it costs a pixel.
		VERTEX = vec3(uintBitsToFloat(NOWHERE));
	}
}

void fragment() {
	if (layer > 1.08 || marks.w < 0.05) {
		discard;
	}
	vec3 pile = texture(strands, (rest + vec3(0.0, comb * layer, 0.0)) / strand_size).rgb;
	float tall = fur_height(pile);
	tall *= mix(0.35, 1.0, smoothstep(0.001, 0.014, seam));
	tall *= mix(1.0, COLOR.a, open);
	tall = mix(tall, smoothstep(0.38, 0.62, pile.b) * 1.1, wet * 0.85);
	float snow = snow_here(dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), pile.b);
	// Packed snow fills the gaps between the strands.
	tall = mix(tall, 0.62 + 0.38 * pile.b, snow);
	tall = min(tall * smoothstep(0.05, 0.14, marks.w), 0.96);
	float edge = max(fwidth(tall), 0.02);
	ALPHA = clamp((tall - layer * 0.92) / edge + 0.5, 0.0, 1.0);
	ALPHA_SCISSOR_THRESHOLD = 0.35;
	ALPHA_ANTIALIASING_EDGE = 0.3;
	ALPHA_TEXTURE_COORDINATE = rest.xy * 512.0;
	vec3 c = coat_tint(pile.g, COLOR.r);
	c *= fur_shade(tall, pile.g);
	c = mix(soaked(c, wet), SNOW * mix(0.72, 1.0, tall), snow);
	ALBEDO = mix(c, glow.rgb, glow.a);
	ROUGHNESS = 0.95;
	AO = COLOR.g * mix(0.75, 1.0, tall);
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = glow.rgb * glow.a * 0.35;
}

#include "res://animals/shaders/plush_light.gdshaderinc"
