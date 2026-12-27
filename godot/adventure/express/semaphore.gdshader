shader_type spatial;
render_mode blend_mix, unshaded, depth_draw_never, cull_disabled, fog_disabled;

// Angular distance from the starting dock and distance from the hub.
// A stripe travels in the same direction the arm will go. Negative time
// indicates a return sweep. Only the part ahead of the bar stays lit.
instance uniform float warn = 0.0;

void fragment() {
	float angle = warn >= 0.0 ? UV.x : 1.0 - UV.x;
	float t = abs(warn);
	float radial = UV.y;
	float arc = angle * 3.141593 * radial;
	float sector = 1.0 - smoothstep(0.986, 1.0, radial);
	float track = smoothstep(0.768, 0.797, radial) * (1.0 - smoothstep(0.939, 0.954, radial));
	float stripe = abs(fract(angle * 9.0 + 2.13 * abs(radial - 0.873) - t * 2.7) - 0.50);
	float arrows = (1.0 - smoothstep(0.15, 0.205, stripe)) * track;
	float rim = smoothstep(0.945, 0.956, radial) * (1.0 - smoothstep(0.961, 0.976, radial));
	float bright = smoothstep(0.45, 1., t);
	float ring = 1.0 - smoothstep(0.0, 0.038, abs(radial - min(t, 1.0)));
	float lane = 1.0 - smoothstep(0.026, 0.046, abs(arc - max(0., t - 1.) * 3.141593 * radial));
	float paper = max(arrows, max(rim, max(lane, ring * 0.79)));
	float live = 1.0 - smoothstep(0.006, 0.033, t - 1.0 - angle);
	float band = smoothstep(0.752, 0.771, radial);
	float beat = 0.5 - 0.5 * cos(min(1., t) * 15.708);
	vec3 field = mix(vec3(0.48, 0.002, 0.032), vec3(1.08, 0.025, 0.018), beat);
	vec3 border = mix(vec3(0.045, 0.001, 0.026), vec3(.47, .003, .02), track);
	ALBEDO = mix(mix(field, border, band), vec3(2.2, 1.83, 0.47), paper);
	float strength = mix(0.32 + bright * 0.18, 0.92, band);
	ALPHA = sector * live * max(strength, paper);
}
