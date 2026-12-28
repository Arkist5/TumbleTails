// What the skin and the fur share: where each colour lies, and how plush takes light.
uniform vec3 base_tint : source_color;
uniform vec3 dark_tint : source_color;
uniform vec3 light_tint : source_color;
uniform vec3 third_tint : source_color;
uniform vec3 blush_tint : source_color;
uniform sampler3D strands : repeat_enable, filter_linear_mipmap;
uniform float strand_size = 0.136;
uniform float sheen = 0.5;
instance uniform float wet : hint_range(0.0, 1.0) = 0.0;
// Fresh out of a chocolate river: 1 from the ears down, less and less of it as it runs off.
instance uniform float dipped : hint_range(0.0, 1.0) = 0.0;
// Snow caught in the pile, in clods that shrink as they melt.
instance uniform float snowy : hint_range(0.0, 1.0) = 0.0;
const vec3 SNOW = vec3(0.86, 0.92, 1.0);
const vec3 CHOCOLATE = vec3(0.085, 0.032, 0.014);
instance uniform vec4 glow : source_color = vec4(1.0, 1.0, 1.0, 0.0);

// 0 close up, 1 at the far end of a fight, by how much of the animal one pixel covers.
varying flat float far;
varying vec3 rest;
varying vec4 marks;
// Under a hat, cowlicks and crests that would poke through are left out: how wide and how far back they
// grow, and the skull they grow from. All in the sculpted rest space.
uniform vec2 crest = vec2(0.0);
uniform vec3 skull_at = vec3(0.0, 1.3, 0.0);
uniform vec3 skull_size = vec3(0.4, 0.3, 0.35);
instance uniform float hatted = 0.0;

bool under_hat() {
	return hatted > 0.5 && abs(rest.x) < crest.x && rest.z > crest.y && rest.y > skull_at.y + 0.2
		&& length((rest - skull_at) / skull_size) > 1.045;
}

const uint NOWHERE = 0x7fc00000u;

float far_for(mat4 model_view, mat4 projection, vec2 viewport) {
	float away = length((model_view * vec4(0.0, 0.9, 0.0, 1.0)).xyz);
	return smoothstep(0.0015, 0.008, 2.0 * away / (abs(projection[1][1]) * viewport.y));
}

// Height of the fur. Strands blur away with distance by themselves; the tufts take over.
float fur_height(vec3 pile) {
	return mix(pile.r, 0.18 + 0.80 * pile.b, mix(0.30, 0.85, far));
}

// Roots sit in warm shadow, tips catch the light. Skin and shells both shade by the fur's own height, so
// the coat looks the same however many shells there are and whatever shows between them.
vec3 fur_shade(float tall, float tint) {
	return mix(vec3(0.70, 0.54, 0.49), vec3(1.0), smoothstep(0.05, 0.92, tall)) * mix(0.95, 1.05, tint);
}

// Water fills the pile: colours go deep and strong, the way a wet dog does.
vec3 soaked(vec3 c, float amount) {
	// Keep the markings visible, especially on the dark animals at high tide.
	vec3 deep = c * (0.43 + 0.22 * c);
	vec3 out_ = mix(c, deep, amount);
	if (dipped > 0.0) {
		float drip = sin(rest.x * 17.0) * 0.05 + sin(rest.x * 41.0 + rest.z * 23.0) * 0.035 + sin(rest.z * 19.0) * 0.05;
		out_ = mix(out_, CHOCOLATE * (0.8 + 2.2 * dot(c, vec3(0.33))), smoothstep(-0.02, 0.02, dipped * 2.4 - 0.15 - rest.y + drip) * 0.96);
	}
	return out_;
}

// How deep the snow lies here. It settles on whatever faces the sky, in small clods, and thins out below.
float snow_here(float up, float tuft) {
	if (snowy <= 0.0) {
		return 0.0;
	}
	vec3 p = rest * 37.0 + sin(rest.yzx * 53.0) * 0.8;
	float clods = 0.5 + 0.19 * (sin(p.x) * cos(p.y) + sin(p.y * 1.3) * cos(p.z * 1.2) + 0.6 * sin(p.z * 2.1 + p.x * 1.7));
	float bar = 0.66 * (0.5 - 0.5 * up) + 0.40 * clods - 0.22 * (tuft - 0.5);
	return smoothstep(-0.04, 0.14, snowy * 0.86 - bar);
}

// marks hold metres to each border, so edges stay crisp however coarse the mesh is.
vec3 coat_tint(float jitter, float blush) {
	float soft = 0.0035;
	vec3 edge = marks.xyz + (jitter - 0.5) * 0.012;
	vec3 c = base_tint;
	c = mix(c, dark_tint, smoothstep(-soft, soft, edge.y));
	c = mix(c, light_tint, smoothstep(-soft, soft, edge.x));
	c = mix(c, third_tint, smoothstep(-soft, soft, edge.z));
	return mix(c, blush_tint, blush * 0.62 * (1.0 - smoothstep(-0.02, soft, edge.y)));
}
