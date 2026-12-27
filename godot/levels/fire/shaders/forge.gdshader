shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// Everything solid in the forge. Vertex colour: r how open to the sky, g which stuff, b a tone.
// Stuff: 0 basalt, 0.2 iron, 0.4 copper, 0.6 brass, 0.8 wood and leather, 1 glowing hot. UV.x: worn edge.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 stone_cool : source_color = vec3(0.135, 0.150, 0.200);
uniform vec3 stone_warm : source_color = vec3(0.215, 0.185, 0.205);
uniform vec3 stone_edge : source_color = vec3(0.42, 0.45, 0.56);
uniform vec3 iron : source_color = vec3(0.20, 0.215, 0.27);
uniform vec3 copper : source_color = vec3(0.86, 0.42, 0.25);
uniform vec3 brass : source_color = vec3(0.92, 0.66, 0.26);
uniform vec3 wood : source_color = vec3(0.50, 0.25, 0.17);
uniform vec3 hot : source_color = vec3(1.0, 0.36, 0.07);
uniform vec3 lava_light : source_color = vec3(1.0, 0.33, 0.06);
uniform float lava = -1.5;
instance uniform float warn = 0.0;
instance uniform float heat = 1.0;

varying vec3 at;
varying vec3 facing;
varying vec3 world;
varying vec3 world_way;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_way = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 bent;
	float grain;
	float open = COLOR.r;
	float stuff = COLOR.g;
	float tone = COLOR.b;
	float worn = UV.x;
	vec3 colour;
	vec3 glow = vec3(0.0);
	METALLIC = 0.0;
	SPECULAR = 0.35;
	if (stuff < 0.1) {
		triplanar(stone_map, at, n, 0.42, 0.5, bent, grain);
		colour = mix(stone_cool, stone_warm, tone) * (0.72 + 0.5 * fract(tone * 7.31)) * mix(0.6, 1.2, grain);
		float rub = smoothstep(0.35, 0.9, worn + (grain - 0.5) * 0.7) * smoothstep(0.3, 0.8, open);
		colour = mix(colour, stone_edge * mix(0.7, 1.0, grain), rub * 0.45);
		ROUGHNESS = 0.86;
	} else if (stuff < 0.3) {
		triplanar(stone_map, at, n, 1.1, 0.22, bent, grain);
		colour = iron * mix(0.7, 1.3, tone) * mix(0.75, 1.15, grain);
		colour = mix(colour, vec3(0.62, 0.68, 0.82), worn * 0.4);
		METALLIC = 0.25;
		ROUGHNESS = 0.62;
	} else if (stuff < 0.7) {
		triplanar(stone_map, at, n, 1.4, 0.16, bent, grain);
		vec3 metal = stuff < 0.5 ? copper : brass;
		colour = metal * mix(0.65, 1.1, grain) * mix(0.75, 1.15, tone);
		// Soot settles in the corners, and copper goes a little green there.
		colour = mix(colour, stuff < 0.5 ? vec3(0.12, 0.22, 0.24) : vec3(0.16, 0.1, 0.08), smoothstep(0.75, 0.3, open) * 0.7);
		METALLIC = 0.45;
		ROUGHNESS = 0.42;
	} else if (stuff < 0.9) {
		triplanar(stone_map, at * vec3(2.2, 0.35, 2.2), n, 1.0, 0.3, bent, grain);
		colour = wood * mix(0.6, 1.4, tone) * mix(0.65, 1.2, grain);
		ROUGHNESS = 0.75;
	} else {
		triplanar(stone_map, at, n, 1.2, 0.2, bent, grain);
		float beat = 0.88 + 0.12 * sin(TIME * 2.3 + world.x * 1.3) * sin(TIME * 3.7 + world.z);
		colour = vec3(0.10, 0.05, 0.05);
		glow = mix(hot, vec3(1.0, 0.52, 0.12), tone * mix(0.4, 1.0, grain)) * mix(0.45, 1.35, tone) * beat * heat;
		ROUGHNESS = 0.8;
	}
	colour *= mix(0.4, 1.0, open);
	// Lava lights everything from below, strongest close to it and on faces that look down or out.
	float above = max(world.y - lava, 0.0);
	float shine = exp(-above * 0.95) * clamp(0.62 - world_way.y * 0.62, 0.0, 1.0);
	float lick = 0.86 + 0.14 * sin(TIME * 1.7 + world.x * 0.9 + world.z * 0.7);
	glow += lava_light * shine * lick * 0.62 * mix(0.45, 1.0, open) * mix(0.7, 1.1, grain);
	float pulse = 0.65 + 0.35 * sin(TIME * 13.0 + at.x * 2.0);
	glow += hot * warn * pulse * (smoothstep(0.7, 0.25, open) + smoothstep(0.34, 0.12, grain) * 0.6) * 3.2;
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
	ALBEDO = colour;
	EMISSION = glow;
	AO = mix(0.4, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
}
