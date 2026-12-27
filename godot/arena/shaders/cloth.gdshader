shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
#include "ruins_common.gdshaderinc"

// A flag pegged along its top edge. INSTANCE_CUSTOM: phase, colour index, faded.
varying vec3 dye;
varying vec2 weave;
const vec3 DYES[5] = { vec3(0.10, 0.22, 0.42), vec3(0.86, 0.78, 0.62), vec3(0.62, 0.09, 0.07), vec3(0.10, 0.34, 0.24), vec3(0.86, 0.46, 0.08) };

void vertex() {
	vec3 world = MODEL_MATRIX[3].xyz;
	float t = TIME + INSTANCE_CUSTOM.x * 9.0;
	float down = 1.0 - UV.y;
	float strength = 0.45 + 0.55 * wind_at(world, TIME).x;
	float wave = sin(down * 4.6 - t * 5.2 + UV.x * 2.2) * 0.075 + sin(down * 8.0 - t * 7.7 - UV.x * 3.0) * 0.03;
	float blow = strength * 0.75;
	VERTEX.z += (down * down * 0.42 * blow + wave * down) * strength;
	VERTEX.y += down * down * 0.16 * blow * strength;
	VERTEX.x += sin(t * 1.7 + down * 2.0) * 0.03 * down;
	NORMAL = normalize(vec3(cos(UV.x * 2.2 - t * 5.2) * 0.16, 0.25 * down + cos(down * 4.6 - t * 5.2) * 0.4 * down, 1.0));
	dye = DYES[int(INSTANCE_CUSTOM.y)] * mix(1.0, 0.75, INSTANCE_CUSTOM.z);
	weave = vec2(UV.x, down);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
	vec2 p = (weave - 0.5) * vec2(0.52, 0.62) / 0.3;
	// A printed paw on every flag, and a hem.
	float mark = 1.0 - smoothstep(0.22, 0.25, length((p - vec2(0.0, 0.16)) * vec2(1.0, 1.2)));
	for (int i = 0; i < 4; i++) {
		float x = (float(i) - 1.5) * 0.2;
		mark = max(mark, 1.0 - smoothstep(0.075, 0.095, length(p - vec2(x, -0.12 - 0.09 * (1.0 - abs(x) * 3.2)))));
	}
	float hem = smoothstep(0.055, 0.04, min(min(weave.x, 1.0 - weave.x), min(weave.y, 1.0 - weave.y)));
	vec3 colour = mix(dye, mix(vec3(0.86, 0.80, 0.68), vec3(0.45, 0.10, 0.08), step(0.5, dye.g)), mark * 0.75);
	colour *= 1.0 - hem * 0.3;
	ALBEDO = colour;
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	BACKLIGHT = colour * 0.7;
}
