shader_type spatial;

// Twelve stuffed patches, each its own felt, sewn together with thick thread. Two carry a paw.
uniform sampler2D fuzz_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float radius = 0.78;
uniform vec3 thread : source_color = vec3(0.23, 0.14, 0.34);
varying vec3 way;

const float P = 0.5257311;
const float Q = 0.8506508;

vec3 patch_way(int i) {
	float s = (i & 1) == 0 ? 1.0 : -1.0;
	float t = (i & 2) == 0 ? 1.0 : -1.0;
	int axis = i >> 2;
	return axis == 0 ? vec3(0.0, s * P, t * Q) : axis == 1 ? vec3(s * P, t * Q, 0.0) : vec3(t * Q, 0.0, s * P);
}

vec3 felt(int i) {
	vec3 list[6] = {vec3(1.0, 0.90, 0.70), vec3(0.95, 0.16, 0.22), vec3(1.0, 0.60, 0.05), vec3(0.98, 0.88, 0.70), vec3(0.16, 0.62, 0.62), vec3(0.62, 0.30, 0.80)};
	int order[12] = {0, 1, 2, 3, 4, 0, 5, 1, 3, 2, 4, 5};
	return list[order[i]];
}

void nearest(vec3 d, out int first, out float seam) {
	float a = -2.0;
	float b = -2.0;
	first = 0;
	for (int i = 0; i < 12; i++) {
		float c = dot(d, patch_way(i));
		if (c > a) {
			b = a;
			a = c;
			first = i;
		} else if (c > b) {
			b = c;
		}
	}
	seam = a - b;
}

void vertex() {
	way = normalize(VERTEX);
	int i;
	float seam;
	nearest(way, i, seam);
	VERTEX = way * radius * (0.955 + 0.05 * smoothstep(0.0, 0.22, seam));
}

void fragment() {
	vec3 d = normalize(way);
	int i;
	float seam;
	nearest(d, i, seam);
	vec3 up = patch_way(i);
	vec3 u = normalize(cross(up, vec3(0.31, 0.77, 0.55)));
	vec3 v = cross(up, u);
	vec2 p = vec2(dot(d, u), dot(d, v));
	vec3 fuzz = texture(fuzz_map, p * 1.3 + float(i) * 0.37).xyz;
	vec3 colour = pow(felt(i), vec3(2.2)) * mix(0.74, 1.14, fuzz.z);
	// A paw on every third patch.
	if (i % 3 == 0) {
		float paw = length((p - vec2(0.0, -0.07)) / vec2(0.17, 0.13)) - 1.0;
		paw = min(paw, length((p - vec2(-0.19, 0.09)) / vec2(0.062, 0.082)) - 1.0);
		paw = min(paw, length((p - vec2(-0.07, 0.19)) / vec2(0.062, 0.085)) - 1.0);
		paw = min(paw, length((p - vec2(0.07, 0.19)) / vec2(0.062, 0.085)) - 1.0);
		paw = min(paw, length((p - vec2(0.19, 0.09)) / vec2(0.062, 0.082)) - 1.0);
		float w = fwidth(paw);
		vec3 print = i % 2 == 0 ? vec3(0.80, 0.08, 0.16) : vec3(1.0, 0.86, 0.66);
		colour = mix(colour, print * mix(0.8, 1.1, fuzz.z), 1.0 - smoothstep(-w, w, paw));
	}
	float soft = fwidth(seam);
	float groove = 1.0 - smoothstep(0.012, 0.05 + soft, seam);
	// Stitches cross the seam at even steps round the patch.
	float turn = atan(p.y, p.x);
	float stitch = smoothstep(0.25, 0.55, sin(turn * 40.0)) * (1.0 - smoothstep(0.085, 0.10 + soft, seam));
	colour = mix(colour, pow(thread, vec3(2.2)), groove * 0.85);
	colour = mix(colour, vec3(0.95, 0.86, 0.68), stitch * 0.85);
	ALBEDO = colour;
	ROUGHNESS = 0.93;
	vec3 bend = d + (u * (fuzz.x - 0.5) + v * (fuzz.y - 0.5)) * 0.35 + (d - up) * (1.0 - smoothstep(0.0, 0.16, seam)) * 0.9;
	NORMAL = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * normalize(bend));
	EMISSION = colour * 0.06;
}

#include "velvet.gdshaderinc"
