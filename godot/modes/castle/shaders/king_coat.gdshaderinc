// What the king's skin and every shell of his fur share. Vertex colour is the paint, UV.x how open to the sky,
// 1.0 - UV.y how long the fur is there.
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform float strand_size = 0.25;
uniform float pile_length = 0.05;
varying vec3 rest;
varying float pile;

float fur_height(vec3 hair) {
	return mix(hair.r, 0.18 + 0.80 * hair.b, 0.5);
}

// Roots in warm shadow, tips in the light.
vec3 fur_paint(vec3 paint, float open, float tall, float jitter) {
	vec3 c = paint * mix(vec3(0.70, 0.52, 0.46), vec3(1.06), smoothstep(0.05, 0.92, tall)) * mix(0.93, 1.06, jitter);
	return c * mix(vec3(0.50, 0.38, 0.44), vec3(1.0), smoothstep(0.2, 0.9, open));
}
