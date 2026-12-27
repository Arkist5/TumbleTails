shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

// Taper a short comet behind the solid ball. Distinct lobster-red and
// blue-green wakes tell an incoming volley from a friendly return.
uniform vec3 paint : source_color = vec3(1.);
instance uniform float grow = 0.;
varying float lengthwise;

void vertex() {
	lengthwise = -VERTEX.z*.286;
	float width = .42 + .56*lengthwise;
	VERTEX.xy *= (1.-.62*lengthwise)*width;
}

void fragment() {
	if (FRONT_FACING) {
		float phase = 1.-lengthwise;
		float bead = .926+.074*cos(47.*lengthwise+20.*grow);
		float rim = clamp(dot(NORMAL,VIEW),0.,1.);
		ALBEDO = mix(1.67*paint,vec3(2.1,1.76,.97),pow(max(.0,phase),3.)*.62);
		ALPHA = min(.83,phase*rim*bead*1.36);
	} else {
		discard;
	}
}
