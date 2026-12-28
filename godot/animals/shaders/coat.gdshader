shader_type spatial;
render_mode specular_disabled;
// The sewn cloth under the fur. Also stands in for the fur when that is switched off.

#include "res://animals/shaders/coat.gdshaderinc"
instance uniform float bare = 0.0;
varying float seam;

void vertex() {
	rest = vec3(UV, UV2.x);
	marks = vec4(CUSTOM0.xyz, UV2.y);
	seam = CUSTOM0.w;
	far = far_for(MODELVIEW_MATRIX, PROJECTION_MATRIX, VIEWPORT_SIZE);
	// The fur's mesh is coarser than this one, so tuck the cloth in where fur covers it.
	VERTEX -= NORMAL * mix(0.003, 0.012, far) * UV2.y * (1.0 - bare);
	if (under_hat()) {
		VERTEX = vec3(uintBitsToFloat(NOWHERE));
	}
}

void fragment() {
	vec3 pile = texture(strands, rest / strand_size).rgb;
	vec3 c = coat_tint(pile.g, COLOR.r);
	float groove = smoothstep(0.0, 0.011, seam);
	float tall = fur_height(pile);
	c *= mix(vec3(mix(0.88, 0.94, pile.r)), fur_shade(tall, pile.g), smoothstep(0.05, 0.3, marks.w)) * mix(0.6, 1.0, groove);
	c = mix(soaked(c, wet), SNOW * mix(0.72, 1.0, tall), snow_here(dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz), pile.b));
	ALBEDO = mix(c, glow.rgb, glow.a);
	ROUGHNESS = 0.95;
	AO = COLOR.g * mix(1.0, mix(0.75, 1.0, tall), marks.w);
	AO_LIGHT_AFFECT = 0.4;
	EMISSION = glow.rgb * glow.a * 0.35;
}

#include "res://animals/shaders/plush_light.gdshaderinc"
