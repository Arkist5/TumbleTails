shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled;

// String lights. INSTANCE_CUSTOM.x says when each one twinkles; `party` makes them chase.
uniform float party = 0.0;

void vertex() {
	float t = INSTANCE_CUSTOM.x;
	float calm = 0.82 + 0.18 * sin(TIME * 1.7 + t * 40.0);
	float chase = 0.35 + 1.3 * step(0.5, fract(t * 24.0 - TIME * 3.4));
	COLOR.rgb *= mix(calm, chase, party) * 2.6;
}

void fragment() {
	ALBEDO = COLOR.rgb;
}
