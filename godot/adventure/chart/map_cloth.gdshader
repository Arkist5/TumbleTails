shader_type canvas_item;
render_mode unshaded;

// A sewn picture on a deep peacock-blue ground. Keep the fine yarns below
// sampling frequency when shrinking the chart to a small monitor.
uniform vec2 pixels = vec2(1920.,1080.);
uniform vec3 deep : source_color = vec3(0.055,0.136,0.31);
uniform vec3 swell : source_color = vec3(0.085,0.402,0.542);
uniform vec3 light : source_color = vec3(0.107,0.677,0.714);

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.11369, 0.13787));
	q += dot(q, q.yzx + 19.19);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 uv = (UV - 0.5) * pixels / 1080.0;
	vec2 xy = uv + vec2(0.36, 0.0);
	float v = smoothstep(0.94, 0.16, length(xy * vec2(1., 1.19)));
	float under = smoothstep(0.74,-0.13, uv.y + 0.18*sin(uv.x*3.));
	vec3 colour = mix(deep, swell, 0.44 * under + 0.64 * v);
	colour = mix(colour, light, v * (0.42 + 0.13 * sin(4.3 * xy.x - 6.7 * xy.y)));
	// Isobaths, with a hint of movement between the harbours.
	vec2 flow = xy * vec2(2.6,3.7);
	float distance_field = sin(flow.x + sin(flow.y * 1.4)) + cos(flow.y * 1.62)
		+ 0.61 * sin(flow.y*2.12 + flow.x*1.83) + 0.23 * cos(flow.x*4.8-0.08*TIME);
	float r = distance_field * 2.63;
	float aa = max(fwidth(r), 0.001);
	float line = 1. - smoothstep(aa, 2.3*aa, abs(fract(r) - 0.5));
	colour += (line * 0.075 + step(0.5, fract(0.5 * r + 0.25)) * 0.026) * vec3(0.38,0.91,0.97);
	vec2 thread = (UV * pixels) / 6.4;
	float weave = sin(6.283185 * (thread.x + thread.y)) * cos(6.283185 * (thread.x-thread.y));
	float yarn = grain(floor(thread*3.0));
	colour *= 1.0 + 0.054 * weave * (1. - smoothstep(0.19, 0.42, fwidth(thread.x))) + (yarn - 0.5) * 0.076;
	float edge = smoothstep(0.32,0.77,length((UV-0.5)*vec2(1.,1.1)));
	COLOR = vec4(colour * (1.0 - 0.37*edge), 1.);
}
