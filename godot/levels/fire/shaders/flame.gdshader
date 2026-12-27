shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

// A soft toy flame: a fat wobbling column in three flat tones that tears into tongues at the top.
uniform sampler2D cloud_map : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec3 core : source_color = vec3(1.0, 0.74, 0.20);
uniform vec3 middle : source_color = vec3(1.0, 0.36, 0.035);
uniform vec3 edge : source_color = vec3(0.80, 0.09, 0.02);
uniform float power = 1.12;
instance uniform float grow = 1.0;
instance uniform float seed = 0.0;
varying float tall;

#include "res://front/camera/foreground.gdshaderinc"

void vertex() {
	tall = VERTEX.y;
	float turn = atan(VERTEX.z, VERTEX.x);
	float t = TIME * 1.9 + seed;
	float wob = sin(turn * 3.0 + tall * 4.0 - t * 7.0) * 0.07 + sin(turn * 2.0 - tall * 6.0 + t * 9.0) * 0.06;
	float fat = mix(1.0, 0.14, smoothstep(0.20, 1.0, tall)) * (0.86 + 0.18 * sin(tall * 3.1)) + wob * smoothstep(0.0, 0.3, tall);
	VERTEX.xz *= fat * mix(0.55, 1.0, grow);
	VERTEX.xz += vec2(sin(t * 5.0 + tall * 3.0), cos(t * 4.3 + tall * 2.6)) * 0.10 * tall;
	VERTEX.y *= grow * (1.0 + 0.10 * sin(t * 11.0));
}

void fragment() {
	float t = TIME + seed;
	// The duplicate UVs on the cylinder's seam let the noise wrap once.
	// Interpolating the signed angle here leaves a black slice in the fire.
	vec2 uv = vec2(UV.x, tall * 0.27 - t * 0.43);
	float ripple = sin(UV.x * 31.41593 + tall * 3.8 - t * 4.8);
	float lump = texture(cloud_map, uv).z * 0.65 + texture(cloud_map, uv * vec2(2.0, 1.7) + 0.4).z * 0.35;
	float face = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float body = (lump - 0.5) * 1.02 + face * 0.54 - tall * 1.11 + 0.64;
	body += (0.07 + 0.09 * tall) * ripple;
	if (body < 0.11) {
		discard;
	}
	vec3 colour = mix(edge, middle, smoothstep(0.23, 0.46, body));
	colour = mix(colour, core, smoothstep(0.48, 0.76, body));
	colour = mix(colour, vec3(1.4, 0.90, 0.35), smoothstep(0.76, 1.24, body));
	ALBEDO = colour * power;
	float opacity = mix(0.45, 0.82, smoothstep(0.16, 0.5, body)) * smoothstep(0.0, 0.2, grow) * smoothstep(0.11, 0.21, body);
	ALPHA = opacity * (1.0 - 0.89 * plush_aperture(VERTEX, CAMERA_VISIBLE_LAYERS, VIEW_MATRIX[1].xyz));
}
