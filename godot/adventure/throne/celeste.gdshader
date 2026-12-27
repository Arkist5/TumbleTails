shader_type spatial;
render_mode unshaded, fog_disabled;

instance uniform float grow = 0.;

void vertex() {
	if (UV.x > .0) {
		float sway = VERTEX.x*.37 + VERTEX.z*.223 + grow*2.04;
		float breeze = sin(sway) * .378 + cos(sway*1.74 + grow*1.28) * .143;
		VERTEX += vec3(.72, .25*cos(sway), .612) * UV.x * breeze;
	}
}

void fragment() {
	// Dye, light and haze are painted into the distant set. Keep it
	// independent of the moving shadows of the curtains and the king.
	ALBEDO = COLOR.rgb * (1.+.65*UV.y);
}
