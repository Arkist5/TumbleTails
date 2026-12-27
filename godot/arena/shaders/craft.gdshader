shader_type spatial;
#include "ruins_common.gdshaderinc"

// Made things. Vertex colour g picks the stuff: 0 bronze, 0.33 iron, 0.5 lit paper, 0.66 wood, 1 rope.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D moss_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 bronze : source_color = vec3(0.86, 0.60, 0.30);
uniform vec3 patina : source_color = vec3(0.22, 0.47, 0.42);
uniform vec3 iron : source_color = vec3(0.25, 0.23, 0.26);
uniform vec3 wood : source_color = vec3(0.47, 0.29, 0.18);
uniform vec3 rope : source_color = vec3(0.70, 0.22, 0.16);
uniform vec3 flame : source_color = vec3(1.0, 0.62, 0.24);
uniform float flame_power = 3.4;
uniform bool pot = false;
uniform vec3 clay : source_color = vec3(0.62, 0.30, 0.19);
uniform vec3 glaze : source_color = vec3(0.12, 0.34, 0.38);
uniform vec3 slip : source_color = vec3(0.90, 0.78, 0.58);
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
	float open = COLOR.r;
	float stuff = COLOR.g;
	AO = open;
	AO_LIGHT_AFFECT = 0.3;
	if (pot) {
		triplanar(stone_map, at, n, 1.3, 0.2, bent, grain);
		vec3 colour = stuff > 0.8 ? slip : stuff > 0.4 ? glaze : clay;
		ALBEDO = colour * mix(0.75, 1.15, grain) * mix(0.5, 1.0, open);
		ROUGHNESS = stuff > 0.4 ? 0.32 : 0.7;
	} else if (stuff < 0.2) {
		float smudge;
		triplanar(moss_map, at, n, 0.33, 0.12, bent, smudge);
		triplanar(moss_map, at, n, 1.7, 0.16, bent, grain);
		float old = smoothstep(0.88, 0.42, open + (smudge - 0.5) * 0.5 + (grain - 0.5) * 0.35);
		ALBEDO = mix(bronze * mix(0.8, 1.12, grain), patina * mix(0.6, 1.1, grain), old * 0.85);
		METALLIC = mix(0.85, 0.1, old);
		ROUGHNESS = mix(0.34, 0.78, old) + (0.5 - grain) * 0.2;
	} else if (stuff < 0.42) {
		triplanar(stone_map, at, n, 1.6, 0.4, bent, grain);
		ALBEDO = mix(iron, vec3(0.34, 0.18, 0.11), smoothstep(0.55, 0.9, grain) * 0.6);
		METALLIC = 0.6;
		ROUGHNESS = 0.55;
	} else if (stuff < 0.6) {
		bent = n;
		float flicker = 0.9 + 0.1 * sin(TIME * 7.0 + MODEL_MATRIX[3].x * 3.0) * sin(TIME * 11.3);
		float ribs = 0.8 + 0.2 * smoothstep(0.1, 0.5, abs(fract(at.y * 14.0) - 0.5));
		ALBEDO = flame * 0.4;
		EMISSION = flame * flame_power * flicker * ribs * mix(0.5, 1.3, pow(max(NORMAL.z, 0.0), 1.5));
	} else if (stuff < 0.85) {
		// Grain runs along the longest side; squeezing two axes is close enough for planks.
		triplanar(stone_map, at * vec3(0.35, 2.4, 2.4), n, 1.0, 0.35, bent, grain);
		ALBEDO = wood * mix(0.55, 1.35, COLOR.b) * mix(0.6, 1.25, grain) * mix(0.45, 1.0, open);
		ROUGHNESS = 0.78;
	} else {
		bent = n;
		ALBEDO = rope * mix(0.7, 1.0, COLOR.b);
		ROUGHNESS = 0.9;
	}
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
}
