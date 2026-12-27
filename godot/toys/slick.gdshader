shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, shadows_disabled, specular_schlick_ggx;
// A frozen puddle: a ragged edge of frost, glassy in the middle, with skate scratches and a twinkle.

uniform sampler2D depth_map : hint_depth_texture, filter_nearest;
instance uniform float twist = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.15;
	float a = atan(p.y, p.x) + twist;
	float r = length(p);
	float ragged = 0.1 * sin(a * 5.0 + twist * 3.0) + 0.06 * sin(a * 11.0) + 0.09 * (noise(p * 7.0 + twist) - 0.5);
	float size = 0.92 + ragged;
	float in_ = 1.0 - smoothstep(size - 0.03, size, r);
	float frost = smoothstep(size - 0.34, size - 0.04, r + (noise(p * 13.0) - 0.5) * 0.2);
	float scratch = 1.0 - smoothstep(0.0, 0.05, abs(noise(vec2(p.x * 2.0 + p.y * 1.4, p.y * 9.0 - p.x * 6.0) + twist) - 0.5));
	vec2 cell = floor(p * 9.0);
	float star = step(0.93, hash(cell + 3.0)) * smoothstep(0.32, 0.0, length(fract(p * 9.0) - 0.5)) * pow(0.5 + 0.5 * sin(TIME * 3.0 + hash(cell) * 40.0), 4.0);
	// Nothing hangs in the air past the edge of a floor.
	float behind = texture(depth_map, SCREEN_UV).x;
	vec4 view = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, behind, 1.0);
	float gap = VERTEX.z - view.z / view.w;
	float touching = 1.0 - smoothstep(0.12, 0.3, gap);
	ALBEDO = mix(vec3(0.5, 0.83, 0.98), vec3(0.94, 0.99, 1.0), clamp(frost + scratch * 0.35, 0.0, 1.0));
	EMISSION = vec3(0.2, 0.42, 0.55) * 0.35 + vec3(star * 1.6);
	ROUGHNESS = mix(0.05, 0.5, frost);
	SPECULAR = 0.8;
	ALPHA = clamp(0.5 + frost * 0.42 + scratch * 0.15 + star, 0.0, 0.96) * in_ * touching;
}
