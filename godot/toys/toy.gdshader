shader_type spatial;
render_mode cull_back;
// Hand-made toys: painted wood, squeaky rubber, felt and cloth. Vertex colour is the paint with shade
// baked in, UV.x how rough it is, UV.y how fluffy.

/// Bends the whole toy about its grip: x and z are how far a point one metre up is pushed.
instance uniform vec3 flop = vec3(0.0);
/// Washes it with light just before it falls apart, and when it is picked up.
instance uniform float flash : hint_range(0.0, 1.0) = 0.0;
/// Something as big as a giant duck opens up between a player and their own camera, like a wall.
/// Never for what is held in a paw.
instance uniform float melts = 0.0;

varying vec3 spot;

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	spot = VERTEX;
	float up = max(VERTEX.y, 0.0);
	float bend = up * up;
	VERTEX.xz += flop.xz * bend;
	VERTEX.y -= dot(flop.xz, flop.xz) * bend * up * 0.5 + flop.y * bend;
}

#include "res://front/camera/foreground.gdshaderinc"

void fragment() {
	if (melts > 0.5 && !IN_SHADOW_PASS && in_the_way(VERTEX, FRAGCOORD.xy, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz)) {
		discard;
	}
	float fluff = UV.y;
	float near = clamp(1.0 - length(fwidth(spot)) * 90.0, 0.0, 1.0);
	float grain = noise(spot * 70.0) - 0.5;
	float smudge = noise(spot * 7.0) - 0.5;
	vec3 weave = sin(spot * 330.0);
	float knit = (weave.x * weave.y + weave.y * weave.z + weave.z * weave.x) * 0.33;
	vec3 colour = COLOR.rgb * (1.0 + smudge * 0.1);
	colour *= 1.0 + (grain * 0.35 + knit * 0.2) * fluff * near;
	ALBEDO = mix(colour, vec3(1.0, 0.95, 0.75), flash * 0.45);
	EMISSION = colour * flash * 0.9;
	ROUGHNESS = clamp(UV.x + smudge * 0.12, 0.1, 1.0);
	SPECULAR = mix(0.55, 0.25, fluff);
	RIM = mix(0.12, 0.28, fluff);
	RIM_TINT = 0.75;
}
