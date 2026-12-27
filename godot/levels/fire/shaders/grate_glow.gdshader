shader_type spatial;
render_mode unshaded, shadows_disabled, blend_add, depth_draw_never;

// Light lying on the floor around a grate, a lever's lamp, or the anvil deck's inlay.
uniform vec3 dull : source_color = vec3(0.75, 0.06, 0.02);
uniform vec3 hot : source_color = vec3(1.0, 0.55, 0.12);
instance uniform float heat = 0.0;
instance uniform float ring = 0.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float quick = mix(5.0, 24.0, heat);
	float beat = 0.8 + 0.2 * sin(TIME * quick);
	float pool = pow(max(1.0 - d, 0.0), 1.6);
	float rim = smoothstep(0.10, 0.0, abs(d - 0.86));
	// A second ring closes in on the first: when they meet, it goes.
	float closing = smoothstep(0.06, 0.0, abs(d - mix(0.10, 0.86, ring))) * step(0.02, ring) * step(ring, 0.985);
	ALBEDO = mix(dull, hot, heat) * (pool * 0.8 + rim * 0.9 + closing * 1.3) * heat * beat * 1.5;
}
