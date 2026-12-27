shader_type spatial;
render_mode cull_back, diffuse_burley;
#include "res://arena/shaders/ruins_common.gdshaderinc"

// White coral stone with turquoise glass set into it, darker where the tide has wet it, and dancing light below
// the surface. Vertex colour: r how open to the sky, g glass (0 none, then its hue), b a tone for each stone. UV.x: worn edge.
uniform sampler2D stone_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 pale : source_color = vec3(0.86, 0.77, 0.61);
uniform vec3 rosy : source_color = vec3(0.84, 0.63, 0.47);
uniform vec3 seam : source_color = vec3(0.21, 0.29, 0.37);
uniform vec3 weed : source_color = vec3(0.16, 0.40, 0.30);
uniform vec3 glow : source_color = vec3(0.25, 0.95, 1.0);
uniform vec3 ember : source_color = vec3(1.0, 0.45, 0.10);
uniform float level = -0.6;
uniform float mark = 1.2;
uniform float mark_glow = 0.0;
uniform float sand = 0.0;
instance uniform float warn = 0.0;
varying vec3 at;
varying vec3 world;
varying vec3 facing;

void vertex() {
	at = VERTEX;
	facing = NORMAL;
	// The sandy shelf rolls off into the blue instead of ending in a square.
	VERTEX.y -= sand * 8.0 * smoothstep(16.0, 51.0, length(VERTEX.xz));
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec3 glass(float hue) {
	vec3 a = mix(vec3(0.02, 0.30, 0.36), vec3(0.05, 0.52, 0.52), smoothstep(0.2, 0.4, hue));
	a = mix(a, vec3(0.05, 0.16, 0.42), smoothstep(0.45, 0.55, hue));
	a = mix(a, vec3(0.88, 0.32, 0.22), smoothstep(0.65, 0.72, hue));
	return mix(a, vec3(0.90, 0.62, 0.20), smoothstep(0.85, 0.92, hue));
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	vec3 n = normalize(facing);
	vec3 bent;
	float grain;
	triplanar(stone_map, at, n, 0.5, 0.34, bent, grain);
	float open = COLOR.r;
	vec3 colour = mix(pale, rosy, COLOR.b * COLOR.b * 0.8) * (0.86 + 0.22 * fract(COLOR.b * 7.31));
	colour *= mix(0.72, 1.14, grain);
	if (sand > 0.5) {
		float rib = sin(at.z * 5.0 + texture(cloud_map, at.xz * 0.05).z * 9.0) * 0.5 + 0.5;
		colour = mix(vec3(0.80, 0.70, 0.50), vec3(0.93, 0.84, 0.64), rib * 0.6) * mix(0.8, 1.1, grain);
		colour = mix(colour, mix(vec3(0.14, 0.36, 0.34), vec3(0.62, 0.30, 0.36), step(0.5, fract(COLOR.b * 5.0))), COLOR.g);
	}
	colour = mix(seam, colour, smoothstep(0.12, 0.74, open + (grain - 0.5) * 0.25));
	float worn = smoothstep(0.35, 0.9, UV.x + (grain - 0.5) * 0.6) * smoothstep(0.3, 0.8, open);
	colour = mix(colour, vec3(0.96, 0.93, 0.86), worn * 0.45);
	float set = sand > 0.5 ? 0.0 : step(0.04, COLOR.g);
	if (set > 0.5) {
		colour = glass(COLOR.g) * mix(0.75, 1.25, fract(COLOR.b * 13.7)) * mix(0.6, 1.0, open);
		bent = normalize(mix(bent, n, 0.8));
	}
	// Leave some headroom on the sunlit flags for the flecks in the glaze.
	colour *= 1.0 - 0.17 * smoothstep(0.50, 0.96, n.y) * (1.0 - set) * (1.0 - sand);
	float rough = mix(0.9, 0.29, set);

	// Weed and wet: old tides leave a stain, this one leaves a shine that sits just above the water.
	float wave = texture(cloud_map, world.xz * 0.12).z * 0.14;
	float stain = smoothstep(1.15, 0.1, world.y + wave * 2.0) * smoothstep(0.75, 0.1, n.y) * (1.0 - set);
	colour = mix(colour, weed * mix(0.7, 1.3, grain), stain * 0.42 * smoothstep(-0.2, 0.6, 1.1 - grain));
	float wet = smoothstep(0.10, -0.02, world.y - level - 0.16 - wave);
	colour *= mix(1.0, 0.66, wet * (1.0 - set * 0.6));
	rough = mix(rough, 0.34, wet * 0.8);

	EMISSION = vec3(0.0);
	float below = level - world.y;
	if (below > 0.0) {
		// Two nets of light sliding over each other.
		vec2 p = world.xz * 0.34;
		float a = texture(cloud_map, p + vec2(TIME * 0.031, TIME * 0.017)).z;
		float b = texture(cloud_map, p * 1.3 - vec2(TIME * 0.023, -TIME * 0.029)).z;
		float net = pow(1.0 - clamp(abs(a - b) * 5.5, 0.0, 1.0), 5.0);
		EMISSION += vec3(0.62, 0.95, 0.80) * net * 0.42 * clamp(n.y, 0.15, 1.0) * smoothstep(0.0, 0.3, below) * exp(-below * 0.35) * open;
	}
	// The line this tide will reach: always a pale band, bright while the gong rings.
	float line = smoothstep(0.075, 0.03, abs(world.y - mark + (grain - 0.5) * 0.05)) * smoothstep(0.8, 0.4, abs(n.y)) * (1.0 - sand);
	colour = mix(colour, vec3(0.30, 0.78, 0.80), line * 0.65);
	EMISSION += glow * line * mark_glow * (1.6 + 1.2 * sin(TIME * 7.0));

	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * bent);
	ALBEDO = colour;
	ROUGHNESS = rough;
	SPECULAR = mix(0.32, 0.52, max(set, wet));
	AO = mix(0.4, 1.0, open);
	AO_LIGHT_AFFECT = 0.25;
	float pulse = 0.65 + 0.35 * sin(TIME * 13.0 + at.x * 2.0);
	EMISSION += ember * warn * pulse * (smoothstep(0.62, 0.18, open) + smoothstep(0.30, 0.10, grain) * 0.5) * 6.0;
}
