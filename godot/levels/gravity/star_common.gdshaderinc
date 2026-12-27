// The one moment of the level, shared by every shader that glows with it.
// The colour of the gravity that rules, the one before, and how far the wash has run out.
uniform vec3 glow_now : source_color = vec3(1.0, 0.72, 0.32);
uniform vec3 glow_was : source_color = vec3(1.0, 0.72, 0.32);
uniform float wash = 40.0;
// 0 calm, up to 1 as the next change is about to come.
uniform float eager = 0.0;
// How much the floor itself takes the colour, before and now.
uniform float soak_was = 0.0;
uniform float soak_now = 0.0;
uniform vec3 glow_next : source_color = vec3(0.2, 0.9, 1.0);

vec3 glow_at(float r, out float crest) {
	float gone = wash - r;
	crest = smoothstep(3.4, 0.0, gone) * smoothstep(-0.35, 0.0, gone) * step(wash, 24.0);
	vec3 tint = mix(glow_was, glow_now, smoothstep(-0.3, 0.3, gone));
	float beat = eager * smoothstep(0.55, 1.0, sin(TIME * 14.0 - r * 1.6) * 0.5 + 0.5);
	return mix(tint, glow_next, beat);
}

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float grainy(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), f.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), f.x), f.y);
}
