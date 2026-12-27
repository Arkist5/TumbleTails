shader_type spatial;
#include "res://front/camera/foreground.gdshaderinc"

// Painted worktops. UV.x is the baked ambient term. UV.y marks enamel,
// gingham, maple, plain canvas, brass, flour prints and little hot lamps.
uniform sampler2D noise_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler3D weave : filter_linear_mipmap, repeat_enable;
varying vec3 pattern;

void vertex() {
	pattern = VERTEX;
}

// One warp thread and one weft thread. Resolve the squares independently
// at low viewing angles so the cloth doesn't shimmer on the far table.
vec2 squares(vec2 uv) {
	vec2 change = max(fwidth(uv), vec2(.003));
	vec2 signed_edge = abs(fract(uv) - 0.5) - 0.25;
	return mix(smoothstep(-0.55 * change, 0.55 * change, signed_edge), vec2(0.5),
			smoothstep(vec2(0.22), vec2(0.67), change));
}

void fragment() {
	// The worktops and bridges rise at most 70 cm. When a fighter
	// steps down a slope, only the arches or railings could hide them.
	if (pattern.y > 0.78 && !IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 a = pattern;
	float kind = 1.0 - UV.y;
	float ao = clamp(UV.x, .24, 1.0);
	vec3 colour = COLOR.rgb;
	float linen = 1.0 - smoothstep(.02, .08, abs(kind - .15));
	float wood = 1.0 - smoothstep(.02, .08, abs(kind - .3));
	float polished = 1.0 - smoothstep(.02, .08, abs(kind - .6));
	float lamp = step(.84, kind);
	vec2 mat = a.xz + vec2(0.32 * a.y);
	float pores = texture(weave, a * 2.44).r - 0.5;
	float fuzz = texture(noise_map, mat * 0.68).r - 0.5;
	vec2 cloth = squares((mat + 0.013 * fuzz) / 1.52);
	float dyed = mix(.13, .95, dot(cloth,vec2(.5)));
	colour = mix(colour, mix(vec3(1.0,.975,.855), colour, dyed), linen);
	float threads = (linen + (1.0 - smoothstep(.03,.07,abs(kind-.46))));
	colour *= 1.0 + pores * (.06 + .21*threads) + threads * fuzz * .08;

	// The grain follows the long edge of a board, flowing around each knot.
	vec2 grain = abs(a.x) > 6.31 ? mat.yx : mat.xy;
	grain.y += sin(grain.x * 0.97 + grain.y * 4.4) * .016 + fuzz * .009;
	float waves = texture(noise_map, grain * vec2(.09,1.45)).g;
	float lines = texture(noise_map, grain * vec2(.22,4.21) + .12 * waves).r;
	colour *= 1.0 + wood * ((waves - .5) * .19 + (lines - .5) * .085);
	float shadow = 1.0 - smoothstep(.25, 1.0, ao);
	ALBEDO = colour * mix(vec3(1.0),vec3(.62,.46,.45),shadow);
	ROUGHNESS = clamp(.55 + pores * .07 + .17 * threads - polished * .28,.174,.91);
	METALLIC = polished * .34;
	SPECULAR = .34 + polished * .14;
	AO = ao;
	AO_LIGHT_AFFECT = .26;
	EMISSION = colour * lamp * 2.04;
}
