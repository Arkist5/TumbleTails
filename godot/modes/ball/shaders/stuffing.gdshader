shader_type spatial;

// Heaps of toy stuffing round the table: round white tufts, pink where the evening reaches in.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform sampler2D fuzz_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 tuft : source_color = vec3(0.56, 0.38, 0.66);
uniform vec3 fold : source_color = vec3(0.20, 0.13, 0.40);
varying vec2 at;

float dome(vec2 p) {
	// Round heaps on a jittered grid.
	vec2 cell = floor(p);
	float best = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 r = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(c + 0.2 + r * 0.6 - p);
			best = max(best, sqrt(max(0.0, 1.0 - d * d * 1.25)) * (0.75 + 0.25 * r.x));
		}
	}
	return best;
}

float heap(vec2 p) {
	p += (texture(cloud_map, p * 0.03).xy - 0.5) * 1.6;
	return dome(p * 0.42) * 0.72 + dome(p * 1.05 + 7.0) * 0.28;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += heap(at) * 1.35 + 0.05 * sin(TIME * 0.5 + at.x * 0.4);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float h = heap(at);
	float e = 0.09;
	vec3 fuzz = texture(fuzz_map, at * 0.4).xyz;
	vec3 n = normalize(vec3(h - heap(at + vec2(e, 0.0)), e * 0.85, h - heap(at + vec2(0.0, e))) + vec3(fuzz.x - 0.5, 0.0, fuzz.y - 0.5) * 0.06);
	ALBEDO = mix(fold, tuft, smoothstep(0.25, 0.85, h)) * mix(0.86, 1.05, fuzz.z);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	AO = smoothstep(0.1, 0.8, h);
}

#include "velvet.gdshaderinc"
