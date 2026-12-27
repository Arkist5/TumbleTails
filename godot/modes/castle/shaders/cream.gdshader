shader_type spatial;

// The sea all round: whipped cream in soft peaks, pink where the shade is.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 peak : source_color = vec3(1.0, 0.95, 0.90);
uniform vec3 fold : source_color = vec3(0.93, 0.68, 0.76);
varying vec2 at;

float dome(vec2 p) {
	vec2 cell = floor(p);
	float best = 0.0;
	for (int x = -1; x <= 1; x++) {
		for (int y = -1; y <= 1; y++) {
			vec2 c = cell + vec2(float(x), float(y));
			vec2 r = fract(sin(vec2(dot(c, vec2(127.1, 311.7)), dot(c, vec2(269.5, 183.3)))) * 43758.5453);
			float d = length(c + 0.2 + r * 0.6 - p);
			best = max(best, (1.0 - smoothstep(0.0, 1.05, d)) * (0.7 + 0.3 * r.x));
		}
	}
	return best;
}

float heap(vec2 p) {
	vec2 swirl = (texture(cloud_map, p * 0.022).xy - 0.5) * 3.0;
	p += swirl;
	return dome(p * 0.24) * 0.74 + dome(p * 0.7 + 7.0 + TIME * 0.004) * 0.26;
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += heap(at) * 1.5 + 0.06 * sin(TIME * 0.45 + at.x * 0.25 + at.y * 0.2);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float h = heap(at);
	float e = 0.16;
	vec3 n = normalize(vec3(h - heap(at + vec2(e, 0.0)), e * 0.62, h - heap(at + vec2(0.0, e))));
	// Far off the peaks run together.
	float away = smoothstep(22.0, 75.0, length(VERTEX));
	n = normalize(mix(n, vec3(0.0, 1.0, 0.0), away * 0.8));
	ALBEDO = mix(fold, peak, mix(smoothstep(0.08, 0.62, h), 0.7, away * 0.85));
	ROUGHNESS = 0.6;
	SPECULAR = 0.3;
	NORMAL = normalize(mat3(VIEW_MATRIX) * n);
	AO = mix(smoothstep(0.0, 0.6, h), 1.0, away);
	AO_LIGHT_AFFECT = 0.2;
}

#include "sugar_light.gdshaderinc"
