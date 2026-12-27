shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "ruins_common.gdshaderinc"

// Vertex colour: r how open to the sky, g moss, b a tone for each stone. UV.x: worn edge.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 cool : source_color = vec3(0.39, 0.38, 0.40);
uniform vec3 warm : source_color = vec3(0.51, 0.44, 0.39);
uniform vec3 dirt : source_color = vec3(0.20, 0.16, 0.19);
uniform vec3 edge : source_color = vec3(0.76, 0.69, 0.60);
uniform vec3 moss_dark : source_color = vec3(0.17, 0.27, 0.17);
uniform vec3 moss_light : source_color = vec3(0.44, 0.50, 0.20);
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.10);
uniform float scale = 0.42;
uniform bool plain = false;
instance uniform float warn = 0.0;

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
	vec3 bent;
	float grain;
	triplanar(stone_map, at, n, scale, 0.55, bent, grain);
	float open = COLOR.r;
	float stain = texture(stone_map, at.xz * 0.045 + at.y * 0.03).z;
	vec3 tone = mix(cool, warm, clamp(COLOR.b * 0.75 + stain * 0.4 - 0.1, 0.0, 1.0));
	tone *= 0.80 + 0.36 * fract(COLOR.b * 7.31);
	vec3 colour = tone * mix(0.62, 1.22, grain);
	colour = mix(dirt, colour, smoothstep(0.10, 0.78, open + (grain - 0.5) * 0.25));
	float worn = smoothstep(0.35, 0.9, UV.x + (grain - 0.5) * 0.7) * smoothstep(0.3, 0.8, open);
	colour = mix(colour, edge * mix(0.8, 1.1, grain), worn * 0.42);

	float moss = 0.0;
	if (plain) {
		moss = smoothstep(0.32, 0.62, COLOR.g + (0.5 - grain) * 0.4);
		colour = mix(colour, mix(moss_dark, moss_light, stain) * mix(0.55, 1.0, open), moss);
	} else if (COLOR.g > 0.06) {
		vec3 moss_bent;
		float tuft;
		triplanar(moss_map, at, n, 0.62, 0.9, moss_bent, tuft);
		moss = smoothstep(0.32, 0.62, COLOR.g + (tuft - 0.5) * 0.42 - (grain - 0.5) * 0.38);
		vec3 green = mix(moss_dark, moss_light, smoothstep(0.15, 0.95, tuft) * mix(0.45, 1.0, stain));
		colour = mix(colour, green * mix(0.55, 1.0, open), moss);
		bent = normalize(mix(bent, moss_bent, moss));
	}

	// Stone standing in the mist is dark with damp.
	colour *= mix(0.62, 1.0, smoothstep(-6.0, -1.0, at.y));

	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
	ALBEDO = colour;
	ROUGHNESS = mix(0.86, 0.97, moss);
	SPECULAR = 0.32;
	AO = mix(0.35, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
	float pulse = 0.65 + 0.35 * sin(TIME * 13.0 + at.x * 2.0);
	float seam = smoothstep(0.62, 0.18, open) + smoothstep(0.30, 0.10, grain) * 0.5;
	EMISSION = ember * warn * pulse * seam * (1.0 - moss) * 7.0;
}
