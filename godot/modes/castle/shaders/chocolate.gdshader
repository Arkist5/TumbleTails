shader_type spatial;
render_mode cull_disabled;
#include "surge.gdshaderinc"

// Melted chocolate on its way. UV.x across, UV.y along, both turned into metres by `size`.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 size = vec2(1.0, 1.0);
uniform float speed = 0.9;
uniform float turned = 0.0;
uniform vec3 dark : source_color = vec3(0.20, 0.10, 0.062);
uniform vec3 milk : source_color = vec3(0.42, 0.245, 0.155);
uniform vec3 cream : source_color = vec3(0.98, 0.86, 0.70);
// Whatever just fell in: x, z, how long ago, how big.
uniform vec4 plops[6];
varying vec3 at;
varying vec3 facing;

void vertex() {
	if (flood_age >= 0.0) {
		VERTEX.y += water_lift(VERTEX.z);
	}
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec2 p = vec2(UV.x, mix(UV.y, 1.0 - UV.y, turned)) * size;
	float run = TIME * speed;
	vec2 bend = texture(cloud_map, p * vec2(0.09, 0.05) - vec2(0.0, run * 0.045)).xy - 0.5;
	vec3 a = texture(cloud_map, p * vec2(0.19, 0.062) + bend * 0.24 - vec2(0.0, run * 0.062)).xyz;
	vec3 b = texture(cloud_map, p.yx * vec2(0.11, 0.33) + bend.yx * 0.3 - vec2(run * 0.11, 0.0)).xyz;
	float folds = a.z * 0.62 + b.z * 0.38;
	vec3 colour = mix(dark, milk, smoothstep(0.34, 0.68, folds));
	// Ribbons of cream that somebody stirred in.
	float ribbon = abs(fract(folds * 3.1 + bend.x * 1.6) - 0.5);
	float some = smoothstep(0.50, 0.72, texture(cloud_map, p * vec2(0.05, 0.024) - vec2(0.3, run * 0.024)).z);
	colour = mix(colour, cream, smoothstep(0.07, 0.015, ribbon) * some * 0.75);
	vec2 slope = (a.xy - 0.5) * 0.75 + (b.yx - 0.5) * 0.4;
	float surface = flood_age >= 0.0 ? water_lift(at.z) : 0.0;
	for (int i = 0; i < 6; i++) {
		vec2 gap = at.xz - plops[i].xy;
		float far = length(gap) + 0.001;
		float ring = plops[i].z * 2.4;
		float here = exp(-pow((far - ring) * 3.2, 2.0)) * exp(-plops[i].z * 1.5) * plops[i].w;
		slope += gap / far * here * 1.6 * step(abs(at.y + 1.75 - surface), 0.6);
	}
	if (flood_age >= 0.0) {
		// Outline the deep channel as the river rises. These bright rapids
		// run along the banks and wrap around the three actual crossings.
		float edge = min(3.75 - abs(at.x), min(abs(at.z) - 2.3, min(abs(at.z - 11.5), abs(at.z + 12.1)) - 1.6));
		float wake = rise(since_wave(at.z)) * (1.0 - smoothstep(0.06, 0.44, abs(edge + 0.22 * (a.x - 0.5))));
		colour = mix(colour, cream, wake * (0.42 + 0.46 * a.z));
		slope += (b.xy - 0.5) * wake;
	}
	ALBEDO = colour;
	ROUGHNESS = 0.14;
	SPECULAR = 0.42;
	vec3 n = normalize(facing);
	vec3 side = normalize(cross(n, abs(n.y) > 0.9 ? vec3(0.0, 0.0, 1.0) : vec3(0.0, 1.0, 0.0)));
	n = normalize(n + (side * slope.x + cross(side, n) * slope.y) * 0.8);
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	// It mirrors warm light, never the blue of the sky, or it would look like water.
	RADIANCE = vec4(mix(vec3(0.20, 0.10, 0.06), vec3(0.78, 0.52, 0.38), smoothstep(0.35, 0.75, folds)), 1.0);
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}

#include "sugar_light.gdshaderinc"
