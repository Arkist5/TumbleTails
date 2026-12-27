shader_type spatial;
// A big glossy button of an eye on a ball of radius 1. +z is where the socket faces.
uniform vec3 iris_low : source_color = vec3(0.70, 0.38, 0.13);
uniform vec3 iris_high : source_color = vec3(0.16, 0.07, 0.04);
uniform vec3 white : source_color = vec3(1.0, 0.98, 0.93);
// Sideways and up, as slopes from straight ahead.
instance uniform vec2 gaze = vec2(0.0);
// 1 all iris and love, 0.5 a small one in a lot of white.
instance uniform float calm = 1.0;
varying vec3 on;

void vertex() {
	on = VERTEX;
}

void fragment() {
	vec3 p = normalize(on);
	vec3 ahead = normalize(vec3(gaze, 1.0));
	float away = acos(clamp(dot(p, ahead), -1.0, 1.0));
	float px = max(fwidth(away), 0.01);
	float wide = 1.05 * calm;
	vec3 iris = mix(iris_low, iris_high, smoothstep(-0.4, 0.45, p.y - ahead.y));
	iris = mix(iris, vec3(0.015, 0.006, 0.01), smoothstep(-px, px, away - wide * 0.90));
	iris = mix(vec3(0.004, 0.002, 0.005), iris, smoothstep(-px, px, away - wide * 0.66));
	vec3 c = mix(iris, white * mix(1.0, 0.72, smoothstep(0.1, 0.9, p.y)), smoothstep(-px, px, away - wide));
	// Glints stay where the light is while the eye turns, and are the same in both.
	float glint = smoothstep(px, -px, acos(clamp(dot(p, normalize(vec3(-0.34, 0.44, 0.84))), -1.0, 1.0)) - 0.31);
	glint = max(glint, 0.85 * smoothstep(px, -px, acos(clamp(dot(p, normalize(vec3(0.34, -0.36, 0.87))), -1.0, 1.0)) - 0.14));
	ALBEDO = mix(c, vec3(1.0), glint);
	EMISSION = vec3(0.8) * glint;
	ROUGHNESS = 0.06;
	SPECULAR = 0.6;
	CLEARCOAT = 1.0;
	CLEARCOAT_ROUGHNESS = 0.03;
}
