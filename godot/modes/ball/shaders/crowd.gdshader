shader_type spatial;

// Hundreds of little plush fans in one draw. INSTANCE_CUSTOM: when it hops, how keen it is, which side, spare.
uniform float cheer_blue = 0.0;
uniform float cheer_red = 0.0;
// Where the wave is along x, and how high.
uniform float wave_x = -99.0;
uniform float gasp = 0.0;
varying float shade;

void vertex() {
	float phase = INSTANCE_CUSTOM.x * TAU;
	float keen = INSTANCE_CUSTOM.y;
	float cheer = max(INSTANCE_CUSTOM.z < 0.5 ? cheer_blue : cheer_red, INSTANCE_CUSTOM.z > 0.4 && INSTANCE_CUSTOM.z < 0.6 ? max(cheer_blue, cheer_red) : 0.0);
	vec3 seat = MODEL_MATRIX[3].xyz;
	float to_wave = (seat.x - wave_x) / 2.3;
	float swell = exp(-to_wave * to_wave);
	float hop = abs(sin(TIME * mix(3.0, 9.5, cheer) + phase));
	float up = hop * (0.03 + 0.05 * keen + cheer * (0.30 + 0.25 * keen)) + swell * 0.62;
	float arms = clamp(cheer * (0.55 + 0.45 * hop) + swell + gasp * 0.6, 0.0, 1.0);
	float is_paw = step(0.6, UV.y) * step(UV.y, 0.8);
	VERTEX.y += is_paw * arms * 0.62;
	VERTEX.x += is_paw * sign(VERTEX.x) * arms * 0.06;
	// Lean and squash with every hop.
	float squash = 1.0 - 0.10 * (1.0 - hop) * (0.2 + cheer);
	VERTEX.y *= squash;
	float tilt = sin(TIME * mix(1.3, 4.7, cheer) + phase * 1.7) * (0.05 + 0.10 * cheer);
	VERTEX.x += VERTEX.y * tilt;
	VERTEX.y += up;
	shade = smoothstep(-0.1, 0.75, VERTEX.y - up);
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (!IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	// The terraces are in the shade of the canvas. Leave the brightest fur on the pitch.
	ALBEDO = COLOR.rgb * mix(vec3(0.37, 0.32, 0.49), vec3(0.71, 0.70, 0.82), UV.x * shade);
	ROUGHNESS = UV.y < 0.5 ? 0.3 : 0.95;
	AO = UV.x;
}

#include "velvet.gdshaderinc"
