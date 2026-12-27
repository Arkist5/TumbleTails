shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;

// Air spiralling up out of a pinwheel.
uniform float busy = 0.3;
varying float height;

void vertex() {
	height = 1.0 - UV.y;
	float wide = 0.82 + height * 0.35;
	VERTEX.xz *= wide;
}

void fragment() {
	float around = UV.x * 3.0 + height * 1.6 - TIME * 1.1;
	float band = abs(fract(around) - 0.5) * 2.0;
	float line = smoothstep(0.34, 0.10, band) ;
	float dash = fract(height * 1.4 - TIME * 0.75 + floor(around) * 0.37);
	line *= smoothstep(0.0, 0.5, dash) * smoothstep(1.0, 0.85, dash);
	float fade = smoothstep(0.0, 0.06, height) * smoothstep(1.0, 0.45, height);
	ALBEDO = mix(vec3(0.04, 0.55, 0.98), vec3(1.6), smoothstep(0.3, 0.9, line));
	ALPHA = (line * 0.8 + 0.13) * fade * 1.15 * mix(0.8, 1.0, busy);
}
