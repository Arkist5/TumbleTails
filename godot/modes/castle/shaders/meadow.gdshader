shader_type spatial;

// The field: mint icing spread with a knife, biscuit crumbs where everybody walks, sprinkles that fell.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
const vec3 CANDY[6] = {vec3(1.0, 0.42, 0.56), vec3(1.0, 0.80, 0.24), vec3(0.36, 0.64, 1.0), vec3(1.0, 1.0, 0.97), vec3(1.0, 0.55, 0.2), vec3(0.70, 0.48, 0.95)};
varying vec3 at;

// A rod lying about in some of the squares of a grid: how much of it is here, and which one.
vec2 sprinkle(vec2 p, float size, float share, out vec2 slope) {
	vec2 cell = floor(p / size);
	vec2 r = fract(sin(vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)))) * 43758.5453);
	float turn = r.x * 6.283;
	vec2 q = (fract(p / size) - 0.5 - (r - 0.5) * 0.35) * size;
	q = mat2(vec2(cos(turn), -sin(turn)), vec2(sin(turn), cos(turn))) * q;
	float along = max(abs(q.x) - 0.055, 0.0);
	float far = length(vec2(along, q.y));
	float wide = fwidth(p.x) + 0.002;
	float here = (1.0 - smoothstep(0.024 - wide * 0.5, 0.024 + wide, far)) * step(fract(r.x * 17.0 + r.y * 31.0), share);
	slope = vec2(q.y * 22.0, 0.0) * here;
	return vec2(here, floor(fract(r.y * 13.7) * 6.0));
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 paint = COLOR.rgb;
	// Crumbs are browner than icing.
	float path = smoothstep(-0.02, 0.10, paint.r - paint.g);
	vec3 slow = texture(cloud_map, at.xz * 0.055).xyz;
	vec2 bend = (slow.xy - 0.5) * 2.4;
	vec3 knife = texture(cloud_map, vec2(at.x * 0.10, at.z * 0.33) + bend * 0.16).xyz;
	vec3 fine = texture(stone_map, at.xz * 0.8).xyz;
	vec2 tip;
	vec2 rod = sprinkle(at.xz + bend * 0.1, 0.62, mix(0.34, 0.12, path), tip);
	vec3 icing = paint * mix(0.86, 1.13, knife.z) * mix(0.93, 1.06, slow.z);
	vec3 crumbs = paint * mix(0.72, 1.22, fine.z);
	vec3 colour = mix(icing, crumbs, path);
	colour = mix(colour, pow(CANDY[int(rod.y)], vec3(2.2)), rod.x);
	colour = pow(colour, vec3(1.35)) * 0.94;
	ALBEDO = colour * mix(vec3(0.50, 0.36, 0.48), vec3(1.0), smoothstep(0.1, 0.95, UV.x));
	ROUGHNESS = mix(mix(0.55, 0.95, path), 0.3, rod.x);
	SPECULAR = 0.35;
	vec2 slope = mix((knife.xy - 0.5) * 0.42, (fine.xy - 0.5) * 0.8, path) * (1.0 - rod.x) + tip * 0.6;
	NORMAL = normalize(mat3(VIEW_MATRIX) * normalize(vec3(slope.x, 1.0, slope.y)));
	AO = UV.x;
	AO_LIGHT_AFFECT = 0.3;
}

#include "sugar_light.gdshaderinc"
